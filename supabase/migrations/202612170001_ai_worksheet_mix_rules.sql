-- Fichas geradas por IA para crianças Premium — Fase 1: regras de mistura de tipos de questão.
--
-- Cada regra diz, em percentagem, entre que valores pode variar a quota de cada tipo de questão:
--   mc    = escolha múltipla ("multiple-choice")
--   tf    = verdadeiro/falso ("true_false")
--   short = completar, resposta curta de uma palavra ("written")
--   open  = resposta aberta, mais longa ("written")
-- A função que gera a ficha sorteia um valor dentro de cada intervalo, normaliza para 100 % e
-- converte em número de questões. Por isso exige-se sum(min) <= 100 <= sum(max).
--
-- Resolução: regra específica (ano + disciplina) > regra por omissão do ano (subject_id nulo).
begin;

create table public.ai_worksheet_mix_rules (
  id uuid primary key default gen_random_uuid(),
  school_year smallint not null check (school_year between 1 and 9),
  subject_id uuid references public.subjects(id) on delete cascade,
  mc_min smallint not null, mc_max smallint not null,
  tf_min smallint not null, tf_max smallint not null,
  short_min smallint not null, short_max smallint not null,
  open_min smallint not null, open_max smallint not null,
  updated_at timestamptz not null default now(),
  check (mc_min between 0 and 100 and mc_max between mc_min and 100),
  check (tf_min between 0 and 100 and tf_max between tf_min and 100),
  check (short_min between 0 and 100 and short_max between short_min and 100),
  check (open_min between 0 and 100 and open_max between open_min and 100),
  check (mc_min + tf_min + short_min + open_min <= 100),
  check (mc_max + tf_max + short_max + open_max >= 100)
);
create unique index ai_mix_rules_subject_uq on public.ai_worksheet_mix_rules(school_year, subject_id)
  where subject_id is not null;
create unique index ai_mix_rules_default_uq on public.ai_worksheet_mix_rules(school_year)
  where subject_id is null;

alter table public.ai_worksheet_mix_rules enable row level security;
revoke all on public.ai_worksheet_mix_rules from public, anon, authenticated, service_role;
grant select on public.ai_worksheet_mix_rules to service_role;

-- Limites comerciais (editáveis no admin, como os restantes billing_settings).
insert into public.billing_settings(key, value, description) values
  ('ai_worksheet_max_questions', 12, 'Máximo de questões numa ficha gerada por IA (Premium)'),
  ('ai_worksheet_daily_per_child', 1, 'Fichas por IA que o responsável pode gerar por dia para cada criança Premium');

-- ---------------------------------------------------------------------------
-- Valores por omissão
-- ---------------------------------------------------------------------------
insert into public.ai_worksheet_mix_rules(school_year, subject_id,
  mc_min, mc_max, tf_min, tf_max, short_min, short_max, open_min, open_max)
values
  -- 1.º–2.º: ainda a aprender a ler/escrever, sem respostas abertas
  (1, null, 45, 55, 20, 30, 20, 30, 0, 0), (2, null, 45, 55, 20, 30, 20, 30, 0, 0),
  -- 3.º–4.º
  (3, null, 40, 50, 25, 30, 15, 20, 0, 10), (4, null, 40, 50, 25, 30, 15, 20, 0, 10),
  -- 5.º–9.º: 40–50 % escolha múltipla, 25–30 % V/F, 10–15 % completar, o resto aberta
  (5, null, 40, 50, 25, 30, 10, 15, 5, 25), (6, null, 40, 50, 25, 30, 10, 15, 5, 25),
  (7, null, 40, 50, 25, 30, 10, 15, 5, 25), (8, null, 40, 50, 25, 30, 10, 15, 5, 25),
  (9, null, 40, 50, 25, 30, 10, 15, 5, 25);

-- Português e História nos 7.º–9.º: mais respostas abertas.
insert into public.ai_worksheet_mix_rules(school_year, subject_id,
  mc_min, mc_max, tf_min, tf_max, short_min, short_max, open_min, open_max)
select y, s.id, 20, 30, 15, 20, 10, 15, 30, 45
  from generate_series(7, 9) y
  join public.subjects s on lower(s.name) similar to '(portugu|hist)%';

-- Matemática nos 5.º–9.º: sobretudo escolha múltipla.
insert into public.ai_worksheet_mix_rules(school_year, subject_id,
  mc_min, mc_max, tf_min, tf_max, short_min, short_max, open_min, open_max)
select y, s.id, 50, 60, 15, 25, 15, 20, 0, 10
  from generate_series(5, 9) y
  join public.subjects s on lower(s.name) like 'matem%';

-- ---------------------------------------------------------------------------
-- Resolução e administração
-- ---------------------------------------------------------------------------
create function public.ai_mix_rule(p_school_year integer, p_subject_id uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'schoolYear', r.school_year, 'subjectId', r.subject_id,
    'mc', jsonb_build_array(r.mc_min, r.mc_max), 'tf', jsonb_build_array(r.tf_min, r.tf_max),
    'short', jsonb_build_array(r.short_min, r.short_max), 'open', jsonb_build_array(r.open_min, r.open_max))
  from public.ai_worksheet_mix_rules r
  where r.school_year = p_school_year and (r.subject_id = p_subject_id or r.subject_id is null)
  order by (r.subject_id is null)
  limit 1;
$$;

create function public.admin_list_ai_mix_rules()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', r.id, 'schoolYear', r.school_year, 'subjectId', r.subject_id, 'subjectName', s.name,
    'mc', jsonb_build_array(r.mc_min, r.mc_max), 'tf', jsonb_build_array(r.tf_min, r.tf_max),
    'short', jsonb_build_array(r.short_min, r.short_max), 'open', jsonb_build_array(r.open_min, r.open_max),
    'updatedAt', r.updated_at) order by r.school_year, (r.subject_id is not null), s.name), '[]'::jsonb)
  from public.ai_worksheet_mix_rules r left join public.subjects s on s.id = r.subject_id;
$$;

-- p_subject_id nulo = regra por omissão do ano. p_ranges: {"mc":[min,max],"tf":[..],"short":[..],"open":[..]}
create function public.admin_save_ai_mix_rule(p_school_year integer, p_subject_id uuid, p_ranges jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if p_school_year not between 1 and 9 or jsonb_typeof(p_ranges) is distinct from 'object' then
    raise exception using message = 'INVALID_REQUEST', errcode = 'P0001';
  end if;
  begin
    if p_subject_id is null then
      insert into public.ai_worksheet_mix_rules(school_year, subject_id, mc_min, mc_max, tf_min, tf_max,
        short_min, short_max, open_min, open_max)
      values (p_school_year, null,
        (p_ranges->'mc'->>0)::smallint, (p_ranges->'mc'->>1)::smallint,
        (p_ranges->'tf'->>0)::smallint, (p_ranges->'tf'->>1)::smallint,
        (p_ranges->'short'->>0)::smallint, (p_ranges->'short'->>1)::smallint,
        (p_ranges->'open'->>0)::smallint, (p_ranges->'open'->>1)::smallint)
      on conflict (school_year) where subject_id is null do update set
        mc_min = excluded.mc_min, mc_max = excluded.mc_max, tf_min = excluded.tf_min, tf_max = excluded.tf_max,
        short_min = excluded.short_min, short_max = excluded.short_max,
        open_min = excluded.open_min, open_max = excluded.open_max, updated_at = now()
      returning id into v_id;
    else
      insert into public.ai_worksheet_mix_rules(school_year, subject_id, mc_min, mc_max, tf_min, tf_max,
        short_min, short_max, open_min, open_max)
      values (p_school_year, p_subject_id,
        (p_ranges->'mc'->>0)::smallint, (p_ranges->'mc'->>1)::smallint,
        (p_ranges->'tf'->>0)::smallint, (p_ranges->'tf'->>1)::smallint,
        (p_ranges->'short'->>0)::smallint, (p_ranges->'short'->>1)::smallint,
        (p_ranges->'open'->>0)::smallint, (p_ranges->'open'->>1)::smallint)
      on conflict (school_year, subject_id) where subject_id is not null do update set
        mc_min = excluded.mc_min, mc_max = excluded.mc_max, tf_min = excluded.tf_min, tf_max = excluded.tf_max,
        short_min = excluded.short_min, short_max = excluded.short_max,
        open_min = excluded.open_min, open_max = excluded.open_max, updated_at = now()
      returning id into v_id;
    end if;
  exception when check_violation or invalid_text_representation or null_value_not_allowed
    or numeric_value_out_of_range or foreign_key_violation then
    raise exception using message = 'INVALID_MIX_RULE', errcode = 'P0001';
  end;
  return jsonb_build_object('id', v_id);
end;
$$;

-- Só apaga regras específicas; a regra por omissão de cada ano tem de existir sempre.
create function public.admin_delete_ai_mix_rule(p_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  delete from public.ai_worksheet_mix_rules where id = p_id and subject_id is not null;
end;
$$;

revoke all on function public.ai_mix_rule(integer, uuid), public.admin_list_ai_mix_rules(),
  public.admin_save_ai_mix_rule(integer, uuid, jsonb), public.admin_delete_ai_mix_rule(uuid)
  from public, anon, authenticated;
grant execute on function public.ai_mix_rule(integer, uuid), public.admin_list_ai_mix_rules(),
  public.admin_save_ai_mix_rule(integer, uuid, jsonb), public.admin_delete_ai_mix_rule(uuid)
  to service_role;

notify pgrst, 'reload schema';
commit;

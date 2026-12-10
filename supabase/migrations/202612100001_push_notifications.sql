-- Notificações push (FCM): tokens de dispositivo, preferências por categoria e registo de envios.
-- Regras:
--   * só responsáveis (auth.users) têm tokens; crianças nunca recebem push;
--   * um token pertence a um só utilizador: se outro utilizador o registar no mesmo
--     dispositivo, o token muda de dono;
--   * categorias são texto livre validado por formato (ex.: ficha_concluida,
--     revisoes_pendentes); a lista válida vive na Edge Function, por isso categorias
--     novas não exigem migration. Sem linha de preferência = ativa;
--   * notification_log serve de histórico e de deduplicação (dedupe_key único por
--     utilizador), para limitar spam e evitar envios repetidos.
-- Tal como nas convites/billing, as tabelas ficam fechadas e o acesso é por funções
-- chamadas pelas Edge Functions (service_role).
begin;

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  token text not null unique check (char_length(token) between 20 and 4096),
  platform text not null check (platform in ('android', 'ios')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens(user_id);

create table public.notification_preferences (
  user_id uuid not null references auth.users(id) on delete cascade,
  category text not null check (category ~ '^[a-z][a-z0-9_]{0,39}$'),
  enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  primary key (user_id, category)
);

create table public.notification_log (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  family_id uuid references public.families(id) on delete set null,
  category text not null check (category ~ '^[a-z][a-z0-9_]{0,39}$'),
  dedupe_key text check (dedupe_key is null or char_length(dedupe_key) between 1 and 200),
  created_at timestamptz not null default now()
);
create unique index notification_log_dedupe_idx
  on public.notification_log(user_id, dedupe_key) where dedupe_key is not null;
create index notification_log_user_category_idx
  on public.notification_log(user_id, category, created_at desc);

alter table public.device_tokens enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.notification_log enable row level security;
revoke all on public.device_tokens, public.notification_preferences, public.notification_log
  from public, anon, authenticated, service_role;

-- Regista (ou atualiza) o token de um dispositivo para o responsável.
create function public.notification_register_device(p_user_id uuid, p_token text, p_platform text)
returns void
language sql
security definer
set search_path = public
as $$
  insert into public.device_tokens (user_id, token, platform)
  values (p_user_id, p_token, p_platform)
  on conflict (token) do update
    set user_id = excluded.user_id,
        platform = excluded.platform,
        updated_at = now(),
        last_seen_at = now();
$$;

-- Remove o token (logout ou push desligado no dispositivo).
create function public.notification_unregister_device(p_user_id uuid, p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  delete from public.device_tokens where user_id = p_user_id and token = p_token;
$$;

-- Remove tokens que o FCM declarou inválidos (UNREGISTERED / INVALID_ARGUMENT).
create function public.notification_prune_tokens(p_tokens text[])
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare v_count integer;
begin
  delete from public.device_tokens where token = any(p_tokens);
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

create function public.notification_set_preference(p_user_id uuid, p_category text, p_enabled boolean)
returns void
language sql
security definer
set search_path = public
as $$
  insert into public.notification_preferences (user_id, category, enabled)
  values (p_user_id, p_category, p_enabled)
  on conflict (user_id, category) do update
    set enabled = excluded.enabled, updated_at = now();
$$;

create function public.notification_get_preferences(p_user_id uuid)
returns table (category text, enabled boolean)
language sql
stable
security definer
set search_path = public
as $$
  select category, enabled from public.notification_preferences where user_id = p_user_id;
$$;

-- Destinatários de uma categoria numa família: um registo por token, só de
-- responsáveis ativos que não desativaram a categoria.
create function public.notification_targets(p_family_id uuid, p_category text)
returns table (user_id uuid, token text, platform text)
language sql
stable
security definer
set search_path = public
as $$
  select m.adult_user_id, t.token, t.platform
  from public.family_members m
  join public.device_tokens t on t.user_id = m.adult_user_id
  left join public.notification_preferences p
    on p.user_id = m.adult_user_id and p.category = p_category
  where m.family_id = p_family_id
    and m.status = 'active'
    and coalesce(p.enabled, true);
$$;

-- Reserva um envio: devolve true se pode enviar, false se já foi enviado com a mesma
-- dedupe_key (ou, com p_min_interval, se houve envio da categoria dentro do intervalo).
create function public.notification_claim(
  p_user_id uuid,
  p_family_id uuid,
  p_category text,
  p_dedupe_key text default null,
  p_min_interval interval default null
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare v_id uuid;
begin
  if p_min_interval is not null and exists (
    select 1 from public.notification_log
    where user_id = p_user_id and category = p_category
      and created_at > now() - p_min_interval
  ) then
    return false;
  end if;
  insert into public.notification_log (user_id, family_id, category, dedupe_key)
  values (p_user_id, p_family_id, p_category, p_dedupe_key)
  on conflict do nothing
  returning id into v_id;
  return v_id is not null;
end;
$$;

-- Contexto para a mensagem de "ficha concluída": família, alcunha da criança e título.
create function public.notification_attempt_context(p_attempt_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'familyId', c.family_id,
    'childName', c.display_name,
    'title', w.title)
  from public.worksheet_attempts a
  join public.children c on c.id = a.child_id
  join public.worksheet_versions v on v.id = a.worksheet_version_id
  join public.worksheets w on w.id = v.worksheet_id
  where a.id = p_attempt_id;
$$;

revoke all on function
  public.notification_attempt_context(uuid),
  public.notification_register_device(uuid,text,text),
  public.notification_unregister_device(uuid,text),
  public.notification_prune_tokens(text[]),
  public.notification_set_preference(uuid,text,boolean),
  public.notification_get_preferences(uuid),
  public.notification_targets(uuid,text),
  public.notification_claim(uuid,uuid,text,text,interval)
  from public, anon, authenticated;
grant execute on function
  public.notification_attempt_context(uuid),
  public.notification_register_device(uuid,text,text),
  public.notification_unregister_device(uuid,text),
  public.notification_prune_tokens(text[]),
  public.notification_set_preference(uuid,text,boolean),
  public.notification_get_preferences(uuid),
  public.notification_targets(uuid,text),
  public.notification_claim(uuid,uuid,text,text,interval)
  to service_role;

commit;

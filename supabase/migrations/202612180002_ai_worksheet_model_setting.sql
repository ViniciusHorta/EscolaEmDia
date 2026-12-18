-- Modelo Gemini das fichas por IA dos responsáveis, editável no admin (a chave continua só nos segredos).
begin;

create table public.app_text_settings (
  key text primary key check (key ~ '^[a-z0-9_]{1,60}$'),
  value text not null check (char_length(value) <= 100),
  updated_at timestamptz not null default now()
);
alter table public.app_text_settings enable row level security;
revoke all on public.app_text_settings from public, anon, authenticated, service_role;
grant select on public.app_text_settings to service_role;

insert into public.app_text_settings(key, value) values ('ai_worksheet_model', 'gemini-3.5-flash-lite');

-- Para a Edge Function: modelo configurado (nulo se não houver).
create function public.ai_worksheet_model()
returns text language sql stable security definer set search_path = '' as $$
  select value from public.app_text_settings where key = 'ai_worksheet_model'
$$;

create function public.admin_get_ai_model()
returns text language sql stable security definer set search_path = '' as $$
  select value from public.app_text_settings where key = 'ai_worksheet_model'
$$;

create function public.admin_set_ai_model(p_model text)
returns text language plpgsql security definer set search_path = '' as $$
declare v_model text := btrim(coalesce(p_model, ''));
begin
  if v_model !~ '^[A-Za-z0-9][A-Za-z0-9._-]{1,79}$' then
    raise exception using message = 'INVALID_MODEL', errcode = 'P0001',
      detail = 'Usa só letras, números, ponto, hífen e sublinhado (ex.: gemini-3.5-flash-lite).';
  end if;
  insert into public.app_text_settings(key, value) values ('ai_worksheet_model', v_model)
    on conflict (key) do update set value = excluded.value, updated_at = now();
  return v_model;
end;
$$;

revoke all on function public.ai_worksheet_model(), public.admin_get_ai_model(), public.admin_set_ai_model(text)
  from public, anon, authenticated;
grant execute on function public.ai_worksheet_model(), public.admin_get_ai_model(), public.admin_set_ai_model(text)
  to service_role;

notify pgrst, 'reload schema';
commit;

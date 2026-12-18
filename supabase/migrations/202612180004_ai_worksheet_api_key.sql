-- Chave da API Gemini configurável no admin (alternativa ao segredo GEMINI_API_KEY do servidor).
-- Só o service_role lê a tabela; o admin só escreve e vê se está configurada e os últimos 4 caracteres.
begin;

create table public.app_secret_settings (
  key text primary key check (key ~ '^[a-z0-9_]{1,60}$'),
  value text not null check (char_length(value) between 20 and 200),
  updated_at timestamptz not null default now()
);
alter table public.app_secret_settings enable row level security;
revoke all on public.app_secret_settings from public, anon, authenticated, service_role;
grant select on public.app_secret_settings to service_role;

-- Para a Edge Function: chave guardada no admin (nula se não houver).
create function public.ai_worksheet_api_key()
returns text language sql stable security definer set search_path = '' as $$
  select value from public.app_secret_settings where key = 'gemini_api_key'
$$;

create function public.admin_ai_api_key_status()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce((select jsonb_build_object('configured', true, 'last4', right(value, 4), 'updatedAt', updated_at)
    from public.app_secret_settings where key = 'gemini_api_key'), jsonb_build_object('configured', false))
$$;

-- p_key vazio apaga a chave guardada (volta a valer o segredo do servidor).
create function public.admin_set_ai_api_key(p_key text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_key text := btrim(coalesce(p_key, ''));
begin
  if v_key = '' then
    delete from public.app_secret_settings where key = 'gemini_api_key';
  elsif v_key !~ '^[A-Za-z0-9_-]{20,200}$' then
    raise exception using message = 'INVALID_API_KEY', errcode = 'P0001',
      detail = 'A chave só pode ter letras, números, hífen e sublinhado (20 a 200 caracteres).';
  else
    insert into public.app_secret_settings(key, value) values ('gemini_api_key', v_key)
      on conflict (key) do update set value = excluded.value, updated_at = now();
  end if;
  return public.admin_ai_api_key_status();
end;
$$;

revoke all on function public.ai_worksheet_api_key(), public.admin_ai_api_key_status(), public.admin_set_ai_api_key(text)
  from public, anon, authenticated;
grant execute on function public.ai_worksheet_api_key(), public.admin_ai_api_key_status(), public.admin_set_ai_api_key(text)
  to service_role;

notify pgrst, 'reload schema';
commit;

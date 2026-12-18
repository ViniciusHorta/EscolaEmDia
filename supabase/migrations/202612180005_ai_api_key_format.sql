-- Aceita chaves com ponto (formato novo do Google, ex.: AQ.xxxx) e ignora aspas e espaços à volta.
begin;

create or replace function public.admin_set_ai_api_key(p_key text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_key text := btrim(coalesce(p_key, ''), E' \t\r\n"''');
begin
  if v_key = '' then
    delete from public.app_secret_settings where key = 'gemini_api_key';
  elsif v_key !~ '^[A-Za-z0-9_.-]{20,200}$' then
    raise exception using message = 'A chave só pode ter letras, números, ponto, hífen e sublinhado (20 a 200 caracteres), sem espaços.',
      errcode = 'P0001';
  else
    insert into public.app_secret_settings(key, value) values ('gemini_api_key', v_key)
      on conflict (key) do update set value = excluded.value, updated_at = now();
  end if;
  return public.admin_ai_api_key_status();
end;
$$;

notify pgrst, 'reload schema';
commit;

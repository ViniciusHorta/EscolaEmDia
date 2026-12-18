-- Modelo de reserva das fichas por IA: usado quando o principal está sobrecarregado ou sem quota.
begin;

insert into public.app_text_settings(key, value) values ('ai_worksheet_fallback_model', 'gemini-3.1-flash-lite');

create function public.ai_worksheet_fallback_model()
returns text language sql stable security definer set search_path = '' as $$
  select nullif(value, '') from public.app_text_settings where key = 'ai_worksheet_fallback_model'
$$;

drop function public.admin_get_ai_model();
drop function public.admin_set_ai_model(text);

create function public.admin_get_ai_models()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'model', (select value from public.app_text_settings where key = 'ai_worksheet_model'),
    'fallback', (select value from public.app_text_settings where key = 'ai_worksheet_fallback_model'))
$$;

-- p_fallback vazio = sem modelo de reserva.
create function public.admin_set_ai_models(p_model text, p_fallback text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_model text := btrim(coalesce(p_model, '')); v_fallback text := btrim(coalesce(p_fallback, ''));
begin
  if v_model !~ '^[A-Za-z0-9][A-Za-z0-9._-]{1,79}$'
    or (v_fallback <> '' and v_fallback !~ '^[A-Za-z0-9][A-Za-z0-9._-]{1,79}$') then
    raise exception using message = 'INVALID_MODEL', errcode = 'P0001',
      detail = 'Usa só letras, números, ponto, hífen e sublinhado (ex.: gemini-3.5-flash-lite).';
  end if;
  insert into public.app_text_settings(key, value) values ('ai_worksheet_model', v_model)
    on conflict (key) do update set value = excluded.value, updated_at = now();
  insert into public.app_text_settings(key, value) values ('ai_worksheet_fallback_model', v_fallback)
    on conflict (key) do update set value = excluded.value, updated_at = now();
  return public.admin_get_ai_models();
end;
$$;

revoke all on function public.ai_worksheet_fallback_model(), public.admin_get_ai_models(), public.admin_set_ai_models(text, text)
  from public, anon, authenticated;
grant execute on function public.ai_worksheet_fallback_model(), public.admin_get_ai_models(), public.admin_set_ai_models(text, text)
  to service_role;

notify pgrst, 'reload schema';
commit;

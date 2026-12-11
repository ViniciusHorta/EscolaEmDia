-- Lembrete de engajamento: lembra o responsável de montar uma ficha.
-- Regras (editáveis no admin, aba «Avisos», tabela notification_settings):
--   * corre 1 vez por dia, à hora configurada (Europe/Lisbon);
--   * só avisa famílias sem fichas disponibilizadas há N dias (e criadas há mais de N dias);
--   * no máximo 1 lembrete a cada M dias por responsável;
--   * para depois de K lembretes seguidos sem que a família monte uma ficha;
--   * só famílias com pelo menos uma criança que possa fazer fichas (vaga gratuita ou Premium).
-- Agendamento: pg_cron corre de hora a hora e chama a Edge Function `engagement-reminders`
-- por pg_net. O URL e o segredo ficam no Vault (por ambiente, nunca no git):
--   select vault.create_secret('https://<ref>.supabase.co/functions/v1/engagement-reminders', 'engagement_cron_url');
--   select vault.create_secret('<segredo>', 'engagement_cron_secret');   -- = secret CRON_SECRET da função
begin;

create extension if not exists pg_cron;
create extension if not exists pg_net;

create table public.notification_settings (
  key text primary key check (key ~ '^[a-z_]+$'),
  value integer not null check (value >= 0),
  description text not null,
  updated_at timestamptz not null default now()
);
insert into public.notification_settings(key, value, description) values
  ('engagement_enabled',          1,  'Lembrete de engajamento ligado (1) ou desligado (0)'),
  ('engagement_hour_lisbon',      18, 'Hora do envio diário (0–23, hora de Lisboa)'),
  ('engagement_inactive_days',    3,  'Dias sem montar uma ficha antes do 1.º lembrete'),
  ('engagement_min_interval_days',3,  'Dias mínimos entre lembretes ao mesmo responsável'),
  ('engagement_max_unanswered',   3,  'Lembretes seguidos sem resposta antes de parar');
alter table public.notification_settings enable row level security;
revoke all on public.notification_settings from public, anon, authenticated, service_role;

create function public.notification_setting(p_key text)
returns integer language sql stable security definer set search_path = '' as $$
  select value from public.notification_settings where key = p_key;
$$;

create function public.admin_notification_setting_bounds(p_key text)
returns int4range language sql immutable set search_path = '' as $$
  select case p_key
    when 'engagement_enabled' then int4range(0, 1, '[]')
    when 'engagement_hour_lisbon' then int4range(0, 23, '[]')
    when 'engagement_inactive_days' then int4range(1, 30, '[]')
    when 'engagement_min_interval_days' then int4range(1, 30, '[]')
    when 'engagement_max_unanswered' then int4range(1, 10, '[]')
  end
$$;

create function public.admin_list_notification_settings()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('key', s.key, 'value', s.value, 'description', s.description,
      'updatedAt', s.updated_at,
      'min', lower(public.admin_notification_setting_bounds(s.key)),
      'max', upper(public.admin_notification_setting_bounds(s.key)) - 1) order by s.key), '[]'::jsonb)
  from public.notification_settings s;
$$;

create function public.admin_set_notification_setting(p_key text, p_value integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_old integer;
  v_bounds int4range := public.admin_notification_setting_bounds(p_key);
begin
  select value into v_old from public.notification_settings where key = p_key for update;
  if not found or v_bounds is null then raise exception using message = 'SETTING_NOT_FOUND', errcode = 'P0001'; end if;
  if p_value is null or not v_bounds @> p_value then
    raise exception using message = 'SETTING_OUT_OF_RANGE', errcode = 'P0001',
      detail = format('Valores permitidos: %s a %s.', lower(v_bounds), upper(v_bounds) - 1);
  end if;
  if p_value = v_old then return jsonb_build_object('key', p_key, 'value', v_old, 'changed', false); end if;
  update public.notification_settings set value = p_value, updated_at = now() where key = p_key;
  return jsonb_build_object('key', p_key, 'value', p_value, 'changed', true);
end;
$$;

-- Plano de envio: definições + famílias a avisar. Com p_ignore_hour, ignora a hora e o interruptor
-- (usado no «pré-visualizar» do admin). A Edge Function envia; esta função só decide.
create function public.engagement_reminder_plan(p_ignore_hour boolean default false)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  v_enabled boolean := coalesce(public.notification_setting('engagement_enabled'), 0) = 1;
  v_hour integer := coalesce(public.notification_setting('engagement_hour_lisbon'), 18);
  v_inactive integer := coalesce(public.notification_setting('engagement_inactive_days'), 3);
  v_interval integer := coalesce(public.notification_setting('engagement_min_interval_days'), 3);
  v_max integer := coalesce(public.notification_setting('engagement_max_unanswered'), 3);
  v_now_hour integer := extract(hour from now() at time zone 'Europe/Lisbon')::integer;
  v_run boolean;
  v_families jsonb;
begin
  v_run := p_ignore_hour or (v_enabled and v_now_hour = v_hour);
  if not v_run then
    return jsonb_build_object('enabled', v_enabled, 'runNow', false, 'hourLisbon', v_hour,
      'nowHourLisbon', v_now_hour, 'minIntervalHours', v_interval * 24 - 1, 'families', '[]'::jsonb);
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('familyId', x.id, 'childNames', x.names)), '[]'::jsonb)
    into v_families
  from (
    select f.id,
      (select jsonb_agg(c.display_name order by c.created_at) from public.children c where c.family_id = f.id) as names,
      (select max(a.assigned_at) from public.worksheet_assignments a
        join public.children c3 on c3.id = a.child_id where c3.family_id = f.id) as last_assigned
    from public.families f
    where f.status = 'active'
      and f.created_at < now() - make_interval(days => v_inactive)
      -- pelo menos uma criança que possa fazer fichas (vaga gratuita ou Premium vivo)
      and exists (
        select 1 from public.children c2 where c2.family_id = f.id and (
          exists (select 1 from public.child_free_slots s where s.child_id = c2.id)
          or exists (select 1 from public.child_subscriptions sub where sub.child_id = c2.id
            and sub.status in ('active', 'in_grace')
            and greatest(sub.current_period_end, coalesce(sub.grace_until, sub.current_period_end)) > now())))
  ) x
  where coalesce(x.last_assigned, '-infinity'::timestamptz) < now() - make_interval(days => v_inactive)
    -- ainda sem lembrete dentro do intervalo
    and not exists (
      select 1 from public.notification_log l
      where l.family_id = x.id and l.category = 'lembrete_montar_ficha'
        -- folga de 1 h: o envio de ontem foi gravado segundos depois da hora cheia
        and l.created_at > now() - make_interval(hours => v_interval * 24 - 1))
    -- lembretes seguidos sem resposta: desde a última ficha montada (ou desde a criação da família)
    and (
      select count(distinct l.dedupe_key) from public.notification_log l
      where l.family_id = x.id and l.category = 'lembrete_montar_ficha'
        and l.created_at > coalesce(x.last_assigned, (select created_at from public.families where id = x.id))
    ) < v_max;
  return jsonb_build_object('enabled', v_enabled, 'runNow', true, 'hourLisbon', v_hour,
    'nowHourLisbon', v_now_hour, 'minIntervalHours', v_interval * 24 - 1, 'families', v_families);
end;
$$;

-- Chamada pelo pg_cron de hora a hora: só dispara à hora configurada, com o URL e o segredo do Vault.
create function public.run_engagement_reminders()
returns void language plpgsql security definer set search_path = '' as $$
declare v_url text; v_secret text; v_plan jsonb;
begin
  v_plan := public.engagement_reminder_plan(false);
  if (v_plan->>'runNow')::boolean is not true then return; end if;
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'engagement_cron_url';
  select decrypted_secret into v_secret from vault.decrypted_secrets where name = 'engagement_cron_secret';
  if v_url is null or v_secret is null then return; end if;
  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-cron-secret', v_secret),
    body := '{}'::jsonb);
end;
$$;

select cron.schedule('engagement-reminders', '0 * * * *', 'select public.run_engagement_reminders()');

revoke all on function
  public.notification_setting(text),
  public.admin_notification_setting_bounds(text),
  public.admin_list_notification_settings(),
  public.admin_set_notification_setting(text, integer),
  public.engagement_reminder_plan(boolean),
  public.run_engagement_reminders()
  from public, anon, authenticated;
grant execute on function
  public.notification_setting(text),
  public.admin_list_notification_settings(),
  public.admin_set_notification_setting(text, integer),
  public.engagement_reminder_plan(boolean)
  to service_role;

notify pgrst, 'reload schema';
commit;

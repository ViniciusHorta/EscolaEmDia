-- Admin: histórico de notificações por família e resumo. O log passa a guardar o resultado do envio
-- (tokens entregues ao FCM / recusados), e notification_claim devolve o id da linha para o atualizar.
begin;

alter table public.notification_log
  add column tokens_sent integer check (tokens_sent is null or tokens_sent >= 0),
  add column tokens_failed integer check (tokens_failed is null or tokens_failed >= 0);

-- Passa a devolver o id da linha reservada (null = bloqueado por dedupe/intervalo).
drop function public.notification_claim(uuid, uuid, text, text, interval);
create function public.notification_claim(
  p_user_id uuid,
  p_family_id uuid,
  p_category text,
  p_dedupe_key text default null,
  p_min_interval interval default null
) returns uuid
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
    return null;
  end if;
  insert into public.notification_log (user_id, family_id, category, dedupe_key)
  values (p_user_id, p_family_id, p_category, p_dedupe_key)
  on conflict do nothing
  returning id into v_id;
  return v_id;
end;
$$;

create function public.notification_log_result(p_id uuid, p_sent integer, p_failed integer)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.notification_log set tokens_sent = p_sent, tokens_failed = p_failed where id = p_id;
$$;

-- Histórico de uma família (mais recentes primeiro).
create function public.admin_family_notification_log(p_family_id uuid, p_limit integer default 200)
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x order by (x->>'createdAt') desc), '[]'::jsonb) from (
    select jsonb_build_object(
        'id', l.id, 'createdAt', l.created_at, 'category', l.category,
        'email', u.email, 'tokensSent', l.tokens_sent, 'tokensFailed', l.tokens_failed,
        'dedupeKey', l.dedupe_key) x
      from public.notification_log l
      left join auth.users u on u.id = l.user_id
     where l.family_id = p_family_id
     order by l.created_at desc
     limit least(greatest(coalesce(p_limit, 200), 1), 1000)
  ) t;
$$;

-- Resumo dos últimos 7 dias por categoria, para a aba «Avisos».
create function public.admin_notification_summary()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'category', category, 'notifications', n, 'delivered', delivered, 'failed', failed,
      'last', last_at) order by category), '[]'::jsonb)
  from (
    select category, count(*) as n,
      coalesce(sum(tokens_sent), 0) as delivered, coalesce(sum(tokens_failed), 0) as failed,
      max(created_at) as last_at
    from public.notification_log
    where created_at > now() - interval '7 days'
    group by category
  ) s;
$$;

revoke all on function
  public.notification_claim(uuid, uuid, text, text, interval),
  public.notification_log_result(uuid, integer, integer),
  public.admin_family_notification_log(uuid, integer),
  public.admin_notification_summary()
  from public, anon, authenticated;
grant execute on function
  public.notification_claim(uuid, uuid, text, text, interval),
  public.notification_log_result(uuid, integer, integer),
  public.admin_family_notification_log(uuid, integer),
  public.admin_notification_summary()
  to service_role;

notify pgrst, 'reload schema';
commit;

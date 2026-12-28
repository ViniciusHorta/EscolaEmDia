-- Fichas por IA — o responsável pode descartar um rascunho (ainda não disponibilizado) e gerar outro.
--   * Novo estado 'discarded'. Um rascunho só pode ser descartado enquanto está 'ready'.
--   * O PRIMEIRO descarte de cada «janela» não gasta crédito (refunded = true):
--       - Premium: um por criança em cada dia de faturação (a vaga diária volta);
--       - ficha de experiência (Free): um por família, no total (a ficha de experiência volta).
--     Os descartes seguintes na mesma janela continuam a contar como ficha gerada.
begin;

alter table public.ai_worksheet_requests drop constraint ai_worksheet_requests_status_check;
alter table public.ai_worksheet_requests add constraint ai_worksheet_requests_status_check
  check (status in ('pending','ready','succeeded','failed','discarded'));
alter table public.ai_worksheet_requests add column refunded boolean not null default false;

-- Um descarte reembolsado não conta; um descarte sem reembolso conta como ficha gerada.
create or replace function public.ai_worksheets_today(p_child_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.ai_worksheet_requests r
   where r.child_id = p_child_id and not r.is_trial and r.created_at >= public.billing_day_start()
     and (r.status in ('ready','succeeded') or (r.status = 'discarded' and not r.refunded)
          or (r.status = 'pending' and r.created_at > now() - interval '10 minutes'));
$$;

create or replace function public.ai_worksheet_trial_used(p_family_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.ai_worksheet_requests r
   where r.family_id = p_family_id and r.is_trial
     and (r.status in ('ready','succeeded') or (r.status = 'discarded' and not r.refunded)
          or (r.status = 'pending' and r.created_at > now() - interval '10 minutes'));
$$;

-- O próximo descarte desta ficha seria gratuito? (ainda não houve nenhum na mesma janela)
create function public.ai_worksheet_discard_is_free(p_request_id uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select not exists(
    select 1 from public.ai_worksheet_requests o, public.ai_worksheet_requests r
     where r.id = p_request_id and o.refunded and o.id <> r.id and o.is_trial = r.is_trial
       and case when r.is_trial then o.family_id = r.family_id
                else o.child_id = r.child_id and o.finished_at >= public.billing_day_start() end);
$$;

-- Rascunho: indica também se descartá-lo é gratuito.
create or replace function public.ai_worksheet_get(p_actor_id uuid, p_request_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_req public.ai_worksheet_requests;
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id;
  if not found
    or not exists(select 1 from public.family_members where family_id = v_req.family_id
                  and adult_user_id = p_actor_id and status = 'active')
    or not exists(select 1 from public.families where id = v_req.family_id and status = 'active') then
    return jsonb_build_object('error', 'REQUEST_NOT_FOUND');
  end if;
  return jsonb_build_object('requestId', v_req.id, 'childId', v_req.child_id, 'status', v_req.status,
    'title', v_req.title, 'content', v_req.content, 'mix', v_req.mix, 'createdAt', v_req.created_at,
    'subjectName', (select name from public.subjects where id = v_req.subject_id),
    'topicName', (select name from public.topics where id = v_req.topic_id),
    'contentName', (select name from public.topic_contents where id = v_req.content_id),
    'versionId', v_req.worksheet_version_id,
    'discardFree', v_req.status = 'ready' and public.ai_worksheet_discard_is_free(v_req.id));
end;
$$;

-- Descartar: só o rascunho por disponibilizar. Idempotente.
create function public.ai_worksheet_discard(p_actor_id uuid, p_request_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_req public.ai_worksheet_requests; v_free boolean;
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id for update;
  if not found
    or not exists(select 1 from public.family_members where family_id = v_req.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'REQUEST_NOT_FOUND');
  end if;
  if v_req.status = 'discarded' then
    return jsonb_build_object('requestId', v_req.id, 'refunded', v_req.refunded, 'replay', true);
  end if;
  if v_req.status <> 'ready' then return jsonb_build_object('error', 'NOT_EDITABLE', 'status', v_req.status); end if;
  -- Serializa descartes da mesma criança (dois descartes em simultâneo não podem ser ambos gratuitos).
  perform 1 from public.children where id = v_req.child_id for update;
  v_free := public.ai_worksheet_discard_is_free(v_req.id);
  update public.ai_worksheet_requests set status = 'discarded', refunded = v_free, finished_at = now()
   where id = p_request_id;
  insert into public.family_audit_events(family_id, actor_id, event_type, payload)
    values (v_req.family_id, p_actor_id, 'worksheet.ai_discarded',
      jsonb_build_object('requestId', v_req.id, 'childId', v_req.child_id, 'refunded', v_free, 'trial', v_req.is_trial));
  return jsonb_build_object('requestId', v_req.id, 'refunded', v_free);
end;
$$;

revoke all on function public.ai_worksheet_discard_is_free(uuid), public.ai_worksheet_discard(uuid, uuid)
  from public, anon, authenticated;
grant execute on function public.ai_worksheet_discard_is_free(uuid), public.ai_worksheet_discard(uuid, uuid)
  to service_role;

notify pgrst, 'reload schema';
commit;

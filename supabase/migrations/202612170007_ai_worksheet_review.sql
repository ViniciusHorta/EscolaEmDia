-- Fichas por IA — revisão pelo responsável antes de disponibilizar à criança.
-- Fluxo: pending → ready (gerada, guardada no pedido; o responsável vê e corrige) → succeeded (publicada
-- como ficha privada e atribuída). A vaga do dia é gasta quando a ficha é gerada (já custou uma chamada
-- à IA), por isso 'ready' também conta; só 'failed' a liberta.
begin;

alter table public.ai_worksheet_requests drop constraint ai_worksheet_requests_status_check;
alter table public.ai_worksheet_requests add constraint ai_worksheet_requests_status_check
  check (status in ('pending','ready','succeeded','failed'));
alter table public.ai_worksheet_requests
  add column title text check (title is null or char_length(title) between 1 and 160),
  add column content jsonb,
  add column edited_at timestamptz;

create or replace function public.ai_worksheets_today(p_child_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.ai_worksheet_requests r
   where r.child_id = p_child_id and r.created_at >= public.billing_day_start()
     and (r.status in ('ready','succeeded') or (r.status = 'pending' and r.created_at > now() - interval '10 minutes'));
$$;

-- A IA acabou: guarda o rascunho no pedido (ainda não há ficha nem atribuição).
create function public.ai_worksheet_ready(p_request_id uuid, p_title text, p_content jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_req public.ai_worksheet_requests; v_title text := btrim(coalesce(p_title, ''));
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id for update;
  if not found then return jsonb_build_object('error', 'REQUEST_NOT_FOUND'); end if;
  if v_req.status <> 'pending' then return jsonb_build_object('requestId', v_req.id, 'status', v_req.status, 'replay', true); end if;
  if char_length(v_title) not between 1 and 160 or not public.valid_worksheet_content(p_content) then
    return jsonb_build_object('error', 'INVALID_CONTENT');
  end if;
  update public.ai_worksheet_requests set status = 'ready', title = v_title, content = p_content where id = p_request_id;
  return jsonb_build_object('requestId', p_request_id, 'status', 'ready');
end;
$$;

-- Rascunho para o responsável rever. Só quem pertence à família da criança.
create function public.ai_worksheet_get(p_actor_id uuid, p_request_id uuid)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare v_req public.ai_worksheet_requests; v_child public.children;
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id;
  if not found
    or not exists(select 1 from public.family_members where family_id = v_req.family_id
                  and adult_user_id = p_actor_id and status = 'active')
    or not exists(select 1 from public.families where id = v_req.family_id and status = 'active') then
    return jsonb_build_object('error', 'REQUEST_NOT_FOUND');
  end if;
  select * into v_child from public.children where id = v_req.child_id;
  return jsonb_build_object('requestId', v_req.id, 'childId', v_req.child_id, 'status', v_req.status,
    'title', v_req.title, 'content', v_req.content, 'mix', v_req.mix, 'createdAt', v_req.created_at,
    'subjectName', (select name from public.subjects where id = v_req.subject_id),
    'topicName', (select name from public.topics where id = v_req.topic_id),
    'contentName', (select name from public.topic_contents where id = v_req.content_id),
    'versionId', v_req.worksheet_version_id);
end;
$$;

-- O responsável corrige o rascunho (título, enunciados, opções, respostas certas, perguntas retiradas).
create function public.ai_worksheet_save(p_actor_id uuid, p_request_id uuid, p_title text, p_content jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_req public.ai_worksheet_requests; v_title text := btrim(coalesce(p_title, ''));
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id for update;
  if not found
    or not exists(select 1 from public.family_members where family_id = v_req.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'REQUEST_NOT_FOUND');
  end if;
  if v_req.status <> 'ready' then return jsonb_build_object('error', 'NOT_EDITABLE', 'status', v_req.status); end if;
  if char_length(v_title) not between 1 and 160 or not public.valid_worksheet_content(p_content)
    or jsonb_array_length(p_content->'questions') > public.billing_setting('ai_worksheet_max_questions') then
    return jsonb_build_object('error', 'INVALID_CONTENT');
  end if;
  update public.ai_worksheet_requests set title = v_title, content = p_content, edited_at = now() where id = p_request_id;
  return jsonb_build_object('requestId', p_request_id, 'status', 'ready');
end;
$$;

-- O responsável aprova: cria a ficha privada, publica-a e atribui-a à criança. Idempotente.
create function public.ai_worksheet_publish(p_actor_id uuid, p_request_id uuid, p_written_answer_mode text default 'typed')
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_req public.ai_worksheet_requests; v_child public.children;
  v_worksheet_id uuid; v_version_id uuid; v_assignment_id uuid;
begin
  if p_written_answer_mode is null or p_written_answer_mode not in ('typed','paper') then
    return jsonb_build_object('error', 'INVALID_REQUEST');
  end if;
  select * into v_req from public.ai_worksheet_requests where id = p_request_id for update;
  if not found
    or not exists(select 1 from public.family_members where family_id = v_req.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'REQUEST_NOT_FOUND');
  end if;
  if v_req.status = 'succeeded' then
    return jsonb_build_object('worksheetVersionId', v_req.worksheet_version_id, 'replay', true);
  end if;
  if v_req.status <> 'ready' then return jsonb_build_object('error', 'NOT_EDITABLE', 'status', v_req.status); end if;
  if not public.valid_worksheet_content(v_req.content) then return jsonb_build_object('error', 'INVALID_CONTENT'); end if;
  select * into v_child from public.children where id = v_req.child_id for update;
  if not found then return jsonb_build_object('error', 'CHILD_NOT_FOUND'); end if;
  if public.child_access(v_req.child_id)->>'plan' <> 'premium' then
    return jsonb_build_object('error', 'PREMIUM_REQUIRED');
  end if;

  insert into public.worksheets(subject_id, title, private_child_id)
    values (v_req.subject_id, v_req.title, v_req.child_id) returning id into v_worksheet_id;
  insert into public.worksheet_versions(worksheet_id, version_number, school_year, content_json)
    values (v_worksheet_id, 1, v_child.school_year, v_req.content) returning id into v_version_id;
  insert into public.worksheet_version_topics(worksheet_version_id, topic_id) values (v_version_id, v_req.topic_id);
  update public.worksheet_versions set published_at = now() where id = v_version_id;
  update public.worksheets set status = 'published' where id = v_worksheet_id;

  insert into public.worksheet_assignments(child_id, worksheet_version_id, assigned_by, client_request_id, written_answer_mode)
    values (v_req.child_id, v_version_id, p_actor_id, v_req.id, p_written_answer_mode) returning id into v_assignment_id;
  insert into public.family_audit_events(family_id, actor_id, event_type, payload)
    values (v_req.family_id, p_actor_id, 'worksheet.ai_generated',
      jsonb_build_object('requestId', v_req.id, 'childId', v_req.child_id, 'assignmentId', v_assignment_id,
        'worksheetVersionId', v_version_id, 'mix', v_req.mix, 'edited', v_req.edited_at is not null));
  update public.ai_worksheet_requests set status = 'succeeded', worksheet_version_id = v_version_id,
    finished_at = now() where id = p_request_id;
  return jsonb_build_object('worksheetVersionId', v_version_id, 'worksheetId', v_worksheet_id, 'assignmentId', v_assignment_id);
end;
$$;

drop function public.ai_worksheet_complete(uuid, text, jsonb);

-- Estado: acrescenta o rascunho por rever (mais recente, últimos 7 dias).
create or replace function public.ai_worksheet_status(p_actor_id uuid, p_child_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_child public.children; v_plan text; v_limit integer; v_used integer; v_draft public.ai_worksheet_requests;
begin
  select * into v_child from public.children where id = p_child_id;
  if not found
    or not exists(select 1 from public.families where id = v_child.family_id and status = 'active')
    or not exists(select 1 from public.family_members where family_id = v_child.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'CHILD_NOT_FOUND');
  end if;
  v_plan := public.child_access(p_child_id)->>'plan';
  v_limit := public.billing_setting('ai_worksheet_daily_per_child');
  v_used := public.ai_worksheets_today(p_child_id);
  select * into v_draft from public.ai_worksheet_requests
   where child_id = p_child_id and status = 'ready' and created_at > now() - interval '7 days'
   order by created_at desc limit 1;
  return jsonb_build_object('plan', v_plan, 'schoolYear', v_child.school_year,
    'maxQuestions', public.billing_setting('ai_worksheet_max_questions'),
    'dailyLimit', v_limit, 'usedToday', v_used,
    'available', v_plan = 'premium' and v_used < v_limit,
    'draft', case when v_draft.id is null then null
      else jsonb_build_object('requestId', v_draft.id, 'title', v_draft.title, 'createdAt', v_draft.created_at) end);
end;
$$;

revoke all on function public.ai_worksheet_ready(uuid, text, jsonb), public.ai_worksheet_get(uuid, uuid),
  public.ai_worksheet_save(uuid, uuid, text, jsonb), public.ai_worksheet_publish(uuid, uuid, text)
  from public, anon, authenticated;
grant execute on function public.ai_worksheet_ready(uuid, text, jsonb), public.ai_worksheet_get(uuid, uuid),
  public.ai_worksheet_save(uuid, uuid, text, jsonb), public.ai_worksheet_publish(uuid, uuid, text)
  to service_role;

notify pgrst, 'reload schema';
commit;

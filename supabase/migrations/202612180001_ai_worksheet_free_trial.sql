-- Fichas por IA: uma ficha de experiência para quem está no plano Free (limite editável no admin).
--   * billing_settings.ai_worksheet_free_trial_total: fichas por IA que cada FAMÍLIA Free pode criar no total
--     (0 desliga a experiência). Conta rascunhos e fichas disponibilizadas; as que falham libertam a vaga.
--   * A ficha de experiência é privada, tem access_tier 'free' e respeita o máximo de questões do plano Free
--     (free_max_questions), senão a criança Free não a conseguiria fazer.
--   * Crianças sem vaga gratuita ('locked') continuam sem acesso.
--   * O limite diário dos Premium (ai_worksheet_daily_per_child) já era editável em «Planos e limites».
begin;

insert into public.billing_settings(key, value, description) values
  ('ai_worksheet_free_trial_total', 1, 'Fichas por IA de experiência para cada família no plano Free, no total (0 = desligado)');

create or replace function public.admin_billing_setting_bounds(p_key text)
returns int4range language sql immutable set search_path = '' as $$
  select case p_key
    when 'free_child_slots' then int4range(0, 5, '[]')
    when 'max_premium_children' then int4range(1, 5, '[]')
    when 'free_max_questions' then int4range(1, 100, '[]')
    when 'free_daily_assignments' then int4range(1, 50, '[]')
    when 'free_daily_attempts' then int4range(1, 50, '[]')
    when 'paid_grace_days' then int4range(0, 30, '[]')
    when 'stripe_renewal_leeway_hours' then int4range(0, 168, '[]')
    when 'store_renewal_leeway_hours' then int4range(0, 168, '[]')
    when 'ai_worksheet_max_questions' then int4range(1, 20, '[]')
    when 'ai_worksheet_daily_per_child' then int4range(1, 10, '[]')
    when 'ai_worksheet_free_trial_total' then int4range(0, 10, '[]')
  end
$$;

alter table public.ai_worksheet_requests add column is_trial boolean not null default false;

-- A vaga diária é dos Premium: pedidos de experiência não a gastam.
create or replace function public.ai_worksheets_today(p_child_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.ai_worksheet_requests r
   where r.child_id = p_child_id and not r.is_trial and r.created_at >= public.billing_day_start()
     and (r.status in ('ready','succeeded') or (r.status = 'pending' and r.created_at > now() - interval '10 minutes'));
$$;

-- Fichas de experiência já gastas pela família (todas as datas).
create function public.ai_worksheet_trial_used(p_family_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.ai_worksheet_requests r
   where r.family_id = p_family_id and r.is_trial
     and (r.status in ('ready','succeeded') or (r.status = 'pending' and r.created_at > now() - interval '10 minutes'));
$$;

revoke all on function public.ai_worksheet_trial_used(uuid) from public, anon, authenticated;
grant execute on function public.ai_worksheet_trial_used(uuid) to service_role;

-- Reserva: Premium usa a vaga do dia; Free usa a ficha de experiência (se ainda houver).
create or replace function public.ai_worksheet_reserve(
  p_actor_id uuid, p_child_id uuid, p_subject_id uuid, p_topic_id uuid,
  p_question_count integer, p_mix jsonb, p_request_id uuid,
  p_content_id uuid default null, p_details text default null
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_child public.children; v_topic public.topics; v_req public.ai_worksheet_requests;
  v_plan text; v_trial boolean := false; v_trial_total integer;
  v_max integer; v_limit integer; v_details text := nullif(btrim(coalesce(p_details, '')), '');
begin
  select * into v_child from public.children where id = p_child_id;
  if not found
    or not exists(select 1 from public.families where id = v_child.family_id and status = 'active')
    or not exists(select 1 from public.family_members where family_id = v_child.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'CHILD_NOT_FOUND');
  end if;
  -- A linha da criança bloqueada serializa a contagem.
  select * into v_child from public.children where id = p_child_id for update;

  select * into v_req from public.ai_worksheet_requests where requested_by = p_actor_id and client_request_id = p_request_id;
  if found then
    if v_req.child_id <> p_child_id or v_req.topic_id <> p_topic_id then
      return jsonb_build_object('error', 'REQUEST_CONFLICT');
    end if;
    return jsonb_build_object('requestId', v_req.id, 'status', v_req.status, 'schoolYear', v_child.school_year,
      'worksheetVersionId', v_req.worksheet_version_id, 'replay', true);
  end if;

  v_plan := public.child_access(p_child_id)->>'plan';
  v_max := public.billing_setting('ai_worksheet_max_questions');
  v_trial_total := public.billing_setting('ai_worksheet_free_trial_total');
  if v_plan = 'free' and v_trial_total > 0 then
    v_trial := true;
    v_max := least(v_max, public.billing_setting('free_max_questions'));
  elsif v_plan <> 'premium' then
    return jsonb_build_object('error', 'PREMIUM_REQUIRED');
  end if;
  if p_question_count is null or p_question_count < 1 or p_question_count > v_max
    or jsonb_typeof(p_mix) is distinct from 'object'
    or (v_details is not null and char_length(v_details) > 500) then
    return jsonb_build_object('error', 'INVALID_REQUEST');
  end if;
  select * into v_topic from public.topics where id = p_topic_id;
  if not found or v_topic.archived_at is not null or v_topic.subject_id <> p_subject_id
    or v_topic.school_year <> v_child.school_year then
    return jsonb_build_object('error', 'INVALID_REQUEST');
  end if;
  if p_content_id is not null
    and not exists(select 1 from public.topic_contents where id = p_content_id and topic_id = p_topic_id) then
    return jsonb_build_object('error', 'INVALID_REQUEST');
  end if;
  if v_trial then
    if public.ai_worksheet_trial_used(v_child.family_id) >= v_trial_total then
      return jsonb_build_object('error', 'AI_TRIAL_USED', 'limit', v_trial_total);
    end if;
  else
    v_limit := public.billing_setting('ai_worksheet_daily_per_child');
    if public.ai_worksheets_today(p_child_id) >= v_limit then
      return jsonb_build_object('error', 'AI_DAILY_LIMIT_REACHED', 'limit', v_limit);
    end if;
  end if;

  insert into public.ai_worksheet_requests(family_id, child_id, requested_by, subject_id, topic_id,
      question_count, mix, client_request_id, content_id, details, is_trial)
    values (v_child.family_id, p_child_id, p_actor_id, p_subject_id, p_topic_id,
      p_question_count, p_mix, p_request_id, p_content_id, v_details, v_trial) returning * into v_req;
  return jsonb_build_object('requestId', v_req.id, 'status', 'pending', 'schoolYear', v_child.school_year);
end;
$$;

-- Guardar correções: o máximo de perguntas da ficha de experiência é o do plano Free.
create or replace function public.ai_worksheet_save(p_actor_id uuid, p_request_id uuid, p_title text, p_content jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_req public.ai_worksheet_requests; v_title text := btrim(coalesce(p_title, '')); v_max integer;
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id for update;
  if not found
    or not exists(select 1 from public.family_members where family_id = v_req.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'REQUEST_NOT_FOUND');
  end if;
  if v_req.status <> 'ready' then return jsonb_build_object('error', 'NOT_EDITABLE', 'status', v_req.status); end if;
  v_max := public.billing_setting('ai_worksheet_max_questions');
  if v_req.is_trial then v_max := least(v_max, public.billing_setting('free_max_questions')); end if;
  if char_length(v_title) not between 1 and 160 or not public.valid_worksheet_content(p_content)
    or jsonb_array_length(p_content->'questions') > v_max then
    return jsonb_build_object('error', 'INVALID_CONTENT');
  end if;
  update public.ai_worksheet_requests set title = v_title, content = p_content, edited_at = now() where id = p_request_id;
  return jsonb_build_object('requestId', p_request_id, 'status', 'ready');
end;
$$;

-- Disponibilizar: Premium cria ficha Premium; a experiência Free cria ficha Free (a criança Free só abre fichas Free).
create or replace function public.ai_worksheet_publish(p_actor_id uuid, p_request_id uuid, p_written_answer_mode text default 'typed')
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_req public.ai_worksheet_requests; v_child public.children; v_plan text; v_tier text;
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
  v_plan := public.child_access(v_req.child_id)->>'plan';
  if v_plan = 'premium' then
    v_tier := 'premium';
  elsif v_plan = 'free' and v_req.is_trial then
    v_tier := 'free';
    if jsonb_array_length(v_req.content->'questions') > public.billing_setting('free_max_questions') then
      return jsonb_build_object('error', 'INVALID_CONTENT');
    end if;
  else
    return jsonb_build_object('error', 'PREMIUM_REQUIRED');
  end if;

  insert into public.worksheets(subject_id, title, private_child_id, access_tier)
    values (v_req.subject_id, v_req.title, v_req.child_id, v_tier) returning id into v_worksheet_id;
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
        'worksheetVersionId', v_version_id, 'mix', v_req.mix, 'edited', v_req.edited_at is not null,
        'trial', v_req.is_trial));
  update public.ai_worksheet_requests set status = 'succeeded', worksheet_version_id = v_version_id,
    finished_at = now() where id = p_request_id;
  return jsonb_build_object('worksheetVersionId', v_version_id, 'worksheetId', v_worksheet_id, 'assignmentId', v_assignment_id);
end;
$$;

-- Estado: Premium → vaga diária; Free → ficha de experiência; sem vaga gratuita → indisponível.
create or replace function public.ai_worksheet_status(p_actor_id uuid, p_child_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_child public.children; v_plan text; v_limit integer; v_used integer; v_draft public.ai_worksheet_requests;
  v_trial boolean; v_trial_total integer; v_trial_used integer; v_max integer; v_available boolean;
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
  v_trial_total := public.billing_setting('ai_worksheet_free_trial_total');
  v_trial_used := public.ai_worksheet_trial_used(v_child.family_id);
  v_trial := v_plan = 'free' and v_trial_total > 0;
  v_max := public.billing_setting('ai_worksheet_max_questions');
  if v_trial then v_max := least(v_max, public.billing_setting('free_max_questions')); end if;
  v_available := case when v_plan = 'premium' then v_used < v_limit
                      when v_trial then v_trial_used < v_trial_total else false end;
  select * into v_draft from public.ai_worksheet_requests
   where child_id = p_child_id and status = 'ready' and created_at > now() - interval '7 days'
   order by created_at desc limit 1;
  return jsonb_build_object('plan', v_plan, 'schoolYear', v_child.school_year,
    'maxQuestions', v_max, 'dailyLimit', v_limit, 'usedToday', v_used, 'available', v_available,
    'trial', v_trial, 'trialTotal', v_trial_total, 'trialUsed', v_trial_used,
    'draft', case when v_draft.id is null then null
      else jsonb_build_object('requestId', v_draft.id, 'title', v_draft.title, 'createdAt', v_draft.created_at) end);
end;
$$;

notify pgrst, 'reload schema';
commit;

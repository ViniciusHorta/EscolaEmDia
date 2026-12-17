-- Fichas por IA — conteúdo da grade (opcional) e indicações livres do responsável (opcional).
-- O conteúdo (topic_contents) afina o tema; o texto livre (até 500 caracteres) é enviado ao Gemini
-- como dado, nunca como instrução (o prompt delimita-o e a resposta é sempre validada).
begin;

alter table public.ai_worksheet_requests
  add column content_id uuid references public.topic_contents(id) on delete set null,
  add column details text check (details is null or char_length(details) <= 500);

drop function public.ai_worksheet_reserve(uuid, uuid, uuid, uuid, integer, jsonb, uuid);

create function public.ai_worksheet_reserve(
  p_actor_id uuid, p_child_id uuid, p_subject_id uuid, p_topic_id uuid,
  p_question_count integer, p_mix jsonb, p_request_id uuid,
  p_content_id uuid default null, p_details text default null
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_child public.children; v_topic public.topics; v_req public.ai_worksheet_requests;
  v_max integer; v_limit integer; v_details text := nullif(btrim(coalesce(p_details, '')), '');
begin
  select * into v_child from public.children where id = p_child_id;
  if not found
    or not exists(select 1 from public.families where id = v_child.family_id and status = 'active')
    or not exists(select 1 from public.family_members where family_id = v_child.family_id
                  and adult_user_id = p_actor_id and status = 'active') then
    return jsonb_build_object('error', 'CHILD_NOT_FOUND');
  end if;
  -- A linha da criança bloqueada serializa a contagem diária.
  select * into v_child from public.children where id = p_child_id for update;

  select * into v_req from public.ai_worksheet_requests where requested_by = p_actor_id and client_request_id = p_request_id;
  if found then
    if v_req.child_id <> p_child_id or v_req.topic_id <> p_topic_id then
      return jsonb_build_object('error', 'REQUEST_CONFLICT');
    end if;
    return jsonb_build_object('requestId', v_req.id, 'status', v_req.status, 'schoolYear', v_child.school_year,
      'worksheetVersionId', v_req.worksheet_version_id, 'replay', true);
  end if;

  if public.child_access(p_child_id)->>'plan' <> 'premium' then
    return jsonb_build_object('error', 'PREMIUM_REQUIRED');
  end if;
  v_max := public.billing_setting('ai_worksheet_max_questions');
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
  v_limit := public.billing_setting('ai_worksheet_daily_per_child');
  if public.ai_worksheets_today(p_child_id) >= v_limit then
    return jsonb_build_object('error', 'AI_DAILY_LIMIT_REACHED', 'limit', v_limit);
  end if;

  insert into public.ai_worksheet_requests(family_id, child_id, requested_by, subject_id, topic_id,
      question_count, mix, client_request_id, content_id, details)
    values (v_child.family_id, p_child_id, p_actor_id, p_subject_id, p_topic_id,
      p_question_count, p_mix, p_request_id, p_content_id, v_details) returning * into v_req;
  return jsonb_build_object('requestId', v_req.id, 'status', 'pending', 'schoolYear', v_child.school_year);
end;
$$;

revoke all on function public.ai_worksheet_reserve(uuid, uuid, uuid, uuid, integer, jsonb, uuid, uuid, text)
  from public, anon, authenticated;
grant execute on function public.ai_worksheet_reserve(uuid, uuid, uuid, uuid, integer, jsonb, uuid, uuid, text)
  to service_role;

notify pgrst, 'reload schema';
commit;

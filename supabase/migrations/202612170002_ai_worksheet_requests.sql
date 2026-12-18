-- Fichas geradas por IA para crianças Premium — Fase 2: pedidos, limite diário e fichas privadas.
--
-- * worksheets.private_child_id: ficha que só existe para essa criança. Não aparece no catálogo
--   (as Edge Functions filtram por private_child_id is null) e só pode ser atribuída a essa criança.
--   Sem FK de propósito: se a criança for eliminada a ficha fica órfã, mas continua invisível.
-- * ai_worksheet_requests: um registo por pedido. O limite diário (billing_settings
--   'ai_worksheet_daily_per_child') conta pedidos pendentes e concluídos; os falhados libertam a vaga.
-- * ai_worksheet_reserve / _complete / _fail: chamadas pela Edge Function (service_role).
begin;

alter table public.worksheets add column private_child_id uuid;
create index worksheets_private_child_idx on public.worksheets(private_child_id) where private_child_id is not null;

-- Catálogo: mesma view, com a coluna nova no fim.
create or replace view public.worksheet_catalogue with (security_invoker=true) as
select v.id as version_id,w.id as worksheet_id,w.title,w.status as worksheet_status,w.is_sample,
  w.subject_id,s.name as subject_name,v.school_year,v.version_number,v.published_at,
  jsonb_array_length(v.content_json->'questions') as question_count,
  (select count(*)::integer from jsonb_array_elements(v.content_json->'questions') q where q->>'type' in ('multiple-choice','true_false')) as choice_count,
  (select count(*)::integer from jsonb_array_elements(v.content_json->'questions') q where q->>'type'='written') as written_count,
  array(select t.id from public.worksheet_version_topics vt join public.topics t on t.id=vt.topic_id
    where vt.worksheet_version_id=v.id order by t.id) as topic_ids,
  array(select t.name from public.worksheet_version_topics vt join public.topics t on t.id=vt.topic_id
    where vt.worksheet_version_id=v.id order by t.id) as topic_names,
  not exists(select 1 from public.worksheet_versions newer where newer.worksheet_id=w.id
    and newer.published_at is not null and newer.version_number>v.version_number) as is_latest,
  w.access_tier,
  w.private_child_id
from public.worksheet_versions v join public.worksheets w on w.id=v.worksheet_id
  join public.subjects s on s.id=w.subject_id where v.published_at is not null;

-- Uma ficha privada só pode ser atribuída à criança dona.
create function public.guard_private_worksheet_assignment()
returns trigger language plpgsql security definer set search_path = '' as $$
declare v_owner uuid;
begin
  select w.private_child_id into v_owner from public.worksheet_versions v
    join public.worksheets w on w.id = v.worksheet_id where v.id = new.worksheet_version_id;
  if v_owner is not null and v_owner <> new.child_id then
    raise exception using message = 'WORKSHEET_NOT_FOUND', errcode = 'P0001';
  end if;
  return new;
end;
$$;
create trigger worksheet_assignments_private_guard before insert on public.worksheet_assignments
  for each row execute function public.guard_private_worksheet_assignment();

-- ---------------------------------------------------------------------------
-- Pedidos
-- ---------------------------------------------------------------------------
create table public.ai_worksheet_requests (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references public.families(id) on delete cascade,
  child_id uuid not null references public.children(id) on delete cascade,
  requested_by uuid not null references auth.users(id) on delete cascade,
  subject_id uuid not null references public.subjects(id),
  topic_id uuid not null references public.topics(id),
  question_count smallint not null check (question_count between 1 and 50),
  -- Quantas questões de cada tipo foram sorteadas: {"mc":5,"tf":3,"short":2,"open":2}
  mix jsonb not null check (jsonb_typeof(mix) = 'object'),
  status text not null default 'pending' check (status in ('pending','succeeded','failed')),
  worksheet_version_id uuid references public.worksheet_versions(id),
  error text,
  client_request_id uuid not null,
  created_at timestamptz not null default now(),
  finished_at timestamptz,
  unique (requested_by, client_request_id)
);
create index ai_worksheet_requests_child_day_idx on public.ai_worksheet_requests(child_id, created_at);

alter table public.ai_worksheet_requests enable row level security;
revoke all on public.ai_worksheet_requests from public, anon, authenticated, service_role;
grant select on public.ai_worksheet_requests to service_role;

-- Pedidos pendentes há mais de 10 minutos contam como falhados (a função pode ter caído a meio).
create function public.ai_worksheets_today(p_child_id uuid)
returns integer language sql stable security definer set search_path = '' as $$
  select count(*)::integer from public.ai_worksheet_requests r
   where r.child_id = p_child_id and r.created_at >= public.billing_day_start()
     and (r.status = 'succeeded' or (r.status = 'pending' and r.created_at > now() - interval '10 minutes'));
$$;

-- Reserva a vaga do dia. Devolve {requestId, schoolYear} ou {error, ...}.
create function public.ai_worksheet_reserve(
  p_actor_id uuid, p_child_id uuid, p_subject_id uuid, p_topic_id uuid,
  p_question_count integer, p_mix jsonb, p_request_id uuid
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_child public.children; v_topic public.topics; v_req public.ai_worksheet_requests;
  v_max integer; v_limit integer;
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
    or jsonb_typeof(p_mix) is distinct from 'object' then
    return jsonb_build_object('error', 'INVALID_REQUEST');
  end if;
  select * into v_topic from public.topics where id = p_topic_id;
  if not found or v_topic.archived_at is not null or v_topic.subject_id <> p_subject_id
    or v_topic.school_year <> v_child.school_year then
    return jsonb_build_object('error', 'INVALID_REQUEST');
  end if;
  v_limit := public.billing_setting('ai_worksheet_daily_per_child');
  if public.ai_worksheets_today(p_child_id) >= v_limit then
    return jsonb_build_object('error', 'AI_DAILY_LIMIT_REACHED', 'limit', v_limit);
  end if;

  insert into public.ai_worksheet_requests(family_id, child_id, requested_by, subject_id, topic_id,
      question_count, mix, client_request_id)
    values (v_child.family_id, p_child_id, p_actor_id, p_subject_id, p_topic_id,
      p_question_count, p_mix, p_request_id) returning * into v_req;
  return jsonb_build_object('requestId', v_req.id, 'status', 'pending', 'schoolYear', v_child.school_year);
end;
$$;

-- Cria a ficha privada, publica-a e atribui-a à criança. Idempotente por pedido.
create function public.ai_worksheet_complete(p_request_id uuid, p_title text, p_content jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_req public.ai_worksheet_requests; v_child public.children;
  v_title text := btrim(coalesce(p_title, ''));
  v_worksheet_id uuid; v_version_id uuid; v_assignment_id uuid;
begin
  select * into v_req from public.ai_worksheet_requests where id = p_request_id for update;
  if not found then return jsonb_build_object('error', 'REQUEST_NOT_FOUND'); end if;
  if v_req.status = 'succeeded' then
    return jsonb_build_object('worksheetVersionId', v_req.worksheet_version_id, 'replay', true);
  end if;
  if char_length(v_title) not between 1 and 160 or not public.valid_worksheet_content(p_content) then
    return jsonb_build_object('error', 'INVALID_CONTENT');
  end if;
  select * into v_child from public.children where id = v_req.child_id;
  if not found then return jsonb_build_object('error', 'CHILD_NOT_FOUND'); end if;

  insert into public.worksheets(subject_id, title, private_child_id)
    values (v_req.subject_id, v_title, v_req.child_id) returning id into v_worksheet_id;
  insert into public.worksheet_versions(worksheet_id, version_number, school_year, content_json)
    values (v_worksheet_id, 1, v_child.school_year, p_content) returning id into v_version_id;
  insert into public.worksheet_version_topics(worksheet_version_id, topic_id) values (v_version_id, v_req.topic_id);
  update public.worksheet_versions set published_at = now() where id = v_version_id;
  update public.worksheets set status = 'published' where id = v_worksheet_id;

  insert into public.worksheet_assignments(child_id, worksheet_version_id, assigned_by, client_request_id)
    values (v_req.child_id, v_version_id, v_req.requested_by, v_req.id) returning id into v_assignment_id;
  insert into public.family_audit_events(family_id, actor_id, event_type, payload)
    values (v_req.family_id, v_req.requested_by, 'worksheet.ai_generated',
      jsonb_build_object('requestId', v_req.id, 'childId', v_req.child_id, 'assignmentId', v_assignment_id,
        'worksheetVersionId', v_version_id, 'mix', v_req.mix));

  update public.ai_worksheet_requests set status = 'succeeded', worksheet_version_id = v_version_id,
    finished_at = now() where id = p_request_id;
  return jsonb_build_object('worksheetVersionId', v_version_id, 'worksheetId', v_worksheet_id,
    'assignmentId', v_assignment_id);
end;
$$;

-- Liberta a vaga do dia quando a geração falha.
create function public.ai_worksheet_fail(p_request_id uuid, p_error text)
returns void language sql security definer set search_path = '' as $$
  update public.ai_worksheet_requests set status = 'failed', error = left(p_error, 500), finished_at = now()
   where id = p_request_id and status = 'pending';
$$;

revoke all on function public.guard_private_worksheet_assignment(), public.ai_worksheets_today(uuid),
  public.ai_worksheet_reserve(uuid, uuid, uuid, uuid, integer, jsonb, uuid),
  public.ai_worksheet_complete(uuid, text, jsonb), public.ai_worksheet_fail(uuid, text)
  from public, anon, authenticated;
grant execute on function public.ai_worksheets_today(uuid),
  public.ai_worksheet_reserve(uuid, uuid, uuid, uuid, integer, jsonb, uuid),
  public.ai_worksheet_complete(uuid, text, jsonb), public.ai_worksheet_fail(uuid, text)
  to service_role;

notify pgrst, 'reload schema';
commit;

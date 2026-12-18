-- Fichas geradas por IA (privadas de uma criança) no admin: marcação na listagem e promoção ao catálogo.
-- Quando uma criança é eliminada a ficha fica órfã de propósito: continua privada e invisível, e o admin
-- pode promovê-la ao catálogo Premium.
begin;

create or replace function public.admin_list_worksheets()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x.item order by x.created_at desc), '[]'::jsonb) from (
    select w.created_at, jsonb_build_object(
      'id', w.id, 'title', w.title, 'status', w.status, 'isSample', w.is_sample, 'createdAt', w.created_at,
      'subjectId', w.subject_id, 'subjectName', s.name,
      'accessTier', w.access_tier,
      'privateChildId', w.private_child_id,
      'exceedsFreeLimit', w.access_tier = 'free' and coalesce((select jsonb_array_length(v.content_json->'questions')
          from public.worksheet_versions v where v.worksheet_id = w.id order by v.version_number desc limit 1), 0)
          > public.billing_setting('free_max_questions'),
      'versionCount', (select count(*) from public.worksheet_versions v where v.worksheet_id = w.id),
      'publishedVersionCount', (select count(*) from public.worksheet_versions v where v.worksheet_id = w.id and v.published_at is not null),
      'latest', (select jsonb_build_object(
          'versionId', v.id, 'versionNumber', v.version_number, 'schoolYear', v.school_year, 'publishedAt', v.published_at,
          'questionCount', jsonb_array_length(v.content_json->'questions'),
          'choiceCount', (select count(*) from jsonb_array_elements(v.content_json->'questions') q where q->>'type' = 'multiple-choice'),
          'trueFalseCount', (select count(*) from jsonb_array_elements(v.content_json->'questions') q where q->>'type' = 'true_false'),
          'writtenCount', (select count(*) from jsonb_array_elements(v.content_json->'questions') q where q->>'type' = 'written'),
          'topicIds', coalesce((select jsonb_agg(vt.topic_id) from public.worksheet_version_topics vt where vt.worksheet_version_id = v.id), '[]'::jsonb))
        from public.worksheet_versions v where v.worksheet_id = w.id order by v.version_number desc limit 1),
      'assignmentCount', (select count(*) from public.worksheet_assignments a
          join public.worksheet_versions v on v.id = a.worksheet_version_id where v.worksheet_id = w.id),
      'openReportCount', (select count(*) from public.question_reports r
          join public.worksheet_versions v on v.id = r.worksheet_version_id where v.worksheet_id = w.id and r.status in ('open','in_review'))
    ) as item
    from public.worksheets w join public.subjects s on s.id = w.subject_id
  ) x;
$$;

create or replace function public.admin_get_worksheet(p_id uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'id', w.id, 'title', w.title, 'status', w.status, 'isSample', w.is_sample, 'subjectId', w.subject_id,
    'accessTier', w.access_tier,
    'privateChildId', w.private_child_id,
    'freeMaxQuestions', public.billing_setting('free_max_questions'),
    'versions', coalesce((select jsonb_agg(jsonb_build_object(
        'versionId', v.id, 'versionNumber', v.version_number, 'schoolYear', v.school_year, 'publishedAt', v.published_at,
        'questionCount', jsonb_array_length(v.content_json->'questions')) order by v.version_number desc)
      from public.worksheet_versions v where v.worksheet_id = w.id), '[]'::jsonb),
    'latest', (select jsonb_build_object('versionId', v.id, 'versionNumber', v.version_number, 'schoolYear', v.school_year,
        'publishedAt', v.published_at, 'content', v.content_json,
        'topicIds', coalesce((select jsonb_agg(vt.topic_id) from public.worksheet_version_topics vt where vt.worksheet_version_id = v.id), '[]'::jsonb))
      from public.worksheet_versions v where v.worksheet_id = w.id order by v.version_number desc limit 1)
  ) from public.worksheets w where w.id = p_id;
$$;

-- Promove uma ficha privada ao catálogo: deixa de ser exclusiva da criança. As atribuições existentes mantêm-se.
create function public.admin_promote_private_worksheet(p_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_ws public.worksheets;
begin
  select * into v_ws from public.worksheets where id = p_id for update;
  if not found or v_ws.private_child_id is null then
    raise exception using message = 'WORKSHEET_NOT_FOUND', errcode = 'P0001';
  end if;
  update public.worksheets set private_child_id = null where id = p_id;
  return jsonb_build_object('id', p_id, 'status', v_ws.status, 'accessTier', v_ws.access_tier);
end;
$$;

revoke all on function public.admin_promote_private_worksheet(uuid) from public, anon, authenticated;
grant execute on function public.admin_promote_private_worksheet(uuid) to service_role;

notify pgrst, 'reload schema';
commit;

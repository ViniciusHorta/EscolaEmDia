-- Fichas por IA — estado para o responsável: o app mostra o botão só quando a criança é Premium
-- e ainda tem vaga hoje.
begin;

create function public.ai_worksheet_status(p_actor_id uuid, p_child_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_child public.children; v_plan text; v_limit integer; v_used integer;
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
  return jsonb_build_object('plan', v_plan, 'schoolYear', v_child.school_year,
    'maxQuestions', public.billing_setting('ai_worksheet_max_questions'),
    'dailyLimit', v_limit, 'usedToday', v_used,
    'available', v_plan = 'premium' and v_used < v_limit);
end;
$$;

revoke all on function public.ai_worksheet_status(uuid, uuid) from public, anon, authenticated;
grant execute on function public.ai_worksheet_status(uuid, uuid) to service_role;

notify pgrst, 'reload schema';
commit;

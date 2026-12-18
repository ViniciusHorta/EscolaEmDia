-- Limites das fichas por IA editáveis em «Planos e limites» (admin), com margens seguras.
begin;

create or replace function public.admin_billing_setting_bounds(p_key text)
returns int4range language sql immutable set search_path = '' as $$
  select case p_key
    when 'free_child_slots' then int4range(0, 5, '[]')
    when 'max_premium_children' then int4range(1, 5, '[]')       -- 5 = produtos-vaga criados nas lojas
    when 'free_max_questions' then int4range(1, 100, '[]')
    when 'free_daily_assignments' then int4range(1, 50, '[]')
    when 'free_daily_attempts' then int4range(1, 50, '[]')
    when 'paid_grace_days' then int4range(0, 30, '[]')
    when 'stripe_renewal_leeway_hours' then int4range(0, 168, '[]')
    when 'store_renewal_leeway_hours' then int4range(0, 168, '[]')
    when 'ai_worksheet_max_questions' then int4range(1, 20, '[]')
    when 'ai_worksheet_daily_per_child' then int4range(1, 10, '[]')
  end
$$;

notify pgrst, 'reload schema';
commit;

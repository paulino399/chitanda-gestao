BEGIN;
CREATE VIEW public.v_chitanda_dashboard WITH (security_invoker=true) AS
SELECT f.*,
 (SELECT count(*) FROM public.purchases WHERE status='pending') AS purchases_pending,
 (SELECT count(*) FROM public.sales WHERE status='pending') AS sales_pending,
 (SELECT count(*) FROM public.vehicles WHERE status='available' AND NOT EXISTS (SELECT 1 FROM public.logistics_trips t WHERE t.vehicle_id=vehicles.id AND t.status IN ('in_transit','arrived'))) AS vehicles_available,
 (SELECT count(*) FROM public.logistics_trips WHERE status IN ('in_transit','arrived')) AS trips_active,
 (SELECT count(*) FROM public.employees WHERE is_active) AS employees_active,
 (SELECT coalesce(sum(outstanding_amount),0) FROM public.payrolls WHERE status='open') AS payroll_outstanding,
 (SELECT count(*) FROM public.market_price_observations WHERE status='pending') AS market_prices_pending,
 (SELECT count(*) FROM public.commercial_opportunities WHERE status='approved') AS opportunities_approved,
 (SELECT count(*) FROM public.barter_proposals WHERE status='approved') AS barter_approved,
 (SELECT coalesce(sum(planned_amount),0) FROM public.v_budget_execution) AS budget_planned,
 (SELECT coalesce(sum(executed_amount),0) FROM public.v_budget_execution) AS budget_executed
FROM public.v_finance_overview f WHERE (SELECT public.is_owner());
CREATE VIEW public.v_chitanda_session WITH (security_invoker=true) AS
SELECT id,full_name,role,is_owner,is_active FROM public.profiles WHERE id=(SELECT auth.uid());
REVOKE ALL ON public.v_chitanda_dashboard,public.v_chitanda_session FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.v_chitanda_dashboard,public.v_chitanda_session TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;

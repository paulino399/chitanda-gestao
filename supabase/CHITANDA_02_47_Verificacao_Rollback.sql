WITH checks AS (
SELECT 'communities' AS item,count(*) AS obtained,0::bigint AS expected FROM public.communities
UNION ALL
SELECT 'suppliers' AS item,count(*) AS obtained,0::bigint AS expected FROM public.suppliers
UNION ALL
SELECT 'customers' AS item,count(*) AS obtained,0::bigint AS expected FROM public.customers
UNION ALL
SELECT 'purchases' AS item,count(*) AS obtained,0::bigint AS expected FROM public.purchases
UNION ALL
SELECT 'purchase_items' AS item,count(*) AS obtained,0::bigint AS expected FROM public.purchase_items
UNION ALL
SELECT 'purchase_fundings' AS item,count(*) AS obtained,0::bigint AS expected FROM public.purchase_fundings
UNION ALL
SELECT 'purchase_events' AS item,count(*) AS obtained,0::bigint AS expected FROM public.purchase_events
UNION ALL
SELECT 'stock_batches' AS item,count(*) AS obtained,0::bigint AS expected FROM public.stock_batches
UNION ALL
SELECT 'stock_movements' AS item,count(*) AS obtained,0::bigint AS expected FROM public.stock_movements
UNION ALL
SELECT 'stock_losses' AS item,count(*) AS obtained,0::bigint AS expected FROM public.stock_losses
UNION ALL
SELECT 'stock_inventories' AS item,count(*) AS obtained,0::bigint AS expected FROM public.stock_inventories
UNION ALL
SELECT 'stock_inventory_items' AS item,count(*) AS obtained,0::bigint AS expected FROM public.stock_inventory_items
UNION ALL
SELECT 'sale_prices' AS item,count(*) AS obtained,0::bigint AS expected FROM public.sale_prices
UNION ALL
SELECT 'sales' AS item,count(*) AS obtained,0::bigint AS expected FROM public.sales
UNION ALL
SELECT 'sale_items' AS item,count(*) AS obtained,0::bigint AS expected FROM public.sale_items
UNION ALL
SELECT 'sale_payments' AS item,count(*) AS obtained,0::bigint AS expected FROM public.sale_payments
UNION ALL
SELECT 'sale_receipts' AS item,count(*) AS obtained,0::bigint AS expected FROM public.sale_receipts
UNION ALL
SELECT 'sale_events' AS item,count(*) AS obtained,0::bigint AS expected FROM public.sale_events
UNION ALL
SELECT 'cash_movements' AS item,count(*) AS obtained,0::bigint AS expected FROM public.cash_movements
UNION ALL
SELECT 'expenses' AS item,count(*) AS obtained,0::bigint AS expected FROM public.expenses
UNION ALL
SELECT 'investments' AS item,count(*) AS obtained,0::bigint AS expected FROM public.investments
UNION ALL
SELECT 'purchase_settlements' AS item,count(*) AS obtained,0::bigint AS expected FROM public.purchase_settlements
UNION ALL
SELECT 'cash_transfers' AS item,count(*) AS obtained,0::bigint AS expected FROM public.cash_transfers
UNION ALL
SELECT 'cash_closings' AS item,count(*) AS obtained,0::bigint AS expected FROM public.cash_closings
UNION ALL
SELECT 'vehicles' AS item,count(*) AS obtained,0::bigint AS expected FROM public.vehicles
UNION ALL
SELECT 'logistics_routes' AS item,count(*) AS obtained,0::bigint AS expected FROM public.logistics_routes
UNION ALL
SELECT 'logistics_trips' AS item,count(*) AS obtained,0::bigint AS expected FROM public.logistics_trips
UNION ALL
SELECT 'logistics_trip_costs' AS item,count(*) AS obtained,0::bigint AS expected FROM public.logistics_trip_costs
UNION ALL
SELECT 'vehicle_maintenance' AS item,count(*) AS obtained,0::bigint AS expected FROM public.vehicle_maintenance
UNION ALL
SELECT 'logistics_events' AS item,count(*) AS obtained,0::bigint AS expected FROM public.logistics_events
UNION ALL
SELECT 'employees' AS item,count(*) AS obtained,0::bigint AS expected FROM public.employees
UNION ALL
SELECT 'employment_contracts' AS item,count(*) AS obtained,0::bigint AS expected FROM public.employment_contracts
UNION ALL
SELECT 'employee_attendance' AS item,count(*) AS obtained,0::bigint AS expected FROM public.employee_attendance
UNION ALL
SELECT 'payrolls' AS item,count(*) AS obtained,0::bigint AS expected FROM public.payrolls
UNION ALL
SELECT 'payroll_payments' AS item,count(*) AS obtained,0::bigint AS expected FROM public.payroll_payments
UNION ALL
SELECT 'hr_events' AS item,count(*) AS obtained,0::bigint AS expected FROM public.hr_events
UNION ALL
SELECT 'market_locations' AS item,count(*) AS obtained,0::bigint AS expected FROM public.market_locations
UNION ALL
SELECT 'market_price_observations' AS item,count(*) AS obtained,0::bigint AS expected FROM public.market_price_observations
UNION ALL
SELECT 'seasonal_production' AS item,count(*) AS obtained,0::bigint AS expected FROM public.seasonal_production
UNION ALL
SELECT 'market_competitors' AS item,count(*) AS obtained,0::bigint AS expected FROM public.market_competitors
UNION ALL
SELECT 'commercial_opportunities' AS item,count(*) AS obtained,0::bigint AS expected FROM public.commercial_opportunities
UNION ALL
SELECT 'barter_proposals' AS item,count(*) AS obtained,0::bigint AS expected FROM public.barter_proposals
UNION ALL
SELECT 'barter_items' AS item,count(*) AS obtained,0::bigint AS expected FROM public.barter_items
UNION ALL
SELECT 'cash_accounts',count(*),2 FROM public.cash_accounts
UNION ALL
SELECT 'budget_lines',count(*),7 FROM public.budget_lines
UNION ALL
SELECT 'budget_total',sum(planned_amount)::bigint,500000 FROM public.budget_lines
UNION ALL
SELECT 'warehouses',count(*),1 FROM public.warehouses
UNION ALL
SELECT 'test_users',count(*),0 FROM auth.users WHERE email LIKE '%@example.invalid'
UNION ALL
SELECT 'test_products',count(*),0 FROM public.products WHERE sku LIKE 'TESTE-%'
) SELECT *,CASE WHEN obtained=expected THEN 'OK' ELSE 'REVER' END AS result FROM checks ORDER BY item;

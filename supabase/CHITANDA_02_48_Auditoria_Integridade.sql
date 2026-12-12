-- Diagnóstico de reconciliação, não altera dados.
WITH expected_cash AS (
 SELECT 'purchase_funding' AS typ,id,'out' AS direction,amount,NULL::uuid AS account_id FROM public.purchase_fundings
 UNION ALL SELECT 'sale_receipt',id,'in',amount,NULL FROM public.sale_payments WHERE status='confirmed'
 UNION ALL SELECT 'purchase_return',id,'in',returned_amount,return_account_id FROM public.purchase_settlements WHERE returned_amount>0
 UNION ALL SELECT 'expense',id,'out',amount,account_id FROM public.expenses
 UNION ALL SELECT 'investment',id,'out',amount,account_id FROM public.investments
 UNION ALL SELECT 'transfer',id,'out',amount,from_account_id FROM public.cash_transfers
 UNION ALL SELECT 'transfer',id,'in',amount,to_account_id FROM public.cash_transfers
), issues AS (
 SELECT 'Movimento financeiro ausente/incompatível' AS issue,e.id AS reference_id FROM expected_cash e LEFT JOIN public.cash_movements m ON m.source_type=e.typ AND m.source_id=e.id AND m.direction=e.direction WHERE m.id IS NULL OR m.amount<>e.amount OR (e.account_id IS NOT NULL AND m.account_id<>e.account_id)
 UNION ALL SELECT 'Movimento sem origem',m.id FROM public.cash_movements m WHERE m.source_type NOT IN ('initial_capital','additional_capital') AND NOT EXISTS(SELECT 1 FROM expected_cash e WHERE e.typ=m.source_type AND e.id=m.source_id AND e.direction=m.direction)
 UNION ALL SELECT 'Saldo negativo',account_id FROM public.cash_movements GROUP BY account_id HAVING sum(CASE WHEN direction='in' THEN amount ELSE -amount END)<0
 UNION ALL SELECT 'Stock quantidade/valor',b.id FROM public.stock_batches b LEFT JOIN public.stock_movements m ON m.batch_id=b.id GROUP BY b.id HAVING b.available_quantity<>coalesce(sum(CASE WHEN m.direction='in' THEN m.quantity ELSE -m.quantity END),0) OR b.remaining_value<>coalesce(sum(CASE WHEN m.direction='in' THEN m.total_cost ELSE -m.total_cost END),0)
 UNION ALL SELECT 'Venda pagamentos',s.id FROM public.sales s LEFT JOIN public.sale_payments p ON p.sale_id=s.id AND p.status='confirmed' GROUP BY s.id HAVING s.paid_amount<>coalesce(sum(p.amount),0)
 UNION ALL SELECT 'Venda artigos',s.id FROM public.sales s LEFT JOIN public.sale_items i ON i.sale_id=s.id GROUP BY s.id HAVING s.total_amount<>coalesce(sum(i.total_amount),0) OR s.total_stock_cost<>coalesce(sum(i.stock_cost),0)
 UNION ALL SELECT 'Recibo de venda',p.id FROM public.sale_payments p LEFT JOIN public.sale_receipts r ON r.payment_id=p.id WHERE p.status='confirmed' AND (r.id IS NULL OR r.amount<>p.amount OR r.sale_id<>p.sale_id)
 UNION ALL SELECT 'Acerto de compra',p.id FROM public.purchases p LEFT JOIN public.purchase_settlements s ON s.purchase_id=p.id WHERE (p.status='completed' AND s.id IS NULL) OR (s.id IS NOT NULL AND (p.status<>'completed' OR s.goods_cost+s.logistics_cost+s.other_cost<>p.actual_total_cost))
 UNION ALL SELECT 'Transporte compra',t.id FROM public.logistics_trips t JOIN public.purchases p ON p.id=t.purchase_id LEFT JOIN public.logistics_trip_costs c ON c.trip_id=t.id WHERE t.status='completed' GROUP BY t.id,p.actual_transport_cost HAVING coalesce(sum(c.amount),0)<>p.actual_transport_cost
 UNION ALL SELECT 'Custo logístico',c.id FROM public.logistics_trip_costs c LEFT JOIN public.expenses e ON e.id=c.expense_id WHERE (c.funding_source='purchase_advance' AND c.expense_id IS NOT NULL) OR (c.funding_source='treasury' AND (e.id IS NULL OR e.amount<>c.amount))
 UNION ALL SELECT 'Salário',p.id FROM public.payrolls p LEFT JOIN public.payroll_payments x ON x.payroll_id=p.id GROUP BY p.id HAVING p.paid_amount<>coalesce(sum(x.amount),0)
 UNION ALL SELECT 'Despesa salarial',x.id FROM public.payroll_payments x LEFT JOIN public.expenses e ON e.id=x.expense_id LEFT JOIN public.budget_lines b ON b.id=e.budget_line_id WHERE e.id IS NULL OR e.amount<>x.amount OR b.code IS DISTINCT FROM 'PESSOAL'
 UNION ALL SELECT 'Oportunidade com preço inválido',o.id FROM public.commercial_opportunities o JOIN public.market_price_observations a ON a.id=o.purchase_observation_id JOIN public.market_price_observations b ON b.id=o.sale_observation_id WHERE a.status<>'approved' OR b.status<>'approved' OR a.unit_price<>o.purchase_unit_price OR b.unit_price<>o.sale_unit_price
) SELECT * FROM issues ORDER BY issue,reference_id;

-- Executar separadamente, após instalação. Só leitura.
WITH expected(signature,external,definer) AS (VALUES
 ('public.chitanda_lock_market()',false,false),
 ('public.market_quantity_valid(numeric)',false,false),
 ('public.market_product_unit(uuid)',false,true),
 ('public.register_market_location(text,text,text,uuid,text,text,text,text)',true,true),
 ('public.set_market_location_active(uuid,boolean,text)',true,true),
 ('public.record_market_price(uuid,uuid,uuid,date,text,numeric,text,text)',true,true),
 ('public.review_market_price(uuid,boolean,text)',true,true),
 ('public.record_seasonal_production(uuid,uuid,integer,integer,text,numeric,text,text)',true,true),
 ('public.record_market_competitor(uuid,text,text,date,text,text,text,text,text)',true,true),
 ('public.create_commercial_opportunity(uuid,uuid,uuid,numeric,numeric,numeric,numeric,text)',true,true),
 ('public.review_commercial_opportunity(uuid,text,text)',true,true),
 ('public.create_barter_proposal(uuid,uuid,uuid,jsonb,text)',true,true),
 ('public.review_barter_proposal(uuid,text,text)',true,true)
), tabs(name) AS (VALUES ('market_locations'),('market_price_observations'),('seasonal_production'),('market_competitors'),('commercial_opportunities'),('barter_proposals'),('barter_items')),
views(name) AS (VALUES ('v_market_price_monthly'),('v_market_latest_prices'),('v_seasonal_calendar'),('v_commercial_opportunities'),('v_barter_summary')),
checks AS (
 SELECT 'Total de tabelas' AS verification,count(*) AS obtained,50::bigint AS expected FROM pg_tables WHERE schemaname='public'
 UNION ALL SELECT 'Tabelas com RLS',count(*),50 FROM pg_tables WHERE schemaname='public' AND rowsecurity
 UNION ALL SELECT 'Novas tabelas com RLS',count(*),7 FROM pg_tables t JOIN tabs x ON x.name=t.tablename WHERE t.schemaname='public' AND t.rowsecurity
 UNION ALL SELECT 'Funções válidas',count(*),13 FROM expected e JOIN pg_proc p ON p.oid=to_regprocedure(e.signature) WHERE p.prosecdef=e.definer AND has_function_privilege('authenticated',p.oid,'EXECUTE')=e.external AND NOT has_function_privilege('anon',p.oid,'EXECUTE')
 UNION ALL SELECT 'Vistas válidas',count(*),5 FROM views v JOIN pg_class c ON c.oid=to_regclass('public.'||v.name) WHERE c.relkind='v' AND 'security_invoker=true'=ANY(c.reloptions) AND has_table_privilege('authenticated',c.oid,'SELECT') AND NOT has_table_privilege('anon',c.oid,'SELECT')
 UNION ALL SELECT 'Tabelas com auditoria',count(DISTINCT event_object_table),7 FROM information_schema.triggers WHERE event_object_schema='public' AND trigger_name='trg_audit' AND event_object_table IN (SELECT name FROM tabs)
 UNION ALL SELECT 'Permissões directas indevidas',count(*),0 FROM information_schema.table_privileges WHERE table_schema='public' AND table_name IN (SELECT name FROM tabs UNION ALL SELECT name FROM views) AND grantee IN ('authenticated','anon','PUBLIC') AND (grantee<>'authenticated' OR privilege_type<>'SELECT')
 UNION ALL SELECT 'Tabelas com SELECT autenticado',count(*),7 FROM tabs WHERE has_table_privilege('authenticated',to_regclass('public.'||name),'SELECT')
 UNION ALL SELECT 'Locais',count(*),0 FROM public.market_locations
 UNION ALL SELECT 'Observações',count(*),0 FROM public.market_price_observations
 UNION ALL SELECT 'Produção sazonal',count(*),0 FROM public.seasonal_production
 UNION ALL SELECT 'Concorrentes',count(*),0 FROM public.market_competitors
 UNION ALL SELECT 'Oportunidades',count(*),0 FROM public.commercial_opportunities
 UNION ALL SELECT 'Propostas de troca',count(*),0 FROM public.barter_proposals
 UNION ALL SELECT 'Artigos de troca',count(*),0 FROM public.barter_items
)
SELECT verification,obtained,expected,CASE WHEN obtained=expected THEN 'OK' ELSE 'FALHA' END AS result FROM checks;

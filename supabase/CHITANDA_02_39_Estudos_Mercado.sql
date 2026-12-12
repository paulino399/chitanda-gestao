BEGIN;
-- CHITANDA 2.9: inteligência comercial e propostas de permuta (AOA).
-- Não lança stock, compras, vendas ou dinheiro; execução de permutas requer módulo próprio.
DO $market$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE is_owner AND is_active AND role='admin') THEN RAISE EXCEPTION 'Proprietário activo inexistente.'; END IF;
END;
$market$;

CREATE TABLE public.market_locations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 code text NOT NULL UNIQUE CHECK (btrim(code)<>''),
 name text NOT NULL CHECK (btrim(name)<>''),
 location_type text NOT NULL CHECK (location_type IN ('rural','urban','wholesale','retail','other')),
 community_id uuid REFERENCES public.communities(id) ON DELETE RESTRICT,
 province text NOT NULL CHECK (btrim(province)<>''), municipality text NOT NULL CHECK (btrim(municipality)<>''),
 address text, notes text, is_active boolean NOT NULL DEFAULT true,
 created_by uuid NOT NULL REFERENCES public.profiles(id),
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CHECK (location_type<>'rural' OR community_id IS NOT NULL)
);
CREATE TABLE public.market_price_observations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), request_id uuid NOT NULL UNIQUE,
 location_id uuid NOT NULL REFERENCES public.market_locations(id) ON DELETE RESTRICT,
 product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
 observed_on date NOT NULL, price_type text NOT NULL CHECK (price_type IN ('rural_purchase','wholesale','retail')),
 unit text NOT NULL, unit_price numeric(14,2) NOT NULL CHECK (unit_price>0 AND unit_price::text<>'NaN'),
 source text NOT NULL CHECK (btrim(source)<>''), notes text,
 status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
 recorded_by uuid NOT NULL REFERENCES public.profiles(id), reviewed_by uuid REFERENCES public.profiles(id), reviewed_at timestamptz, decision_note text,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CHECK ((status='pending' AND reviewed_by IS NULL AND reviewed_at IS NULL) OR (status<>'pending' AND reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)),
 CHECK (status<>'rejected' OR nullif(btrim(decision_note),'') IS NOT NULL)
);
CREATE TABLE public.seasonal_production (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), community_id uuid NOT NULL REFERENCES public.communities(id) ON DELETE RESTRICT,
 product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
 reference_year integer NOT NULL CHECK (reference_year BETWEEN 1900 AND 2200),
 month_number integer NOT NULL CHECK (month_number BETWEEN 1 AND 12),
 availability text NOT NULL CHECK (availability IN ('unknown','low','medium','high','unavailable')),
 estimated_quantity numeric(14,3) CHECK (estimated_quantity>=0 AND estimated_quantity::text<>'NaN'), unit text NOT NULL,
 source text NOT NULL CHECK (btrim(source)<>''), notes text,
 recorded_by uuid NOT NULL REFERENCES public.profiles(id),
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 UNIQUE(community_id,product_id,reference_year,month_number,unit)
);
CREATE TABLE public.market_competitors (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), location_id uuid NOT NULL REFERENCES public.market_locations(id) ON DELETE RESTRICT,
 name text NOT NULL CHECK (btrim(name)<>''), business_type text NOT NULL CHECK (btrim(business_type)<>''),
 observed_on date NOT NULL, main_products text, strengths text, weaknesses text, source text NOT NULL CHECK (btrim(source)<>''), notes text,
 recorded_by uuid NOT NULL REFERENCES public.profiles(id), created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.commercial_opportunities (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), request_id uuid NOT NULL UNIQUE,
 product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
 origin_id uuid NOT NULL REFERENCES public.market_locations(id) ON DELETE RESTRICT,
 destination_id uuid NOT NULL REFERENCES public.market_locations(id) ON DELETE RESTRICT,
 purchase_observation_id uuid NOT NULL REFERENCES public.market_price_observations(id) ON DELETE RESTRICT,
 sale_observation_id uuid NOT NULL REFERENCES public.market_price_observations(id) ON DELETE RESTRICT,
 unit text NOT NULL, purchase_quantity numeric(14,3) NOT NULL CHECK (purchase_quantity>0 AND purchase_quantity::text<>'NaN'),
 sale_quantity numeric(14,3) NOT NULL CHECK (sale_quantity>0 AND sale_quantity<=purchase_quantity AND sale_quantity::text<>'NaN'),
 purchase_unit_price numeric(14,2) NOT NULL CHECK (purchase_unit_price>0), sale_unit_price numeric(14,2) NOT NULL CHECK (sale_unit_price>0),
 transport_cost numeric(14,2) NOT NULL CHECK (transport_cost>=0 AND transport_cost::text<>'NaN'), other_cost numeric(14,2) NOT NULL CHECK (other_cost>=0 AND other_cost::text<>'NaN'),
 estimated_cost numeric(28,2) GENERATED ALWAYS AS (round(purchase_quantity*purchase_unit_price,2)+transport_cost+other_cost) STORED,
 estimated_revenue numeric(28,2) GENERATED ALWAYS AS (round(sale_quantity*sale_unit_price,2)) STORED,
 estimated_profit numeric(28,2) GENERATED ALWAYS AS (round(sale_quantity*sale_unit_price,2)-round(purchase_quantity*purchase_unit_price,2)-transport_cost-other_cost) STORED,
 status text NOT NULL DEFAULT 'proposed' CHECK (status IN ('proposed','approved','rejected','cancelled')),
 notes text, decision_note text, reviewed_by uuid REFERENCES public.profiles(id), reviewed_at timestamptz,
 created_by uuid NOT NULL REFERENCES public.profiles(id), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CHECK(origin_id<>destination_id)
);
CREATE TABLE public.barter_proposals (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), request_id uuid NOT NULL UNIQUE,
 supplier_id uuid NOT NULL REFERENCES public.suppliers(id) ON DELETE RESTRICT,
 warehouse_id uuid NOT NULL REFERENCES public.warehouses(id) ON DELETE RESTRICT,
 status text NOT NULL DEFAULT 'proposed' CHECK (status IN ('proposed','approved','rejected','cancelled')),
 notes text, decision_note text, reviewed_by uuid REFERENCES public.profiles(id), reviewed_at timestamptz,
 created_by uuid NOT NULL REFERENCES public.profiles(id), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE public.barter_items (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), proposal_id uuid NOT NULL REFERENCES public.barter_proposals(id) ON DELETE RESTRICT,
 product_id uuid NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
 direction text NOT NULL CHECK (direction IN ('give','receive')), unit text NOT NULL,
 quantity numeric(14,3) NOT NULL CHECK (quantity>0 AND quantity::text<>'NaN'),
 estimated_unit_value numeric(14,2) NOT NULL CHECK (estimated_unit_value>0 AND estimated_unit_value::text<>'NaN'),
 estimated_value numeric(28,2) GENERATED ALWAYS AS (round(quantity*estimated_unit_value,2)) STORED,
 created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(proposal_id,product_id,direction)
);
CREATE INDEX idx_market_prices_product ON public.market_price_observations(product_id,location_id,price_type,observed_on DESC) WHERE status='approved';
CREATE INDEX idx_market_prices_recorder ON public.market_price_observations(recorded_by);
CREATE INDEX idx_market_competitors_location ON public.market_competitors(location_id,observed_on DESC);
CREATE INDEX idx_opportunities_status ON public.commercial_opportunities(status);
CREATE INDEX idx_barter_supplier ON public.barter_proposals(supplier_id);

-- Segurança: tabelas só legíveis pelo proprietário; observações próprias por colaboradores activos.
DO $market$
DECLARE t text;
BEGIN
 FOREACH t IN ARRAY ARRAY['market_locations','market_price_observations','seasonal_production','market_competitors','commercial_opportunities','barter_proposals','barter_items'] LOOP
  EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY',t);
  EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated',t);
  EXECUTE format('GRANT SELECT ON TABLE public.%I TO authenticated',t);
  EXECUTE format('CREATE POLICY market_owner_read ON public.%I FOR SELECT TO authenticated USING ((SELECT public.is_owner()))',t);
  EXECUTE format('CREATE TRIGGER trg_audit AFTER INSERT OR UPDATE OR DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.chitanda_audit_change()',t);
 END LOOP;
 FOREACH t IN ARRAY ARRAY['market_locations','market_price_observations','seasonal_production','commercial_opportunities','barter_proposals'] LOOP
  EXECUTE format('CREATE TRIGGER trg_updated_at BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.chitanda_set_updated_at()',t);
 END LOOP;
END;
$market$;
CREATE POLICY market_staff_locations ON public.market_locations FOR SELECT TO authenticated USING (is_active AND (SELECT public.get_user_role()) IN ('compras','vendas'));
CREATE POLICY market_staff_own_observations ON public.market_price_observations FOR SELECT TO authenticated USING (recorded_by=(SELECT auth.uid()) AND (SELECT public.get_user_role()) IN ('compras','vendas'));

CREATE FUNCTION public.chitanda_lock_market() RETURNS void LANGUAGE plpgsql SET search_path='' AS $market$
BEGIN PERFORM pg_advisory_xact_lock(29001,1); END;
$market$;
CREATE FUNCTION public.market_quantity_valid(p_value numeric) RETURNS boolean LANGUAGE sql IMMUTABLE SET search_path='' AS $market$
 SELECT COALESCE(p_value::text NOT IN ('NaN','Infinity','-Infinity') AND p_value>0 AND p_value=round(p_value,3) AND p_value<100000000000,false);
$market$;
CREATE FUNCTION public.market_product_unit(p_product_id uuid) RETURNS text LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path='' AS $market$
DECLARE u text;
BEGIN
 SELECT p.unit INTO u FROM public.products p JOIN public.product_categories c ON c.id=p.category_id WHERE p.id=p_product_id AND p.is_active AND c.is_active;
 IF NOT FOUND THEN RAISE EXCEPTION 'Produto ou categoria inactiva ou inexistente.'; END IF;
 RETURN u;
END;
$market$;
CREATE FUNCTION public.register_market_location(p_code text,p_name text,p_type text,p_community_id uuid,p_province text,p_municipality text,p_address text,p_notes text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE v_id uuid;
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 PERFORM public.chitanda_lock_market();
 IF p_community_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.communities WHERE id=p_community_id AND is_active AND province=p_province AND municipality=p_municipality) THEN RAISE EXCEPTION 'Comunidade inválida ou localização incompatível.'; END IF;
 INSERT INTO public.market_locations(code,name,location_type,community_id,province,municipality,address,notes,created_by) VALUES(upper(btrim(p_code)),btrim(p_name),p_type,p_community_id,p_province,p_municipality,p_address,p_notes,auth.uid()) RETURNING id INTO v_id;
 RETURN v_id;
END;
$market$;
CREATE FUNCTION public.set_market_location_active(p_location_id uuid,p_active boolean,p_note text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_active IS NULL OR nullif(btrim(p_note),'') IS NULL THEN RAISE EXCEPTION 'Estado e motivo obrigatórios.'; END IF;
 PERFORM public.chitanda_lock_market();
 UPDATE public.market_locations SET is_active=p_active,notes=concat_ws(E'\n',notes,p_note) WHERE id=p_location_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Local de mercado inexistente.'; END IF;
END;
$market$;
CREATE FUNCTION public.record_market_price(p_request_id uuid,p_location_id uuid,p_product_id uuid,p_date date,p_type text,p_price numeric,p_source text,p_notes text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE v_id uuid; u text;
BEGIN
 IF NOT (public.is_owner() OR COALESCE(public.get_user_role() IN ('compras','vendas'),false)) THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_date IS NULL OR p_date>(now() AT TIME ZONE 'Africa/Luanda')::date OR NOT public.finance_amount_valid(p_price) THEN RAISE EXCEPTION 'Data ou preço inválido.'; END IF;
 PERFORM public.chitanda_lock_market();
 IF NOT EXISTS(SELECT 1 FROM public.market_locations WHERE id=p_location_id AND is_active) THEN RAISE EXCEPTION 'Local de mercado inactivo ou inexistente.'; END IF;
 u:=public.market_product_unit(p_product_id);
 INSERT INTO public.market_price_observations(request_id,location_id,product_id,observed_on,price_type,unit,unit_price,source,notes,recorded_by) VALUES(p_request_id,p_location_id,p_product_id,p_date,p_type,u,p_price,p_source,p_notes,auth.uid()) RETURNING id INTO v_id;
 RETURN v_id;
END;
$market$;
CREATE FUNCTION public.review_market_price(p_observation_id uuid,p_approve boolean,p_note text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_approve IS NULL OR nullif(btrim(p_note),'') IS NULL THEN RAISE EXCEPTION 'Decisão e motivo obrigatórios.'; END IF;
 PERFORM public.chitanda_lock_market();
 UPDATE public.market_price_observations SET status=CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END,reviewed_by=auth.uid(),reviewed_at=now(),decision_note=p_note WHERE id=p_observation_id AND status='pending';
 IF NOT FOUND THEN RAISE EXCEPTION 'Observação inexistente ou já analisada.'; END IF;
END;
$market$;
CREATE FUNCTION public.record_seasonal_production(p_community_id uuid,p_product_id uuid,p_year integer,p_month integer,p_availability text,p_quantity numeric,p_source text,p_notes text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE v_id uuid; u text;
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_quantity IS NOT NULL AND p_quantity<>0 AND NOT public.market_quantity_valid(p_quantity) THEN RAISE EXCEPTION 'Quantidade inválida.'; END IF;
 PERFORM public.chitanda_lock_market();
 IF NOT EXISTS(SELECT 1 FROM public.communities WHERE id=p_community_id AND is_active) THEN RAISE EXCEPTION 'Comunidade inválida.'; END IF;
 u:=public.market_product_unit(p_product_id);
 INSERT INTO public.seasonal_production(community_id,product_id,reference_year,month_number,availability,estimated_quantity,unit,source,notes,recorded_by) VALUES(p_community_id,p_product_id,p_year,p_month,p_availability,p_quantity,u,p_source,p_notes,auth.uid()) ON CONFLICT(community_id,product_id,reference_year,month_number,unit) DO UPDATE SET availability=EXCLUDED.availability,estimated_quantity=EXCLUDED.estimated_quantity,source=EXCLUDED.source,notes=EXCLUDED.notes,recorded_by=EXCLUDED.recorded_by RETURNING id INTO v_id;
 RETURN v_id;
END;
$market$;
CREATE FUNCTION public.record_market_competitor(p_location_id uuid,p_name text,p_type text,p_date date,p_products text,p_strengths text,p_weaknesses text,p_source text,p_notes text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE v_id uuid;
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_date IS NULL OR p_date>(now() AT TIME ZONE 'Africa/Luanda')::date THEN RAISE EXCEPTION 'Data inválida.'; END IF;
 PERFORM public.chitanda_lock_market();
 IF NOT EXISTS(SELECT 1 FROM public.market_locations WHERE id=p_location_id AND is_active) THEN RAISE EXCEPTION 'Local inválido.'; END IF;
 INSERT INTO public.market_competitors(location_id,name,business_type,observed_on,main_products,strengths,weaknesses,source,notes,recorded_by) VALUES(p_location_id,p_name,p_type,p_date,p_products,p_strengths,p_weaknesses,p_source,p_notes,auth.uid()) RETURNING id INTO v_id;
 RETURN v_id;
END;
$market$;
CREATE FUNCTION public.create_commercial_opportunity(p_request_id uuid,p_purchase_observation_id uuid,p_sale_observation_id uuid,p_purchase_quantity numeric,p_sale_quantity numeric,p_transport_cost numeric,p_other_cost numeric,p_notes text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE a public.market_price_observations%ROWTYPE; b public.market_price_observations%ROWTYPE; v_id uuid; u text;
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF NOT public.market_quantity_valid(p_purchase_quantity) OR NOT public.market_quantity_valid(p_sale_quantity) OR p_sale_quantity>p_purchase_quantity THEN RAISE EXCEPTION 'Quantidades inválidas.'; END IF;
 IF p_transport_cost IS NULL OR p_other_cost IS NULL OR (p_transport_cost<>0 AND NOT public.finance_amount_valid(p_transport_cost)) OR (p_other_cost<>0 AND NOT public.finance_amount_valid(p_other_cost)) THEN RAISE EXCEPTION 'Custos inválidos.'; END IF;
 PERFORM public.chitanda_lock_market();
 SELECT * INTO a FROM public.market_price_observations WHERE id=p_purchase_observation_id AND status='approved' AND price_type='rural_purchase';
 IF NOT FOUND THEN RAISE EXCEPTION 'Observação de compra não aprovada.'; END IF;
 SELECT * INTO b FROM public.market_price_observations WHERE id=p_sale_observation_id AND status='approved' AND price_type IN ('wholesale','retail');
 IF NOT FOUND THEN RAISE EXCEPTION 'Observação de venda não aprovada.'; END IF;
 u:=public.market_product_unit(a.product_id);
 IF a.product_id<>b.product_id OR a.unit<>b.unit OR a.unit<>u OR a.location_id=b.location_id THEN RAISE EXCEPTION 'Observações incompatíveis.'; END IF;
 IF (SELECT count(*) FROM public.market_locations WHERE id IN (a.location_id,b.location_id) AND is_active)<>2 THEN RAISE EXCEPTION 'Local de mercado inactivo.'; END IF;
 INSERT INTO public.commercial_opportunities(request_id,product_id,origin_id,destination_id,purchase_observation_id,sale_observation_id,unit,purchase_quantity,sale_quantity,purchase_unit_price,sale_unit_price,transport_cost,other_cost,notes,created_by) VALUES(p_request_id,a.product_id,a.location_id,b.location_id,a.id,b.id,u,p_purchase_quantity,p_sale_quantity,a.unit_price,b.unit_price,p_transport_cost,p_other_cost,p_notes,auth.uid()) RETURNING id INTO v_id;
 RETURN v_id;
END;
$market$;
CREATE FUNCTION public.review_commercial_opportunity(p_opportunity_id uuid,p_decision text,p_note text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_decision IS NULL OR p_decision NOT IN ('approved','rejected','cancelled') OR nullif(btrim(p_note),'') IS NULL THEN RAISE EXCEPTION 'Decisão ou motivo inválido.'; END IF;
 PERFORM public.chitanda_lock_market();
 UPDATE public.commercial_opportunities SET status=p_decision,decision_note=p_note,reviewed_by=auth.uid(),reviewed_at=now() WHERE id=p_opportunity_id AND (status='proposed' OR (status='approved' AND p_decision='cancelled'));
 IF NOT FOUND THEN RAISE EXCEPTION 'Oportunidade inexistente ou transição inválida.'; END IF;
END;
$market$;
CREATE FUNCTION public.create_barter_proposal(p_request_id uuid,p_supplier_id uuid,p_warehouse_id uuid,p_items jsonb,p_notes text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE v_id uuid; r record; u text;
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_items IS NULL OR jsonb_typeof(p_items)<>'array' THEN RAISE EXCEPTION 'Lista de produtos inválida.'; END IF;
 IF jsonb_array_length(p_items)<2 OR jsonb_array_length(p_items)>100 THEN RAISE EXCEPTION 'Indique entre 2 e 100 artigos.'; END IF;
 PERFORM public.chitanda_lock_market();
 IF NOT EXISTS(SELECT 1 FROM public.suppliers WHERE id=p_supplier_id AND is_active AND accepts_barter) THEN RAISE EXCEPTION 'Fornecedor não autorizado para trocas.'; END IF;
 IF NOT EXISTS(SELECT 1 FROM public.warehouses WHERE id=p_warehouse_id AND is_active) THEN RAISE EXCEPTION 'Depósito inactivo ou inexistente.'; END IF;
 INSERT INTO public.barter_proposals(request_id,supplier_id,warehouse_id,notes,created_by) VALUES(p_request_id,p_supplier_id,p_warehouse_id,p_notes,auth.uid()) RETURNING id INTO v_id;
 FOR r IN SELECT * FROM jsonb_to_recordset(p_items) AS x(product_id uuid,direction text,quantity numeric,unit_value numeric) LOOP
  IF NOT public.market_quantity_valid(r.quantity) OR NOT public.finance_amount_valid(r.unit_value) OR r.direction IS NULL OR r.direction NOT IN ('give','receive') THEN RAISE EXCEPTION 'Artigo de troca inválido.'; END IF;
  u:=public.market_product_unit(r.product_id);
  INSERT INTO public.barter_items(proposal_id,product_id,direction,unit,quantity,estimated_unit_value) VALUES(v_id,r.product_id,r.direction,u,r.quantity,r.unit_value);
 END LOOP;
 IF (SELECT count(DISTINCT direction) FROM public.barter_items WHERE proposal_id=v_id)<>2 THEN RAISE EXCEPTION 'A troca exige produtos a oferecer e a receber.'; END IF;
 RETURN v_id;
END;
$market$;
CREATE FUNCTION public.review_barter_proposal(p_proposal_id uuid,p_decision text,p_note text) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path='' AS $market$
DECLARE p public.barter_proposals%ROWTYPE; r record; v_stock numeric;
BEGIN
 IF NOT public.is_owner() THEN RAISE EXCEPTION 'Operação não autorizada.'; END IF;
 IF p_decision IS NULL OR p_decision NOT IN ('approved','rejected','cancelled') OR nullif(btrim(p_note),'') IS NULL THEN RAISE EXCEPTION 'Decisão ou motivo inválido.'; END IF;
 PERFORM public.chitanda_lock_market();
 SELECT * INTO p FROM public.barter_proposals WHERE id=p_proposal_id FOR UPDATE;
 IF NOT FOUND OR NOT (p.status='proposed' OR (p.status='approved' AND p_decision='cancelled')) THEN RAISE EXCEPTION 'Proposta inexistente ou transição inválida.'; END IF;
 IF p_decision='approved' THEN
  PERFORM public.chitanda_lock_stock();
  PERFORM public.assert_stock_available_for_update(p.warehouse_id);
  IF NOT EXISTS(SELECT 1 FROM public.suppliers WHERE id=p.supplier_id AND is_active AND accepts_barter) OR NOT EXISTS(SELECT 1 FROM public.warehouses WHERE id=p.warehouse_id AND is_active) THEN RAISE EXCEPTION 'Fornecedor ou depósito inválido.'; END IF;
  FOR r IN SELECT * FROM public.barter_items WHERE proposal_id=p.id LOOP
   IF public.market_product_unit(r.product_id)<>r.unit THEN RAISE EXCEPTION 'Unidade do produto alterada.'; END IF;
   IF r.direction='give' THEN
    SELECT COALESCE(sum(available_quantity),0) INTO v_stock FROM public.stock_batches WHERE product_id=r.product_id AND warehouse_id=p.warehouse_id AND unit=r.unit AND quality_status='available' AND (expiry_date IS NULL OR expiry_date>=CURRENT_DATE);
    IF v_stock<r.quantity THEN RAISE EXCEPTION 'Stock insuficiente para proposta de troca.'; END IF;
   END IF;
  END LOOP;
 END IF;
 UPDATE public.barter_proposals SET status=p_decision,decision_note=p_note,reviewed_by=auth.uid(),reviewed_at=now() WHERE id=p.id;
END;
$market$;

-- Indicadores: security_invoker preserva as políticas RLS; só o fundador vê agregados.
CREATE VIEW public.v_market_price_monthly WITH(security_invoker=true) AS
 SELECT product_id,location_id,price_type,unit,date_trunc('month',observed_on::timestamp)::date AS month_start,count(*) AS sample_count,min(unit_price) AS minimum_price,max(unit_price) AS maximum_price,round(avg(unit_price),2) AS average_price
 FROM public.market_price_observations WHERE status='approved' AND (SELECT public.is_owner()) GROUP BY product_id,location_id,price_type,unit,date_trunc('month',observed_on::timestamp)::date;
CREATE VIEW public.v_market_latest_prices WITH(security_invoker=true) AS
 SELECT DISTINCT ON(product_id,location_id,price_type,unit) id AS observation_id,product_id,location_id,price_type,unit,observed_on,unit_price,source,reviewed_at
 FROM public.market_price_observations WHERE status='approved' AND (SELECT public.is_owner()) ORDER BY product_id,location_id,price_type,unit,observed_on DESC,reviewed_at DESC,id;
CREATE VIEW public.v_seasonal_calendar WITH(security_invoker=true) AS
 SELECT s.*,c.name AS community_name,p.name AS product_name FROM public.seasonal_production s JOIN public.communities c ON c.id=s.community_id JOIN public.products p ON p.id=s.product_id WHERE (SELECT public.is_owner());
CREATE VIEW public.v_commercial_opportunities WITH(security_invoker=true) AS
 SELECT o.*,a.name AS origin_name,b.name AS destination_name,round(100*o.estimated_profit/nullif(o.estimated_revenue,0),2) AS estimated_margin_percentage,pa.observed_on AS purchase_price_date,pb.observed_on AS sale_price_date
 FROM public.commercial_opportunities o JOIN public.market_locations a ON a.id=o.origin_id JOIN public.market_locations b ON b.id=o.destination_id JOIN public.market_price_observations pa ON pa.id=o.purchase_observation_id JOIN public.market_price_observations pb ON pb.id=o.sale_observation_id WHERE (SELECT public.is_owner());
CREATE VIEW public.v_barter_summary WITH(security_invoker=true) AS
 SELECT p.id,p.supplier_id,p.warehouse_id,p.status,p.created_at,coalesce(sum(i.estimated_value) FILTER(WHERE i.direction='give'),0) AS offered_value,coalesce(sum(i.estimated_value) FILTER(WHERE i.direction='receive'),0) AS requested_value,coalesce(sum(i.estimated_value) FILTER(WHERE i.direction='receive'),0)-coalesce(sum(i.estimated_value) FILTER(WHERE i.direction='give'),0) AS estimated_difference
 FROM public.barter_proposals p JOIN public.barter_items i ON i.proposal_id=p.id WHERE (SELECT public.is_owner()) GROUP BY p.id;

-- Permissões exactas; as funções internas não são RPCs públicas.
DO $market$
DECLARE r record; v text;
BEGIN
 FOR r IN SELECT p.oid::regprocedure AS signature,p.proname FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname IN ('chitanda_lock_market','market_quantity_valid','market_product_unit','register_market_location','set_market_location_active','record_market_price','review_market_price','record_seasonal_production','record_market_competitor','create_commercial_opportunity','review_commercial_opportunity','create_barter_proposal','review_barter_proposal') LOOP
  EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated',r.signature);
  IF r.proname NOT IN ('chitanda_lock_market','market_quantity_valid','market_product_unit') THEN EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated',r.signature); END IF;
 END LOOP;
 FOREACH v IN ARRAY ARRAY['v_market_price_monthly','v_market_latest_prices','v_seasonal_calendar','v_commercial_opportunities','v_barter_summary'] LOOP
  EXECUTE format('REVOKE ALL ON TABLE public.%I FROM PUBLIC, anon, authenticated',v);
  EXECUTE format('GRANT SELECT ON TABLE public.%I TO authenticated',v);
 END LOOP;
END;
$market$;
COMMIT;

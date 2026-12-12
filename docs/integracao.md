# Contrato de integração — fase 3

Fonte: SQL 02.45 validado pelo utilizador. `v_chitanda_session`: id, full_name, role, is_owner, is_active. `v_chitanda_dashboard`: cash_balance, contributed_capital, confirmed_receipts, unsettled_advances, revenue, customer_debt, gross_profit, stock_value, standalone_expenses, capital_expenditure, separately_recorded_losses, customer_advances, purchases_pending, sales_pending, vehicles_available, trips_active, employees_active, payroll_outstanding, market_prices_pending, opportunities_approved, barter_approved, budget_planned, budget_executed.

A sessão deve ser validada com auth.getUser e perfil activo. O fundador deve ser admin e is_owner=true. Os demais papéis previstos: compras, motorista, vendas, pendente (sem acesso operacional). O dashboard global é exclusivo do fundador; não simular o seu conteúdo com zeros quando há erro de acesso.

Na etapa 3.2: criar login por email e palavra-passe, bloquear perfis inactivos/pendentes, tratar expiração e logout, testar com contas reais de teste. Na etapa 3.3: ligar o dashboard real e mostrar estados de carregamento/erro/vazio. Nas etapas seguintes: usar o inventário 02.49 para validar cada RPC e vista, evitar escrita directa nas tabelas protegidas e manter identificadores de pedido estáveis para operações financeiras.

Não há migrações SQL na etapa 3.1. Não há dados de demonstração enviados ao servidor. O menu demonstrativo não constitui controlo de acesso.

// Apenas chave pública (publishable ou anon). Nunca service_role/secret.
// A etapa 3.1 funciona sem configuração e não efectua pedidos ao Supabase.
export const supabaseConfig = Object.freeze({ url: '', publishableKey: '' });

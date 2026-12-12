import { supabaseConfig } from '../config/supabase.config.js';
let clientPromise;
export function isConfigured() {
  try {
    const url = new URL(supabaseConfig.url);
    const key = supabaseConfig.publishableKey;
    if (url.protocol !== 'https:' || !key || key.startsWith('sb_secret_')) return false;
    if (key.startsWith('sb_publishable_')) return true;
    const payload = JSON.parse(atob(key.split('.')[1].replace(/-/g,'+').replace(/_/g,'/')));
    return payload.role === 'anon';
  } catch { return false; }
}
// Adaptador preparado para 3.2. Nunca chamado pela demonstração.
export async function getClient() {
  if (!isConfigured()) throw new Error('Configura a URL e a chave pública Supabase.');
  if (!clientPromise) clientPromise = import('https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.49.4/+esm')
    .then(({createClient}) => createClient(supabaseConfig.url, supabaseConfig.publishableKey))
    .catch(error => { clientPromise = undefined; throw error; });
  return clientPromise;
}

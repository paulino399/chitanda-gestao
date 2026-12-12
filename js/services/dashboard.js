import {getClient} from './supabase.js';
import {getCurrentProfile} from './session.js';
export async function getOwnerDashboard() {
  const profile = await getCurrentProfile();
  if (!profile?.is_owner || profile.role !== 'admin') throw new Error('Acesso reservado ao fundador.');
  const db = await getClient();
  const {data,error} = await db.from('v_chitanda_dashboard').select('*').single();
  if (error) throw error;
  return data;
}

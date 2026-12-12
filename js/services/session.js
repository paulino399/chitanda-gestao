import {getClient} from './supabase.js';
export async function getCurrentProfile() {
  const db = await getClient();
  const {data:{user},error} = await db.auth.getUser();
  if (error) throw error;
  if (!user) return null;
  const {data,error:profileError} = await db.from('v_chitanda_session').select('id,full_name,role,is_owner,is_active').eq('id',user.id).maybeSingle();
  if (profileError) throw profileError;
  return data?.is_active ? data : null;
}

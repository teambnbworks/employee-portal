import { createClient } from '@supabase/supabase-js';
import 'dotenv/config';
const url=process.env.SUPABASE_URL;
const key=process.env.SUPABASE_SERVICE_ROLE_KEY;
const email=process.env.ADMIN_EMAIL;
if(!url||!key||!email){console.error('Set SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY and ADMIN_EMAIL in your private shell.');process.exit(1)}
const client=createClient(url,key,{auth:{persistSession:false}});
const{data,error}=await client.auth.admin.listUsers({page:1,perPage:1000});
if(error)throw error;
const user=data.users.find(u=>u.email?.toLowerCase()===email.toLowerCase());
if(!user){console.error('Admin Auth user not found. Create the owner account in Supabase Auth first.');process.exit(1)}
const{error:updateError}=await client.auth.admin.updateUserById(user.id,{app_metadata:{...user.app_metadata,role:'admin'}});
if(updateError)throw updateError;
const{error:profileError}=await client.from('profiles').update({role:'admin',status:'active'}).eq('id',user.id);
if(profileError)throw profileError;
console.log('Admin role and active status configured for',email);
console.log('Sign out/in again so the browser receives the updated trusted app_metadata claim.');

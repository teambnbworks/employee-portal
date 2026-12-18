import { createClient } from '@supabase/supabase-js';

const url = (import.meta.env.VITE_SUPABASE_URL as string | undefined)
  || 'https://painwsdsqalsuashdrpw.supabase.co';
const key = (import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY as string | undefined)
  || (import.meta.env.VITE_SUPABASE_ANON_KEY as string | undefined)
  || 'sb_publishable_WWCi4dCVap-vkddEypK79Q_v11fIQoI';

export const isConfigured = Boolean(url && key);
export const supabase = isConfigured ? createClient(url, key) : null;

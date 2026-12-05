import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';
// Supabase Dashboard → Project Settings → API. Faqat publishable/anon key ishlating.
export const SUPABASE_URL = 'https://xzsjaiwzjmahkvgniits.supabase.co';
export const SUPABASE_ANON_KEY = 'sb_publishable_IDd6WcMIIQI8smkZ_R8Mlw_c03mS_Sz';
export const isSupabaseConfigured = /^https:\/\/.+\.supabase\.co$/.test(SUPABASE_URL) && SUPABASE_ANON_KEY.length > 20;
export const supabase = isSupabaseConfigured ? createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
}) : null;

import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';

// Supabase Dashboard -> Project Settings -> API qiymatlarini shu yerga kiriting.
export const SUPABASE_URL = 'const supabaseUrl = 'https://xzsjaiwzjmahkvgniits.supabase.co'';
export const SUPABASE_ANON_KEY = 'sb_publishable_IDd6WcMIIQI8smkZ_R8Mlw_c03mS_Sz';
export const isSupabaseConfigured = SUPABASE_URL.startsWith('https://') && !SUPABASE_URL.includes('const supabaseUrl = 'https://xzsjaiwzjmahkvgniits.supabase.co'') && SUPABASE_ANON_KEY.length > 20 && !SUPABASE_ANON_KEY.includes('sb_publishable_IDd6WcMIIQI8smkZ_R8Mlw_c03mS_Sz');
export const supabase = isSupabaseConfigured ? createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
}) : null;

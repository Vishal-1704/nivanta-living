// Supabase Edge Function: auth-phone-login
// Allows login via 10-digit Phone Number OR Email + Password without SMS OTP.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  try {
    const { identifier, password } = await req.json()
    if (!identifier || !password) {
      return new Response(JSON.stringify({ error: 'Identifier and password required' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    )
    const supabaseAnon = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
    )

    let loginEmail = String(identifier).trim()
    if (!loginEmail.includes('@')) {
      const normalizedPhone = loginEmail.replace(/\D/g, '').slice(-10)
      const { data: profile } = await supabaseAdmin
        .from('profiles')
        .select('user_id')
        .eq('phone', normalizedPhone)
        .limit(1)
        .maybeSingle()

      if (profile?.user_id) {
        const { data: userRes } = await supabaseAdmin.auth.admin.getUserById(profile.user_id)
        loginEmail = userRes?.user?.email ?? `${normalizedPhone}@auth.nivanta.local`
      } else {
        loginEmail = `${normalizedPhone}@auth.nivanta.local`
      }
    }

    const { data, error } = await supabaseAnon.auth.signInWithPassword({
      email: loginEmail,
      password,
    })

    if (error || !data.session) {
      return new Response(JSON.stringify({ error: error?.message ?? 'Invalid credentials' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    return new Response(JSON.stringify({ session: data.session, user: data.user }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  }
})

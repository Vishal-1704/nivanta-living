// Supabase Edge Function: manage-member
// Allows an authenticated Owner to create Caretaker/Tenant login accounts (Phone + Password, optional Email)
// OR reset a member's password without terminating the Owner's own session.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  try {
    const authHeader = req.headers.get('Authorization') ?? ''
    const supabaseUser = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } },
    )
    const supabaseAdmin = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    )

    const { data: callerData, error: callerErr } = await supabaseUser.auth.getUser()
    if (callerErr || !callerData.user) {
      return new Response(JSON.stringify({ error: 'Unauthorized' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    const body = await req.json()
    const { action, org_id, role, full_name, phone, email, password, assigned_property_id, target_user_id } = body

    // Verify caller is an owner of org_id
    const { data: ownerCheck } = await supabaseAdmin
      .from('org_memberships')
      .select('id')
      .eq('org_id', org_id)
      .eq('user_id', callerData.user.id)
      .eq('role', 'owner')
      .eq('is_active', true)
      .maybeSingle()

    if (!ownerCheck) {
      return new Response(JSON.stringify({ error: 'Only PG Owner can manage team/tenant accounts' }), {
        status: 403,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    if (action === 'reassign_property') {
      if (!target_user_id || !assigned_property_id) {
        return new Response(JSON.stringify({ error: 'target_user_id and assigned_property_id required' }), {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }
      const { error: updErr } = await supabaseAdmin
        .from('org_memberships')
        .update({ assigned_property_id })
        .eq('org_id', org_id)
        .eq('user_id', target_user_id)
      if (updErr) throw updErr

      return new Response(JSON.stringify({ ok: true }), {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    if (action === 'reset_password') {
      if (!target_user_id || !password) {
        return new Response(JSON.stringify({ error: 'target_user_id and password required' }), {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }
      // Verify target belongs to caller's org
      const { data: targetMem } = await supabaseAdmin
        .from('org_memberships')
        .select('id')
        .eq('org_id', org_id)
        .eq('user_id', target_user_id)
        .limit(1)
        .maybeSingle()

      if (!targetMem) {
        return new Response(JSON.stringify({ error: 'Target user does not belong to your PG org' }), {
          status: 403,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }

      const { error: updErr } = await supabaseAdmin.auth.admin.updateUserById(target_user_id, { password })
      if (updErr) throw updErr

      return new Response(JSON.stringify({ ok: true }), {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    // Default: create or link member
    const normalizedPhone = String(phone ?? '').replace(/\D/g, '').slice(-10)
    if (!normalizedPhone || !password || !role) {
      return new Response(JSON.stringify({ error: 'phone, password, and role are required' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    const authEmail = (email && String(email).includes('@'))
      ? String(email).trim()
      : `${normalizedPhone}@auth.nivanta.local`

    // Check if phone already exists in profiles
    const { data: existingProf } = await supabaseAdmin
      .from('profiles')
      .select('user_id')
      .eq('phone', normalizedPhone)
      .limit(1)
      .maybeSingle()

    let userId = existingProf?.user_id
    if (!userId) {
      const { data: created, error: createErr } = await supabaseAdmin.auth.admin.createUser({
        email: authEmail,
        password: String(password),
        email_confirm: true,
        user_metadata: {
          full_name: full_name ?? '',
          phone: normalizedPhone,
          recovery_email: email ?? '',
        },
      })
      if (createErr) throw createErr
      userId = created.user.id
    }

    await supabaseAdmin.from('profiles').upsert({
      user_id: userId,
      full_name: full_name ?? '',
      phone: normalizedPhone,
      recovery_email: (email && String(email).includes('@')) ? String(email).trim() : '',
    })

    await supabaseAdmin.from('org_memberships').upsert({
      org_id,
      user_id: userId,
      role,
      assigned_property_id: assigned_property_id || null,
      is_active: true,
    }, { onConflict: 'org_id,user_id,role' })

    return new Response(JSON.stringify({ ok: true, user_id: userId }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    })
  }
})

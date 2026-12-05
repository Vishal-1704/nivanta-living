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

    // Verify caller is an active owner OR active caretaker of org_id
    const { data: callerMemberships, error: memErr } = await supabaseAdmin
      .from('org_memberships')
      .select('role, assigned_property_id')
      .eq('org_id', org_id)
      .eq('user_id', callerData.user.id)
      .eq('is_active', true)

    if (memErr || !callerMemberships || callerMemberships.length === 0) {
      return new Response(JSON.stringify({ error: 'Unauthorized org access' }), {
        status: 403,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    const isOwner = callerMemberships.some((m) => m.role === 'owner')
    const caretakerMem = callerMemberships.find((m) => m.role === 'caretaker')

    if (action === 'reassign_property') {
      if (!isOwner) {
        return new Response(JSON.stringify({ error: 'Only PG Owner can reassign PG properties' }), {
          status: 403,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }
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
      if (!isOwner) {
        return new Response(JSON.stringify({ error: 'Only PG Owner can reset member PIN/passwords' }), {
          status: 403,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }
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

    if (action === 'update_credentials') {
      if (!isOwner) {
        return new Response(JSON.stringify({ error: 'Only PG Owner can update member credentials' }), {
          status: 403,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }
      if (!target_user_id) {
        return new Response(JSON.stringify({ error: 'target_user_id required' }), {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }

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

      const normPhone = String(phone ?? '').replace(/\D/g, '').slice(-10)
      if (normPhone.length !== 10) {
        return new Response(JSON.stringify({ error: 'Valid 10-digit phone is required' }), {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }
      const cleanName = String(full_name ?? '').trim()
      const cleanEmail = email && String(email).includes('@') ? String(email).trim() : ''
      const cleanPassword = password ? String(password).trim() : ''
      if (cleanPassword && cleanPassword.length < 6) {
        return new Response(JSON.stringify({ error: 'Password / PIN must be at least 6 characters' }), {
          status: 400,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        })
      }

      const authPayload: Record<string, unknown> = {
        email: cleanEmail || `${normPhone}@auth.nivanta.local`,
        email_confirm: true,
        user_metadata: {
          full_name: cleanName,
          phone: normPhone,
          recovery_email: cleanEmail,
        },
      }
      if (cleanPassword) authPayload.password = cleanPassword

      const { error: authErr } = await supabaseAdmin.auth.admin.updateUserById(target_user_id, authPayload)
      if (authErr) throw authErr

      await supabaseAdmin.from('profiles').upsert({
        user_id: target_user_id,
        full_name: cleanName,
        phone: normPhone,
        recovery_email: cleanEmail,
      })

      await supabaseAdmin
        .from('tenancies')
        .update({
          ...(cleanName ? { tenant_name: cleanName } : {}),
          tenant_phone: normPhone,
        })
        .eq('org_id', org_id)
        .eq('tenant_user_id', target_user_id)

      return new Response(JSON.stringify({ ok: true }), {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      })
    }

    // Default: create or link member
    // Caretakers may ONLY create/enroll Tenant logins strictly within their own assigned_property_id.
    if (!isOwner) {
      const allowedCare = Boolean(
        caretakerMem &&
          role === 'tenant' &&
          caretakerMem.assigned_property_id &&
          assigned_property_id &&
          caretakerMem.assigned_property_id === assigned_property_id,
      )
      if (!allowedCare) {
        return new Response(
          JSON.stringify({ error: 'Caretakers can only create tenant logins for their assigned PG property' }),
          {
            status: 403,
            headers: { ...corsHeaders, 'Content-Type': 'application/json' },
          },
        )
      }
    }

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

    // When enrolling/creating a Tenant login, backfill unlinked active tenancies & invoices
    // strictly scoped by org_id + property_id (when provided) + tenant_phone to prevent cross-PG/historical collisions.
    let linkedTenancies = 0
    if (role === 'tenant') {
      let tenQuery = supabaseAdmin
        .from('tenancies')
        .select('id')
        .eq('org_id', org_id)
        .eq('tenant_phone', normalizedPhone)
        .is('tenant_user_id', null)
        .neq('status', 'checked_out')

      if (assigned_property_id) {
        tenQuery = tenQuery.eq('property_id', assigned_property_id)
      }

      const { data: unlinkedTenancies } = await tenQuery
      const ids = (unlinkedTenancies ?? []).map((t) => t.id).filter(Boolean)
      if (ids.length > 0) {
        await supabaseAdmin
          .from('tenancies')
          .update({ tenant_user_id: userId })
          .in('id', ids)
        await supabaseAdmin
          .from('invoices')
          .update({ tenant_user_id: userId })
          .in('tenancy_id', ids)
          .is('tenant_user_id', null)
        linkedTenancies = ids.length
      }
    }

    return new Response(JSON.stringify({ ok: true, user_id: userId, linked_tenancies: linkedTenancies }), {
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

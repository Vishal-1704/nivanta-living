// Supabase Edge Function: whatsapp-manage
// Backend/Admin-only full CRUD + live Sandbox test & audit log inspector for org_whatsapp_accounts.
// Strictly restricted to server-side callers (x-admin-secret / WHATSAPP_CRON_SECRET / service_role Bearer).
// Never call this from client apps with end-user credentials.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const GRAPH_VERSION = Deno.env.get('WHATSAPP_GRAPH_VERSION') || 'v25.0'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-admin-secret, x-cron-secret',
}

function jsonResp(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

function maskToken(tok: string): string {
  const t = tok.trim()
  if (!t) return ''
  if (t.length <= 12) return `${t.slice(0, 3)}••••${t.slice(-3)}`
  return `${t.slice(0, 6)}••••••${t.slice(-6)}`
}

function normalizePhoneDigits(raw: unknown): string | null {
  const digits = String(raw ?? '').replace(/\D/g, '')
  if (digits.length < 10) return null
  if (digits.length === 10) return `91${digits}`
  return digits
}

function isAuthorizedAdmin(req: Request, serviceKey: string): boolean {
  const adminSecret = Deno.env.get('WHATSAPP_ADMIN_SECRET') || Deno.env.get('WHATSAPP_CRON_SECRET') || ''
  const reqSecret = req.headers.get('x-admin-secret') || req.headers.get('x-cron-secret') || ''
  if (adminSecret.length > 0 && reqSecret === adminSecret) return true

  const authHeader = req.headers.get('Authorization') || ''
  if (serviceKey.length > 0 && authHeader === `Bearer ${serviceKey}`) return true

  return false
}

async function fetchMetaPhoneMetadata(phoneNumberId: string, accessToken: string) {
  try {
    const resp = await fetch(
      `https://graph.facebook.com/${GRAPH_VERSION}/${encodeURIComponent(phoneNumberId)}?fields=display_phone_number,verified_name,quality_rating`,
      { headers: { Authorization: `Bearer ${accessToken}` } },
    )
    const data = await resp.json()
    if (!resp.ok) {
      return { ok: false, error: String(data?.error?.message ?? `Meta HTTP ${resp.status}`) }
    }
    return {
      ok: true,
      display_phone_number: String(data?.display_phone_number ?? ''),
      verified_name: String(data?.verified_name ?? ''),
      quality_rating: String(data?.quality_rating ?? ''),
    }
  } catch (err) {
    return { ok: false, error: String(err) }
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    if (!isAuthorizedAdmin(req, serviceKey)) {
      return jsonResp({ error: 'Unauthorized: backend admin secret required' }, 401)
    }

    const supabaseAdmin = createClient(supabaseUrl, serviceKey)
    const body = await req.json()
    const action = String(body.action ?? '').trim()

    // LIST all backend-registered WhatsApp accounts (masked tokens)
    if (action === 'list') {
      const { data: rows, error } = await supabaseAdmin
        .from('org_whatsapp_accounts')
        .select(
          'id, org_id, waba_id, phone_number_id, display_phone, access_token, template_mode, rent_reminder_template, bill_with_meter_template, bill_summary_template, payment_alert_template, daily_snapshot_template, template_lang, is_active, created_at, updated_at, organizations(name)',
        )
        .order('updated_at', { ascending: false })
      if (error) throw error

      const accounts = (rows ?? []).map((r) => {
        const orgObj = Array.isArray(r.organizations) ? r.organizations[0] : r.organizations
        return {
          id: r.id,
          org_id: r.org_id,
          org_name: String(orgObj?.name ?? ''),
          waba_id: r.waba_id,
          phone_number_id: r.phone_number_id,
          display_phone: r.display_phone,
          access_token_masked: maskToken(String(r.access_token ?? '')),
          template_mode: r.template_mode,
          template_lang: r.template_lang,
          is_active: r.is_active,
          created_at: r.created_at,
          updated_at: r.updated_at,
        }
      })

      return jsonResp({ ok: true, count: accounts.length, accounts })
    }

    const orgId = String(body.org_id ?? '').trim()
    if (!orgId) return jsonResp({ error: 'org_id is required' }, 400)

    // READ one org config + open 24h sessions + recent logs
    if (action === 'get') {
      const [{ data: acc }, { data: sessions }, { data: logs }] = await Promise.all([
        supabaseAdmin.from('org_whatsapp_accounts').select('*').eq('org_id', orgId).maybeSingle(),
        supabaseAdmin
          .from('whatsapp_sessions')
          .select('phone, bsuid, last_inbound_at, last_message_type')
          .eq('org_id', orgId)
          .gte('last_inbound_at', new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString())
          .order('last_inbound_at', { ascending: false })
          .limit(20),
        supabaseAdmin
          .from('whatsapp_logs')
          .select('id, action_type, direction, recipient_phone, template_name, meta_message_id, status, error_message, payload_summary, created_at')
          .eq('org_id', orgId)
          .order('created_at', { ascending: false })
          .limit(25),
      ])

      const safeAccount = acc
        ? {
            id: acc.id,
            org_id: acc.org_id,
            waba_id: acc.waba_id,
            phone_number_id: acc.phone_number_id,
            display_phone: acc.display_phone,
            access_token_masked: maskToken(String(acc.access_token ?? '')),
            template_mode: acc.template_mode,
            rent_reminder_template: acc.rent_reminder_template,
            bill_with_meter_template: acc.bill_with_meter_template,
            bill_summary_template: acc.bill_summary_template,
            payment_alert_template: acc.payment_alert_template,
            daily_snapshot_template: acc.daily_snapshot_template,
            template_lang: acc.template_lang,
            is_active: acc.is_active,
            updated_at: acc.updated_at,
          }
        : null

      return jsonResp({
        ok: true,
        configured: safeAccount !== null,
        account: safeAccount,
        webhook_url: `${supabaseUrl}/functions/v1/whatsapp-webhook`,
        active_24h_sessions: sessions ?? [],
        recent_logs: logs ?? [],
      })
    }

    // CREATE or UPDATE an org WhatsApp connection (with optional live Graph API check)
    if (action === 'upsert') {
      const phoneNumberId = String(body.phone_number_id ?? '').trim()
      if (!phoneNumberId) return jsonResp({ error: 'phone_number_id is required' }, 400)

      const { data: existing } = await supabaseAdmin
        .from('org_whatsapp_accounts')
        .select('*')
        .eq('org_id', orgId)
        .maybeSingle()

      const rawToken = String(body.access_token ?? '').trim()
      const finalToken = rawToken || String(existing?.access_token ?? '').trim()
      if (!finalToken) {
        return jsonResp({ error: 'access_token is required when creating a new connection' }, 400)
      }

      const verifyWithMeta = body.verify_with_meta !== false
      const metaCheck = verifyWithMeta ? await fetchMetaPhoneMetadata(phoneNumberId, finalToken) : null
      if (metaCheck && !metaCheck.ok && body.strict_verify === true) {
        return jsonResp({ ok: false, error: metaCheck.error, meta_check: metaCheck }, 400)
      }

      const templateMode = body.template_mode === 'utility' ? 'utility' : 'sandbox'
      const displayPhone =
        String(body.display_phone ?? '').trim() ||
        metaCheck?.display_phone_number ||
        String(existing?.display_phone ?? '')

      const payload = {
        org_id: orgId,
        waba_id: String(body.waba_id ?? existing?.waba_id ?? '').trim(),
        phone_number_id: phoneNumberId,
        display_phone: displayPhone,
        access_token: finalToken,
        template_mode: templateMode,
        rent_reminder_template: String(body.rent_reminder_template ?? existing?.rent_reminder_template ?? 'pg_rent_reminder'),
        bill_with_meter_template: String(body.bill_with_meter_template ?? existing?.bill_with_meter_template ?? 'pg_bill_with_meter'),
        bill_summary_template: String(body.bill_summary_template ?? existing?.bill_summary_template ?? 'pg_bill_summary'),
        payment_alert_template: String(body.payment_alert_template ?? existing?.payment_alert_template ?? 'pg_payment_alert'),
        daily_snapshot_template: String(body.daily_snapshot_template ?? existing?.daily_snapshot_template ?? 'pg_daily_snapshot'),
        template_lang: String(body.template_lang ?? existing?.template_lang ?? 'en'),
        is_active: typeof body.is_active === 'boolean' ? body.is_active : (existing?.is_active ?? true),
        updated_at: new Date().toISOString(),
      }

      const { data: saved, error: saveErr } = await supabaseAdmin
        .from('org_whatsapp_accounts')
        .upsert(payload, { onConflict: 'org_id' })
        .select('id, org_id, waba_id, phone_number_id, display_phone, template_mode, is_active, updated_at')
        .single()
      if (saveErr) throw saveErr

      return jsonResp({
        ok: true,
        account: { ...saved, access_token_masked: maskToken(finalToken) },
        meta_check: metaCheck,
        webhook_url: `${supabaseUrl}/functions/v1/whatsapp-webhook`,
      })
    }

    // TOGGLE active flag without altering credentials
    if (action === 'toggle_active') {
      const isActive = Boolean(body.is_active)
      const { data: updated, error: upErr } = await supabaseAdmin
        .from('org_whatsapp_accounts')
        .update({ is_active: isActive, updated_at: new Date().toISOString() })
        .eq('org_id', orgId)
        .select('id, org_id, display_phone, template_mode, is_active, updated_at')
        .maybeSingle()
      if (upErr) throw upErr
      if (!updated) return jsonResp({ error: 'No WhatsApp connection configured for this org' }, 404)
      return jsonResp({ ok: true, account: updated })
    }

    // DELETE / Disconnect WhatsApp credentials cleanly
    if (action === 'delete') {
      const { error: delErr } = await supabaseAdmin.from('org_whatsapp_accounts').delete().eq('org_id', orgId)
      if (delErr) throw delErr
      await supabaseAdmin.from('whatsapp_sessions').delete().eq('org_id', orgId)
      return jsonResp({ ok: true, deleted: true, org_id: orgId })
    }

    // READ filtered delivery/inbound audit logs
    if (action === 'logs') {
      const limit = Math.min(Math.max(Number(body.limit ?? 30), 1), 100)
      let query = supabaseAdmin
        .from('whatsapp_logs')
        .select('id, action_type, direction, recipient_phone, template_name, meta_message_id, status, error_message, payload_summary, created_at')
        .eq('org_id', orgId)
        .order('created_at', { ascending: false })
        .limit(limit)

      if (body.status) query = query.eq('status', String(body.status))
      if (body.action_type) query = query.eq('action_type', String(body.action_type))

      const { data, error } = await query
      if (error) throw error
      return jsonResp({ ok: true, logs: data ?? [] })
    }

    // LIVE TEST SEND: verify real Cloud API Sandbox delivery to a whitelisted number
    if (action === 'send_test') {
      const toPhone = normalizePhoneDigits(body.to_phone)
      if (!toPhone) return jsonResp({ error: 'Valid 10+ digit to_phone required' }, 400)

      const { data: acc } = await supabaseAdmin
        .from('org_whatsapp_accounts')
        .select('*')
        .eq('org_id', orgId)
        .maybeSingle()

      const phoneNumberId = acc?.phone_number_id || Deno.env.get('WHATSAPP_PHONE_NUMBER_ID') || ''
      const accessToken = acc?.access_token || Deno.env.get('WHATSAPP_TOKEN') || ''
      if (!phoneNumberId || !accessToken) {
        return jsonResp({ error: 'No active WhatsApp credentials found for this org' }, 412)
      }

      const customMessage = String(body.message ?? '').trim()
      const cutoffIso = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString()
      const { data: openSession } = await supabaseAdmin
        .from('whatsapp_sessions')
        .select('id')
        .eq('org_id', orgId)
        .eq('phone', toPhone)
        .gte('last_inbound_at', cutoffIso)
        .maybeSingle()

      const useFreeform = customMessage.length > 0 && (openSession !== null || body.force_text === true)
      const metaBody = useFreeform
        ? {
            messaging_product: 'whatsapp',
            recipient_type: 'individual',
            to: toPhone,
            type: 'text',
            text: { body: customMessage },
          }
        : {
            messaging_product: 'whatsapp',
            to: toPhone,
            type: 'template',
            template: { name: 'hello_world', language: { code: 'en_US' } },
          }

      const resp = await fetch(`https://graph.facebook.com/${GRAPH_VERSION}/${phoneNumberId}/messages`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(metaBody),
      })
      const raw = await resp.json()
      const ok = resp.ok && Array.isArray(raw?.messages) && Boolean(raw.messages[0]?.id)
      const messageId = ok ? String(raw.messages[0].id) : ''
      const errText = ok ? '' : String(raw?.error?.message ?? `HTTP ${resp.status}`)

      await supabaseAdmin.from('whatsapp_logs').insert({
        org_id: orgId,
        action_type: 'test_message',
        direction: 'outbound',
        recipient_phone: toPhone,
        template_name: useFreeform ? 'sandbox_text' : 'hello_world',
        meta_message_id: messageId,
        status: ok ? 'sent' : 'failed',
        error_message: errText,
        payload_summary: (customMessage || 'hello_world test ping').slice(0, 240),
      })

      return jsonResp(
        {
          ok,
          mode: useFreeform ? 'session_text' : 'template_hello_world',
          message_id: messageId,
          error: errText || undefined,
          meta_response: raw,
        },
        ok ? 200 : 400,
      )
    }

    return jsonResp({ error: `Unsupported action: ${action}` }, 400)
  } catch (err) {
    return jsonResp({ error: String(err) }, 500)
  }
})

// Supabase Edge Function: whatsapp-notify
// Dispatches WhatsApp Cloud API messages using backend-registered org credentials
// stored in org_whatsapp_accounts (with optional WHATSAPP_PHONE_NUMBER_ID / WHATSAPP_TOKEN fallback).
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const GRAPH_VERSION = Deno.env.get('WHATSAPP_GRAPH_VERSION') || 'v25.0'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type, x-cron-secret',
}

interface OrgWaConfig {
  phoneNumberId: string
  accessToken: string
  templateMode: 'sandbox' | 'utility'
  rentReminderTemplate: string
  billWithMeterTemplate: string
  billSummaryTemplate: string
  paymentAlertTemplate: string
  dailySnapshotTemplate: string
  templateLang: string
}

function jsonResp(payload: unknown, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

function normalizeIndiaPhone(raw: unknown): string | null {
  const digits = String(raw ?? '').replace(/\D/g, '')
  if (digits.length < 10) return null
  const last10 = digits.slice(-10)
  return `91${last10}`
}

function formatInr(val: unknown): string {
  const n = Math.round(Number(val ?? 0))
  return Number.isFinite(n) ? n.toLocaleString('en-IN') : '0'
}

function formatKwh(val: unknown): string {
  const n = Number(val ?? 0)
  if (!Number.isFinite(n)) return '0'
  return Number.isInteger(n) ? String(n) : n.toFixed(1)
}

async function resolveAccessibleImageUrl(
  supabaseAdmin: ReturnType<typeof createClient>,
  rawUrl: string,
): Promise<string> {
  const trimmed = rawUrl.trim()
  if (!trimmed) return ''
  const marker = '/pg-evidence/'
  const idx = trimmed.indexOf(marker)
  if (idx >= 0) {
    const objectPath = trimmed.slice(idx + marker.length).split('?')[0]
    if (objectPath) {
      const { data } = await supabaseAdmin.storage.from('pg-evidence').createSignedUrl(objectPath, 3600)
      if (data?.signedUrl) return data.signedUrl
    }
  }
  return trimmed
}

async function resolveOrgCredentials(
  supabaseAdmin: ReturnType<typeof createClient>,
  orgId: string,
): Promise<OrgWaConfig | null> {
  const { data } = await supabaseAdmin
    .from('org_whatsapp_accounts')
    .select(
      'phone_number_id, access_token, template_mode, rent_reminder_template, bill_with_meter_template, bill_summary_template, payment_alert_template, daily_snapshot_template, template_lang, is_active',
    )
    .eq('org_id', orgId)
    .eq('is_active', true)
    .maybeSingle()

  if (data?.phone_number_id && data?.access_token) {
    return {
      phoneNumberId: data.phone_number_id,
      accessToken: data.access_token,
      templateMode: data.template_mode === 'utility' ? 'utility' : 'sandbox',
      rentReminderTemplate: data.rent_reminder_template || 'pg_rent_reminder',
      billWithMeterTemplate: data.bill_with_meter_template || 'pg_bill_with_meter',
      billSummaryTemplate: data.bill_summary_template || 'pg_bill_summary',
      paymentAlertTemplate: data.payment_alert_template || 'pg_payment_alert',
      dailySnapshotTemplate: data.daily_snapshot_template || 'pg_daily_snapshot',
      templateLang: data.template_lang || 'en',
    }
  }

  const fallbackPhoneId = Deno.env.get('WHATSAPP_PHONE_NUMBER_ID') ?? ''
  const fallbackToken = Deno.env.get('WHATSAPP_TOKEN') ?? ''
  if (fallbackPhoneId && fallbackToken) {
    return {
      phoneNumberId: fallbackPhoneId,
      accessToken: fallbackToken,
      templateMode: Deno.env.get('WHATSAPP_DEFAULT_MODE') === 'utility' ? 'utility' : 'sandbox',
      rentReminderTemplate: 'pg_rent_reminder',
      billWithMeterTemplate: 'pg_bill_with_meter',
      billSummaryTemplate: 'pg_bill_summary',
      paymentAlertTemplate: 'pg_payment_alert',
      dailySnapshotTemplate: 'pg_daily_snapshot',
      templateLang: 'en',
    }
  }

  return null
}

async function alreadyLogged(
  supabaseAdmin: ReturnType<typeof createClient>,
  idempotencyKey?: string,
): Promise<boolean> {
  if (!idempotencyKey) return false
  const { data } = await supabaseAdmin
    .from('whatsapp_logs')
    .select('id, status')
    .eq('idempotency_key', idempotencyKey)
    .maybeSingle()
  return data?.status === 'sent'
}

async function hasOpen24hWindow(
  supabaseAdmin: ReturnType<typeof createClient>,
  orgId: string,
  toPhone: string,
): Promise<boolean> {
  const cutoffIso = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString()
  const { data } = await supabaseAdmin
    .from('whatsapp_sessions')
    .select('id')
    .eq('org_id', orgId)
    .eq('phone', toPhone)
    .gte('last_inbound_at', cutoffIso)
    .maybeSingle()
  return data !== null
}

async function sendMetaTemplate(params: {
  supabaseAdmin: ReturnType<typeof createClient>
  orgId: string
  actionType: 'remind_pending' | 'payment_alert' | 'daily_snapshot' | 'meter_bill'
  config: OrgWaConfig
  toPhone: string
  utilityTemplate: string
  bodyParams: string[]
  fallbackText: string
  headerImageUrl?: string
  idempotencyKey?: string
}): Promise<{ ok: boolean; status: 'sent' | 'failed' | 'skipped'; messageId?: string; error?: string }> {
  const {
    supabaseAdmin,
    orgId,
    actionType,
    config,
    toPhone,
    utilityTemplate,
    bodyParams,
    fallbackText,
    headerImageUrl,
    idempotencyKey,
  } = params

  if (await alreadyLogged(supabaseAdmin, idempotencyKey)) {
    return { ok: true, status: 'skipped', error: 'Already sent' }
  }

  const isSandbox = config.templateMode === 'sandbox'
  const sessionOpen = isSandbox ? await hasOpen24hWindow(supabaseAdmin, orgId, toPhone) : false

  const callGraphMessages = async (payloadBody: Record<string, unknown>) => {
    const resp = await fetch(`https://graph.facebook.com/${GRAPH_VERSION}/${config.phoneNumberId}/messages`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${config.accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payloadBody),
    })
    const raw = await resp.json()
    const ok = resp.ok && Array.isArray(raw?.messages) && Boolean(raw.messages[0]?.id)
    return {
      ok,
      messageId: ok ? String(raw.messages[0].id) : '',
      errCode: Number(raw?.error?.code ?? 0),
      errText: ok ? '' : String(raw?.error?.message ?? `HTTP ${resp.status}`),
    }
  }

  let templateNameUsed = isSandbox ? 'hello_world' : utilityTemplate
  let messageId = ''
  let sendOk = false
  let errText = ''

  try {
    if (isSandbox) {
      // In Sandbox mode: if the recipient opened a 24h CSW (messaged "+1 555-192-8995"),
      // deliver the rich formatted itemized PG message + meter photo directly!
      if (sessionOpen) {
        templateNameUsed = headerImageUrl ? 'sandbox_image_caption' : 'sandbox_session_text'
        const richBody: Record<string, unknown> = headerImageUrl
          ? {
              messaging_product: 'whatsapp',
              recipient_type: 'individual',
              to: toPhone,
              type: 'image',
              image: { link: headerImageUrl, caption: fallbackText },
            }
          : {
              messaging_product: 'whatsapp',
              recipient_type: 'individual',
              to: toPhone,
              type: 'text',
              text: { body: fallbackText },
            }
        const richRes = await callGraphMessages(richBody)
        sendOk = richRes.ok
        messageId = richRes.messageId
        errText = richRes.errText

        // Automatic fallback to hello_world template if 24h CSW lapsed (Meta code 131047)
        if (!sendOk && richRes.errCode === 131047) {
          templateNameUsed = 'hello_world'
          const tmplRes = await callGraphMessages({
            messaging_product: 'whatsapp',
            to: toPhone,
            type: 'template',
            template: { name: 'hello_world', language: { code: 'en_US' } },
          })
          sendOk = tmplRes.ok
          messageId = tmplRes.messageId
          errText = tmplRes.errText
        }
      } else {
        const tmplRes = await callGraphMessages({
          messaging_product: 'whatsapp',
          to: toPhone,
          type: 'template',
          template: { name: 'hello_world', language: { code: 'en_US' } },
        })
        sendOk = tmplRes.ok
        messageId = tmplRes.messageId
        errText = tmplRes.errText
      }
    } else {
      const components: Array<Record<string, unknown>> = []
      if (headerImageUrl) {
        components.push({
          type: 'header',
          parameters: [{ type: 'image', image: { link: headerImageUrl } }],
        })
      }
      if (bodyParams.length > 0) {
        components.push({
          type: 'body',
          parameters: bodyParams.map((text) => ({ type: 'text', text: text.trim() || '-' })),
        })
      }
      const templatePayload: Record<string, unknown> = {
        name: utilityTemplate,
        language: { code: config.templateLang },
      }
      if (components.length > 0) templatePayload.components = components

      const tmplRes = await callGraphMessages({
        messaging_product: 'whatsapp',
        to: toPhone,
        type: 'template',
        template: templatePayload,
      })
      sendOk = tmplRes.ok
      messageId = tmplRes.messageId
      errText = tmplRes.errText
    }
  } catch (err) {
    errText = String(err)
  }

  await supabaseAdmin.from('whatsapp_logs').upsert(
    {
      org_id: orgId,
      action_type: actionType,
      direction: 'outbound',
      recipient_phone: toPhone,
      template_name: templateNameUsed,
      meta_message_id: messageId,
      status: sendOk ? 'sent' : 'failed',
      error_message: errText,
      payload_summary: fallbackText.slice(0, 240),
      idempotency_key: idempotencyKey ?? null,
    },
    { onConflict: 'idempotency_key' },
  )

  return sendOk
    ? { ok: true, status: 'sent', messageId }
    : { ok: false, status: 'failed', error: errText }
}

async function dispatchMeterBillForReading(
  supabaseAdmin: ReturnType<typeof createClient>,
  config: OrgWaConfig,
  orgId: string,
  readingId: string,
) {
  const { data: reading, error: rErr } = await supabaseAdmin
    .from('meter_readings')
    .select(
      'id, org_id, property_id, room_id, previous_reading, current_reading, units, per_tenant_share, photo_url, billing_month, status, rooms(room_no), properties(name)',
    )
    .eq('id', readingId)
    .eq('org_id', orgId)
    .single()
  if (rErr || !reading) throw new Error('Meter reading not found')

  const [{ data: orgRow }, { data: tenancies }] = await Promise.all([
    supabaseAdmin.from('organizations').select('name, owner_upi_id').eq('id', orgId).single(),
    supabaseAdmin
      .from('tenancies')
      .select('id, tenant_name, tenant_phone, monthly_rent')
      .eq('room_id', reading.room_id)
      .in('status', ['active', 'notice', 'checkout_pending']),
  ])

  const tenList = tenancies ?? []
  const tenIds = tenList.map((t) => t.id)
  const { data: unpaidInvs } = tenIds.length
    ? await supabaseAdmin
        .from('invoices')
        .select('tenancy_id, billing_month, rent_amount, electricity_amount, total_amount, paid_amount, status')
        .in('tenancy_id', tenIds)
    : { data: [] }

  const roomObj = Array.isArray(reading.rooms) ? reading.rooms[0] : reading.rooms
  const propObj = Array.isArray(reading.properties) ? reading.properties[0] : reading.properties
  const roomNo = String(roomObj?.room_no ?? '-')
  const pgName = String(propObj?.name ?? orgRow?.name ?? 'PG')
  const upiText = String(orgRow?.owner_upi_id || 'Pay via PG App')
  const imageUrl = await resolveAccessibleImageUrl(supabaseAdmin, String(reading.photo_url ?? ''))
  const usePhotoTemplate = imageUrl.length > 0

  let sent = 0
  let failed = 0
  let skipped = 0
  const details: Array<Record<string, unknown>> = []

  for (const ten of tenList) {
    const toPhone = normalizeIndiaPhone(ten.tenant_phone)
    if (!toPhone) {
      skipped++
      details.push({ tenancy_id: ten.id, status: 'skipped', error: 'No valid phone' })
      continue
    }

    const myInvs = (unpaidInvs ?? []).filter((inv) => inv.tenancy_id === ten.id)
    const curInv = myInvs.find((inv) => inv.billing_month === reading.billing_month)
    const monthRent = Number(curInv?.rent_amount ?? ten.monthly_rent ?? 0)
    const prevPending = myInvs
      .filter((inv) => inv.billing_month !== reading.billing_month && inv.status !== 'paid')
      .reduce((sum, inv) => sum + Math.max(Number(inv.total_amount ?? 0) - Number(inv.paid_amount ?? 0), 0), 0)
    const totalPayable = curInv
      ? Math.max(Number(curInv.total_amount ?? 0) - Number(curInv.paid_amount ?? 0), 0) + prevPending
      : monthRent + Number(reading.per_tenant_share ?? 0) + prevPending

    const meterShare = formatInr(reading.per_tenant_share)
    const fallbackText =
      `*${pgName} · Bill (${reading.billing_month})*\n` +
      `Hi ${ten.tenant_name ?? 'Resident'} (Room ${roomNo}),\n` +
      `• Rent: ₹${formatInr(monthRent)}\n` +
      `• Electricity (${formatKwh(reading.previous_reading)} → ${formatKwh(reading.current_reading)} = ${formatKwh(reading.units)} kWh): ₹${meterShare}\n` +
      (prevPending > 0 ? `• Previous Due: ₹${formatInr(prevPending)}\n` : '') +
      `*Total Payable: ₹${formatInr(totalPayable)}*\n` +
      `UPI: ${upiText}\n` +
      `Reply with your UPI screenshot here after payment.`

    const res = await sendMetaTemplate({
      supabaseAdmin,
      orgId,
      actionType: 'meter_bill',
      config,
      toPhone,
      utilityTemplate: usePhotoTemplate ? config.billWithMeterTemplate : config.billSummaryTemplate,
      headerImageUrl: usePhotoTemplate ? imageUrl : undefined,
      fallbackText,
      bodyParams: [
        String(ten.tenant_name ?? 'Resident'),
        roomNo,
        pgName,
        String(reading.billing_month ?? ''),
        formatInr(monthRent),
        formatKwh(reading.previous_reading),
        formatKwh(reading.current_reading),
        formatKwh(reading.units),
        meterShare,
        formatInr(prevPending),
        formatInr(totalPayable),
        upiText,
      ],
      idempotencyKey: `meter:${reading.id}:${ten.id}`,
    })
    if (res.status === 'skipped') skipped++
    else if (res.ok) sent++
    else failed++
    details.push({ tenancy_id: ten.id, to: toPhone, ...res })
  }

  return { sent, failed, skipped, with_photo: usePhotoTemplate, details }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? ''
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    const supabaseAdmin = createClient(supabaseUrl, serviceKey)

    const cronSecret = Deno.env.get('WHATSAPP_CRON_SECRET') ?? ''
    const headerCron = req.headers.get('x-cron-secret') ?? ''
    const isCronAuthorized = cronSecret.length > 0 && headerCron === cronSecret

    const body = await req.json()
    const action = String(body.action ?? '')

    // Cron 1: 8:00 PM Daily Owner Snapshot fan-out across all active backend-registered PGs.
    if (action === 'daily_snapshot_all') {
      if (!isCronAuthorized) return jsonResp({ error: 'Unauthorized cron call' }, 401)
      const { data: accounts, error: accErr } = await supabaseAdmin
        .from('org_whatsapp_accounts')
        .select('org_id')
        .eq('is_active', true)
      if (accErr) throw accErr

      const summary = []
      for (const row of accounts ?? []) {
        const cfg = await resolveOrgCredentials(supabaseAdmin, row.org_id)
        if (!cfg) continue
        const { data: snap } = await supabaseAdmin.rpc('compute_org_daily_snapshot', { p_org_id: row.org_id })
        const ownerPhone = normalizeIndiaPhone(snap?.owner_phone)
        if (!ownerPhone) {
          summary.push({ org_id: row.org_id, status: 'skipped', error: 'No owner phone' })
          continue
        }
        const snapText =
          `*${snap?.org_name || 'PG'} · Daily 8 PM Summary (${snap?.for_date ?? ''})*\n` +
          `• Collected Today: ₹${formatInr(snap?.collected_today)}\n` +
          `• Pending Balance: ₹${formatInr(snap?.pending_balance)}\n` +
          `• Staff Cash-in-Hand: ₹${formatInr(snap?.cash_in_hand)}`
        const res = await sendMetaTemplate({
          supabaseAdmin,
          orgId: row.org_id,
          actionType: 'daily_snapshot',
          config: cfg,
          toPhone: ownerPhone,
          utilityTemplate: cfg.dailySnapshotTemplate,
          fallbackText: snapText,
          bodyParams: [
            String(snap?.for_date ?? ''),
            formatInr(snap?.collected_today),
            formatInr(snap?.pending_balance),
            formatInr(snap?.cash_in_hand),
          ],
          idempotencyKey: `snap:${row.org_id}:${snap?.for_date ?? ''}`,
        })
        summary.push({ org_id: row.org_id, ...res })
      }
      return jsonResp({ ok: true, count: summary.length, results: summary })
    }

    // Cron 2: Auto-publish & send WhatsApp itemized bill for readings past their 1-hour grace window.
    if (action === 'auto_publish_due_meters') {
      if (!isCronAuthorized) return jsonResp({ error: 'Unauthorized cron call' }, 401)
      const nowIso = new Date().toISOString()
      const { data: dueReadings, error: dErr } = await supabaseAdmin
        .from('meter_readings')
        .select('id, org_id')
        .eq('status', 'pending_owner')
        .not('auto_publish_at', 'is', null)
        .lte('auto_publish_at', nowIso)
        .limit(50)
      if (dErr) throw dErr

      const processed = []
      for (const r of dueReadings ?? []) {
        await supabaseAdmin.rpc('system_auto_publish_meter_reading', { p_reading_id: r.id })
        const cfg = await resolveOrgCredentials(supabaseAdmin, r.org_id)
        if (cfg) {
          const billRes = await dispatchMeterBillForReading(supabaseAdmin, cfg, r.org_id, r.id)
          processed.push({ reading_id: r.id, ...billRes })
        } else {
          processed.push({ reading_id: r.id, published: true, whatsapp: 'skipped (not configured)' })
        }
      }
      return jsonResp({ ok: true, count: processed.length, results: processed })
    }

    const orgId = String(body.org_id ?? '')
    if (!orgId) return jsonResp({ error: 'org_id required' }, 400)

    let callerRoles: string[] = []
    if (!isCronAuthorized) {
      const authHeader = req.headers.get('Authorization') ?? ''
      const supabaseUser = createClient(supabaseUrl, anonKey, {
        global: { headers: { Authorization: authHeader } },
      })
      const { data: callerData, error: callerErr } = await supabaseUser.auth.getUser()
      if (callerErr || !callerData.user) return jsonResp({ error: 'Unauthorized' }, 401)

      const { data: memberships } = await supabaseAdmin
        .from('org_memberships')
        .select('role')
        .eq('org_id', orgId)
        .eq('user_id', callerData.user.id)
        .eq('is_active', true)

      callerRoles = (memberships ?? []).map((m) => String(m.role))
      if (callerRoles.length === 0) return jsonResp({ error: 'Unauthorized org access' }, 403)
    }

    const config = await resolveOrgCredentials(supabaseAdmin, orgId)
    if (!config) {
      return jsonResp(
        {
          ok: false,
          configured: false,
          error: 'WhatsApp Cloud API is not configured yet for this PG in backend.',
        },
        412,
      )
    }

    if (action === 'send_meter_bill') {
      if (!isCronAuthorized && !callerRoles.includes('owner')) {
        return jsonResp({ error: 'Only PG Owner can dispatch published meter bills' }, 403)
      }
      const readingId = String(body.reading_id ?? '')
      if (!readingId) return jsonResp({ error: 'reading_id required' }, 400)
      const res = await dispatchMeterBillForReading(supabaseAdmin, config, orgId, readingId)
      return jsonResp({ ok: true, configured: true, template_mode: config.templateMode, ...res })
    }

    if (action === 'remind_pending') {
      if (!isCronAuthorized && !callerRoles.includes('owner')) {
        return jsonResp({ error: 'Only PG Owner can send bulk rent reminders' }, 403)
      }
      const invoiceIds: string[] = Array.isArray(body.invoice_ids)
        ? body.invoice_ids.map((v: unknown) => String(v)).filter(Boolean)
        : []
      if (invoiceIds.length === 0) return jsonResp({ error: 'invoice_ids required' }, 400)

      const [{ data: orgRow }, { data: invRows, error: invErr }] = await Promise.all([
        supabaseAdmin.from('organizations').select('name, owner_upi_id').eq('id', orgId).single(),
        supabaseAdmin
          .from('invoices')
          .select('id, billing_month, total_amount, paid_amount, property_id, tenancy_id, tenancies(tenant_name, tenant_phone, room_id, rooms(room_no)), properties(name)')
          .eq('org_id', orgId)
          .in('id', invoiceIds),
      ])
      if (invErr) throw invErr

      let sent = 0
      let failed = 0
      let skipped = 0
      const details: Array<Record<string, unknown>> = []

      for (const inv of invRows ?? []) {
        const due = Math.max(Number(inv.total_amount ?? 0) - Number(inv.paid_amount ?? 0), 0)
        if (due <= 0) {
          skipped++
          continue
        }
        const ten = Array.isArray(inv.tenancies) ? inv.tenancies[0] : inv.tenancies
        const prop = Array.isArray(inv.properties) ? inv.properties[0] : inv.properties
        const roomObj = ten && Array.isArray(ten.rooms) ? ten.rooms[0] : ten?.rooms
        const toPhone = normalizeIndiaPhone(ten?.tenant_phone)
        if (!toPhone) {
          skipped++
          details.push({ invoice_id: inv.id, status: 'skipped', error: 'No valid phone' })
          continue
        }

        const propName = String(prop?.name ?? orgRow?.name ?? 'PG')
        const roomNo = String(roomObj?.room_no ?? '-')
        const ownerUpi = String(orgRow?.owner_upi_id || 'Owner UPI')
        const reminderText =
          `Hi ${ten?.tenant_name ?? 'Resident'}, gentle reminder for *${inv.billing_month ?? ''}* PG rent at ${propName} (Room ${roomNo}).\n` +
          `*Balance Due: ₹${formatInr(due)}*\n` +
          `Pay via UPI: ${ownerUpi}\n` +
          `Reply with your UPI screenshot here once paid.`

        const res = await sendMetaTemplate({
          supabaseAdmin,
          orgId,
          actionType: 'remind_pending',
          config,
          toPhone,
          utilityTemplate: config.rentReminderTemplate,
          fallbackText: reminderText,
          bodyParams: [
            String(ten?.tenant_name ?? 'Resident'),
            String(inv.billing_month ?? ''),
            formatInr(due),
            propName,
            roomNo,
            ownerUpi,
          ],
        })
        if (res.ok) sent++
        else failed++
        details.push({ invoice_id: inv.id, to: toPhone, ...res })
      }

      return jsonResp({ ok: true, configured: true, template_mode: config.templateMode, sent, failed, skipped, details })
    }

    if (action === 'payment_alert') {
      if (!isCronAuthorized && !callerRoles.some((r) => r === 'owner' || r === 'caretaker')) {
        return jsonResp({ error: 'Unauthorized role for payment_alert' }, 403)
      }
      const amount = Number(body.amount ?? 0)
      if (!Number.isFinite(amount) || amount <= 5000) {
        return jsonResp({ ok: true, skipped: true, reason: 'Below high-value threshold (Rs 5,000)' })
      }

      const { data: ownerRows } = await supabaseAdmin
        .from('org_memberships')
        .select('user_id')
        .eq('org_id', orgId)
        .eq('role', 'owner')
        .eq('is_active', true)
        .order('created_at', { ascending: true })
        .limit(3)
      const ownerIds = (ownerRows ?? []).map((m) => String(m.user_id)).filter(Boolean)
      let rawOwnerPhone = ''
      if (ownerIds.length > 0) {
        const { data: profRows } = await supabaseAdmin
          .from('profiles')
          .select('phone')
          .in('user_id', ownerIds)
        rawOwnerPhone = String(profRows?.find((p) => String(p.phone ?? '').trim().length > 0)?.phone ?? '')
      }
      const ownerPhone = normalizeIndiaPhone(rawOwnerPhone)
      if (!ownerPhone) {
        return jsonResp({ ok: true, skipped: true, reason: 'Owner phone not available' })
      }

      const refKey = String(body.payment_ref_id ?? '').trim() || `amt_${Math.round(amount)}_${Date.now()}`
      const payerName = String(body.payer_name ?? 'Resident')
      const propName = String(body.property_name ?? 'PG')
      const payMode = String(body.mode ?? 'Payment')
      const refText = String(body.ref_text ?? '-')
      const alertText =
        `*Payment Received (>₹5,000)*\n` +
        `₹${formatInr(amount)} from ${payerName} (${propName})\n` +
        `Mode: ${payMode} · Ref: ${refText}`

      const res = await sendMetaTemplate({
        supabaseAdmin,
        orgId,
        actionType: 'payment_alert',
        config,
        toPhone: ownerPhone,
        utilityTemplate: config.paymentAlertTemplate,
        fallbackText: alertText,
        bodyParams: [
          formatInr(amount),
          payerName,
          propName,
          payMode,
          refText,
        ],
        idempotencyKey: `pay:${orgId}:${refKey}`,
      })
      return jsonResp({ ok: res.ok, configured: true, ...res })
    }

    if (action === 'daily_snapshot') {
      if (!isCronAuthorized && !callerRoles.includes('owner')) {
        return jsonResp({ error: 'Only PG Owner can trigger daily_snapshot' }, 403)
      }
      const { data: snap, error: snapErr } = await supabaseAdmin.rpc('compute_org_daily_snapshot', { p_org_id: orgId })
      if (snapErr) throw snapErr
      const ownerPhone = normalizeIndiaPhone(snap?.owner_phone)
      if (!ownerPhone) return jsonResp({ ok: false, error: 'Owner phone missing' }, 400)

      const snapText =
        `*${snap?.org_name || 'PG'} · Daily 8 PM Summary (${snap?.for_date ?? ''})*\n` +
        `• Collected Today: ₹${formatInr(snap?.collected_today)}\n` +
        `• Pending Balance: ₹${formatInr(snap?.pending_balance)}\n` +
        `• Staff Cash-in-Hand: ₹${formatInr(snap?.cash_in_hand)}`

      const res = await sendMetaTemplate({
        supabaseAdmin,
        orgId,
        actionType: 'daily_snapshot',
        config,
        toPhone: ownerPhone,
        utilityTemplate: config.dailySnapshotTemplate,
        fallbackText: snapText,
        bodyParams: [
          String(snap?.for_date ?? ''),
          formatInr(snap?.collected_today),
          formatInr(snap?.pending_balance),
          formatInr(snap?.cash_in_hand),
        ],
        idempotencyKey: body.force === true ? undefined : `snap:${orgId}:${snap?.for_date ?? ''}`,
      })
      return jsonResp({ ok: res.ok, configured: true, snapshot: snap, ...res })
    }

    return jsonResp({ error: `Unsupported action: ${action}` }, 400)
  } catch (err) {
    return jsonResp({ error: String(err) }, 500)
  }
})

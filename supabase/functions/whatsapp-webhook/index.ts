// Supabase Edge Function: whatsapp-webhook
// Handles Meta WhatsApp Cloud API verification challenge (GET) + inbound chatbot & UPI screenshot submission (POST).
// Tracks active 24h Customer Service Windows in whatsapp_sessions and routes tenant UPI screenshots
// directly into public.payments (status = 'pending_verification') so Owner Approvals updates immediately.
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const GRAPH_VERSION = Deno.env.get('WHATSAPP_GRAPH_VERSION') || 'v25.0'

function normalizeIndiaPhone(raw: unknown): string {
  const digits = String(raw ?? '').replace(/\D/g, '')
  if (digits.length < 10) return digits
  const last10 = digits.slice(-10)
  return `91${last10}`
}

function formatInr(val: unknown): string {
  const n = Math.round(Number(val ?? 0))
  return Number.isFinite(n) ? n.toLocaleString('en-IN') : '0'
}

function parseUtrFromText(text: string): string {
  const m = text.match(/\b\d{12}\b/)
  if (m) return m[0]
  const refMatch = text.match(/(?:utr|ref|txn)[:\s#-]*([A-Za-z0-9]{8,22})/i)
  return refMatch ? refMatch[1].toUpperCase() : ''
}

function parseAmountFromText(text: string): number | null {
  const m = text.match(/(?:rs\.?|inr|₹)\s*([0-9,]+(?:\.[0-9]{1,2})?)/i)
  if (!m) return null
  const val = Number(m[1].replace(/,/g, ''))
  return Number.isFinite(val) && val > 0 ? val : null
}

async function verifyMetaSignature(req: Request, rawBody: string): Promise<boolean> {
  const appSecret = Deno.env.get('META_APP_SECRET') ?? ''
  if (!appSecret) return true // Signature verification enforced whenever META_APP_SECRET is configured.

  const sigHeader = req.headers.get('x-hub-signature-256') ?? ''
  if (!sigHeader.startsWith('sha256=')) return false
  const receivedHex = sigHeader.slice('sha256='.length).toLowerCase()

  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(appSecret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  )
  const mac = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(rawBody))
  const expectedHex = Array.from(new Uint8Array(mac))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('')
  return expectedHex === receivedHex
}

async function sendServiceReply(params: {
  phoneNumberId: string
  accessToken: string
  toPhone?: string
  bsuid?: string
  body: Record<string, unknown>
}) {
  const target: Record<string, unknown> = params.toPhone
    ? { to: params.toPhone }
    : params.bsuid
      ? { recipient: params.bsuid }
      : {}
  if (Object.keys(target).length === 0) return { ok: false, error: 'No recipient address' }

  const resp = await fetch(`https://graph.facebook.com/${GRAPH_VERSION}/${params.phoneNumberId}/messages`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${params.accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      messaging_product: 'whatsapp',
      recipient_type: 'individual',
      ...target,
      ...params.body,
    }),
  })
  const raw = await resp.json()
  const ok = resp.ok && Array.isArray(raw?.messages) && Boolean(raw.messages[0]?.id)
  return {
    ok,
    messageId: ok ? String(raw.messages[0].id) : '',
    error: ok ? '' : String(raw?.error?.message ?? `HTTP ${resp.status}`),
  }
}

async function downloadAndStoreMedia(params: {
  supabaseAdmin: ReturnType<typeof createClient>
  accessToken: string
  orgId: string
  mediaId: string
  mimeType: string
}): Promise<string> {
  // Step 1: Resolve ephemeral download URL (valid 5 minutes) from Meta Graph API
  const metaResp = await fetch(`https://graph.facebook.com/${GRAPH_VERSION}/${encodeURIComponent(params.mediaId)}`, {
    headers: { Authorization: `Bearer ${params.accessToken}` },
  })
  const metaJson = await metaResp.json()
  const downloadUrl = String(metaJson?.url ?? '')
  if (!metaResp.ok || !downloadUrl) {
    throw new Error(`Meta media lookup failed: ${metaJson?.error?.message ?? metaResp.status}`)
  }

  // Step 2: Download raw binary using the same Bearer token
  const binResp = await fetch(downloadUrl, {
    headers: { Authorization: `Bearer ${params.accessToken}` },
  })
  if (!binResp.ok) {
    throw new Error(`Meta media download failed: HTTP ${binResp.status}`)
  }
  const bytes = new Uint8Array(await binResp.arrayBuffer())
  const ext = params.mimeType.includes('png') ? 'png' : 'jpg'
  const path = `${params.orgId}/whatsapp-payments/${Date.now()}_${params.mediaId}.${ext}`

  const { error: upErr } = await params.supabaseAdmin.storage
    .from('pg-evidence')
    .upload(path, bytes, { contentType: params.mimeType || 'image/jpeg', upsert: false })
  if (upErr) throw upErr

  const { data: urlData } = params.supabaseAdmin.storage.from('pg-evidence').getPublicUrl(path)
  return String(urlData?.publicUrl ?? '')
}

Deno.serve(async (req) => {
  // Meta Webhook Setup Challenge (GET)
  if (req.method === 'GET') {
    const url = new URL(req.url)
    const mode = url.searchParams.get('hub.mode')
    const token = url.searchParams.get('hub.verify_token')
    const challenge = url.searchParams.get('hub.challenge') ?? ''
    const expectedToken = Deno.env.get('WHATSAPP_VERIFY_TOKEN') ?? ''

    if (mode === 'subscribe' && expectedToken.length > 0 && token === expectedToken) {
      return new Response(challenge, { status: 200, headers: { 'Content-Type': 'text/plain' } })
    }
    return new Response('Forbidden', { status: 403 })
  }

  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 })
  }

  try {
    const rawBody = await req.text()
    const validSig = await verifyMetaSignature(req, rawBody)
    if (!validSig) {
      return new Response('Invalid signature', { status: 403 })
    }

    const payload = JSON.parse(rawBody)
    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    const supabaseAdmin = createClient(supabaseUrl, serviceKey)

    const entries = Array.isArray(payload?.entry) ? payload.entry : []
    for (const entry of entries) {
      const changes = Array.isArray(entry?.changes) ? entry.changes : []
      for (const change of changes) {
        const value = change?.value ?? {}
        const phoneNumberId = String(value?.metadata?.phone_number_id ?? '').trim()
        if (!phoneNumberId) continue

        const messages = Array.isArray(value?.messages) ? value.messages : []
        if (messages.length === 0) continue

        // Resolve matching PG organization config by phone_number_id
        const { data: acc } = await supabaseAdmin
          .from('org_whatsapp_accounts')
          .select('org_id, phone_number_id, access_token, is_active')
          .eq('phone_number_id', phoneNumberId)
          .eq('is_active', true)
          .maybeSingle()

        const orgId = acc?.org_id ? String(acc.org_id) : ''
        const accessToken = acc?.access_token ? String(acc.access_token) : (Deno.env.get('WHATSAPP_TOKEN') ?? '')
        if (!orgId || !accessToken) continue

        for (const msg of messages) {
          const fromPhone = normalizeIndiaPhone(msg?.from ?? '')
          const last10 = fromPhone.slice(-10)
          const bsuid = String(msg?.from_user_id ?? msg?.user_id ?? '').trim()
          const msgType = String(msg?.type ?? 'text')

          // Track active 24-hour Customer Service Window
          if (fromPhone) {
            await supabaseAdmin.from('whatsapp_sessions').upsert(
              {
                org_id: orgId,
                phone: fromPhone,
                bsuid,
                last_inbound_at: new Date().toISOString(),
                last_message_type: msgType,
                updated_at: new Date().toISOString(),
              },
              { onConflict: 'org_id,phone' },
            )
          }

          // Match active tenant inside this org by 10-digit mobile number
          const [{ data: orgRow }, { data: tenRows }] = await Promise.all([
            supabaseAdmin.from('organizations').select('name, owner_upi_id').eq('id', orgId).single(),
            last10.length === 10
              ? supabaseAdmin
                  .from('tenancies')
                  .select('id, property_id, tenant_user_id, tenant_name, tenant_phone, monthly_rent, room_id, rooms(room_no), properties(name)')
                  .eq('org_id', orgId)
                  .in('status', ['active', 'notice', 'checkout_pending'])
              : Promise.resolve({ data: [] }),
          ])

          const matchedTenancy = (tenRows ?? []).find(
            (t) => String(t.tenant_phone ?? '').replace(/\D/g, '').slice(-10) === last10,
          )

          const { data: unpaidInvs } = matchedTenancy
            ? await supabaseAdmin
                .from('invoices')
                .select('id, billing_month, rent_amount, electricity_amount, total_amount, paid_amount, status')
                .eq('tenancy_id', matchedTenancy.id)
                .neq('status', 'paid')
                .order('billing_month', { ascending: true })
            : { data: [] }

          const targetInv = (unpaidInvs ?? [])[0]
          const dueAmount = targetInv
            ? Math.max(Number(targetInv.total_amount ?? 0) - Number(targetInv.paid_amount ?? 0), 0)
            : 0
          const totalOutstanding = (unpaidInvs ?? []).reduce(
            (s, inv) => s + Math.max(Number(inv.total_amount ?? 0) - Number(inv.paid_amount ?? 0), 0),
            0,
          )

          const roomObj = matchedTenancy && Array.isArray(matchedTenancy.rooms)
            ? matchedTenancy.rooms[0]
            : matchedTenancy?.rooms
          const propObj = matchedTenancy && Array.isArray(matchedTenancy.properties)
            ? matchedTenancy.properties[0]
            : matchedTenancy?.properties
          const pgName = String(propObj?.name ?? orgRow?.name ?? 'Your PG')
          const roomNo = String(roomObj?.room_no ?? '-')
          const ownerUpi = String(orgRow?.owner_upi_id || 'Ask PG Owner for UPI ID')

          // CASE 1: Resident uploaded a UPI screenshot image via WhatsApp -> create pending payment proof!
          if (msgType === 'image' && msg?.image?.id) {
            const mediaId = String(msg.image.id)
            const mimeType = String(msg.image.mime_type ?? 'image/jpeg')
            const caption = String(msg.image.caption ?? '').trim()

            if (!matchedTenancy) {
              const rep = await sendServiceReply({
                phoneNumberId,
                accessToken,
                toPhone: fromPhone || undefined,
                bsuid: bsuid || undefined,
                body: {
                  type: 'text',
                  text: {
                    body: `Thanks for the screenshot! Your WhatsApp number (${last10 || 'unknown'}) isn't linked to an active room yet at ${pgName}. Please ask your Caretaker or PG Owner to update your registered mobile number.`,
                  },
                },
              })
              await supabaseAdmin.from('whatsapp_logs').insert({
                org_id: orgId,
                action_type: 'inbound_payment',
                direction: 'inbound',
                recipient_phone: fromPhone || bsuid,
                template_name: 'image_unmatched',
                meta_message_id: rep.messageId,
                status: rep.ok ? 'sent' : 'failed',
                error_message: rep.error,
                payload_summary: 'Image from unmatched phone',
              })
              continue
            }

            if (!targetInv || dueAmount <= 0) {
              const rep = await sendServiceReply({
                phoneNumberId,
                accessToken,
                toPhone: fromPhone || undefined,
                bsuid: bsuid || undefined,
                body: {
                  type: 'text',
                  text: {
                    body: `Hi ${matchedTenancy.tenant_name}, you have no pending rent/electricity dues at ${pgName} right now. Send a message anytime if you need help!`,
                  },
                },
              })
              await supabaseAdmin.from('whatsapp_logs').insert({
                org_id: orgId,
                action_type: 'inbound_payment',
                direction: 'inbound',
                recipient_phone: fromPhone || bsuid,
                template_name: 'image_no_pending_invoice',
                meta_message_id: rep.messageId,
                status: rep.ok ? 'sent' : 'failed',
                error_message: rep.error,
                payload_summary: 'Screenshot received with 0 due',
              })
              continue
            }

            const proofUrl = await downloadAndStoreMedia({
              supabaseAdmin,
              accessToken,
              orgId,
              mediaId,
              mimeType,
            })

            const parsedUtr = parseUtrFromText(caption) || `WA-${mediaId.slice(-8).toUpperCase()}`
            const parsedAmount = parseAmountFromText(caption) ?? dueAmount

            await supabaseAdmin.from('payments').insert({
              org_id: orgId,
              property_id: matchedTenancy.property_id,
              invoice_id: targetInv.id,
              tenancy_id: matchedTenancy.id,
              tenant_user_id: matchedTenancy.tenant_user_id,
              amount: parsedAmount,
              mode: 'upi',
              utr_number: parsedUtr,
              proof_url: proofUrl,
              status: 'pending_verification',
              submitted_by: matchedTenancy.tenant_user_id,
            })

            await supabaseAdmin
              .from('invoices')
              .update({ status: 'pending_verification' })
              .eq('id', targetInv.id)

            const replyText =
              `Payment proof received, ${matchedTenancy.tenant_name}!\n` +
              `Amount: ₹${formatInr(parsedAmount)} (${targetInv.billing_month})\n` +
              `Ref / UTR: ${parsedUtr}\n` +
              `Sent to PG Owner for verification — your PDF receipt will unlock as soon as confirmed.`

            const rep = await sendServiceReply({
              phoneNumberId,
              accessToken,
              toPhone: fromPhone || undefined,
              bsuid: bsuid || undefined,
              body: { type: 'text', text: { body: replyText } },
            })

            await supabaseAdmin.from('whatsapp_logs').insert({
              org_id: orgId,
              action_type: 'inbound_payment',
              direction: 'inbound',
              recipient_phone: fromPhone || bsuid,
              template_name: 'upi_screenshot_submitted',
              meta_message_id: rep.messageId,
              status: rep.ok ? 'sent' : 'failed',
              error_message: rep.error,
              payload_summary: `${matchedTenancy.tenant_name} · ₹${formatInr(parsedAmount)} · UTR ${parsedUtr}`.slice(0, 240),
            })
            continue
          }

          // CASE 2: Text / Interactive button tap -> Interactive PG Payment Guidance Chatbot
          const incomingText =
            msgType === 'interactive'
              ? String(msg?.interactive?.button_reply?.id ?? msg?.interactive?.list_reply?.id ?? '')
              : String(msg?.text?.body ?? '').trim()

          let replyBody: Record<string, unknown>
          if (!matchedTenancy) {
            replyBody = {
              type: 'text',
              text: {
                body: `Welcome to ${pgName}! Your WhatsApp number isn't linked to an active room yet. Ask your Caretaker or PG Owner to register your 10-digit number in Nivanta.`,
              },
            }
          } else if (totalOutstanding <= 0) {
            replyBody = {
              type: 'text',
              text: {
                body: `Hi ${matchedTenancy.tenant_name} (Room ${roomNo} · ${pgName})! All your rent & electricity bills are paid up ✓.`,
              },
            }
          } else if (incomingText === 'btn_pay_instructions') {
            replyBody = {
              type: 'text',
              text: {
                body:
                  `Pay directly to PG Owner UPI:\n` +
                  `UPI ID: ${ownerUpi}\n` +
                  `Pending (${targetInv?.billing_month ?? 'Current'}): ₹${formatInr(totalOutstanding)}\n\n` +
                  `After paying, just *send the payment screenshot directly in this chat* (add your 12-digit UTR in the caption if handy).`,
              },
            }
          } else {
            replyBody = {
              type: 'interactive',
              interactive: {
                type: 'button',
                body: {
                  text:
                    `Hi ${matchedTenancy.tenant_name} (Room ${roomNo} · ${pgName})\n` +
                    `Current Balance Due: *₹${formatInr(totalOutstanding)}*\n` +
                    `Owner UPI ID: *${ownerUpi}*\n\n` +
                    `Reply with your *UPI payment screenshot* anytime to submit for instant owner approval.`,
                },
                action: {
                  buttons: [
                    {
                      type: 'reply',
                      reply: { id: 'btn_pay_instructions', title: 'How to Submit Proof' },
                    },
                  ],
                },
              },
            }
          }

          const rep = await sendServiceReply({
            phoneNumberId,
            accessToken,
            toPhone: fromPhone || undefined,
            bsuid: bsuid || undefined,
            body: replyBody,
          })

          await supabaseAdmin.from('whatsapp_logs').insert({
            org_id: orgId,
            action_type: 'chatbot_reply',
            direction: 'inbound',
            recipient_phone: fromPhone || bsuid,
            template_name: incomingText === 'btn_pay_instructions' ? 'chatbot_instructions' : 'chatbot_menu',
            meta_message_id: rep.messageId,
            status: rep.ok ? 'sent' : 'failed',
            error_message: rep.error,
            payload_summary: incomingText.slice(0, 240) || 'Inbound greeting',
          })
        }
      }
    }

    return new Response(JSON.stringify({ ok: true }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    })
  } catch (err) {
    return new Response(JSON.stringify({ ok: false, error: String(err) }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    })
  }
})

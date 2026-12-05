-- WhatsApp Cloud API Sandbox 24h Session Window & Inbound Chatbot/Payment Webhook Support.
-- Maintains strict security: org_whatsapp_accounts & whatsapp_sessions stay service_role-only.

ALTER TABLE public.whatsapp_logs
  DROP CONSTRAINT IF EXISTS whatsapp_logs_action_type_check;

ALTER TABLE public.whatsapp_logs
  ADD CONSTRAINT whatsapp_logs_action_type_check
  CHECK (action_type IN (
    'remind_pending',
    'payment_alert',
    'daily_snapshot',
    'meter_bill',
    'test_message',
    'chatbot_reply',
    'inbound_payment'
  ));

ALTER TABLE public.whatsapp_logs
  ADD COLUMN IF NOT EXISTS direction text NOT NULL DEFAULT 'outbound'
    CHECK (direction IN ('outbound', 'inbound')),
  ADD COLUMN IF NOT EXISTS payload_summary text NOT NULL DEFAULT '';

CREATE INDEX IF NOT EXISTS idx_org_whatsapp_phone_number_id
  ON public.org_whatsapp_accounts (phone_number_id)
  WHERE is_active = true;

CREATE TABLE IF NOT EXISTS public.whatsapp_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  phone text NOT NULL,
  bsuid text NOT NULL DEFAULT '',
  last_inbound_at timestamptz NOT NULL DEFAULT now(),
  last_message_type text NOT NULL DEFAULT 'text',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (org_id, phone)
);

CREATE INDEX IF NOT EXISTS idx_whatsapp_sessions_org_inbound
  ON public.whatsapp_sessions (org_id, last_inbound_at DESC);

ALTER TABLE public.whatsapp_sessions ENABLE ROW LEVEL SECURITY;

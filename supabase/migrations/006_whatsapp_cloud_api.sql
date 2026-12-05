-- WhatsApp Cloud API (v27.0) multi-tenant configuration, optional-photo meter bills, & delivery audit log.
-- Tokens live strictly in service-role-protected org_whatsapp_accounts (never exposed to client apps).
-- Example backend registration for a white-label PG owner:
--   INSERT INTO public.org_whatsapp_accounts (org_id, waba_id, phone_number_id, display_phone, access_token, template_mode)
--   VALUES ('<ORG_UUID>', '<WABA_ID>', '<PHONE_NUMBER_ID>', '+9198XXXXXXXX', '<SYSTEM_USER_TOKEN>', 'utility')
--   ON CONFLICT (org_id) DO UPDATE SET
--     waba_id = EXCLUDED.waba_id,
--     phone_number_id = EXCLUDED.phone_number_id,
--     display_phone = EXCLUDED.display_phone,
--     access_token = EXCLUDED.access_token,
--     template_mode = EXCLUDED.template_mode,
--     is_active = true,
--     updated_at = now();

CREATE TABLE IF NOT EXISTS public.org_whatsapp_accounts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid UNIQUE NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  waba_id text NOT NULL DEFAULT '',
  phone_number_id text NOT NULL,
  display_phone text NOT NULL DEFAULT '',
  access_token text NOT NULL,
  template_mode text NOT NULL DEFAULT 'sandbox' CHECK (template_mode IN ('sandbox', 'utility')),
  rent_reminder_template text NOT NULL DEFAULT 'pg_rent_reminder',
  bill_with_meter_template text NOT NULL DEFAULT 'pg_bill_with_meter',
  bill_summary_template text NOT NULL DEFAULT 'pg_bill_summary',
  payment_alert_template text NOT NULL DEFAULT 'pg_payment_alert',
  daily_snapshot_template text NOT NULL DEFAULT 'pg_daily_snapshot',
  template_lang text NOT NULL DEFAULT 'en',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.org_whatsapp_accounts
  ADD COLUMN IF NOT EXISTS bill_with_meter_template text NOT NULL DEFAULT 'pg_bill_with_meter',
  ADD COLUMN IF NOT EXISTS bill_summary_template text NOT NULL DEFAULT 'pg_bill_summary';

-- Per-PG toggle: Manual Owner Verify (false, default) vs 1-Hour Edit Window Auto-Publish (true)
ALTER TABLE public.properties
  ADD COLUMN IF NOT EXISTS auto_publish_meters boolean NOT NULL DEFAULT false;

ALTER TABLE public.meter_readings
  ADD COLUMN IF NOT EXISTS auto_publish_at timestamptz;

CREATE TABLE IF NOT EXISTS public.whatsapp_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  action_type text NOT NULL CHECK (action_type IN ('remind_pending', 'payment_alert', 'daily_snapshot', 'meter_bill')),
  recipient_phone text NOT NULL,
  template_name text NOT NULL,
  meta_message_id text NOT NULL DEFAULT '',
  status text NOT NULL DEFAULT 'sent' CHECK (status IN ('sent', 'failed', 'skipped')),
  error_message text NOT NULL DEFAULT '',
  idempotency_key text UNIQUE,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_whatsapp_logs_org_created
  ON public.whatsapp_logs (org_id, created_at DESC);

ALTER TABLE public.org_whatsapp_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.whatsapp_logs ENABLE ROW LEVEL SECURITY;

-- Restrict org_whatsapp_accounts strictly to service_role (no anon/authenticated policies).
DROP POLICY IF EXISTS wa_logs_owner_select ON public.whatsapp_logs;
CREATE POLICY wa_logs_owner_select ON public.whatsapp_logs FOR SELECT
  USING (public.is_org_owner(org_id));

CREATE OR REPLACE FUNCTION public.get_org_whatsapp_status(p_org_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_row public.org_whatsapp_accounts%ROWTYPE;
BEGIN
  IF NOT public.is_org_member(p_org_id) THEN
    RAISE EXCEPTION 'Unauthorized org access';
  END IF;

  SELECT * INTO v_row
  FROM public.org_whatsapp_accounts
  WHERE org_id = p_org_id
  LIMIT 1;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'configured', false,
      'display_phone', '',
      'template_mode', 'sandbox',
      'is_active', false
    );
  END IF;

  RETURN jsonb_build_object(
    'configured', true,
    'display_phone', v_row.display_phone,
    'template_mode', v_row.template_mode,
    'is_active', v_row.is_active
  );
END;
$$;

-- Allows Owner (or Caretaker during pending_owner window) to edit a pending meter reading & recalculate splits.
CREATE OR REPLACE FUNCTION public.update_pending_meter_reading(
  p_reading_id uuid,
  p_current_reading numeric,
  p_rate_per_unit numeric,
  p_photo_url text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_rec public.meter_readings%ROWTYPE;
  v_units numeric(12,2);
  v_total numeric(10,2);
  v_occ int;
  v_share numeric(10,2);
BEGIN
  SELECT * INTO v_rec FROM public.meter_readings WHERE id = p_reading_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Meter reading not found'; END IF;
  IF v_rec.status <> 'pending_owner' THEN
    RAISE EXCEPTION 'Cannot edit an already published meter reading';
  END IF;
  IF NOT public.is_org_staff(v_rec.org_id, v_rec.property_id) THEN
    RAISE EXCEPTION 'Unauthorized to edit this meter reading';
  END IF;
  IF p_current_reading < v_rec.previous_reading THEN
    RAISE EXCEPTION 'Current reading cannot be below previous reading (%)', v_rec.previous_reading;
  END IF;
  IF p_rate_per_unit <= 0 THEN
    RAISE EXCEPTION 'Electricity rate must be greater than zero';
  END IF;

  v_units := round(p_current_reading - v_rec.previous_reading, 2);
  v_total := round(v_units * p_rate_per_unit, 2);
  v_occ := GREATEST(v_rec.occupied_count, 1);
  v_share := round(v_total / v_occ, 2);

  UPDATE public.meter_readings
  SET current_reading = p_current_reading,
      rate_per_unit = p_rate_per_unit,
      units = v_units,
      total_amount = v_total,
      per_tenant_share = v_share,
      photo_url = CASE WHEN p_photo_url IS NULL THEN photo_url ELSE p_photo_url END
  WHERE id = p_reading_id;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (
    v_rec.org_id,
    v_uid,
    'edit_pending_meter',
    'meter_reading',
    p_reading_id,
    jsonb_build_object('current_reading', p_current_reading, 'rate', p_rate_per_unit, 'per_tenant_share', v_share)
  );
END;
$$;

-- System-only auto-publish for 1-hour grace window readings (called by Edge Function cron with service_role).
CREATE OR REPLACE FUNCTION public.system_auto_publish_meter_reading(p_reading_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_rec public.meter_readings%ROWTYPE;
  v_ten RECORD;
BEGIN
  SELECT * INTO v_rec FROM public.meter_readings WHERE id = p_reading_id;
  IF NOT FOUND OR v_rec.status = 'published' THEN
    RETURN;
  END IF;

  UPDATE public.meter_readings
  SET status = 'published',
      published_by = submitted_by,
      published_at = now()
  WHERE id = p_reading_id;

  UPDATE public.rooms
  SET last_meter_reading = GREATEST(last_meter_reading, v_rec.current_reading)
  WHERE id = v_rec.room_id;

  FOR v_ten IN
    SELECT id, tenant_user_id, monthly_rent
    FROM public.tenancies
    WHERE room_id = v_rec.room_id
      AND status IN ('active', 'notice', 'checkout_pending')
  LOOP
    INSERT INTO public.invoices (
      org_id, property_id, tenancy_id, tenant_user_id,
      billing_month, rent_amount, electricity_amount, meter_reading_id, total_amount
    )
    VALUES (
      v_rec.org_id, v_rec.property_id, v_ten.id, v_ten.tenant_user_id,
      v_rec.billing_month, v_ten.monthly_rent, v_rec.per_tenant_share, p_reading_id,
      v_ten.monthly_rent + v_rec.per_tenant_share
    )
    ON CONFLICT (tenancy_id, billing_month) DO UPDATE
    SET electricity_amount = public.invoices.electricity_amount + EXCLUDED.electricity_amount,
        meter_reading_id = p_reading_id,
        total_amount = public.invoices.rent_amount + public.invoices.electricity_amount + EXCLUDED.electricity_amount;
  END LOOP;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (
    v_rec.org_id,
    v_rec.submitted_by,
    'auto_publish_meter',
    'meter_reading',
    p_reading_id,
    jsonb_build_object('share', v_rec.per_tenant_share, 'occupied', v_rec.occupied_count)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.system_auto_publish_meter_reading(uuid) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.compute_org_daily_snapshot(
  p_org_id uuid,
  p_for_date date DEFAULT (now() AT TIME ZONE 'Asia/Kolkata')::date
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_org_name text := '';
  v_owner_phone text := '';
  v_upi_collected numeric(12,2) := 0;
  v_cash_today numeric(12,2) := 0;
  v_pending_balance numeric(12,2) := 0;
  v_cash_in_hand numeric(12,2) := 0;
BEGIN
  SELECT name INTO v_org_name FROM public.organizations WHERE id = p_org_id;

  SELECT COALESCE(p.phone, '') INTO v_owner_phone
  FROM public.org_memberships m
  JOIN public.profiles p ON p.user_id = m.user_id
  WHERE m.org_id = p_org_id
    AND m.role = 'owner'
    AND m.is_active = true
    AND COALESCE(p.phone, '') <> ''
  ORDER BY m.created_at ASC
  LIMIT 1;

  SELECT COALESCE(SUM(amount), 0) INTO v_upi_collected
  FROM public.payments
  WHERE org_id = p_org_id
    AND status = 'verified'
    AND ((COALESCE(verified_at, created_at) AT TIME ZONE 'Asia/Kolkata')::date = p_for_date);

  SELECT COALESCE(SUM(amount), 0) INTO v_cash_today
  FROM public.cash_ledger
  WHERE org_id = p_org_id
    AND entry_type = 'cash_collected'
    AND ((created_at AT TIME ZONE 'Asia/Kolkata')::date = p_for_date);

  SELECT COALESCE(SUM(GREATEST(total_amount - COALESCE(paid_amount, 0), 0)), 0)
  INTO v_pending_balance
  FROM public.invoices
  WHERE org_id = p_org_id
    AND status <> 'paid';

  SELECT COALESCE(SUM(
    CASE
      WHEN entry_type = 'cash_collected' THEN amount
      WHEN entry_type IN ('expense', 'handover') THEN -amount
      ELSE 0
    END
  ), 0) INTO v_cash_in_hand
  FROM public.cash_ledger
  WHERE org_id = p_org_id;

  RETURN jsonb_build_object(
    'org_id', p_org_id,
    'org_name', COALESCE(v_org_name, ''),
    'owner_phone', COALESCE(v_owner_phone, ''),
    'for_date', p_for_date::text,
    'collected_today', v_upi_collected + v_cash_today,
    'pending_balance', v_pending_balance,
    'cash_in_hand', v_cash_in_hand
  );
END;
$$;

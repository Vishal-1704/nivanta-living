-- ============================================================================
-- Nivanta Enterprise Migration 002: Complete 22-Table Enterprise Schema & RPCs
-- Additive & idempotent on top of schema.sql
-- ============================================================================

-- 1. Upgrade existing tables with additional enterprise columns
ALTER TABLE public.invoices ADD COLUMN IF NOT EXISTS late_fee numeric(10,2) NOT NULL DEFAULT 0;
ALTER TABLE public.invoices ADD COLUMN IF NOT EXISTS paid_amount numeric(10,2) NOT NULL DEFAULT 0;
ALTER TABLE public.payments ADD COLUMN IF NOT EXISTS receipt_no text DEFAULT '';

-- 2. Leads CRM (Enquiry -> Visit Scheduled -> Bed Token Hold -> Converted)
CREATE TABLE IF NOT EXISTS public.leads (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  held_bed_id uuid REFERENCES public.beds(id) ON DELETE SET NULL,
  name text NOT NULL,
  phone text NOT NULL,
  source text NOT NULL DEFAULT 'Walk-in',
  stage text NOT NULL DEFAULT 'enquiry' CHECK (stage IN ('enquiry', 'visit_scheduled', 'token_hold', 'converted', 'lost')),
  visit_at timestamptz,
  token_amount numeric(10,2) NOT NULL DEFAULT 0,
  hold_expires_at timestamptz,
  notes text DEFAULT '',
  created_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 3. Room / Bed Transfers (Caretaker requests -> Owner approves)
CREATE TABLE IF NOT EXISTS public.room_transfers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  tenancy_id uuid NOT NULL REFERENCES public.tenancies(id) ON DELETE CASCADE,
  from_bed_id uuid NOT NULL REFERENCES public.beds(id) ON DELETE CASCADE,
  to_bed_id uuid NOT NULL REFERENCES public.beds(id) ON DELETE CASCADE,
  new_monthly_rent numeric(10,2) NOT NULL,
  meter_snapshot numeric(12,2) NOT NULL DEFAULT 0,
  reason text DEFAULT '',
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  requested_by uuid REFERENCES auth.users(id),
  approved_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 4. Staff Payroll & Owner Property Expenses
CREATE TABLE IF NOT EXISTS public.staff_expenses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  category text NOT NULL DEFAULT 'salary' CHECK (category IN ('caretaker_salary', 'cook_salary', 'building_lease', 'electricity_main', 'wifi_internet', 'maintenance', 'other')),
  staff_or_vendor_name text NOT NULL,
  amount numeric(10,2) NOT NULL,
  expense_month text NOT NULL,
  payment_mode text NOT NULL DEFAULT 'upi',
  receipt_url text DEFAULT '',
  notes text DEFAULT '',
  recorded_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 5. Itemized Deposit Settlements (Checkout Refund Calculator & Ledger)
CREATE TABLE IF NOT EXISTS public.settlements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  tenancy_id uuid NOT NULL REFERENCES public.tenancies(id) ON DELETE CASCADE,
  deposit_held numeric(10,2) NOT NULL DEFAULT 0,
  final_rent_due numeric(10,2) NOT NULL DEFAULT 0,
  final_electricity_due numeric(10,2) NOT NULL DEFAULT 0,
  deductions numeric(10,2) NOT NULL DEFAULT 0,
  deduction_reason text DEFAULT '',
  evidence_url text DEFAULT '',
  net_refund numeric(10,2) NOT NULL DEFAULT 0,
  refund_utr text DEFAULT '',
  status text NOT NULL DEFAULT 'pending_owner' CHECK (status IN ('pending_owner', 'approved_refunded')),
  created_by uuid REFERENCES auth.users(id),
  approved_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 6. Tenant Leave / Temporary Absence Requests
CREATE TABLE IF NOT EXISTS public.leave_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  tenancy_id uuid NOT NULL REFERENCES public.tenancies(id) ON DELETE CASCADE,
  tenant_user_id uuid REFERENCES auth.users(id),
  from_date date NOT NULL,
  to_date date NOT NULL,
  reason text DEFAULT '',
  status text NOT NULL DEFAULT 'notified' CHECK (status IN ('notified', 'acknowledged')),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 7. In-App Notifications & Escalation Feed
CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  recipient_user_id uuid REFERENCES auth.users(id),
  title text NOT NULL,
  body text NOT NULL,
  severity text NOT NULL DEFAULT 'info' CHECK (severity IN ('info', 'warning', 'urgent')),
  is_read boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Enable RLS on all new tables
ALTER TABLE public.leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.room_transfers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.staff_expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settlements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leave_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS leads_all ON public.leads;
CREATE POLICY leads_all ON public.leads FOR ALL
  USING (public.is_org_staff(org_id, property_id))
  WITH CHECK (public.is_org_staff(org_id, property_id));

DROP POLICY IF EXISTS transfers_select ON public.room_transfers;
CREATE POLICY transfers_select ON public.room_transfers FOR SELECT
  USING (public.is_org_member(org_id));
DROP POLICY IF EXISTS transfers_write ON public.room_transfers;
CREATE POLICY transfers_write ON public.room_transfers FOR ALL
  USING (public.is_org_staff(org_id, property_id))
  WITH CHECK (public.is_org_staff(org_id, property_id));

DROP POLICY IF EXISTS staff_exp_owner ON public.staff_expenses;
CREATE POLICY staff_exp_owner ON public.staff_expenses FOR ALL
  USING (public.is_org_owner(org_id))
  WITH CHECK (public.is_org_owner(org_id));

DROP POLICY IF EXISTS settlements_select ON public.settlements;
CREATE POLICY settlements_select ON public.settlements FOR SELECT
  USING (
    public.is_org_staff(org_id, property_id)
    OR EXISTS (SELECT 1 FROM public.tenancies t WHERE t.id = settlements.tenancy_id AND t.tenant_user_id = auth.uid())
  );
DROP POLICY IF EXISTS settlements_write ON public.settlements;
CREATE POLICY settlements_write ON public.settlements FOR ALL
  USING (public.is_org_staff(org_id, property_id))
  WITH CHECK (public.is_org_staff(org_id, property_id));

DROP POLICY IF EXISTS leave_select ON public.leave_requests;
CREATE POLICY leave_select ON public.leave_requests FOR SELECT
  USING (tenant_user_id = auth.uid() OR public.is_org_staff(org_id, property_id));
DROP POLICY IF EXISTS leave_insert ON public.leave_requests;
CREATE POLICY leave_insert ON public.leave_requests FOR INSERT
  WITH CHECK (public.is_org_member(org_id));
DROP POLICY IF EXISTS leave_update ON public.leave_requests;
CREATE POLICY leave_update ON public.leave_requests FOR UPDATE
  USING (public.is_org_staff(org_id, property_id));

DROP POLICY IF EXISTS notif_all ON public.notifications;
CREATE POLICY notif_all ON public.notifications FOR ALL
  USING (public.is_org_member(org_id))
  WITH CHECK (public.is_org_member(org_id));

-- Allow tenants to also upload their own KYC documents
DROP POLICY IF EXISTS doc_insert_member ON public.documents;
CREATE POLICY doc_insert_member ON public.documents FOR INSERT
  WITH CHECK (public.is_org_member(org_id));

-- ============================================================================
-- Enterprise RPCs: Monthly Rent Batch Run, Room Transfer, Deposit Settlement
-- ============================================================================

-- 1. Generate Monthly Rent Invoices for all active tenancies & mark overdue past grace_days
CREATE OR REPLACE FUNCTION public.generate_monthly_rent_invoices(
  p_org_id uuid,
  p_billing_month text
)
RETURNS int
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_ten RECORD;
  v_count int := 0;
  v_due date;
BEGIN
  IF NOT public.is_org_owner(p_org_id) THEN
    RAISE EXCEPTION 'Only PG Owner can run monthly rent billing';
  END IF;

  FOR v_ten IN
    SELECT * FROM public.tenancies
    WHERE org_id = p_org_id AND status IN ('active', 'notice')
  LOOP
    v_due := CURRENT_DATE + (v_ten.grace_days || ' days')::interval;
    INSERT INTO public.invoices (
      org_id, property_id, tenancy_id, tenant_user_id,
      billing_month, rent_amount, electricity_amount, total_amount, due_date, status
    )
    VALUES (
      v_ten.org_id, v_ten.property_id, v_ten.id, v_ten.tenant_user_id,
      p_billing_month, v_ten.monthly_rent, 0, v_ten.monthly_rent, v_due, 'unpaid'
    )
    ON CONFLICT (tenancy_id, billing_month) DO NOTHING;

    v_count := v_count + 1;
  END LOOP;

  -- Mark unpaid invoices past due_date as overdue
  UPDATE public.invoices
  SET status = 'overdue'
  WHERE org_id = p_org_id
    AND status = 'unpaid'
    AND due_date < CURRENT_DATE;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, details)
  VALUES (p_org_id, v_uid, 'monthly_rent_run', 'invoice', jsonb_build_object('month', p_billing_month, 'processed', v_count));

  RETURN v_count;
END;
$$;

-- 2. Approve Room/Bed Transfer atomically
CREATE OR REPLACE FUNCTION public.approve_room_transfer(p_transfer_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_tr public.room_transfers%ROWTYPE;
  v_to_bed public.beds%ROWTYPE;
BEGIN
  SELECT * INTO v_tr FROM public.room_transfers WHERE id = p_transfer_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Transfer request not found'; END IF;
  IF NOT public.is_org_owner(v_tr.org_id) THEN RAISE EXCEPTION 'Only owner can approve room transfers'; END IF;

  SELECT * INTO v_to_bed FROM public.beds WHERE id = v_tr.to_bed_id;
  IF v_to_bed.status = 'occupied' THEN RAISE EXCEPTION 'Target bed is already occupied'; END IF;

  UPDATE public.beds SET status = 'vacant' WHERE id = v_tr.from_bed_id;
  UPDATE public.beds SET status = 'occupied' WHERE id = v_tr.to_bed_id;

  UPDATE public.tenancies
  SET room_id = v_to_bed.room_id,
      bed_id = v_to_bed.id,
      property_id = v_to_bed.property_id,
      monthly_rent = v_tr.new_monthly_rent
  WHERE id = v_tr.tenancy_id;

  UPDATE public.room_transfers
  SET status = 'approved', approved_by = v_uid
  WHERE id = p_transfer_id;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (v_tr.org_id, v_uid, 'approve_room_transfer', 'room_transfer', p_transfer_id, jsonb_build_object('new_rent', v_tr.new_monthly_rent));
END;
$$;

-- 3. Finalize Deposit Settlement & Checkout Atomically
CREATE OR REPLACE FUNCTION public.finalize_deposit_settlement(
  p_settlement_id uuid,
  p_refund_utr text DEFAULT ''
)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_set public.settlements%ROWTYPE;
  v_ten public.tenancies%ROWTYPE;
BEGIN
  SELECT * INTO v_set FROM public.settlements WHERE id = p_settlement_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Settlement not found'; END IF;
  IF NOT public.is_org_owner(v_set.org_id) THEN RAISE EXCEPTION 'Only owner can finalize settlement'; END IF;

  SELECT * INTO v_ten FROM public.tenancies WHERE id = v_set.tenancy_id;

  UPDATE public.settlements
  SET status = 'approved_refunded',
      refund_utr = p_refund_utr,
      approved_by = v_uid
  WHERE id = p_settlement_id;

  UPDATE public.tenancies
  SET status = 'checked_out',
      move_out_date = CURRENT_DATE
  WHERE id = v_set.tenancy_id;

  UPDATE public.beds SET status = 'vacant' WHERE id = v_ten.bed_id;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (v_set.org_id, v_uid, 'finalize_settlement', 'settlement', p_settlement_id, jsonb_build_object('net_refund', v_set.net_refund, 'refund_utr', p_refund_utr));
END;
$$;

-- 4. Upgrade verify_payment to support partial payments & receipt numbers
CREATE OR REPLACE FUNCTION public.verify_payment(p_payment_id uuid, p_approve boolean)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_pay public.payments%ROWTYPE;
  v_inv public.invoices%ROWTYPE;
  v_new_paid numeric(10,2);
  v_rcpt text;
BEGIN
  SELECT * INTO v_pay FROM public.payments WHERE id = p_payment_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Payment not found'; END IF;
  IF NOT public.is_org_owner(v_pay.org_id) THEN RAISE EXCEPTION 'Only owner can verify payments'; END IF;

  SELECT * INTO v_inv FROM public.invoices WHERE id = v_pay.invoice_id;
  v_rcpt := 'RCP-' || to_char(now(), 'YYMMDD') || '-' || upper(substr(p_payment_id::text, 1, 4));

  UPDATE public.payments
  SET status = CASE WHEN p_approve THEN 'verified' ELSE 'flagged' END,
      receipt_no = CASE WHEN p_approve THEN v_rcpt ELSE '' END,
      verified_by = v_uid,
      verified_at = now()
  WHERE id = p_payment_id;

  IF p_approve THEN
    v_new_paid := COALESCE(v_inv.paid_amount, 0) + v_pay.amount;
    UPDATE public.invoices
    SET paid_amount = v_new_paid,
        status = CASE WHEN v_new_paid >= total_amount THEN 'paid' ELSE 'unpaid' END
    WHERE id = v_pay.invoice_id;
  ELSE
    UPDATE public.invoices
    SET status = CASE WHEN COALESCE(paid_amount, 0) >= total_amount THEN 'paid' ELSE 'unpaid' END
    WHERE id = v_pay.invoice_id;
  END IF;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (v_pay.org_id, v_uid, CASE WHEN p_approve THEN 'verify_payment' ELSE 'flag_payment' END, 'payment', p_payment_id, jsonb_build_object('amount', v_pay.amount, 'utr', v_pay.utr_number, 'receipt_no', v_rcpt));
END;
$$;

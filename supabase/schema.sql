-- ============================================================================
-- Nivanta PG Operations Platform - Multi-Tenant PostgreSQL Schema & RLS
-- Run this in Supabase Dashboard -> SQL Editor on a fresh project.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Core Organizations (White-Label PG Brand)
CREATE TABLE IF NOT EXISTS public.organizations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text UNIQUE NOT NULL,
  name text NOT NULL,
  primary_color text NOT NULL DEFAULT '#4F46E5',
  accent_color text NOT NULL DEFAULT '#059669',
  owner_upi_id text DEFAULT '',
  owner_upi_qr_url text DEFAULT '',
  default_notice_days int NOT NULL DEFAULT 30,
  default_deposit_months int NOT NULL DEFAULT 1,
  created_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 2. User Profiles (1:1 with auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name text NOT NULL DEFAULT '',
  phone text NOT NULL DEFAULT '',
  recovery_email text DEFAULT '',
  preferred_lang text NOT NULL DEFAULT 'en' CHECK (preferred_lang IN ('en', 'hi')),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_profiles_phone ON public.profiles(phone);

-- 3. Properties
CREATE TABLE IF NOT EXISTS public.properties (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  name text NOT NULL,
  city text NOT NULL DEFAULT 'Gurugram',
  address text NOT NULL DEFAULT '',
  electricity_rate numeric(10,2) NOT NULL DEFAULT 10.00,
  complaint_sla_hours int NOT NULL DEFAULT 24,
  visitor_room_allowed boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 4. Organization Memberships (Role-Based Access)
CREATE TABLE IF NOT EXISTS public.org_memberships (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('owner', 'caretaker', 'tenant')),
  assigned_property_id uuid REFERENCES public.properties(id) ON DELETE SET NULL,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (org_id, user_id, role)
);
CREATE INDEX IF NOT EXISTS idx_memberships_user ON public.org_memberships(user_id);

-- 5. Rooms & Beds
CREATE TABLE IF NOT EXISTS public.rooms (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  floor_no int NOT NULL DEFAULT 1,
  room_no text NOT NULL,
  sharing_type int NOT NULL DEFAULT 2 CHECK (sharing_type BETWEEN 1 AND 6),
  default_rent numeric(10,2) NOT NULL DEFAULT 8000,
  last_meter_reading numeric(12,2) NOT NULL DEFAULT 0,
  UNIQUE (property_id, room_no)
);

CREATE TABLE IF NOT EXISTS public.beds (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  room_id uuid NOT NULL REFERENCES public.rooms(id) ON DELETE CASCADE,
  bed_label text NOT NULL,
  status text NOT NULL DEFAULT 'vacant' CHECK (status IN ('vacant', 'occupied', 'notice')),
  UNIQUE (room_id, bed_label)
);

-- 6. Tenancies (Per-tenant configurable cycle & rules)
CREATE TABLE IF NOT EXISTS public.tenancies (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  room_id uuid NOT NULL REFERENCES public.rooms(id) ON DELETE CASCADE,
  bed_id uuid NOT NULL REFERENCES public.beds(id) ON DELETE CASCADE,
  tenant_user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  tenant_name text NOT NULL,
  tenant_phone text NOT NULL DEFAULT '',
  monthly_rent numeric(10,2) NOT NULL,
  security_deposit numeric(10,2) NOT NULL DEFAULT 0,
  billing_cycle text NOT NULL DEFAULT 'first_to_first' CHECK (billing_cycle IN ('first_to_first', 'join_date')),
  grace_days int NOT NULL DEFAULT 7,
  join_date date NOT NULL DEFAULT CURRENT_DATE,
  move_out_date date,
  proposed_deduction numeric(10,2) NOT NULL DEFAULT 0,
  deduction_reason text DEFAULT '',
  deduction_photo_url text DEFAULT '',
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'notice', 'checkout_pending', 'checked_out')),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 7. Sub-Meter Readings & Auto-Split
CREATE TABLE IF NOT EXISTS public.meter_readings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  room_id uuid NOT NULL REFERENCES public.rooms(id) ON DELETE CASCADE,
  previous_reading numeric(12,2) NOT NULL,
  current_reading numeric(12,2) NOT NULL,
  units numeric(12,2) NOT NULL,
  rate_per_unit numeric(10,2) NOT NULL,
  total_amount numeric(10,2) NOT NULL,
  occupied_count int NOT NULL DEFAULT 1,
  per_tenant_share numeric(10,2) NOT NULL,
  photo_url text DEFAULT '',
  reading_type text NOT NULL DEFAULT 'monthly' CHECK (reading_type IN ('monthly', 'move_in_snapshot', 'move_out_snapshot')),
  status text NOT NULL DEFAULT 'pending_owner' CHECK (status IN ('pending_owner', 'published')),
  billing_month text NOT NULL,
  submitted_by uuid REFERENCES auth.users(id),
  published_by uuid REFERENCES auth.users(id),
  published_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 8. Monthly Invoices & Two-Step UPI Payments
CREATE TABLE IF NOT EXISTS public.invoices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  tenancy_id uuid NOT NULL REFERENCES public.tenancies(id) ON DELETE CASCADE,
  tenant_user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  billing_month text NOT NULL,
  rent_amount numeric(10,2) NOT NULL DEFAULT 0,
  electricity_amount numeric(10,2) NOT NULL DEFAULT 0,
  meter_reading_id uuid REFERENCES public.meter_readings(id) ON DELETE SET NULL,
  total_amount numeric(10,2) NOT NULL,
  due_date date NOT NULL DEFAULT CURRENT_DATE,
  status text NOT NULL DEFAULT 'unpaid' CHECK (status IN ('unpaid', 'pending_verification', 'paid', 'overdue')),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenancy_id, billing_month)
);

CREATE TABLE IF NOT EXISTS public.payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  invoice_id uuid NOT NULL REFERENCES public.invoices(id) ON DELETE CASCADE,
  tenancy_id uuid NOT NULL REFERENCES public.tenancies(id) ON DELETE CASCADE,
  tenant_user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  amount numeric(10,2) NOT NULL,
  mode text NOT NULL DEFAULT 'upi' CHECK (mode IN ('upi', 'cash', 'bank')),
  utr_number text DEFAULT '',
  proof_url text DEFAULT '',
  status text NOT NULL DEFAULT 'pending_verification' CHECK (status IN ('pending_verification', 'verified', 'flagged')),
  submitted_by uuid REFERENCES auth.users(id),
  verified_by uuid REFERENCES auth.users(id),
  verified_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 9. Caretaker Cash Custody & Expenses
CREATE TABLE IF NOT EXISTS public.cash_ledger (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  caretaker_user_id uuid REFERENCES auth.users(id),
  entry_type text NOT NULL CHECK (entry_type IN ('cash_collected', 'expense', 'handover')),
  category text NOT NULL DEFAULT 'general',
  amount numeric(10,2) NOT NULL,
  description text NOT NULL DEFAULT '',
  tenancy_id uuid REFERENCES public.tenancies(id) ON DELETE SET NULL,
  receipt_url text DEFAULT '',
  handover_status text NOT NULL DEFAULT 'open' CHECK (handover_status IN ('open', 'received')),
  verified_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 10. Complaints, Visitors, Notices, Documents, Audit Logs
CREATE TABLE IF NOT EXISTS public.complaints (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  room_id uuid REFERENCES public.rooms(id) ON DELETE SET NULL,
  tenancy_id uuid REFERENCES public.tenancies(id) ON DELETE SET NULL,
  raised_by uuid REFERENCES auth.users(id),
  category text NOT NULL DEFAULT 'Maintenance',
  priority text NOT NULL DEFAULT 'normal' CHECK (priority IN ('normal', 'urgent')),
  description text NOT NULL,
  photo_url text DEFAULT '',
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_progress', 'resolved', 'reopened')),
  sla_deadline timestamptz NOT NULL DEFAULT (now() + interval '24 hours'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.visitors (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid NOT NULL REFERENCES public.properties(id) ON DELETE CASCADE,
  room_id uuid REFERENCES public.rooms(id) ON DELETE SET NULL,
  tenant_user_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  visitor_name text NOT NULL,
  visitor_phone text DEFAULT '',
  purpose text DEFAULT '',
  expected_at timestamptz NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'expected' CHECK (status IN ('expected', 'checked_in', 'checked_out', 'denied')),
  created_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.notices (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid REFERENCES public.properties(id) ON DELETE CASCADE,
  title text NOT NULL,
  body text NOT NULL,
  category text NOT NULL DEFAULT 'notice',
  created_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.documents (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  property_id uuid REFERENCES public.properties(id) ON DELETE CASCADE,
  tenancy_id uuid REFERENCES public.tenancies(id) ON DELETE SET NULL,
  title text NOT NULL,
  doc_type text NOT NULL DEFAULT 'other' CHECK (doc_type IN ('agreement', 'house_rules', 'kyc_meta', 'deposit_receipt', 'other')),
  file_url text NOT NULL DEFAULT '',
  uploaded_by uuid REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  org_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  actor_user_id uuid REFERENCES auth.users(id),
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id uuid,
  details jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- Helper Security Functions (SECURITY DEFINER to avoid RLS recursion)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_org_member(p_org_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.org_memberships
    WHERE org_id = p_org_id AND user_id = auth.uid() AND is_active = true
  );
$$;

CREATE OR REPLACE FUNCTION public.is_org_owner(p_org_id uuid)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.org_memberships
    WHERE org_id = p_org_id AND user_id = auth.uid() AND role = 'owner' AND is_active = true
  );
$$;

CREATE OR REPLACE FUNCTION public.is_org_staff(p_org_id uuid, p_property_id uuid DEFAULT NULL)
RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.org_memberships
    WHERE org_id = p_org_id
      AND user_id = auth.uid()
      AND is_active = true
      AND (
        role = 'owner'
        OR (role = 'caretaker' AND (assigned_property_id IS NULL OR p_property_id IS NULL OR assigned_property_id = p_property_id))
      )
  );
$$;

-- Auto-create profile row when new auth user registers
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (user_id, full_name, phone, recovery_email)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
    COALESCE(NEW.raw_user_meta_data->>'phone', ''),
    CASE
      WHEN NEW.email IS NOT NULL AND NEW.email NOT LIKE '%@auth.nivanta.local' THEN NEW.email
      ELSE COALESCE(NEW.raw_user_meta_data->>'recovery_email', '')
    END
  )
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- Enable Row-Level Security (Strict Multi-Tenant Isolation)
-- ============================================================================

ALTER TABLE public.organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.org_memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.properties ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.beds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tenancies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.meter_readings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cash_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.complaints ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.visitors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- Profiles: own profile or staff in same org
CREATE POLICY profiles_select ON public.profiles FOR SELECT
  USING (
    user_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.org_memberships m1
      JOIN public.org_memberships m2 ON m1.org_id = m2.org_id
      WHERE m1.user_id = auth.uid() AND m1.role IN ('owner', 'caretaker') AND m2.user_id = profiles.user_id
    )
  );
CREATE POLICY profiles_update ON public.profiles FOR UPDATE USING (user_id = auth.uid());

-- Organizations
CREATE POLICY org_select ON public.organizations FOR SELECT USING (public.is_org_member(id));
CREATE POLICY org_update ON public.organizations FOR UPDATE USING (public.is_org_owner(id));

-- Memberships
CREATE POLICY mem_select ON public.org_memberships FOR SELECT
  USING (user_id = auth.uid() OR public.is_org_staff(org_id, assigned_property_id));
CREATE POLICY mem_manage ON public.org_memberships FOR ALL
  USING (public.is_org_owner(org_id)) WITH CHECK (public.is_org_owner(org_id));

-- Properties, Rooms, Beds
CREATE POLICY prop_select ON public.properties FOR SELECT USING (public.is_org_member(org_id));
CREATE POLICY prop_write ON public.properties FOR ALL
  USING (public.is_org_owner(org_id)) WITH CHECK (public.is_org_owner(org_id));

CREATE POLICY room_select ON public.rooms FOR SELECT USING (public.is_org_member(org_id));
CREATE POLICY room_write ON public.rooms FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

CREATE POLICY bed_select ON public.beds FOR SELECT USING (public.is_org_member(org_id));
CREATE POLICY bed_write ON public.beds FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

-- Tenancies: staff sees property tenancies, tenant sees own tenancy
CREATE POLICY ten_select ON public.tenancies FOR SELECT
  USING (tenant_user_id = auth.uid() OR public.is_org_staff(org_id, property_id));
CREATE POLICY ten_write ON public.tenancies FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

-- Meter Readings: staff sees all, tenant sees published readings of their room
CREATE POLICY meter_select ON public.meter_readings FOR SELECT
  USING (
    public.is_org_staff(org_id, property_id)
    OR (
      status = 'published'
      AND EXISTS (
        SELECT 1 FROM public.tenancies t
        WHERE t.room_id = meter_readings.room_id
          AND t.tenant_user_id = auth.uid()
          AND t.status IN ('active', 'notice', 'checkout_pending')
      )
    )
  );
CREATE POLICY meter_write ON public.meter_readings FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

-- Invoices & Payments
CREATE POLICY inv_select ON public.invoices FOR SELECT
  USING (tenant_user_id = auth.uid() OR public.is_org_staff(org_id, property_id));
CREATE POLICY inv_write ON public.invoices FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

CREATE POLICY pay_select ON public.payments FOR SELECT
  USING (tenant_user_id = auth.uid() OR public.is_org_staff(org_id, property_id));
CREATE POLICY pay_insert_tenant ON public.payments FOR INSERT
  WITH CHECK (tenant_user_id = auth.uid() OR public.is_org_staff(org_id, property_id));
CREATE POLICY pay_update_owner ON public.payments FOR UPDATE
  USING (public.is_org_owner(org_id));

-- Cash Ledger: staff only
CREATE POLICY cash_all ON public.cash_ledger FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

-- Complaints
CREATE POLICY comp_select ON public.complaints FOR SELECT
  USING (raised_by = auth.uid() OR public.is_org_staff(org_id, property_id));
CREATE POLICY comp_insert ON public.complaints FOR INSERT
  WITH CHECK (public.is_org_member(org_id));
CREATE POLICY comp_update ON public.complaints FOR UPDATE
  USING (raised_by = auth.uid() OR public.is_org_staff(org_id, property_id));

-- Visitors
CREATE POLICY vis_select ON public.visitors FOR SELECT
  USING (tenant_user_id = auth.uid() OR public.is_org_staff(org_id, property_id));
CREATE POLICY vis_insert ON public.visitors FOR INSERT
  WITH CHECK (public.is_org_member(org_id));
CREATE POLICY vis_update ON public.visitors FOR UPDATE
  USING (public.is_org_staff(org_id, property_id) OR tenant_user_id = auth.uid());

-- Notices & Documents
CREATE POLICY not_select ON public.notices FOR SELECT USING (public.is_org_member(org_id));
CREATE POLICY not_write ON public.notices FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

CREATE POLICY doc_select ON public.documents FOR SELECT
  USING (
    public.is_org_staff(org_id, property_id)
    OR (tenancy_id IS NULL AND public.is_org_member(org_id))
    OR EXISTS (SELECT 1 FROM public.tenancies t WHERE t.id = documents.tenancy_id AND t.tenant_user_id = auth.uid())
  );
CREATE POLICY doc_write ON public.documents FOR ALL
  USING (public.is_org_staff(org_id, property_id)) WITH CHECK (public.is_org_staff(org_id, property_id));

-- Audit logs: owner reads
CREATE POLICY audit_select ON public.audit_logs FOR SELECT USING (public.is_org_owner(org_id));
CREATE POLICY audit_insert ON public.audit_logs FOR INSERT WITH CHECK (public.is_org_member(org_id));

-- ============================================================================
-- Atomic Business RPCs
-- ============================================================================

-- 1. Bootstrap a new Owner Organization (+ optional sample PG data for instant testing)
CREATE OR REPLACE FUNCTION public.bootstrap_owner_org(
  p_org_name text,
  p_upi_id text DEFAULT '',
  p_seed_sample boolean DEFAULT false
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_org_id uuid;
  v_prop1 uuid;
  v_prop2 uuid;
  v_r201 uuid;
  v_r202 uuid;
  v_r301 uuid;
  v_b1 uuid;
  v_b2 uuid;
  v_b3 uuid;
  v_b4 uuid;
  v_ten1 uuid;
  v_ten2 uuid;
  v_month text := to_char(CURRENT_DATE, 'YYYY-MM');
  v_slug text;
BEGIN
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Not authenticated'; END IF;

  v_slug := lower(regexp_replace(p_org_name, '[^a-zA-Z0-9]+', '-', 'g')) || '-' || substr(gen_random_uuid()::text, 1, 6);

  INSERT INTO public.organizations (slug, name, owner_upi_id, created_by)
  VALUES (v_slug, p_org_name, p_upi_id, v_uid)
  RETURNING id INTO v_org_id;

  INSERT INTO public.org_memberships (org_id, user_id, role)
  VALUES (v_org_id, v_uid, 'owner');

  IF p_seed_sample THEN
    INSERT INTO public.properties (org_id, name, city, address, electricity_rate)
    VALUES (v_org_id, p_org_name || ' · Sector 14', 'Gurugram', 'Plot 24, Sector 14, Gurugram', 10.00)
    RETURNING id INTO v_prop1;

    INSERT INTO public.properties (org_id, name, city, address, electricity_rate)
    VALUES (v_org_id, p_org_name || ' · Sector 62', 'Noida', 'B-18, Sector 62, Noida', 10.00)
    RETURNING id INTO v_prop2;

    -- Rooms in Prop 1
    INSERT INTO public.rooms (org_id, property_id, floor_no, room_no, sharing_type, default_rent, last_meter_reading)
    VALUES (v_org_id, v_prop1, 2, '201', 2, 8500, 1240) RETURNING id INTO v_r201;

    INSERT INTO public.rooms (org_id, property_id, floor_no, room_no, sharing_type, default_rent, last_meter_reading)
    VALUES (v_org_id, v_prop1, 2, '202', 2, 8000, 980) RETURNING id INTO v_r202;

    INSERT INTO public.rooms (org_id, property_id, floor_no, room_no, sharing_type, default_rent, last_meter_reading)
    VALUES (v_org_id, v_prop2, 3, '301', 1, 12500, 510) RETURNING id INTO v_r301;

    INSERT INTO public.beds (org_id, property_id, room_id, bed_label, status) VALUES (v_org_id, v_prop1, v_r201, 'A', 'occupied') RETURNING id INTO v_b1;
    INSERT INTO public.beds (org_id, property_id, room_id, bed_label, status) VALUES (v_org_id, v_prop1, v_r201, 'B', 'vacant') RETURNING id INTO v_b2;
    INSERT INTO public.beds (org_id, property_id, room_id, bed_label, status) VALUES (v_org_id, v_prop1, v_r202, 'A', 'occupied') RETURNING id INTO v_b3;
    INSERT INTO public.beds (org_id, property_id, room_id, bed_label, status) VALUES (v_org_id, v_prop1, v_r202, 'B', 'vacant');
    INSERT INTO public.beds (org_id, property_id, room_id, bed_label, status) VALUES (v_org_id, v_prop2, v_r301, 'A', 'occupied') RETURNING id INTO v_b4;

    INSERT INTO public.tenancies (org_id, property_id, room_id, bed_id, tenant_name, tenant_phone, monthly_rent, security_deposit, billing_cycle)
    VALUES (v_org_id, v_prop1, v_r201, v_b1, 'Aman Kumar (Sample)', '9811001122', 8500, 17000, 'first_to_first') RETURNING id INTO v_ten1;

    INSERT INTO public.tenancies (org_id, property_id, room_id, bed_id, tenant_name, tenant_phone, monthly_rent, security_deposit, billing_cycle)
    VALUES (v_org_id, v_prop1, v_r202, v_b3, 'Rohit Verma (Sample)', '9811003344', 8000, 8000, 'join_date') RETURNING id INTO v_ten2;

    INSERT INTO public.invoices (org_id, property_id, tenancy_id, billing_month, rent_amount, electricity_amount, total_amount, status)
    VALUES
      (v_org_id, v_prop1, v_ten1, v_month, 8500, 0, 8500, 'unpaid'),
      (v_org_id, v_prop1, v_ten2, v_month, 8000, 0, 8000, 'unpaid');

    INSERT INTO public.notices (org_id, property_id, title, body, created_by)
    VALUES (v_org_id, v_prop1, 'Sample Notice: Rent Due Window 1st–7th', 'Please submit UTR after paying via Owner UPI QR.', v_uid);
  END IF;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id)
  VALUES (v_org_id, v_uid, 'bootstrap_org', 'organization', v_org_id);

  RETURN v_org_id;
END;
$$;

-- 2. Owner publishes meter reading -> updates room reading & splits across active occupants
CREATE OR REPLACE FUNCTION public.publish_meter_reading(p_reading_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_rec public.meter_readings%ROWTYPE;
  v_ten RECORD;
BEGIN
  SELECT * INTO v_rec FROM public.meter_readings WHERE id = p_reading_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Reading not found'; END IF;
  IF NOT public.is_org_owner(v_rec.org_id) THEN RAISE EXCEPTION 'Only owner can publish'; END IF;

  UPDATE public.meter_readings
  SET status = 'published', published_by = v_uid, published_at = now()
  WHERE id = p_reading_id;

  UPDATE public.rooms
  SET last_meter_reading = GREATEST(last_meter_reading, v_rec.current_reading)
  WHERE id = v_rec.room_id;

  -- Upsert electricity share onto each active tenant's invoice for that billing_month
  FOR v_ten IN
    SELECT id, tenant_user_id, monthly_rent
    FROM public.tenancies
    WHERE room_id = v_rec.room_id AND status IN ('active', 'notice', 'checkout_pending')
  LOOP
    INSERT INTO public.invoices (org_id, property_id, tenancy_id, tenant_user_id, billing_month, rent_amount, electricity_amount, meter_reading_id, total_amount)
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
  VALUES (v_rec.org_id, v_uid, 'publish_meter', 'meter_reading', p_reading_id, jsonb_build_object('share', v_rec.per_tenant_share, 'occupied', v_rec.occupied_count));
END;
$$;

-- 3. Owner verifies or flags a tenant payment submission
CREATE OR REPLACE FUNCTION public.verify_payment(p_payment_id uuid, p_approve boolean)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_pay public.payments%ROWTYPE;
BEGIN
  SELECT * INTO v_pay FROM public.payments WHERE id = p_payment_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Payment not found'; END IF;
  IF NOT public.is_org_owner(v_pay.org_id) THEN RAISE EXCEPTION 'Only owner can verify payments'; END IF;

  UPDATE public.payments
  SET status = CASE WHEN p_approve THEN 'verified' ELSE 'flagged' END,
      verified_by = v_uid,
      verified_at = now()
  WHERE id = p_payment_id;

  UPDATE public.invoices
  SET status = CASE WHEN p_approve THEN 'paid' ELSE 'unpaid' END
  WHERE id = v_pay.invoice_id;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id, details)
  VALUES (v_pay.org_id, v_uid, CASE WHEN p_approve THEN 'verify_payment' ELSE 'flag_payment' END, 'payment', p_payment_id, jsonb_build_object('amount', v_pay.amount, 'utr', v_pay.utr_number));
END;
$$;

-- 4. Owner approves tenant checkout & releases bed
CREATE OR REPLACE FUNCTION public.approve_checkout(p_tenancy_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_ten public.tenancies%ROWTYPE;
BEGIN
  SELECT * INTO v_ten FROM public.tenancies WHERE id = p_tenancy_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Tenancy not found'; END IF;
  IF NOT public.is_org_owner(v_ten.org_id) THEN RAISE EXCEPTION 'Only owner can approve checkout'; END IF;

  UPDATE public.tenancies SET status = 'checked_out', move_out_date = COALESCE(move_out_date, CURRENT_DATE) WHERE id = p_tenancy_id;
  UPDATE public.beds SET status = 'vacant' WHERE id = v_ten.bed_id;

  INSERT INTO public.audit_logs (org_id, actor_user_id, action, entity_type, entity_id)
  VALUES (v_ten.org_id, v_uid, 'approve_checkout', 'tenancy', p_tenancy_id);
END;
$$;

-- ============================================================================
-- Storage Bucket for Meter Photos, Receipts, Complaints & Documents
-- ============================================================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('pg-evidence', 'pg-evidence', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY evidence_read ON storage.objects FOR SELECT
  USING (bucket_id = 'pg-evidence' AND auth.role() = 'authenticated');

CREATE POLICY evidence_insert ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'pg-evidence' AND auth.role() = 'authenticated');

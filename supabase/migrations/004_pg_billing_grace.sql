-- Add universal per-PG grace buffer days and support accurate Join-Date & 1st-to-1st billing generation.

ALTER TABLE public.properties
  ADD COLUMN IF NOT EXISTS default_grace_days int NOT NULL DEFAULT 7;

-- Backfill existing properties cleanly
UPDATE public.properties SET default_grace_days = 7 WHERE default_grace_days IS NULL;

-- Upgrade generate_monthly_rent_invoices so it applies each PG's universal default_grace_days
-- and computes due_date from 1st-to-1st OR resident's join_date anniversary day.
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
  v_month_start date := to_date(p_billing_month || '-01', 'YYYY-MM-DD');
  v_month_end date := (date_trunc('month', to_date(p_billing_month || '-01', 'YYYY-MM-DD')) + interval '1 month - 1 day')::date;
  v_cycle_start date;
  v_join_day int;
  v_max_day int := EXTRACT(DAY FROM (date_trunc('month', to_date(p_billing_month || '-01', 'YYYY-MM-DD')) + interval '1 month - 1 day'))::int;
  v_due date;
BEGIN
  IF NOT public.is_org_owner(p_org_id) THEN
    RAISE EXCEPTION 'Only PG Owner can run monthly rent billing';
  END IF;

  FOR v_ten IN
    SELECT t.*, COALESCE(p.default_grace_days, t.grace_days, 7) AS pg_grace_days
    FROM public.tenancies t
    JOIN public.properties p ON p.id = t.property_id
    WHERE t.org_id = p_org_id
      AND t.status IN ('active', 'notice')
      AND t.join_date <= v_month_end
  LOOP
    IF v_ten.billing_cycle = 'join_date' THEN
      v_join_day := LEAST(EXTRACT(DAY FROM v_ten.join_date)::int, v_max_day);
      v_cycle_start := make_date(
        EXTRACT(YEAR FROM v_month_start)::int,
        EXTRACT(MONTH FROM v_month_start)::int,
        v_join_day
      );
    ELSE
      v_cycle_start := v_month_start;
    END IF;

    v_due := v_cycle_start + (v_ten.pg_grace_days || ' days')::interval;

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

  -- Mark unpaid invoices past PG grace due_date as overdue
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

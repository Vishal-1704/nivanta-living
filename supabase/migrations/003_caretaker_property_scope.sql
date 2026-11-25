-- Enforce strict Caretaker-to-assigned-PG isolation across reads and writes.
-- Owners keep full multi-property org visibility; Caretakers only read/write their assigned property_id.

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
        OR (
          role = 'caretaker'
          AND assigned_property_id IS NOT NULL
          AND (p_property_id IS NULL OR assigned_property_id = p_property_id)
        )
      )
  );
$$;

-- Tighten property, room, bed, and notice SELECT policies so Caretakers only view their assigned PG.
DROP POLICY IF EXISTS prop_select ON public.properties;
CREATE POLICY prop_select ON public.properties FOR SELECT
  USING (
    public.is_org_owner(org_id)
    OR public.is_org_staff(org_id, id)
    OR EXISTS (
      SELECT 1 FROM public.tenancies t
      WHERE t.property_id = properties.id AND t.tenant_user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS room_select ON public.rooms;
CREATE POLICY room_select ON public.rooms FOR SELECT
  USING (
    public.is_org_owner(org_id)
    OR public.is_org_staff(org_id, property_id)
    OR EXISTS (
      SELECT 1 FROM public.tenancies t
      WHERE t.room_id = rooms.id AND t.tenant_user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS bed_select ON public.beds;
CREATE POLICY bed_select ON public.beds FOR SELECT
  USING (
    public.is_org_owner(org_id)
    OR public.is_org_staff(org_id, property_id)
    OR EXISTS (
      SELECT 1 FROM public.tenancies t
      WHERE t.bed_id = beds.id AND t.tenant_user_id = auth.uid()
    )
  );

DROP POLICY IF EXISTS not_select ON public.notices;
CREATE POLICY not_select ON public.notices FOR SELECT
  USING (
    public.is_org_owner(org_id)
    OR property_id IS NULL
    OR public.is_org_staff(org_id, property_id)
    OR EXISTS (
      SELECT 1 FROM public.tenancies t
      WHERE t.property_id = notices.property_id AND t.tenant_user_id = auth.uid()
    )
  );

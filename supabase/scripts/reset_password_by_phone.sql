-- ============================================================================
-- Nivanta Living · Reset User Login Password by Mobile Number (Supabase / PG)
-- ============================================================================
-- Usage:
--   1. Open Supabase Dashboard -> SQL Editor (recommended if local ISP blocks DB port)
--      OR run via psql: psql "$SUPABASE_DB_URL" -f supabase/scripts/reset_password_by_phone.sql
--   2. Replace '9811001122' and 'NewPass@123' below (minimum 6 characters).
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

DO $$
DECLARE
  -- INPUTS: Edit these two values before running
  v_raw_phone    text := '9811001122';
  v_new_password text := 'NewPass@123';

  v_norm_phone   text;
  v_user_id      uuid;
  v_email        text;
BEGIN
  IF length(trim(v_new_password)) < 6 THEN
    RAISE EXCEPTION 'Password must be at least 6 characters long.';
  END IF;

  -- Normalize to last 10 digits (handles +91, spaces, hyphens)
  v_norm_phone := right(regexp_replace(v_raw_phone, '\D', '', 'g'), 10);
  IF length(v_norm_phone) <> 10 THEN
    RAISE EXCEPTION 'Invalid mobile number: % (expected 10 digits)', v_raw_phone;
  END IF;

  -- 1. Look up user_id via public.profiles.phone
  SELECT p.user_id
    INTO v_user_id
    FROM public.profiles p
   WHERE right(regexp_replace(p.phone, '\D', '', 'g'), 10) = v_norm_phone
   LIMIT 1;

  -- 2. Fallback: look up in auth.users metadata or local auth email
  IF v_user_id IS NULL THEN
    SELECT u.id
      INTO v_user_id
      FROM auth.users u
     WHERE right(regexp_replace(coalesce(u.raw_user_meta_data->>'phone', ''), '\D', '', 'g'), 10) = v_norm_phone
        OR lower(u.email) = v_norm_phone || '@auth.nivanta.local'
     LIMIT 1;
  END IF;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'No auth user found for mobile number %', v_norm_phone;
  END IF;

  -- 3. Update bcrypt password hash & confirm email in auth.users
  UPDATE auth.users
     SET encrypted_password = extensions.crypt(v_new_password, extensions.gen_salt('bf')),
         email_confirmed_at = coalesce(email_confirmed_at, now()),
         updated_at         = now()
   WHERE id = v_user_id
  RETURNING email INTO v_email;

  RAISE NOTICE 'Password reset successful -> user_id=%, phone=%, email=%',
    v_user_id, v_norm_phone, v_email;
END $$;

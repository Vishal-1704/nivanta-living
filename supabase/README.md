# Nivanta Supabase Setup Guide

Follow these 4 steps once to connect the Flutter app to your own live multi-tenant PostgreSQL database:

## 1. Create Supabase Project
1. Go to [supabase.com](https://supabase.com) → **New Project** (choose **Mumbai `ap-south-1`** for lowest latency in Delhi NCR).
2. In **Authentication → Providers → Email**:
   - Keep **Email** enabled.
   - Turn **OFF** *"Confirm email"* during early pilot testing (or keep it ON if owners sign up with real emails and verify).
3. In **SQL Editor**, paste and run [schema.sql](file:///d:/pg/supabase/schema.sql).

## 2. Deploy the 2 Free Edge Functions
Install Supabase CLI (or use Supabase Dashboard → Edge Functions):
```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase functions deploy auth-phone-login --no-verify-jwt
supabase functions deploy manage-member
```
*(In Supabase Dashboard → Edge Functions → Secrets, `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` are injected automatically by Supabase.)*

## 3. Configure Keys
Copy `.env.example` to `.env` in `d:\pg\.env` (never commit `.env`), and also update your white-label client JSON under `d:\pg\app\whitelabel\clients\nivanta_pilot.json` with:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

## 4. Developer Password Override (Any User, Anytime)
As developer, you can edit/reset any Owner, Caretaker, or Tenant password or attach an email using either:
- **Supabase Dashboard → Authentication → Users → Send Reset / Edit**, OR
- Local CLI tool (uses `SUPABASE_SERVICE_ROLE_KEY` from `.env`):
```bash
python tools/admin_auth.py list
python tools/admin_auth.py set-password --phone 9811001122 --password NewPass123
python tools/admin_auth.py set-email --user-id <UUID> --email owner@example.com
```

-- Per-PG Notice Period (Days) & Caretaker Contact Phone for PG setup
ALTER TABLE public.properties
  ADD COLUMN IF NOT EXISTS default_notice_days int NOT NULL DEFAULT 30,
  ADD COLUMN IF NOT EXISTS caretaker_phone text NOT NULL DEFAULT '';

UPDATE public.properties
SET default_notice_days = 30
WHERE default_notice_days IS NULL;

-- The Pirate Portal — profile picture
-- Stores a small base64-encoded avatar directly on the user's settings row.
-- Run in Supabase SQL Editor. Safe to re-run.

alter table public.settings add column if not exists avatar text;

-- The Pirate Portal — starting-balance currency
-- Lets the starting balance keep its own currency (not the display currency).
-- Run in Supabase SQL Editor. Safe to re-run.

alter table public.settings
  add column if not exists initial_balance_currency text not null default 'USD';

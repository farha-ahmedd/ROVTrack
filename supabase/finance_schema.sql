-- The Pirate Portal — Finance module schema (run AFTER schema.sql)
-- Supabase: SQL Editor -> New query -> paste -> Run. Safe to re-run.

-- ---------------------------------------------------------------------------
-- TRIPS: add allowance (attributed to the month the trip starts)
-- ---------------------------------------------------------------------------
alter table public.trips
  add column if not exists allowance numeric(12, 2) not null default 0;

-- ---------------------------------------------------------------------------
-- SETTINGS: one row per user (initial balance, base currency, tracking start)
-- ---------------------------------------------------------------------------
create table if not exists public.settings (
  user_id         uuid primary key references auth.users (id) on delete cascade,
  initial_balance numeric(14, 2) not null default 0,
  base_currency   text not null default 'USD',
  tracking_start  date not null default date_trunc('month', now())::date,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

alter table public.settings enable row level security;

drop policy if exists "Users read own settings" on public.settings;
create policy "Users read own settings"
  on public.settings for select using (auth.uid() = user_id);

drop policy if exists "Users upsert own settings" on public.settings;
create policy "Users upsert own settings"
  on public.settings for insert with check (auth.uid() = user_id);

drop policy if exists "Users update own settings" on public.settings;
create policy "Users update own settings"
  on public.settings for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- TRANSACTIONS: expenses, withdrawals, adjustments, credited salary
-- ---------------------------------------------------------------------------
create table if not exists public.transactions (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid not null references auth.users (id) on delete cascade,
  amount         numeric(14, 2) not null,
  type           text not null check (
                   type in ('income_credit', 'expense', 'withdrawal', 'adjustment')),
  category       text not null,
  description    text,
  date           date not null,
  linked_trip_id uuid references public.trips (id) on delete set null,
  -- For income_credit rows: the first day of the month whose salary this credits.
  period         date,
  created_at     timestamptz not null default now()
);

create index if not exists transactions_user_id_idx on public.transactions (user_id);
create index if not exists transactions_date_idx on public.transactions (date);
create index if not exists transactions_period_idx on public.transactions (period);

alter table public.transactions enable row level security;

drop policy if exists "Users read own transactions" on public.transactions;
create policy "Users read own transactions"
  on public.transactions for select using (auth.uid() = user_id);

drop policy if exists "Users insert own transactions" on public.transactions;
create policy "Users insert own transactions"
  on public.transactions for insert with check (auth.uid() = user_id);

drop policy if exists "Users update own transactions" on public.transactions;
create policy "Users update own transactions"
  on public.transactions for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users delete own transactions" on public.transactions;
create policy "Users delete own transactions"
  on public.transactions for delete using (auth.uid() = user_id);

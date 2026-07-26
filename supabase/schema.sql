-- The Pirate Portal — Supabase schema
-- Run this once in your Supabase project: SQL Editor -> New query -> paste -> Run.
-- Safe to re-run (uses IF NOT EXISTS / idempotent policy drops).

-- ---------------------------------------------------------------------------
-- TRIPS
-- ---------------------------------------------------------------------------
create table if not exists public.trips (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  vessel      text not null,
  role        text,
  start_date  date not null,
  end_date    date,
  day_rate    numeric(12, 2) not null default 0,
  currency    text not null default 'USD',
  notes       text,
  created_at  timestamptz not null default now(),
  constraint trips_dates_valid check (end_date is null or end_date >= start_date)
);

create index if not exists trips_user_id_idx on public.trips (user_id);
create index if not exists trips_start_date_idx on public.trips (start_date);

alter table public.trips enable row level security;

drop policy if exists "Users read own trips" on public.trips;
create policy "Users read own trips"
  on public.trips for select
  using (auth.uid() = user_id);

drop policy if exists "Users insert own trips" on public.trips;
create policy "Users insert own trips"
  on public.trips for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users update own trips" on public.trips;
create policy "Users update own trips"
  on public.trips for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users delete own trips" on public.trips;
create policy "Users delete own trips"
  on public.trips for delete
  using (auth.uid() = user_id);

-- ---------------------------------------------------------------------------
-- CERTIFICATES
-- ---------------------------------------------------------------------------
create table if not exists public.certificates (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  name         text not null,
  issuer       text,
  issue_date   date,
  expiry_date  date not null,
  reference    text,
  notes        text,
  created_at   timestamptz not null default now()
);

create index if not exists certificates_user_id_idx on public.certificates (user_id);
create index if not exists certificates_expiry_idx on public.certificates (expiry_date);

alter table public.certificates enable row level security;

drop policy if exists "Users read own certificates" on public.certificates;
create policy "Users read own certificates"
  on public.certificates for select
  using (auth.uid() = user_id);

drop policy if exists "Users insert own certificates" on public.certificates;
create policy "Users insert own certificates"
  on public.certificates for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users update own certificates" on public.certificates;
create policy "Users update own certificates"
  on public.certificates for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users delete own certificates" on public.certificates;
create policy "Users delete own certificates"
  on public.certificates for delete
  using (auth.uid() = user_id);

-- The Pirate Portal — trips v2 (client, system, multiple allowances)
-- Run in Supabase SQL Editor. Safe to re-run.

alter table public.trips add column if not exists client text;
alter table public.trips add column if not exists system text;
alter table public.trips
  add column if not exists allowances jsonb not null default '[]'::jsonb;

-- Migrate any existing single allowance value into the new list.
update public.trips
set allowances = jsonb_build_array(
      jsonb_build_object('label', 'Allowance', 'amount', allowance))
where allowance is not null
  and allowance <> 0
  and (allowances is null or allowances = '[]'::jsonb);

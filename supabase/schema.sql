-- ============================================================
-- Nomadly – E-Bike Ride Out App
-- Supabase schema
-- Run this in the Supabase SQL editor (Project > SQL Editor)
-- ============================================================

-- ── Users (extends Supabase auth.users) ─────────────────────
create table public.profiles (
  id            uuid primary key references auth.users on delete cascade,
  display_name  text not null,
  avatar_url    text,
  account_type  text not null default 'teen'   -- 'child' | 'teen' | 'adult'
                check (account_type in ('child', 'teen', 'adult')),
  parent_id     uuid references public.profiles(id),
  created_at    timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "Users can read any profile"
  on public.profiles for select using (true);

create policy "Users can update own profile"
  on public.profiles for update using (auth.uid() = id);

create policy "Users can insert own profile"
  on public.profiles for insert with check (auth.uid() = id);

-- ── Rides ────────────────────────────────────────────────────
create table public.rides (
  id              uuid primary key default gen_random_uuid(),
  name            text not null,
  created_by      uuid not null references public.profiles(id),
  status          text not null default 'waiting'
                  check (status in ('waiting', 'active', 'ended')),
  meet_lat        double precision,
  meet_lng        double precision,
  meet_address    text,
  scheduled_at    timestamptz,
  max_riders      int default 50,
  created_at      timestamptz not null default now()
);

alter table public.rides enable row level security;

create policy "Anyone can read rides"
  on public.rides for select using (true);

create policy "Authenticated users can create rides"
  on public.rides for insert with check (auth.uid() = created_by);

create policy "Creator can update ride"
  on public.rides for update using (auth.uid() = created_by);

-- ── Ride Participants ────────────────────────────────────────
create table public.ride_participants (
  id            uuid primary key default gen_random_uuid(),
  ride_id       uuid not null references public.rides(id) on delete cascade,
  user_id       uuid not null references public.profiles(id),
  joined_at     timestamptz not null default now(),
  unique (ride_id, user_id)
);

alter table public.ride_participants enable row level security;

create policy "Anyone can read participants"
  on public.ride_participants for select using (true);

create policy "Users can join rides"
  on public.ride_participants for insert with check (auth.uid() = user_id);

create policy "Users can leave rides"
  on public.ride_participants for delete using (auth.uid() = user_id);

-- ── Rider Locations (high-frequency, realtime) ──────────────
-- One row per rider per ride. Upserted every ~3 seconds while riding.
create table public.rider_locations (
  ride_id       uuid not null references public.rides(id) on delete cascade,
  user_id       uuid not null references public.profiles(id) on delete cascade,
  display_name  text not null,
  lat           double precision not null,
  lng           double precision not null,
  heading       double precision,       -- degrees 0–360
  speed_kmh     double precision,       -- km/h
  updated_at    timestamptz not null default now(),
  primary key (ride_id, user_id)
);

alter table public.rider_locations enable row level security;

create policy "Participants can read locations in their ride"
  on public.rider_locations for select using (true);

create policy "Users can upsert own location"
  on public.rider_locations for insert with check (auth.uid() = user_id);

create policy "Users can update own location"
  on public.rider_locations for update using (auth.uid() = user_id);

-- ── Enable Realtime on rider_locations ──────────────────────
-- In Supabase dashboard: Database > Replication > Tables
-- Enable for: rider_locations (INSERT + UPDATE + DELETE)
-- Or run:
alter publication supabase_realtime add table public.rider_locations;

-- ── Useful indexes ───────────────────────────────────────────
create index on public.ride_participants (ride_id);
create index on public.rider_locations (ride_id);
create index on public.rides (status);

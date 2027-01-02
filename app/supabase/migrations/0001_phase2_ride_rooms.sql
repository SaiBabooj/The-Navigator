-- The Navigator — Phase 2: Navigator ride rooms
--
-- Paste this whole file into Supabase Dashboard -> SQL Editor -> New query -> Run.
-- Safe to re-run: tables, functions and policies are created idempotently.
--
-- Anonymous auth must be enabled first:
-- Authentication -> Sign In / Providers -> Anonymous sign-ins -> ON.

-- Tables ---------------------------------------------------------------------

create table if not exists public.rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9]{6}$'),
  name text not null check (char_length(name) between 1 and 60),
  host_id uuid not null references auth.users (id) on delete cascade,
  host_name text not null,
  status text not null default 'active' check (status in ('active', 'ended')),
  created_at timestamptz not null default now(),
  ended_at timestamptz
);

create table if not exists public.room_members (
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  display_name text not null,
  role text not null default 'rider' check (role in ('host', 'rider')),
  joined_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  primary key (room_id, user_id)
);

create table if not exists public.rider_locations (
  room_id uuid not null references public.rooms (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  lat double precision not null,
  lng double precision not null,
  heading double precision,
  speed double precision,
  accuracy double precision,
  updated_at timestamptz not null default now(),
  primary key (room_id, user_id)
);

-- Membership helpers ---------------------------------------------------------
-- Security definer so policies can check membership without recursing into
-- room_members' own row-level policy.

create or replace function public.is_room_member(p_room_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.room_members m
    where m.room_id = p_room_id
      and m.user_id = auth.uid()
  );
$$;

create or replace function public.is_room_host(p_room_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.rooms r
    where r.id = p_room_id
      and r.host_id = auth.uid()
  );
$$;

revoke all on function public.is_room_member(uuid) from public;
revoke all on function public.is_room_host(uuid) from public;
grant execute on function public.is_room_member(uuid) to authenticated;
grant execute on function public.is_room_host(uuid) to authenticated;

-- Row-level security ---------------------------------------------------------

alter table public.rooms enable row level security;
alter table public.room_members enable row level security;
alter table public.rider_locations enable row level security;

drop policy if exists "rooms_select_authenticated" on public.rooms;
create policy "rooms_select_authenticated"
  on public.rooms for select
  to authenticated
  using (true);

drop policy if exists "rooms_insert_host" on public.rooms;
create policy "rooms_insert_host"
  on public.rooms for insert
  to authenticated
  with check (host_id = auth.uid());

drop policy if exists "rooms_update_host" on public.rooms;
create policy "rooms_update_host"
  on public.rooms for update
  to authenticated
  using (host_id = auth.uid())
  with check (host_id = auth.uid());

drop policy if exists "rooms_delete_host" on public.rooms;
create policy "rooms_delete_host"
  on public.rooms for delete
  to authenticated
  using (host_id = auth.uid());

drop policy if exists "room_members_select_members" on public.room_members;
create policy "room_members_select_members"
  on public.room_members for select
  to authenticated
  using (public.is_room_member(room_id) or user_id = auth.uid());

drop policy if exists "room_members_insert_self" on public.room_members;
create policy "room_members_insert_self"
  on public.room_members for insert
  to authenticated
  with check (user_id = auth.uid());

drop policy if exists "room_members_update_self" on public.room_members;
create policy "room_members_update_self"
  on public.room_members for update
  to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

drop policy if exists "room_members_delete_self_or_host" on public.room_members;
create policy "room_members_delete_self_or_host"
  on public.room_members for delete
  to authenticated
  using (user_id = auth.uid() or public.is_room_host(room_id));

drop policy if exists "rider_locations_select_members" on public.rider_locations;
create policy "rider_locations_select_members"
  on public.rider_locations for select
  to authenticated
  using (public.is_room_member(room_id));

drop policy if exists "rider_locations_insert_self" on public.rider_locations;
create policy "rider_locations_insert_self"
  on public.rider_locations for insert
  to authenticated
  with check (user_id = auth.uid() and public.is_room_member(room_id));

drop policy if exists "rider_locations_update_self" on public.rider_locations;
create policy "rider_locations_update_self"
  on public.rider_locations for update
  to authenticated
  using (user_id = auth.uid() and public.is_room_member(room_id))
  with check (user_id = auth.uid() and public.is_room_member(room_id));

drop policy if exists "rider_locations_delete_self_or_host" on public.rider_locations;
create policy "rider_locations_delete_self_or_host"
  on public.rider_locations for delete
  to authenticated
  using (user_id = auth.uid() or public.is_room_host(room_id));

-- Grants ---------------------------------------------------------------------

grant select, insert, update, delete
  on public.rooms, public.room_members, public.rider_locations
  to authenticated;

-- Realtime -------------------------------------------------------------------

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'rooms'
  ) then
    alter publication supabase_realtime add table public.rooms;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'room_members'
  ) then
    alter publication supabase_realtime add table public.room_members;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'rider_locations'
  ) then
    alter publication supabase_realtime add table public.rider_locations;
  end if;
end
$$;

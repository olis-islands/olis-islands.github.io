-- Accounts and sync (docs/specs/accounts-sync.md, D27).
-- Rule: nothing is granted unless it is granted below, one by one.

-- 1. Remove every default right, now and for future objects ------------------------------------------------------
-- (Supabase's template grants everything on new public tables to anon and authenticated.)

revoke all on all tables    in schema public from public, anon, authenticated;
revoke all on all sequences in schema public from public, anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;

alter default privileges in schema public revoke all on tables    from public, anon, authenticated;
alter default privileges in schema public revoke all on sequences from public, anon, authenticated;
alter default privileges in schema public revoke all on functions from public, anon, authenticated;
alter default privileges revoke execute on functions from public;

-- The template also sets defaults for supabase_admin; clear them where we are allowed to.
do $$
begin
  alter default privileges for role supabase_admin in schema public revoke all on tables    from public, anon, authenticated;
  alter default privileges for role supabase_admin in schema public revoke all on sequences from public, anon, authenticated;
  alter default privileges for role supabase_admin in schema public revoke all on functions from public, anon, authenticated;
exception when insufficient_privilege then
  raise notice 'could not change supabase_admin default privileges; the privilege test will show if any remain';
end $$;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- 2. Tables ----------------------------------------------------------------------------------------------------

create table public.profiles (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  nickname    text not null check (char_length(nickname) between 1 and 40),
  avatar      text not null check (char_length(avatar) between 1 and 40),
  grade       smallint not null check (grade between -1 and 6),
  auto_speak  boolean not null default true,
  updated_at  timestamptz not null default now(),
  unique (id, owner_id)
);
create index profiles_owner_idx on public.profiles (owner_id);

create table public.events (
  owner_id     uuid not null default auth.uid(),
  id           uuid not null,
  seq          bigint generated always as identity,
  profile_id   uuid not null,
  kind         text not null check (kind in ('play', 'known', 'reset')),
  at           timestamptz not null,
  payload      jsonb not null default '{}'::jsonb
               check (jsonb_typeof(payload) = 'object' and octet_length(payload::text) < 4096),
  received_at  timestamptz not null default now(),
  primary key (owner_id, id),
  foreign key (profile_id, owner_id) references public.profiles (id, owner_id) on delete cascade
);
create index events_download_idx on public.events (owner_id, profile_id, seq);
create index events_received_idx on public.events (received_at);

create table public.consents (
  owner_id        uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  accepted_at     timestamptz not null default now(),
  policy_version  text not null check (char_length(policy_version) between 1 and 40)
);

-- 3. Triggers: clamp time, cap sizes -----------------------------------------------------------------------------

create function private.events_set_times() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.received_at := now();
  new.at := least(new.at, new.received_at);
  return new;
end $$;

create trigger events_set_times before insert on public.events
  for each row execute function private.events_set_times();

-- Counted once per statement, after taking a per-owner lock, so two parallel uploads cannot both slip under the cap.
create function private.cap_profiles() returns trigger
language plpgsql security definer set search_path = '' as $$
declare o uuid;
begin
  for o in select distinct owner_id from inserted order by 1 loop
    perform pg_advisory_xact_lock(hashtextextended('profiles:' || o::text, 0));
    if (select count(*) from public.profiles where owner_id = o) > 8 then
      raise exception 'profile limit reached (8 per account)' using errcode = 'check_violation';
    end if;
  end loop;
  return null;
end $$;

create function private.cap_events() returns trigger
language plpgsql security definer set search_path = '' as $$
declare o uuid;
begin
  for o in select distinct owner_id from inserted order by 1 loop
    perform pg_advisory_xact_lock(hashtextextended('events:' || o::text, 0));
    if (select count(*) from public.events where owner_id = o) > 50000 then
      raise exception 'event limit reached (50000 per account)' using errcode = 'check_violation';
    end if;
  end loop;
  return null;
end $$;

create trigger cap_profiles after insert on public.profiles
  referencing new table as inserted for each statement execute function private.cap_profiles();
create trigger cap_events after insert on public.events
  referencing new table as inserted for each statement execute function private.cap_events();

revoke all on all functions in schema private from public, anon, authenticated;

-- 4. Rights and row-level security --------------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.events   enable row level security;
alter table public.consents enable row level security;

-- profiles: owner_id is never sent by the app and never updated.
grant select, delete on public.profiles to authenticated;
grant insert (id, nickname, avatar, grade, auto_speak, updated_at) on public.profiles to authenticated;
grant update (nickname, avatar, grade, auto_speak, updated_at)     on public.profiles to authenticated;

create policy profiles_select on public.profiles for select to authenticated
  using (owner_id = (select auth.uid()));
create policy profiles_insert on public.profiles for insert to authenticated
  with check (owner_id = (select auth.uid()));
create policy profiles_update on public.profiles for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
create policy profiles_delete on public.profiles for delete to authenticated
  using (owner_id = (select auth.uid()));

-- events: append only. No update or delete right and no such policy; they go away only by cascade.
grant select on public.events to authenticated;
grant insert (id, profile_id, kind, at, payload) on public.events to authenticated;

create policy events_select on public.events for select to authenticated
  using (owner_id = (select auth.uid()));
create policy events_insert on public.events for insert to authenticated
  with check (owner_id = (select auth.uid()));

-- consents: one row per parent, written once.
grant select on public.consents to authenticated;
grant insert (policy_version) on public.consents to authenticated;

create policy consents_select on public.consents for select to authenticated
  using (owner_id = (select auth.uid()));
create policy consents_insert on public.consents for insert to authenticated
  with check (owner_id = (select auth.uid()));

-- 5. Account deletion -------------------------------------------------------------------------------------------------

create function public.delete_my_account() returns void
language plpgsql security definer set search_path = '' as $$
declare me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not signed in' using errcode = '28000';
  end if;
  delete from auth.users where id = me; -- cascades to profiles, events and consents
end $$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

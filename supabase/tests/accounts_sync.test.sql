-- Access-rule tests for accounts and sync (docs/specs/accounts-sync.md). Run: npm run db:test
-- Remote runs set tests.event_cap (for example 500) so the cap test stays light; see supabase/tests/make-remote-test.sh.
-- Two real users (A, B) are made in auth.users; each check runs under the same database role and JWT claims that
-- the API sets for a signed-in or anonymous caller. Everything is rolled back at the end.
begin;
select plan(63);

-- helpers ------------------------------------------------------------------------------------------------------
create schema tests;
create function tests.rows_affected(q text) returns int language plpgsql as $$
declare n int;
begin
  execute q;
  get diagnostics n = row_count;
  return n;
end $$;
create function tests.become(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  set local role authenticated;
end $$;
create function tests.become_anon() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
  set local role anon;
end $$;
create function tests.back() returns void language plpgsql as $$
begin
  reset role;
end $$;
grant usage on schema tests to anon, authenticated;
grant execute on all functions in schema tests to anon, authenticated;

-- The event cap under test: 50,000 by default. A remote run sets tests.event_cap to a small number; then the cap function is
-- replaced here, inside this rolled-back transaction, with the same logic and that number.
select set_config('tests.cap', coalesce(nullif(current_setting('tests.event_cap', true), ''), '50000'), true);
do $$
declare c int := current_setting('tests.cap')::int;
begin
  if c <> 50000 then
    execute format($f$
      create or replace function private.cap_events() returns trigger
      language plpgsql security definer set search_path = '' as $b$
      declare o uuid;
      begin
        for o in select distinct owner_id from inserted order by 1 loop
          perform pg_advisory_xact_lock(hashtextextended('events:' || o::text, 0));
          if (select count(*) from public.events where owner_id = o) > %s then
            raise exception 'event limit reached' using errcode = 'check_violation';
          end if;
        end loop;
        return null;
      end $b$;$f$, c);
  end if;
end $$;

insert into auth.users (id, instance_id, aud, role, email) values
  ('aaaaaaaa-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'a@test.local'),
  ('bbbbbbbb-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'b@test.local');

-- fixtures made by the table owner: A has profile pa and one event; B has profile pb and one event
insert into public.profiles (id, owner_id, nickname, avatar, grade) values
  ('a1000000-0000-0000-0000-000000000001', 'aaaaaaaa-0000-0000-0000-000000000001', 'Ava', 'fox', 1),
  ('b1000000-0000-0000-0000-000000000001', 'bbbbbbbb-0000-0000-0000-000000000002', 'Ben', 'owl', 2);
insert into public.events (owner_id, id, profile_id, kind, at, payload) values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'a2000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 'play', now(), '{"stars":3}'),
  ('bbbbbbbb-0000-0000-0000-000000000002', 'b2000000-0000-0000-0000-000000000001', 'b1000000-0000-0000-0000-000000000001', 'play', now(), '{"stars":1}');
insert into public.consents (owner_id, policy_version) values
  ('bbbbbbbb-0000-0000-0000-000000000002', 'v1');

-- structure ----------------------------------------------------------------------------------------------------
select is((select count(*)::int from pg_tables where schemaname = 'public' and not rowsecurity), 0,
  'row-level security is on for every public table');
select is((select count(*)::int from pg_tables where schemaname = 'public'), 3, 'public holds exactly profiles, events, consents');
select is((select count(*)::int from information_schema.role_table_grants
           where table_schema = 'public' and grantee in ('anon', 'PUBLIC')), 0, 'no table right for anon or public');
select is((select count(*)::int from information_schema.role_column_grants
           where table_schema = 'public' and grantee in ('anon', 'PUBLIC')), 0, 'no column right for anon or public');
select is((select string_agg(privilege_type, ',' order by privilege_type) from information_schema.role_table_grants
           where table_schema = 'public' and table_name = 'events' and grantee = 'authenticated'), 'SELECT',
  'authenticated has only select on whole events table (insert is by column)');
select is((select string_agg(privilege_type, ',' order by privilege_type) from information_schema.role_table_grants
           where table_schema = 'public' and table_name = 'profiles' and grantee = 'authenticated'), 'DELETE,SELECT',
  'authenticated has only select and delete on whole profiles table');
select is((select string_agg(column_name::text, ',' order by column_name) from information_schema.role_column_grants
           where table_schema = 'public' and table_name = 'events' and grantee = 'authenticated' and privilege_type = 'INSERT'),
  'at,id,kind,payload,profile_id', 'events insert columns exclude owner_id, seq and received_at');
select is((select string_agg(column_name::text, ',' order by column_name) from information_schema.role_column_grants
           where table_schema = 'public' and table_name = 'profiles' and grantee = 'authenticated' and privilege_type = 'UPDATE'),
  'auto_speak,avatar,grade,nickname,updated_at', 'profiles update columns are only the allowed five');
select is((select count(*)::int from information_schema.role_column_grants
           where table_schema = 'public' and table_name = 'events' and grantee = 'authenticated'
             and privilege_type in ('UPDATE', 'DELETE')), 0, 'no update or delete right on events');
select is((select count(*)::int from pg_policies where schemaname = 'public' and tablename = 'events' and cmd in ('UPDATE', 'DELETE', 'ALL')),
  0, 'no update, delete or catch-all policy on events');
select is((select count(*)::int from pg_policies where schemaname = 'public' and not ('authenticated' = any (roles))), 0,
  'every policy is for authenticated only');
select is((select count(*)::int from pg_policies where schemaname = 'public'
           and coalesce(qual, '') || coalesce(with_check, '') not like '%owner_id = ( SELECT auth.uid()%'), 0,
  'every policy compares owner_id with (select auth.uid())');
select is((select count(*)::int from information_schema.routine_privileges
           where routine_schema in ('public', 'private') and grantee in ('anon', 'PUBLIC')), 0, 'no function can be run by anon or public');
select is((select string_agg(routine_name::text, ',') from information_schema.routine_privileges
           where routine_schema in ('public', 'private') and grantee = 'authenticated'), 'delete_my_account',
  'authenticated can run exactly delete_my_account');

-- a future table gets no rights (default privileges are empty)
create table public.zz_future (id int);
select is((select count(*)::int from information_schema.role_table_grants
           where table_name = 'zz_future' and grantee in ('anon', 'authenticated', 'PUBLIC')), 0, 'a future table is granted to nobody');
create function public.zz_future_fn() returns int language sql as 'select 1';
select is((select count(*)::int from information_schema.routine_privileges
           where routine_name = 'zz_future_fn' and grantee in ('anon', 'authenticated', 'PUBLIC')), 0, 'a future function is runnable by nobody');
drop function public.zz_future_fn();
drop table public.zz_future;

-- anonymous --------------------------------------------------------------------------------------------------------
select tests.become_anon();
select throws_ok($$select * from public.profiles$$, '42501', null, 'anon cannot read profiles');
select throws_ok($$select * from public.events$$, '42501', null, 'anon cannot read events');
select throws_ok($$select * from public.consents$$, '42501', null, 'anon cannot read consents');
select throws_ok($$insert into public.profiles (nickname, avatar, grade) values ('x', 'y', 1)$$, '42501', null, 'anon cannot insert profiles');
select throws_ok($$select public.delete_my_account()$$, '42501', null, 'anon cannot run delete_my_account');
select tests.back();

-- A cannot touch B -------------------------------------------------------------------------------------------------
select tests.become('aaaaaaaa-0000-0000-0000-000000000001');
select is((select count(*)::int from public.profiles), 1, 'A sees only own profile');
select is((select count(*)::int from public.profiles where id = 'b1000000-0000-0000-0000-000000000001'), 0, 'A cannot read B''s profile by id');
select is((select count(*)::int from public.events), 1, 'A sees only own events');
select is((select count(*)::int from public.events where profile_id = 'b1000000-0000-0000-0000-000000000001'), 0, 'A cannot read B''s events');
select is((select count(*)::int from public.consents), 0, 'A cannot read B''s consent');

select is(tests.rows_affected($$update public.profiles set nickname = 'hacked' where id = 'b1000000-0000-0000-0000-000000000001'$$), 0, 'A cannot update B''s profile');
select is(tests.rows_affected($$delete from public.profiles where id = 'b1000000-0000-0000-0000-000000000001'$$), 0, 'A cannot delete B''s profile');
select throws_ok($$update public.events set payload = '{}' where owner_id = 'bbbbbbbb-0000-0000-0000-000000000002'$$, '42501', null, 'A cannot update B''s events');
select throws_ok($$delete from public.events where owner_id = 'bbbbbbbb-0000-0000-0000-000000000002'$$, '42501', null, 'A cannot delete B''s events');

select throws_ok($$insert into public.profiles (owner_id, nickname, avatar, grade) values ('bbbbbbbb-0000-0000-0000-000000000002', 'x', 'y', 1)$$,
  '42501', null, 'A cannot insert a profile with a forged owner_id');
select throws_ok($$insert into public.events (owner_id, id, profile_id, kind, at) values
  ('bbbbbbbb-0000-0000-0000-000000000002', gen_random_uuid(), 'b1000000-0000-0000-0000-000000000001', 'play', now())$$,
  '42501', null, 'A cannot insert an event with a forged owner_id');
select throws_ok($$insert into public.events (id, profile_id, kind, at) values
  (gen_random_uuid(), 'b1000000-0000-0000-0000-000000000001', 'play', now())$$,
  '23503', null, 'A cannot insert an event under B''s profile_id (foreign key)');
select throws_ok($$insert into public.events (owner_id, id, profile_id, kind, at) values
  ('aaaaaaaa-0000-0000-0000-000000000001', gen_random_uuid(), 'b1000000-0000-0000-0000-000000000001', 'play', now())$$,
  '42501', null, 'A cannot send owner_id at all, even its own');
select throws_ok($$insert into public.consents (owner_id, policy_version) values ('bbbbbbbb-0000-0000-0000-000000000002', 'v1')$$,
  '42501', null, 'A cannot forge a consent owner_id');

select throws_ok($$update public.profiles set owner_id = 'bbbbbbbb-0000-0000-0000-000000000002' where id = 'a1000000-0000-0000-0000-000000000001'$$,
  '42501', null, 'A cannot hand a profile to B (owner_id update)');
select throws_ok($$update public.profiles set id = gen_random_uuid() where id = 'a1000000-0000-0000-0000-000000000001'$$,
  '42501', null, 'A cannot change a profile id');

-- owner can do the allowed things; events are immutable
select is(tests.rows_affected($$update public.profiles set nickname = 'Ava2', grade = 2, updated_at = now() where id = 'a1000000-0000-0000-0000-000000000001'$$), 1, 'A can update own profile fields');
select throws_ok($$update public.events set payload = '{"stars":0}' where id = 'a2000000-0000-0000-0000-000000000001'$$, '42501', null, 'A cannot update own event');
select throws_ok($$delete from public.events where id = 'a2000000-0000-0000-0000-000000000001'$$, '42501', null, 'A cannot delete own event');
select throws_ok($$update public.events set received_at = now() - interval '9 days'$$, '42501', null, 'A cannot change received_at');
select lives_ok($$insert into public.consents (policy_version) values ('v1')$$, 'A can record consent');
select throws_ok($$insert into public.consents (policy_version) values ('v2')$$, '23505', null, 'a second consent row is refused');
select throws_ok($$update public.consents set policy_version = 'v0'$$, '42501', null, 'A cannot change consent');

-- events: duplicates, clamping, limits on content
select lives_ok($$insert into public.events (id, profile_id, kind, at, payload) values
  ('a2000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001', 'play', now() + interval '3 days', '{"stars":2}')$$,
  'A can add an event');
select is((select (at <= received_at)::text from public.events where id = 'a2000000-0000-0000-0000-000000000002'), 'true',
  'a future "at" is clamped to received_at');
select is((select count(*)::int from public.events where id = 'a2000000-0000-0000-0000-000000000002' and received_at - at < interval '1 minute'), 1,
  'the clamped time is close to now, not far in the past');
select lives_ok($$insert into public.events (id, profile_id, kind, at, payload) values
  ('a2000000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000001', 'play', now(), '{"stars":0}')
  on conflict do nothing$$, 'a duplicate event id with "on conflict do nothing" is accepted');
select is((select payload->>'stars' from public.events where id = 'a2000000-0000-0000-0000-000000000002'), '2',
  'the duplicate changed nothing');
select is((select count(*)::int from public.events), 2, 'and added no row');
select throws_ok($$insert into public.events (id, profile_id, kind, at) values
  (gen_random_uuid(), 'a1000000-0000-0000-0000-000000000001', 'cheat', now())$$, '23514', null, 'an unknown kind is refused');
select throws_ok($$insert into public.events (id, profile_id, kind, at, payload) values
  (gen_random_uuid(), 'a1000000-0000-0000-0000-000000000001', 'play', now(), jsonb_build_object('x', repeat('a', 4100)))$$,
  '23514', null, 'a payload of 4 KB or more is refused');
select tests.back();

-- B's data is untouched after A's attempts
select is((select nickname from public.profiles where id = 'b1000000-0000-0000-0000-000000000001'), 'Ben', 'B''s profile is unchanged');
select is((select count(*)::int from public.events where owner_id = 'bbbbbbbb-0000-0000-0000-000000000002'), 1, 'B''s events are unchanged');

-- caps -----------------------------------------------------------------------------------------------------------------
select tests.become('aaaaaaaa-0000-0000-0000-000000000001');
select lives_ok($$insert into public.profiles (nickname, avatar, grade)
  select 'p' || i, 'fox', 0 from generate_series(1, 7) i$$, 'A can have 8 profiles');
select throws_ok($$insert into public.profiles (nickname, avatar, grade) values ('ninth', 'fox', 0)$$, '23514', null, 'a 9th profile is refused');
select tests.back();

insert into public.events (owner_id, id, profile_id, kind, at)
  select 'aaaaaaaa-0000-0000-0000-000000000001', gen_random_uuid(), 'a1000000-0000-0000-0000-000000000001', 'play', now()
  from generate_series(1, current_setting('tests.cap')::int - 2);   -- A now has exactly the cap (2 events already existed)
select tests.become('aaaaaaaa-0000-0000-0000-000000000001');
select throws_ok($$insert into public.events (id, profile_id, kind, at) values (gen_random_uuid(), 'a1000000-0000-0000-0000-000000000001', 'play', now())$$,
  '23514', null, 'the event over the cap is refused');
select tests.back();
select tests.become('bbbbbbbb-0000-0000-0000-000000000002');
select lives_ok($$insert into public.events (id, profile_id, kind, at) values (gen_random_uuid(), 'b1000000-0000-0000-0000-000000000001', 'play', now())$$,
  'the cap is per account: B can still add events');
select tests.back();

-- account deletion -----------------------------------------------------------------------------------------------------
select tests.become('aaaaaaaa-0000-0000-0000-000000000001');
select lives_ok($$select public.delete_my_account()$$, 'A can delete own account');
select tests.back();
select is((select count(*)::int from public.profiles where owner_id = 'aaaaaaaa-0000-0000-0000-000000000001')
        + (select count(*)::int from public.events where owner_id = 'aaaaaaaa-0000-0000-0000-000000000001')
        + (select count(*)::int from public.consents where owner_id = 'aaaaaaaa-0000-0000-0000-000000000001')
        + (select count(*)::int from auth.users where id = 'aaaaaaaa-0000-0000-0000-000000000001'), 0, 'all of A''s data is gone');
select is((select count(*)::int from public.profiles where owner_id = 'bbbbbbbb-0000-0000-0000-000000000002'), 1, 'B''s profile survives');
select is((select count(*)::int from public.events where owner_id = 'bbbbbbbb-0000-0000-0000-000000000002'), 2, 'B''s events survive');
select is((select count(*)::int from public.consents where owner_id = 'bbbbbbbb-0000-0000-0000-000000000002')
        + (select count(*)::int from auth.users where id = 'bbbbbbbb-0000-0000-0000-000000000002'), 2, 'B''s consent and login survive');

select * from finish();
rollback;

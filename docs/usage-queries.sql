-- Usage statistics (docs/specs/accounts-sync.md, "Usage statistics").
-- Run in the backend's dashboard SQL editor (as its admin role). Never from the app.
-- Tested on seed data: npm run db:test (supabase/usage-tests/usage-queries.sh).
--
-- Rules for every query:
--  * time is `received_at` (the server's clock), not the device's `at`; days are UTC;
--  * only `play` events count as activity (a round or a sprint). `known` and `reset` do not;
--  * a "profile" is a child profile (`profile_id`), counted once per period;
--  * guest play is never uploaded, so it is not here;
--  * the app saves a round when it ends, so "rounds started" does not exist; only finished rounds do.
--
-- Optional: `set app.today = '2026-12-03';` pins "today" (the test does). Without it, today is the current UTC date.

-- 1. Active profiles per day, and in the 7 days up to each day ------------------------------------------------------
with p as (select coalesce(nullif(current_setting('app.today', true), '')::date, (now() at time zone 'utc')::date) as today),
plays as (
  select profile_id, (received_at at time zone 'utc')::date as day
  from public.events where kind = 'play'
),
days as (select generate_series(today - 29, today, interval '1 day')::date as day from p)
select d.day,
       (select count(distinct pl.profile_id) from plays pl where pl.day = d.day)                          as daily_active,
       (select count(distinct pl.profile_id) from plays pl where pl.day between d.day - 6 and d.day)     as weekly_active
from days d order by d.day;

-- 2. New versus returning profiles per day (new = first ever play is that day) ----------------------------------------
with plays as (
  select profile_id, (received_at at time zone 'utc')::date as day
  from public.events where kind = 'play'
),
first_day as (select profile_id, min(day) as first_day from plays group by profile_id)
select pl.day,
       count(distinct pl.profile_id) filter (where f.first_day = pl.day) as new_profiles,
       count(distinct pl.profile_id) filter (where f.first_day < pl.day) as returning_profiles
from plays pl join first_day f using (profile_id)
group by pl.day order by pl.day;

-- 3. Return after 1, 7 and 30 days ------------------------------------------------------------------------------------
-- Of the profiles whose first play was at least N days ago: how many played again on exactly day N or later within
-- the following window (day N through day N+6 for 7 and 30; exactly day 1 for 1).
with p as (select coalesce(nullif(current_setting('app.today', true), '')::date, (now() at time zone 'utc')::date) as today),
plays as (
  select profile_id, (received_at at time zone 'utc')::date as day
  from public.events where kind = 'play' group by 1, 2
),
cohort as (select profile_id, min(day) as first_day from plays group by profile_id),
r as (
  select c.profile_id, c.first_day,
         bool_or(pl.day = c.first_day + 1)                              as back_d1,
         bool_or(pl.day between c.first_day + 7 and c.first_day + 13)   as back_d7,
         bool_or(pl.day between c.first_day + 30 and c.first_day + 36)  as back_d30
  from cohort c join plays pl using (profile_id)
  group by c.profile_id, c.first_day
)
select n.after_days,
       count(*) filter (where r.first_day <= p.today - n.measured_from)                                      as profiles_old_enough,
       count(*) filter (where r.first_day <= p.today - n.measured_from and
                        case n.after_days when 1 then r.back_d1 when 7 then r.back_d7 else r.back_d30 end)    as came_back
from r cross join p
cross join (values (1, 1), (7, 14), (30, 37)) as n(after_days, measured_from)
group by n.after_days order by n.after_days;

-- 4. Rounds and sprints per island, skill and game ------------------------------------------------------------------------
select split_part(coalesce(payload->'round'->>'skillId', payload->'sprint'->>'skillId'), '.', 1) as island,
       coalesce(payload->'round'->>'skillId', payload->'sprint'->>'skillId')                     as skill,
       payload->'sprint'->>'gameId'                                                              as sprint_game,
       count(*) filter (where payload ? 'round')                                                 as rounds,
       count(*) filter (where payload ? 'sprint')                                                as sprints,
       count(distinct profile_id)                                                                as profiles
from public.events
where kind = 'play' and (payload ? 'round' or payload ? 'sprint')
group by 1, 2, 3 order by island, skill, sprint_game nulls first;

-- 5. Skills with many misses (rounds only; at least 5 rounds so one bad day says nothing) --------------------------------
select payload->'round'->>'skillId'                                                         as skill,
       count(*)                                                                             as rounds,
       sum((payload->'round'->>'total')::int)                                               as questions,
       sum(jsonb_array_length(payload->'round'->'firstTry'))                                as right_first_time,
       round(100.0 * (1 - sum(jsonb_array_length(payload->'round'->'firstTry'))::numeric
                          / nullif(sum((payload->'round'->>'total')::int), 0)), 1)          as pct_not_first_try
from public.events
where kind = 'play' and payload ? 'round'
group by 1 having count(*) >= 5
order by pct_not_first_try desc, skill;

-- 6. Sessions: a session ends after 30 minutes without a play event ------------------------------------------------------
-- Per day (day of the session's start): sessions, average minutes (first to last event), and the share of sessions that
-- were a single round or sprint (a child who left after one).
with plays as (
  select profile_id, received_at,
         received_at - lag(received_at) over (partition by profile_id order by received_at, seq) as gap
  from public.events where kind = 'play'
),
marked as (
  select *, sum((gap is null or gap > interval '30 minutes')::int) over (partition by profile_id order by received_at) as session_no
  from plays
),
sessions as (
  select profile_id, session_no, min(received_at) as started, max(received_at) as ended, count(*) as plays
  from marked group by profile_id, session_no
)
select (started at time zone 'utc')::date                                                       as day,
       count(*)                                                                                 as sessions,
       round(avg(extract(epoch from ended - started)) / 60, 1)                                  as avg_minutes,
       round(avg(plays), 1)                                                                     as avg_plays,
       round(100.0 * count(*) filter (where plays = 1) / count(*), 0)                           as pct_single_play
from sessions group by 1 order by 1;

-- 7. Drop-off: which skill was the last one before a session ended ------------------------------------------------------
with plays as (
  select profile_id, received_at, seq,
         coalesce(payload->'round'->>'skillId', payload->'sprint'->>'skillId') as skill,
         lead(received_at) over (partition by profile_id order by received_at, seq) - received_at as next_gap
  from public.events where kind = 'play'
)
select skill, count(*) as sessions_ended_here
from plays where next_gap is null or next_gap > interval '30 minutes'
group by skill order by sessions_ended_here desc, skill;

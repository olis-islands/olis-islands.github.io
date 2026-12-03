-- Seed for docs/usage-queries.sql. "Today" is 2026-12-03 (set by usage-queries.sh). One parent, four children.
-- P1 first plays 2026-11-03 and returns on day 1, day 7 and today. P2 plays two sessions on 2026-11-30 and returns
-- 12-01. P3 is new today. P4 played 10-01 and came back on day 30. A `known` event and a `reset` event must not count as activity.
insert into auth.users (id, instance_id, aud, role, email)
values ('cccccccc-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'c@test.local');

insert into public.profiles (id, owner_id, nickname, avatar, grade) values
  ('c1000000-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000003', 'P1', 'fox', 1),
  ('c1000000-0000-0000-0000-000000000002', 'cccccccc-0000-0000-0000-000000000003', 'P2', 'owl', 2),
  ('c1000000-0000-0000-0000-000000000003', 'cccccccc-0000-0000-0000-000000000003', 'P3', 'cat', 3),
  ('c1000000-0000-0000-0000-000000000004', 'cccccccc-0000-0000-0000-000000000003', 'P4', 'bee', 3);

-- the server stamps received_at; the seed needs fixed times, so the stamping trigger is paused for the seed only
alter table public.events disable trigger events_set_times;

insert into public.events (owner_id, id, profile_id, kind, at, received_at, payload)
select 'cccccccc-0000-0000-0000-000000000003', gen_random_uuid(), p, k, t, t, pl
from (values
  ('c1000000-0000-0000-0000-000000000001'::uuid, 'play',  '2026-11-03 10:00+00'::timestamptz, '{"round":{"skillId":"clock.hours","total":6,"firstTry":["1","2","3","4","5","6"],"missed":[]}}'::jsonb),
  ('c1000000-0000-0000-0000-000000000001', 'play',  '2026-11-04 10:00+00', '{"round":{"skillId":"clock.hours","total":6,"firstTry":["1","2","3","4"],"missed":["5","6"]}}'),
  ('c1000000-0000-0000-0000-000000000001', 'play',  '2026-11-10 09:00+00', '{"round":{"skillId":"math.count","total":4,"firstTry":["1","2"],"missed":["3","4"]}}'),
  ('c1000000-0000-0000-0000-000000000001', 'play',  '2026-12-03 08:00+00', '{"round":{"skillId":"math.count","total":4,"firstTry":["1"],"missed":["2","3","4"]}}'),
  ('c1000000-0000-0000-0000-000000000001', 'known', '2026-12-03 08:05+00', '{"skillId":"clock.half","known":true}'),
  ('c1000000-0000-0000-0000-000000000002', 'play',  '2026-11-30 10:00+00', '{"round":{"skillId":"clock.hours","total":6,"firstTry":["1","2","3"],"missed":["4","5","6"]}}'),
  ('c1000000-0000-0000-0000-000000000002', 'play',  '2026-11-30 10:10+00', '{"sprint":{"skillId":"math.times","gameId":"math.times.sprint","correct":["a","b","c"],"missed":[]}}'),
  ('c1000000-0000-0000-0000-000000000002', 'play',  '2026-11-30 11:00+00', '{"round":{"skillId":"clock.hours","total":6,"firstTry":["1","2","3","4","5"],"missed":["6"]}}'),
  ('c1000000-0000-0000-0000-000000000002', 'play',  '2026-12-01 16:00+00', '{"round":{"skillId":"clock.hours","total":6,"firstTry":["1","2"],"missed":["3","4","5","6"]}}'),
  ('c1000000-0000-0000-0000-000000000002', 'reset', '2026-12-02 12:00+00', '{}'),
  ('c1000000-0000-0000-0000-000000000004', 'play',  '2026-10-01 10:00+00', '{"round":{"skillId":"math.count","total":4,"firstTry":["1","2","3","4"],"missed":[]}}'),
  ('c1000000-0000-0000-0000-000000000004', 'play',  '2026-10-31 10:00+00', '{"round":{"skillId":"math.count","total":4,"firstTry":["1","2","3","4"],"missed":[]}}'),
  ('c1000000-0000-0000-0000-000000000003', 'play',  '2026-12-03 09:00+00', '{"sprint":{"skillId":"math.times","gameId":"math.times.sprint","correct":["a"],"missed":["b"]}}')
) as v(p, k, t, pl);

alter table public.events enable trigger events_set_times;

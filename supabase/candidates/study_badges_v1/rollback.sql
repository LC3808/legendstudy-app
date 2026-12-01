-- Non-destructive OFF switch. Keep source records, awards, history, notification rows.
-- Stop any future scheduler before running; no scheduler is installed by this package.
begin;
set local lock_timeout='5s';
update badge_private.control set enabled=false,notifications_enabled=false;
drop trigger if exists badge_study_event on public.study_sessions;
drop trigger if exists badge_essay_event on essay_exam_private.runs;
-- Keep my_badges available: it returns disabled/empty instead of breaking the client.
revoke all on all functions in schema badge_private from public,anon,authenticated,service_role;
commit;

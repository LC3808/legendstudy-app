begin read only;
select md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))='a45a29db452aca46704a18054d24e20a' engine_matches,
 (select not enabled and not notifications_enabled from badge_private.control) gates_off,
 (select not enabled from badge_private.executor_control) executor_off,
 not exists(select 1 from cron.job where jobid=(select job_id from badge_private.executor_control)and active) cron_off,
 to_regclass('badge_private.period_attainments') is null initial_install,
 (select count(*)from badge_private.awards) awards,
 (select count(*)from badge_private.celebrations) celebrations,
 (select count(*)from badge_private.notification_outbox) outbox;
commit;
-- All booleans true and current approved baseline counts zero, or STOP.

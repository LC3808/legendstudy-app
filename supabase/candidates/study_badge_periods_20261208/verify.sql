begin read only;
select (select not enabled and not notifications_enabled from badge_private.control) gates_off,
 (select not enabled from badge_private.executor_control)executor_off,
 not exists(select 1 from cron.job where jobid=(select job_id from badge_private.executor_control)and active)cron_off,
 position('sync_periods' in pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))>0 engine_connected,
 (select count(*)from badge_private.period_attainments)period_rows,
 (select count(*)from badge_private.awards)awards,
 (select count(*)from badge_private.notification_outbox)outbox,
 (select bool_and(relrowsecurity)from pg_class where oid in('badge_private.period_attainments'::regclass,'badge_private.period_events'::regclass,'badge_private.period_patch_backup'::regclass)) rls,
 not has_function_privilege('authenticated','badge_private.invalidate_period(uuid,text,text,date,text,text)','EXECUTE') client_cannot_invalidate,
 not has_table_privilege('authenticated','badge_private.period_attainments','SELECT') client_cannot_read_private;
commit;
-- Initial installation: all booleans true, all row counts remain zero.

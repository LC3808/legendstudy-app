-- Stop executor first; all history and bundle uniqueness preserved.
begin;
select pg_advisory_xact_lock(122901,120108);
do $$begin
 if (select enabled or notifications_enabled from badge_private.control) or (select enabled from badge_private.executor_control) or exists(select 1 from cron.job where jobid=(select job_id from badge_private.executor_control)and active)then raise exception 'DISABLE_AND_DRAIN_FIRST';end if;
 if not exists(select 1 from badge_private.period_patch_backup where md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))in(applied_md5,md5(process_one_definition))) then raise exception 'ENGINE_DRIFT_STOP';end if;
 execute(select process_one_definition from badge_private.period_patch_backup where singleton);
end$$;
commit;
-- Keep OFF. Reapply the reviewed CREATE OR REPLACE process_one only; do not recreate tables.

-- Record-preserving reapply after H disable. Never rerun initial CREATE.
begin;
set local lock_timeout='5s';
select pg_advisory_xact_lock(122901,902406);
do $$declare c badge_private.executor_control;begin
 select * into strict c from badge_private.executor_control where singleton;
 if c.enabled or not exists(select 1 from cron.job where jobid=c.job_id and jobname='legendstudy-badge-v1'and username=c.executor_owner and not active)then raise exception 'H_MUST_BE_DISABLED';end if;
 if exists(select 1 from pg_roles where rolname='legend_badge_executor'and(rolcanlogin or rolsuper or rolcreaterole or rolbypassrls))then raise exception 'ROLE_DRIFT';end if;
end$$;
grant usage on schema badge_private to legend_badge_executor;
grant execute on function badge_private.executor_tick()to legend_badge_executor;
commit;
-- Remains OFF. Re-run 02_verify, review preserved data, then separately approve 03.

-- Independent H rollback: no awards, source, outbox, history, or G policies deleted.
begin;
set local lock_timeout='5s';
-- Wait for current bounded tick; timeout means STOP and retry after it drains.
select pg_advisory_xact_lock(122901,902406);
do $$declare c badge_private.executor_control;begin
 select * into strict c from badge_private.executor_control where singleton for update;
 if not exists(select 1 from cron.job where jobid=c.job_id and jobname='legendstudy-badge-v1'and username=c.executor_owner)then raise exception 'CRON_CONTRACT_DRIFT';end if;
 perform cron.alter_job(c.job_id,active=>false);
 update badge_private.executor_control set enabled=false;
end$$;
revoke execute on function badge_private.executor_tick()from legend_badge_executor;
commit;
-- Then G rollback may be run separately if required. Do not delete the retained job.

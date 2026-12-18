-- Owner approval required. Only the existing job's active flag changes.
begin;
set local lock_timeout='5s';
-- Managed cron.job is SELECT-only for postgres; alter_job enforces job ownership.
do $$ declare j record;begin
 perform pg_advisory_xact_lock(122901,120107);
 select jobid,schedule,active,md5(command) command_hash into strict j
 from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
 if j.jobid<>2 or j.schedule<>'* * * * *' or j.command_hash<>'6be7fb9e0541eea0c0644bffb35a0fbf' or j.active is distinct from true
 then raise exception 'CRON_STATE_DRIFT_STOP';end if;
 perform cron.alter_job(j.jobid,active:=false);
 if not exists(select 1 from cron.job where jobid=j.jobid and active=false and schedule=j.schedule and md5(command)=j.command_hash)
 then raise exception 'CRON_POSTCONDITION_FAILED';end if;
end $$;
commit;
select jobid,jobname,schedule,active,md5(command) command_hash
from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';

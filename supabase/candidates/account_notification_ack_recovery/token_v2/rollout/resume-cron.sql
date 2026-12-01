-- Owner approval required. Only the existing job's active flag changes.
begin;
set local lock_timeout='5s';
do $$ declare j record;begin
 select jobid,schedule,active,md5(command) command_hash into strict j
 from cron.job where jobname='legendstudy_account_deletion_dispatch_worker' for update;
 if j.jobid<>2 or j.schedule<>'* * * * *' or j.command_hash<>'6be7fb9e0541eea0c0644bffb35a0fbf' or j.active is distinct from false
 then raise exception 'CRON_STATE_DRIFT_STOP';end if;
 perform cron.alter_job(j.jobid,active:=true);
end $$;
commit;
select jobid,jobname,schedule,active,md5(command) command_hash
from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';

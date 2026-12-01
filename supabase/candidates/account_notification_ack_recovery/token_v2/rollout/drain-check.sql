-- Read-only. Cron success means enqueue, NOT Worker completion.
select now() at time zone 'Asia/Seoul' checked_kst,jobid,schedule,active
from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
select count(*) as queued_dispatch_requests from net.http_request_queue
where url='https://stlhijzpjfgwwdgunlsd.supabase.co/functions/v1/account-deletion-worker/dispatch';
select runid,status,start_time,end_time from cron.job_run_details
where jobid=2 order by start_time desc limit 10;
-- Also check Edge Function invocation completion. Empty queue alone is insufficient.

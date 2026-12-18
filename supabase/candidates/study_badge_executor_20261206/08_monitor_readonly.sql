-- Owner manual health check. No reset, retry, ACK, schedule or grant mutation.
begin read only;
select c.enabled,j.active,j.schedule,j.username,j.database from badge_private.executor_control c join cron.job j on j.jobid=c.job_id;
select status,attempts,last_error,count(*)from badge_private.jobs group by status,attempts,last_error order by status,attempts;
select attempts,last_error,count(*)from badge_private.notification_outbox where delivered_at is null group by attempts,last_error order by attempts;
select id,started_at,finished_at,processed,delivered,error_code from badge_private.executor_runs order by id desc limit 20;
select runid,status,return_message,start_time,end_time from cron.job_run_details where jobid=(select job_id from badge_private.executor_control where singleton)order by runid desc limit 20;
commit;
-- failed jobs / attempts>=5 outbox require source-cause review. Never batch-reset attempts.
-- New validated source event uses existing enqueue semantics; invalidation/reprocessing
-- decisions and original history must remain explicit. No auto-retry beyond G cap5.

-- READ ONLY: do not invoke notifications() after install: it claims a delivery attempt.
select p.oid::regprocedure signature,md5(pg_get_functiondef(p.oid)) hash,p.proacl from pg_proc p where p.oid in ('account_private.guard_request()'::regprocedure,'public.account_deletion_notifications(integer)'::regprocedure,'public.account_deletion_notification_ack(uuid)'::regprocedure);
select to_regclass('account_private.notification_delivery') delivery_must_be_null;
select state,notification_pending,count(*) from public.account_deletion_requests group by state,notification_pending;
select jobname,schedule,active from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
-- Expected original hashes: guard ec2b8f8ffcb86b30a001265563b0d16d; list ec59befb802d9fff30caee85ab73d3c1; ACK 1ad4b8b75e09962770107b96c62871a8.

select to_regclass('account_private.notification_gate_v2'),to_regclass('account_private.notification_delivery_v2'),to_regclass('account_private.notification_audit_v2');
select tgname,tgenabled,pg_get_triggerdef(oid) from pg_trigger where tgrelid='public.account_deletion_requests'::regclass and not tgisinternal;

-- Read only. Never invoke a claim for diagnostics.
select * from account_private.notification_gate_v2;
select state,notification_pending,count(*) from public.account_deletion_requests group by state,notification_pending;
select action,count(*) from account_private.notification_audit_v2 group by action;
select d.request_id,d.cycle,d.attempts,d.claim_token,d.next_attempt_at,
 d.next_attempt_at<=clock_timestamp() as retry_window_elapsed
from account_private.notification_delivery_v2 d join public.account_deletion_requests r on r.id=d.request_id
where r.notification_pending and d.attempts=8 and d.acknowledged_at is null;
select p.oid::regprocedure,p.proacl,p.proconfig from pg_proc p where proname in
('account_deletion_notifications_v2','account_deletion_notification_ack_v2','notification_control_v2','notification_retry_v2');
select relname,relrowsecurity from pg_class where oid in
('account_private.notification_gate_v2'::regclass,'account_private.notification_delivery_v2'::regclass,'account_private.notification_audit_v2'::regclass);

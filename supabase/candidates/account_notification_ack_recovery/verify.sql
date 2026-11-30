-- READ ONLY, after install and again after normal scheduled worker execution.
select state,notification_pending,count(*) from public.account_deletion_requests group by state,notification_pending;
select attempts,acknowledged_at is not null acknowledged,count(*) from account_private.notification_delivery group by attempts,acknowledged_at is not null;
select count(*) as needs_operator_review from account_private.notification_delivery d join public.account_deletion_requests r on r.id=d.request_id where r.notification_pending and d.attempts=8;
select p.oid::regprocedure signature,p.prosecdef,p.proconfig,p.proacl from pg_proc p where p.oid in ('account_private.guard_request()'::regprocedure,'public.account_deletion_notifications(integer)'::regprocedure,'public.account_deletion_notification_ack(uuid)'::regprocedure);
select relrowsecurity from pg_class where oid='account_private.notification_delivery'::regclass;
-- Pending must only clear after the regular worker receives sink success, not by verification.

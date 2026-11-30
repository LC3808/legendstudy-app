-- DEFECT regression reproducer for 504f8e8, EMPTY ISOLATED DB ONLY.
-- Expected: demonstrates current candidate is unsafe, NOT a fix PASS.
\set ON_ERROR_STOP on
\ir baseline.fixture.sql
\ir 20261130113340_account_notification_ack_recovery.sql
insert into public.account_deletion_requests(id,state,requested_at,scheduled_deletion_at,phase,notification_pending) values('20000000-0000-0000-0000-000000000001','DELETION_PENDING',now(),now()+interval '14 days','PERSONAL',true);
select public.account_deletion_notifications();
update public.account_deletion_requests set state='ERASING' where id='20000000-0000-0000-0000-000000000001';
select public.account_deletion_notifications();
-- Old delivery ACK arrives after new claim, before new delivery succeeds.
select public.account_deletion_notification_ack('20000000-0000-0000-0000-000000000001');
do $$begin
 if (select notification_pending from public.account_deletion_requests where id='20000000-0000-0000-0000-000000000001') then raise exception 'RACE_NOT_REPRODUCED';end if;
end$$;
select 'DEFECT_REPRODUCED_OLD_ACK_CLEARED_NEW_EVENT' result;

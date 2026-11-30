-- ISOLATED EMPTY DATABASE ONLY. No production identities.
\set ON_ERROR_STOP on
\ir baseline.fixture.sql
insert into public.account_deletion_requests(id,state,requested_at,scheduled_deletion_at,phase,completed_at,expires_at,notification_pending) values
 ('10000000-0000-0000-0000-000000000001','ERASED',now()-interval '20 days',now()-interval '6 days','DONE',now()-interval '6 days',now()+interval '24 days',true),
 ('10000000-0000-0000-0000-000000000002','CANCELLED',now()-interval '19 days',now()-interval '5 days','PERSONAL',null,null,true),
 ('10000000-0000-0000-0000-000000000003','DELETION_PENDING',now()-interval '1 day',now()+interval '13 days','PERSONAL',null,null,true);
create temporary table before_requests as select id,to_jsonb(r)-'notification_pending' immutable from public.account_deletion_requests r;
do $$ begin begin perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000001');raise exception 'MISSING_OLD_ERROR';exception when check_violation then if SQLERRM<>'terminal request' then raise;end if;end;end $$;
\ir 20261130113340_account_notification_ack_recovery.sql
-- Client cannot access ACK/list or retry metadata.
do $$ begin
 if has_function_privilege('authenticated','public.account_deletion_notification_ack(uuid)','EXECUTE') or has_function_privilege('anon','public.account_deletion_notifications(integer)','EXECUTE') or has_table_privilege('service_role','account_private.notification_delivery','UPDATE') then raise exception 'ACL';end if;
end $$;
set role authenticated;
do $$ begin begin perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000001');raise exception 'AUTH_SHOULD_DENY';exception when insufficient_privilege then null;end;end $$;
reset role;
set role account_lifecycle_worker;
do $$ begin
 -- No claim: legacy in-flight ACK safely does nothing.
 perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000001');
 if jsonb_array_length(public.account_deletion_notifications())<>3 then raise exception 'CLAIM';end if;
 if jsonb_array_length(public.account_deletion_notifications())<>0 then raise exception 'LEASE';end if;
 perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000001');
 perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000001');
 perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000099');
 perform public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000002');
end $$;
reset role;
do $$ declare statement text;begin
 if exists(select 1 from public.account_deletion_requests where state in ('ERASED','CANCELLED') and notification_pending) then raise exception 'ACK_NOT_CLEARED';end if;
 foreach statement in array array[
  'state=''DELETION_PENDING''','phase=''PERSONAL''','notification_pending=true',
  'requested_at=requested_at+interval ''1 day''','scheduled_deletion_at=scheduled_deletion_at+interval ''1 day''',
  'completed_at=completed_at+interval ''1 day''','expires_at=expires_at+interval ''1 day''',
  'subject_id=''00000000-0000-0000-0000-000000000099''::uuid',
  'notification_pending=false,state=''ERASING'''
 ] loop
 begin execute 'update public.account_deletion_requests set '||statement||' where id=''10000000-0000-0000-0000-000000000001''';raise exception 'TERMINAL_MUTATION_ALLOWED';exception when check_violation then null;end;
 end loop;
end $$;
-- Event changed while delivery was in-flight: old ACK must not hide new state.
update public.account_deletion_requests set state='ERASING' where id='10000000-0000-0000-0000-000000000003';
set role service_role;
select public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000003');
reset role;
do $$ begin if not (select notification_pending from public.account_deletion_requests where id='10000000-0000-0000-0000-000000000003') then raise exception 'STALE_ACK';end if;end $$;
set role service_role;
do $$ begin if jsonb_array_length(public.account_deletion_notifications())<>1 then raise exception 'NEW_EVENT';end if;end $$;
reset role;
-- Simulate time passage (fixture metadata only), transient delivery failures, then bounded hold.
do $$ begin
 for i in 2..8 loop
  update account_private.notification_delivery set next_attempt_at=clock_timestamp()-interval '1 second' where request_id='10000000-0000-0000-0000-000000000003';
  if jsonb_array_length(public.account_deletion_notifications())<>1 then raise exception 'RETRY_%',i;end if;
 end loop;
 update account_private.notification_delivery set next_attempt_at=clock_timestamp()-interval '1 second' where request_id='10000000-0000-0000-0000-000000000003';
 if jsonb_array_length(public.account_deletion_notifications())<>0 then raise exception 'UNBOUNDED_RETRY';end if;
 if not (select notification_pending from public.account_deletion_requests where id='10000000-0000-0000-0000-000000000003') then raise exception 'FAILED_DELIVERY_LOST';end if;
end $$;
-- Successful eighth delivery may still ACK, even though future retries are suspended.
set role service_role;
select public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000003');
reset role;
do $$ begin
 if exists(select 1 from public.account_deletion_requests r join before_requests b using(id) where r.id<>'10000000-0000-0000-0000-000000000003' and b.immutable is distinct from to_jsonb(r)-'notification_pending') then raise exception 'HISTORY_CHANGED';end if;
end $$;
-- Leave installation available for parallel-claim and independent B tests; rollback tested separately.
select 'ACK_LOCAL_PROTECTION_RETRY_PASS' result;

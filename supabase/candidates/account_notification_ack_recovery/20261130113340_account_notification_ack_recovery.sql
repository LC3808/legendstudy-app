-- Owner approval required. A only. No pending rows are acknowledged by installation.
begin;
set local lock_timeout='5s';
do $$ begin
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'ec59befb802d9fff30caee85ab73d3c1' then raise exception 'BASELINE_DRIFT_account_deletion_notifications';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'1ad4b8b75e09962770107b96c62871a8' then raise exception 'BASELINE_DRIFT_account_deletion_notification_ack';end if;
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ec2b8f8ffcb86b30a001265563b0d16d' then raise exception 'BASELINE_DRIFT_guard_request';end if;
 if has_function_privilege('authenticated','public.account_deletion_notification_ack(uuid)','EXECUTE') or has_function_privilege('anon','public.account_deletion_notifications(integer)','EXECUTE') then raise exception 'BASELINE_ACL_DRIFT';end if;
 if to_regclass('account_private.notification_delivery') is not null then raise exception 'DELIVERY_TABLE_EXISTS';end if;
end $$;
CREATE OR REPLACE FUNCTION account_private.guard_request()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$begin
 if new.requested_at<>old.requested_at or new.scheduled_deletion_at<>old.scheduled_deletion_at or new.id<>old.id then raise exception 'immutable deadline' using errcode='23514';end if;
 if old.subject_id is not null and new.subject_id is null and not exists(select 1 from auth.users where id=old.subject_id) and (to_jsonb(old)-'subject_id')=(to_jsonb(new)-'subject_id') then return new;end if;
 if old.notification_pending is true and new.notification_pending is false
 and (to_jsonb(old)-'notification_pending')=(to_jsonb(new)-'notification_pending') then return new;end if;
 if old.state in ('ERASED','CANCELLED') then raise exception 'terminal request' using errcode='23514';end if;
 if old.subject_id is distinct from new.subject_id and not(new.subject_id is null and not exists(select 1 from auth.users where id=old.subject_id)) then raise exception 'invalid subject detach' using errcode='23514';end if;
 return new;
end$function$;

-- Operational transport metadata, NOT deletion facts. Removed with the retained request.
create table account_private.notification_delivery (
 request_id uuid primary key references public.account_deletion_requests(id) on delete cascade,
 event_fingerprint text not null,
 attempts integer not null default 0 check(attempts between 0 and 8),
 next_attempt_at timestamptz not null default clock_timestamp(),
 last_attempt_at timestamptz,
 acknowledged_at timestamptz
);
alter table account_private.notification_delivery enable row level security;
revoke all on account_private.notification_delivery from public,anon,authenticated,service_role,account_lifecycle_worker;
-- Max 5 events per claim bounds sequential webhook/RPC work within the 2-minute retry window.
-- Existing worker list contract doubles as bounded delivery claim. It is NOT a diagnostic SELECT.
create or replace function public.account_deletion_notifications(p_limit integer default 20)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests; d account_private.notification_delivery;
 event jsonb; fingerprint text; result jsonb:='[]'; current_time_ timestamptz:=clock_timestamp();
begin
 if p_limit is null or p_limit not between 1 and 100 then raise invalid_parameter_value;end if;
 for r in select q.* from public.account_deletion_requests q
 left join account_private.notification_delivery m on m.request_id=q.id
 where q.notification_pending and (m.request_id is null or
 m.event_fingerprint is distinct from md5(jsonb_build_object('request_id',q.id,'deadline',q.scheduled_deletion_at,'state',q.state,'error_code',q.error_code)::text) or
 (m.attempts<8 and m.next_attempt_at<=current_time_))
 order by q.requested_at,q.id limit least(p_limit,5) for update of q skip locked
 loop
  event:=jsonb_build_object('request_id',r.id,'deadline',r.scheduled_deletion_at,'state',r.state,'error_code',r.error_code);
  fingerprint:=md5(event::text);
  insert into account_private.notification_delivery(request_id,event_fingerprint,next_attempt_at) values(r.id,fingerprint,current_time_) on conflict do nothing;
  select * into d from account_private.notification_delivery where request_id=r.id for update;
  if d.event_fingerprint is distinct from fingerprint then
   update account_private.notification_delivery set event_fingerprint=fingerprint,attempts=0,next_attempt_at=current_time_,acknowledged_at=null where request_id=r.id returning * into d;
  end if;
  if d.attempts>=8 or d.next_attempt_at>current_time_ then continue;end if;
  update account_private.notification_delivery set attempts=attempts+1,last_attempt_at=current_time_,
   next_attempt_at=current_time_+make_interval(secs=>least(120*power(2,d.attempts)::integer,3600)) where request_id=r.id;
  result:=result||jsonb_build_array(event);
 end loop;
 return result;
end $$;
create or replace function public.account_deletion_notification_ack(p_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests; d account_private.notification_delivery; fingerprint text;
begin
 select * into r from public.account_deletion_requests where id=p_id for update;
 if not found or not r.notification_pending then return;end if;
 select * into d from account_private.notification_delivery where request_id=p_id for update;
 -- An old in-flight worker may ACK immediately after installation. Let the next claim
 -- establish the version; never acknowledge an unclaimed/newly changed event.
 if not found then return;end if;
 fingerprint:=md5(jsonb_build_object('request_id',r.id,'deadline',r.scheduled_deletion_at,'state',r.state,'error_code',r.error_code)::text);
 if d.event_fingerprint is distinct from fingerprint then return;end if;
 update public.account_deletion_requests set notification_pending=false where id=p_id and notification_pending;
 update account_private.notification_delivery set acknowledged_at=clock_timestamp() where request_id=p_id;
end $$;
revoke all on function public.account_deletion_notifications(integer),public.account_deletion_notification_ack(uuid) from public,anon,authenticated;
grant execute on function public.account_deletion_notifications(integer),public.account_deletion_notification_ack(uuid) to service_role,account_lifecycle_worker;
commit;

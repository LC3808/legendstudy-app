-- Owner approval required. A only. No pending rows are acknowledged by installation.
begin;
set local lock_timeout='5s';
do $$ begin
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'ec59befb802d9fff30caee85ab73d3c1' then raise exception 'BASELINE_DRIFT_account_deletion_notifications';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'1ad4b8b75e09962770107b96c62871a8' then raise exception 'BASELINE_DRIFT_account_deletion_notification_ack';end if;
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ec2b8f8ffcb86b30a001265563b0d16d' then raise exception 'BASELINE_DRIFT_guard_request';end if;
 if has_function_privilege('authenticated','public.account_deletion_notification_ack(uuid)','EXECUTE') or has_function_privilege('anon','public.account_deletion_notifications(integer)','EXECUTE') then raise exception 'BASELINE_ACL_DRIFT';end if;
 if to_regclass('account_private.notification_delivery') is not null then raise exception 'DELIVERY_TABLE_EXISTS';end if;
 if to_regclass('account_private.notification_delivery_v2') is not null then raise exception 'V2_ALREADY_INSTALLED_USE_REAPPLY';end if;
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


-- No delivery until the Owner enables the verified v2 Worker.
create table account_private.notification_gate_v2 (
 singleton boolean primary key default true check(singleton), enabled boolean not null default false
);
insert into account_private.notification_gate_v2 values(true,false);
create table account_private.notification_delivery_v2 (
 request_id uuid primary key references public.account_deletion_requests(id) on delete cascade,
 fingerprint text not null, cycle integer not null default 1 check(cycle>0),
 attempts integer not null default 0 check(attempts between 0 and 8),
 claim_token uuid not null, next_attempt_at timestamptz not null,
 acknowledged_at timestamptz
);
-- Append-only through the authorized functions; follows request retention.
create table account_private.notification_audit_v2 (
 id bigint generated always as identity primary key,
 request_id uuid references public.account_deletion_requests(id) on delete cascade,
 action text not null check(action in ('claim','ack','retry','pause','enable')),
 cycle integer, attempt integer, token uuid, fingerprint text,
 reason text, actor text not null default session_user,
 recorded_at timestamptz not null default clock_timestamp()
);
do $$declare t text;begin
 foreach t in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 execute format('alter table account_private.%I enable row level security',t);
 execute format('revoke all on account_private.%I from public,anon,authenticated,service_role,account_lifecycle_worker',t);
 end loop;
end$$;
revoke all on sequence account_private.notification_audit_v2_id_seq from public,anon,authenticated,service_role,account_lifecycle_worker;
create function account_private.notification_event_v2(r public.account_deletion_requests)
returns jsonb language sql stable set search_path='' set timezone='UTC' as $$
 select jsonb_build_object('request_id',r.id,'deadline',r.scheduled_deletion_at,'state',r.state,'error_code',r.error_code)
$$;
revoke all on function account_private.notification_event_v2(public.account_deletion_requests) from public,anon,authenticated,service_role,account_lifecycle_worker;
-- Legacy Worker is harmless with new DB: no claim, no delivery, no spent attempts.
create or replace function public.account_deletion_notifications(p_limit integer default 20)
returns jsonb language sql security definer set search_path='' as $$select '[]'::jsonb$$;
create or replace function public.account_deletion_notification_ack(p_id uuid)
returns void language plpgsql security definer set search_path='' as $$begin return;end$$;
create function public.account_deletion_notifications_v2(p_limit integer default 5)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests;d account_private.notification_delivery_v2;
 e jsonb; fp text; enabled_ boolean; now_ timestamptz:=clock_timestamp(); result jsonb:='[]';
begin
 select enabled into enabled_ from account_private.notification_gate_v2 where singleton for share;
 if enabled_ is distinct from true then return result;end if;
 if p_limit is null or p_limit not between 1 and 5 then raise invalid_parameter_value;end if;
 for r in select q.* from public.account_deletion_requests q
 left join account_private.notification_delivery_v2 m on m.request_id=q.id
 where q.notification_pending and (m.request_id is null or
 m.fingerprint is distinct from md5(account_private.notification_event_v2(q)::text) or
 (m.attempts<8 and m.next_attempt_at<=now_))
 order by q.requested_at,q.id limit p_limit for update of q skip locked
 loop
 e:=account_private.notification_event_v2(r);fp:=md5(e::text);
 insert into account_private.notification_delivery_v2(request_id,fingerprint,claim_token,next_attempt_at)
 values(r.id,fp,gen_random_uuid(),now_) on conflict do nothing;
 select * into d from account_private.notification_delivery_v2 where request_id=r.id for update;
 if d.fingerprint is distinct from fp then
 update account_private.notification_delivery_v2 set fingerprint=fp,cycle=cycle+1,attempts=0,
 claim_token=gen_random_uuid(),next_attempt_at=now_,acknowledged_at=null where request_id=r.id returning * into d;
 end if;
 if d.attempts>=8 or d.next_attempt_at>now_ then continue;end if;
 update account_private.notification_delivery_v2 set attempts=attempts+1,claim_token=gen_random_uuid(),
 next_attempt_at=now_+make_interval(secs=>least(120*power(2,d.attempts)::integer,3600))
 where request_id=r.id returning * into d;
 insert into account_private.notification_audit_v2(request_id,action,cycle,attempt,token,fingerprint)
 values(r.id,'claim',d.cycle,d.attempts,d.claim_token,fp);
 result:=result||jsonb_build_array(e||jsonb_build_object('claim_token',d.claim_token));
 end loop;return result;
end$$;
create function public.account_deletion_notification_ack_v2(p_id uuid,p_token uuid)
returns void language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests;d account_private.notification_delivery_v2;enabled_ boolean;
begin
 select enabled into enabled_ from account_private.notification_gate_v2 where singleton for share;
 if enabled_ is distinct from true then return;end if;
 select * into r from public.account_deletion_requests where id=p_id for update;
 if not found or not r.notification_pending then return;end if;
 select * into d from account_private.notification_delivery_v2 where request_id=p_id for update;
 if not found or p_token is null or d.claim_token is distinct from p_token or d.attempts=0 or
 d.fingerprint is distinct from md5(account_private.notification_event_v2(r)::text) then return;end if;
 update public.account_deletion_requests set notification_pending=false where id=p_id;
 update account_private.notification_delivery_v2 set acknowledged_at=clock_timestamp() where request_id=p_id;
 insert into account_private.notification_audit_v2(request_id,action,cycle,attempt,token,fingerprint)
 values(p_id,'ack',d.cycle,d.attempts,p_token,d.fingerprint);
end$$;
-- Operator ONLY (postgres): compare-and-set, no force ACK and no bulk reset.
create function account_private.notification_retry_v2(p_id uuid,p_expected_token uuid,p_reason text)
returns boolean language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests;d account_private.notification_delivery_v2;
begin
 perform 1 from account_private.notification_gate_v2 where singleton for share;
 if p_reason is null or length(trim(p_reason)) not between 5 and 200 then raise invalid_parameter_value;end if;
 select * into r from public.account_deletion_requests where id=p_id for update;
 if not found or not r.notification_pending then return false;end if;
 select * into d from account_private.notification_delivery_v2 where request_id=p_id for update;
 if not found or p_expected_token is null or d.claim_token is distinct from p_expected_token or
 d.attempts<>8 or d.acknowledged_at is not null or d.next_attempt_at>clock_timestamp() or
 d.fingerprint is distinct from md5(account_private.notification_event_v2(r)::text) then return false;end if;
 insert into account_private.notification_audit_v2(request_id,action,cycle,attempt,token,fingerprint,reason)
 values(p_id,'retry',d.cycle,d.attempts,d.claim_token,d.fingerprint,p_reason);
 update account_private.notification_delivery_v2 set cycle=cycle+1,attempts=0,claim_token=gen_random_uuid(),
 next_attempt_at=clock_timestamp() where request_id=p_id;
 return true;
end$$;
-- Safe rollback/reapply: pause invalidates in-flight tokens, keeps attempts and history.
create function account_private.notification_control_v2(p_enabled boolean,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare current_ boolean;
begin
 if p_enabled is null or p_reason is null or length(trim(p_reason)) not between 5 and 200 then raise invalid_parameter_value;end if;
 select enabled into current_ from account_private.notification_gate_v2 where singleton for update;
 if not found then raise exception 'GATE_MISSING';end if;
 if current_=p_enabled then return;end if;
 update account_private.notification_gate_v2 set enabled=p_enabled where singleton;
 if not p_enabled then update account_private.notification_delivery_v2 set claim_token=gen_random_uuid() where acknowledged_at is null;end if;
 insert into account_private.notification_audit_v2(action,reason) values(case when p_enabled then 'enable' else 'pause' end,p_reason);
end$$;
revoke all on function account_private.notification_retry_v2(uuid,uuid,text),account_private.notification_control_v2(boolean,text)
 from public,anon,authenticated,service_role,account_lifecycle_worker;
revoke all on function public.account_deletion_notifications_v2(integer),public.account_deletion_notification_ack_v2(uuid,uuid)
 from public,anon,authenticated,service_role,account_lifecycle_worker;
grant execute on function public.account_deletion_notifications_v2(integer),public.account_deletion_notification_ack_v2(uuid,uuid)
 to service_role,account_lifecycle_worker;
-- Retain old execution grants but no-op semantics during transition.
commit;

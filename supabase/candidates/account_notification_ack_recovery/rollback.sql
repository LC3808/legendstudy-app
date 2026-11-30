-- Owner emergency rollback only. Retains retry metadata, all request/receipt rows and successful ACKs.
-- Reinstates old unbounded polling defect; do not use as normal cleanup.
begin;
set local lock_timeout='5s';
do $$ begin
if md5(pg_get_functiondef('account_deletion_notifications(integer)'::regprocedure))<>'a556ad89f5f000cb1d59898ddab59edc' then raise exception 'ROLLBACK_DEFINITION_DRIFT';end if;
if md5(pg_get_functiondef('account_deletion_notification_ack(uuid)'::regprocedure))<>'2216da598ffe219bfd32150f08f36ac0' then raise exception 'ROLLBACK_DEFINITION_DRIFT';end if;
if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ab2d5125e6490b20152eed688925903b' then raise exception 'ROLLBACK_DEFINITION_DRIFT';end if;
end $$;
CREATE OR REPLACE FUNCTION public.account_deletion_notifications(p_limit integer DEFAULT 20)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$begin
 if p_limit is null or p_limit not between 1 and 100 then raise invalid_parameter_value;end if;
 return coalesce((select jsonb_agg(jsonb_build_object('request_id',r.id,'deadline',r.scheduled_deletion_at,'state',r.state,'error_code',r.error_code)) from (select * from public.account_deletion_requests where notification_pending order by requested_at,id limit p_limit) r),'[]');
end$function$;
CREATE OR REPLACE FUNCTION public.account_deletion_notification_ack(p_id uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$update public.account_deletion_requests set notification_pending=false where id=p_id$function$;
CREATE OR REPLACE FUNCTION account_private.guard_request()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$begin
 if new.requested_at<>old.requested_at or new.scheduled_deletion_at<>old.scheduled_deletion_at or new.id<>old.id then raise exception 'immutable deadline' using errcode='23514';end if;
 if old.subject_id is not null and new.subject_id is null and not exists(select 1 from auth.users where id=old.subject_id) and (to_jsonb(old)-'subject_id')=(to_jsonb(new)-'subject_id') then return new;end if;
 if old.state in ('ERASED','CANCELLED') then raise exception 'terminal request' using errcode='23514';end if;
 if old.subject_id is distinct from new.subject_id and not(new.subject_id is null and not exists(select 1 from auth.users where id=old.subject_id)) then raise exception 'invalid subject detach' using errcode='23514';end if;
 return new;
end$function$;

commit;

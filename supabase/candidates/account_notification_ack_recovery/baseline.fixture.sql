-- LOCAL EMPTY DATABASE ONLY. Minimal synthetic model for exact production functions.
do $$ declare name_ text;begin foreach name_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop if not exists(select 1 from pg_roles where rolname=name_) then execute format('create role %I',name_);end if;end loop;end $$;
grant usage on schema public to anon,authenticated,service_role,account_lifecycle_worker;
create schema auth;create schema account_private;
create table auth.users(id uuid primary key);
create table public.account_deletion_requests(id uuid primary key,subject_id uuid,state text not null,requested_at timestamptz not null,scheduled_deletion_at timestamptz not null,phase text,completed_at timestamptz,expires_at timestamptz,error_code text,notification_pending boolean not null);
revoke all on public.account_deletion_requests from public,anon,authenticated,service_role,account_lifecycle_worker;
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

create trigger account_deletion_immutable before update on public.account_deletion_requests for each row execute function account_private.guard_request();
revoke all on function account_private.guard_request() from public,anon,authenticated,service_role,account_lifecycle_worker;
revoke all on function public.account_deletion_notifications(integer),public.account_deletion_notification_ack(uuid) from public,anon,authenticated;
grant execute on function public.account_deletion_notifications(integer),public.account_deletion_notification_ack(uuid) to service_role,account_lifecycle_worker;

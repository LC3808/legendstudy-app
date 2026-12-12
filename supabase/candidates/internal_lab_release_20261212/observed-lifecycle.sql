CREATE OR REPLACE FUNCTION public.account_service_allowed()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$select account_private.allowed(auth.uid())$function$
;
CREATE OR REPLACE FUNCTION account_private.personal_write_gate()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid;rowdata jsonb=to_jsonb(new);begin
 u=case when tg_table_name='profiles' then (rowdata->>'id')::uuid else coalesce(rowdata->>'user_id',rowdata->>'owner_id')::uuid end;
 if u is not null then perform account_private.lock_subject(u);if not account_private.allowed(u) then raise insufficient_privilege using message='ACCOUNT_RESTRICTED';end if;end if;
 return new;
end$function$
;
CREATE OR REPLACE FUNCTION account_private.allowed(u uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
 select u is not null and exists(select 1 from auth.users where id=u) and not exists(select 1 from public.account_deletion_requests where subject_id=u and state in ('DELETION_PENDING','ERASING'))
$function$
;
CREATE OR REPLACE FUNCTION account_private.lock_subject(u uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$select pg_advisory_xact_lock(hashtextextended(u::text,84612))$function$
;
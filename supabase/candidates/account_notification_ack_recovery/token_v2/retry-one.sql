-- Owner SQL Editor only. Replace the two UUID placeholders and the reason.
-- Obtain expected_token from verify.sql for this exhausted event. Never guess it.
-- The all-zero placeholders intentionally match no production request.
begin;
set local lock_timeout='5s';
do $check$ declare schema_hash text; n text; role_ text; begin
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ab2d5125e6490b20152eed688925903b' then raise exception 'DEFINITION_DRIFT: account_private.guard_request()';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'7f4717b359a092095bd42fcd77bb45cd' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'ca61f5917678e879ab3eb53144a12263' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack(uuid)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications_v2(integer)'::regprocedure))<>'49c18d14fd641ba6359c92ae906116d5' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications_v2(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack_v2(uuid,uuid)'::regprocedure))<>'641196d74a0d8847a93560138c1b3eef' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack_v2(uuid,uuid)';end if;
 if md5(pg_get_functiondef('account_private.notification_retry_v2(uuid,uuid,text)'::regprocedure))<>'81a18e587eda199800623ceb76738395' then raise exception 'DEFINITION_DRIFT: account_private.notification_retry_v2(uuid,uuid,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_control_v2(boolean,text)'::regprocedure))<>'7b79a453fb900d4d1ce181f0d62ee7ee' then raise exception 'DEFINITION_DRIFT: account_private.notification_control_v2(boolean,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_event_v2(public.account_deletion_requests)'::regprocedure))<>'b2e36ea45e30b9db62f5ad7386087cab' then raise exception 'DEFINITION_DRIFT: account_private.notification_event_v2(public.account_deletion_requests)';end if;
select md5(coalesce(string_agg(piece,'|' order by piece),'')) into schema_hash from (
select c.relname||':'||a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text||':'||a.attidentity::text||':'||coalesce(pg_get_expr(d.adbin,d.adrelid),'') piece
from pg_class c join pg_namespace n on n.oid=c.relnamespace join pg_attribute a on a.attrelid=c.oid
left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2') and a.attnum>0 and not a.attisdropped
union all select c.relname||':'||pg_get_constraintdef(k.oid) from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2')) x;
 if schema_hash<>'66c88fa3bbf7528363543c479e005b62' then raise exception 'SCHEMA_DRIFT';end if;
 if (select count(*) from account_private.notification_gate_v2)<>1 then raise exception 'GATE_MISSING';end if;
 foreach n in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 if not (select relrowsecurity from pg_class where oid=('account_private.'||n)::regclass) then raise exception 'RLS_DRIFT';end if;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_table_privilege(role_,'account_private.'||n,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'TABLE_ACL_DRIFT';end if;
 end loop;end loop;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_function_privilege(role_,'account_private.notification_retry_v2(uuid,uuid,text)','EXECUTE') or has_function_privilege(role_,'account_private.notification_control_v2(boolean,text)','EXECUTE') then raise exception 'CONTROL_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['anon','authenticated'] loop
 if has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'CLIENT_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['service_role','account_lifecycle_worker'] loop
 if not has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or not has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'WORKER_ACL_DRIFT';end if;
 end loop;
end $check$;
select account_private.notification_retry_v2(
 '00000000-0000-0000-0000-000000000000'::uuid,
 '00000000-0000-0000-0000-000000000000'::uuid,
 'REPLACE: verified failure cause and recovery evidence'
) as retry_accepted;
commit;
-- true: exactly one new retry cycle. false: no mutation; re-read state, do not loop.
-- Final attempt cooldown must elapse first. No forced ACK, no bulk resets.

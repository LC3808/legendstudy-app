-- READ ONLY. Run with dry_run.sql before Owner-approved installation.
select current_setting('server_version_num')::int>=150000 as supports_security_invoker,
 to_regclass('public.wrong_note_review_events') is null
 and to_regclass('public.wrong_note_preserved_answers') is null
 and to_regclass('public.wrong_note_deletions') is null as fresh_candidate_namespace,
 to_regprocedure('public.account_service_allowed()') is not null as lifecycle_public,
 to_regprocedure('account_private.allowed(uuid)') is not null as lifecycle_private;
select c.relname,c.relrowsecurity,c.relforcerowsecurity,
 (select jsonb_agg(jsonb_build_object('policy',p.policyname,'roles',p.roles,'command',p.cmd,'qual',p.qual)) from pg_policies p where p.schemaname='public' and p.tablename=c.relname) as existing_policies
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in ('mock_exam_attempts','mock_exam_answers','mock_exam_result_snapshots');
-- Capture ACL baseline for comparison; do not replace existing grants wholesale.
select grantee,privilege_type,column_name from information_schema.column_privileges
where table_schema='public' and table_name='mock_exam_result_snapshots' and grantee in ('anon','authenticated') order by grantee,column_name,privilege_type;
select proname,pg_get_userbyid(proowner) as owner,prosecdef,proconfig,
 md5(pg_get_functiondef(oid)) as function_md5
from pg_proc where oid in (to_regprocedure('public.account_service_allowed()'),to_regprocedure('account_private.allowed(uuid)'));

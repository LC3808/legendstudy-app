-- Hard prerequisites: read-only catalog assertions; no DDL or data writes.
-- Snapshot migration is already installed in production (20261206104542).
-- Do not rerun it based on a historical candidate status label.
do $gate$
declare required record; actual text;
begin
 if current_setting('server_version_num')::int<150000 then raise exception 'WRONG_NOTE_PREREQUISITE: PostgreSQL 15 required'; end if;
 if to_regclass('public.mock_exam_result_snapshots') is null then raise exception 'WRONG_NOTE_PREREQUISITE: mock_exam_result_snapshots missing'; end if;
 for required in select * from (values ('attempt_id','uuid'),('user_id','uuid'),('exam_id','uuid'),('exam_title','text'),('subject_label','text')) as x(col,typ) loop
  select format_type(atttypid,atttypmod) into actual from pg_attribute where attrelid='public.mock_exam_result_snapshots'::regclass and attname=required.col and attnum>0 and not attisdropped and attnotnull;
  if actual is distinct from required.typ then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot column % expected %, got %',required.col,required.typ,actual; end if;
 end loop;
 if not (select relrowsecurity from pg_class where oid='public.mock_exam_result_snapshots'::regclass) then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot RLS disabled'; end if;
 if not exists(select 1 from pg_constraint where conrelid='public.mock_exam_result_snapshots'::regclass and contype='p' and pg_get_constraintdef(oid)='PRIMARY KEY (attempt_id)') then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot primary key'; end if;
 if not exists(select 1 from pg_constraint where conrelid='public.mock_exam_result_snapshots'::regclass and contype='f' and confrelid='public.mock_exam_attempts'::regclass and confdeltype='c' and pg_get_constraintdef(oid) like 'FOREIGN KEY (attempt_id)%') then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot attempt cascade'; end if;
 if not exists(select 1 from pg_constraint where conrelid='public.mock_exam_result_snapshots'::regclass and contype='f' and confrelid='auth.users'::regclass and confdeltype='c' and pg_get_constraintdef(oid) like 'FOREIGN KEY (user_id)%') then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot owner cascade'; end if;
 if not exists(select 1 from pg_policies where schemaname='public' and tablename='mock_exam_result_snapshots' and cmd='SELECT' and 'authenticated'=any(roles) and qual like '%user_id%auth.uid()%account_service_allowed()%') then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot owner/lifecycle policy'; end if;
 if to_regprocedure('account_private.allowed(uuid)') is null or to_regprocedure('public.account_service_allowed()') is null then raise exception 'WRONG_NOTE_PREREQUISITE: lifecycle function missing'; end if;
 if exists(select 1 from pg_proc where oid in (to_regprocedure('account_private.allowed(uuid)'),to_regprocedure('public.account_service_allowed()')) and (prorettype<>'boolean'::regtype or not prosecdef)) then raise exception 'WRONG_NOTE_PREREQUISITE: lifecycle signature/security contract'; end if;
 if has_table_privilege('anon','public.mock_exam_result_snapshots','SELECT') or has_table_privilege('authenticated','public.mock_exam_result_snapshots','INSERT,UPDATE,DELETE,TRUNCATE') then raise exception 'WRONG_NOTE_PREREQUISITE: snapshot unsafe client ACL'; end if;
end $gate$;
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

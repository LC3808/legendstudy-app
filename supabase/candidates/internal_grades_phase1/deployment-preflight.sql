-- Read-only readiness inspection, NOT a migration or deployment authorization.
-- LegendStudy project only. No student rows, tokens, storage URLs or payloads.
begin read only;
select 'table' as kind, n.nspname||'.'||c.relname as name,
       c.relrowsecurity as rls_enabled, c.relforcerowsecurity as force_rls
from pg_class c join pg_namespace n on n.oid=c.relnamespace
where n.nspname='public' and c.relname in
 ('internal_grade_records','internal_grade_revisions','internal_grade_scenarios',
  'internal_admissions_rule_catalog','internal_admissions_goals','student_target_universities',
  'universities','study_sessions') order by name;
select n.nspname||'.'||p.proname as name, pg_get_function_identity_arguments(p.oid) as signature,
       p.prosecdef as security_definer, p.proconfig as local_settings
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and
 (p.proname like 'internal_grade_%' or p.proname like 'internal_admissions_%'
  or p.proname in ('account_service_allowed','list_own_mock_results','list_own_wrong_notes'))
order by name, signature;
select schemaname,tablename,policyname,roles,cmd,qual,with_check
from pg_policies where schemaname='public' and
 (tablename like 'internal_grade_%' or tablename like 'internal_admission%'
  or tablename='student_target_universities') order by tablename,policyname;
select table_name,column_name,data_type,is_nullable,column_default
from information_schema.columns where table_schema='public' and table_name in
 ('universities','student_target_universities') order by table_name,ordinal_position;
rollback;

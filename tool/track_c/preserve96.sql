-- In the installer's repeatable-read transaction. Never output rows or identifiers.
-- Refuse partial RLS snapshots. Compare recorded state before the final commit.
set local row_security = off;
create function pg_temp.legacy96() returns table(object_name text, signature text)
language plpgsql security invoker set search_path=pg_catalog,pg_temp as $snapshot$
declare rel regclass;
begin
 foreach rel in array array[
  'auth.users','public.profiles','public.account_deletion_requests',
  'public.internal_grade_records','public.internal_grade_revisions','public.internal_grade_drafts',
  'public.internal_grade_scenarios','public.manual_mock_scores','public.mock_exam_attempts',
  'public.mock_exam_answers','public.mock_exam_result_snapshots','public.wrong_note_deletions',
  'public.wrong_note_preserved_answers','public.wrong_note_review_events','public.study_sessions',
  'public.essay_attempts','public.essay_drafts','public.essay_evaluations','public.essay_learning_events',
  'public.essay_improvement_progress','public.essay_practice_sessions','public.essay_billing_decisions',
  'public.credit_accounts','public.credit_grants','public.credit_transactions',
  'public.payment_orders','public.payment_operations','public.payment_events',
  'public.home_configuration_revisions','public.universities','public.student_target_universities',
  'public.admissions_goals','public.internal_admissions_goals','public.internal_admissions_goal_requests',
  'public.internal_admissions_goal_revisions','public.admission_schedule_events',
  'public.admission_schedule_revisions','material_download_private.permissions'
 ]::regclass[] loop
  object_name := rel::text;
  execute format('select concat_ws(''/'',count(*),bit_xor(hashtextextended(to_jsonb(t)::text,96)),
                  sum(hashtextextended(to_jsonb(t)::text,95))) from %s t',rel) into signature;
  return next;
 end loop;
 -- Exclude only the verified new IDs, which check.sql requires to be absent.
 return query select 'existing_history'::text, concat_ws('/',count(*),
  bit_xor(hashtextextended(to_jsonb(h)::text,96)),sum(hashtextextended(to_jsonb(h)::text,95)))
  from public.admissions_history h where not exists(select from tmp_annual96 a where a.history_id=h.id);
 return query select 'rpc/'||p.oid::text, md5(to_jsonb(p)::text)
  from pg_proc p where p.pronamespace='public'::regnamespace and p.proname !~ '^app96_';
 return query select 'access/'||c.oid::text, md5(jsonb_build_array(c.relacl,c.relowner,c.relrowsecurity,
  c.relforcerowsecurity,(select jsonb_agg(to_jsonb(pol) order by pol.oid)
   from pg_policy pol where pol.polrelid=c.oid))::text)
  from pg_class c where c.relnamespace in ('public'::regnamespace,'auth'::regnamespace)
  and c.relkind in ('r','p','v','m');
end $snapshot$;
create temporary table baseline96 on commit drop as select * from pg_temp.legacy96();
select count(*) as protected_objects from baseline96;

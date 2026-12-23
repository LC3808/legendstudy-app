-- READ ONLY. Run immediately before Owner applies the candidate. Never seeds or backfills.
begin read only;
do $$begin
 if to_regclass('public.mock_exam_result_snapshots') is not null or to_regclass('public.mock_grade_reference_bindings') is not null then
  raise exception 'ALREADY_INSTALLED: inspect preserved installation; use resume package, never reinstall';end if;
 if md5(pg_get_functiondef(to_regprocedure('public.submit_mock_attempt(uuid,uuid,uuid,uuid,text,jsonb)'))) is distinct from 'da570fe7c3e9614226671287fc2a1e6d'
 or md5(pg_get_functiondef(to_regprocedure('public.fetch_own_mock_attempt(uuid)'))) is distinct from '4b1db3b67740bfc2eb5273b3ad1a4bed'
 or md5(pg_get_functiondef(to_regprocedure('account_private.allowed(uuid)'))) is distinct from '5bb28e0026f17746239e4369a772a5ce' then
  raise exception 'SOURCE_CONTRACT_DRIFT: review changed existing functions before applying';end if;
 if not exists(select 1 from pg_class where oid='public.mock_exam_attempts'::regclass and relrowsecurity)
 or not exists(select 1 from pg_class where oid='public.grade_cutoff_references'::regclass and relrowsecurity) then raise exception 'RLS_DRIFT';end if;
end $$;
select jsonb_build_object(
 'checked_at',now(),'attempt_count',(select count(*) from public.mock_exam_attempts),
 'attempts_digest',(select md5(coalesce(string_agg(to_jsonb(a)::text,E'\n' order by id),'')) from public.mock_exam_attempts a),
 'answers_digest',(select md5(coalesce(string_agg(to_jsonb(a)::text,E'\n' order by attempt_id,question_number),'')) from public.mock_exam_answers a),
 'original_functions',(select jsonb_agg(jsonb_build_object('signature',oid::regprocedure::text,'hash',md5(pg_get_functiondef(oid)),'acl',proacl::text)) from pg_proc where oid in('public.submit_mock_attempt(uuid,uuid,uuid,uuid,text,jsonb)'::regprocedure,'public.fetch_own_mock_attempt(uuid)'::regprocedure)),
 'manual_score_candidates',(select coalesce(jsonb_agg(table_name),'[]') from information_schema.tables where table_schema='public' and table_name~'(score|grade|academic)' and table_name!~'(cutoff|question|key)')
 ) preflight;
rollback;

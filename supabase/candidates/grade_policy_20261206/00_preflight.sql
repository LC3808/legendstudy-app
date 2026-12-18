-- READ ONLY: run after the separately approved result-snapshot package, before this extension.
begin read only;
do $$begin
 if to_regclass('public.mock_exam_result_snapshots') is null then raise exception 'RESULT_SNAPSHOT_PACKAGE_REQUIRED';end if;
 if to_regclass('public.mock_grade_policies') is not null then raise exception 'ALREADY_INSTALLED_USE_RESUME';end if;
 if md5(pg_get_functiondef('public.submit_mock_attempt(uuid,uuid,uuid,uuid,text,jsonb)'::regprocedure))<>'da570fe7c3e9614226671287fc2a1e6d'
 or md5(pg_get_functiondef('public.fetch_own_mock_attempt(uuid)'::regprocedure))<>'4b1db3b67740bfc2eb5273b3ad1a4bed' then raise exception 'SOURCE_CONTRACT_DRIFT';end if;
 if exists(select 1 from public.exam_questions where points<>trunc(points)) then raise exception 'UNEXPECTED_PREEXISTING_DECIMAL_DATA';end if;
end$$;
select jsonb_build_object('checked_at',now(),'attempt_count',(select count(*) from public.mock_exam_attempts),
 'attempt_digest',(select md5(string_agg(to_jsonb(a)::text,'|' order by id)) from public.mock_exam_attempts a),
 'answer_digest',(select md5(string_agg(to_jsonb(a)::text,'|' order by attempt_id,question_number)) from public.mock_exam_answers a),
 'snapshot_count',(select count(*) from public.mock_exam_result_snapshots),
 'actual_grade_count',(select count(*) from public.mock_exam_result_snapshots where actual_grade is not null),
 'policies',(select jsonb_agg(to_jsonb(p)) from pg_policies p where schemaname='public' and tablename in('mock_exam_attempts','mock_exam_answers')),
 'grants',(select jsonb_agg(to_jsonb(g)) from information_schema.column_privileges g where table_schema='public' and table_name in('mock_exam_attempts','mock_exam_answers'))
 ) receipt;
rollback;

begin read only;
do $$begin
 if exists(select 1 from pg_class where oid in('public.mock_grade_policies'::regclass,'public.mock_grade_derivations'::regclass,'public.mock_grade_policy_events'::regclass,'public.mock_grade_feature_control'::regclass) and not relrowsecurity) then raise exception 'RLS_DISABLED';end if;
 if exists(select 1 from information_schema.role_table_grants where table_schema='public' and table_name in('mock_grade_policies','mock_grade_derivations','mock_grade_policy_events','mock_grade_feature_control') and grantee in('anon','authenticated','service_role','PUBLIC')) then raise exception 'PRIVATE_TABLE_GRANT';end if;
 if has_function_privilege('authenticated','public.recalculate_mock_grade(uuid,text)','execute') or has_function_privilege('service_role','public.recalculate_mock_grade(uuid,text)','execute') then raise exception 'RECALCULATION_GRANT';end if;
 if exists(select 1 from public.mock_exam_scoring_availability v join public.answer_key_versions k on k.id=v.answer_key_version_id where k.scoring_version='mixed-v3-decimal') then raise exception 'LEGACY_V3_EXPOSURE';end if;
 if md5(pg_get_functiondef('public.fetch_own_mock_attempt(uuid)'::regprocedure))<>'4b1db3b67740bfc2eb5273b3ad1a4bed' then raise exception 'ORIGINAL_DETAIL_CHANGED';end if;
end$$;
select jsonb_build_object('flags',(select to_jsonb(c) from public.mock_grade_feature_control c),'policies',(select count(*) from public.mock_grade_policies),'derivations',(select count(*) from public.mock_grade_derivations),
 'attempt_count',(select count(*) from public.mock_exam_attempts),'attempt_digest',(select md5(string_agg(to_jsonb(a)::text,'|' order by id)) from public.mock_exam_attempts a),
 'answer_digest',(select md5(string_agg(to_jsonb(a)::text,'|' order by attempt_id,question_number)) from public.mock_exam_answers a),
 'actual_grade_count',(select count(*) from public.mock_exam_result_snapshots where actual_grade is not null)) receipt;
rollback;

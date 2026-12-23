-- READ ONLY. Compare existing-row digests to the immediate preflight in a quiet window.
begin read only;
do $$begin
 if md5(pg_get_functiondef(to_regprocedure('public.submit_mock_attempt(uuid,uuid,uuid,uuid,text,jsonb)'))) is distinct from 'da570fe7c3e9614226671287fc2a1e6d'
 or md5(pg_get_functiondef(to_regprocedure('public.fetch_own_mock_attempt(uuid)'))) is distinct from '4b1db3b67740bfc2eb5273b3ad1a4bed' then raise exception 'EXISTING_RPC_CHANGED';end if;
 if exists(select 1 from pg_class where oid in('public.mock_exam_result_snapshots'::regclass,'public.mock_grade_reference_bindings'::regclass) and not relrowsecurity) then raise exception 'RESULT_RLS_DISABLED';end if;
 if has_table_privilege('authenticated','public.mock_exam_result_snapshots','INSERT') or has_table_privilege('authenticated','public.mock_exam_result_snapshots','UPDATE')
 or has_function_privilege('anon','public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid)','EXECUTE')
 or has_function_privilege('service_role','public.capture_mock_result(uuid,text)','EXECUTE') then raise exception 'RESULT_PERMISSION_DRIFT';end if;
 if exists(select 1 from public.mock_exam_result_snapshots s join public.mock_exam_attempts a on a.id=s.attempt_id where (s.user_id,s.exam_subject_id,s.answer_key_version_id,s.raw_score,s.max_score,s.submitted_at) is distinct from (a.user_id,a.exam_subject_id,a.answer_key_version_id,a.raw_score,a.max_score,a.submitted_at)) then raise exception 'RESULT_SNAPSHOT_MISMATCH';end if;
end $$;
select jsonb_build_object('checked_at',now(),
 'bindings',(select count(*) from public.mock_grade_reference_bindings where is_current),
 'snapshots',(select count(*) from public.mock_exam_result_snapshots),
 'capture_enabled',(select tgenabled from pg_trigger where tgrelid='public.mock_exam_attempts'::regclass and tgname='mock_result_capture'),
 'attempts_digest',(select md5(coalesce(string_agg(to_jsonb(a)::text,E'\n' order by id),'')) from public.mock_exam_attempts a),
 'answers_digest',(select md5(coalesce(string_agg(to_jsonb(a)::text,E'\n' order by attempt_id,question_number),'')) from public.mock_exam_answers a),
 'rpc_acl',(select jsonb_agg(jsonb_build_object('name',proname,'acl',proacl::text,'security_definer',prosecdef,'config',proconfig)) from pg_proc where oid in('public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid)'::regprocedure,'public.own_mock_result_filters()'::regprocedure))) postflight;
rollback;

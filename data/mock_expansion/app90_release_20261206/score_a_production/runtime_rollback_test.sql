begin;
set local statement_timeout='20s';
do $$declare a uuid;b uuid;k uuid;begin
select id into strict a from auth.users where email='legendstudy1@legendstudy.com';
select id into strict b from auth.users where email='legendstudy2@legendstudy.com';
if not account_private.allowed(a) or not account_private.allowed(b) then raise exception 'QA_ACCOUNT_NOT_ALLOWED';end if;
select v.id into strict k from public.answer_key_versions v join public.exams e on e.content_item_id=v.content_item_id join public.exam_subjects s on s.id=v.exam_subject_id
where e.year=2026 and e.exam_month=6 and e.grade_level=3 and s.raw_subject_label='한국사' and v.status='published' and v.is_current and v.verification_status='READY' and v.scoring_version='mixed-v2' limit 1;
perform set_config('qa.owner_a',a::text,true);perform set_config('qa.owner_b',b::text,true);perform set_config('qa.key',k::text,true);perform set_config('qa.attempt',gen_random_uuid()::text,true);
perform set_config('request.jwt.claim.sub',a::text,true);
perform set_config('request.jwt.claims',jsonb_build_object('sub',a,'role','authenticated')::text,true);
end $$;
set local role authenticated;
do $$declare r jsonb;l jsonb;f jsonb;answers jsonb;aid uuid:=current_setting('qa.attempt')::uuid;begin
 f:=public.own_mock_result_filters();l:=public.list_own_mock_results();
 if jsonb_typeof(l)<>'array' or not(f ?& array['years','grade_levels','subjects']) then raise exception 'READ_CONTRACT';end if;
 select jsonb_agg(jsonb_build_object('question_number',i,'choice',null) order by i) into answers from generate_series(1,20)i;
 r:=public.submit_mock_attempt(aid,null,current_setting('qa.key')::uuid,null,'mixed-v2',answers);
 l:=public.list_own_mock_results(p_attempt_id=>aid);
 if jsonb_array_length(l)<>1 or (l->0->>'raw_score')::int<>0 or (l->0->>'max_score')::int<>50 or l->0->>'user_id' is not null then raise exception 'CAPTURE_OR_PRIVACY';end if;
 if public.fetch_own_mock_attempt(aid)->>'raw_score'<>l->0->>'raw_score' then raise exception 'DETAIL_MISMATCH';end if;
 perform public.submit_mock_attempt(aid,null,current_setting('qa.key')::uuid,null,'mixed-v2',answers);
 if jsonb_array_length(public.list_own_mock_results(p_attempt_id=>aid))<>1 then raise exception 'DUPLICATE_RETRY';end if;
 f:=public.own_mock_result_filters();
 if not(f->'years' @> '[2026]'::jsonb) or not(f->'grade_levels' @> '[3]'::jsonb) then raise exception 'FILTER_CONTENT';end if;
 if jsonb_array_length(public.list_own_mock_results(p_year=>2026,p_grade_level=>3,p_subject_id=>(l->0->>'subject_id')::uuid,p_attempt_id=>aid))<>1 then raise exception 'FILTER_MATCH';end if;
 if jsonb_array_length(public.list_own_mock_results(p_year=>2024,p_attempt_id=>aid))<>0 then raise exception 'FILTER_MISMATCH';end if;
 perform set_config('request.jwt.claim.sub',current_setting('qa.owner_b'),true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',current_setting('qa.owner_b'),'role','authenticated')::text,true);
 if public.list_own_mock_results(p_attempt_id=>aid)<>'[]'::jsonb then raise exception 'ACCOUNT_LEAK';end if;
 perform set_config('request.jwt.claim.sub','',true);perform set_config('request.jwt.claims','{}',true);
 begin perform public.list_own_mock_results();raise exception 'UNAUTH_ALLOWED';exception when insufficient_privilege then null;end;
end $$;
reset role;
select jsonb_build_object('result','PASS','scope','authenticated role with transaction-local test-account claims; not a real JWT or device test','checks',array['list/filter contract','new submit capture','raw score/max preservation','detail consistency','retry idempotency','filter metadata','combined filters','wrong filter empty','other-account isolation','missing-identity denied'],'persisted_test_rows',0,'cleanup','ROLLBACK') verification;
rollback;

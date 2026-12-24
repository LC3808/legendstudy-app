-- Disposable scoring fixture only. Inputs are synthetic Flutter test captures.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>''
    or exists(select from public.mock_exam_attempts) then raise exception 'empty local scoring fixture only';end if;
end$$;
set local qa.owner=:'a';
set local role authenticated;
set local request.jwt.claim.sub=:'a';
select jsonb_build_object('request_id',gen_random_uuid(),'exam_content_item_id',:'cid'::uuid,
 'input_method','self_reported','subjects',jsonb_build_array(x||jsonb_build_object('exam_subject_id',:'sid'::uuid))) payload
from jsonb_array_elements(:'manual'::jsonb)x where x->>'exam_subject_id'='e' \gset
select public.save_own_manual_scores(auth.uid(),:'payload');
select public.save_own_manual_scores(auth.uid(),:'payload');
do $$declare j jsonb:=public.list_own_manual_scores(auth.uid());begin
 assert jsonb_array_length(j)=1 and j#>>'{0,student_grade}'='3',j::text;
end$$;
-- A second real write occurs later. Transaction timestamps must not be tied.
commit;
begin;
set local qa.owner=:'a';
set local role authenticated;
set local request.jwt.claim.sub=:'a';
select gen_random_uuid() attempt,jsonb_agg(jsonb_build_object('question_number',x->'question_number','choice',x->'submitted_answer')
 order by (x->>'question_number')::int) answers from jsonb_array_elements(:'auto'::jsonb->'answers')x \gset
select public.submit_mock_attempt(:'attempt',null,:'kid',null,'mixed-v2',:'answers') result \gset
select set_config('test.result',:'result',true) is not null,set_config('test.client',:'auto',true) is not null;
select public.submit_mock_attempt(:'attempt',null,:'kid',null,'mixed-v2',:'answers')=:'result'::jsonb retry \gset
select set_config('test.retry',:'retry',true),set_config('test.attempt',:'attempt',true);
do $$declare r jsonb:=current_setting('test.result')::jsonb; client jsonb:=current_setting('test.client')::jsonb;
 aid uuid:=current_setting('test.attempt')::uuid; k text; j jsonb;begin
 assert current_setting('test.retry')::boolean and r=public.fetch_own_mock_attempt(aid);
 foreach k in array array['raw_score','max_score','correct_count','question_count','unanswered_count'] loop
   assert (client->k=r->k),k||left(r::text,250);
 end loop;
 j:=public.list_own_mock_results(p_attempt_id=>aid);
 assert jsonb_array_length(j)=1 and j#>>'{0,raw_score}'='2',left(j::text,350);
end$$;
set local qa.owner=:'b';
set local request.jwt.claim.sub=:'b';
do $$begin
 assert public.list_own_mock_results()='[]'::jsonb and public.list_own_manual_scores(auth.uid())='[]'::jsonb;
end$$;
reset role;
do $$begin
 assert (select count(*) from public.mock_exam_answers)=45;
 assert (select count(*) from public.mock_exam_attempts)=1 and (select count(*) from public.mock_exam_result_snapshots)=1;
end$$;
commit;

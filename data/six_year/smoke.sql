-- Existing QA account, authenticated role, all test writes rolled back.
begin;
set local statement_timeout='90s';
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='legendstudy1@legendstudy.com'),true);
create temp table qa on commit drop as
select distinct on(e.year,e.grade_level,k.paper_variant,k.max_score,p.evidence_tier)
 k.id,k.scoring_version,k.max_score,p.evidence_tier,
 (select jsonb_agg(jsonb_build_object('question_number',q.question_number,'choice',coalesce(q.accepted_answers[1],1)) order by q.question_number)
 from exam_questions q where q.answer_key_version_id=k.id) answers
from answer_key_versions k join exams e on e.content_item_id=k.content_item_id
left join mock_grade_policies p on p.answer_key_version_id=k.id and p.is_current
where k.source_name='EBSi 문항별 정답' and e.year between 2021 and 2023 and k.is_current;
create temp table manual_qa on commit drop as
select k.exam_subject_id,k.content_item_id from answer_key_versions k join exams e using(content_item_id)
where e.exam_type='csat' and e.year=2026 and k.paper_variant='기하 · 홀수형' and k.is_current;
grant select on qa,manual_qa to authenticated;
set local role authenticated;
do $$declare t record; a uuid; r jsonb; s jsonb; x jsonb;begin
 if auth.uid() is null or not exists(select from qa) then raise exception 'QA missing';end if;
 for t in select * from qa loop
  a:=gen_random_uuid();
  r:=public.submit_mock_attempt(a,null,t.id,null,t.scoring_version,t.answers);
  if (r->>'raw_score')::numeric is distinct from t.max_score or
  public.submit_mock_attempt(a,null,t.id,null,t.scoring_version,t.answers) is distinct from r
  or public.fetch_own_mock_attempt(a) is distinct from r then raise exception 'score or retry mismatch %',t.id;end if;
  s:=public.list_own_mock_results(p_attempt_id=>a)->0;
  if (s->>'raw_score')::numeric is distinct from t.max_score or
   (t.evidence_tier is not null and (s->>'grade_best')::int is distinct from 1)
  then raise exception 'history mismatch %',t.id;end if;
 end loop;
 perform public.own_mock_result_filters();
 select jsonb_build_object('request_id',gen_random_uuid(),'exam_content_item_id',content_item_id,
 'input_method','self_reported','subjects',jsonb_build_array(jsonb_build_object('exam_subject_id',exam_subject_id,
 'paper_variant','기하 · 짝수형','raw_score',78,'student_grade',4))) into strict x from manual_qa;
 perform public.save_own_manual_scores(auth.uid(),x);
 perform public.save_own_manual_scores(auth.uid(),x);
end$$;
reset role;
set constraints all immediate;
do $$begin if (select count(*) from manual_mock_scores where user_id=auth.uid() and paper_variant='기하 · 짝수형' and student_grade=4 and raw_score=78)<>1 then raise exception 'manual failed';end if;end$$;
select (select count(*)from qa) cases,(select count(*) from mock_exam_attempts) attempts,
(select count(*)from mock_exam_result_snapshots) snapshots,(select count(*) from manual_mock_scores) manual,
(select count(*) from mock_exam_scoring_availability_v3 where availability='scoring_available') all_available,
(select md5(prosrc) from pg_proc where oid='public.save_own_manual_scores(uuid,jsonb)'::regprocedure) rpc;
rollback;

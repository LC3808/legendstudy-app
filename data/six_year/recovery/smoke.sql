-- Existing QA account, authenticated role, all test writes rolled back.

set local statement_timeout='90s';
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='legendstudy1@legendstudy.com'),true);
create temp table qa on commit drop as
select
 k.id,k.scoring_version,k.max_score,p.evidence_tier,
 (select jsonb_agg(jsonb_build_object('question_number',q.question_number,'choice',coalesce(q.accepted_answers[1],1)) order by q.question_number)
 from exam_questions q where q.answer_key_version_id=k.id) answers
from answer_key_versions k join exams e on e.content_item_id=k.content_item_id
left join mock_grade_policies p on p.answer_key_version_id=k.id and p.is_current
where p.method_version='six-year-ties-v1' and k.is_current;
grant select on qa to authenticated;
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
end$$;reset role;select count(*) verified from qa;rollback;

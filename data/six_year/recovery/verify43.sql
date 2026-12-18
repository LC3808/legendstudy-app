-- Existing QA account, authenticated role, all test writes rolled back.
begin;
set local statement_timeout='90s';
select set_config('request.jwt.claim.sub',(select id::text from auth.users where email='legendstudy1@legendstudy.com'),true);
create temp table qa on commit drop as
select k.id,k.scoring_version,p.lower_bounds,p.upper_bounds,
 (select jsonb_agg(jsonb_build_object('question_number',q.question_number,
 'choice',case when q.question_number<=4 then coalesce(q.accepted_answers[1],1) end) order by q.question_number)
 from exam_questions q where q.answer_key_version_id=k.id) answers
from answer_key_versions k join mock_grade_policies p on p.answer_key_version_id=k.id
where k.is_current and p.is_current and p.status='published'
 and p.method_version in ('six-year-ties-v1','crux-n2509-raw-range-v1');
grant select on qa to authenticated;
set local role authenticated;
do $$declare t record; a uuid; r jsonb; s jsonb; score numeric;begin
 if auth.uid() is null or (select count(distinct id) from qa)<>43 then raise exception 'Missing cases';end if;
 for t in select * from qa loop
  a:=gen_random_uuid();
  r:=public.submit_mock_attempt(a,null,t.id,null,t.scoring_version,t.answers);
  score:=(r->>'raw_score')::numeric;
  s:=public.list_own_mock_results(p_attempt_id=>a)->0;
  if score is null or score is distinct from (s->>'raw_score')::numeric
   or s->>'grade_kind' is distinct from 'estimated'
   or (s->>'grade_best')::int is distinct from (select 1+count(*) from unnest(t.lower_bounds) b where b>score)
   or (s->>'grade_worst')::int is distinct from (select 1+count(*) from unnest(t.upper_bounds) b where b>score)
  then raise exception 'history mismatch % score % grade % % %',t.id,score,s->>'grade_kind',s->>'grade_best',s->>'grade_worst';end if;
 end loop;
end$$;
reset role;
set constraints all immediate;
select count(*) verified from qa;
rollback;

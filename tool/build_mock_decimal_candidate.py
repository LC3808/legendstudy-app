"""Prepare v3 exact-decimal compatibility patch from the existing deployed v2 contract."""
from pathlib import Path
import re
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/grade_policy_20261206'
source=(R/'supabase/migrations/20261111041154_task03c_verified_mixed_scoring_engine.sql').read_text()
def fn(name):
 m=re.search(r'create (?:or replace )?function public\.'+name+r'\(.*?\$\$;',source,re.S|re.I)
 assert m,name
 return re.sub(r'^create function','create or replace function',m[0],flags=re.I)
pub=fn('scoring_publication_guard').replace('total integer;','total numeric;').replace("new.scoring_version='mixed-v2'", "new.scoring_version in('mixed-v2','mixed-v3-decimal')")
pub=pub.replace("questions:=public.scoring_key_questions(new.id);", """if new.scoring_version<>'mixed-v3-decimal' and exists(select 1 from public.exam_questions where answer_key_version_id=new.id and points<>trunc(points)) then raise exception 'DECIMAL_REQUIRES_V3' using errcode='23514';end if;
      questions:=public.scoring_key_questions(new.id);""")
consistency=fn('scoring_attempt_consistency').replace("(result->>'raw_score')::integer", "(result->>'raw_score')::numeric")
submit=fn('submit_mock_attempt').replace("('mcq5-v1','mixed-v2')", "('mcq5-v1','mixed-v2','mixed-v3-decimal')")
submit=submit.replace("prior.scoring_version='mixed-v2'", "prior.scoring_version in('mixed-v2','mixed-v3-decimal')").replace("k.scoring_version='mixed-v2'", "k.scoring_version in('mixed-v2','mixed-v3-decimal')").replace("(result->>'raw_score')::integer", "(result->>'raw_score')::numeric")
submit=submit.replace("-- New submissions require", "if p_scoring_version='mixed-v3-decimal' and not (select decimal_enabled from public.mock_grade_feature_control where singleton) then raise exception 'DECIMAL_SCORING_DISABLED' using errcode='55000';end if;\n    -- New submissions require")
assert 'account_private.lock_subject' in submit and 'account_private.allowed' in submit
view=re.search(r'create or replace view public.mock_exam_scoring_availability .*?;',source,re.S|re.I)[0]
legacy=view.replace("k.status='published'", "k.status='published' and k.scoring_version in('mcq5-v1','mixed-v2')")
newview=view.replace('public.mock_exam_scoring_availability ', 'public.mock_exam_scoring_availability_v3 ').replace("k.scoring_version='mixed-v2'", "k.scoring_version in('mixed-v2','mixed-v3-decimal')")
sql="""-- Candidate only: no publication. Existing integer v1/v2 JSON and contracts remain compatible.
begin;
set local lock_timeout='5s';
set local statement_timeout='60s';
alter table public.exam_questions alter column points type numeric using points::numeric;
alter table public.exam_questions drop constraint exam_questions_points_check;
alter table public.exam_questions add constraint exam_questions_points_check check(points>0 and points<=100 and scale(points)<=3);
alter table public.mock_exam_answers drop column awarded_points;
alter table public.mock_exam_answers alter column points_snapshot type numeric using points_snapshot::numeric;
alter table public.mock_exam_answers drop constraint mock_exam_answers_points_snapshot_check;
alter table public.mock_exam_answers add constraint mock_exam_answers_points_snapshot_check check(points_snapshot>0 and points_snapshot<=100 and scale(points_snapshot)<=3);
alter table public.mock_exam_answers add column awarded_points numeric generated always as
 (case when all_credit_snapshot or coalesce(submitted_answer=any(accepted_answers_snapshot),submitted_answer=correct_answer_snapshot,false) then points_snapshot else 0 end) stored;
grant select(awarded_points) on public.mock_exam_answers to authenticated;
alter table public.mock_exam_attempts alter column raw_score type numeric using raw_score::numeric;
alter table public.mock_exam_attempts add constraint mock_exam_attempts_score_precision check(scale(raw_score)<=3);
alter table public.mock_exam_result_snapshots alter column raw_score type numeric using raw_score::numeric;
alter table public.mock_exam_result_snapshots add constraint mock_result_score_precision check(scale(raw_score)<=3);
alter table public.answer_key_versions drop constraint answer_key_versions_scoring_version_check;
alter table public.answer_key_versions add constraint answer_key_versions_scoring_version_check check(scoring_version in('mcq5-v1','mixed-v2','mixed-v3-decimal'));
alter table public.mock_exam_attempts drop constraint mock_exam_attempts_scoring_version_check;
alter table public.mock_exam_attempts add constraint mock_exam_attempts_scoring_version_check check(scoring_version in('mcq5-v1','mixed-v2','mixed-v3-decimal'));
alter table public.mock_exam_attempts drop constraint mock_exam_attempts_counts;
alter table public.mock_exam_attempts add constraint mock_exam_attempts_counts check(correct_count<=question_count and unanswered_count<=question_count and(scoring_version in('mixed-v2','mixed-v3-decimal') or correct_count+unanswered_count<=question_count));

-- Reuses v2 answer/type/multiple-answer/all-credit validation with unit weights.
-- Only the weighted sum is decimal; PostgreSQL numeric performs exact base-10 arithmetic.
create function public.scoring_mixed_v3_decimal(p_questions jsonb,p_answers jsonb,p_cutoffs smallint[],p_certainty text)
returns jsonb language plpgsql immutable security invoker set search_path='' as $$
declare q jsonb;unit_questions jsonb:='[]';result jsonb;pts numeric;raw numeric:=0;maximum numeric:=0;i int:=0;grade int;
begin
 if jsonb_typeof(p_questions) is distinct from 'array' then raise exception 'INVALID_ENGINE_INPUT' using errcode='22023';end if;
 for q in select value from jsonb_array_elements(p_questions) loop
  if jsonb_typeof(q->'points') is distinct from 'number' or q->>'points' !~ '^[0-9]+(\\.[0-9]{1,3})?$' then raise exception 'INVALID_DECIMAL_POINTS' using errcode='22023';end if;
  pts:=(q->>'points')::numeric;
  if pts<=0 or pts>100 or scale(pts)>3 then raise exception 'INVALID_DECIMAL_POINTS' using errcode='22023';end if;
  unit_questions:=unit_questions||jsonb_build_array(jsonb_set(q,'{points}','1'::jsonb));
 end loop;
 result:=public.scoring_mixed_v2(unit_questions,p_answers,null,'unavailable');
 for q in select value from jsonb_array_elements(p_questions) loop
  i:=i+1;pts:=(q->>'points')::numeric;maximum:=maximum+pts;
  if (q->>'all_credit')::boolean or exists(select 1 from jsonb_array_elements(q->'accepted_answers') ans where ans=p_answers->(i-1)) then raw:=raw+pts;end if;
 end loop;
 if maximum>1000 or maximum<>trunc(maximum) then raise exception 'UNSUPPORTED_MAXIMUM' using errcode='22023';end if;
 if p_cutoffs is null then
  if p_certainty is distinct from 'unavailable' then raise exception 'INVALID_GRADE_INPUT' using errcode='22023';end if;
 else
  if not public.scoring_cutoffs_valid(p_cutoffs,maximum::int) or p_certainty is null or p_certainty not in('confirmed','estimated') then raise exception 'INVALID_GRADE_INPUT' using errcode='22023';end if;
  for i in 1..9 loop if raw>=p_cutoffs[i] then grade:=i;exit;end if;end loop;
 end if;
 return result||jsonb_build_object('raw_score',trim_scale(raw),'max_score',maximum::int,'grade',grade,'grade_status',p_certainty);
end $$;
revoke all on function public.scoring_mixed_v3_decimal(jsonb,jsonb,smallint[],text) from public,anon,authenticated,service_role;
create or replace function public.scoring_dispatch(engine text,q jsonb,a jsonb,c smallint[],certainty text) returns jsonb language plpgsql immutable security invoker set search_path='' as $$
begin
 if engine='mcq5-v1' then return public.scoring_mcq5(q,a,c,certainty);
 elsif engine='mixed-v2' then return public.scoring_mixed_v2(q,a,c,certainty);
 elsif engine='mixed-v3-decimal' then return public.scoring_mixed_v3_decimal(q,a,c,certainty);
 else raise exception 'INVALID_ENGINE' using errcode='22023';end if;
end $$;
"""+'\n'.join([pub,consistency,submit,legacy,newview])+"""
revoke all on public.mock_exam_scoring_availability_v3 from public,anon,authenticated,service_role;
grant select on public.mock_exam_scoring_availability_v3 to anon,authenticated;
commit;
"""
O.mkdir(parents=True,exist_ok=True);(O/'02_decimal_scoring.sql').write_text(sql);print('Prepared exact decimal v3 candidate; no DB connection')

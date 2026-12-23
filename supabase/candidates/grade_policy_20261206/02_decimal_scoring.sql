-- Candidate only: no publication. Existing integer v1/v2 JSON and contracts remain compatible.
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
  if jsonb_typeof(q->'points') is distinct from 'number' or q->>'points' !~ '^[0-9]+(\.[0-9]{1,3})?$' then raise exception 'INVALID_DECIMAL_POINTS' using errcode='22023';end if;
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
create or replace function public.scoring_publication_guard()
returns trigger language plpgsql volatile security definer set search_path = ''
as $$
declare n integer; max_n integer; total numeric; questions jsonb;
begin
  if TG_OP='DELETE' then
    if old.published_at is not null then raise exception 'PUBLISHED_IMMUTABLE' using errcode='23514'; end if;
    return old;
  end if;
  if TG_OP='INSERT' then
    if new.status <> 'draft' or new.published_at is not null or new.is_current
       or new.content_digest is not null then
      raise exception 'DRAFT_REQUIRED' using errcode='23514'; end if;
    return new;
  end if;
  if old.published_at is not null then
    if (to_jsonb(new)-array['status','is_current']) is distinct from
       (to_jsonb(old)-array['status','is_current']) or new.status='draft' then
      raise exception 'PUBLISHED_IMMUTABLE' using errcode='23514'; end if;
    return new;
  end if;
  if new.status='withdrawn' then raise exception 'PUBLISH_FIRST' using errcode='23514'; end if;
  if new.status='published' then
    if new.verified_at is null or new.verified_at > statement_timestamp() then
      raise exception 'VERIFICATION_REQUIRED' using errcode='23514'; end if;
    perform 1 from public.exam_subjects es join public.content_items c on c.id=es.content_item_id
      where es.id=new.exam_subject_id and es.content_item_id=new.content_item_id
        and es.is_active and c.is_active for share of es,c;
    if not found then raise exception 'INACTIVE_EXAM' using errcode='23514'; end if;
    if TG_TABLE_NAME='answer_key_versions' then
      select count(*),max(question_number),sum(points),
        jsonb_agg(jsonb_build_array(question_number,correct_answer,points) order by question_number)
        into n,max_n,total,questions from public.exam_questions where answer_key_version_id=new.id;
      if exists(select 1 from public.exam_questions where answer_key_version_id=new.id and
 ((new.scoring_version='mcq5-v1' and accepted_answers is not null) or(new.scoring_version in('mixed-v2','mixed-v3-decimal') and accepted_answers is null)))
 or new.verification_status<>'READY' then raise exception 'KEY_NOT_READY' using errcode='23514';end if;
      if new.scoring_version is distinct from old.scoring_version then
        raise exception 'ENGINE_CHANGE_REQUIRES_DRAFT_UPDATE' using errcode='23514'; end if;
      if new.scoring_version<>'mixed-v3-decimal' and exists(select 1 from public.exam_questions where answer_key_version_id=new.id and points<>trunc(points)) then raise exception 'DECIMAL_REQUIRES_V3' using errcode='23514';end if;
      questions:=public.scoring_key_questions(new.id);
      if n <> new.question_count or max_n is distinct from n or total is distinct from new.max_score then
        raise exception 'INCOMPLETE_KEY' using errcode='23514'; end if;
    else questions := to_jsonb(new.minimum_scores); end if;
    new.published_at := statement_timestamp();
    -- SHA256 in pg_catalog; no extension dependency. Digest describes database JSONB serialization.
    new.content_digest := encode(sha256(convert_to(jsonb_build_object(
      'header',to_jsonb(new)-array['content_digest','status','is_current','draft_revision','created_at','published_at'],
      'data',questions)::text,'UTF8')),'hex');
  end if;
  return new;
end;
$$;
create or replace function public.scoring_attempt_consistency()
returns trigger language plpgsql volatile security definer set search_path = ''
as $$
declare a public.mock_exam_attempts; k public.answer_key_versions; g public.grade_cutoff_versions;
  target_id uuid; questions jsonb; answers jsonb; result jsonb; n integer;
begin
  if TG_TABLE_NAME='mock_exam_attempts' then target_id := new.id;
  else target_id := new.attempt_id; end if;
  select * into a from public.mock_exam_attempts where id=target_id;
  if not found then return null; end if;
  select * into k from public.answer_key_versions where id=a.answer_key_version_id;
  select count(*),jsonb_agg(jsonb_build_array(q.question_number,q.correct_answer,q.points) order by q.question_number),
    jsonb_agg(to_jsonb(v.submitted_answer) order by q.question_number)
    into n,questions,answers from public.exam_questions q
    join public.mock_exam_answers v on v.answer_key_version_id=q.answer_key_version_id
      and v.question_number=q.question_number and v.attempt_id=a.id
    where q.answer_key_version_id=k.id
      and v.correct_answer_snapshot is not distinct from case when k.scoring_version='mcq5-v1' then q.correct_answer when cardinality(q.accepted_answers)=1 then q.accepted_answers[1] else null end and v.points_snapshot=q.points
      and v.answer_type=q.answer_type and v.accepted_answers_snapshot is not distinct from q.accepted_answers and v.all_credit_snapshot=q.all_credit and v.question_id is not distinct from q.question_id
      and v.unit is not distinct from q.unit and v.domain is not distinct from q.domain and v.item_type is not distinct from q.item_type;
  questions:=public.scoring_key_questions(k.id);
  if a.scoring_version<>k.scoring_version then raise exception 'ENGINE_MISMATCH' using errcode='23514';end if;
  if n <> k.question_count then raise exception 'INCONSISTENT_ATTEMPT' using errcode='23514'; end if;
  if a.grade_cutoff_version_id is not null then select * into g from public.grade_cutoff_versions where id=a.grade_cutoff_version_id; end if;
  result := public.scoring_dispatch(k.scoring_version,questions,answers,g.minimum_scores,coalesce(g.certainty,'unavailable'));
  if a.request_payload->'answers' is distinct from answers
    or a.request_payload->>'key' is distinct from a.answer_key_version_id::text
    or a.request_payload->>'cutoff' is distinct from a.grade_cutoff_version_id::text
    or a.request_payload->>'engine' is distinct from a.scoring_version then
    raise exception 'INCONSISTENT_REQUEST' using errcode='23514'; end if;
  if a.raw_score <> (result->>'raw_score')::numeric or a.max_score <> (result->>'max_score')::integer
    or a.correct_count <> (result->>'correct_count')::integer or a.question_count <> n
    or a.unanswered_count <> (result->>'unanswered_count')::integer
    or a.grade is distinct from (result->>'grade')::smallint
    or a.grade_status <> result->>'grade_status' then
    raise exception 'INCONSISTENT_ATTEMPT' using errcode='23514'; end if;
  return null;
end;
$$;
create or replace function public.submit_mock_attempt(p_attempt_id uuid, p_study_session_id uuid,
  p_answer_key_version_id uuid, p_grade_cutoff_version_id uuid, p_scoring_version text, p_answers jsonb)
returns jsonb language plpgsql volatile security definer set search_path = ''
as $$
declare owner_id uuid := auth.uid(); k public.answer_key_versions; g public.grade_cutoff_versions;
  prior public.mock_exam_attempts; normalized jsonb; request jsonb; questions jsonb; result jsonb;
begin
  perform account_private.lock_subject(owner_id); if not account_private.allowed(owner_id) then raise exception 'LOGIN_REQUIRED' using errcode='42501'; end if;
  if p_attempt_id is null or p_answer_key_version_id is null or (p_scoring_version is null or p_scoring_version not in ('mcq5-v1','mixed-v2','mixed-v3-decimal')) then
    raise exception 'INVALID_REQUEST' using errcode='22023'; end if;
  -- UUID-scoped lock makes identical concurrent retry atomic; collision only serializes.
  perform pg_advisory_xact_lock(hashtextextended(p_attempt_id::text,0));
  select * into prior from public.mock_exam_attempts where id=p_attempt_id;
  if found then
    if prior.user_id <> owner_id then raise exception 'ATTEMPT_CONFLICT' using errcode='23505'; end if;
    normalized := case when prior.scoring_version in('mixed-v2','mixed-v3-decimal') then public.scoring_normalize_answers_v2(p_answers,prior.question_count) else public.scoring_normalize_answers(p_answers,prior.question_count) end;
  else
    if p_scoring_version='mixed-v3-decimal' and not (select decimal_enabled from public.mock_grade_feature_control where singleton) then raise exception 'DECIMAL_SCORING_DISABLED' using errcode='55000';end if;
    -- New submissions require the current published key; the lock serializes demotion.
    select * into k from public.answer_key_versions
      where id=p_answer_key_version_id and status='published' and is_current for share;
    if not found then raise exception 'KEY_UNAVAILABLE' using errcode='23514'; end if;
    if k.scoring_version<>p_scoring_version or(k.scoring_version in('mixed-v2','mixed-v3-decimal') and k.verification_status<>'READY') then raise exception 'KEY_NOT_READY' using errcode='23514';end if;
    normalized := case when k.scoring_version in('mixed-v2','mixed-v3-decimal') then public.scoring_normalize_answers_v2(p_answers,k.question_count) else public.scoring_normalize_answers(p_answers,k.question_count) end;
  end if;
  request := jsonb_build_object('study_session_id',p_study_session_id,'key',p_answer_key_version_id,
    'cutoff',p_grade_cutoff_version_id,'engine',p_scoring_version,'answers',normalized);
  -- Existing identical retries keep their original key/cutoff, even after a current switch.
  if prior.id is not null then
    if prior.request_payload <> request then raise exception 'ATTEMPT_CONFLICT' using errcode='23505'; end if;
    return public.fetch_own_mock_attempt(prior.id);
  end if;
  if p_grade_cutoff_version_id is not null then
    select * into g from public.grade_cutoff_versions where id=p_grade_cutoff_version_id and status='published' and is_current
      and exam_subject_id=k.exam_subject_id and paper_variant=k.paper_variant and max_score=k.max_score for share;
    if not found then raise exception 'CUTOFF_UNAVAILABLE' using errcode='23514'; end if;
  end if;
  select jsonb_agg(jsonb_build_array(question_number,correct_answer,points) order by question_number)
    into questions from public.exam_questions where answer_key_version_id=k.id;
  questions:=public.scoring_key_questions(k.id);
  result := public.scoring_dispatch(k.scoring_version,questions,normalized,g.minimum_scores,coalesce(g.certainty,'unavailable'));
  insert into public.mock_exam_attempts(id,user_id,study_session_id,exam_subject_id,paper_variant,
    answer_key_version_id,grade_cutoff_version_id,scoring_version,raw_score,max_score,
    question_count,correct_count,unanswered_count,grade,grade_status,request_payload)
  values(p_attempt_id,owner_id,p_study_session_id,k.exam_subject_id,k.paper_variant,k.id,g.id,p_scoring_version,
    (result->>'raw_score')::numeric,(result->>'max_score')::integer,k.question_count,
    (result->>'correct_count')::smallint,(result->>'unanswered_count')::smallint,
    (result->>'grade')::smallint,result->>'grade_status',request);
  insert into public.mock_exam_answers(attempt_id,question_number,answer_key_version_id,
    submitted_answer,correct_answer_snapshot,points_snapshot,answer_type,accepted_answers_snapshot,all_credit_snapshot,question_id,unit,domain,item_type)
  select p_attempt_id,question_number,k.id,(normalized->>(question_number-1))::smallint,case when k.scoring_version='mcq5-v1' then correct_answer when cardinality(accepted_answers)=1 then accepted_answers[1] else null end,points,answer_type,accepted_answers,all_credit,question_id,unit,domain,item_type
    from public.exam_questions where answer_key_version_id=k.id;
  return public.fetch_own_mock_attempt(p_attempt_id);
end;
$$;
create or replace view public.mock_exam_scoring_availability with (security_invoker=true) as
select es.id as exam_subject_id, k.paper_variant, k.id as answer_key_version_id,
  k.version as answer_key_version, k.content_digest, k.question_count, k.max_score,
  case when k.id is null or(k.scoring_version='mixed-v2' and k.verification_status<>'READY') then 'timer_only' else 'scoring_available' end as availability,
  g.id as grade_cutoff_version_id, g.version as grade_cutoff_version,
  coalesce(g.certainty,'unavailable') as grade_status, coalesce(k.scoring_version,'mcq5-v1') as scoring_version, case when k.id is null then 'NOT_READY' when k.scoring_version='mcq5-v1' then 'READY' else k.verification_status end as verification_status
from public.exam_subjects es
left join public.answer_key_versions k on k.exam_subject_id=es.id and k.is_current and k.status='published' and k.scoring_version in('mcq5-v1','mixed-v2')
left join public.grade_cutoff_versions g on g.exam_subject_id=k.exam_subject_id
  and g.paper_variant=k.paper_variant and g.max_score=k.max_score and g.is_current and g.status='published';
create or replace view public.mock_exam_scoring_availability_v3 with (security_invoker=true) as
select es.id as exam_subject_id, k.paper_variant, k.id as answer_key_version_id,
  k.version as answer_key_version, k.content_digest, k.question_count, k.max_score,
  case when k.id is null or(k.scoring_version in('mixed-v2','mixed-v3-decimal') and k.verification_status<>'READY') then 'timer_only' else 'scoring_available' end as availability,
  g.id as grade_cutoff_version_id, g.version as grade_cutoff_version,
  coalesce(g.certainty,'unavailable') as grade_status, coalesce(k.scoring_version,'mcq5-v1') as scoring_version, case when k.id is null then 'NOT_READY' when k.scoring_version='mcq5-v1' then 'READY' else k.verification_status end as verification_status
from public.exam_subjects es
left join public.answer_key_versions k on k.exam_subject_id=es.id and k.is_current and k.status='published'
left join public.grade_cutoff_versions g on g.exam_subject_id=k.exam_subject_id
  and g.paper_variant=k.paper_variant and g.max_score=k.max_score and g.is_current and g.status='published';
revoke all on public.mock_exam_scoring_availability_v3 from public,anon,authenticated,service_role;
grant select on public.mock_exam_scoring_availability_v3 to anon,authenticated;
commit;

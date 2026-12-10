-- Read-only aggregate; no user answer text leaves the database.
with answers as (
 select a.*,t.user_id,t.submitted_at from public.mock_exam_answers a join public.mock_exam_attempts t on t.id=a.attempt_id
), validation as (
 select t.id, count(a.attempt_id) answer_count,t.question_count,t.correct_count,t.unanswered_count,t.raw_score,t.max_score,
 count(*) filter(where a.is_correct) cc,count(*) filter(where a.submitted_answer is null) uc,
 sum(a.awarded_points) score,sum(a.points_snapshot) maxpoints,
 count(*) filter(where a.answer_key_version_id<>t.answer_key_version_id or a.points_snapshot is null or a.is_correct is null) bad
 from public.mock_exam_attempts t left join public.mock_exam_answers a on a.attempt_id=t.id
 group by t.id
)
select now() as observed_at,
 (select count(*) from public.mock_exam_attempts) attempts,
 (select count(distinct user_id) from public.mock_exam_attempts) owners,
 (select count(*) from answers) answer_rows,
 (select count(*) from validation where answer_count=question_count and bad=0 and cc=correct_count and uc=unanswered_count and score=raw_score and maxpoints=max_score) complete_attempts,
 (select count(*) from answers where not is_correct and submitted_answer is not null) answered_wrong_occurrences,
 (select count(*) from answers where not is_correct and submitted_answer is null) unanswered_wrong_occurrences,
 (select count(distinct (user_id,answer_key_version_id,question_number)) from answers where not is_correct) unique_wrong_revision_items,
 (select count(distinct (user_id,question_id)) from answers where not is_correct) unique_wrong_question_ids,
 (select count(*) from answers where not is_correct and (question_id is null or accepted_answers_snapshot is null)) missing_wrong_evidence,
 (select count(*) from public.mock_exam_attempts t where not exists(select 1 from public.mock_exam_result_snapshots s where s.attempt_id=t.id)) missing_metadata_snapshots,
 (select encode(sha256(convert_to(coalesce(string_agg(to_jsonb(t)::text,E'\n' order by t.id),''),'UTF8')),'hex') from public.mock_exam_attempts t) attempts_sha256,
 (select encode(sha256(convert_to(coalesce(string_agg(to_jsonb(a)::text,E'\n' order by a.attempt_id,a.question_number),''),'UTF8')),'hex') from public.mock_exam_answers a) answers_sha256,
 (select encode(sha256(convert_to(coalesce(string_agg(to_jsonb(s)::text,E'\n' order by s.attempt_id),''),'UTF8')),'hex') from public.mock_exam_result_snapshots s) snapshots_sha256,
 to_regclass('public.wrong_note_review_events') as candidate_installed;

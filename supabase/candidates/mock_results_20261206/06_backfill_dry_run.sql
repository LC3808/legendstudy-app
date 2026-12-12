-- READ ONLY. Aggregate only; does not create historical grades or change attempts.
begin read only;
select jsonb_build_object(
 'source_attempts',count(*),'users',count(distinct a.user_id),
 'already_linked',count(*) filter(where s.attempt_id is not null),
 'eligible_missing',count(*) filter(where s.attempt_id is null and account_private.allowed(a.user_id)),
 'blocked_account_missing',count(*) filter(where s.attempt_id is null and not account_private.allowed(a.user_id)),
 'original_grade_present',count(*) filter(where a.grade is not null),
 'same_exam_binding_available',count(*) filter(where b.answer_key_version_id is not null),
 'missing_grade_still_raw_score',count(*) filter(where a.grade is null and b.answer_key_version_id is null),
 'oldest_submission',min(a.submitted_at),'latest_submission',max(a.submitted_at)) dry_run
from public.mock_exam_attempts a left join public.mock_exam_result_snapshots s on s.attempt_id=a.id
left join public.mock_grade_reference_bindings b on b.answer_key_version_id=a.answer_key_version_id and b.is_current;
rollback;

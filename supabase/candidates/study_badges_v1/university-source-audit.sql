-- Read-only source evidence. NOT eligibility, dry-run grants, activation or migration.
-- No user IDs, answers, result JSON or credentials are returned.
select r.state,count(*) records,
 count(*) filter(where a.user_id is not null and a.id<>a.user_id) distinct_account_user_ids,
 count(*) filter(where r.completed_at is not null and r.result is not null and a.user_id is not null and e.university_id is not null) identity_time_result_present
from essay_exam_private.runs r join public.credit_accounts a on a.id=r.account_id
join public.essay_exams e on e.id=r.exam_id group by r.state;
select r.state,count(*) records,
 count(*) filter(where r.completed_at is not null and r.student_id is not null and e.university_id is not null) identity_time_present
from math_private.session_runs r join public.essay_exams e on e.id=r.exam_id group by r.state;
select v.status,count(*) records,
 count(*) filter(where v.completed_at is not null and v.invalidated_at is null and s.user_id is not null and e.university_id is not null) identity_time_present
from public.essay_evaluations v
join public.essay_practice_sessions s on s.id=v.session_id and s.question_id=v.question_id
join public.essay_questions q on q.id=v.question_id
join public.essay_exams e on e.id=q.essay_exam_id group by v.status;
-- Eligibility additionally requires explicit QA exclusion, current result validity,
-- trusted completion lineage, source deduplication, active account and approved policy.
-- Separate archive sources require proven identities. Do not guess from names/email.

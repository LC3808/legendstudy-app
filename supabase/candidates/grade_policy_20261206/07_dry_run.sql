-- Read-only preview, never appends derivations or overwrites original scores.
begin read only;
select preview->>'evidence_tier' evidence_tier,preview->>'grade_kind' grade_kind,count(*) attempts
from(select public.preview_mock_grade(attempt_id) preview from public.mock_exam_result_snapshots) q
 group by 1,2 order by 1,2;
select count(*) unsnapshotted_attempts from public.mock_exam_attempts a where not exists(select 1 from public.mock_exam_result_snapshots s where s.attempt_id=a.id);
rollback;

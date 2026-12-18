select count(*) policies,count(*) filter(where v.availability='scoring_available') scoring,
count(*) filter(where p.lower_bounds=p.upper_bounds and p.evidence_tier='C' and p.status='published') valid,
(select count(*)from mock_exam_attempts) attempts,(select count(*) from mock_exam_answers) answers,
(select count(*) from mock_exam_result_snapshots) snapshots
from mock_grade_policies p join mock_exam_scoring_availability_v3 v on v.answer_key_version_id=p.answer_key_version_id
where p.method_version='six-year-ties-v1' and p.is_current;

-- Read-only. Even papers remain in the historical record.
select e.year,e.grade_level,count(distinct e.content_item_id) exams,count(*) keys,
 count(*) filter(where v.paper_variant not like '%짝수형') automatic,
 count(*) filter(where p.evidence_tier='A') fixed,
 count(*) filter(where p.evidence_tier='C') estimated
from public.mock_exam_scoring_availability_v3 v
join public.exam_subjects s on s.id=v.exam_subject_id
join public.exams e on e.content_item_id=s.content_item_id
left join public.mock_grade_policies p on p.answer_key_version_id=v.answer_key_version_id and p.is_current
where v.availability='scoring_available' and e.year between 2015 and 2020
group by 1,2 order by 1,2;

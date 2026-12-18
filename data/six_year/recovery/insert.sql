-- Render with generate.py. Re-use the existing engine and immutable answer keys.
begin;
set local lock_timeout='4s';
set local statement_timeout='60s';
create temporary table exact_gaps on commit drop as
select * from jsonb_to_recordset('PAYLOAD'::jsonb) as
 r(k uuid,sid uuid,eid uuid,variant text,y int,g int,m int,bounds numeric[],source jsonb);
do $$begin
 if exists(select from mock_grade_policies p join exact_gaps c on p.answer_key_version_id=c.k where p.is_current)
 or exists(select from mock_grade_reference_bindings p join exact_gaps c on p.answer_key_version_id=c.k where p.is_current)
 then raise exception 'Grade policy already exists';end if;
end$$;
insert into mock_grade_policies(id,answer_key_version_id,version,evidence_tier,grade_count,lower_bounds,upper_bounds,
 method_version,source,scope,verified_at,status,is_current)
select md5('six-year-ties-v1/'||k.id)::uuid,k.id,1,'C',9,c.bounds,c.bounds,'six-year-ties-v1',
 c.source,
 jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,
 'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,
 'paper_variant',k.paper_variant,'max_score',k.max_score),now(),'published',true
from exact_gaps c join answer_key_versions k on k.id=c.k and k.exam_subject_id=c.sid and k.content_item_id=c.eid
join exam_subjects s on s.id=k.exam_subject_id and s.content_item_id=c.eid
join exams e on e.content_item_id=c.eid and e.year=c.y and e.grade_level=c.g and e.exam_month=c.m
join mock_exam_scoring_availability_v3 v on v.answer_key_version_id=c.k and v.availability='scoring_available'
where k.paper_variant=c.variant and k.is_current and k.max_score=50 and k.paper_variant not like '%짝수형%';
do $$begin
 if (select count(*) from exact_gaps c join mock_grade_policies p on p.answer_key_version_id=c.k
 and p.is_current and p.lower_bounds=c.bounds and p.upper_bounds=c.bounds and p.source=c.source)<>40
 then raise exception 'Expected 40 verified new policies';end if;
end$$;
select count(*) as verified_policies from mock_grade_policies where method_version='six-year-ties-v1' and is_current;
-- Withdrawal keeps original scoring and historical student results.
-- update mock_grade_policies set is_current=false,status='withdrawn' where method_version='six-year-ties-v1' and is_current;

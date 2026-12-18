-- Crux N2509 table III-2 (2026 academic year), checked against IV-3..5.
-- Bounds are the minimum raw score inside the grade and one above the
-- highest raw score of the next grade. No standard scores used as raw.
begin;
set local lock_timeout='4s';
create temporary table math_gap on commit drop as
select id::uuid k,variant,lo,array(select v+1 from unnest(next_max) v) hi
from (values
 ('183fc5c3-0b07-5619-bcd9-c242a7a46a1f','기하 · 공통',array[88,80,71,58,37,18,10,8],array[89,82,74,61,41,21,11,8]),
 ('20192dab-9a12-5c52-b4b3-30fa801c9d69','미적분 · 공통',array[88,79,71,58,37,17,8,5],array[87,79,71,57,37,16,7,4]),
 ('f2b8b726-9d20-5818-bc3c-2ddd08f3437a','확률과 통계 · 공통',array[92,83,75,62,41,21,13,10],array[91,84,76,63,43,22,13,10])
) t(id,variant,lo,next_max);
do $$begin
 if exists(select from mock_grade_policies where answer_key_version_id in(select k from math_gap) and is_current)
 or exists(select from mock_grade_reference_bindings where answer_key_version_id in(select k from math_gap) and is_current)
 then raise exception 'Existing grade';end if;
end$$;
insert into mock_grade_policies(id,answer_key_version_id,version,evidence_tier,grade_count,lower_bounds,upper_bounds,
 method_version,source,scope,verified_at,status,is_current)
select md5('crux-n2509/'||k.id)::uuid,k.id,1,'C',9,c.lo,c.hi,'crux-n2509-raw-range-v1',
 jsonb_build_object('name','크럭스 컨설팅 2026학년도 9월 수학 예상 원점수 범위','score_kind','raw_estimate',
 'url','https://s3.orbi.kr/data/file/united2/12f342bb81424aafa086a1737214b2e2.png',
 'post_url','https://orbi.kr/00074869045','sha256','9b7d6a4e8f6d85378327f18865e3af0bfca55763e2095a2ecca0c0c5bd415944',
 'table','III-2','verified_on','2026-12-18','elective',c.variant),
 jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,
 'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,
 'paper_variant',k.paper_variant,'max_score',k.max_score),now(),'published',true
from math_gap c join answer_key_versions k on k.id=c.k join exam_subjects s on s.id=k.exam_subject_id
join exams e on e.content_item_id=k.content_item_id where k.paper_variant=c.variant and k.is_current
 and k.max_score=100 and e.content_item_id='dfaf04a5-7f35-5da6-9a86-4dc860c14f96' and e.year=2025 and e.exam_month=9 and e.grade_level=3;
do $$begin
 if (select count(*) from math_gap c join mock_grade_policies p on p.answer_key_version_id=c.k and p.is_current
 and p.lower_bounds=c.lo::numeric[] and p.upper_bounds=c.hi::numeric[])<>3 then raise exception 'math grade policy mismatch';end if;
end$$;
select count(*) policies from math_gap;
commit;
-- Withdrawal preserves prior scores and derivations.
-- update mock_grade_policies set status='withdrawn',is_current=false where method_version='crux-n2509-raw-range-v1';

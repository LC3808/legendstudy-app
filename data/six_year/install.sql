-- Render with build.py. Additions only. Run as one transaction.
begin;
set local lock_timeout='4s';
set local statement_timeout='90s';
create temp table incoming on commit drop as select *
from jsonb_to_recordset($papers$PAPERS$papers$::jsonb)
as t(eid uuid,sid uuid,master uuid,new_subject boolean,subject text,paper_id text,
 year int,g int,month int,variant text,new_key uuid,total int,engine text,url text,digest text,qs jsonb);
create temp table curves on commit drop as select *
from jsonb_to_recordset($curves$CURVES$curves$::jsonb)
as t(k uuid,tier text,lo numeric[],hi numeric[],method text,source jsonb);
do $$begin
 if exists(select from incoming i join answer_key_versions a on a.exam_subject_id=i.sid)
 or exists(select from curves c join mock_grade_policies p on p.answer_key_version_id=c.k and p.is_current)
 then raise exception 'preexisting scoring data'; end if;
end$$;
insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,subject_id,taxonomy_version,
 mapping_status,verified_at,display_order,is_active)
select sid,eid,'ebs-'||paper_id,subject,master,s.taxonomy_version,
 case when master is null then 'unmapped' else 'verified' end,
 case when master is not null then now() end,100+row_number() over(partition by eid order by paper_id),true
from incoming i left join subjects s on s.id=i.master and s.is_active where new_subject;
insert into answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,
 source_name,source_url,source_digest,points_source_name,points_source_url,points_source_digest,
 scoring_version,verification_status,fetched_at)
select new_key,sid,eid,variant,1,jsonb_array_length(qs),total,'EBSi 문항별 정답',url,digest,
 'EBSi 문항별 배점',url,digest,engine,'READY',now()
from incoming i join exams e on e.content_item_id=i.eid and e.year=i.year and e.grade_level=i.g and e.exam_month=i.month
join exam_subjects s on s.content_item_id=i.eid and s.id=i.sid and s.is_active
where i.variant not like '%짝수형';
insert into exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)
select new_key,n,case when (q->>2)::boolean then 'numeric' else 'multiple_choice' end,(q->>0)::numeric,
 case when q->>1 is null then '{}'::smallint[] else array[(q->>1)::smallint] end,
 q->>1 is null, md5(new_key::text||'/'||n)::uuid
from incoming cross join lateral jsonb_array_elements(qs) with ordinality x(q,n);
insert into mock_grade_policies(id,answer_key_version_id,version,evidence_tier,grade_count,lower_bounds,upper_bounds,
 method_version,source,scope,verified_at,status,is_current)
select md5('six-year/'||c.k)::uuid,c.k,1,tier,9,lo,hi,method,c.source,
 jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,
 'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,
 'paper_variant',k.paper_variant,'max_score',k.max_score),now(),'published',true
from curves c join answer_key_versions k on k.id=c.k join exam_subjects s on s.id=k.exam_subject_id
join exams e on e.content_item_id=k.content_item_id where k.paper_variant not like '%짝수형';
update answer_key_versions set status='published',is_current=true,verified_at=now() where id in(select new_key from incoming);
do $$begin
 if (select count(*) from incoming i join mock_exam_scoring_availability_v3 v on v.answer_key_version_id=i.new_key
 and v.exam_subject_id=i.sid and v.availability='scoring_available' and v.max_score=i.total and v.question_count=jsonb_array_length(i.qs))<>765
 or (select count(*) from curves c join mock_grade_policies p on p.answer_key_version_id=c.k and p.is_current)<>(select count(*) from curves)
 then raise exception 'coverage mismatch';end if;
end$$;
select count(*) papers,sum(jsonb_array_length(qs)) questions,(select count(*) from curves) policies from incoming;
-- END RUN

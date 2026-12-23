-- Template only. Render with render.py. Legacy APPs cannot load 2000+ papers.
begin;
set local lock_timeout='4s';
set local statement_timeout='180s';
set local search_path=pg_catalog,public,pg_temp;
create temp table hist on commit drop as
select *,md5('hist-cut/'||k::text)::uuid as cut_id
from jsonb_to_recordset($hist$PAYLOAD$hist$::jsonb) as t(
 k uuid,sid uuid,eid uuid,yr int,g int,m int,kind text,label text,total int,
 variant text,new_subject bool,paper_id text,master text,dt date,points_url text,points_digest text,qs jsonb,url text,digest text,bounds smallint[],certainty text,cut_url text,cut_hash text);
alter table hist add primary key(k), add unique(sid);
lock table public.exam_subjects,public.mock_grade_policies,public.answer_key_versions,public.grade_cutoff_versions in share row exclusive mode;
do $$begin
 if exists(select from hist h join public.answer_key_versions a on a.exam_subject_id=h.sid)
 then raise exception 'existing versions';end if;
 if exists(select from hist h join public.exam_subjects s on s.content_item_id=h.eid
 where h.new_subject and (s.raw_subject_label=h.label or s.source_subject_key='ebs-'||h.paper_id))
 then raise exception 'new subject collision';end if;
end$$;
insert into public.exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,subject_id,
 taxonomy_version,mapping_status,verified_at,display_order,is_active)
select sid,eid,'ebs-'||paper_id,label,s.id,s.taxonomy_version,
 case when s.id is null then 'unmapped' else 'verified' end,case when s.id is not null then now() end,
 100+row_number() over(partition by eid order by paper_id),true
from hist h left join public.subjects s on s.is_active and
 replace(replace(translate(s.name,'ⅠⅡ','12'),' ',''),'·','')=h.master
where new_subject;
do $$begin
 if (select count(*) from hist)<>PAPER_COUNT or
 (select count(*) from hist h
 join public.exams e on e.content_item_id=h.eid and e.year=h.yr and e.grade_level=h.g
 and e.exam_month=h.m and e.exam_type=h.kind and (e.exam_date is null or e.exam_date=h.dt)
 join public.exam_subjects s on s.id=h.sid and s.content_item_id=h.eid and s.raw_subject_label=h.label and s.is_active
 join public.content_items c on c.id=h.eid and c.is_active and c.merged_into_content_item_id is null and c.content_type='exam'
 where h.kind in ('national_mock','evaluation_mock','csat') and (h.variant='공통' or h.kind='csat' and h.variant='홀수형') and h.yr between 2015 and 2020)<>PAPER_COUNT
 then raise exception 'historical registry drift';end if;
 if exists(select from hist h join public.answer_key_versions a on a.exam_subject_id=h.sid)
 or exists(select from hist h join public.grade_cutoff_versions a on a.exam_subject_id=h.sid)
 then raise exception 'existing versions: reconcile before import';end if;
end$$;

insert into public.answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,
 source_name,source_url,source_digest,points_source_name,points_source_url,points_source_digest,
 scoring_version,verification_status,fetched_at)
select k,sid,eid,variant,1,jsonb_array_length(qs),total,'EBSi 문항별 정답',url,digest,
 'EBSi 문항별 배점',points_url,points_digest,'mixed-v2','READY','2026-12-23 00:00:00+09'
from hist;
insert into public.exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)
select k,n,case when (q->>2)::boolean then 'numeric' else 'multiple_choice' end,
 (q->>0)::numeric,array(select value::smallint from jsonb_array_elements_text(q->1)),jsonb_array_length(q->1)=0,
 md5(k::text||'/'||n)::uuid
from hist cross join lateral jsonb_array_elements(qs) with ordinality x(q,n);
insert into public.mock_grade_policies(id,answer_key_version_id,version,evidence_tier,grade_count,
 lower_bounds,upper_bounds,method_version,source,scope,verified_at,status,is_current)
select h.cut_id,h.k,1,case h.certainty when 'confirmed' then 'A' else 'C' end,9,
 h.bounds[1:8],h.bounds[1:8],case when h.certainty='confirmed' then 'ebsi-fixed-absolute-v1' when cut_url like 'https://www.namuacademy.com/%' then 'historical-raw-v1' else 'ebsi-historical-raw-v1' end,
 jsonb_build_object('url',cut_url,'sha256',cut_hash,'paper_id',paper_id),
 jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,
 'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,
 'paper_variant',h.variant,'max_score',h.total),now(),'published',true
from hist h join public.exams e on e.content_item_id=h.eid join public.exam_subjects s on s.id=h.sid
where bounds is not null;
update public.answer_key_versions set status='published',is_current=true,verified_at=statement_timestamp()
 where id in(select k from hist);
do $$begin
 if (select count(*) from hist h join public.mock_exam_scoring_availability_v4 v
 on v.answer_key_version_id=h.k and v.exam_subject_id=h.sid and v.paper_variant=h.variant
 and v.availability='scoring_available' and v.max_score=h.total and v.question_count=jsonb_array_length(h.qs)
)<>PAPER_COUNT
 or (select count(*) from hist h join public.mock_grade_policies p on p.answer_key_version_id=h.k
 and p.id=h.cut_id and p.is_current and p.lower_bounds=h.bounds[1:8]::numeric[])<>(select count(bounds) from hist)
 then raise exception 'shared catalogue mismatch'; end if;
end$$;
select yr,g,count(*) as keys,sum(jsonb_array_length(qs)) as questions,
 count(bounds) as grades,count(*) filter(where certainty='confirmed') as absolute from hist group by 1,2 order by 1 desc,2;
do $$begin
 if exists((table before_legacy except all select * from public.mock_exam_scoring_availability_v3 where availability='scoring_available')
 union all (select * from public.mock_exam_scoring_availability_v3 where availability='scoring_available' except all table before_legacy)
 union all (table before_v1 except all select * from public.mock_exam_scoring_availability where availability='scoring_available')
 union all (select * from public.mock_exam_scoring_availability where availability='scoring_available' except all table before_v1))
 or (select count(*) from public.mock_exam_scoring_availability_v4 where availability='scoring_available')
   <> (select count(*) from before_legacy)+PAPER_COUNT
 then raise exception 'legacy APP rows changed or extended catalog incomplete'; end if;
end$$;

begin;
set local lock_timeout='5s';
set local statement_timeout='30s';
create temporary table recovery_existing on commit drop as select * from public.resources where content_item_id in ('a458ce41-8902-5a72-8c1e-4dad2dac0bb4','ed286cf9-4fda-5aee-a4f1-12b2ea39d468');
do $$begin
if exists(select 1 from public.resources where exam_subject_id in ('cff9d409-35bc-518c-b4e1-619d043c42fe','39d3ab02-a266-59db-949e-91b9e99a785c') and resource_type in ('answer','explanation','answer_explanation')) then raise exception 'Answer resource already exists; inspect before reapply';end if;
if (select count(*) from public.answer_key_versions where (id='55500402-82bf-5e2a-a811-712d373a2708' and source_digest='3766d98776ca157241601459cbf0907fc209f6ec11564a00a59f94ed8b67bd2e' or id='e954644d-526e-5eb9-8b7c-cb264dbfb051' and source_digest='d3b341db0bcc163d1e09507ec3c9c9f43aa055586d1e91f5639635d2eea9222d') and status='published' and is_current)<>2 then raise exception 'Verified key changed';end if;
end $$;
insert into public.resources(id,content_item_id,exam_subject_id,source_post_id,source_resource_key,resource_type,title,source_label,source_url,link_kind,file_url,mime_type,file_extension,file_size,link_status,last_checked_at,display_order,is_active)
select v.id::uuid,k.content_item_id,k.exam_subject_id,q.source_post_id,'official-answer:'||k.source_digest,'answer_explanation',v.title,'교육청 공식 전과목 정답·해설 합본 · 영어 '||v.page||'쪽부터',k.source_url,'file',k.source_url,'application/pdf','pdf',v.bytes,'available',now(),q.display_order+1,true
from (values
('8e325062-9941-4cdf-91ea-e0abc7cd96ce','55500402-82bf-5e2a-a811-712d373a2708','2de9dba0-ccbc-5f01-82e3-fb43d95ae87e','2026년 6월 고1 영어 정답·해설 (공식 합본 · 8쪽부터)','8',1450925::bigint),
('9e00efc8-ee5f-484e-b502-b4c85bc3592e','e954644d-526e-5eb9-8b7c-cb264dbfb051','1fc316cf-a94a-50dd-bd1f-cc5aa3ee661a','2026년 9월 고1 영어 정답·해설 (공식 합본 · 10쪽부터)','10',1508916::bigint)
) v(id,key_id,question_id,title,page,bytes)
join public.answer_key_versions k on k.id=v.key_id::uuid
join public.resources q on q.id=v.question_id::uuid and q.content_item_id=k.content_item_id and q.exam_subject_id=k.exam_subject_id;
do $$begin
if (select count(*) from public.resources where id in ('8e325062-9941-4cdf-91ea-e0abc7cd96ce','9e00efc8-ee5f-484e-b502-b4c85bc3592e') and is_active)<>2 then raise exception 'Expected 2 inserts';end if;
if exists(select 1 from recovery_existing b left join public.resources a on a.id=b.id where to_jsonb(a) is distinct from to_jsonb(b)) then raise exception 'Existing resource changed';end if;
end $$;
commit;
select id,title,is_active,file_url from public.resources where id in ('8e325062-9941-4cdf-91ea-e0abc7cd96ce','9e00efc8-ee5f-484e-b502-b4c85bc3592e');

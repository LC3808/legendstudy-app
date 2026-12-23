-- Fix four rotated attachments by confirmed local SHA, preserving document IDs.
create temp table swaps on commit drop as
select r.id,r.source_resource_key old_key,r.source_url old_url,b.sk new_key,src.source_url new_url
from batch b join public.resources r on r.id=b.resource_id and r.content_item_id=b.post
join public.resources src on src.content_item_id=b.post and src.source_post_id=r.source_post_id and src.source_resource_key=b.sk
where r.source_resource_key<>b.sk and b.post='d8090b0b-6d41-5a55-805f-2e7f6a424b6e'
and (r.source_resource_key,b.sk) in (
 ('06KG3/dJMcahRGyZj','yEyVJ/dJMcahRGyZh'),
 ('yEyVJ/dJMcahRGyZh','nfEnQ/dJMcahc5YAy'),
 ('nfEnQ/dJMcahc5YAy','wReeb/dJMcaiXkCYz'),
 ('wReeb/dJMcaiXkCYz','06KG3/dJMcahRGyZj'));
do $$begin
 if (select count(*) from swaps)<>4 then raise exception 'March source drift';end if;
end$$;
update public.resources r set source_resource_key='pending-rotation-'||r.id
 from swaps s where s.id=r.id and s.old_key=r.source_resource_key and s.old_url=r.source_url;
update public.resources r set source_resource_key=s.new_key,source_url=s.new_url
 from swaps s where s.id=r.id and r.source_resource_key='pending-rotation-'||r.id;

insert into public.source_posts(id,source,external_post_id,url,title,source_status)
values ('07a4096c-3683-5067-b144-400f285c11d4','EBSi','previous-paper-202605073',
 'https://www.ebsi.co.kr/ebs/xip/xipc/previousPaperListAjax.ajax?targetCd=D300&yearList=2026&monthList=05',
 '2026년 5월 고3 전국연합학력평가','available');
insert into public.resources(id,content_item_id,exam_subject_id,source_post_id,source_resource_key,
 resource_type,title,source_url,file_url,mime_type,file_extension,link_kind,link_status,is_active,display_order)
select b.resource_id,b.post,s.id,b.source_id::uuid,b.sk,b.kind,
 case b.sk when 'ebs-26791412-question' then '국어(언매) 문제' else '영어 정답 및 해설' end,
 b.file_url,b.file_url,'application/pdf','pdf','file','available',true,100
from batch b join public.exam_subjects s on s.content_item_id=b.post and s.is_active and
 s.id=case b.sk when 'ebs-26791412-question' then '6eca0afb-8ee0-5c9b-acba-aef9108beb1e'::uuid
 when 'ebs-27037323-answer_explanation' then '9bb078ef-97b1-5b01-b175-a0a53e251648'::uuid end;

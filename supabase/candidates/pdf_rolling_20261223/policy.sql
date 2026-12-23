create table material_download_private.rolling_files(
 resource_id uuid primary key references public.resources(id),
 post uuid not null, url text not null, source_id uuid, source text not null,
 file_url text, kind text not null, yr int not null, grade int not null,
 check ((source='legendstudy' and source_id is null and file_url is null)
 or (source in ('EBSi','cbe_official','korea_official') and source_id is not null and file_url is not null
 and file_url ~ '^https://wdown[.]ebsi[.]co[.]kr/W61001/01exam/[0-9]{8}/go[123]/[a-zA-Z0-9_]+[.]pdf$')));
alter table material_download_private.rolling_files enable row level security;
revoke all on material_download_private.rolling_files from public,anon,authenticated,service_role;
insert into material_download_private.rolling_files
select resource_id,post,url,nullif(source_id,'')::uuid,source,nullif(file_url,''),kind,yr,grade from batch;

create function public.resource_download_target_v2(p_resource_id uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 select coalesce((
 select jsonb_build_object('state',p.state,'filename',p.filename,'sha256',p.sha256,'official_url',p.official_url)
 || case when p.state='ALLOWED' and p.owner_decision='owner_pdf_rolling_20261223'
 and f.file_url is not null then jsonb_build_object('verified_pdf',f.file_url) else '{}'::jsonb end
 from public.resources r
 join public.content_items c on c.id=r.content_item_id and c.is_active and c.content_type='exam'
 join public.exams e on e.content_item_id=c.id and e.exam_type in ('csat','evaluation_mock','national_mock')
 join public.source_posts sp on sp.id=r.source_post_id and sp.source_status='available'
 join lateral (select * from material_download_private.permissions p0 where p0.resource_id=r.id order by revision desc limit 1) p on p.source_resource_key=r.source_resource_key
 left join material_download_private.pilot_posts pp on pp.content_item_id=c.id and pp.source_url=c.source_url
 left join material_download_private.rolling_files f on f.resource_id=r.id
 where r.id=p_resource_id and r.is_active
 and (r.exam_subject_id is null or exists(select 1 from public.exam_subjects es where es.id=r.exam_subject_id and es.is_active))
 and (case when p.owner_decision='owner_pdf_rolling_20261223' then
   f.post=c.id and f.url=c.source_url and f.source=sp.source
   and f.kind=r.resource_type and f.yr=e.year and f.grade=e.grade_level
   and ((f.file_url is null and sp.id=c.source_post_id and r.file_url is null)
     or (f.source_id=sp.id and f.file_url=r.file_url))
   and r.resource_type in ('question','answer','answer_explanation','explanation')
   and lower(r.file_extension)='pdf' and e.grade_level between 1 and 3
   and e.year between extract(year from timezone('Asia/Seoul',now()))-2
                  and extract(year from timezone('Asia/Seoul',now()))
   and (e.exam_date is null or e.exam_date <= timezone('Asia/Seoul',now())::date)
 else pp.content_item_id is not null and sp.id=c.source_post_id and sp.source='legendstudy' end)
 ), '{"state":"PENDING"}'::jsonb)
$$;

-- APP93/94 keep their existing pilot permissions. A direct URL is for the Edge service only.
revoke all on function public.resource_download_target_v2(uuid) from public,anon,authenticated;
grant execute on function public.resource_download_target_v2(uuid) to service_role;
create function public.resource_download_policy_v2(p_resource_id uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 select public.resource_download_target_v2(p_resource_id) - 'verified_pdf'
$$;
revoke all on function public.resource_download_policy_v2(uuid) from public;
grant execute on function public.resource_download_policy_v2(uuid) to anon,authenticated,service_role;

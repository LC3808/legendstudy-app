select e.year, count(*) as added, count(*) filter(where public.resource_download_policy_v2(r.id)->>'state'='ALLOWED') as allowed
from material_download_private.permissions p join public.resources r on r.id=p.resource_id
join public.exams e on e.content_item_id=r.content_item_id
where owner_decision='owner_pdf_rolling_20261223' group by 1 order by 1;

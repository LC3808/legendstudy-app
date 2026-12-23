-- Append revocations only for unchanged grants. Preserve history and local files.
begin;
lock table material_download_private.permissions in share row exclusive mode;
insert into material_download_private.permissions(resource_id,source_resource_key,state,owner_decision)
select resource_id,source_resource_key,'VIEW_ONLY','rollback_pdf_rolling_20261223'
from material_download_private.permissions p
where owner_decision='owner_pdf_rolling_20261223' and p.state='ALLOWED'
and not exists(select from material_download_private.permissions newer where newer.resource_id=p.resource_id and newer.revision>p.revision);
commit;

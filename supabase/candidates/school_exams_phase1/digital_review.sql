-- Additive candidate after scan_upgrade. Offline cluster only.
begin;
do $$ begin if current_setting('legendstudy.isolated',true) is distinct from 'yes'
 then raise exception 'ISOLATED_ONLY'; end if; end $$;
create table public.school_exam_digital (
 upload_id uuid references public.school_exam_versions(upload_id) on delete cascade,
 engine integer not null, created_at timestamptz not null default now(),
 document jsonb not null, files jsonb not null,
 primary key(upload_id,engine),
 check(jsonb_typeof(files)='array' and document->>'publication'='false')
);
alter table public.school_exam_digital enable row level security;
revoke all on public.school_exam_digital from public,anon,authenticated;

create function public.school_exam_private_versions(p_id uuid) returns jsonb
language sql stable security definer set search_path='' as $$
 with owned as (
 select u.id,v.pages,u.metadata from public.school_exam_uploads u
 join public.school_exam_versions v on v.upload_id=u.id
 where u.id=p_id and u.owner_id=auth.uid() and public.account_service_allowed()
 and u.material_role='question' and u.technical_approved and u.status in ('review_pending','approved')
 ), versions as (
 select f from owned o join public.school_exam_digital d on o.id=d.upload_id,
 lateral jsonb_array_elements(d.files) f
 where d.engine=4 and f->>'kind' in ('digital1','digital2','scanned')
 union all
 select jsonb_build_object('kind','scanned','bucket','school-exam-private','path',s->'scanned'->>'path',
 'sha256',s->'scanned'->>'sha256','page_count',s->'scanned'->'page_count','ordinal',s->'ordinal')
 from owned o,lateral jsonb_array_elements(o.pages) s where s->'scanned'->>'path' is not null
 and not exists(select from public.school_exam_digital d where d.upload_id=o.id and d.engine=4)
 union all
 select jsonb_build_object('kind','clean','bucket','school-exam-public','path',a.public_path,
 'sha256',a.public_sha256,'page_count',a.public_page_count,'ordinal',a.ordinal)
 from owned o join public.school_exam_assets a on a.upload_id=o.id
 where a.validated and a.public_path is not null and o.metadata->'remove_ink' is distinct from 'false'::jsonb
 and exists(select from jsonb_array_elements(o.pages) st, lateral jsonb_array_elements(st->'pages') pg
 where (st->>'ordinal')::int=a.ordinal and (pg->'cleanup'->>'changed')::int>0)
 )
 select coalesce(jsonb_agg(f order by f->>'kind',(f->>'ordinal')::integer),'[]'::jsonb)
 from versions where exists(select 1 from storage.objects so where so.bucket_id=f->>'bucket' and so.name=f->>'path')
$$;
revoke all on function public.school_exam_private_versions(uuid) from public,anon;
grant execute on function public.school_exam_private_versions(uuid) to authenticated;

create function public.school_exam_owner_derivative(b text,k text) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.school_exam_uploads u,
 lateral jsonb_array_elements(public.school_exam_private_versions(u.id)) f
 where u.owner_id=auth.uid() and f->>'bucket'=b and f->>'path'=k)
$$;
revoke all on function public.school_exam_owner_derivative(text,text) from public,anon;
grant execute on function public.school_exam_owner_derivative(text,text) to authenticated;
create policy school_exam_owner_derivatives on storage.objects for select to authenticated
 using(bucket_id in ('school-exam-private','school-exam-public') and public.school_exam_owner_derivative(bucket_id,name));

create function public.school_exam_forget_digital() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_table_name='school_exam_digital' then
  insert into public.school_exam_erasure_jobs(bucket,path)
   select 'school-exam-private',f->>'path' from jsonb_array_elements(old.files) f
   where f->>'path' like 'digital/%' on conflict do nothing;
 else
  delete from public.school_exam_digital where upload_id=old.upload_id;
 end if;
 return old;
end $$;
revoke all on function public.school_exam_forget_digital() from public,anon,authenticated;
create trigger school_digital_removed after delete on public.school_exam_digital
 for each row execute function public.school_exam_forget_digital();
create trigger school_digital_clear after update of pages on public.school_exam_versions
 for each row when(old.pages is not null and new.pages is null) execute function public.school_exam_forget_digital();
commit;

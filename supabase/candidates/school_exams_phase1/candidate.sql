-- ISOLATED CANDIDATE ONLY: never a production migration.
begin;
do $$ begin if current_setting('legendstudy.isolated',true) is distinct from 'yes' then raise exception 'ISOLATED_ONLY'; end if; end $$;
create table public.school_exam_uploads (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 request_id uuid not null, request_payload jsonb not null, metadata jsonb not null,
 material_role text not null check(material_role in ('question','answer','explanation')),
 revision integer not null default 1, supersedes uuid references public.school_exam_uploads(id) on delete set null,
 status text not null default 'uploading' check(status in ('uploading','quarantined','review_pending','approved','withdrawn')),
 rights_approved boolean not null default false, technical_approved boolean not null default false,
 synthetic boolean not null default false, created_at timestamptz not null default now(),
 unique(owner_id,request_id), check(jsonb_typeof(metadata)='object'),check(revision>0)
);
create table public.school_exam_assets (
 id uuid primary key default gen_random_uuid(), upload_id uuid not null references public.school_exam_uploads(id) on delete cascade,
 ordinal integer not null check(ordinal between 0 and 39), source_sha256 text not null check(source_sha256~'^[a-f0-9]{64}$'),
 mime text not null check(mime in ('image/jpeg','image/png','application/pdf')), byte_size integer not null check(byte_size between 1 and 20971520), page_count integer not null check(page_count between 1 and 40),
 private_path text not null unique, validated boolean not null default false,
 public_path text unique, public_sha256 text check(public_sha256~'^[a-f0-9]{64}$'),
 public_mime text check(public_mime in ('image/jpeg','image/png','application/pdf')),
 public_page_count integer check(public_page_count between 1 and 40),
 unique(upload_id,ordinal),unique(upload_id,source_sha256)
);
create table public.school_exam_erasure_jobs (
 bucket text not null, path text not null, requested_at timestamptz not null default now(),
 completed_at timestamptz, primary key(bucket,path)
);
alter table public.school_exam_erasure_jobs enable row level security;
revoke all on public.school_exam_erasure_jobs from public,anon,authenticated;
create function public.school_exam_queue_erasure()returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.school_exam_erasure_jobs(bucket,path)values('school-exam-private',old.private_path) on conflict do nothing;
 if old.public_path is not null then insert into public.school_exam_erasure_jobs(bucket,path)values('school-exam-public',old.public_path)on conflict do nothing;end if;
 return old;
end $$;
revoke all on function public.school_exam_queue_erasure()from public;
create trigger school_exam_asset_erasure before delete on public.school_exam_assets for each row execute function public.school_exam_queue_erasure();
create table public.school_exam_contribution_events (
 id uuid primary key default gen_random_uuid(), upload_id uuid not null references public.school_exam_uploads(id) on delete cascade,
 actor_id uuid references auth.users(id) on delete set null, event_type text not null, revision integer not null, recorded_at timestamptz not null default now(),
 unique(upload_id,event_type,revision)
);
alter table public.school_exam_uploads enable row level security;
alter table public.school_exam_assets enable row level security;
alter table public.school_exam_contribution_events enable row level security;
-- All client writes use bounded RPCs; raw source metadata never granted publicly.
revoke all on public.school_exam_uploads,public.school_exam_assets,public.school_exam_contribution_events from public,anon,authenticated;
create policy school_upload_owner on public.school_exam_uploads for select to authenticated using(owner_id=auth.uid() and public.account_service_allowed());
create policy school_asset_owner on public.school_exam_assets for select to authenticated using(exists(select 1 from public.school_exam_uploads u where u.id=upload_id and u.owner_id=auth.uid()) and public.account_service_allowed());
create policy school_contribution_owner on public.school_exam_contribution_events for select to authenticated using(actor_id=auth.uid() and public.account_service_allowed());
create index school_exam_search_idx on public.school_exam_uploads ((metadata->>'office_code'),(metadata->>'school_code'),(metadata->>'academic_year'),(metadata->>'grade'),(metadata->>'semester'));
create function public.school_exam_begin_upload(p_request uuid,p_metadata jsonb,p_role text,p_files jsonb) returns jsonb
language plpgsql security definer set search_path='' as $$
declare u public.school_exam_uploads; f jsonb; paths jsonb; payload jsonb:=jsonb_build_object('metadata',p_metadata,'role',p_role,'files',p_files); v_id uuid:=gen_random_uuid(); old public.school_exam_uploads;
begin
 if auth.uid() is null or not public.account_service_allowed() then raise exception 'AUTH_REQUIRED';end if;
 perform pg_advisory_xact_lock(hashtextextended(auth.uid()::text||p_request::text,0));
 select * into u from public.school_exam_uploads where owner_id=auth.uid() and request_id=p_request;
 if found then
  if u.request_payload<>payload then raise exception 'IDEMPOTENCY_CONFLICT';end if;
 else
  if p_metadata is null or octet_length(p_metadata::text)>12000 or not(p_metadata ?& array['academic_year','grade','semester']) or p_request is null or jsonb_typeof(p_files) is distinct from 'array' or jsonb_array_length(p_files) not between 1 and 40 or p_role not in ('question','answer','explanation') then raise exception 'INVALID_INPUT';end if;
  if exists(select 1 from unnest(array['office_code','school_code','school_name','exam_name','subject','curriculum','exam_type']) k where length(trim(coalesce(p_metadata->>k,''))) not between 1 and 200) then raise exception 'INVALID_METADATA';end if;
  if coalesce((p_metadata->>'academic_year')::int,0) not between 2000 and 2200 or coalesce((p_metadata->>'grade')::int,0) not between 1 and 3 or coalesce((p_metadata->>'semester')::int,0) not between 1 and 2 or p_metadata->>'exam_type' not in ('midterm','final','performance','other') then raise exception 'INVALID_METADATA';end if;
  if (select sum((e->>'page_count')::int)>40 or sum((e->>'size')::bigint)>83886080 from jsonb_array_elements(p_files)e) then raise exception 'LIMIT';end if;
  if p_metadata ? 'supersedes' then
   select * into old from public.school_exam_uploads where id=(p_metadata->>'supersedes')::uuid and owner_id=auth.uid() for update;
   if not found or old.status='withdrawn' or old.revision is distinct from (p_metadata->>'expected_revision')::int then raise exception 'REVISION_CONFLICT';end if;
   if exists(select 1 from public.school_exam_uploads where supersedes=old.id)then raise exception 'REVISION_CONFLICT';end if;
  end if;
  insert into public.school_exam_uploads(id,owner_id,request_id,request_payload,metadata,material_role,supersedes,revision)values(v_id,auth.uid(),p_request,payload,p_metadata,p_role,old.id,coalesce(old.revision+1,1))returning * into u;
  for f in select * from jsonb_array_elements(p_files)loop
   insert into public.school_exam_assets(upload_id,ordinal,source_sha256,mime,byte_size,page_count,private_path)values(u.id,(f->>'ordinal')::int,f->>'hash',f->>'mime',(f->>'size')::int,(f->>'page_count')::int,auth.uid()::text||'/'||u.id::text||'/'||(f->>'hash'));
  end loop;
  insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(u.id,auth.uid(),'submitted',u.revision);
 end if;
 select jsonb_agg(private_path order by ordinal)into paths from public.school_exam_assets where upload_id=u.id;
 return jsonb_build_object('id',u.id,'paths',paths,'complete',u.status<>'uploading');
end $$;
create function public.school_exam_finish_upload(p_request uuid)returns void language plpgsql security definer set search_path='' as $$
declare u public.school_exam_uploads;
begin
 if auth.uid() is null or not public.account_service_allowed()then raise exception 'AUTH_REQUIRED';end if;
 select * into u from public.school_exam_uploads where owner_id=auth.uid() and request_id=p_request for update;
 if not found or u.status='withdrawn'then raise exception 'NOT_FOUND';end if;
 if exists(select 1 from public.school_exam_assets a where a.upload_id=u.id and not exists(select 1 from storage.objects o where o.bucket_id='school-exam-private' and o.name=a.private_path))then raise exception 'UPLOAD_INCOMPLETE';end if;
 -- Untrusted client hashes/page count are not technical approval. Trusted byte validator must attest.
 update public.school_exam_uploads set status='quarantined' where id=u.id and status='uploading';
end $$;
create function public.school_exam_search(p_filters jsonb default '{}',p_own boolean default false)returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if p_filters is null or jsonb_typeof(p_filters)<>'object' or exists(select 1 from jsonb_object_keys(p_filters)k where k not in ('office_code','school_code','school_name','academic_year','grade','semester','exam_type','subject')) then raise exception 'INVALID_FILTER';end if;
 if p_own and (auth.uid() is null or not public.account_service_allowed())then raise exception 'AUTH_REQUIRED';end if;
 return(select coalesce(jsonb_agg(x.row),'[]')from(select (select jsonb_object_agg(k,u.metadata->k) from unnest(array['office_code','school_code','school_name','academic_year','grade','semester','exam_type','exam_name','subject','curriculum','publisher','textbook','scope','exam_date'])k)||jsonb_build_object('id',u.id,'revision',u.revision,'status',u.status,'synthetic',u.synthetic,'material_role',u.material_role,'can_withdraw',p_own)row from public.school_exam_uploads u where
 (case when p_own then u.owner_id=auth.uid() else u.status='approved' and u.rights_approved and u.technical_approved and exists(select 1 from public.school_exam_assets a where a.upload_id=u.id and a.validated and a.public_path is not null and a.public_sha256 is not null and a.public_mime is not null and a.public_page_count is not null) end)
 and not exists(select 1 from jsonb_each_text(p_filters)f where f.value is not null and f.value<>'' and (case when f.key in ('school_name','subject') then position(lower(f.value) in lower(coalesce(u.metadata->>f.key,'')))=0 else (u.metadata->>f.key)is distinct from f.value end)) order by u.created_at desc,u.id limit 50)x);
end $$;
create function public.school_exam_files(p_id uuid)returns jsonb language plpgsql stable security definer set search_path='' as $$
declare u public.school_exam_uploads; own boolean;
begin
 select * into u from public.school_exam_uploads where id=p_id;
 own:=u.owner_id=auth.uid() and public.account_service_allowed();
 if not found or u.status='withdrawn' or not(coalesce(own,false) or (u.status='approved' and u.technical_approved and u.rights_approved))then raise exception 'FORBIDDEN';end if;
 return(select coalesce(jsonb_agg(jsonb_build_object('bucket',case when own then 'school-exam-private'else 'school-exam-public'end,'path',case when own then private_path else public_path end,'sha256',case when own then source_sha256 else public_sha256 end,'mime',case when own then mime else public_mime end,'page_count',case when own then page_count else public_page_count end,'material_role',u.material_role)order by ordinal),'[]')from public.school_exam_assets where upload_id=p_id and (own or (validated and public_path is not null and public_sha256 is not null and public_mime is not null and public_page_count is not null)));
end $$;
create function public.school_exam_withdraw(p_id uuid,p_revision int)returns void language plpgsql security definer set search_path='' as $$
declare u public.school_exam_uploads;
begin
 if auth.uid() is null or not public.account_service_allowed()then raise exception 'AUTH_REQUIRED';end if;
 select * into u from public.school_exam_uploads where id=p_id and owner_id=auth.uid() for update;
 if not found then raise exception 'NOT_FOUND';end if;
 if u.status='withdrawn'then return;end if;
 if u.revision is distinct from p_revision then raise exception 'REVISION_CONFLICT';end if;
 update public.school_exam_uploads set status='withdrawn',rights_approved=false,revision=revision+1 where id=p_id;
 insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(p_id,auth.uid(),'withdrawn',u.revision+1);
 insert into public.school_exam_erasure_jobs(bucket,path) select 'school-exam-private',private_path from public.school_exam_assets where upload_id=p_id on conflict do nothing;
 insert into public.school_exam_erasure_jobs(bucket,path) select 'school-exam-public',public_path from public.school_exam_assets where upload_id=p_id and public_path is not null on conflict do nothing;
end $$;
revoke all on function public.school_exam_begin_upload(uuid,jsonb,text,jsonb),public.school_exam_finish_upload(uuid),public.school_exam_withdraw(uuid,int),public.school_exam_search(jsonb,boolean),public.school_exam_files(uuid) from public;
grant execute on function public.school_exam_begin_upload(uuid,jsonb,text,jsonb),public.school_exam_finish_upload(uuid),public.school_exam_withdraw(uuid,int) to authenticated;
grant execute on function public.school_exam_search(jsonb,boolean),public.school_exam_files(uuid) to authenticated,anon;
-- Private buckets even for reviewed derivatives: withdrawals are checked per download.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)values('school-exam-private','school-exam-private',false,20971520,array['image/jpeg','image/png','application/pdf']),('school-exam-public','school-exam-public',false,20971520,array['image/jpeg','image/png','application/pdf']);
create function public.school_exam_object_allowed(p_path text,p_write boolean,p_public boolean)returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.school_exam_assets a join public.school_exam_uploads u on u.id=a.upload_id where
 case when p_public then not p_write and a.public_path=p_path and a.validated and a.public_sha256 is not null and a.public_mime is not null and a.public_page_count is not null and u.status='approved' and u.technical_approved and u.rights_approved
 else a.private_path=p_path and u.owner_id=auth.uid() and public.account_service_allowed() and (case when p_write then u.status='uploading' else u.status<>'withdrawn' end) end)
$$;
revoke all on function public.school_exam_object_allowed(text,boolean,boolean)from public;
grant execute on function public.school_exam_object_allowed(text,boolean,boolean)to anon,authenticated;
create policy school_source_insert on storage.objects for insert to authenticated with check(bucket_id='school-exam-private' and public.school_exam_object_allowed(name,true,false));
create policy school_source_read on storage.objects for select to authenticated using(bucket_id='school-exam-private' and public.school_exam_object_allowed(name,false,false));
create policy school_derivative_read on storage.objects for select to anon,authenticated using(bucket_id='school-exam-public' and public.school_exam_object_allowed(name,false,true));
commit;

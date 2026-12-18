-- ISOLATED CANDIDATE ONLY: never a production migration.
begin;
do $$ begin if current_setting('legendstudy.isolated',true) is distinct from 'yes' then raise exception 'ISOLATED_ONLY'; end if; end $$;
create table public.school_exam_uploads (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references auth.users(id) on delete cascade,
 request_id uuid not null, request_payload jsonb not null, metadata jsonb not null,
 material_role text not null check(material_role in ('question','answer','explanation','lesson')),
 revision integer not null default 1, supersedes uuid references public.school_exam_uploads(id) on delete set null,
 status text not null default 'uploading' check(status in ('uploading','quarantined','review_pending','approved','withdrawn')),
 rights_approved boolean not null default false, technical_approved boolean not null default false,
 synthetic boolean not null default false, created_at timestamptz not null default now(),
 check(material_role<>'lesson' or (status<>'approved' and not rights_approved)),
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
  if p_metadata is null or octet_length(p_metadata::text)>12000 or (p_role<>'lesson' and not(p_metadata ?& array['academic_year','grade','semester'])) or p_request is null or jsonb_typeof(p_files) is distinct from 'array' or jsonb_array_length(p_files) not between 1 and 40 or p_role not in ('question','answer','explanation','lesson') then raise exception 'INVALID_INPUT';end if;
  if p_role='lesson' then
   if jsonb_typeof(p_metadata->'kinds') is distinct from 'array'
    or length(trim(coalesce(p_metadata->>'subject',''))) not between 1 and 100
    or p_metadata ? 'supersedes' then raise exception 'INVALID_LESSON';end if;
   if jsonb_array_length(p_metadata->'kinds')<>jsonb_array_length(p_files)
    or exists(select 1 from jsonb_array_elements_text(p_metadata->'kinds') k
              where k is null or k not in ('print','textbook','activity','supplement','scope','answer'))
    or exists(select 1 from jsonb_array_elements(p_files) with ordinality f(item,n)
              where (item->>'ordinal')::int is distinct from n-1) then raise exception 'INVALID_LESSON';end if;
   -- Reuse only this student's verified immutable batch, with identical order, types and subject.
   select * into old from public.school_exam_uploads where owner_id=auth.uid() and material_role='lesson'
    and status='review_pending' and technical_approved and request_payload=payload
    order by created_at desc limit 1 for share;
   if found then return jsonb_build_object('id',old.id,'complete',true); end if;
   p_metadata=jsonb_build_object('exam_name','개인 수업 자료','subject',trim(p_metadata->>'subject'),'kinds',p_metadata->'kinds');
  else
  if exists(select 1 from unnest(array['office_code','school_code','school_name','exam_name','subject','curriculum','exam_type']) k where length(trim(coalesce(p_metadata->>k,''))) not between 1 and 200) then raise exception 'INVALID_METADATA';end if;
  if coalesce((p_metadata->>'academic_year')::int,0) not between 2000 and 2200 or coalesce((p_metadata->>'grade')::int,0) not between 1 and 3 or coalesce((p_metadata->>'semester')::int,0) not between 1 and 2 or p_metadata->>'exam_type' not in ('midterm','final','performance','other') then raise exception 'INVALID_METADATA';end if;
  end if;
  if (select sum((e->>'page_count')::int)>40 or sum((e->>'size')::bigint)>83886080 from jsonb_array_elements(p_files)e) then raise exception 'LIMIT';end if;
  if p_metadata ? 'supersedes' then
   select * into old from public.school_exam_uploads where id=(p_metadata->>'supersedes')::uuid and owner_id=auth.uid() for update;
   if not found or old.material_role='lesson' or old.status='withdrawn' or old.revision is distinct from (p_metadata->>'expected_revision')::int then raise exception 'REVISION_CONFLICT';end if;
   if exists(select 1 from public.school_exam_uploads where supersedes=old.id)then raise exception 'REVISION_CONFLICT';end if;
  end if;
  insert into public.school_exam_uploads(id,owner_id,request_id,request_payload,metadata,material_role,supersedes,revision)values(v_id,auth.uid(),p_request,payload,p_metadata,p_role,old.id,coalesce(old.revision+1,1))returning * into u;
  for f in select * from jsonb_array_elements(p_files)loop
   insert into public.school_exam_assets(upload_id,ordinal,source_sha256,mime,byte_size,page_count,private_path)values(u.id,(f->>'ordinal')::int,f->>'hash',f->>'mime',(f->>'size')::int,(f->>'page_count')::int,auth.uid()::text||'/'||u.id::text||'/'||(f->>'hash'));
  end loop;
  if p_role<>'lesson' then
   insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(u.id,auth.uid(),'submitted',u.revision);
  end if;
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
-- Comparison only. Keep the exact submitted display name on each upload.
create function public.school_exam_subject_key(label text) returns text
language sql immutable strict set search_path='' as $$
 select translate(lower(regexp_replace(normalize(label,NFC),'[[:space:]·ㆍ・]+','','g')),'ⅰⅱⅠⅡ','1212')
$$;
revoke all on function public.school_exam_subject_key(text) from public,anon,authenticated;
create function public.school_exam_search(p_filters jsonb default '{}',p_own boolean default false)returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if p_filters is null or jsonb_typeof(p_filters)<>'object' or exists(select 1 from jsonb_object_keys(p_filters)k where k not in ('office_code','school_code','school_name','academic_year','grade','semester','exam_type','subject')) then raise exception 'INVALID_FILTER';end if;
 if p_own and (auth.uid() is null or not public.account_service_allowed())then raise exception 'AUTH_REQUIRED';end if;
 return(select coalesce(jsonb_agg(x.row),'[]')from(select (select jsonb_object_agg(k,u.metadata->k) from unnest(array['office_code','school_code','school_name','academic_year','grade','semester','exam_type','exam_name','subject','curriculum','exam_date'])k)||jsonb_build_object('id',u.id,'revision',u.revision,'status',u.status,'synthetic',u.synthetic,'material_role',u.material_role,'missing_page',u.material_role='question' and coalesce(u.metadata->>'contribution','')='missing_page','can_withdraw',p_own,'ai_allowed',coalesce((select v.ai_allowed from public.school_exam_versions v where v.upload_id=u.id),false))row from public.school_exam_uploads u where
 (case when p_own then u.owner_id=auth.uid() else u.status='approved' and u.rights_approved and u.technical_approved and exists(select 1 from public.school_exam_assets a where a.upload_id=u.id and a.validated and a.public_path is not null and a.public_sha256 is not null and a.public_mime is not null and a.public_page_count is not null) end)
 and not exists(select 1 from jsonb_each_text(p_filters)f where f.value is not null and f.value<>'' and (case when f.key='subject' then
 position(public.school_exam_subject_key(f.value) in public.school_exam_subject_key(coalesce(u.metadata->>'subject','')))=0
 when f.key='school_name' then position(lower(f.value) in lower(coalesce(u.metadata->>f.key,'')))=0 else (u.metadata->>f.key)is distinct from f.value end)) order by u.created_at desc,u.id limit 50)x);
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
 if u.material_role<>'lesson' then
  insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(p_id,auth.uid(),'withdrawn',u.revision+1);
 end if;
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
-- Loaded only inside candidate.sql's disposable cluster transaction.
create table public.school_exam_registry(
 id uuid primary key default gen_random_uuid(), context jsonb unique not null);
create table public.school_exam_versions(
 upload_id uuid primary key references public.school_exam_uploads on delete cascade,
 registry_id uuid references public.school_exam_registry,
 version bigint generated always as identity unique,
 fingerprint text not null, unique(registry_id,fingerprint),
 pages jsonb, analysis jsonb, ai_allowed boolean not null default false,
 privacy_checked boolean not null default false,
 reward text not null default 'pending' check(reward in ('pending','test','void')),
 created_at timestamptz not null default now());
-- Rollback copies live under the existing private bucket, without client ACLs.
create function public.school_exam_scan_erasure() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='UPDATE' and new.pages is not null then return new;end if;
 insert into public.school_exam_erasure_jobs(bucket,path)
 select 'school-exam-private',a#>>'{scanned,path}' from jsonb_array_elements(old.pages) a
 where a#>>'{scanned,path}' like 'scanned/%.pdf' on conflict do nothing;
 if tg_op='DELETE' then return old;end if;
 return new;
end $$;
revoke all on function public.school_exam_scan_erasure() from public,anon,authenticated;
create trigger school_scan_cleanup before delete or update of pages on public.school_exam_versions
for each row when (old.pages is not null) execute function public.school_exam_scan_erasure();
create table public.school_exam_jobs(
 id uuid primary key default gen_random_uuid(),
 upload_id uuid not null references public.school_exam_versions on delete cascade,
 lesson_id uuid references public.school_exam_versions(upload_id) on delete cascade,
 student uuid not null references auth.users on delete cascade,
 options jsonb not null, entitlement text check(entitlement in ('fixture','subscription','points')),
 status text not null default 'hold' check(status in ('hold','queued','running','ready','failed')),
 questions text unique, solutions text unique, created_at timestamptz default now(),
 unique(student,upload_id,options));
alter table public.school_exam_registry enable row level security;
alter table public.school_exam_versions enable row level security;
alter table public.school_exam_jobs enable row level security;
revoke all on public.school_exam_registry,public.school_exam_versions,public.school_exam_jobs from public,anon,authenticated;

create function public.school_exam_index() returns trigger language plpgsql security definer set search_path='' as $$
declare ctx jsonb; reg uuid; digest text;
begin
 if new.status='quarantined' and old.status='uploading' then
  if new.material_role<>'lesson' then
  select jsonb_object_agg(k,case when k='subject' then public.school_exam_subject_key(new.metadata->>k)
   else lower(trim(new.metadata->>k)) end) into ctx from unnest(array['office_code','school_code','academic_year','grade','semester','exam_type','subject','curriculum'])k;
  insert into public.school_exam_registry(context)values(ctx) on conflict do nothing;
  select id into strict reg from public.school_exam_registry where context=ctx;
  end if;
  select encode(sha256(convert_to(string_agg(source_sha256,',' order by source_sha256),'UTF8')),'hex') into digest from public.school_exam_assets where upload_id=new.id;
  insert into public.school_exam_versions(upload_id,registry_id,fingerprint,reward) values(new.id,reg,digest,case when reg is null then 'void' else 'pending' end);
 elsif new.status='withdrawn' then
  update public.school_exam_versions set ai_allowed=false,reward='void',pages=null,analysis=null where upload_id=new.id;
  delete from public.school_exam_jobs where upload_id=new.id or lesson_id=new.id;
 end if;
 return new;
end $$;
create trigger school_exam_index after update of status on public.school_exam_uploads for each row execute function public.school_exam_index();

create function public.school_exam_request(p_id uuid,p_count int,p_level text,p_scope text,p_lesson uuid default null) returns uuid language plpgsql security definer set search_path='' as $$
declare opts jsonb; result uuid; exam_subject text; lesson_subject text; anchor_id uuid:=coalesce(p_id,p_lesson);
begin
 if auth.uid() is null or not public.account_service_allowed() or coalesce(p_count,0) not in (5,10,20) or coalesce(p_level,'') not in ('basic','standard','advanced') or length(coalesce(p_scope,''))>200 then raise exception 'INVALID_REQUEST'; end if;
 if p_id is not null then
  select u.metadata->>'subject' into exam_subject from public.school_exam_versions v join public.school_exam_uploads u on u.id=v.upload_id
  where u.id=p_id and u.status='approved' and u.rights_approved and u.technical_approved and u.material_role='question' and v.privacy_checked and v.ai_allowed for share;
  if not found then raise exception 'UNAVAILABLE';end if;
 end if;
 if p_lesson is not null then
  select u.metadata->>'subject' into lesson_subject from public.school_exam_uploads u
   where u.id=p_lesson and u.material_role='lesson' and u.owner_id=auth.uid()
   and u.status in ('quarantined','review_pending') for share;
  if not found or (p_id is not null and public.school_exam_subject_key(lesson_subject)<>public.school_exam_subject_key(exam_subject)) then raise exception 'UNAVAILABLE';end if;
 end if;
 if anchor_id is null then raise exception 'MISSING_SOURCE';end if;
 -- Phase 1 gates generation only. Never gate uploads, review, files or rewards.
 if regexp_replace(coalesce(exam_subject,lesson_subject,''),'[[:space:]]','','g')
    !~ '^(공통)?(국어|영어|수학)[ⅠⅡ12]?$' then raise exception 'SUBJECT_NOT_ENABLED';end if;
 opts=jsonb_build_object('mode',case when p_id is null then 'lesson' when p_lesson is null then 'exam' else 'combined' end,'lesson',p_lesson,'count',p_count,'level',p_level,'scope',coalesce(nullif(trim(p_scope),''),'전체'));
 insert into public.school_exam_jobs(student,upload_id,lesson_id,options) values(auth.uid(),anchor_id,p_lesson,opts)
 on conflict(student,upload_id,options) do nothing;
 select id into strict result from public.school_exam_jobs where student=auth.uid() and upload_id=anchor_id and options=opts;
 return result;
end $$;
create function public.school_exam_library()returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('title',u.metadata->>'exam_name','subject',u.metadata->>'subject','options',j.options-'lesson','status',j.status,
 'questions',case when j.status='ready' then j.questions end,'solutions',case when j.status='ready' then j.solutions end) order by j.created_at desc),'[]')
 from public.school_exam_jobs j join public.school_exam_uploads u on j.upload_id=u.id join public.school_exam_versions v on v.upload_id=u.id
 where j.student=auth.uid() and public.account_service_allowed()
 and (j.lesson_id is null or exists(select 1 from public.school_exam_uploads l join public.school_exam_versions lv on lv.upload_id=l.id where l.id=j.lesson_id and (j.status='hold' or (lv.ai_allowed and lv.privacy_checked and l.technical_approved))
  and l.owner_id=j.student and l.material_role='lesson' and l.status in ('quarantined','review_pending')))
 and (j.upload_id=j.lesson_id or (u.status='approved' and u.rights_approved and u.technical_approved and v.privacy_checked and v.ai_allowed))
$$;
revoke all on function public.school_exam_request(uuid,int,text,text,uuid),public.school_exam_library(),public.school_exam_index() from public;
grant execute on function public.school_exam_request(uuid,int,text,text,uuid),public.school_exam_library() to authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)values('school-exam-results','school-exam-results',false,20971520,array['application/pdf']);
create policy school_exam_results on storage.objects for select to authenticated using(bucket_id='school-exam-results' and exists(select 1 from jsonb_array_elements(public.school_exam_library()) f where name in (f->>'questions',f->>'solutions')));
create function public.school_result_cleanup() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.school_exam_erasure_jobs(bucket,path) select 'school-exam-results',p from unnest(array[old.questions,old.solutions])p where p is not null on conflict do nothing;
 return old;
end $$;
create trigger school_result_cleanup before delete on public.school_exam_jobs for each row execute function public.school_result_cleanup();
create function public.school_exam_check_publication() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.status='approved' and not exists(select 1 from public.school_exam_versions where upload_id=new.id and privacy_checked) then raise exception 'PRIVACY_REQUIRED';end if;
 if new.status='approved' and old.status is distinct from 'approved' then
  insert into public.school_exam_contribution_events(upload_id,actor_id,event_type,revision)values(new.id,new.owner_id,'eligible_'||new.material_role,new.revision) on conflict do nothing;
 end if;
 return new;
end $$;
create trigger publication before update of status on public.school_exam_uploads for each row execute function public.school_exam_check_publication();
commit;

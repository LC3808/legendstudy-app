-- Synthetic loopback-only dependencies; not a production migration.
create role anon;create role authenticated;create role service_role;
create schema auth;create schema account_private;create schema student_private;create schema storage;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql as $$select nullif(current_setting('test.uid',true),'')::uuid$$;
create table public.profiles(id uuid primary key references auth.users,display_name text,neis_office_code text,neis_school_code text);
create table public.admin_users(user_id uuid primary key references auth.users);
create table public.account_deletion_requests(subject_id uuid,state text);
create function public.admin_operator() returns boolean language sql as $$select exists(select 1 from public.admin_users where user_id=auth.uid())$$;
create function account_private.allowed(u uuid) returns boolean language sql as $$select u is not null and exists(select 1 from auth.users where id=u) and not exists(select 1 from public.account_deletion_requests where subject_id=u and state in ('DELETION_PENDING','ERASING'))$$;
create function account_private.lock_subject(u uuid) returns void language sql as $$select pg_advisory_xact_lock(hashtextextended(u::text,84612))$$;
create table student_private.school_display_cache(office_code text,school_code text,school_name text,source text,resolved_at timestamptz,primary key(office_code,school_code));
create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
insert into auth.users values('00000000-0000-4000-8000-000000000001'),('00000000-0000-4000-8000-000000000002'),('00000000-0000-4000-8000-000000000003');
insert into public.profiles select id,'학생'||right(id::text,1),'T10','100001' from auth.users;
insert into public.admin_users values('00000000-0000-4000-8000-000000000003');
insert into student_private.school_display_cache values('T10','100001','검수고등학교','NEIS',now()),('T10','100002','다른고등학교','NEIS',now());

create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text,name text);
alter table storage.objects enable row level security;
grant usage on schema storage to anon,authenticated;
grant select,insert,update,delete on storage.objects to anon,authenticated;
create policy fixture_broad on storage.objects for all to anon,authenticated using(true) with check(true);
insert into storage.objects(bucket_id,name) values('meal-photos','private.png'),('profile-avatars','existing.png');

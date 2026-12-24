-- Empty, disposable PG17 database only, with the prerequisite contract stubbed.
create role anon;
create role authenticated;
create schema auth;
create schema app96_private;
grant usage on schema app96_private to authenticated;
create table auth.users(id uuid primary key,deleted_at timestamptz);
create table app96_private.qa(owner_id uuid primary key references auth.users(id) on delete cascade);
alter table app96_private.qa enable row level security;
create table app96_private.m9_tags(id int);
create table public.account_deletion_requests(subject_id uuid primary key);
create function app96_private.erase() returns trigger language plpgsql as $$
begin delete from app96_private.qa where owner_id=old.subject_id; return old; end $$;
create trigger app96_erase after delete on public.account_deletion_requests for each row execute function app96_private.erase();
create function auth.uid() returns uuid language sql as $$select current_setting('test.uid',true)::uuid$$;
create function public.account_service_allowed() returns boolean language sql as $$select current_setting('test.locked',true) is distinct from 'yes'$$;
create function public.app96_grade_goal(uuid,integer,integer,integer,text,integer,integer,boolean) returns int language sql as $$select 1$$;
insert into auth.users values ('00000000-0000-0000-0000-000000000001',null),('00000000-0000-0000-0000-000000000002',null);
insert into app96_private.qa select id from auth.users order by id limit 1;
create table preserved(id int,points numeric);
insert into preserved values(1, 3.14);

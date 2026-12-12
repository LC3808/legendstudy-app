create role authenticated; create role anon;create schema auth;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('test.uid',true),'')::uuid$$;
create function public.account_service_allowed() returns boolean language sql stable as $$select coalesce(current_setting('test.allowed',true),'true')='true'$$;
grant usage on schema auth,public to authenticated;grant execute on function auth.uid() to authenticated;
insert into auth.users values('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');

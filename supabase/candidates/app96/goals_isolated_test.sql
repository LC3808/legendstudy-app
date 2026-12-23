-- psql in an empty disposable local database only.
\set ON_ERROR_STOP 1
create schema auth;
create table auth.users(id uuid primary key);
create table public.account_deletion_requests(subject_id uuid,phase text);
create function auth.uid() returns uuid language sql as $$select current_setting('test.uid')::uuid$$;
create function public.account_service_allowed() returns boolean language sql as $$select current_setting('test.enabled')::boolean$$;
\ir goals.sql
begin;
set local test.enabled='true';
set local test.uid='00000000-0000-4000-8000-000000000001';
insert into auth.users values(auth.uid()),('00000000-0000-4000-8000-000000000002');
insert into public.account_deletion_requests values(auth.uid(),'PERSONAL');
insert into app96_private.qa values(auth.uid());
set local role authenticated;
do $$
begin
 assert public.app96_study_goal()='{"revision":0}'::jsonb;
 assert public.app96_study_goal(0,45,300)->>'revision'='1';
 assert public.app96_study_goal(1,0,500)->>'revision'='2';
 assert public.app96_study_goal()->>'weekly_minutes'='500';
 assert not(public.app96_study_goal()?'owner_id');
 begin perform public.app96_study_goal(0,15,10); raise exception 'stale accepted'; exception when serialization_failure then null; end;
 begin perform public.app96_study_goal(2,1441,10); raise exception 'invalid accepted'; exception when invalid_parameter_value then null; end;
 begin perform 1 from app96_private.study_goal; raise exception 'table exposed'; exception when insufficient_privilege then null; end;
 perform set_config('test.enabled','false',true);
 begin perform public.app96_study_goal(); raise exception 'locked'; exception when insufficient_privilege then null; end;
 perform set_config('test.enabled','true',true);
 perform set_config('test.uid','00000000-0000-4000-8000-000000000002',true);
 begin perform public.app96_study_goal(); raise exception 'not QA'; exception when insufficient_privilege then null; end;
end$$;
reset role;
insert into app96_private.qa values(auth.uid());
set local role authenticated;
do $$begin assert public.app96_study_goal()='{"revision":0}'::jsonb; end$$;
reset role;
update public.account_deletion_requests set phase='STORAGE';
do $$begin
 assert not exists(select from app96_private.study_goal);
 assert not has_function_privilege('anon','public.app96_study_goal(integer,integer,integer)','execute');
end$$;
rollback;

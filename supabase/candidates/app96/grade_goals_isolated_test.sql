-- psql in an empty disposable local database only.
\set ON_ERROR_STOP 1
create schema auth;
grant usage on schema auth to authenticated;
create table auth.users(id uuid primary key);
create table public.account_deletion_requests(subject_id uuid,phase text);
create function auth.uid() returns uuid language sql as $$select current_setting('test.uid')::uuid$$;
create function public.account_service_allowed() returns boolean language sql as $$select current_setting('test.enabled')::boolean$$;
\ir goals.sql
\ir grade_goals.sql
begin;
set local test.enabled='true';
set local test.uid='00000000-0000-4000-8000-000000000001';
insert into auth.users values(auth.uid()),('00000000-0000-4000-8000-000000000002');
insert into public.account_deletion_requests values(auth.uid(),'PERSONAL');
insert into app96_private.qa values(auth.uid());
set local role authenticated;
do $$
declare u uuid:=auth.uid();
begin
 assert public.app96_grade_goal(u,5,2026,1,'수학')='{"revision":0}'::jsonb;
 assert public.app96_grade_goal(u,5,2026,1,'수학',0,280)->>'revision'='1';
 assert public.app96_grade_goal(u,5,2026,1,'수학',1,240)->>'revision'='2';
 assert public.app96_grade_goal(u,5,2026,1,'수학')->>'target_hundredths'='240';
 assert public.app96_grade_goal(u,9,2026,1,'수학')->>'revision'='0';
 assert public.app96_grade_goal(u,5,2026,1,'')->>'revision'='0';
 assert public.app96_grade_goal(u,5,2026,2,'수학')->>'revision'='0';
 begin perform public.app96_grade_goal(u,5,2026,1,'수학',1,225); raise exception 'stale'; exception when serialization_failure then null; end;
 begin perform public.app96_grade_goal(u,5,2026,1,'수학',2,501); raise exception 'range'; exception when invalid_parameter_value then null; end;
 begin perform public.app96_grade_goal(u,5,2026,1,'수학',2,null); raise exception 'implicit delete'; exception when invalid_parameter_value then null; end;
 assert public.app96_grade_goal(u,5,2026,1,'수학',2,null,true)->>'deleted'='true';
 assert public.app96_grade_goal(u,5,2026,1,'수학')->>'revision'='3';
 assert public.app96_grade_goal(u,5,2026,1,'수학',3,225)->>'revision'='4';
 begin perform 1 from app96_private.grade_goal; raise exception 'direct'; exception when insufficient_privilege then null; end;
 perform set_config('test.enabled','false',true);
 begin perform public.app96_grade_goal(u,5,2026,1,'수학'); raise exception 'locked'; exception when insufficient_privilege then null; end;
 perform set_config('test.enabled','true',true);
 perform set_config('test.uid','00000000-0000-4000-8000-000000000002',true);
 begin perform public.app96_grade_goal(auth.uid(),5,2026,1,'수학'); raise exception 'unlisted'; exception when insufficient_privilege then null; end;
end$$;
reset role;
insert into app96_private.qa values(auth.uid());
set local role authenticated;
do $$begin
 assert public.app96_grade_goal(auth.uid(),5,2026,1,'수학')->>'revision'='0';
 begin perform public.app96_grade_goal('00000000-0000-4000-8000-000000000001',5,2026,1,'수학'); raise exception 'wrong owner'; exception when insufficient_privilege then null; end;
end$$;
reset role;
do $$begin assert (select count(*) from app96_private.grade_goal)=4; end$$;
update public.account_deletion_requests set phase='STORAGE';
do $$begin
 assert not exists(select from app96_private.grade_goal);
 assert not has_function_privilege('anon','public.app96_grade_goal(uuid,integer,integer,integer,text,integer,integer,boolean)','execute');
end$$;
rollback;

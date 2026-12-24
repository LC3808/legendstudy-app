-- General-service policy rehearsal for d4_fixture only. Excluded from every
-- installer. Use a clean synthetic D4 clone, never connect to a real project.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
 or (select count(*) from auth.users)<>2
 or exists(select from auth.users where id not in
 ('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002'))
 or exists(select from app96_private.qa) or exists(select from app96_private.d2_follow)
 or position('qa.allowed' in pg_get_functiondef('public.account_service_allowed()'::regprocedure))=0
 then raise exception 'EMPTY_LOCAL_FIXTURE_REQUIRED'; end if;
end$$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000002';
insert into app96_private.qa(owner_id) values('00000000-0000-0000-0000-000000000001');
do $$begin
 begin perform public.app96_study_goal();raise exception 'early admission';exception when insufficient_privilege then null;end;
 begin perform public.admissions_progress('{"action":"recent"}');raise exception 'early admission';exception when insufficient_privilege then null;end;
end$$;

-- Keep QA identity private. Model eligibility as a separate, server-assigned
-- membership. No client grants, bulk enrollment, subscription or PDF override.
create table app96_private.d4_test_members(owner_id uuid primary key references auth.users(id) on delete cascade);
alter table app96_private.d4_test_members enable row level security;
revoke all on app96_private.d4_test_members from public,anon,authenticated;
insert into app96_private.d4_test_members select owner_id from app96_private.qa;
alter table app96_private.d2_follow
 add constraint d4_test_fk foreign key(owner_id) references app96_private.d4_test_members(owner_id) on delete cascade;
alter table app96_private.d2_follow drop constraint d2_follow_owner_id_fkey;

do $policy$
declare f record; n int:=0; code text;
begin
 for f in select oid,proname from pg_proc where pronamespace='app96_private'::regnamespace
  and proname in ('goal','grade_target','d4_save','d4_score','d4_progress','m9','m9_session','m9_pdf','related_allowed','erase')
 loop
  code:=pg_get_functiondef(f.oid);
  if code not like '%app96_private.qa%' then raise exception 'unexpected gate'; end if;
  if f.proname='erase' then
   code:=replace(code,'delete from app96_private.qa where owner_id=old.subject_id;',
     'delete from app96_private.d4_test_members where owner_id=old.subject_id;
      delete from app96_private.qa where owner_id=old.subject_id;');
  else
   code:=replace(code,'app96_private.qa','app96_private.d4_test_members');
  end if;
  execute code;
  n:=n+1;
 end loop;
 if n<>10 then raise exception 'contract changed'; end if;
 -- Rehearse only real goal RPC bodies. Other C endpoints are stubs in this fixture.
 for f in select oid from pg_proc where pronamespace='public'::regnamespace
  and proname in ('admissions_goal_save','admissions_goal_delete')
 loop
  code:=pg_get_functiondef(f.oid);
  execute replace(code,'if auth.uid() is distinct from ''00000000-0000-0000-0000-000000000001''::uuid then',
    'if not exists(select from app96_private.d4_test_members m where m.owner_id=auth.uid()) then');
 end loop;
end $policy$;
do $$begin
 begin perform public.app96_study_goal();raise exception 'unassigned';exception when insufficient_privilege then null;end;
end$$;
insert into app96_private.d4_test_members values('00000000-0000-0000-0000-000000000002');
set local role authenticated;
do $$declare
 uid uuid:='00000000-0000-0000-0000-000000000002';
 other_id uuid:='00000000-0000-0000-0000-000000000001';
 g uuid:=gen_random_uuid(); uni uuid:='b401cc24-dd17-575e-8ac6-0fd8c9c8405d';
begin
 assert public.app96_study_goal(0,45,300)->>'revision'='1';
 assert public.app96_grade_goal(uid,5,2026,1,'수학')->>'revision'='0';
 begin perform public.app96_grade_goal(other_id,5,2026,1,'수학');raise exception 'other grade';exception when insufficient_privilege then null;end;
 assert jsonb_array_length(public.admissions_score(jsonb_build_object('university_id',uni))->'rules')>0;
 assert public.admissions_goal_save(g,0,uni,2026,null,null,null,'{}')->>'revision'='1';
 assert public.admissions_progress('{"action":"recent"}')->'items'='[]';
 assert public.app96_m9_pdf_allowed(gen_random_uuid()) is false;
 begin perform public.app96_m9(other_id,gen_random_uuid());raise exception 'other attempt';exception when insufficient_privilege then null;end;
 perform set_config('qa.allowed','false',true);
 begin perform public.app96_study_goal();raise exception 'locked';exception when insufficient_privilege then null;end;
 assert not public.app96_m9_pdf_allowed(gen_random_uuid());
 perform set_config('qa.allowed','true',true);
 perform set_config('qa.owner',other_id::text,true);
 assert public.app96_study_goal()->>'revision'='0';
end$$;
reset role;
do $$begin
 assert (select count(*) from app96_private.qa)=1 and (select count(*) from app96_private.d4_test_members)=2;
 assert not has_function_privilege('anon','public.admissions_progress(jsonb)','execute');
 assert not has_table_privilege('authenticated','app96_private.d4_test_members','select,insert,update,delete');
end$$;
insert into public.account_deletion_requests values('00000000-0000-0000-0000-000000000002','PERSONAL');
update public.account_deletion_requests set phase='STORAGE' where subject_id='00000000-0000-0000-0000-000000000002';
do $$begin
 assert (select count(*) from app96_private.d4_test_members)=1;
 assert not exists(select from app96_private.study_goal);
end$$;
rollback;

-- Disposable isolated clone only. Invoke with -v d6off=... -v d5off=...
\set ON_ERROR_STOP on
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only';end if;
 assert (select count(*) from app96_private.campus_delta)=28;
 assert (select count(*) from public.admission_campuses)=36;
end $$;
set qa.owner='00000000-0000-0000-0000-000000000001';
set qa.allowed='true';
insert into app96_private.qa(owner_id) values(auth.uid()) on conflict do nothing;
create temp table test_sites as
 select c.id,c.university_id,d.id is not null added,u.is_active from public.admission_campuses c
 join public.universities u on u.id=c.university_id left join app96_private.campus_delta d on d.id=c.id;
grant select on test_sites to authenticated;
create function pg_temp.seen(enabled boolean) returns void language plpgsql as $$
declare c record; expected boolean;
begin
 for c in select * from test_sites loop
   expected:=c.is_active and (not c.added or enabled);
   assert (public.admissions_search('',2028,false,0,c.university_id,c.id)<>'[]'::jsonb)=expected,c.id::text;
   assert coalesce(public.admissions_university_detail(c.university_id,2028)->'campuses' @>
    jsonb_build_array(jsonb_build_object('campus_id',c.id)),false)=expected,c.id::text;
 end loop;
end$$;
set role authenticated;
select pg_temp.seen(true);
do $$declare s record;begin
 select * into strict s from test_sites where added order by id limit 1;
 assert public.admissions_goal_save('00000000-0000-0000-0000-000000000077',0,s.university_id,2028,s.id,null,null,'{}')->>'revision'='1';
end$$;
set qa.allowed='false';
select pg_temp.seen(false);
set qa.allowed='true';
set qa.owner='00000000-0000-0000-0000-000000000002';
select pg_temp.seen(false);
set qa.owner='00000000-0000-0000-0000-000000000001';
reset role;
create temp table records as select * from public.admissions_goals;
\i :d6off
set role authenticated;
select pg_temp.seen(true);
reset role;
\i :d5off
set role authenticated;
select pg_temp.seen(false);
do $$declare s record;begin
 for s in select * from test_sites where added loop
   begin
     perform public.admissions_goal_save(gen_random_uuid(),0,s.university_id,2028,s.id,null,null,'{}');
     raise exception 'new selection after withdrawal';
   exception when raise_exception then if sqlerrm<>'INVALID_SCOPE' then raise;end if;end;
 end loop;
end $$;
reset role;
do $$begin
 assert not exists(table records except table public.admissions_goals);
 assert not exists(table public.admissions_goals except table records);
 assert (select count(*) from public.admission_campuses)=36;
end $$;

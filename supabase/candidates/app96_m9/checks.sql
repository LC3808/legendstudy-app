-- Synthetic fixture only, executed by verify.py on an isolated socket.
do $$begin
 if session_user <> 'localqa' or inet_server_addr() is not null
    or current_setting('listen_addresses') <> '' then
   raise exception 'Disposable local cluster required';
 end if;
end$$;
begin;
do $$begin
 assert (select count(*) from app96_private.m9_ready)=96;
 assert not has_function_privilege('anon','public.app96_m9(uuid,uuid,uuid,uuid,integer,uuid,text)','execute');
 assert not has_table_privilege('authenticated','app96_private.m9_practice','select');
end$$;
set role authenticated;
set qa.owner='00000000-0000-0000-0000-000000000001';
set qa.allowed='true';
do $$
declare
 me uuid:='00000000-0000-0000-0000-000000000001';
 other uuid:='00000000-0000-0000-0000-000000000002';
 attempt uuid:='00000000-0000-0000-0000-000000000006';
 src uuid:='182f8356-6e29-564c-b7bc-da5350d476ab';
 dest uuid:='c069d14b-3682-5733-89b2-e2d910adfe5f';
 req uuid:=gen_random_uuid(); x jsonb; r jsonb; rev text;
begin
 begin perform public.app96_m9(other,attempt); raise exception 'cross owner'; exception when insufficient_privilege then null; end;
 perform set_config('qa.owner',other::text,true);
 begin perform public.app96_m9(other,attempt); raise exception 'non QA'; exception when insufficient_privilege then null; end;
 perform set_config('qa.owner',me::text,true);
 perform set_config('qa.allowed','false',true);
 begin perform public.app96_m9(me,attempt); raise exception 'locked'; exception when insufficient_privilege then null; end;
 perform set_config('qa.allowed','true',true);
 x:=public.app96_m9(me,attempt); rev:=x->>'revision';
 assert x->>'state'='ready' and (x->>'tests')::int=2 and x::text not like '%accepted_answers%';
 assert exists(select from jsonb_array_elements(x->'items') i,jsonb_array_elements(i->'related') j
               where i->>'question_id'=src::text and j->>'question_id'=dest::text and j->>'fresh'='true');
 begin perform public.app96_m9(me,attempt,src,gen_random_uuid(),1,req,rev); raise exception 'unrelated'; exception when insufficient_privilege then null; end;
 begin perform public.app96_m9(me,attempt,src,dest,1,req,'stale'); raise exception 'revision'; exception when invalid_parameter_value then null; end;
 begin perform public.app96_m9(me,attempt,src,dest,6,req,rev); raise exception 'invalid'; exception when invalid_parameter_value then null; end;
 r:=public.app96_m9(me,attempt,src,dest,1,req,rev);
 assert r=public.app96_m9(me,attempt,src,dest,1,req,rev);
 begin perform public.app96_m9(me,attempt,src,dest,2,req,rev); raise exception 'reused'; exception when invalid_parameter_value then null; end;
 assert (public.app96_m9(me,attempt,src,dest,(r->'accepted'->>0)::int,gen_random_uuid(),rev)->>'correct')::boolean;
 perform public.app96_m9(me,attempt,src,src,1,gen_random_uuid(),rev);
end$$;
reset role;
do $$begin
 assert (select count(*) from app96_private.m9_practice)=3;
 assert (select count(*) from public.mock_exam_attempts)=3;
end$$;
select public.app96_m9('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000006');
insert into account_deletion_requests values('00000000-0000-0000-0000-000000000001','PERSONAL');
update account_deletion_requests set phase='STORAGE'
 where subject_id='00000000-0000-0000-0000-000000000001' and phase='PERSONAL';
do $$begin assert not exists(select from app96_private.m9_practice);end$$;
rollback;

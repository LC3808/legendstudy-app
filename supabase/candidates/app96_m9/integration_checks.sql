-- Run only after integration.py, on the test socket. All test writes roll back.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
   raise exception 'Disposable test cluster required'; end if;
end$$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
do $$
declare
 me uuid:=auth.uid(); other uuid:='00000000-0000-0000-0000-000000000002';
 a uuid:='00000000-0000-0000-0000-000000000006';
 src uuid:='315e1d27-46d6-5931-a8fe-fadd07c74d21';
 rev text:='m9-20261223.2'; batch uuid:=gen_random_uuid(); req uuid; dest uuid;
 s jsonb; r jsonb; x jsonb; i int; score int; num app96_private.m9_ready;
begin
 assert not has_function_privilege('anon','public.app96_m9_pdf_allowed(uuid)','execute');
 assert not has_table_privilege('authenticated','app96_private.m9_usage','select');
 assert not public.app96_m9_pdf_allowed(gen_random_uuid());
 assert public.app96_m9_pdf_allowed((select (tag->>'paper_id')::uuid from app96_private.m9_ready where id=src));
 perform set_config('qa.allowed','false',true);
 begin perform public.app96_m9_session(me,a,rev,'start',batch,src,p_size=>3); raise exception 'locked'; exception when insufficient_privilege then null; end;
 perform set_config('qa.allowed','true',true);
 begin perform public.app96_m9_session(other,a,rev,'start',batch,src,p_size=>3); raise exception 'other owner'; exception when insufficient_privilege then null; end;
 perform set_config('qa.owner',other::text,true);
 begin perform public.app96_m9_session(other,a,rev,'start',batch,src,p_size=>3); raise exception 'non QA'; exception when insufficient_privilege then null; end;
 perform set_config('qa.owner',me::text,true);
 insert into app96_private.qa values(other);
 perform set_config('qa.owner',other::text,true);
 begin perform public.app96_m9(other,a); raise exception 'wrong owner'; exception when insufficient_privilege then null; end;
 perform set_config('qa.owner',me::text,true);
 x:=public.app96_m9(me,a);
 assert (x->>'tests')::int=4 and (x->>'total')::int=180 and (x->>'covered')::int=98;
 assert x::text not like '%accepted_answers%';
 assert not exists(select from jsonb_array_elements(x->'groups') g
   where g->>'axis'='교차' and ((g->>'tests')::int<2 or (g->>'n')::int<3));
 assert not exists(select from jsonb_array_elements(x->'groups') g where
   (g->>'n')::int<>(select count(distinct q) from jsonb_array_elements(g->'trend') t
    cross join lateral jsonb_array_elements_text(t->'ids') q));
 assert exists(select from jsonb_array_elements(x->'groups') g where g->>'axis'='교차');
 begin perform public.app96_m9_session(me,a,rev,'start',batch,src,p_size=>4); raise exception 'size'; exception when invalid_parameter_value then null; end;
 begin perform public.app96_m9_session(me,a,'expired','start',batch,src,p_size=>5); raise exception 'stale'; exception when insufficient_privilege then null; end;
 s:=public.app96_m9_session(me,a,rev,'start',batch,src,p_size=>5);
 assert (s->>'done')::int=0 and (select count(distinct q->>'question_id') from jsonb_array_elements(s->'questions') q)=5;
 assert s=public.app96_m9_session(me,a,rev,'start',batch,src,p_size=>5);
 dest:=(s->'questions'->1->>'question_id')::uuid;
 begin perform public.app96_m9_session(me,a,rev,'submit',gen_random_uuid(),src,dest,batch,null,1);
 raise exception 'skipped step'; exception when invalid_parameter_value then null; end;
 for i in 0..4 loop
   dest:=(s->'questions'->i->>'question_id')::uuid;
   req:=gen_random_uuid();
   select accepted_answers[1] into score from app96_private.m9_ready where id=dest;
   r:=public.app96_m9_session(me,a,rev,'submit',req,src,dest,batch,null,score);
   assert (r->>'correct')::boolean and (r->'set'->>'done')::int=i+1;
   assert r=public.app96_m9_session(me,a,rev,'submit',req,src,dest,batch,null,score);
   begin perform public.app96_m9_session(me,a,rev,'submit',req,src,dest,batch,null,score+1);
     raise exception 'changed retry'; exception when invalid_parameter_value then null; end;
 end loop;
 x:=public.app96_m9(me,a);
 assert (x->'sets'->0->>'hits')::int=5;
 assert exists(select from jsonb_array_elements(x->'growth') g where g->>'related'='true' and (g->>'hits')::int=5);
 assert (select count(*) from public.mock_exam_attempts)=5;
 assert (select count(*) from app96_private.m9_practice)=5;
 assert (select events from app96_private.m9_usage where action='completed' and axis='전체')=1;
 select * into strict num from app96_private.m9_ready where answer_type='numeric' order by id limit 1;
 a:=gen_random_uuid();
 insert into public.mock_exam_attempts values(a,me,(num.tag->>'exam_subject_id')::uuid,now(),num.key_id,30);
 insert into public.mock_exam_answers values(a,num.id,null,false,num.points,0);
 begin perform public.app96_m9(me,a,num.id,num.id,1000,gen_random_uuid(),rev);
   raise exception 'numeric range'; exception when invalid_parameter_value then null; end;
 assert (public.app96_m9(me,a,num.id,num.id,num.accepted_answers[1]::int,gen_random_uuid(),rev)->>'correct')::boolean;
 insert into public.account_deletion_requests values(me,'PERSONAL');
 update public.account_deletion_requests set phase='STORAGE' where subject_id=me and phase='PERSONAL';
 assert not exists(select from app96_private.m9_practice where owner_id=me);
 assert not exists(select from app96_private.m9_sets where owner_id=me);
 assert not exists(select from app96_private.m9_actions where owner_id=me);
end$$;
rollback;

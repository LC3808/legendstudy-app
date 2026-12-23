-- After integration_v3.py, in the isolated socket cluster only.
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
 rev text:='m9-20261223.3'; batch uuid; req uuid; dest uuid;
 s jsonb; r jsonb; x jsonb; i int; score int; tier text; act text; size int;
begin
 assert (select count(*) from app96_private.m9_ready where tag?'link_revision'
    and tag->>'source_revision'<>rev)=67;
 assert not has_table_privilege('authenticated','app96_private.m9_links','select');
 assert not has_function_privilege('anon','public.app96_m9_session(uuid,uuid,text,text,uuid,uuid,uuid,uuid,int,int)','execute');
 update material_download_private.permissions set state='BLOCKED' where resource_id='43b0d89d-629d-568c-aaa3-66c49c93f5d6';
 assert not public.app96_m9_pdf_allowed('43b0d89d-629d-568c-aaa3-66c49c93f5d6');
 assert not exists(select from app96_private.m9_ready where tag->>'paper_id'='43b0d89d-629d-568c-aaa3-66c49c93f5d6');
 perform set_config('qa.allowed','false',true);
 begin perform public.app96_m9_session(me,a,rev,'start_b',gen_random_uuid(),src,p_size=>3);
 raise exception 'locked'; exception when insufficient_privilege then null; end;
 perform set_config('qa.allowed','true',true);
 perform set_config('qa.owner',other::text,true);
 begin perform public.app96_m9_session(other,a,rev,'start_c',gen_random_uuid(),src,p_size=>3);
 raise exception 'non QA'; exception when insufficient_privilege then null; end;
 insert into app96_private.qa values(other);
 begin perform public.app96_m9_session(other,a,rev,'start_b',gen_random_uuid(),src,p_size=>3);
 raise exception 'wrong owner'; exception when insufficient_privilege then null; end;
 perform set_config('qa.owner',me::text,true);
 x:=public.app96_m9(me,a);
 assert (x->>'tests')::int=4 and (x->>'total')::int=180 and (x->>'covered')::int=112;
 assert x::text not like '%accepted_answers%';
 assert not exists(select from jsonb_array_elements(x->'groups') g where
   (g->>'n')::int<>(select count(distinct q) from jsonb_array_elements(g->'trend') t
    cross join lateral jsonb_array_elements_text(t->'ids') q));
 begin perform public.app96_m9_session(me,a,rev,'start_c',gen_random_uuid(),src,p_size=>5);
 raise exception 'padded set'; exception when invalid_parameter_value then null; end;
 foreach tier in array array['A','B','C'] loop
   act:=case tier when 'A' then 'start' when 'B' then 'start_b' else 'start_c' end;
   size:=case tier when 'B' then 5 else 3 end;
   batch:=gen_random_uuid();
   s:=public.app96_m9_session(me,a,rev,act,batch,src,p_size=>size);
   assert s->>'tier'=tier and s->>'purpose'<>'';
   assert (select count(distinct q->>'question_id') from jsonb_array_elements(s->'questions') q
     where q->>'tier'=tier and q->>'purpose'=s->>'purpose' and q->>'reason'<>'')=size;
   assert s=public.app96_m9_session(me,a,rev,act,batch,src,p_size=>size);
   begin perform public.app96_m9_session(me,a,rev,case tier when 'A' then 'start_b' else 'start' end,batch,src,p_size=>size);
   raise exception 'tier changed'; exception when invalid_parameter_value then null; end;
   for i in 0..size-1 loop
     dest:=(s->'questions'->i->>'question_id')::uuid;
     req:=gen_random_uuid();
     select accepted_answers[1] into score from app96_private.m9_ready where id=dest;
     r:=public.app96_m9_session(me,a,rev,'submit',req,src,dest,batch,null,score);
     assert (r->>'correct')::boolean and (r->'set'->>'done')::int=i+1;
     assert r=public.app96_m9_session(me,a,rev,'submit',req,src,dest,batch,null,score);
   end loop;
 end loop;
 perform public.app96_m9(me,a,src,dest,score,gen_random_uuid(),rev);
 x:=public.app96_m9(me,a);
 assert (select count(*) from app96_private.m9_practice)=12;
 assert exists(select from jsonb_array_elements(x->'growth') g where g->>'related'='true' and (g->>'hits')::int=11);
 assert (select count(*) from public.mock_exam_attempts)=5;
 assert (select events from app96_private.m9_usage where action='completed' and axis='전체')=3;
end$$;
create or replace function app96_private.related_allowed(u uuid) returns boolean language sql as $$select false$$;
do $$
declare
 a uuid:='00000000-0000-0000-0000-000000000006';
 src uuid:='315e1d27-46d6-5931-a8fe-fadd07c74d21'; x jsonb; rev text:='m9-20261223.3';
begin
 x:=public.app96_m9(auth.uid(),a);
 assert x->'sets'='[]' and not exists(select from jsonb_array_elements(x->'items') i
   where i->'related'<>'[]' or i->'alternatives'<>'{"B":[],"C":[]}');
 begin perform public.app96_m9_session(auth.uid(),a,rev,'start_c',gen_random_uuid(),src,p_size=>3);
 raise exception 'disabled'; exception when invalid_parameter_value then null; end;
 assert public.app96_m9(auth.uid(),a,src,src,1,gen_random_uuid(),rev)->>'state'='graded';
 assert (select count(*) from app96_private.m9_sets)=3;
end$$;
rollback;

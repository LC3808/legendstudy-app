-- Disposable fixture only. One combined journey, no new M9 classifications.
\set ON_ERROR_STOP on
begin;
do $$begin if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null then raise exception 'local only'; end if; end $$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
create temporary table evidence(step text,data jsonb);
do $$
declare
 u uuid:=auth.uid(); uni uuid:='b401cc24-dd17-575e-8ac6-0fd8c9c8405d';
 gid uuid:=gen_random_uuid(); cid uuid:=gen_random_uuid(); exam uuid:=gen_random_uuid();
 rev text:='m9-20261223.4'; src uuid:='315e1d27-46d6-5931-a8fe-fadd07c74d21';
 att uuid:='00000000-0000-0000-0000-000000000006'; batch uuid:=gen_random_uuid(); dest uuid;
 r jsonb; x jsonb; q jsonb; a jsonb; b jsonb; m jsonb; i int; answer int;
 v jsonb:='{"confirmed":1,"semester":0,"absences":1,"service":15}';
 follow jsonb; fact jsonb; prev numeric;
begin
 insert into public.universities values(uni,'경희대학교',true);
 insert into public.admission_units values('786fd671-737e-5fa7-b9cf-f13bd875596e',uni,null,2026,'국어국문학과',true);
 insert into public.admission_tracks values('27c5b80b-ab7c-59c4-9805-7544fdff9b14','786fd671-737e-5fa7-b9cf-f13bd875596e','학생부교과(지역균형전형)',true);
 perform public.admissions_goal_save(gid,0,uni,2026,null,'786fd671-737e-5fa7-b9cf-f13bd875596e',null,'{27c5b80b-ab7c-59c4-9805-7544fdff9b14}');
 insert into public.internal_grade_records values(u,cid,1,false);
 insert into public.internal_grade_revisions(user_id,id,revision,context,"values")
 values(u,cid,1,'{"entry_year":2023,"curriculum":"2015","grade":1,"semester":1}',
 '{"scheme":"rank9","subject_group":"수학","subject_name":"수학","rank_grade":3,"units":4}');
 insert into public.manual_mock_scores select u,gen_random_uuid(),1,exam,s,g,null,null,'confirmed',now(),2025
   from (values ('국어',3),('수학',3),('영어',4),('한국사',3)) t(s,g);
 select rule into strict r from app96_private.d2_rules where id='khu-2026-human';
 follow:=jsonb_build_object('action','follow','goal_id',gid,'goal_revision',1,'rule_id',r->>'id',
   'revision',r->>'revision','confirmed',true,'inputs',v);
 q:=jsonb_build_object('rule_id',r->>'id','university_id',uni,'values',
   app96_private.d2_inputs(u,r,v)->'values'||jsonb_build_object('department',1),
   'scenario',jsonb_build_object('g_math',2));
 a:=public.admissions_score(q);
 assert a#>>'{scenario,minimum,status}'='met';
 assert jsonb_array_length(a->'benchmarks')=0;
 q:=jsonb_set(q,'{values}',((q->'values')-array['exam_kind','g_ko','g_en','g_math','history'])||'{"exam_kind":"manual"}')||'{"unit_id":"786fd671-737e-5fa7-b9cf-f13bd875596e"}'::jsonb;
 q:=jsonb_set(q,'{scenario}','{"courses":[{"scale":9,"subject":"수학","year":1,"term":1,"name":"수학","kind":"rank","grade":2,"credits":4}]}');
 a:=public.admissions_score(q);
 assert (a#>>'{scenario,delta}')::numeric=39.2;
 assert jsonb_array_length(a->'benchmarks')=2;
 insert into evidence values('school',jsonb_build_object('request',q,'response',a));
 q:='{"rule_id":"khu-2026-indicators","university_id":"b401cc24-dd17-575e-8ac6-0fd8c9c8405d","values":{"department":0,"exam_year":2025,"exam_kind":"csat","english":2,"ko":92,"math":89}}';
 a:=public.admissions_score(q);
 assert jsonb_array_length(a->'benchmarks')>=2;
 insert into evidence values('exam',jsonb_build_object('request',q,'response',a));
 assert public.admissions_score(q||'{"unit_id":"wrong"}') ->'benchmarks'='[]';
 b:=public.admissions_progress(follow);
 assert b#>>'{items,0,latest,comparison}'='true';
 assert b#>>'{items,0,latest,score}' is not null,'missing first';
 prev:=(b#>>'{items,0,latest,score}')::numeric;
 perform public.admissions_progress(follow);
 assert (select count(*) from app96_private.d2_history)=1;
 begin perform public.admissions_progress(follow||'{"scenario":{"english":1}}');raise exception 'scenario persisted';
 exception when raise_exception then if sqlerrm<>'D2_REQUEST' then raise;end if;end;
 x:=public.app96_m9(u,att);
 assert (x->>'tests')::int=4 and jsonb_array_length(x->'groups')>0;
 m:=public.app96_m9_session(u,att,rev,'start',batch,src,p_size=>3);
 for i in 0..2 loop
   dest:=(m->'questions'->i->>'question_id')::uuid;
   perform public.app96_m9_session(u,att,rev,'open',gen_random_uuid(),src,dest,batch);
   select accepted_answers[1] into strict answer from app96_private.m9_ready where id=dest;
   a:=public.app96_m9_session(u,att,rev,'submit',gen_random_uuid(),src,dest,batch,null,answer);
   assert (a->>'correct')::boolean and (a#>>'{set,done}')::int=i+1;
   assert public.app96_m9_session(u,att,rev,'solution',gen_random_uuid(),src,dest,batch)->>'state'='recorded';
 end loop;
 a:=public.app96_m9(u,att);
 assert a->'overall'=x->'overall' and jsonb_array_length(a->'growth')>0;
 assert (select count(*) from app96_private.m9_practice)=3;
 assert (select count(*) from app96_private.d2_history)=1;
 insert into public.internal_grade_revisions(user_id,id,revision,context,"values")
 select user_id,id,2,context,"values"||'{"rank_grade":2}' from public.internal_grade_revisions;
 update public.internal_grade_records set revision=2 where id=cid;
 insert into public.manual_mock_scores select user_id,gen_random_uuid(),1,'00000000-0000-0000-0000-000000000098',
   subject_label,case when subject_label='수학' then 2 else student_grade end,null,null,'confirmed',now()+interval '1 day',2025
   from public.manual_mock_scores;
 b:=public.admissions_progress('{"action":"recent"}');
 assert (b#>>'{items,0,latest,score}')::numeric>prev and b#>>'{items,0,latest,minimum}'='met','not refreshed';
 assert (select count(*) from app96_private.d2_history)=2;
 insert into evidence values('recent',b);
 perform set_config('qa.owner','00000000-0000-0000-0000-000000000002',true);
 begin perform public.admissions_progress('{"action":"recent"}');raise exception 'non QA';
 exception when insufficient_privilege then null;end;
 insert into app96_private.qa values(auth.uid());
 assert public.admissions_progress('{"action":"recent"}')->'items'='[]';
 begin perform public.admissions_progress(follow);raise exception 'wrong account';
 exception when no_data_found then null;end;
 perform set_config('qa.owner',u::text,true);
 update public.internal_grade_records set deleted=true where id=cid;
 assert (select count(*) from app96_private.d2_history)=0;
 assert public.admissions_progress('{"action":"recent"}')#>>'{items,0,pending}'='true';
 perform public.admissions_goal_delete(gid,1);
 assert not exists(select from app96_private.d2_follow);
 assert (select count(*) from public.mock_exam_attempts)=5;
 assert not has_function_privilege('anon','public.admissions_progress(jsonb)','execute');
 assert not exists(select from pg_proc where pronamespace='app96_private'::regnamespace and
    (left(proname,3)='d2_' or proname in ('x27','x28','special','special_minimum','x28_minimum'))
    and proname not in ('d2_score','d2_progress') and has_function_privilege('authenticated',oid,'execute'));
end $$;
select jsonb_object_agg(step,data) from evidence;
rollback;

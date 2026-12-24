-- Disposable clone only, preceding fixtures supply a mock attempt & QA gate.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
 then raise exception 'local only'; end if;
end $$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
set local qa.allowed='true';
insert into app96_private.qa(owner_id) values(auth.uid());
do $$declare
 c uuid; uid uuid; i int; rid uuid;
begin
 select university_id,id into strict uid,c from public.admission_campuses where name='강릉';
 perform set_config('qa.site',c::text,true);
 perform set_config('qa.uni',uid::text,true);
 for i in 0..5 loop
  rid:=gen_random_uuid();
  insert into public.internal_grade_records values(auth.uid(),rid,1,false);
  insert into public.internal_grade_revisions(user_id,id,revision,context,"values") values(auth.uid(),rid,1,
   jsonb_build_object('entry_year',case when i<5 then 2022 else 2025 end,
     'grade',case when i<5 then 1+i/2 else 1 end,'semester',case when i<5 then 1+i%2 else 1 end,
     'curriculum',case when i<5 then '2015' else '2022' end),
   jsonb_build_object('scheme',case when i<5 then 'rank9' else 'rank5' end,'category','general',
   'subject_group','수학','subject_name','수학','rank_grade',2,'credits',3,'achievement','A'));
 end loop;
end $$;
insert into public.mock_exam_result_snapshots(user_id,attempt_id,exam_id,subject_label,submitted_at,actual_grade)
 select auth.uid(),gen_random_uuid(),'db699954-c405-5c0e-a0d3-2804b1547c4e',s,'2026-09-02',3
 from unnest(array['국어','영어','수학']) s;
set local role authenticated;
do $$declare
 c uuid:=current_setting('qa.site')::uuid; uid uuid:=current_setting('qa.uni')::uuid;
 gid uuid:='00000000-0000-0000-0000-000000000055'; goal jsonb; req jsonb; a jsonb;
begin
 goal:=jsonb_build_object('university_id',uid,'year',2028,'campus_id',c);
 assert public.admissions_score(goal||'{"action":"units"}')->'units'?'치의예과';
 assert public.admissions_goal_save(gid,0,uid,2028,c,null,'치의예과','{}')->>'revision'='1';
 goal:=goal||'{"manual_unit":"치의예과","track_ids":[]}';
 assert jsonb_array_length(public.admissions_score(goal)->'rules')>=6;
 assert public.admissions_score(goal||'{"manual_unit":"간호학과"}')->'rules'='[]';
 req:=goal||'{"rule_id":"d5gn-8","values":{"ko":90,"math":80,"inq2":84,"english":2,"g_ko":3,"g_math":3,"g_inq1":2,"g_inq2":5,"exam_kind":"manual"},"scenario":{"math":90}}';
 a:=public.admissions_score(req);
 assert a#>>'{actual,minimum,status}'='met' and (a#>>'{actual,score}')::numeric=862
  and (a#>>'{scenario,delta}')::numeric=35, a::text;
 a:=public.admissions_score((req||'{"rule_id":"d5gn-9"}')#-'{values,g_inq1}');
 assert a#>>'{actual,minimum,status}'='unmet',a::text;
 req:='{"action":"follow","goal_id":"00000000-0000-0000-0000-000000000055","goal_revision":1,
 "rule_id":"d5region-p28-476-4-5","revision":"d-20261224.5","confirmed":true,
 "inputs":{"absences":0,"late":0,"confirmed":1}}';
 a:=public.admissions_progress(req);
 assert (a#>>'{items,0,latest,score}')::numeric=973, a::text;
end$$;
commit;

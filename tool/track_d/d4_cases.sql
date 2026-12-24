-- Only on the synthetic D4 chain. No real account or network.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only'; end if;
end$$;
insert into app96_private.qa(owner_id) values('00000000-0000-0000-0000-000000000001');
insert into public.admissions_goals(user_id,id,revision,university_id,year,track_ids)
values('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000033',1,'e4eba5ae-bd18-585a-a8f2-dac786aff1d0',2027,'{}');
insert into public.mock_exam_result_snapshots(user_id,attempt_id,exam_id,subject_label,submitted_at,actual_grade)
 values('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000034',
 '00000000-0000-0000-0000-000000000035','영어',now(),2);
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
do $$declare r jsonb; req jsonb; mark jsonb; res jsonb; ref jsonb; idx int; total int:=0;
begin
 for r in select rule from app96_private.d4_added loop
  req:=jsonb_build_object('university_id',r->'university_id','rule_id',r->'id','values','{}'::jsonb);
  res:=public.admissions_score(req);
  if res#>>'{rule,id}' is distinct from r->>'id' then raise exception 'missing %',r->>'id'; end if;
  if not r?'basis_kind' then continue; end if;
  idx:=0;
  for ref in select * from jsonb_array_elements(r->'benchmarks') loop
   mark:=jsonb_build_object('department',idx,'same_basis',1,'exam_kind',r->>'basis_kind','mean',2.01);
   if r->>'basis_kind'='csat' then mark:=mark||'{"exam_year":2025,"mean":90.25}'; end if;
   req:=req||jsonb_build_object('values',mark);
   res:=public.admissions_score(req)->'benchmarks';
   if jsonb_array_length(res) is distinct from jsonb_array_length(ref->'metrics')
    or exists(select from jsonb_array_elements(res) m where m->'mine' is distinct from mark->'mean'
     or m->>'basis' is distinct from ref->>'basis'
     or (m->>'delta')::numeric<>(mark->>'mean')::numeric-(m->>'value')::numeric)
    then raise exception 'comparison % %',r->>'id',idx; end if;
   total:=total+jsonb_array_length(res);
   idx:=idx+1;
  end loop;
  if public.admissions_score(jsonb_set(req,'{values,same_basis}','0'))->'benchmarks'<>'[]'
  or public.admissions_score(jsonb_set(req,'{values,exam_kind}','"mock"'))->'benchmarks'<>'[]'
  then raise exception 'basis'; end if;
 end loop;
 if total<>3223 then raise exception 'unverified indicators %',total; end if;
 raise notice 'D4 indicators %',total;
end $$;
insert into public.admissions_goals(user_id,id,revision,university_id,year,track_ids)
 select auth.uid(),'00000000-0000-0000-0000-000000000044',1,(rule->>'university_id')::uuid,2027,'{}'
 from app96_private.d4_rules where id='d3edu-j27-general';
set local role authenticated;
do $$declare
 req jsonb:='{"university_id":"e4eba5ae-bd18-585a-a8f2-dac786aff1d0","rule_id":"d3edu-c27-general","values":{"exam_kind":"mock","english":2,"ko":90,"math":80,"inq1":81,"inq2":84}}';
 follow jsonb:='{"action":"follow","rule_id":"d3edu-c27-general","revision":"d-20261224.3","goal_id":"00000000-0000-0000-0000-000000000033","goal_revision":1,"confirmed":true,"inputs":{}}';
 a jsonb; b jsonb; reuse jsonb; second_goal jsonb; initial jsonb;
begin
 a:=public.admissions_score(req);
 if (a#>>'{actual,score}')::numeric is distinct from 699 or a#>>'{actual,state}' is distinct from 'full' then raise exception 'education %',a; end if;
 follow:=follow||jsonb_build_object('supplement',jsonb_build_object('marks',(req->'values')-'english'-'exam_kind','sitting',a->'sitting','verified',true));
 b:=public.admissions_progress(follow);
 if (b#>>'{items,0,latest,score}')::numeric is distinct from 699 then raise exception 'follow %',b; end if;
 if jsonb_array_length(public.admissions_progress(follow)#>'{items,0,latest,series}')<>1 then raise exception 'repeat'; end if;
 b:=public.admissions_progress(jsonb_set(follow,'{supplement,marks,ko}','95'));
 if (b#>>'{items,0,latest,delta}')::numeric is distinct from 10 or jsonb_array_length(b#>'{items,0,latest,series}')<>2 then raise exception 'delta %',b; end if;
 begin
  perform public.admissions_progress(jsonb_set(follow,'{supplement,sitting,token}','"old"')); raise exception 'stale accepted';
 exception when raise_exception then if sqlerrm<>'D3_INVALID_OR_STALE' then raise; end if;end;
 begin
  perform public.admissions_progress(follow||'{"scenario":{}}');raise exception 'scenario accepted';
 exception when raise_exception then if sqlerrm<>'D2_REQUEST' then raise; end if;end;
 reuse:='{"action":"reuse","rule_id":"d3edu-j27-general","revision":"d-20261224.3","exam_id":"00000000-0000-0000-0000-000000000035","origin":"자동채점"}';
 if public.admissions_progress(reuse)->'marks' is distinct from '{}'::jsonb then raise exception 'unconfirmed sharing';end if;
 follow:=jsonb_set(follow,'{supplement}',follow->'supplement'||'{"share":true,"prior":{}}');
 perform public.admissions_progress(follow);
 initial:=public.admissions_progress(reuse);
 if initial->'marks' is distinct from follow#>'{supplement,marks}' then raise exception 'missing shared %',initial; end if;
 if public.admissions_progress(reuse||'{"origin":"직접 기록"}')<>'{}' then raise exception 'mixed exam'; end if;
 if public.admissions_progress(reuse||'{"rule_id":"d3edu-j28-general"}')->'marks'<>'{}' then raise exception 'mixed year';end if;
 if public.admissions_progress(reuse||'{"rule_id":"d3region-km-ga-a"}')->'marks'<>'{}' then raise exception 'mixed scale';end if;
 second_goal:=jsonb_set(follow||'{"rule_id":"d3edu-j27-general","goal_id":"00000000-0000-0000-0000-000000000044"}','{supplement,prior}',initial->'marks');
 perform public.admissions_progress(jsonb_set(second_goal,'{supplement,marks,ko}','92'));
 b:=public.admissions_progress('{"action":"recent","goal_id":"00000000-0000-0000-0000-000000000033"}');
 if (b#>>'{items,0,latest,score}')::numeric is distinct from 703 then raise exception 'not propagated %',b;end if;
 begin perform public.admissions_progress(second_goal);raise exception 'stale overwrite';exception when raise_exception then if sqlerrm<>'D4_RELOAD' then raise;end if;end;
 perform set_config('qa.allowed','false',true);
 begin perform public.admissions_progress(reuse);raise exception 'locked';exception when insufficient_privilege then null;end;
 perform set_config('qa.allowed','true',true);
 perform set_config('qa.owner','00000000-0000-0000-0000-000000000002',true);
 begin perform public.admissions_progress(follow);raise exception 'not on list'; exception when insufficient_privilege then null; end;
end$$;
reset role;
insert into app96_private.qa(owner_id) values('00000000-0000-0000-0000-000000000002');
do $$begin
 if public.admissions_progress('{"action":"recent"}')->'items'<>'[]' then raise exception 'cross-owner'; end if;
end$$;
set local qa.owner='00000000-0000-0000-0000-000000000001';
insert into public.manual_mock_scores(user_id,id,revision,exam_id,subject_label,submitted_at,student_grade)
 values(auth.uid(),gen_random_uuid(),1,gen_random_uuid(),'영어',now()+interval '1 day',2);
do $$begin
 if public.admissions_progress('{"action":"recent"}')#>'{items,0,latest}' is distinct from 'null'::jsonb
 then raise exception 'stale sitting'; end if;
end$$;
delete from public.mock_exam_result_snapshots where user_id=auth.uid();
do $$begin
 if exists(select from app96_private.d4_consent) or exists(select from app96_private.d3_extra) or exists(select from app96_private.d2_history) then raise exception 'erasure'; end if;
end$$;
rollback;

-- Score from the actual LAB revisions via the progress path. An unranked
-- convergence course must not silently disappear behind a previous total.
begin;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
insert into app96_private.qa(owner_id) values(auth.uid());
do $$
declare
 u uuid:=auth.uid(); g uuid:=gen_random_uuid(); rid uuid:=gen_random_uuid(); r jsonb;
 c jsonb:='{"entry_year":2025,"curriculum":"2022","grade":1,"semester":1}';
 v jsonb:='{"scheme":"rank5","subject_group":"수학","subject_name":"공통수학","achievement":"A","rank_grade":1,"credits":4}';
 a jsonb; req jsonb;
begin
 select rule into strict r from app96_private.d4_added where rule->>'formula'='weighted'
 and rule->>'mode'='d4region-school' and rule->>'scale'='5' order by id limit 1;
 insert into public.admissions_goals(user_id,id,revision,university_id,year,track_ids)
  values(u,g,1,(r->>'university_id')::uuid,2028,'{}');
 insert into public.internal_grade_records values(u,rid,1,false);
 insert into public.internal_grade_revisions(user_id,id,revision,context,"values") values(u,rid,1,c,v);
 req:=jsonb_build_object('action','follow','goal_id',g,'goal_revision',1,'rule_id',r->>'id',
    'revision',r->>'revision','confirmed',true,'inputs','{"confirmed":1}'::jsonb);
 a:=public.admissions_progress(req);
 assert (a#>>'{items,0,latest,score}')::numeric=80, 'weighted transcript';
 assert public.admissions_progress('{"action":"recent"}')#>>'{items,0,latest,refreshed}'='false';
 rid:=gen_random_uuid();
 insert into public.internal_grade_revisions(user_id,id,revision,context,"values") values(u,rid,1,c,
  '{"scheme":"achievement","subject_group":"과학","subject_name":"융합선택","category":"convergence","achievement":"B","credits":3}');
 insert into public.internal_grade_records values(u,rid,1,false);
 a:=public.admissions_progress('{"action":"recent"}');
 assert a#>>'{items,0,latest,score}' is null,'unranked omitted';
 insert into public.account_deletion_requests values(u,'PERSONAL');
 update public.account_deletion_requests set phase='STORAGE' where subject_id=u;
 assert not exists(select from app96_private.d2_history where owner_id=u);
 begin perform public.admissions_progress(req);raise exception 'retired account';
 exception when insufficient_privilege then null;end;
end$$;
rollback;

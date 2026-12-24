-- Only on the synthetic D3 chain. No real account or network.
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
 for r in select rule from app96_private.d3_added loop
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
  if public.admissions_score(req||'{"unit_id":"other"}')->'benchmarks'<>'[]'
  or public.admissions_score(jsonb_set(req,'{values,same_basis}','0'))->'benchmarks'<>'[]'
  or public.admissions_score(jsonb_set(req,'{values,exam_kind}','"mock"'))->'benchmarks'<>'[]'
  then raise exception 'basis'; end if;
 end loop;
 raise notice 'D3 indicators %',total;
end $$;
set local role authenticated;
do $$declare
 req jsonb:='{"university_id":"e4eba5ae-bd18-585a-a8f2-dac786aff1d0","rule_id":"d3edu-c27-general","values":{"exam_kind":"mock","english":2,"ko":90,"math":80,"inq1":81,"inq2":84}}';
 follow jsonb:='{"action":"follow","rule_id":"d3edu-c27-general","revision":"d-20261224.3","goal_id":"00000000-0000-0000-0000-000000000033","goal_revision":1,"confirmed":true,"inputs":{}}';
 a jsonb; b jsonb;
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
 if exists(select from app96_private.d3_extra) or exists(select from app96_private.d2_history) then raise exception 'erasure'; end if;
end$$;
rollback;

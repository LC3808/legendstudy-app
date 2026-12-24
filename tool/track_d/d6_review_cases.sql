-- Disposable local clone only. No backend fixture, test inputs or diagnostics are installed.
\set ON_ERROR_STOP on
begin;
do $$begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
    or current_database() not like 'd6r6%' then raise exception 'isolated R6 fixture required'; end if;
end$$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
do $$declare k text; u text; t jsonb;begin
 for k,u in select * from (values ('교과 반영점수','점'),('국어','점'),('반영 과목 수','과목'),('등급 반영 과목 수','과목'),
  ('진로선택 반영 과목 수','과목'),('사회·과학 융합선택 과목 수','과목'),('성취도가 유리한 과목 수','과목'),
  ('진로·융합 상위 과목 수','과목'),('국수영 제외 전 과목 수','과목'),('사회·과학 반영 과목 수','과목'),
  ('진로선택 반영 수','과목'),('상위 20개 중 3등급 과목 수','과목'),('사회 99점 과목 수','과목'),
  ('미인정 결석 환산 일수','일'),('봉사 만점까지 남은 시간','시간'),('공통·일반 석차등급 가중평균','등급'),
  ('진로 석차등급 가중평균','등급'),('국어 공통·일반 학점 가중등급(35%)','등급'),
  ('진로선택 학점 가중등급','등급'),('진로 상위 과목 변환등급 평균','등급'),('반영 학점','학점'),
  ('B군 감점 대상 학점','학점'),('사회 학점(한국사 제외)','학점'),('9등급 보충 단위','이수단위'),
  ('반영 배수','배'),('이수학점 반영계수',''),('진로 비율(%)','%'),('새 항목','')) a(k,u) loop
  t:=app96_private.d6_part('{}',k,'2.0');
  assert t->>'unit'=u and t->>'label'=k and t->'value'='2' and (t?'direction')=(u='등급'),t::text;
 end loop;
 assert app96_private.d6_part('{"formula":"rank_intervals"}','국어','2')->>'unit'='등급';
 assert app96_private.d6_part('{"mode":"d6exam"}','탐구 1','36')->>'unit'='점';
 assert app96_private.d6_part('{}','탐구 환산점수','36')->>'unit'='점';
 assert not (app96_private.d6_chart('{}','[{"unit":"표준점수"}]')->0?'maximum');
end$$;
create temp table samples as
 select rule from app96_private.d6_rules where id in ('d6r-sg-rural','d5-ref-00167de969b46449','d6-ref-25-30-0','d6-ref-25-138-0')
   or rule->>'formula'='csat_profile';
grant select on samples to authenticated;
set local role authenticated;
do $$declare req jsonb; r jsonb; v jsonb; a jsonb; b jsonb; q jsonb; n int:=0; u uuid; g uuid:=gen_random_uuid(); rev int:=0;
begin
 for r in select rule from samples loop
  u:=(r->>'university_id')::uuid;
  req:=jsonb_build_object('university_id',u);
  if r->>'id'='d6r-sg-rural' then
   a:=public.admissions_score(req||jsonb_build_object('rule_id',r->'id','year',2028,'values',
    '{"ko":128,"math":135,"g_en":3,"history":5,"g_ko":2,"g_math":1,"g_inq1":2,"g_inq2":1}'::jsonb))->'actual';
   assert a->>'score' is null and a->>'state'='partial' and a->'parts' @>
    '[{"label":"국어·수학 가중합","value":342.6,"unit":"점"},{"label":"영어 가산점","value":48.5,"unit":"점"},{"label":"한국사 가산점","value":49.5,"unit":"점"}]'
    and a#>>'{minimum,status}'='unmet',a::text;
   continue;
  end if;
  n:=n+1;
  -- Enter from a real, current scoped goal, then explicitly choose a historical course.
  rev:=(public.admissions_goal_save(g,rev,u,2028,null,null,'기계공학부','{}')->>'revision')::int;
  assert rev=n;
  assert not exists(select from jsonb_array_elements(public.admissions_score(req||'{"year":2028,"manual_unit":"기계공학부"}')->'rules') x where x->'id'=r->'id');
  b:=public.admissions_score(req)->'rules';
  assert exists(select from jsonb_array_elements(b)x where x->'id'=r->'id' and x->>'has_benchmarks'='true');
  assert not exists(select from jsonb_array_elements(b)x where x->'university_id'<>r->'university_id');
  a:=public.admissions_score(req||'{"year":2025,"summary":true}')->'rules';
  assert exists(select from jsonb_array_elements(a)x where x->'id'=r->'id' and not x ?|array['fields','benchmarks','lookup27','note']);
  if r->>'formula'='csat_profile' then
   v:='{"exam_kind":"csat","exam_year":2024,"same_basis":1,"department":0,"ko_pct":90,"math_pct":95,"english":2}';
  else
   v:='{"exam_kind":"manual","same_basis":1,"department":0,"mean":70}';
   if r->>'formula'='d5cmp_sejong25' then v:=v||'{"series":2,"mean":950}';end if;
  end if;
  q:=req||jsonb_build_object('year',2025,'rule_id',r->'id','values',v);
  a:=public.admissions_score(q)->'benchmarks';
  assert jsonb_array_length(a)>0,r->>'id';
  assert not exists(select from jsonb_array_elements(a)x where (x->>'unit'='등급' and x?'maximum') or
     (x->>'unit'='백분위' and x->>'maximum' is distinct from '100'));
  assert public.admissions_score(jsonb_set(q,'{values,same_basis}','0'))->'benchmarks'='[]';
  assert public.admissions_score(jsonb_set(q,'{values,exam_kind}','"mock"'))->'benchmarks'='[]';
  begin
   perform public.admissions_score(q||'{"year":2028}');
   raise exception 'rejected year expected';
  exception when others then assert sqlerrm='D4_SCOPE',sqlerrm; end;
  if r->>'formula'='csat_profile' then
   begin
    perform public.admissions_score(jsonb_set(q,'{values,exam_year}','2025'));
    raise exception 'wrong exam year';
   exception when others then assert sqlerrm='D_INPUT',sqlerrm;end;
  end if;
  assert public.admissions_progress(jsonb_build_object('action','recent','goal_id',g))->'items'='[]';
 end loop;
 assert n=18,n::text;
 raise notice 'goal -> university -> historical unit %',n;
end$$;
reset role;
do $$begin assert not exists(select from app96_private.d2_history);end$$;
-- The supplied grade ledger in the isolated template is unchanged.
set local role authenticated;
do $$declare a jsonb;begin
 assert public.admissions_goal_save('00000000-0000-0000-0000-000000000066',0,'08303fd3-ec87-4976-a9a9-547a1d52f996',2028,null,null,'기계공학부','{}')->>'revision'='1';
 a:=public.admissions_progress('{"action":"follow","goal_id":"00000000-0000-0000-0000-000000000066","goal_revision":1,
 "rule_id":"d6s-550-3-5","revision":"d-20261224.6","confirmed":true,"inputs":{"confirmed":1}}');
 assert (a#>>'{items,0,latest,score}')::numeric=77.92 and a#>>'{items,0,pending_reason}' is null,a::text;
end $$;
reset role;
update app96_private.d2_follow set pending=true,latest=null;
insert into app96_private.d3_extra(owner_id,goal_id,rule_id,revision,exam_id,origin,token,marks)
 select owner_id,goal_id,rule_id,'old',gen_random_uuid(),'manual','old','{}' from app96_private.d2_follow;
do $$begin assert public.admissions_progress('{"action":"recent"}')#>>'{items,0,pending_reason}'='rule_changed'; end$$;
update app96_private.d3_extra set revision='d-20261224.6';
do $$begin assert public.admissions_progress('{"action":"recent"}')#>>'{items,0,pending_reason}'='grades_changed'; end$$;
delete from app96_private.d3_extra;
-- A missing official scale and a missing student grade require different actions.
savepoint criteria;
create or replace function app96_private.d6_result(r jsonb,v jsonb,lookup jsonb,base numeric)
 returns jsonb language sql as $$
 select jsonb_build_object('state','missing','parts','[]'::jsonb,'missing',array[current_setting('qa.criteria')])
$$;
set local role authenticated;
set local qa.criteria='최종 모집요강의 수능 환산표';
do $$begin assert public.admissions_progress('{"action":"recent"}')#>>'{items,0,pending_reason}'='official'; end$$;
set local qa.criteria='국어 표준점수';
do $$begin assert public.admissions_progress('{"action":"recent"}')#>>'{items,0,pending_reason}'='input'; end$$;
rollback to criteria;
-- Inject only in a rollback-only local transaction. No diagnostic includes raw scores.
create or replace function app96_private.d6_inputs(u uuid,r jsonb,aux jsonb) returns jsonb
 language plpgsql stable set search_path='' as $$begin
 if current_setting('qa.fault',true)='lock' then raise lock_not_available; end if;
 if current_setting('qa.fault',true)='bug' then raise exception 'private fixture'; end if;
 return null;
end$$;
set local role authenticated;
do $$declare k text; a jsonb;begin
 foreach k in array array['input','lock','bug'] loop
  perform set_config('qa.fault',k,true);
  a:=public.admissions_progress('{"action":"recent"}')#>'{items,0}';
  assert a->>'pending_reason'=(case k when 'input' then 'input' when 'lock' then 'temporary' else 'internal' end)
    and a->>'pending'='true' and a->>'latest' is null and a::text not like '%private fixture%',a::text;
 end loop;
end$$;
set local qa.allowed='false';
do $$begin
 begin perform public.admissions_score('{"summary":true}'); raise exception 'non-QA allowed';
 exception when insufficient_privilege then null;end;
end$$;
rollback;

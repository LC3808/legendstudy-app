-- R5 synthetic plan cases. Exercise the same public RPC used by both clients.
\set ON_ERROR_STOP on
begin;
do $$begin if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
 then raise exception 'local only'; end if; end $$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
create temporary table plans as select rule from app96_private.d6_rules where id like 'd6p-%' or rule->>'formula'='plan_units';
grant select on plans to authenticated;
set local role authenticated;
do $plans$
declare
 r jsonb; req jsonb; v jsonb; x jsonb; c jsonb; b jsonb; n int:=0; j int; expected numeric;
begin
 for r in select rule from plans order by rule->>'id' loop
  n:=n+1;
  req:=jsonb_build_object('rule_id',r->'id','year',2028,'university_id',r->'university_id');
  if r->>'formula'='standard_plan' then
   v:='{"ko":120,"math":130,"inq1":60,"inq2":70,"english":2,"history":6,"required":1}';
   j:=right(r->>'id',1)::int;
   expected:=round((array[595,610,475*900/700.0,610*850/900.0,475*900/700.0,475*850/700.0,475*900/700.0])[j+1],4)-0.4;
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
   assert (x->>'score')::numeric=expected and x->'missing'='[]',(r->>'id')||x::text;
   x:=public.admissions_score(req||jsonb_build_object('values',v||'{"required":2}'))->'actual';
   assert x->>'score' is null,x::text;
   x:=public.admissions_score(req||jsonb_build_object('values',v-'inq2'))->'actual';
   assert x->>'score' is null,x::text;
   continue;
  end if;
  select jsonb_agg(jsonb_build_object('subject',s,'name',s||i,'year',1+i/2,'term',1+i%2,
    'credits',3,'kind','rank','scale',r->'scale','category','general','grade',2,'achievement','B') order by i,s)
  into c from generate_series(0,(r->>'semesters')::int-1)i cross join unnest(array['국어','수학','영어','사회','과학']) s;
  b:='{"subject":"사회","name":"융합","category":"convergence","kind":"career","achievement":"C","year":1,"term":1,"credits":3,"band":5,"scale":5}';
  if r->>'formula'='plan_units' then
   v:=jsonb_build_object('confirmed',1,'courses',c||b);
   if r->>'unit_profile'='split' then
    x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
    assert x->'parts'='[]',x::text;
    v:=v||'{"department":1}';
   end if;
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
   assert x->>'score' is null and x->>'state'='partial',(r->>'id')||x::text;
   select jsonb_set(x,'{parts}',jsonb_object_agg(t->>'label',t->'value')) into x from jsonb_array_elements(x->'parts') t;
   if r->>'unit_profile'='fusion' then
    assert x#>>'{parts,사회·과학 융합 C 학점}'='3' and x#>>'{parts,2등급 학점}'='75',x::text;
   elsif r->>'unit_profile'='career' then
    assert x#>>'{parts,2등급 학점}'='75',x::text;
    v:=jsonb_set(v,'{courses}',c||(b||'{"category":"career"}'));
    x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
    assert x->'parts' @> '[{"label":"진로 C 학점","value":3}]',x::text;
   else
    assert x#>>'{parts,진로 비율(%)}'='0'
       and (x->'parts'?'사회 공통·일반 2등급 학점')=(r->>'unit_profile'='split')
       and (x->'parts'?'과학 공통·일반 2등급 학점')=(r->>'unit_profile'='science'),x::text;
    v:=jsonb_set(v,'{courses}',c||(b||'{"category":"career","subject":"과학"}'));
    if r->>'unit_profile'='split' then v:=v||'{"department":3}';end if;
    x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
    assert x->'parts' @> '[{"label":"진로 비율(%)","value":20}]',x::text;
   end if;
  elsif r->>'formula'='plan_ab' then
   v:=jsonb_build_object('confirmed',1,'courses',c||b);
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
   select jsonb_set(x,'{parts}',jsonb_object_agg(t->>'label',t->'value')) into x from jsonb_array_elements(x->'parts') t;
   assert (x->>'score')::numeric=90 and x#>>'{parts,B군 감점}'='0',x::text;
   v:=jsonb_build_object('confirmed',1,'courses',c||(b||'{"band":3}'));
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
   select jsonb_set(x,'{parts}',jsonb_object_agg(t->>'label',t->'value')) into x from jsonb_array_elements(x->'parts') t;
   assert x->>'score' is null and x#>>'{parts,B군 감점 대상 학점}'='3',x::text;
   v:=jsonb_build_object('confirmed',1,'courses',c||(b-'band'));
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
   assert x->>'score' is null and jsonb_array_length(x->'missing')>0,x::text;
  else
   if r?'arts_only' then
    assert r#>>'{checks,subjects}'='국어·영어·사회 모두 반영 가능한 성적이 있나요?';
   end if;
   for j in 1..4 loop
    c:=c||(b||jsonb_build_object('name','융합'||j,'scale',r->'scale','achievement',(array['C','B','A','C'])[j]));
   end loop;
   v:=jsonb_build_object('confirmed',1,'courses',c);
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'actual';
   select jsonb_set(x,'{parts}',jsonb_object_agg(t->>'label',t->'value')) into x from jsonb_array_elements(x->'parts') t;
   assert x->>'score' is null and x#>>'{parts,사회·과학 융합선택 상위 1}'='100'
     and x#>>'{parts,사회·과학 융합선택 상위 3}'=case when r->>'scale'='5' then '93' else '10' end
     and not (x->'parts'?'사회·과학 융합선택 상위 4')
     and x->'parts'->>(case when r->>'scale'='5' then '국어 98점 과목 수' else '국어 99점 과목 수' end)=r->>'semesters'
     and (x->'parts'?|(array['수학 98점 과목 수','수학 99점 과목 수']))=(not (r?'arts_only')),(r->>'id')||x::text;
  end if;
  x:=public.admissions_score(req||jsonb_build_object('values',jsonb_set(v,'{courses,0,scale}','7')))->'actual';
  assert x->>'score' is null and x->'parts'='[]',x::text;
 end loop;
 assert n=34,n::text;
 raise notice 'R5 plan rules %',n;
end $plans$;
rollback;

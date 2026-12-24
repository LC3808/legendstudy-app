"""Emit rollback-only, local RPC comparisons for the added historical references."""

if __name__ == "__main__":
    print("""
begin;
do $$begin
 if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null then
  raise exception 'local only';
 end if;
end$$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
create temp table test_profiles as select rule from app96_private.d6_rules
 where rule->>'formula'='csat_profile' or id='d6-ref-hufs25-sw';
grant select on test_profiles to authenticated;
set local role authenticated;
do $$
declare r jsonb; req jsonb; ref jsonb; v jsonb; x jsonb; m jsonb; pos int; i int;
 mine numeric; n integer:=0; a integer:=0; cs jsonb;
begin
 select jsonb_agg(jsonb_build_object('scale',9,'entry_year',2022,'subject','국어','kind','rank',
  'grade',case when t=0 then 3 else 2 end,'credits',1+t,'term',t%2+1,'year',t/2+1,'name','국어'||t))
 into cs from generate_series(0,4)t;
 for r in select rule from test_profiles loop
  req:=jsonb_build_object('rule_id',r->>'id','year',2025,'university_id',r->>'university_id');
  v:=case when r->>'formula'='csat_profile'
   then '{"exam_kind":"csat","exam_year":2024,"same_basis":1,"ko_pct":80,"math_pct":88,"english":3}'::jsonb
   else jsonb_build_object('exam_kind','manual','same_basis',1,'courses',cs) end;
  pos:=0;
  for ref in select value from jsonb_array_elements(r->'benchmarks') loop
   v:=v||jsonb_build_object('department',pos);
   x:=public.admissions_score(req||jsonb_build_object('values',v))->'benchmarks';
   if jsonb_array_length(x) is distinct from jsonb_array_length(ref->'metrics') then
    raise exception 'Count mismatch % % %',r->>'id',pos,x;
   end if;
   i:=0;
   for m in select value from jsonb_array_elements(ref->'metrics') loop
    mine:=case when v?'courses' then 2.2 else (v->>(m->>'key'))::numeric end;
    if (x->i->>'mine')::numeric is distinct from mine or (x->i->>'value')::numeric is distinct from (m->>'value')::numeric
     or x->i->>'basis' is distinct from ref->>'basis' or x->i->>'label' is distinct from m->>'label'
     or (x->i->>'lower')::boolean is distinct from (m->>'unit'='등급')
     or (x->i->>'delta')::numeric is distinct from mine-(m->>'value')::numeric then
     raise exception 'Mismatch % % %',r->>'id',pos,x->i;
    end if;
    i:=i+1;
   end loop;
   pos:=pos+1;
   if v?'courses' then a:=a+i; else n:=n+i; end if;
  end loop;
  if (public.admissions_score(req||jsonb_build_object('values',v||'{"same_basis":0}')))->'benchmarks'
      is distinct from '[]'::jsonb then raise exception 'unchecked basis'; end if;
  if v?'courses' then
   if (public.admissions_score(req||jsonb_build_object('values',jsonb_set(v,'{courses,0,scale}','5'))))->'benchmarks'
      is distinct from '[]'::jsonb then raise exception 'mixed grade systems'; end if;
  else
   if (public.admissions_score(req||jsonb_build_object('values',v||'{"exam_kind":"mock"}')))->'benchmarks'
      is distinct from '[]'::jsonb then raise exception 'mock'; end if;
   if jsonb_array_length(public.admissions_score(req||jsonb_build_object('values',v-'english'))->'benchmarks')
      is distinct from 4 then raise exception 'missing english'; end if;
   begin
    perform public.admissions_score(req||jsonb_build_object('values',v||'{"exam_year":2025}'));
    raise exception 'wrong year';
   exception when others then if sqlerrm<>'D_INPUT' then raise; end if; end;
  end if;
 end loop;
 if n<>1260 or a<>4 then raise exception 'counts % %',n,a; end if;
 raise notice 'R6 profiles % + transcript % OK',n,a;
end$$;
rollback;
""")

"""Build an offline delta against the pinned D3 rule set. No production access."""
import json
import os
import re
import sys
from pathlib import Path

import d3
from d3 import DATA, once, digest

HERE = d3.HERE.parent/'app96_d4'
OUT = d3.OUT.parent/'app96_d3'
REV = 'd-20261224.4'


def previous():
    return d3.merge({r['id']:r for r in d3.rules()} | d3.expanded(), d3.additions())


def additions():
    from d4_compare import comparisons
    rows = list(comparisons())
    for name in ('d4region','d4special'):
        rows.extend(json.loads((DATA/(name+'.json')).read_text()))
    for r in rows:
        assert r['revision']==REV and len(r['source']['sha256'])==64, r['id']
        assert len({f['key'] for f in r['fields']})==len(r['fields'])
    assert len({r['id'] for r in rows})==len(rows)
    return rows


def sql(name):
    return (HERE/(name+'.sql')).read_text()


def functions(modes):
    code = re.sub(r'\bd3_(public_rule|points|minimum|result|score|benchmarks|rules|inputs|refresh|progress|save)\b',
                  r'd4_\1', d3.functions())
    code = once(code, "when r->>'mode' like 'd3region%' then app96_private.d3region(r,v)",
        ''.join(f"when r->>'mode' like '{m}%' then app96_private.{m}(r,v)\n" for m in modes)+
        "when r->>'mode' like 'd3region%' then app96_private.d3region(r,v)")
    code = once(code,"when r->>'mode' like 'd3region%' then app96_private.d3region_minimum(r,v)",
        ''.join(f"when r->>'mode' like '{m}%' then app96_private.{m}_minimum(r,v)\n" for m in modes
                if f'{m}_minimum(' in sql(m))+
        "when r->>'mode' like 'd3region%' then app96_private.d3region_minimum(r,v)")
    code = once(code, """language sql immutable set search_path='' as $$
 select jsonb_object_agg(key,value) from jsonb_each(r)""",
        """language sql stable set search_path='' as $$
 select jsonb_object_agg(key,value) from jsonb_each(case
  when r->>'inactive'='true' and exists(select from public.universities
   where id=(r->>'university_id')::uuid and is_active) then r-'inactive' else r end)""")
    code = once(code, "where uid is null or rule->>'university_id'=uid",
        """where (uid is null or rule->>'university_id'=uid)
    and (p_request->>'year' is null or rule->>'year'=p_request->>'year')
    and app96_private.d4_scope(rule,sc,un,tr)""")
    code = once(code, "effects jsonb:='[]';","""effects jsonb:='[]'; sc uuid:=(p_request->>'campus_id')::uuid;
 un uuid:=(p_request->>'unit_id')::uuid; tr uuid[];""")
    code = once(code,'if rid is null then',"""tr:=array(select jsonb_array_elements_text(p_request->'track_ids')::uuid);
 if rid is null then""")
    code = once(code,"if r?'basis_kind' and p_request", """if not app96_private.d4_scope(r,sc,un,tr)
    or (p_request->>'year' is not null and p_request->>'year'<>r->>'year')
    or (sc is not null and r->>'campus' like '%·%' and v->>'department' is not null
      and not exists(select from public.admission_units au
       where au.id::text=(r->'benchmarks'->((v->>'department')::int)->>'unit_id')
       and au.campus_id=sc and au.university_id::text=uid and au.year=(r->>'year')::int and au.is_active))
 then raise exception 'D4_SCOPE'; end if;
 if r?'basis_kind' and p_request""")
    code = once(code, "if op='catalog' then", """if op='reuse' then
  select rule into strict r from app96_private.d4_rules where id=rid and rule->>'revision'=p->>'revision'
    and rule->>'phase'='정시' and rule->>'mode' not in ('indicator','information');
  a:=app96_private.d3_exam(u);
  if a is null or a->>'id' is distinct from p->>'exam_id' or a->>'origin' is distinct from p->>'origin'
   then return '{}'::jsonb; end if;
  return jsonb_build_object('sitting',a,'marks',app96_private.d4_reuse(u,r,a));
 end if;
 if op='catalog' then""")
    code = once(code,"if r->>'mode' in ('information','indicator') then raise", """if not app96_private.d4_scope(r,goal.campus_id,goal.unit_id,goal.track_ids)
     or (r->>'inactive'='true' and not exists(select from public.universities where id=goal.university_id and is_active))
     or r->>'formula'='common_split' then raise exception 'D4_SCOPE'; end if;
  if r->>'mode' in ('information','indicator') then raise""")
    code = once(code, "'category',b->'category'", "'distribution',b->'achievement_distribution','category',b->'category'")
    code = once(code,"if c is null or cohorts>1", """if r->>'formula'='credit_mean' and exists(select from jsonb_array_elements(c) x where x->>'subject'='기타') then return null; end if;
  if c is null or cohorts>1""")
    code = once(code,"select * from app96_private.d4_rules union all",
                """select * from app96_private.d4_rules union all
    select d.* from app96_private.d3_rules d where exists(
      select from app96_private.d4_added x where x.rule->>'supersedes'=d.id) union all""")
    code = once(code,"d.rule,d.lookup,g.year,g.university_id","d.rule,d.lookup,g.year,g.university_id,g.campus_id,g.unit_id,g.track_ids")
    code = once(code, "a:=app96_private.d4_refresh(u,rec.goal_id,rec.rule,rec.lookup,rec.inputs);", """a:=null;
   if app96_private.d4_scope(rec.rule,rec.campus_id,rec.unit_id,rec.track_ids)
     and not exists(select from app96_private.d3_added x where x.rule->>'supersedes'=rec.rule_id)
     and not exists(select from app96_private.d4_added x where x.rule->>'supersedes'=rec.rule_id)
   then a:=app96_private.d4_refresh(u,rec.goal_id,rec.rule,rec.lookup,rec.inputs); end if;""")
    code = once(code,"and not (scale=5 and", """and not (scale=5 and
     r->>'mode'<>'d4region-school' and""")
    code = once(code,"case when b->>'scheme'='achievement'","""case when (r->>'mode'='d4region-school' and scale=5 and b->>'rank_grade' is null) or b->>'scheme'='achievement'""")
    code = once(code,"and (aux->>'semester'='1' or","""and ((r->>'year'='2028' and scale=9 and r->>'mode'='d4region-school') or aux->>'semester'='1' or""")
    return code


def build(dest):
    os.umask(0o077)
    assert digest(OUT/'SHA256SUMS')=='8270b7c800dc62e14561af8ef844b78e2a2a2edff32c37afdebfc3bca83a8a42'
    assert digest(OUT/'02_install.sql')=='fdb462127fdc5b949c978b07246e330545c584e8162d62aa7afa8d16fdc49974'
    base=previous()
    assert len(base)==951
    extra=additions()
    merged=d3.merge(base,extra)
    modes=[m for m in ('d4region','d4special') if any(r['mode'].startswith(m) for r in extra)]
    post=sql('03_postflight').replace('@COUNT@',str(len(merged))).replace('@NEW@',str(len(extra)))
    payload=json.dumps(extra,ensure_ascii=False,separators=(',',':'),allow_nan=False)
    assert '$delta$' not in payload
    ddl="""create table app96_private.d4_added(id text primary key,rule jsonb not null);
alter table app96_private.d4_added enable row level security;
insert into app96_private.d4_added select r->>'id',r from jsonb_array_elements($delta$"""+payload+"""$delta$::jsonb) r;
create view app96_private.d4_rules as
 select d.* from app96_private.d3_rules d where not exists(select from app96_private.d4_added a where a.rule->>'supersedes'=d.id)
 union all select id,rule,null::jsonb from app96_private.d4_added;
revoke all on app96_private.d4_rules,app96_private.d4_added from public,anon,authenticated;
create trigger d4_rule after update or delete on app96_private.d4_added for each row execute function app96_private.d2_changed();
"""
    acl="""do $$declare fn regprocedure;
begin
 for fn in select oid::regprocedure from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d4' loop
  execute format('revoke all on function %s from public,anon,authenticated',fn);
 end loop;
end $$;
revoke execute on function app96_private.d3_score(jsonb),app96_private.d3_progress(jsonb) from authenticated;
grant execute on function app96_private.d4_score(jsonb),app96_private.d4_progress(jsonb) to authenticated;
"""
    pre=sql('01_preflight')
    install='\n'.join(["begin;\nset local lock_timeout='3s';",pre,ddl,sql('scope'),sql('reuse'),
                      *(sql(mode) for mode in modes),functions(modes),acl,post,'commit;\n'])
    dest.mkdir(parents=True,exist_ok=True)
    files={'01_preflight':pre,'02_install':install,'03_postflight':post,'04_withdraw':sql('04_withdraw'),
           'optional_verify':d3.sql('verify_activation'),'optional_activate':(HERE.parent/'track_c/activation_pending.sql').read_text()}
    for k,v in files.items():
        (dest/(k+'.sql')).write_text(v)
    (dest/'SHA256SUMS').write_text(''.join(f'{digest(dest/(k+".sql"))}  {k}.sql\n' for k in files))
    print(len(extra),len(merged),digest(dest/'02_install.sql'),digest(dest/'SHA256SUMS'))


if __name__=='__main__':
    build(Path(sys.argv[1]) if len(sys.argv)>1 else OUT.parent/'app96_d4')

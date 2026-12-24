"""Offline D3 package. Reuse the reviewed D2 engine without replacing its implementation."""
from pathlib import Path
import json
import os
import re
from expand import SRC, OUT, DATA, digest, expanded, rules, engine
from d3_compare import comparisons, REV

HERE = SRC.parent/'app96_d3'
MODES = ['d3region','d3edu','d3special']


def additions():
    result = list(comparisons())
    for name in MODES:
        result.extend(json.loads((DATA/(name+'.json')).read_text()))
    for r in result:
        assert r['revision']==REV and len(r['source']['sha256'])==64
        assert len({f['key'] for f in r['fields']})==len(r['fields'])
    assert len({r['id'] for r in result})==len(result)
    return result


def merge(base, extra):
    merged = base.copy()
    for r in extra:
        if r.get('supersedes'):
            prior = merged.pop(r['supersedes'])
            assert all(r[k]==prior[k] for k in ['university_id','year','phase']),r['id']
        assert r['id'] not in base
        merged[r['id']]=r
    return merged


def sql(name):
    return (HERE/(name+'.sql')).read_text()


def once(text,before,after):
    assert text.count(before)==1,before
    return text.replace(before,after)


def functions():
    source = engine()
    start = 'create function app96_private.'
    selected = ['d2_public_rule','d2_points','d2_minimum','d2_result','d2_score']
    parts = [start+s for s in source.split(start) if s.split('(')[0] in selected]
    assert len(parts)==len(selected)
    body = ''.join(parts)
    body = once(body,"'minimum_source')","'minimum_source','basis_kind')")
    points = ''.join(f"when r->>'mode' like '{m}%' then app96_private.{m}(r,v)\n" for m in MODES)
    body = once(body,"when r->>'mode' in ('indicator','information') then jsonb_build_object",points+
                "when r->>'mode' in ('indicator','information') then jsonb_build_object")
    body = once(body,'else app96_private.d2_combinations',"""when r->>'mode' like 'd3region%' then app96_private.d3region_minimum(r,v)
 when r->>'supersedes' like 'sp-%' then app96_private.special_minimum(r||jsonb_build_object('id',r->>'supersedes'),v)
 else app96_private.d2_combinations""")
    body = once(body,"'benchmarks',app96_private.d2_benchmarks","""'sitting',case when v->>'exam_kind'='mock' and r->>'phase'='정시'
 then app96_private.d3_exam(u) end,'benchmarks',app96_private.d2_benchmarks""")
    body = once(body,"a:=app96_private.d2_result(r,v,lookup,null);","""if r?'basis_kind' and p_request ?| array['scenario','target'] then raise exception 'D3_NO_SIM'; end if;
 a:=app96_private.d2_result(r,v,lookup,null);""")
    refs = (SRC/'catalog.sql').read_text().split('create function app96_private.d2_benchmarks')[1]
    refs = start+'d2_benchmarks'+refs
    refs = once(refs,"if not r?'benchmarks'", """if not r?'basis_kind' then return app96_private.legacy_refs(r,v,a,unit); end if;
 if unit is not null or v->>'same_basis' is distinct from '1' or v->>'exam_kind' is distinct from r->>'basis_kind'
   or (r->>'basis_kind'='csat' and v->>'exam_year' is distinct from '2025') then return b; end if;
 if not r?'benchmarks'""")
    refs = once(refs,"or r->>'year'<>'2026'", "or ref->>'sha256' is distinct from r#>>'{source,sha256}'")
    refs = refs[:refs.index('  mine:=null;')]+"  mine:=(v->>'mean')::numeric;\n"+refs[refs.index('  if mine is not null'):]
    refs = refs.replace("item->>'key'='english'", "item->>'unit'='등급'")
    follow = (SRC/'follow.sql').read_text()
    follow = follow[follow.index(start+'d2_inputs'):follow.index('do $$declare fn regprocedure;')]
    follow = once(follow,"'absences','late','service'","'absences','late','service','standard_units'")
    # LAB v5 stores common and general together. A per-course manual choice
    # is valid only for this calculation, never for future source revisions.
    follow = once(follow,"if r->>'school'='true' then", """if r->>'formula'='common_split' then return null; end if;
 if r->>'school'='true' then""")
    follow = once(follow,"'name',b->>'subject_name'", "'category',b->'category','name',b->>'subject_name'")
    follow = once(follow,"prev app96_private.d2_follow;", "extra app96_private.d3_extra; prev app96_private.d2_follow;")
    follow = once(follow,"sid:=src->>'revision';","""sid:=src->>'revision';
 select * into extra from app96_private.d3_extra where owner_id=u and goal_id=gid and rule_id=k;
 if found then
   if r->>'revision' is distinct from extra.revision or app96_private.d3_exam(u) is distinct from
     jsonb_build_object('id',extra.exam_id,'origin',extra.origin,'token',extra.token) then return null; end if;
   src:=src||jsonb_build_object('values',(src->'values')||extra.marks||'{"exam_kind":"mock"}'::jsonb,
    'period',extra.origin||' 모의 성적 · 직접 보충');
   sid:=md5(concat_ws('|',sid,extra.token,extra.marks::text,extra.version));
 end if;""")
    follow = once(follow,"elsif op is distinct from 'recent'", """  if p?'supplement' then
    perform app96_private.d3_save(u,gid,r,p->'supplement');
  end if;
 elsif op is distinct from 'recent'""")
    follow = once(follow,"create function public.admissions_progress","create or replace function public.admissions_progress")
    renamed = re.sub(r'\bd2_(public_rule|points|minimum|result|score|benchmarks|rules|inputs|refresh|progress)\b',
                     r'd3_\1',refs+body+follow)
    # Do not strand a previously followed D2 rule or merge unlike score series.
    renamed = once(renamed,'join app96_private.d3_rules d on d.id=f.rule_id',"""join (
    select * from app96_private.d3_rules union all
    select d.* from app96_private.d2_rules d where exists(
     select from app96_private.d3_added x where x.rule->>'supersedes'=d.id)
   ) d on d.id=f.rule_id""")
    return renamed.replace('app96_private.legacy_refs','app96_private.d2_benchmarks')


def build(dest):
    os.umask(0o077)
    assert digest(OUT/'SHA256SUMS')=='7aca313848a93841f3cf27cfa37418917e1f74cf5319e2dab4cf4006c8f19055'
    assert digest(OUT/'02_install.sql')=='306144077f4f6235386cfafd1b3c83cc3e94c59dd2efd878ec508dbc70b918f8'
    extra=additions()
    base={r['id']:r for r in rules()}|expanded()
    assert len(base)==880
    merged=merge(base,extra)
    post=sql('03_postflight').replace('@COUNT@',str(len(merged))).replace('@NEW@',str(len(extra)))
    payload=json.dumps(extra,ensure_ascii=False,separators=(',',':'),allow_nan=False)
    assert '$delta$' not in payload
    ddl="""create table app96_private.d3_added(id text primary key,rule jsonb not null);
alter table app96_private.d3_added enable row level security;
insert into app96_private.d3_added select r->>'id',r from jsonb_array_elements($delta$"""+payload+"""$delta$::jsonb) r;
create view app96_private.d3_rules as
 select d.* from app96_private.d2_rules d where not exists(select from app96_private.d3_added a where a.rule->>'supersedes'=d.id)
 union all select id,rule,null::jsonb from app96_private.d3_added;
revoke all on app96_private.d3_rules,app96_private.d3_added from public,anon,authenticated;
create trigger d3_rule after update or delete on app96_private.d3_added for each row execute function app96_private.d2_changed();
"""
    acl="""do $$declare fn regprocedure;
begin
 for fn in select oid::regprocedure from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d3' loop
  execute format('revoke all on function %s from public,anon,authenticated',fn);
 end loop;
end $$;
revoke execute on function app96_private.d2_score(jsonb),app96_private.d2_progress(jsonb) from authenticated;
grant execute on function app96_private.d3_score(jsonb),app96_private.d3_progress(jsonb) to authenticated;
"""
    pre=sql('01_preflight')
    install='\n'.join(["begin;\nset local lock_timeout='3s';",pre,ddl,sql('supplement'),
                      *(sql(mode) for mode in MODES),functions(),acl,post,'commit;\n'])
    dest.mkdir(parents=True,exist_ok=True)
    files={'01_preflight':pre,'02_install':install,'03_postflight':post,'04_withdraw':sql('04_withdraw')}
    for k,v in files.items():
        (dest/(k+'.sql')).write_text(v)
    (dest/'SHA256SUMS').write_text(''.join(f'{digest(dest/(k+".sql"))}  {k}.sql\n' for k in files))
    print(len(extra),len(merged),digest(dest/'02_install.sql'),digest(dest/'SHA256SUMS'))


if __name__=='__main__':
    import sys
    build(Path(sys.argv[1]) if len(sys.argv)>1 else OUT.parent/'app96_d3')

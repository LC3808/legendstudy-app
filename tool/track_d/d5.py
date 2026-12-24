"""Build the D5 delta only. Never opens a database or downloads a document."""
import json
import os
import re
import sys
from pathlib import Path

import d4
from d3 import DATA, once, digest, merge
from d5_scope import mappings, dentistry, campus_names, GANGNEUNG

HERE=d4.HERE.parent/'app96_d5'
OUT=d4.OUT.parent/'app96_d4'
REV='d-20261224.5'


def previous():
    return merge(d4.previous(),d4.additions())


def additions(base):
    from d5_compare import comparisons
    from d5_weighted import weighted, gyeonggi
    items=[*gyeonggi(base),*weighted(base),*comparisons(),*dentistry(base)]
    for name in ('d5region','d5special'):
        items.extend(json.loads((DATA/(name+'.json')).read_text()))
    for r in items:
        assert r['revision']==REV and len(r['source']['sha256'])==64
        assert len({f['key'] for f in r['fields']})==len(r['fields']),r['id']
    assert len({r['id'] for r in items})==len(items)
    return items


def sql(name):
    return (HERE/(name+'.sql')).read_text()


def shift(code):
    return code.replace('d4_', 'd5_').replace('d3_rules','d4_rules').replace('d3_progress','d4_progress').replace(
        'd3_score','d4_score').replace("='d4'","='d5'").replace('D4_', 'D5_').replace('951','1110').replace(
        'd5_consent','d4_consent').replace('d-20261224.4',REV).replace('D4','D5').replace('D3','D4')


def functions():
    reuse=d4.sql('reuse')
    code=reuse[reuse.index('create function app96_private.d4_reuse'):]+d4.functions(['d4region','d4special'])
    code=re.sub(r'\bd4_(public_rule|points|minimum|result|score|benchmarks|rules|inputs|refresh|progress|scope|save|reuse)\b',r'd5_\1',code)
    code=once(code,"when r->>'mode' like 'd4region%' then app96_private.d4region(r,v)", """when r->>'mode'='d5gn' then app96_private.x28(r||jsonb_build_object('mode','x28exam',
   'fields',(select jsonb_agg(f) from jsonb_array_elements(r->'fields') f where left(f->>'key',2)<>'g_')),v)
 when r->>'formula' in ('dual_mean','area_mean','rank_credit') then app96_private.d5_weighted(r,v)
 when r->>'mode' like 'd5region%' then app96_private.d5region(r,v)
 when r->>'mode' like 'd5special%' then app96_private.d5special(r,v)
 when r->>'mode' like 'd4region%' then app96_private.d4region(r,v)""")
    code=once(code,"when r->>'mode' like 'd4region%' then app96_private.d4region_minimum(r,v)", """when r->>'mode'='d5special-cc' then app96_private.x28_minimum(r,v) when r->>'mode'='d5gn' then app96_private.x28_minimum(r,v||jsonb_build_object('g_en',v->'english'))
 when r->>'mode' like 'd5region%' then app96_private.d5region_minimum(r,v)
 when r->>'mode' like 'd4region%' then app96_private.d4region_minimum(r,v)""")
    code=once(code,"mine:=(v->>'mean')::numeric;", """mine:=case when left(r->>'formula',6)='d5cmp_' then app96_private.d5compare(r,v)
   else (v->>'mean')::numeric end;""")
    code=once(code,"'category',b->'category'", """'entry_year',t->'entry_year','raw',b->'raw_score','mean',b->'mean','category',b->'category'""")
    code=code.replace("r->>'mode'<>'d4region-school'", "r->>'mode' not in ('d4region-school','d5region-school')").replace(
        "(r->>'mode'='d4region-school' and scale=5","(r->>'mode' in ('d4region-school','d5region-school') and scale=5")
    code=once(code,"or aux->>'semester'='1'", "or r->>'semesters'='6' or aux->>'semester'='1'")
    code=once(code,"'service','standard_units'", "'service','standard_units','department'")
    code=code.replace('sc,un,tr)',"sc,un,tr,p_request->>'manual_unit')").replace(
        'goal.unit_id,goal.track_ids)','goal.unit_id,goal.track_ids,goal.manual_unit)').replace(
        'rec.unit_id,rec.track_ids)','rec.unit_id,rec.track_ids,rec.manual_unit)').replace('g.unit_id,g.track_ids from','g.unit_id,g.track_ids,g.manual_unit from')
    code=once(code,"select * from app96_private.d5_rules union all", """select * from app96_private.d5_rules union all
    select d.* from app96_private.d4_rules d where exists(
      select from app96_private.d5_added x where x.rule->>'supersedes'=d.id) union all""")
    code=once(code,"then a:=app96_private.d5_refresh", """and not exists(select from app96_private.d5_added x where x.rule->>'supersedes'=rec.rule_id)
   then a:=app96_private.d5_refresh""")
    code=once(code,'if rid is null then',"""if p_request->>'action'='units' then
  return jsonb_build_object('units',coalesce((select jsonb_agg(unit order by unit) from (
   select distinct p.unit from app96_private.d5_rules d join app96_private.d5_path p on p.rule_id=d.id
   where d.rule->>'university_id'=uid and d.rule->>'year'=p_request->>'year'
   and app96_private.d5_scope(d.rule,sc,null,null,null)
  ) n),'[]'));
 end if;
 if rid is null then""")
    code=once(code,"if r->>'formula'='credit_mean' and exists","if r->>'formula' in ('credit_mean','pair_distribution','career_attendance','dual_mean') and exists")
    return code


def encode(data):
    text=json.dumps(data,ensure_ascii=False,separators=(',',':'),allow_nan=False)
    assert not re.search(r'\$(delta|sites5|routes|labels)\$',text)
    return text


def build(dest):
    os.umask(0o077)
    assert digest(OUT/'SHA256SUMS')=='215d96e6062946855c526d44406d8bc41b0002402c872447e214a5e7ac58f3be'
    assert digest(OUT/'02_install.sql')=='14ecb09b8a49ba913c75ef6c0356cbcd8e13e7f463dbc7ed7b57c7a178e0f699'
    assert digest(OUT.parent/'d5region/gn28.pdf')==GANGNEUNG['sha256']
    base=previous()
    assert len(base)==1110
    extra=additions(base)
    merged=merge(base,extra)
    routes,sites=mappings(merged)
    labels={i:'·'.join(campus_names(r)) for i,r in merged.items() if campus_names(r) and campus_names(r)!=r['campus'].split('·')}
    pre=shift(d4.sql('01_preflight')).replace('<>7','<>8').replace('app96_private.d3_%','app96_private.d4_%').replace('app96_private.d3_extra','app96_private.d4_consent')
    pre=once(pre,"if to_regclass('app96_private.d4_consent') is null", """if not exists(select from pg_attribute where attrelid='public.admission_tracks'::regclass
 and attname='source_sha256' and not attisdropped) or to_regclass('app96_private.d4_consent') is null""")
    post=shift(d4.sql('03_postflight')).replace('@COUNT@',str(len(merged))).replace('@NEW@',str(len(extra))).replace("'d3_extra'", "'d5_path','d3_extra'")
    post=once(post,'if (select count(*)',f"""if (select count(*) from app96_private.d5_path)<>{len(routes)}
 or exists(select from app96_private.d5_path p left join app96_private.d5_rules r on r.id=p.rule_id where r.id is null)
 or (select count(*)""")
    ddl="""create table app96_private.d5_added(id text primary key,rule jsonb not null);
alter table app96_private.d5_added enable row level security;
insert into app96_private.d5_added select r->>'id',r from jsonb_array_elements($delta$"""+encode(extra)+"""$delta$::jsonb) r;
create view app96_private.d5_rules as
 with live as (
 select d.* from app96_private.d4_rules d where not exists(select from app96_private.d5_added a where a.rule->>'supersedes'=d.id)
 union all select id,rule,null::jsonb from app96_private.d5_added)
 select id,case when l.value is null then rule else rule||jsonb_build_object('campus',l.value) end rule,lookup
 from live left join jsonb_each_text($labels$"""+encode(labels)+"""$labels$::jsonb) l on l.key=id;
revoke all on app96_private.d5_rules,app96_private.d5_added from public,anon,authenticated;
create trigger d5_rule after update or delete on app96_private.d5_added for each row execute function app96_private.d2_changed();
"""
    scope=sql('scope').replace('@ROUTES@',encode(routes)).replace('@SITES@',encode(sites))
    acl="""do $$declare fn regprocedure;
begin
 for fn in select oid::regprocedure from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d5' loop
  execute format('revoke all on function %s from public,anon,authenticated',fn);
 end loop;
end $$;
revoke execute on function app96_private.d4_score(jsonb),app96_private.d4_progress(jsonb) from authenticated;
grant execute on function app96_private.d5_score(jsonb),app96_private.d5_progress(jsonb) to authenticated;
"""
    install='\n'.join(["begin;\nset local lock_timeout='3s';",pre,ddl,scope,sql('weighted'),sql('d5region'),sql('d5special'),
                       sql('d5compare'),functions(),acl,post,'commit;\n'])
    withdraw=shift(d4.sql('04_withdraw')).replace("where exists(select from app96_private.d3_extra",
        "where f.rule_id in (select id from app96_private.d5_added) or exists(select from app96_private.d3_extra")
    files={'01_preflight':pre,'02_install':install,'03_postflight':post,'04_withdraw':withdraw}
    dest.mkdir(parents=True,exist_ok=True)
    for k,v in files.items():
        (dest/(k+'.sql')).write_text(v)
    (dest/'SHA256SUMS').write_text(''.join(f'{digest(dest/(k+".sql"))}  {k}.sql\n' for k in files))
    print(len(extra),len(merged),len(routes),len(sites),digest(dest/'02_install.sql'),digest(dest/'SHA256SUMS'))


if __name__=='__main__':
    build(Path(sys.argv[1]) if len(sys.argv)>1 else OUT.parent/'app96_d5')

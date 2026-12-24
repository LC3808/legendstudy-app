"""Offline D6 package. Apply campus protection on D4 before the pinned D5."""
import re
import sys
from pathlib import Path
import d6_plans, d6_display
import d5, d6_scope, d6focus, d6school, d6exam, d6compare
from d5 import once, digest, encode
from d6focus import ALIASES

HERE=d5.HERE.parent/'app96_d6'
OUT=d5.OUT.parent/'app96_d5'
REV='d-20261224.6'


def previous():
    b=d5.previous()
    return d5.merge(b,d5.additions(b))


def merge(base,extra):
    return d5.merge({i:r for i,r in base.items() if i not in ALIASES},extra)


def additions(base):
    rows=[r for m in (d6focus,d6school,d6exam,d6compare) for r in m.additions(base)]
    rows.extend(d6focus.school27(base))
    rows.extend(d6_plans.additions(base))
    rows.extend(d6school.verified_tables(base))
    # Both fixed cohorts stay visible. The regular school path also supports
    # a combined result, using the exact same 900-point general exam rule.
    exam,=[r for r in rows if r['id']=='d6e-p28-knu-exam-1']
    old=base['p28-knu-sch']
    assert old['source']['sha256']==exam['source']['sha256'] and old['rank']==[100,99,97,94,0]
    assert old['semesters']==6 and old['scale']==5 and exam['maximum']==910
    rows.append(dict(old,id='d6t-p28-knu-sch',revision=REV,supersedes=old['id'],complete=True,
        scope=old['scope']+' 및 수능 합산(예체능 제외)',maximum=1010,checked_terms=6,
        source=dict(old['source'],pages=[44,45,48]),exam_part=exam,
        fields=old['fields']+exam['fields'],
        note=old['note']+' 일반학과는 교과 100점과 수능 900점을 더한 뒤 한국사 가산점 최대 10점을 반영해요. 예체능은 제외해요.'))
    d6school.refine(rows)
    assert all(r['revision']==REV and len(r['source']['sha256'])==64 for r in rows)
    assert len({r['id'] for r in rows})==len(rows)
    return rows


def sql(name):
    return (HERE/(name+'.sql')).read_text()


def shift(code):
    return code.replace('d5_','d6_').replace('d4_','d5_').replace('d5_consent','d4_consent').replace(
        "'d5'","'d6'").replace('D5','D6').replace('D4','D5').replace(d5.REV,REV).replace('<>1110','<>1222')


def functions():
    code=re.sub(r'\bd5_(?!weighted|added)', 'd6_',d5.functions())
    pts="when r->>'mode' like 'd5region%' then app96_private.d5region(r,v)"
    # Manual edits append revisions. Resolve each record first, then reject
    # duplicate subjects after folding only known national exam variants.
    code=once(code,"identity from public.manual_mock_scores where user_id=u",
              """identity from (select distinct on (id) * from public.manual_mock_scores
                 where user_id=u order by id,revision desc) latest""")
    code=once(code,"with exams as (","with raw_exams as (")
    code=once(code,"), recent as (select e,kind from exams", """), exams as (
      select e,case when s in ('국어 · 화법과 작문','국어 · 언어와 매체','수학 · 미적분','수학 · 기하','수학 · 확률과 통계')
        then split_part(s,' · ',1) else s end s,atime,kind,grade,identity from raw_exams
    ), recent as (select e,kind from exams""")
    code=once(code,"if not (v ?| array['g_ko'", """if r->>'attendance'='한국사에 응시했나요?' and g?'한국사' then
    v:=v||'{"attended":1}'::jsonb;
 end if;
 if not (v ?| array['attended','g_ko'""")
    code=once(code,"when r->>'mode' like 'x28%' then app96_private.x28(r,v)",
              "when r->>'formula' in ('standard_plan','plan_ab','plan_top3','plan_units','plan_pair_pending') then app96_private.d6plan(r,v) when r->>'mode' like 'x28%' then app96_private.x28(r,v)")
    code=once(code,"select jsonb_agg(jsonb_build_object('scale',scale,'year',t->'grade'",
              """select jsonb_agg(case when r->>'formula'='plan_ab' then
     jsonb_strip_nulls(jsonb_build_object('band',case b->>'course_profile'
      when 'achievement_ac' then 3 when 'achievement_ae' then 5 when 'standard' then 5 end))
     else '{}'::jsonb end || jsonb_build_object('scale',scale,'year',t->'grade'""")
    code=once(code,"'kind',case when (r->>'mode' in ('d4region-school'",
              """'kind',case when r->>'formula' in ('plan_ab','plan_top3') and b->>'rank_grade' is null then 'career'
       when (r->>'mode' in ('d4region-school'""")
    code=once(code,"when r->>'mode' like 'x27%' then app96_private.x27(r,v)",
        "when r?'checked_terms' then app96_private.d6_checked_terms(r,v) when r->>'mode' like 'x27%' then app96_private.x27(r,v)")
    code=once(code,"when r?'checked_terms' then", "when r?'exam_part' then app96_private.d6_combined(r,v) when r?'checked_terms' then")
    code=once(code,"r->>'mode' not in ('d4region-school'",
              "coalesce(r->>'formula','') not in ('knu','plan_ab','plan_top3') and r->>'mode' not in ('d4region-school'")
    code=once(code,pts,''.join(f"when r->>'mode'='{f}' then app96_private.{f}(r,v)\n "
            for f in ('d6focus','d6school','d6exam'))+pts)
    code=once(code,"r->>'mode'='d5gn' then app96_private.x28_minimum",
        """r->>'mode' in ('d6school','d6focus') and r->>'year'='2028' then app96_private.x28_minimum(r,v)
 when r->>'mode' in ('d5gn','d6exam') then app96_private.x28_minimum""")
    code=once(code,"when r->>'mode' in ('d5gn','d6exam')", "when r?'pnu_med' then app96_private.d6exam_minimum(r,v) when r->>'mode' in ('d5gn','d6exam')")
    code=once(code,'app96_private.d5compare(r,v)','app96_private.d6compare(r,v)')
    code=once(code,"k='history' and r?'minimum'","k='history' and r?'minimum' and r->>'mode'<>'d6exam'")
    code=once(code,"sc is not null and r->>'campus' like","sc is not null and r?'benchmarks' and r->>'campus' like")
    code=code.replace("'d4region-school','d5region-school'","'d4region-school','d5region-school','d6school','d6focus'")
    code=once(code,"'entry_year',t->'entry_year'","'enrollment',b->'enrollment_count','entry_year',t->'entry_year'")
    code=once(code,"'standard_units','department'","'standard_units','department','early','missed'")
    code=code.replace("r->>'formula'='common_split'","r->>'formula' in ('common_split','choice_matrix','category_split5')")
    code=once(code,'select * from app96_private.d6_rules union all',"""select * from app96_private.d6_rules union all
    select d.* from app96_private.d5_rules d where exists(
      select from app96_private.d6_added x where x.rule->>'supersedes'=d.id) union all""")
    code=once(code,'app96_private.d6_public_rule(rule) order by',
              "app96_private.d6_public_rule(app96_private.d6_selected(rule,p_request->>'manual_unit')) order by")
    code=once(code," if r?'basis_kind' and p_request",
              " r:=app96_private.d6_selected(r,p_request->>'manual_unit');\n if r?'basis_kind' and p_request")
    # Long scope lists hide the score. Keep the full list in the calculator.
    code=once(code,"rec.rule->>'track',rec.rule->>'scope'", """rec.rule->>'track',
      case when a is not null and length(rec.rule->>'scope')>75 then
        coalesce(nullif(rec.manual_unit,''),(select m.name from public.admission_units m
         where m.id=rec.unit_id and m.university_id=rec.university_id and m.year=rec.year),
         rec.rule->>'scope') else rec.rule->>'scope' end""")
    code=once(code,'from app96_private.d5_rules d where exists(', 'from app96_private.d5_rules d where d.id=any(array['+','.join(map(repr,ALIASES))+']) or exists(')
    code=once(code,'then a:=app96_private.d6_refresh',"""and exists(select from app96_private.d6_rules live where live.id=rec.rule_id)
   then a:=app96_private.d6_refresh""")


    return d6_display.integrate(code)


def build(dest):
    assert digest(OUT/'02_install.sql')=='5e78ac8ae0e541935b8c3e786f8c83d19f8d98b9c0459fd0c5a4c6a2c806e875'
    assert digest(OUT/'SHA256SUMS')=='6b85ea03256c764a5733abc6681acdc2e770dd9a3096a88e72a9b3f69cafe0e8'
    for row in (OUT/'SHA256SUMS').read_text().splitlines():
        h,name=row.split()
        assert digest(OUT/name)==h
    base=previous()
    assert len(base)==1222
    extra=additions(base)
    merged=merge(base,extra)
    sites=d6_scope.sites(base)
    routes,labels=d6_scope.paths(base,merged)
    guard=sql('campus').replace('@CAMPUS@',encode(sites))
    pre=shift((OUT/'01_preflight.sql').read_text()).replace('<>8','<>9')
    pre=once(pre,'if to_regclass',"""if to_regclass('app96_private.campus_delta') is null
 or (select count(*) from pg_proc where pronamespace='public'::regnamespace
     and proname in ('admissions_catalog_rows','admissions_university_detail','admissions_goal_save')
     and prosrc like '%app96_private.campus_visible(%')<>3
 or exists(select from app96_private.campus_delta d left join public.admission_campuses c
      on (c.id,c.university_id,c.name)=(d.id,d.university_id,d.label) where c.id is null)
 or to_regclass""")
    post=shift((OUT/'03_postflight.sql').read_text().replace('<>1222','<>'+str(len(merged)))
        .replace('<>4903','<>'+str(len(routes))).replace('<>350','<>'+str(len(extra))))

    ddl="""create table app96_private.d6_added(id text primary key,rule jsonb not null);
alter table app96_private.d6_added enable row level security;
insert into app96_private.d6_added select r->>'id',r from jsonb_array_elements($delta$"""+encode(extra)+"""$delta$::jsonb) r;
create view app96_private.d6_rules as
 with live as (
 select d.* from app96_private.d5_rules d where not (d.id=any(@ALIASES@)) and not exists(select from app96_private.d6_added a where a.rule->>'supersedes'=d.id)
 union all select id,rule,null::jsonb from app96_private.d6_added)
 select id,case when l.value is null then rule else rule||jsonb_build_object('campus',l.value) end rule,lookup
 from live left join jsonb_each_text($labels$"""+encode(labels)+"""$labels$::jsonb) l on l.key=id;
revoke all on app96_private.d6_rules,app96_private.d6_added from public,anon,authenticated;
create trigger d6_rule after update or delete on app96_private.d6_added for each row execute function app96_private.d2_changed();
"""
    ddl=ddl.replace('@ALIASES@','array['+','.join(map(repr,ALIASES))+']')
    scope=re.sub(r'do \$sites\$.*?end \$sites\$;', '',d5.sql('scope'),flags=re.S).replace('d5_', 'd6_').replace('@ROUTES@',encode(routes))
    acl="""do $$declare fn regprocedure;
begin
 for fn in select oid::regprocedure from pg_proc where pronamespace='app96_private'::regnamespace and left(proname,2)='d6' loop
  execute format('revoke all on function %s from public,anon,authenticated',fn);
 end loop;
end $$;
revoke execute on function app96_private.d5_score(jsonb),app96_private.d5_progress(jsonb) from authenticated;
grant execute on function app96_private.d6_score(jsonb),app96_private.d6_progress(jsonb) to authenticated;
"""
    install='\n'.join(["begin;\nset local lock_timeout='3s';",pre,ddl,scope,sql('focus'),
        sql('d6_display'),sql('d6plan'),sql('d6school'),sql('d6exam'),sql('d6compare'),sql('d6_selected'),functions(),acl,post,'commit;\n'])
    withdraw=shift((OUT/'04_withdraw.sql').read_text())
    files={'00_before_d5':guard,'01_preflight':pre,'02_install':install,'03_postflight':post,'04_withdraw':withdraw}
    # The APP92 contract is independent of Track D. Keep its atomic guard,
    # apply and non-destructive withdrawal separate from the score transaction.
    meals=HERE.parent/'meal_post_newlines_20261224'
    for name,filename,pin in [
        ('05_meal_apply','apply.sql','5afe7f0195f7113b1a66dab621de3c15b6861283e4c62fb43060b39155c53407'),
        ('06_meal_withdraw','rollback.sql','c12891006ec25c94519da1a7f7a913397adcca5be74f9e670bf0f4ab6afbe1a6')]:
        assert digest(meals/filename)==pin
        files[name]=(meals/filename).read_text()
    if dest.exists() and any(dest.iterdir()):
        raise FileExistsError('Choose a new directory to preserve prior packages')
    dest.mkdir(parents=True,exist_ok=True)
    for k,v in files.items():
        (dest/(k+'.sql')).write_text(v)
    (dest/'SHA256SUMS').write_text(''.join(f'{digest(dest/(k+".sql"))}  {k}.sql\n' for k in files))
    print(len(extra),len(merged),len(routes),len(sites),digest(dest/'02_install.sql'),digest(dest/'SHA256SUMS'))


if __name__=='__main__':
    build(Path(sys.argv[1]) if len(sys.argv)>1 else OUT.parent/'app96_d6_r6')

"""Isolated SQL fixtures. Run against the candidate after installing d3region.sql."""
import json
from pathlib import Path

rows = {r['id'].removeprefix('d3region-'):r
        for r in json.loads(Path('data/track_d/d3region.json').read_text())}


def literal(value):
    return "'" + json.dumps(value,ensure_ascii=False).replace("'", "''") + "'::jsonb"


def check(key, values, score, minimum=False):
    r = rows[key]
    assert set(values) <= {f['key'] for f in r['fields']} | {'courses'}
    fn = 'd3region_minimum' if minimum else 'd3region'
    expected = dict(status=score) if minimum else dict(score=score)
    print(f"""do $$ declare result jsonb;
    begin result:=app96_private.{fn}({literal(r)}, {literal(values)});
    if (result @> {literal(expected)}) is not true then
      raise exception '{key} %',result;
    end if; end $$;""")


def course(g,u,s='국어',category='general',y=1,t=1):
    base = dict(subject=s,year=y,term=t,credits=u,scale=9,category=category)
    if isinstance(g,int):
        return dict(base, grade=g, kind='rank')
    return dict(base,kind='career',achievement=g)


print('begin;')
# Jeju 2027, PDF p.76. Science experiments are unranked common courses.
common = [course(g,u,category='common',t=t) for t,items in
          enumerate([[3,2,2,2,2],[3,2,2,1]],1) for g,u in
          [(g,3 if g==1 else 4) for g in items]]
general = [course(g,u,y=2) for g,u in [(2,4)]*3+[(1,4)]*3+[(1,3)]*2]
general += [course(g,u,y=3) for g,u in [(2,4),(1,4),(1,4),(3,3),(2,3)]]
career = [course(g,2,s,'career',2,t) for t in [1,2]
          for s,g in [('수학','B'),('체육','B'),('예술','A')]]
career += [course('A',2,s,'career',3) for s in ['사회','과학']]
jj = dict(semester=0,confirmed=1,courses=common+general+career+[course('A',1,'과학','common')])
check('jj-reg-vet',jj,986.6)
# Official 2027 Jeju calculator, all categories, E8=1/9. Other entries identical.
for grade, expected in [(1,988.0),(9,982.5)]:
    check('jj-reg-vet',dict(jj,courses=[dict(common[0],grade=grade),*jj['courses'][1:]]),expected)
check('jj-std-med',dict(jj,courses=[dict(common[0],category=None),*common[1:]]),None)
check('jj-std-med',dict(jj,courses=[common[0]]),None)
check('jj-reg-nurse',dict(jj,courses=[common[0],course(2,4,t=2)]),972)
check('jj-reg-med',dict(exam=1,g_ko=2,g_math=2,g_inq1=3,g_inq2=2),'met',True)
check('jj-reg-med',dict(exam=2,g_ko=2,g_math=2,g_inq1=3,g_inq2=2),'unmet',True)
# Jeonbuk 2027 draft, PDF p.54. The 50% applicant credit threshold is external.
jb = dict(semester=0,confirmed=1,standard_units=1,
          courses=[course(g,u) for g,u in [(4,4),(6,3),(2,5),(1,4),(7,2),(4,1)]])
check('jbsu-0-med',jb,988.95)
jb['courses'] += [course(g,u,category='career') for g,u in [('A',2),('B',3),('C',3)]]
check('jbsu-2-vet',jb,989.65)
check('jbsu-2-vet',dict(jb,standard_units=0),None)
check('jbsu-2-vet',dict(jb,courses=jb['courses']+[course('C',4,category='career')]),None)
grades=dict(exam=1,g_ko=1,g_math=1,g_en=2,g_inq1=2,g_inq2=3)
check('jbsu-0-med',grades,'unmet',True)
check('jbsu-1-med',grades,'met',True)
# Gangneung / Wonju, PDF p.60. Compare 50 and 80 credits to the 70-credit floor.
for u,expected in [(50,794.286),(80,1000)]:
    check('kw-g-reg-clinical',dict(semester=0,confirmed=1,courses=[course(1,u)]),expected)
check('kw-g-reg-clinical',dict(exam=1,g_ko=1,g_math=3,g_inq1=2),'met',True)
check('kw-g-reg-clinical',dict(exam=1,g_ko=1,g_math=5,g_inq1=2,g_en=1),'unmet',True)
kw=dict(semester=0,confirmed=1,courses=[course(1,3,s) for s in ['국어','영어','수학','사회','과학'] for _ in range(3)])
check('kw-w-std',dict(kw,courses=kw['courses']+[course(9,5,'한국사')]),1000)
check('kw-w-reg',dict(kw,courses=kw['courses']+[course('C',3,'수학','career')]),991)
# Kookmin 2027 pp.52–53. Standard scores, mixed inquiry, history adjustment.
km=dict(ko=120,math=130,english=2,history=5,inq1=60,inq2=65)
check('km-ga-a',km,657.8)
check('km-na-c',{k:v for k,v in km.items() if k!='math'},683.3)
check('km-da-b',km,None)
check('km-da-b',dict(km,math_kind=1,inq1_kind=1,inq2_kind=0),678.8)
for name,r in rows.items():
    check(name,{},None)
    if name.startswith('jj-'):
        check(name,dict(jj,courses=jj['courses']+[course('A',2,'체육','physical_education')]),986.6)
    elif name.startswith('jbsu-'):
        check(name,jb,989.65)
    elif name.startswith('kw-'):
        check(name,dict(semester=0,confirmed=1,courses=[course(1,5,s) for s in
              ['국어','수학','영어','과학','사회'] for _ in range(3)]),1000)
    else:
        fields = {f['key'] for f in r['fields']}
        values = dict(km,math_kind=0,inq1_kind=0,inq2_kind=0)
        check(name,{k:v for k,v in values.items() if k in fields},
              683.3 if name.endswith('-c') else 662.8 if name.endswith('-b') else 657.8)
    if r['school']:
        check(name,dict(semester=0,confirmed=1,standard_units=1,
              courses=[dict(course(1,5),scale=5)]) if 'standard_units' in {f['key'] for f in r['fields']}
              else dict(semester=0,confirmed=1,courses=[dict(course(1,5),scale=5)]),None)
print('rollback;')

"""Emit a transaction-only verification script for the isolated candidate DB."""
import json
from special import build, DATA

rules = build()
assert rules == json.loads((DATA / 'special.json').read_text())
print('begin;')
count = 0


def check(id_, values, expected, fn='special'):
    global count
    rule, = [r for r in rules if r['id'] == 'sp-'+id_]
    assert set(values) <= {f['key'] for f in rule['fields']} | {'courses'}
    encode = lambda d: "'"+json.dumps(d,ensure_ascii=False).replace("'","''")+"'::jsonb"
    print(f"""do $$ declare actual jsonb;
    begin actual:=app96_private.{fn}({encode(rule)},{encode(values)});
    if (actual @> {encode(expected)}) is not true then
      raise exception 'special case {count} ({id_}) failed %',actual;
    end if; end $$;""")
    count += 1


for r in rules:
    name = r['id'][3:]
    check(name, {}, dict(score=None))
    check(name, {}, dict(status='unknown'), 'd_check')
    check(name, {next(iter(r['checks'])):2}, dict(status='unmet'), 'd_check')
    check(name, {}, dict(status='unknown' if 'minimum' in r else 'none'), 'special_minimum')

# KOREATECH guide, pp.30–31. Keep the cross-subject top three, including social studies.
base = [dict(subject=s,year=y,term=1,credits=8,kind='rank',scale=9,grade=g)
        for y in [1,2,3] for s,g in zip(['국어','수학','영어','과학'],[2,2,3,4])]
career = [dict(subject=s,year=y,term=t,credits=2,kind='career',scale=9,achievement=g)
          for s,y,t,g in [('과학',1,1,'A'),('수학',1,2,'B'),('사회',2,1,'A'),('영어',3,1,'B')]]
school = dict(confirmed=1,semester=1,courses=base+career)
check('tech27-general-stem',school,dict(score=100.49,parts={'교과':97.88,'진로 가산':2.61}))
check('tech27-general-stem',dict(school,courses=base+career[:1]),dict(score=98.86))
check('tech27-general-stem',dict(school,confirmed=0),dict(score=None))
check('tech27-general-stem',dict(school,courses=base+[dict(career[0],subject='체육·예술')]),dict(score=97.88))
check('tech27-general-stem',dict(school,courses=base+[dict(career[0],subject='정보')]),dict(score=98.86))
check('tech27-general-stem',dict(school,courses=base+[dict(base[0],scale=5)]),dict(score=None))
check('tech27-general-stem',dict(school,semester=0,courses=base+[dict(base[0],year=3,term=2,grade=9)]),dict(score=97.88))
# KOREATECH regular guide pp.13–14 illustrates A. The superior B must win.
sat = dict(ko=84,math=85,english=2,calculus=1,inq1=91,history_ok=1,sat=1)
check('tech27-sat-stem',sat,dict(score=91.43,parts={'산식 A':90.73,'산식 B':91.43}))
check('tech27-sat-stem',dict(sat,history_ok=2),dict(score=None))
check('tech27-sat-social',dict(ko=87,math=85,english=3,inq1=90.5,history_ok=1,sat=1),dict(score=89.08))
check('tech28-sat-stem',dict(ko=90,math=80,english=3,inq1=90,sat=1),dict(score=87.5))
c = dict(subject='수학',year=2,term=1,scale=5,credits=3,kind='rank',grade=3,achievement='A')
courses = [c,dict(c,kind='career',achievement='B')]
check('tech28-general-stem',dict(confirmed=1,courses=courses),dict(score=86))
check('tech28-regional-stem',dict(confirmed=1,courses=courses),dict(score=96))
# POSTECH guide p.19, including fractional means and choice restrictions.
grades = dict(g_math=2,g_en=9,g_ko=9,g_inq1=2,g_inq2=2,calculus=1)
check('post27-ii',grades,dict(status='met'),'special_minimum')
check('post27-ii',dict(grades,g_math=3,g_inq1=1),dict(status='unmet'),'special_minimum')
check('post27-ii',dict(grades,calculus=0),dict(status='unmet'),'special_minimum')
check('post27-ii',dict(g_math=2,g_en=1),dict(status='unknown'),'special_minimum')
check('post28-ii',dict(g_math=2,g_inq2=2),dict(status='met'),'special_minimum')
grades = dict(g_math=9,g_ko=4,g_en=7,g_inq1=4,g_inq2=9)
for key,status in [('tech27-regional-stem','met'),('tech28-regional-stem','unmet'),
                   ('tech28-regional-design','met'),('tech27-general-social','met')]:
    check(key,grades,dict(status=status),'special_minimum')
standard = dict(ko=120,math=130,inq1=70,inq2=80,english=1,history=3,subjects_ok=1,sat=1)
check('kent27-sat',dict(standard,english=2,history=6),dict(score=396))
check('kent28-sat',standard,dict(score=None,parts={'수능 환산':400,'수능 반영분':360}))
check('kent28-sat',dict(standard,engineering=1),dict(score=380,parts={'공학역량 반영분':20}))
check('gist27-sat',dict(math=130,g_math=4,g_inq1=3,type1=0,g_inq2=3,type2=1),
      dict(score=None,parts={'수학':195,'수학 감점':-5,'과탐 1 감점':-4,'과탐 2 감점':0}))
graduate = dict(confirmed=1,semester=1,courses=[dict(c,scale=9,term=2,year=3),dict(c,kind='career',scale=9,achievement='B')])
check('tech28-general-stem-graduate',graduate,dict(score=85))
check('tech28-regional-stem-graduate',graduate,dict(score=83.5))
check('tech28-regional-stem-graduate',dict(graduate,semester=0),dict(score=None))
check('unist28-sat',standard,dict(score=511))
check('unist28-sat',dict(standard,subjects_ok=0),dict(score=None))
for k,parts in [('kaist',{'영어':95,'한국사':8}),('gist',{'영어':97,'한국사':5}),('unist',{'영어':95,'한국사':4})]:
    check(k+'27-sat',dict(ko=120,english=2,history=3,subjects_ok=1,sat=1),dict(score=None,parts=parts))
print(f"select 'SPECIAL {count} checks across {len(rules)} rules' as result; rollback;")

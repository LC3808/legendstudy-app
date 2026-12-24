"""Isolated plan checks. No live data or persisted fixtures."""
import json
from d5region import DATA,build

rows = list(build())
assert rows == json.loads((DATA/'d5region.json').read_text())
cases = {r['id'].removeprefix('d5region-p28-'):r for r in rows}
print("""begin;
do $$ begin
 if inet_server_addr() is not null or current_setting('listen_addresses')<>'' or session_user<>'localqa' then
  raise exception 'LOCAL_ONLY';
 end if;
end $$;""")


def literal(item):
    return "'" + json.dumps(item,ensure_ascii=False).replace("'", "''") + "'::jsonb"


def case(k,v,expected,fn='d5region'):
    r = cases[k]
    assert set(v) <= {f['key'] for f in r['fields']} | {'courses'}
    print(f"""do $$declare a jsonb;
    begin a:=app96_private.{fn}({literal(r)},{literal(v)});
    if (a @> {literal(expected)}) is not true then raise exception '{k} %',a; end if;
    end $$;""")


def course(scale=5, **kw):
    return dict(scale=scale,name='문학',subject='국어',grade=1,achievement='A',credits=2,
                year=1,term=1,kind='rank')|kw


def grade(k,courses,score,**kw):
    v=dict(confirmed=1,courses=courses)
    if cases[k]['formula'] in ('rank_attendance','choice_attendance','career_attendance'):
        v.update(absences=0,late=0)
    if any(f['key']=='department' for f in cases[k]['fields']):
        v['department']=2
    case(k,v|kw,dict(score=score))


# Jeju p.40. The official example gives distribution score 13.1,
# relative score -2.27 and 840 points, irrespective of the rank field.
example=course(raw=39,mean=70,distribution=dict(A=11.2,B=24.3,C=31.7,D=24.3,E=8.5),grade=5,achievement='E')
fusion=[course(category='convergence',name='융합'+str(i),year=2,kind='career',grade=None,achievement='E') for i in range(3)]
for k,r in cases.items():
    first=course(r['scale'])
    exam={f['key']:1 for f in r['fields'] if f['key'].startswith('g_') or f['key']=='history'}
    case(k,exam,dict(status='unknown'),'d5region_minimum')
    case(k,exam|dict(attended=1),dict(status='met'),'d5region_minimum')
    case(k,{a:9 for a in exam}|dict(attended=1),dict(status='unmet'),'d5region_minimum')
    checks={key:1 for key in r['checks']}
    for result,status in [(0,'unknown'),(1,'met'),(2,'unmet'),(3,'university')]:
        case(k,checks|{next(iter(checks)):result},dict(status=status),'d2_check')
    if r['formula']=='relative_mean':
        if r['scale']==5:
            rows=[example]+fusion
            grade(k,rows,777.8 if r['maximum']==850 else 915)
        else:
            rows=[first,course(9,term=2)]
            grade(k,rows,r['maximum'])
    elif r['formula']=='subject_share':
        rows=[course(r['scale'],subject=sub) for sub in r['subjects'][:5]]
        grade(k,rows,r['maximum'])
    elif r['formula']=='career_attendance':
        rows=[first]+[c|dict(achievement='A') for c in fusion]
        grade(k,rows,r['maximum'])
    else:
        rows=[first]
        grade(k,rows,r['maximum'])
    grade(k,rows,None,confirmed=0)
    grade(k,rows+[rows[0]],None)
    grade(k,rows+[course(9 if r['scale']==5 else 5)],None)


kw='471-9-5'
for days,late,bonus in [(0,2,3),(0,3,0),(2,0,-3),(3,3,-6),(6,0,-9),(9,0,-12),(10,0,-15)]:
    grade(kw,[course(grade=2,achievement='C')],931+bonus,absences=days,late=late)
grade('476-4-9',[course(9,grade=4),course(9,year=3,term=2,grade=9)],929)
case(kw,dict(confirmed=1,courses=[course()]),dict(score=None))
grade('491-5-5',[course(grade=3),course(subject='수학',grade=5)],748.8,department=1)
grade('491-5-5',[course()],None,department=0)
grade('491-5-5',[course(subject='사회',category='convergence')],None)
grade('481-3-5',[course(grade=2),course(subject='과학')],380,department=1)
grade('481-3-5',[course(grade=2),course(subject='과학',credits=1)],386.67)
jj='616-7-5'
grade(jj,[example]+fusion[:-1],None)
grade(jj,[example|dict(mean=None)]+fusion,None)
grade(jj,[example|dict(distribution=dict(A=100))]+fusion,None)
grade(jj,[example|dict(raw=100)]+fusion,955)
grade('616-7-9',[course(9)]+[course(9,year=2,grade=None,kind='career',achievement=a,name='진로'+str(i)) for i,a in enumerate('ABCC')],977.5)
grade('612-7-5',[course(grade=2)],626,department=1)
grade('612-7-5',[course(grade=2)],605,department=2)
grade('612-7-5',[course(grade=2)],584,department=3)
grade('612-7-5',[course(grade=2)],None,department=0)
grade('612-7-9',[course(9,grade=3)],632,department=1)
grade('609-5-5',[course()]+fusion,978,late=63)
grade('609-5-5',[course()]+fusion[:2],None)
grade('469-3-5',[course(grade=3)],95.4,late=4)
grade('469-3-5',[course(grade=3,category='career')],99,late=4)
grade('631-3-5',[course(grade=None,kind='career',category='convergence',subject='사회',achievement='B',
    distribution=dict(A=5,B=25,C=35,D=25,E=10))],75)
grade('631-3-9',[course(9,grade=None,kind='career',achievement='B',distribution=dict(A=5,B=25,C=70))],95)
grade('608-4-5',[course(),course(grade=3,subject='기타')]+fusion,965.5,department=1)
grade('608-4-5',[course(),course(grade=3,subject='기타')]+fusion,988,department=2)
print('rollback;')

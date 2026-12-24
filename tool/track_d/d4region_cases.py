"""Generate isolated rollback checks against an installed regional candidate."""
import json
from d4region import build, DATA

rows = list(build())
assert rows == json.loads((DATA/'d4region.json').read_text())
index = {r['id'].removeprefix('d4region-'):r for r in rows}
print("""begin;
do $$ begin
 if inet_server_addr() is not null or current_setting('listen_addresses')<>'' or session_user<>'localqa' then
  raise exception 'LOCAL_ONLY';
 end if;
end $$;""")


def literal(item):
    return "'" + json.dumps(item, ensure_ascii=False).replace("'", "''") + "'::jsonb"


def case(key, v, expected, fn='d4region'):
    r = index[key]
    assert set(v) <= {f['key'] for f in r['fields']} | {'courses'}
    print(f"""do $$declare a jsonb;
    begin a:=app96_private.{fn}({literal(r)},{literal(v)});
    if (a @> {literal(expected)}) is not true then raise exception '{key} %',a; end if;
    end $$;""")


def course(grade=1, term=1, credits=2, scale=9, **kw):
    c = dict(name='국어',subject='국어',grade=grade,year=1,term=term,credits=credits,
             kind='rank' if grade else 'career',scale=scale)
    return c|kw


def transcript(key, courses, score, **kw):
    v = dict(confirmed=1, courses=courses)
    if key.startswith('x27-'):
        v['semester'] = 0
    if key.startswith('jn-'):
        v.update(absences=0, late=0)
    case(key, v|kw, dict(score=score))


for k, r in index.items():
    five = r['scale']==5
    # 2028 CBNU plan p.24. Common Korean 1, rank 1, achievement B = 9.5.
    first = course(scale=r['scale'], achievement='B' if five else None)
    transcript(k,[first],78 if five else r['maximum'])
    transcript(k,[first],None,confirmed=0)
    transcript(k,[course(scale=9 if five else 5)],None)
    transcript(k,[first,first],None)
    exam = {f['key']:1 for f in r['fields'] if f['key'].startswith('g_')}
    if exam:
        gate = 'attended' if k.startswith('p28-') else 'exam'
        for answer, status in [(0,'unknown'),(1,'met'),(2,'unmet')]:
            case(k,exam|{gate:answer},dict(status=status),'d4region_minimum')
        case(k,{x:9 for x in exam}|{gate:1},dict(status='unmet'),'d4region_minimum')
    checks = {x:1 for x in r['checks']}
    if k.startswith('x27-'):
        checks['semester'] = 0
    for answer, status in [(0,'unknown'),(1,'met'),(2,'unmet'),(3,'university')]:
        case(k,checks|{next(iter(r['checks'])):answer},dict(status=status),'d2_check')


jn = 'jn-1-med'
# p.50 comparative career example (222.521 * 0.06666); engineered credit ratio.
case(jn,dict(confirmed=1,courses=[course(1,credits=89.0084),course(9,term=2,credits=.9916)]),
     dict(score=None,parts={'진로선택 비교내신':14.83}))
case(jn,dict(confirmed=1,courses=[course(1)]),dict(score=None,parts={'석차등급산출과목':885}))
transcript(jn,[course(9)],763)
transcript(jn,[course(1),course(9,term=2,year=3)],1000)
career3 = [course(None,achievement=a,name='진로'+str(i)) for i,a in enumerate('ABC')]
transcript(jn,[course()]+career3,994)
transcript(jn,[course()]+career3[:2],1000)
transcript(jn,[course()]+career3+[course(None,achievement='A',name='물리')],998)
transcript(jn,[course()],999.524,late=3)
transcript(jn,[course()],1000,late=2)
transcript(jn,[course()],990,late=3,absences=21)
transcript(jn,[course()],None,late=64)
transcript(jn,[course(1),course(9,2,6)],820)
for math,inq,status in [(2,2,'met'),(2,3,'unmet'),(5,1,'unmet')]:
    case(jn,dict(exam=1,g_ko=1,g_en=8 if math==2 else 1,g_math=math,g_inq1=2,g_inq2=inq),
         dict(status=status),'d4region_minimum')


cb, cn, prior, current = 'x27-cb-std-med-9','x27-cn-std-med-9','p28-cb-0-7-9','p28-cb-0-7-5'
pair = [course(1),course(4,2,6)]
transcript(cn,pair,77.5)  # (2*100 + 6*70)/8
transcript(cb,pair,77)    # (10 + 8.5)/2 *4+40
transcript(prior,pair,76)
both = [course(1),course(4,2,6,year=3)]
transcript(cn,both,100)
transcript(cn,both,77.5,semester=1)
transcript(cb,both,75.5,semester=1)
transcript(prior,both,74)
transcript(cb,[course(1),course(2,2,1,name='독서')],79.33)
for b, points in [(96.1,80),(96,78),(89,76),(77,74),(60,72),(40,70),(23,68),(11,56),(4,40)]:
    c = course(None, achievement='B', distribution=dict(A=round(100-b,1), B=b,C=0))
    transcript(cb, [c], points)
transcript(cn,[course(None,achievement='C',distribution=dict(A=25,B=55,C=20))],40)
transcript(cb,[course(None,achievement='A')],80)
transcript(cn,[course(None,achievement='B')],None)
transcript(cn,[course(None,achievement='B',distribution=dict(A=10,B=10,C=10))],None)
transcript(current,[course(None,achievement='B',scale=5,distribution=dict(A=10,B=60,C=20,D=10,E=0))],None)
case(current,dict(confirmed=1,courses=[course(None,achievement='C',scale=5,distribution=dict(A=20,B=14,C=50,D=10,E=6))]),
     dict(score=None,parts={'석차 없는 과목 · 성취도 분포 환산 3점':3}))
# CNU official p.26. Korean 4, math 3, English 1, inquiry 3/2.
exam = dict(g_ko=4,g_math=3,g_en=1,g_inq1=3,g_inq2=2,exam=1)
case('x27-cn-std-human-9',exam,dict(status='met'),'d4region_minimum')
case('x27-cn-std-vet-9',exam,dict(status='unmet'),'d4region_minimum')
case('x27-cb-dr-0-9',dict(exam=1,g_ko=2,g_math=2,g_en=9,g_inq1=2),dict(status='met'),'d4region_minimum')
case('p28-cb-dr-1-5',dict(attended=1,g_ko=2,g_math=3,g_en=9,g_inq2=2),dict(status='unmet'),'d4region_minimum')
print('rollback;')

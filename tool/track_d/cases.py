"""Run against a local, synthetic database only. Export display cases without raw PDFs."""
from pathlib import Path
import subprocess
import json
import sys
from rules import rules

RULES = {r['id']:r for r in rules()}
CASES = []
LOCAL = '00000000-0000-0000-0000-000000000001'


def execute(sql, expect_error=None):
    cmd = ['psql','-XAtq','-v','ON_ERROR_STOP=1','-h',sys.argv[1],'-p','55496','-U','localqa']
    assert sys.argv[1].startswith('/private/tmp/') and '..' not in sys.argv[1]
    p = subprocess.run(cmd, input=sql, text=True, capture_output=True)
    if expect_error:
        assert p.returncode and expect_error in p.stderr, (p.stdout[:120],p.stderr[:500])
    elif p.returncode:
        raise RuntimeError(p.stderr[:800])
    return p.stdout.strip()


def rpc(request):
    body=json.dumps(request,ensure_ascii=False).replace("'","''")
    return f"select public.admissions_score('{body}'::jsonb);"


def session(user=LOCAL):
    return f"set role authenticated; set test.uid='{user}';"


def case(key, values, scenario=None, target=None):
    req=dict(university_id=RULES[key]['university_id'],rule_id=key,values=values)
    if scenario:
        req['scenario']=scenario
    if target:
        req['target']=target
    res=json.loads(execute(session()+rpc(req)))
    CASES.append(dict(request=req,response=res))
    return res


def course(subject,grade,credits,scale=9,achievement=None):
    return dict(subject=subject, name=subject,kind='career' if grade is None else 'rank', scale=scale,
                grade=grade, credits=credits, achievement=achievement,year=1,term=1)


def sample():
    courses=[course(k,int(v[0]),int(v[1])) for k,values in {
        '국어':'24 24 34 24','수학':'34 34 34 24','영어':'24 44 13 24 33 23',
        '사회':'24 44 23 14 13','과학':'44 44 24 34'}.items() for v in values.split()]
    courses.extend(course(s,None,u,achievement=a) for s,u,a in [
        ('국어',3,'A'),('수학',3,'A'),('수학',2,'B'),('사회',4,'A'),('사회',2,'A')])
    v=dict(confirmed=1,semester=0,courses=courses,absences=1,service=15,domestic=1,terms=1,
           principal=1,g_ko=3,g_math=3,g_en=4,g_inq1=4,g_inq2=5,history=3,exam_kind='manual')
    return v


def display():
    for year in (2027,2026,2025):
        v=sample()
        if year==2027:
            v['late']=0
        case(f'khu-{year}-human',v,dict(g_math=2,courses=[dict(c,grade=2) if c['grade']==3 and c['subject']=='수학'
            else c for c in v['courses']]),dict(g_en=1,courses=[dict(c,grade=1) if c['grade'] else c for c in v['courses']]))
    standard=dict(ko=131, math=128, english=2, history=3, inq1=93, inq2=96, type1=0, type2=0,
                  graduate=1, required=1,exam_kind='csat',exam_year=2026)
    case('ys-2027-regular-0',standard,dict(math=133),dict(english=1,ko=136))
    case('ys-2028-human',dict(confirmed=1, courses=[course('국어',2,3,5,'A'),course('영어',3,2,5,'B')],
         g_ko=2,g_math=3,g_en=2,g_inq1=3,g_inq2=4,history=4,senior=1,domestic=1),dict(g_math=2))
    case('ys-2028-regular-0',dict(ko=131,math=128,english=2,history=3,inq1=70,inq2=65),dict(ko=136))
    case('guide-2027-19-regional',dict(english=3,history=6),dict(english=2))
    case('ys-2027-regular-0',dict(ko=131,english=2))
    for c in CASES:
        a=c['response']['actual']
        print(c['request']['rule_id'],a['score'],a['state'],a['minimum']['status'])
    Path(sys.argv[1],'cases.json').write_text(json.dumps(dict(cases=CASES),ensure_ascii=False,indent=2))


if __name__=='__main__':
    display()

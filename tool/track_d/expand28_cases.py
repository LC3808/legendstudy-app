"""2028 plan contract tests. Run only on an isolated database with the candidate installed."""
import json
from pathlib import Path
import subprocess

RULES = json.loads(Path('data/track_d/expand28.json').read_text())
BY_ID = {r['id']: r for r in RULES}
assert len(RULES) == len(BY_ID)


def course(grade=1, achievement='A', credits=3, term=1, year=1):
    return dict(subject='국어', name='공통국어1', grade=grade, achievement=achievement,
                term=term, year=year, credits=credits, scale=5, kind='rank')


def grades(n):
    return dict(g_ko=n, g_math=n, g_en=n, g_inq1=n, g_inq2=n, history=n, attended=1, en_share=2)


def fixtures():
    for r in RULES:
        key = r['id']
        assert r['phase'] in ('수시','정시') and r['stage']=='plan' and r['year']==2028 and not r['complete']
        assert r['university']!='연세대학교'
        fields = {f['key'] for f in r['fields']}
        assert len(fields)==len(r['fields']) and r['checks'].keys() <= fields
        for src in [r['source'], r.get('minimum_source', r['source'])]:
            assert src['url'].startswith('https://') and len(src['sha256'])==64 and all(src['pages'])
        if 'minimum' in r:
            for n, verdict in [(1,'met'), (9,'unmet'), (None,'unknown')]:
                if r.get('unresolved_inquiry') and verdict=='unmet':
                    verdict='unknown'
                yield key, {k:v for k,v in grades(n).items() if k in fields and v is not None}, 'minimum',verdict
        if r['checks']:
            data = {k:1 for k in r['checks']}
            yield key,data,'eligibility','met'
            yield key,{**data,next(iter(data)):2},'eligibility','unmet'
            yield key,{},'eligibility','unknown'
        if r.get('formula')=='gc-ach':
            top=[dict(course(), subject='사회') for _ in range(10)]
            yield key,dict(confirmed=1,courses=top),'score',100
            yield key,dict(confirmed=1,courses=top[:9]),'score',None
            yield key,dict(confirmed=1,courses=top+[dict(course(credits=4),subject='과학')]),'score',None
        elif r['school']:
            assert 'confirmed' in fields
            yield key,dict(confirmed=1,courses=[course()]),'score',None if r['formula']=='dk' else r['maximum']
            yield key,dict(confirmed=0,courses=[course()]),'score',None
            yield key,dict(confirmed=1,courses=[course(6)]),'score',None
        if r['mode']=='x28exam' and r.get('weights'):
            assert sum(r['weights'].values())==100
            data={k:1 if k in ('english','history') else 100 for k in fields if k not in r['checks']}
            yield key,data,'score',r['maximum']
            yield key,{k:v for k,v in data.items() if k!='english'},'score',None
    # Jeju plan PDF p.42, official Korean literature example.
    jj=dict(raw=39,mean=70,share_a=11.2,share_b=24.3,share_c=31.7,share_d=24.3,share_e=8.5)
    yield 'p28-jj-relative',jj,'part:과목 분포점수',13.1
    yield 'p28-jj-relative',jj,'part:과목 상대점수',-2.27
    yield 'p28-jj-relative',jj,'score',840
    yield 'p28-jj-relative',dict(jj,share_e=9),'score',None
    yield 'p28-jj-fusion',dict(fusion1=1,fusion2=3,fusion3=5,credits1=2,credits2=3,credits3=5),'score',961
    # Percentile and standard score inputs must stay separate. Jeju takes the
    # stronger inquiry except when integrated science is compulsory.
    jj_exam = dict(ko=90,math=80,english=3,inq1=95,inq2=75,history=6)
    yield 'p28-jj-exam-2',jj_exam,'score',894.6
    yield 'p28-jj-exam-3',{k:v for k,v in jj_exam.items() if k!='inq1'},'score',834.6
    cb_exam = dict(ko=120,max_ko=150, math=140,max_math=160, english=2,
                   inq1=60,max_inq1=80,inq2=66,max_inq2=75)
    yield 'p28-cb-exam-1',cb_exam,'score',968.6
    yield 'p28-cb-exam-1',dict(cb_exam,max_math=130),'score',None
    yield 'p28-ssu-exam-1',dict(english=3,history=9),'part:영어 등급 환산',197
    yield 'p28-ssu-exam-1',dict(english=3,history=9),'part:한국사 감점',-4
    yield 'p28-knu-exam-1',dict(english=8,history=8),'part:한국사 가산점',9.2
    yield 'p28-dk-exam-8',dict(english=2,history=8),'part:영어 등급 환산',90
    # Chungbuk plan PDF p.24, grade 1 + B = 9.5, thus 9.5*4+40 = 78.
    # p.28 requires the two-term mean before weighting by the combined credits.
    a, b = course(1,'B',2), course(3,'C',4,2)
    yield 'p28-cb-0-0',dict(confirmed=1,courses=[a]),'score',78
    yield 'p28-cb-0-0',dict(confirmed=1,courses=[a,b]),'score',72
    yield 'p28-cb-0-0',dict(confirmed=1,courses=[a,a]),'score',None
    yield 'p28-cb-0-0',dict(confirmed=1,courses=[a,course(5,'E',3,2,3)]),'score',78
    yield 'p28-526-3',dict(confirmed=1,courses=[course(3)],fusion1=5),'part:융합선택 1 (E)',10
    yield 'p28-481-6',dict(confirmed=1,courses=[a,b]),'score',373.33
    # KNU p.50, medicine rounds 1.5 to 2, dentistry truncates it.
    threshold = dict(g_ko=1,g_math=2,g_en=4,g_inq1=1,g_inq2=2,attended=1)
    yield 'p28-483-5',threshold,'minimum','unmet'
    yield 'p28-483-5-dental',threshold,'minimum','met'
    yield 'p28-483-5-dental',dict(threshold,attended=2),'minimum','unmet'
    # SNU three individual cutoffs, with an unrounded inquiry mean.
    yield 'p28-564-8',dict(g_ko=1,g_math=2,g_en=4,g_inq1=3,g_inq2=4),'minimum','unmet'
    yield 'p28-564-8',dict(g_ko=1,g_math=2,g_en=4,g_inq1=2,g_inq2=4),'minimum','met'
    for share,verdict in [(1,'met'),(2,'unmet'),(0,'unknown')]:
        yield 'p28-622-10',dict(g_ko=3,g_math=3,g_en=2,g_inq1=5,g_inq2=5,history=4,en_share=share),'minimum',verdict


def run():
    cases = list(fixtures())
    def literal(d):
        return "'" + json.dumps(d, ensure_ascii=False).replace("'", "''") + "'::jsonb"

    statements = ['begin read only;']
    for key,values,check,_ in cases:
        r=BY_ID[key]
        assert set(values) <= {f['key'] for f in r['fields']} | {'courses'}
        function = {'minimum':'x28_minimum','eligibility':'d_check'}.get(check,'x28')
        statements.append(f'select app96_private.{function}({literal(r)},{literal(values)});')
    statements.append('rollback;')
    results = subprocess.run(['psql','-XAtq','-v','ON_ERROR_STOP=1'],
                             input='\n'.join(statements),stdout=subprocess.PIPE,
                             text=True,check=True).stdout.splitlines()
    assert len(cases)==len(results)
    for (key,values,check,expected),line in zip(cases,results):
        result=json.loads(line)
        if check.startswith('part:'):
            value=result['parts'][check.split(':')[1]]
        else:
            value=result['score' if check=='score' else 'status']
        assert expected==value,(key,values,check,expected,result)
    print(f'{len(cases)} cases OK, {len(RULES)} plans, {len({r["university"] for r in RULES})} universities')


if __name__=='__main__':
    run()

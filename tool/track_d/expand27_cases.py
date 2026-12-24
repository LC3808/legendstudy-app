"""2027 admissions calculator fixtures. All inputs are published examples or synthetic."""
from decimal import Decimal
from pathlib import Path
import argparse
import json
import subprocess

from expand import engine

RULES = {r['id']:r for r in json.loads(Path('data/track_d/expand27.json').read_text())}


def course(grade, credits=4, subject='국어', year=1, term=1):
    rank = isinstance(grade, int)
    return dict(subject=subject, year=year, term=term, credits=credits,
                scale=9, kind='rank' if rank else 'career',
                **({'grade':grade} if rank else {'achievement':grade}))


def gnu_example():
    # Official 2027 GNU guide, PDF p.56 (print p.54).
    regular = [
        [2,5,4,4,5,4], [3,6,4,4,4,5],
        [4,5,5,5,4,4], [4,5,5,5,6], [5],
    ]
    cols = [
        '국어 수학 영어 한국사 사회 과학', '국어 수학 영어 한국사 사회 과학',
        '국어 수학 수학 한국사 영어 과학', '국어 수학 한국사 영어 과학', '국어',
    ]
    terms = [(1,1), (1,2), (2,1), (2,2), (3,1)]
    courses = []
    for (y,t), names, grades in zip(terms, cols, regular):
        for s,g in zip(names.split(), grades):
            courses.append(course(g, (3-y) if s=='한국사' else 4, s, y, t))
    for s,grade,y,t in [('과학','A',2,1),('과학','A',2,2),('과학','A',3,1),
                        ('수학','B',3,1),('영어','B',3,1),('사회','A',3,1)]:
        courses.append(course(grade, 1, s, y, t))
    return 'x27-gnu-std-economy', dict(semester=0, confirmed=1, courses=courses), 948.55


def hongik_example():
    # Hongik's 2027 guide, PDF pp.117–119. The same five terms,
    # filtered by humanities (104 credits) and natural sciences (85).
    terms = [
        [('국어',4,2),('영어',5,4),('한국사',3,1),('사회',4,1),('수학',4,4),('과학',4,3)],
        [('국어',4,3),('영어',5,3),('한국사',3,1),('사회',4,1),('수학',4,4),('과학',4,3)],
        [('국어',5,3),('영어',5,3),('사회',2,2),('사회',2,1),('사회',2,2),
         ('수학',4,4),('사회',2,'A'),('과학',2,1)],
        [('국어',5,2),('영어',5,3),('사회',2,2),('사회',2,1),('사회',2,2),
         ('수학',4,3),('수학',4,'A'),('과학',2,1)],
        [('국어',3,3),('영어',3,'B'),('사회',2,3),('사회',1,3),('사회',3,3),
         ('수학',3,'C'),('수학',3,'C'),('과학',3,'A')],
    ]
    return [course(g,u,s,1+i//2,1+i%2) for i,term in enumerate(terms) for s,u,g in term]


def fixtures():
    yield gnu_example()
    # PNU p.69, weighted total 8,917 across 90 credits, two truncations.
    pnu = [course(g,3 if s=='한국사' else 4,s,1,t)
           for t,grades in enumerate([[3,2,3,3,2,1],[2,1,2,1,2,1]],1)
           for s,g in zip('국어 수학 영어 사회 과학 한국사'.split(),grades)]
    for s,grades in [('국어',[1,1]),('영어',[1,3]),('수학',[2,3]),
                     ('과학',[2,2]),('과학',[3,2])]:
        pnu.extend(course(g,3 if s=='과학' else 4,s,2,t) for t,g in enumerate(grades,1))
    pnu.extend([course(2,4,'국어',3,1),course(1,4,'수학',2,1)])
    yield 'x27-pnu-std-business', dict(semester=0,confirmed=1,courses=pnu), 79.2621
    # Hoseo p.27, JWU p.19. Keep grade and percentile inputs distinct.
    hoseo = dict(ko=40,math=67,english=4,math_kind=2,inq1=85,inq2=51)
    yield 'x27-hoseo-stem', hoseo, 864.35
    yield 'x27-hoseo-stem', {**hoseo,'math':64,'ko':70}, None
    yield 'x27-jwu-stem', dict(ko=80,math=90,english=3,math_kind=1,inq1=81), 866.8
    yield 'x27-kwcs-reg-med', dict(semester=0,confirmed=1,courses=[course(1),course('B')],
                                    lab_c=2), 970
    yield 'x27-kwcs-reg-nurse', dict(semester=1,confirmed=1,courses=[course(3)],lab_a=2), 960
    yield 'x27-hongik-seoul-hum', dict(confirmed=1,courses=hongik_example()), 89.84
    yield 'x27-hongik-seoul-nat', dict(confirmed=1,courses=hongik_example()), 86.21
    # KNUE PDF p.78. Aggregate credits per grade per year, 11995/122.
    courses = [course(g,u,year=y) for y,(one,two) in enumerate([(36,8),(31,22),(14,11)],1)
               for g,u in [(1,one),(2,two)]]
    yield 'x27-knue2-regional', dict(confirmed=1,courses=courses,semester=0,absences=0,service=25), 98.49
    for days,hours,points in [(1,15,98),(2,10,96),(3,9,90)]:
        yield 'x27-knue2-regional', dict(confirmed=1,courses=[course(1)],semester=0,
                                         absences=days,service=hours), points
    yield 'x27-snue-recommend', dict(confirmed=1,courses=[course(3),course('B')]), 745
    yield 'x27-cnue-general', dict(ko=120,math=126,g_en=2,history=3,inq1=61), 411.6
    yield 'x27-cnue-general', dict(ko=200,math=200,g_en=1,history=1,inq1=100), 600
    for r in RULES.values():
        if r['mode']=='x27-exam':
            v = dict(ko=120,math=130,english=1,inq1=50,inq2=60)
            if 'history' in r:
                v['history']=1
            if r['method']=='cnue':
                v['g_en']=v.pop('english')
            maximum = r['maximum']
            if r['method'] in ('jwu','hoseo'):
                v = dict(ko=80,math=90,english=3,inq1=81)
                if r['bonus']:
                    v['math_kind']=0
                expected = (836.83 if r['method']=='jwu' else
                            {100:83.8,200:167.6,1000:919}[maximum])
            elif maximum is None:
                expected = 127.5
            else:
                expected = {600:420,800:560,1000:700}[maximum]
            yield r['id'], v, expected
            for k in v:
                if k!='inq2' or r['method']!='cnue':
                    yield r['id'], {i:q for i,q in v.items() if i!=k}, None
        if r['mode'] != 'x27-school':
            continue
        key = r['id']
        courses = [course(1) for _ in range(25)]
        if r.get('career') and r['method'] != 'gnu':
            courses.append(course('A'))
        values = dict(confirmed=1, courses=courses)
        if r['method']=='knue':
            yield key, {**values,'semester':0}, None
            values.update(absences=0,service=20)
        if any(f['key']=='semester' for f in r['fields']):
            values['semester'] = 0
        yield key, values, r['maximum']
        yield key, {**values,'confirmed':0}, None
        yield key, {**values,'courses':[course(10)]}, None
        yield key, {**values,'courses':[]}, None
    yield 'x27-pnu-reg-nurse', dict(semester=0,confirmed=1,courses=[course(1,1),course(2,2),course(8,4,'국어',3,2)]), 79.4666
    yield 'x27-pnu-reg-nurse', dict(semester=1,confirmed=1,courses=[course(1,1),course(2,2),course(8,4,'국어',3,2)]), 61.4856
    yield 'x27-hongik-seoul-hum', dict(confirmed=1,courses=[course(1,80)]), 97.02
    yield 'x27-100-hum', dict(semester=0,confirmed=1,courses=[course(1)]*9), None
    yield 'x27-100-hum', dict(semester=0,confirmed=1,courses=[course(1)]*10+[course(9,30)]), 70
    yield 'x27-smu-nurse', dict(semester=0,confirmed=1,courses=[course(1,2),course('A',2),course('B',3),course('B',1),course('B',2)]), 977.778


def minimum_cases():
    # CNU 2027 guide PDF pp.26 and 30. Best inquiry grade vs. average with math required.
    cnu = dict(g_ko=4,g_math=3,g_en=1,g_inq1=3,g_inq2=2)
    for tr in ('std','reg'):
        yield 'x27-cn-'+tr+'-human', cnu,'met'
        yield 'x27-cn-'+tr+'-vet', cnu,'unmet'
    # Science must participate even if the first three grades alone would pass.
    kw = dict(g_ko=1,g_math=1,g_en=1,g_inq1=5,g_inq2=7,required=1)
    yield 'x27-kwcs-reg-med', kw, 'unmet'
    yield 'x27-kwcs-reg-med', {**kw,'g_inq1':4}, 'met'
    yield 'x27-kwcs-reg-med', {**kw,'g_inq1':4,'required':0}, 'unknown'
    yield 'x27-kwcs-reg-med', dict(g_ko=1,g_math=1,g_inq1=4,required=1), 'met'
    med = dict(g_ko=1,g_math=1,g_en=6,g_inq1=2,g_inq2=3)
    yield 'x27-knu2-reg-med', med, 'unmet'
    yield 'x27-knu2-reg-dental', med, 'met'
    for k,r in RULES.items():
        if not r.get('minimum'):
            continue
        for g,expected in [(1,'met'),(9,'unmet')]:
            v = {f['key']:g for f in r['fields'] if f['key'].startswith('g_') or f['key']=='history'}
            if r.get('inquiry_confirmation'):
                v['required']=1
            yield k,v,expected
        yield k,{},'unknown'


def eligibility_cases():
    for key,r in RULES.items():
        v = {k:1 for k in r['checks']}
        if r.get('school'):
            v['semester']=0
        yield key,v,'met'
        k = next(iter(r['checks']))
        for answer,status in [(0,'unknown'),(2,'unmet'),(3,'university')]:
            yield key,{**v,k:answer},status


def as_sql(r, v, fn='x27'):
    def literal(d):
        return "'" + json.dumps(d, ensure_ascii=False).replace("'", "''") + "'::jsonb"
    return f"select app96_private.{fn}({literal(r)},{literal(v)});"


def run(host):
    if not host.startswith('/private/tmp/') or '..' in host:
        raise ValueError('temporary local socket only')
    tests = list(fixtures())
    # Exercise the same minimum and eligibility functions as the D2 package.
    generated = engine()
    sql = ['begin;', Path('supabase/candidates/app96_d2/expand27.sql').read_text()]
    for name in ('d2_combinations','d2_check'):
        start = generated.index('create function app96_private.'+name+'(')
        sql.append(generated[start:generated.index('end $$;',start)+7])
    limits = list(minimum_cases())
    checks = list(eligibility_cases())
    sql += [as_sql(RULES[k], v) for k,v,_ in tests]
    sql += [as_sql(RULES[k],v,'d2_combinations') for k,v,_ in limits]
    sql += [as_sql(RULES[k],v,'d2_check') for k,v,_ in checks] + ['rollback;']
    p = subprocess.run(['psql','-XAtq','-v','ON_ERROR_STOP=1','-U','localqa',
                        '-h',host,'-p','55496','-d','x27'],text=True,
                       input='\n'.join(sql),capture_output=True)
    if p.returncode:
        raise RuntimeError(p.stderr[:500])
    results = p.stdout.splitlines()
    assert len(results)==len(tests)+len(limits)+len(checks)
    for (key,values,expected), line in zip(tests,results):
        result = json.loads(line,parse_float=Decimal)
        assert result['score']==(None if expected is None else Decimal(str(expected))), (key,expected,result)
        assert bool(result['missing'])==(expected is None), (key,result)
    for (key,values,expected),line in zip(limits+checks,results[len(tests):]):
        result = json.loads(line)
        assert result['status']==expected, (key,values,expected,result)
        if key=='x27-knu2-reg-med' and values.get('g_en')==6:
            assert '국어 + 수학 + 탐구 5 / 4' in result['combinations']
    print(f'{len(results)} cases OK')


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('host')
    run(parser.parse_args().host)

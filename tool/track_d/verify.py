"""Run after isolated.sql, private 01–03 and cases.py in a disposable PG17 DB."""
import json
from pathlib import Path
import sys
from cases import RULES, execute, session, rpc, sample, case, course, LOCAL


def batch():
    rows = []
    for r in RULES.values():
        fields = {f['key']: f for f in r['fields']}
        for end in ['min','max']:
            v = {k:f[end] for k,f in fields.items() if 'options' not in f}
            v.update({k:0 for k,f in fields.items() if 'options' in f})
            if r['school']:
                v.update(confirmed=1,courses=[course('국어',1,3,r['scale'],'A')])
            rows.append(dict(rule_id=r['id'],university_id=r['university_id'],values=v))
    results = execute(session()+''.join(rpc(x) for x in rows)).splitlines()
    assert len(results)==len(rows)
    for req,line in zip(rows,results):
        r=RULES[req['rule_id']]
        out=json.loads(line)
        assert not out['comparison']['available']
        a=out['actual']
        assert (a['state']=='full')==r['complete'],(req,a)
        if r['mode']=='component':
            parts={x['label']:x['value'] for x in a['parts']}
            for k,label in [('english','영어'),('history','한국사')]:
                if r.get(k):
                    assert parts[label]==r[k][req['values'][k]-1]
        if r['mode']=='minimum':
            assert a['minimum']['status'] in ('met','unmet','unknown')
    print('two boundary inputs per rule',len(rows))


def examples():
    for y,want in [(2025,666.62086),(2026,660.19492),(2027,660.19492)]:
        v=sample()
        if y==2027:
            v['late']=0
        a=case(f'khu-{y}-human',v)['actual']
        assert a['score']==want,(y,a)
    for key,expected in [(0,[658.4712,642.2594,645.2489]),(1,[640.8331,651.3551,641.1559]),
                         (3,[607.105,617.0733,607.4109])]:
        for i,(p,q,s,t) in enumerate([(93,96,0,0),(89,95,1,1),(96,89,0,1)]):
            v=dict(ko=131,math=128,inq1=p,inq2=q,type1=s,type2=t,history=3,english=2 if (key==0)==(i==0) and i!=2 else 3)
            a=case(f'ys-2027-regular-{key}',v)['actual']
            assert a['score']==expected[i],(key,i,a)
    for key,expected in zip(['general','sport','design','art','military'],[974,568.8,187,379.2,604.33]):
        a=case('guide-2027-kyungnam-'+key,dict(ko=84,math=80,english=3,inq1=85,inq2=82))['actual']
        assert a['score']==expected,a
    assert case('guide-2027-jwu-general',dict(ko=80,math=90,english=3,inq1=81))['actual']['score']==836.83
    a=case('guide-2027-smu-nat',dict(ko=88,math=90,english=1,inq1=86,history=2,science=1,calculus=1),dict(science=2))
    assert a['actual']['score']==957.1 and a['scenario']['score'] is None
    print('guide examples 3+9+5+1+1')


def checks():
    v=dict(sample(),late=0)
    key='khu-2027-human'
    a=case(key,v,dict(late=4,g_math=2,principal=2),dict(principal=3))
    assert a['scenario']['delta']==-7 and a['scenario']['minimum']['status']=='met'
    assert a['actual']['minimum']['status']=='unmet' and '시 충족' in a['actual']['minimum']['combinations'][0]
    assert [a[k]['eligibility']['status'] for k in ('actual','scenario','target')]==['met','unmet','university']
    assert case(key,{})['actual']['eligibility']['status']=='unknown'
    assert case(key,v)['actual']==a['actual']
    for changes in [dict(courses=[course('국어',1,3,5,'A')]),dict(confirmed=0),dict(courses=[]),
                    dict(semester=3),dict(courses=[course('국어',10,3)])]:
        assert case(key,dict(v,**changes))['actual']['score'] is None
    a=case(key,dict(v,courses=[course('국어',1,4),dict(course('수학',9,4),year=3,term=2)]),dict(semester=1))
    assert a['actual']['score']==700 and a['scenario']['score']==420
    assert case(key,dict(v,courses=[course('국어',9,3)],service=0,absences=21))['actual']['score']==0
    assert case(key,dict(v,g_math=4,g_inq1=2,g_inq2=3))['actual']['minimum']['status']=='unmet'
    assert case(key,dict(v,g_math=2,history=6))['actual']['minimum']['status']=='unmet'
    assert case(key,dict(g_math=2))['actual']['minimum']['status']=='unknown'
    a=case('ys-2028-combined',dict(g_ko=4,g_math=3,g_inq1=2,g_inq2=2,g_en=3,history=4),
           dict(g_math=4),dict(g_en=4))
    assert [a[k]['minimum']['status'] for k in ('actual','scenario','target')]==['met','unmet','unmet']
    a=case('adiga-2027-169-regional-med',dict(g_ko=1,g_math=1,g_en=5,g_inq1=2,g_inq2=3),dict(required=1))
    assert a['actual']['minimum']['status']=='unknown' and a['scenario']['minimum']['status']=='met'
    a=case('ys-2027-regular-0',dict(ko=131,math=128,inq1=93,inq2=96,type1=0,type2=0,english=2,history=4),dict(history=5))
    assert a['scenario']['delta']==-0.2 and a['effects']
    for key2 in ['bnue-general','nambu-med','nambu-general','honam-general']:
        r=RULES['guide-2027-'+key2]
        v={f['key']:f['max'] if f['key'] in ('ko','math','inq1','inq2') else 1 for f in r['fields']}
        assert case(r['id'],v)['actual']['score']==r['maximum']
    print('school boundaries, scale, eligibility, minimum, actual/reset, scenario, target, caps and bonuses OK')


def security():
    sql=rpc({})
    execute('set role anon;'+sql,'permission denied')
    execute(session(LOCAL[:-1]+'2')+sql,'D_DENIED')
    execute(session()+"set test.locked='yes';"+sql,'D_DENIED')
    execute("begin; update auth.users set deleted_at=now();"+session()+sql,'D_DENIED')
    execute("begin; insert into account_deletion_requests values ('"+LOCAL+"'); delete from account_deletion_requests;"+session()+sql,'D_DENIED')
    execute(session()+'select * from app96_private.admission_d','permission denied')
    execute(session()+"select app96_private.d_school('{}','{}')",'permission denied')
    assert 'lookup' not in execute(session()+sql)
    r=RULES['ys-2027-regular-0']
    for v,err in [({'english':0},'D_RANGE'),({'math':1.2},'D_RANGE'),({'inq1':101},'D_RANGE'),
                  ({'exam_kind':'csat','exam_year':2025},'D_INPUT'),({'english':'1'},'D_NUMBER'),
                  ({'owner_id':LOCAL},'D_INPUT')]:
        execute(session()+rpc(dict(rule_id=r['id'],university_id=r['university_id'],values=v)),err)
    execute(session()+rpc(dict(rule_id=r['id'],university_id='other')), 'no rows')
    ref={k:r[k] for k in ('university_id','campus','year','phase','scope','track','maximum')}
    ref.update(unit_id='demo',metric='p70',verified=True,value=650,source_hash='a'*64,
               label='최종등록자 70% 컷',basis='converted',population='registered',formula_revision=r['revision'],rule_id=r['id'])
    for changes,ok in [({},True),({'year':2026},False),({'population':'unknown'},False),
                       ({'unit_id':'other'},False),({'formula_revision':'stale'},False),({'value':None},False)]:
        data=json.dumps(dict(r,reference=dict(ref,**changes)),ensure_ascii=False)
        answer=json.loads(execute("""select app96_private.d_compare($r$"""+data+"""$r$,'demo','{"score":658.4712,"state":"full"}')"""))
        assert answer['available']==ok
        if ok:
            assert answer['delta']==8.4712
    print('synthetic exact comparison and mismatches, grants, lock, deletion, QA guard and validation OK')


if __name__=='__main__':
    examples()
    batch()
    checks()
    security()
    package=Path(sys.argv[1],'pack')
    execute((package/'02_install.sql').read_text(),'APP96_D_DEPENDENCY_OR_COLLISION')
    execute((package/'04_withdraw.sql').read_text())
    execute(session()+rpc({}),'permission denied')
    assert execute("select count(*) from app96_private.admission_d")==str(len(RULES))
    assert execute('select * from preserved')=='1|3.14'
    print('repeat installation blocked, access withdrawn, catalog and sentinel preserved')

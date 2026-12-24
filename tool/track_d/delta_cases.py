"""Check the integrated public RPC in an isolated synthetic fixture only."""
import json
import subprocess
from expand import expanded
import expand27_cases as e27
import expand28_cases as e28

def execute():
    rules=expanded()
    checks=[]
    queries=[]
    for rid,r in rules.items():
        checks.append((rid, {}, 'empty',None))
        if r['checks'] and rid.startswith(('sp-','p28-','x27-')):
            checks.append((rid,{next(iter(r['checks'])):2},'eligibility','unmet'))
    checks.extend((k,v,'minimum',answer) for k,v,answer in e27.minimum_cases())
    checks.extend((k,v,'score',answer) for k,v,answer in e27.fixtures() if k=='x27-pnu-std-business')
    checks.extend((k,v,metric,answer) for k,v,metric,answer in e28.fixtures() if k in
                  ('p28-483-5','p28-483-5-dental','p28-cb-0-0','p28-564-8','p28-648-3'))
    checks.extend([('p28-648-3',dict(g_ko=4,g_en=4,history=9),'minimum','met'),
                   ('p28-648-3',dict(g_ko=4,g_en=4),'minimum','unknown')])
    for rid,r in rules.items():
        for ix,reference in enumerate(r.get('benchmarks',[])):
            if r['mode']=='indicator':
                v=dict(department=ix,exam_kind='csat',exam_year=2025,ko=89,math=80,english=3)
            else:
                v=dict(department=ix,semester=0,confirmed=1,absences=1,service=15,courses=[e27.course(3)])
            checks.append((rid,v,'benchmarks',reference))
    for rid,v,_,_ in checks:
        rule=rules[rid]
        queries.append(dict(rule_id=rid,university_id=rule['university_id'],values={'exam_kind':'manual',**v}))
    data=json.dumps(queries,ensure_ascii=False)
    assert '$cases$' not in data
    sql="""begin;
    do $$begin if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null then raise exception 'local only'; end if; end $$;
    set local qa.owner='00000000-0000-0000-0000-000000000001';
    set local qa.allowed='true';
    select public.admissions_score(q) from jsonb_array_elements($cases$"""+data+"""$cases$) with ordinality t(q,n) order by n;
    rollback;"""
    actual=subprocess.run(['psql','-XAtq','-v','ON_ERROR_STOP=1'],input=sql,text=True,stdout=subprocess.PIPE,check=True)
    examples={}
    for line, (rid,v,key,expected),query in zip(actual.stdout.splitlines(),checks,queries,strict=True):
        response=json.loads(line)
        a=response['actual']
        assert response['rule']['id']==rid
        if key=='benchmarks':
            metrics=response['benchmarks']
            assert len(metrics)==len(expected['metrics']),(rid,v,a)
            for x,y in zip(metrics,expected['metrics'],strict=True):
                assert x['basis']==expected['basis'] and x['label']==y['label'] and x['value']==y['value']
                assert abs(x['delta']-(x['mine']-x['value']))<0.00001
            continue
        assert not response['benchmarks']
        assert 'benchmarks' not in response['rule']
        if key=='empty':
            assert a['score'] is None and a['eligibility']['status']!='met',(rid,a)
            continue
        result=a[key] if key=='score' else a[key]['status']
        assert result==expected,(rid,key,v,result,expected)
        if (key=='score' and expected in (78,79.2621)) or (rid=='p28-483-5' and key=='minimum' and v.get('g_math')==2 and expected=='unmet'):
            examples.setdefault(rid,dict(request=query,response=response))
    print(json.dumps(dict(count=len(checks),examples=examples),ensure_ascii=False))

if __name__=='__main__':
    execute()

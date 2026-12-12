"""Runs exclusively against local synthetic fixture at port 55479."""
import json, subprocess, uuid, concurrent.futures
BASE=['psql','-X','-h','127.0.0.1','-p','55479','-d','postgres','-v','ON_ERROR_STOP=1','-At']
U='00000000-0000-0000-0000-000000000001';V='00000000-0000-0000-0000-000000000002'
checks=[]
def sql(q,user=U,ok=True,allowed=True):
 p=subprocess.run(BASE+['-c',f"set role authenticated;set test.uid='{user}';set test.allowed='{str(allowed).lower()}';"+q],capture_output=True,text=True)
 if ok and p.returncode:raise AssertionError(p.stderr)
 if not ok and not p.returncode:raise AssertionError('unexpected success '+q)
 return p.stdout.strip().splitlines()[-1] if p.stdout.strip() else ''
def check(name,condition):
 assert condition,name;checks.append(name)
def j(x):return "'"+json.dumps(x,ensure_ascii=False).replace("'","''")+"'::jsonb"
c=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,school_office='B10',school_code='SYNTHETIC_A',curriculum='2022')
v=dict(subject_name='합성 수학',subject_group='수학',scheme='rank5',credits=3.5,rank_grade=2,raw_score=None)
def save(id,rev,request,c=c,v=v,**kw):return sql(f"select public.internal_grade_save('{id}',{rev},'{request}',{j(c)},{j(v)});",**kw)
id=str(uuid.uuid4());request=str(uuid.uuid4())
a=save(id,0,request);check('create_null_preserved',json.loads(a)['values']['raw_score'] is None)
check('idempotent_retry',save(id,0,request)==a)
save(id,0,request,v={**v,'rank_grade':3},ok=False);check('idempotent_payload_binding',True)
save(id,0,str(uuid.uuid4()),ok=False);check('CAS_stale',True)
save(id,1,str(uuid.uuid4()),user=V,ok=False);check('foreign_mutation',True)
check('foreign_read_RLS',sql('select count(*) from public.internal_grade_revisions',user=V)=='0')
check('pending_read_blocked',sql('select public.internal_grade_list()',allowed=False)=='[]')
save(str(uuid.uuid4()),0,str(uuid.uuid4()),allowed=False,ok=False);check('pending_write_blocked',True)
for name,ctx,val in [('five_range',c,{**v,'rank_grade':6}),('negative',c,{**v,'stddev':-1}),('two_weights',c,{**v,'units':2}),('achievement_rank',c,{**v,'scheme':'achievement'}),('cohort',dict(c,entry_year=2024),v),('distribution',c,{**v,'achievement_distribution':{'A':40,'B':40}}),('too_precise',c,{**v,'credits':1.111})]:
 save(str(uuid.uuid4()),0,str(uuid.uuid4()),c=ctx,v=val,ok=False);check(name,True)
for name,distribution in [('distribution_null_member',{'A':None}),('distribution_partial_null',{'A':100,'B':None}),('distribution_numeric_string',{'A':'100'}),('distribution_text_string',{'A':'invalid'}),('distribution_scalar_string','100'),('distribution_array',[100]),('distribution_empty',{}),('distribution_boolean',{'A':True})]:
 save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'achievement_distribution':distribution},ok=False);check(name,True)
valid_distribution=save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'subject_group':'DIST','credits':None,'rank_grade':None,'achievement_distribution':{'A':35.5,'B':64.5}})
check('distribution_valid_numbers',json.loads(valid_distribution)['values']['achievement_distribution']=={'A':35.5,'B':64.5})
second=str(uuid.uuid4());save(second,0,str(uuid.uuid4()),v={**v,'rank_grade':3,'credits':1.5})
third=str(uuid.uuid4());save(third,0,str(uuid.uuid4()),c={**c,'curriculum':'2015','entry_year':2024,'grade':3},v={**v,'scheme':'rank9','rank_grade':7})
fourth=str(uuid.uuid4());save(fourth,0,str(uuid.uuid4()),v={**v,'scheme':'achievement','rank_grade':None,'achievement':'A'})
fifth=str(uuid.uuid4());save(fifth,0,str(uuid.uuid4()),v={**v,'credits':None})
metrics=json.loads(sql('select public.internal_grade_metrics()'))
get=lambda s:next(x for x in metrics if x['scheme']==s and x['group']=='overall')
check('weighted_decimal_2_30',get('rank5')['average']==2.30)
check('missing_excluded',get('rank5')['missing_count']==2)
check('nine_separate',get('rank9')['average']==7)
check('achievement_no_conversion',get('achievement')['average'] is None)
check('major_and_term',any(x['group']=='major' for x in metrics) and any(x['group']=='term:2026:2:1' for x in metrics))
old=c['school_code'];save(id,1,str(uuid.uuid4()),c={**c,'school_code':'SYNTHETIC_B'})
check('old_school_preserved',sql(f"select context->>'school_code' from public.internal_grade_revisions where id='{id}' and revision=1")==old)
def race(_):
 try:save(id,2,str(uuid.uuid4()));return True
 except AssertionError:return False
with concurrent.futures.ThreadPoolExecutor(2) as pool: results=list(pool.map(race,range(2)))
check('concurrent_CAS_one_winner',sum(results)==1)
r=str(uuid.uuid4());sql(f"select public.internal_grade_remove('{id}',3,'{r}')")
sql(f"select public.internal_grade_remove('{id}',3,'{r}')");check('delete_idempotent',True)
check('delete_erases_history',sql(f"select count(*) from public.internal_grade_revisions where id='{id}'")=='0')
save(id,0,request,ok=False);check('old_request_no_resurrection',True)
sql(f"insert into public.internal_grade_records values('{uuid.uuid4()}','{U}',1,false)",ok=False);check('direct_write_denied',True)
round1=str(uuid.uuid4());round2=str(uuid.uuid4())
save(round1,0,str(uuid.uuid4()),v={**v,'subject_group':'ROUND','rank_grade':1,'credits':7})
save(round2,0,str(uuid.uuid4()),v={**v,'subject_group':'ROUND','rank_grade':2,'credits':1})
rounded=next(x for x in json.loads(sql('select public.internal_grade_metrics()')) if x['group']=='subject:ROUND')
check('half_up_1_125_to_1_13',rounded['average']==1.13)
p=subprocess.run(BASE+['-c',f"delete from auth.users where id='{U}';select count(*) from public.internal_grade_records where user_id='{U}';"],capture_output=True,text=True,check=True)
check('account_cascade',p.stdout.strip().splitlines()[-1]=='0')
print(json.dumps({'status':'PASS','checks':checks,'count':len(checks),'scope':'isolated PostgreSQL17 synthetic auth; no Hosted JWT or production'},ensure_ascii=False,indent=2))

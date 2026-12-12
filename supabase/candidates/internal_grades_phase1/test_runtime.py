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
for name,ctx,val in [('five_range',c,{**v,'rank_grade':6}),('negative',c,{**v,'stddev':-1}),('two_weights',c,{**v,'units':2}),('achievement_rank',c,{**v,'scheme':'achievement'}),('cohort',dict(c,entry_year=2024),v),('distribution',c,{**v,'achievement_distribution':{'A':40,'B':40,'C':0,'D':0,'E':0}}),('too_precise',c,{**v,'credits':1.111})]:
 save(str(uuid.uuid4()),0,str(uuid.uuid4()),c=ctx,v=val,ok=False);check(name,True)
for name,distribution in [('distribution_null_member',{'A':None}),('distribution_partial_null',{'A':100,'B':None}),('distribution_numeric_string',{'A':'100'}),('distribution_text_string',{'A':'invalid'}),('distribution_scalar_string','100'),('distribution_array',[100]),('distribution_empty',{}),('distribution_boolean',{'A':True})]:
 save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'achievement_distribution':distribution},ok=False);check(name,True)
valid_distribution=save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'subject_group':'DIST','credits':None,'rank_grade':None,'achievement_distribution':{'A':35.5,'B':64.5}})
check('distribution_partial_preserved_not_validated',json.loads(valid_distribution)['values']['achievement_distribution']=={'A':35.5,'B':64.5} and json.loads(valid_distribution)['values']['distribution_validation']=='incomplete')
second=str(uuid.uuid4());save(second,0,str(uuid.uuid4()),v={**v,'rank_grade':3,'credits':1.5})
third=str(uuid.uuid4());save(third,0,str(uuid.uuid4()),c={**c,'curriculum':'2015','entry_year':2024,'grade':3},v={**v,'scheme':'rank9','rank_grade':7})
fourth=str(uuid.uuid4());save(fourth,0,str(uuid.uuid4()),v={**v,'scheme':'achievement','rank_grade':None,'achievement':'A','recording_context':{'exception_evidence':'SYNTHETIC verified original course profile'}})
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
# New concrete recording contracts, independently of previous averages.
base_no_rank={**v,'rank_grade':None,'credits':None}
for name,ctx,val in [
 ('numeric_string',c,{**v,'credits':'3'}),
 ('context_numeric_string',{**c,'academic_year':'2026'},v),
 ('2022_before_effective',{**c,'academic_year':2024},v),
 ('P_is_not_achievement',c,{**v,'achievement':'P'}),
 ('profile_scheme_mismatch',c,{**v,'course_profile':'liberal_arts'}),
 ('AE_exception_evidence_required',c,{**base_no_rank,'scheme':'achievement'}),
 ('AC_D_not_allowed',c,{**base_no_rank,'scheme':'achievement','course_profile':'achievement_ac','achievement':'D'}),
 ('AC_score_not_recorded',c,{**base_no_rank,'scheme':'achievement','course_profile':'achievement_ac','raw_score':90}),
 ('pass_grade_forbidden',c,{**v,'scheme':'pass','completion_mark':'P'}),
 ('pass_F_not_invented',c,{**base_no_rank,'scheme':'pass','completion_mark':'F'}),
 ('small_class_without_evidence',c,{**base_no_rank,'enrollment_count':5}),
 ('joint_rank_forbidden',c,{**v,'recording_context':{'delivery':'joint','exception_evidence':'SYNTHETIC'}}),
 ('record_year_mismatch',c,{**v,'recording_context':{'record_academic_year':2025}}),
 ('not_taken_has_grade',c,{**v,'completion_status':'not_taken'}),
 ('not_completed_student_record_has_weight',c,{**base_no_rank,'credits':3,'completion_status':'not_completed','recording_context':{'document_kind':'student_record'}}),
 ('earned_exceeds_planned',c,{**v,'earned_credits':4}),
 ('earned_negative',c,{**v,'earned_credits':-1}),
 ('distribution_2022_precision',c,{**v,'achievement_distribution':{'A':35.55}}),
 ('distribution_rounded_outside_tolerance',c,{**v,'achievement_distribution':{'A':20,'B':20,'C':20,'D':20,'E':20.3}}),
 ('retaken_missing_link',c,{**v,'completion_status':'retaken'}),
 ]:
 save(str(uuid.uuid4()),0,str(uuid.uuid4()),c=ctx,v=val,ok=False);check(name,True)
for name,ctx,val in [
 ('pass_P',c,{**base_no_rank,'scheme':'pass','completion_mark':'P','credits':2,'completion_status':'completed'}),
 ('achievement_AC',c,{**base_no_rank,'scheme':'achievement','course_profile':'achievement_ac','achievement':'C'}),
 ('outside_ungraded',c,{**base_no_rank,'scheme':'ungraded','recording_context':{'delivery':'outside'}}),
 ('not_taken_null',c,{**base_no_rank,'completion_status':'not_taken'}),
 ('not_completed_null_student_record',c,{**base_no_rank,'completion_status':'not_completed','recording_context':{'document_kind':'student_record'}}),
 ('earned_zero',c,{**v,'earned_credits':0}),
 ('cohort_exception_explicit',{**c,'entry_year':2024},{**v,'recording_context':{'exception_evidence':'SYNTHETIC repeat/transfer original confirmed'}}),
 ('small_class_school_choice',c,{**base_no_rank,'enrollment_count':5,'recording_context':{'exception_evidence':'SYNTHETIC school consistent nonranking policy'}}),
 ('joint_achievement',c,{**base_no_rank,'scheme':'achievement','recording_context':{'delivery':'joint','exception_evidence':'SYNTHETIC joint course original'}}),
 ('distribution_99_9',c,{**v,'achievement_distribution':{'A':20,'B':20,'C':20,'D':20,'E':19.9}}),
 ('distribution_100_1',c,{**v,'achievement_distribution':{'A':20,'B':20,'C':20,'D':20,'E':20.1}}),
 ('existing_curriculum_2027',{**c,'academic_year':2027,'grade':3},v),
 ('recorded_2025_not_reinterpreted',{**c,'academic_year':2025,'grade':1},v),
 ]:
 result=json.loads(save(str(uuid.uuid4()),0,str(uuid.uuid4()),c=ctx,v=val));check(name,result['values']['assessment_scheme_revision']==2)
# Year/semester identity remains stable; correction appends prior snapshot.
save(second,1,str(uuid.uuid4()),c={**c,'semester':2},ok=False);check('term_identity_immutable',True)
# Exact replay of older revision even after a newer correction.
replayid=str(uuid.uuid4());req=str(uuid.uuid4());original=save(replayid,0,req)
save(replayid,1,str(uuid.uuid4()),v={**v,'rank_grade':3})
check('historical_retry_exact',save(replayid,0,req)==original)
# Replacement graph is owner scoped, acyclic and not forked.
oldid=str(uuid.uuid4());newid=str(uuid.uuid4());otherid=str(uuid.uuid4())
save(oldid,0,str(uuid.uuid4()),v={**v,'subject_group':'REPLACE','rank_grade':5})
save(otherid,0,str(uuid.uuid4()),user=V)
save(newid,0,str(uuid.uuid4()),v={**v,'completion_status':'retaken','replaces_course_key':otherid},ok=False);check('replacement_foreign_denied',True)
save(newid,0,str(uuid.uuid4()),v={**v,'completion_status':'retaken','replaces_course_key':newid},ok=False);check('replacement_self_denied',True)
save(newid,0,str(uuid.uuid4()),v={**v,'subject_group':'REPLACE','rank_grade':1,'completion_status':'retaken','replaces_course_key':oldid})
save(oldid,1,str(uuid.uuid4()),v={**v,'completion_status':'retaken','replaces_course_key':newid},ok=False);check('replacement_cycle_denied',True)
save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'completion_status':'retaken','replaces_course_key':oldid},ok=False);check('replacement_fork_denied',True)
metric=next(x for x in json.loads(sql('select public.internal_grade_metrics()')) if x['group']=='subject:REPLACE')
check('replacement_projection_no_double_count',metric['count']==1 and metric['average']==1)
check('replacement_old_history_retained',sql(f"select count(*) from public.internal_grade_revisions where id='{oldid}'")=='1')
for table in ['internal_grade_records','internal_grade_revisions','internal_grade_requests','internal_grade_scenarios','internal_assessment_scheme_revisions']:
 sql(f'delete from public.{table}',ok=False);sql(f'update public.{table} set '+('revision=revision' if table not in ['internal_grade_requests'] else 'result_revision=result_revision'),ok=False)
check('all_direct_updates_deletes_denied',True)
# Concurrent identical create requests converge to one revision and receipt.
concurrent_id=str(uuid.uuid4());concurrent_req=str(uuid.uuid4())
with concurrent.futures.ThreadPoolExecutor(2) as pool:
 replies=list(pool.map(lambda _:save(concurrent_id,0,concurrent_req),range(2)))
check('concurrent_retry_single_result',replies[0]==replies[1] and sql(f"select count(*) from public.internal_grade_revisions where id='{concurrent_id}'")=='1')
check('pending_metrics_blocked',sql('select public.internal_grade_metrics()',allowed=False)=='[]')
sql(f"select public.internal_grade_remove('{concurrent_id}',1,'{uuid.uuid4()}')",allowed=False,ok=False);check('pending_delete_blocked',True)
save(str(uuid.uuid4()),0,str(uuid.uuid4()),c={**c,'academic_year':2024},ok=False);check('academic_before_entry_denied',True)
normalized=json.loads(save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'recording_context':{'document_kind':None,'delivery':None,'record_academic_year':None}}))['values']['recording_context']
check('null_context_defaults_normalized',normalized=={'document_kind':'internal_report','delivery':'regular','record_academic_year':2026})
save(str(uuid.uuid4()),0,str(uuid.uuid4()),c={**c,'curriculum':'2015','entry_year':2024},v={**v,'scheme':'rank9','completion_status':'retaken','replaces_course_key':newid},ok=False);check('replacement_curriculum_scope_denied',True)
# Client cannot create objects by bypassing the RPC or read foreign snapshots/receipts.
for table in ['internal_grade_records','internal_grade_revisions','internal_grade_requests','internal_grade_scenarios']:
 check('foreign_RLS_'+table,sql(f"select count(*) from public.{table} where user_id='{U}'",user=V)=='0')
for function in ['internal_grade_list()','internal_grade_metrics()']:
 result=subprocess.run(BASE+['-c','set role anon;select public.'+function],capture_output=True,text=True)
 check('guest_denied_'+function,result.returncode!=0)
# Delete versus correction at the same head has exactly one winner.
raceid=str(uuid.uuid4());save(raceid,0,str(uuid.uuid4()))
def delete_save_race(kind):
 try:
  if kind==0:sql(f"select public.internal_grade_remove('{raceid}',1,'{uuid.uuid4()}')")
  else:save(raceid,1,str(uuid.uuid4()))
  return True
 except AssertionError:return False
with concurrent.futures.ThreadPoolExecutor(2) as pool:race_results=list(pool.map(delete_save_race,range(2)))
check('concurrent_delete_correction_one_winner',sum(race_results)==1)
# Review regressions: malformed JSON, canonical UUID replacement and FK indexes.
for name,ctx,val in [
 ('boolean_weight',c,{**v,'credits':True}),
 ('array_weight',c,{**v,'credits':[]}),
 ('object_rank',c,{**v,'rank_grade':{}}),
 ('boolean_year',{**c,'academic_year':True},v),
 ('null_required_year',{**c,'academic_year':None},v),
 ('null_context',None,v),
 ('null_values',c,None),
 ('boolean_recording_context',c,{**v,'recording_context':True}),
 ('boolean_record_year',c,{**v,'recording_context':{'record_academic_year':True}}),
 ('boolean_evidence',c,{**v,'recording_context':{'exception_evidence':True}}),
 ('boolean_replacement',c,{**v,'completion_status':'retaken','replaces_course_key':True}),
 ('array_replacement',c,{**v,'completion_status':'retaken','replaces_course_key':[]}),
 ('malformed_replacement',c,{**v,'completion_status':'retaken','replaces_course_key':'bad'}),
 ('negative_enrollment',c,{**v,'enrollment_count':-1}),
 ]:
 save(str(uuid.uuid4()),0,str(uuid.uuid4()),c=ctx,v=val,ok=False);check(name,True)
upper_old=str(uuid.uuid4());upper_new=str(uuid.uuid4())
save(upper_old,0,str(uuid.uuid4()),v={**v,'subject_group':'UUID_CANON','rank_grade':5})
upper_result=json.loads(save(upper_new,0,str(uuid.uuid4()),v={**v,'subject_group':'UUID_CANON','rank_grade':1,'completion_status':'retaken','replaces_course_key':upper_old.upper()}))
check('replacement_UUID_canonicalized',upper_result['values']['replaces_course_key']==upper_old)
upper_metric=next(x for x in json.loads(sql('select public.internal_grade_metrics()')) if x['group']=='subject:UUID_CANON')
check('uppercase_UUID_projection_no_double_count',upper_metric['count']==1 and upper_metric['average']==1)
save(str(uuid.uuid4()),0,str(uuid.uuid4()),v={**v,'completion_status':'retaken','replaces_course_key':upper_old.upper()},ok=False);check('uppercase_UUID_fork_denied',True)
save(upper_old,1,str(uuid.uuid4()),c={**c,'curriculum':'2015','entry_year':2024},v={**v,'scheme':'rank9'},ok=False);check('replacement_target_curriculum_correction_denied',True)
# A NULL lifecycle decision must deny writes rather than pass PL/pgSQL NULL logic.
subprocess.run(BASE+['-c',"create or replace function public.account_service_allowed() returns boolean language sql stable as $$select null::boolean$$"],capture_output=True,text=True,check=True)
save(str(uuid.uuid4()),0,str(uuid.uuid4()),ok=False);check('null_lifecycle_save_denied',True)
sql(f"select public.internal_grade_remove('{upper_old}',1,'{uuid.uuid4()}')",ok=False);check('null_lifecycle_delete_denied',True)
subprocess.run(BASE+['-c',"create or replace function public.account_service_allowed() returns boolean language sql stable as $$select coalesce(current_setting('test.allowed',true),'true')='true'$$"],capture_output=True,text=True,check=True)
check('owner_and_FK_indexes_present',sql("select count(*) from pg_indexes where schemaname='public' and indexname in ('internal_grade_records_owner_idx','internal_grade_revisions_owner_idx','internal_grade_requests_record_idx','internal_grade_scenarios_owner_idx')")=='4')
subprocess.run(BASE+['-c',f"insert into public.internal_grade_scenarios values('{uuid.uuid4()}','{U}',1,'{{}}',now())"],capture_output=True,text=True,check=True)
check('scenario_erasure_fixture_exists',sql('select count(*) from public.internal_grade_scenarios')=='1')
p=subprocess.run(BASE+['-c',f"delete from auth.users where id='{U}';select count(*) from public.internal_grade_records where user_id='{U}';"],capture_output=True,text=True,check=True)
check('account_cascade',p.stdout.strip().splitlines()[-1]=='0')
for table in ['internal_grade_revisions','internal_grade_requests','internal_grade_scenarios']:
 check('account_cascade_'+table,sql(f"select count(*) from public.{table} where user_id='{U}'")=='0')
print(json.dumps({'status':'PASS','checks':checks,'count':len(checks),'scope':'isolated PostgreSQL17 synthetic auth; no Hosted JWT or production'},ensure_ascii=False,indent=2))

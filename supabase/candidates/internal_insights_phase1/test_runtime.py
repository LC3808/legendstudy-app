import json,subprocess,uuid,time
BASE=['psql','-X','-h','127.0.0.1','-p','55481','-U','postgres','-d','postgres','-At','-v','ON_ERROR_STOP=1']
checks=[]
def sql(q,user=None,error=None):
 if user:q=f"set role authenticated;set test.uid='{user}';"+q
 p=subprocess.run(BASE,input=q+';',capture_output=True,text=True)
 if error:
  assert p.returncode and error in p.stderr,(error,p.stderr);return
 assert p.returncode==0,p.stderr
 return p.stdout.strip().splitlines()[-1] if p.stdout.strip() else ''
def check(name,ok=True):assert ok,name;checks.append(name)
def uid():return str(uuid.uuid4())
def j(v):return "'"+json.dumps(v).replace("'","''")+"'::jsonb"
def peer(u):return json.loads(sql('select public.internal_learning_peer_summary()',u))
start=sql('select internal_insights_private.closed_period()')
academic=int(sql(f"select extract(year from date '{start}')::int-case when extract(month from date '{start}')<3 then 1 else 0 end"))
subject=uid();groups={};all_users=[]
for label,size,scheme,grade,kind in [('ready5',30,'rank5',2,'confirmed'),('small5',29,'rank5',4,'confirmed'),('ready9',32,'rank9',7,'confirmed'),('estimated',30,'rank5',5,'estimated'),('poor',1,'rank5',2,'confirmed'),('future',1,'rank5',2,'confirmed'),('late',1,'rank5',2,'confirmed'),('outlier',1,'rank5',2,'confirmed'),('mock_band3',30,'rank5',2,'confirmed'),('race',30,'rank5',1,'confirmed')]:
 people=[]
 for n in range(size):
  u=uid();r=uid();people.append(u);all_users.append(u)
  context=dict(entry_year=2025 if scheme=='rank5' else 2024,academic_year=academic,grade=2,semester=1,school_office='SYNTHETIC',school_code='SYNTHETIC',curriculum='2022' if scheme=='rank5' else '2015')
  values=dict(subject_name='합성',subject_group='영어',scheme=scheme,rank_grade=grade,credits=3)
  sql(f"""insert into auth.users(id)values('{u}');
  insert into public.internal_grade_records values('{r}','{u}',1,false);
  insert into public.internal_grade_revisions values('{r}',1,'{u}',{j(context)},{j(values)},date '{start}'-interval '1 day');
  insert into public.mock_exam_result_snapshots values('{uid()}','{u}','{subject}','합성 영어',2,2,2,'{kind}','{{"method":"official_absolute","grade_count":9}}','automatic',1,'submission',date '{start}'-2,date '{start}'-interval '1 day',date '{start}'-interval '1 day');
  insert into public.study_sessions(id,user_id,started_at,ended_at,active_segments,created_at)
  select gen_random_uuid(),'{u}',(date '{start}'+d)::timestamp at time zone 'Asia/Seoul',((date '{start}'+d)::timestamp at time zone 'Asia/Seoul')+interval '1 hour','[[0,3600000]]',date '{start}'+interval '27 days' from generate_series(0,6)d;
  """
  )
  if label=='poor':sql(f"delete from public.study_sessions where user_id='{u}' and started_at=((date '{start}'+6)::timestamp at time zone 'Asia/Seoul')")
  if label=='future':sql(f"update public.study_sessions set started_at=started_at+interval '28 days',ended_at=ended_at+interval '28 days' where user_id='{u}'")
  if label=='late':sql(f"update public.study_sessions set created_at=date '{start}'+interval '29 days' where user_id='{u}'")
  if label=='outlier':sql(f"update public.study_sessions set ended_at=started_at+interval '13 hours',active_segments='[[0,46800000]]' where user_id='{u}'")
  if label=='mock_band3':sql(f"update public.mock_exam_result_snapshots set grade_best=8,grade_worst=8 where user_id='{u}'")
 groups[label]=people
# Duplicate overlapping sessions cannot increase logged time.
u=groups['ready5'][0]
sql(f"insert into public.study_sessions select gen_random_uuid(),user_id,mode,subject,started_at,ended_at,active_segments,created_at,include_in_study_total from public.study_sessions where user_id='{u}'")
check('default_disabled',peer(u)['status']=='disabled' and peer(u)['sample_count_bucket'] is None)
sql(f"select internal_insights_private.publish('{start}')",error='PEER_DISABLED');check('disabled_publish_blocked')
sql('update internal_insights_private.policy set minimum_members=29',error='check constraint');check('minimum_privacy_floor_enforced')
sql('update internal_insights_private.policy set minimum_active_days=1',error='check constraint');check('recording_floor_enforced')
sql('update internal_insights_private.policy set enabled=true')
check('no_publication_no_numbers',peer(u)['status']=='not_published' and peer(u)['mean_weekly_minutes'] is None)
sql(f"select internal_insights_private.publish(date '{start}'+1)",error='FIXED_CLOSED_PERIOD_REQUIRED');check('arbitrary_window_rejected')
sql(f"select internal_insights_private.publish(date '{start}'+28)",error='FIXED_CLOSED_PERIOD_REQUIRED');check('unfinished_window_rejected')
before=sql('select count(*) from public.study_sessions')
publisher=subprocess.Popen(BASE+['-c',f"set application_name='insight-race';begin;select internal_insights_private.publish('{start}');select pg_sleep(2);commit;"],stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
for _ in range(100):
 if sql("select count(*) from pg_stat_activity where application_name='insight-race' and wait_event='PgSleep'")=='1':break
 time.sleep(.02)
else:raise AssertionError('publication synchronization not reached')
# Actual deletion starts before the first publication commits. Its withdrawal
# must see the newly inserted membership after the publication lock releases.
began=time.monotonic()
sql(f"delete from public.study_sessions where user_id='{groups['race'][0]}'")
check('source_erasure_serialized_with_initial_publication',time.monotonic()-began>.5)
out,err=publisher.communicate(timeout=10);assert publisher.returncode==0,err
check('actual_publication','published' in out)
check('concurrent_source_erasure_withdraws_new_membership',peer(groups['race'][1])['status']=='suppressed')
a=peer(u);check('ready_30_members',a['status']=='ready' and a['sample_count_bucket']==30)
check('mean_union_and_coarse_rounding',a['mean_weekly_minutes']==120 and a['median_weekly_minutes']==120)
check('source_rows_not_duplicated',int(sql('select count(*) from public.study_sessions'))==int(before)-7)
check('subthreshold_all_numbers_null',all(peer(groups['small5'][0])[k] is None for k in ['sample_count_bucket','mean_weekly_minutes','median_weekly_minutes','cohort']))
b=peer(groups['ready9'][0]);check('nine_separate_cohort',b['status']=='ready' and b['cohort']['scheme']=='rank9' and b['cohort']['grade_band']==3)
check('sample_coarsened_not_exact_32',b['sample_count_bucket']==30)
check('estimated_mock_not_official_peer',peer(groups['estimated'][0])['status']=='suppressed')
for label in ['poor','future','late','outlier']:
 check(label+'_recording_suppressed',peer(groups[label][0])['status']=='suppressed' and peer(groups[label][0])['mean_weekly_minutes'] is None)
check('official_mock_band_separate',peer(groups['mock_band3'][0])['cohort']['mock_band']==3 and a['cohort']['mock_band']==1)
check('same_owner_repeat_identical',peer(u)==a)
check('same_cohort_same_public_payload',peer(groups['ready5'][1])==a)
check('no_raw_user_ids',not any(x in json.dumps(a) for x in all_users))
check('publication_frozen',json.loads(sql(f"select internal_insights_private.publish('{start}')"))['status']=='frozen' and peer(u)==a)
sql('select * from internal_insights_private.memberships',u,error='permission denied');check('memberships_hidden')
sql('select * from internal_insights_private.policy',u,error='permission denied');check('policy_private')
sql(f"select internal_insights_private.publish('{start}')",u,error='permission denied');check('client_publish_denied')
sql('set role anon; select public.internal_learning_peer_summary()',error='permission denied');check('guest_denied')
sql("select public.internal_learning_peer_summary('rank5')",u,error='does not exist');check('caller_cohort_filter_impossible')
sql(f"delete from public.study_sessions where user_id='{groups['mock_band3'][0]}'")
check('study_erasure_withdraws_publication',peer(groups['mock_band3'][1])['status']=='suppressed')
sql(f"update auth.users set allowed=false where id='{groups['ready9'][1]}'")
b=peer(groups['ready9'][0]);check('pending_peer_withdraws_cached_numbers',b['status']=='suppressed' and b['sample_count_bucket'] is None)
sql('select public.internal_learning_peer_summary()',groups['ready9'][1],error='AUTH_REQUIRED');check('pending_caller_denied')
sql(f"delete from auth.users where id='{groups['ready5'][1]}'")
after=peer(u);check('account_erasure_withdraws_whole_cohort',after['status']=='suppressed' and after['mean_weekly_minutes'] is None)
check('erased_membership_cascaded',sql(f"select count(*) from internal_insights_private.memberships where user_id='{groups['ready5'][1]}'")=='0')
sql(f"select internal_insights_private.publish('{start}')")
check('erasure_cannot_republish_difference',peer(u)==after)
sql('update internal_insights_private.policy set minimum_members=31',error='POLICY_REVISION_REQUIRED');check('policy_changes_require_new_revision')
sql('update internal_insights_private.policy set revision=2, minimum_members=31')
sql('update internal_insights_private.policy set revision=1',error='POLICY_REVISION_REQUIRED');check('policy_revision_cannot_regress')
check('policy_revision_requires_new_publication',peer(u)['status']=='not_published')
sql('delete from internal_insights_private.policy')
check('missing_policy_fails_closed',peer(u)['status']=='disabled' and peer(u)['mean_weekly_minutes'] is None)
print(json.dumps(dict(status='PASS',count=len(checks),checks=checks,scope='isolated PostgreSQL17 synthetic sources; peer deployment OFF, no actual population'),ensure_ascii=False,indent=2))

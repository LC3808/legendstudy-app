#!/usr/bin/env python3
"""Disposable local PostgreSQL only. Requires fixture + existing B consumer + candidate.
Usage: python3 isolation_test.py --database badge_isolation --port 55453
Never accepts a remote host. No network/provider calls.
"""
import argparse, json, subprocess, uuid, concurrent.futures
from pathlib import Path
ap=argparse.ArgumentParser();ap.add_argument('--database',required=True);ap.add_argument('--port',type=int,default=55453);a=ap.parse_args()
if not a.database.startswith('badge_'): raise SystemExit('Only disposable badge_* database accepted')
PSQL='/opt/homebrew/opt/postgresql@17/bin/psql'
def sql(s,fail=False):
 r=subprocess.run([PSQL,'-X','-h','127.0.0.1','-p',str(a.port),'-d',a.database,'-v','ON_ERROR_STOP=1','-At','-c',s],text=True,capture_output=True)
 if fail:
  assert r.returncode!=0, r.stdout
  return r.stderr
 if r.returncode: raise AssertionError(r.stderr+' SQL: '+s)
 return r.stdout.strip().splitlines()[-1] if r.stdout.strip() else ''
def check(name,expr):
 assert expr,name
 print('PASS '+name,flush=True)
def uid():
 u=str(uuid.uuid4());sql(f"insert into auth.users values('{u}')");return u
def session(u,start='2026-11-30 10:00+09',end='2026-11-30 12:00+09',seg='[[0,7200000]]',include=True):
 i=str(uuid.uuid4());sql(f"insert into study_sessions(id,user_id,started_at,ended_at,active_segments,include_in_study_total)values('{i}','{u}','{start}','{end}','{seg}',{str(include).lower()})");return i
def metrics(u,cut='2026-12-01 10:00+09'):
 return json.loads(sql(f"select badge_private.metrics('{u}','{cut}',1,false)"))
def enqueue(u,key=None,source='live'):
 return sql(f"select badge_private.enqueue('{u}','{key or uuid.uuid4()}','2026-11-01','2026-12-01','{source}')")
def process(u):return json.loads(sql(f"select badge_private.process_one('{u}','2026-12-01 10:00+09')"))
def api(u,body='public.my_badges()'):
 return sql(f"set request.jwt.claim.sub='{u}';set role authenticated;select {body}")
u=uid();v=uid()
check('B01 gate off and Catalog25 HOLD',json.loads(api(u))['items']==[] and sql('select count(*) from badge_private.catalog where hold')=='1')
check('B02 private grants blocked','permission denied' in sql('set role authenticated;select * from badge_private.awards',True))
check('B03 anonymous RPC denied','permission denied' in sql('set role anon;select public.my_badges()',True))
sql(f"insert into account_private.blocked values('{v}')")
check('B04 pending/deleting account blocked',bool(sql(f"set request.jwt.claim.sub='{v}';set role authenticated;select public.my_badges()",True)))
sql('update badge_private.policies set approved=false;update badge_private.control set enabled=true,policy_version=1');enqueue(u)
check('B05 policy unapproved cannot grant',bool(sql(f"select badge_private.process_one('{u}')",True)) and json.loads(api(u))['enabled']==False)
# Explicit test-only approval. This is not an Owner policy approval or production activation.
sql('update badge_private.policies set approved=true;update badge_private.control set enabled=true,policy_version=1')
check('B06 empty history no grants',process(u)['new_awards']==0)
sid=session(u)
m=metrics(u)
check('B07 completed source + first/total',m['first']==1 and m['total']==7200)
session(u,seg='[[0,7200000]]');session(u,seg='[[1800000,5400000]]')
check('B08 overlap union prevents double count',metrics(u)['total']==7200)
key=str(uuid.uuid4());check('B09 duplicate source event',enqueue(u,key)=='t' and enqueue(u,key)=='f')
r=process(u);check('B10 multi award atomic',r['status']=='complete' and r['new_awards']==3 and sql(f"select count(*)from badge_private.celebrations where user_id='{u}'")=='1')
enqueue(u);check('B11 repeated qualification no duplicate award',process(u)['new_awards']==0)
k=uid();session(k,'2026-11-30 23:30+09','2026-12-01 00:30+09','[[0,3600000]]');m=metrics(k)
check('B12 KST midnight and calendar month',m['day']==1800 and m['month']==1800 and m['total']==3600)
h=uid()
for day in [27,28,29]:session(h,f'2026-11-{day} 10:00+09',f'2026-11-{day} 10:30+09','[[0,1800000]]')
m=metrics(h);check('B13 broken current streak preserves historical',m['streak']==0 and m['max_streak']==3)
check('B14 yesterday streak remains until today ends',metrics(h,'2026-11-30 08:00+09')['streak']==3)
x=uid();bad=session(x,include=False);check('B15 excluded study not qualifying',metrics(x)['first']==0)
sql(f"update study_sessions set include_in_study_total=true where id='{bad}';insert into badge_private.exclusions(source_kind,source_id,reason,approval_reference)values('study','{bad}','known QA fixture','test-only')")
check('B16 explicit QA exclusion; no blanket role exclusion',metrics(x)['first']==0 and metrics(u)['first']==1)
before=sql('select count(*)from badge_private.awards');dry=json.loads(sql("select badge_private.dry_run(null,100,'2026-12-01 10:00+09',1)"))
check('B17 dry run read only deterministic',before==sql('select count(*)from badge_private.awards') and dry==json.loads(sql("select badge_private.dry_run(null,100,'2026-12-01 10:00+09',1)")))
enqueue(h,source='backfill');r=process(h);check('B18 historical backfill and one summary',r['new_awards']>=2 and sql(f"select count(*)from badge_private.celebrations where user_id='{h}'and source='backfill'")=='1')
cel=sql(f"select id from badge_private.celebrations where user_id='{u}'limit 1")
check('B19 celebration isolation and idempotent ack',api(h,f"public.badge_celebration_ack('{cel}')")=='f' and api(u,f"public.badge_celebration_ack('{cel}')")=='t' and api(u,f"public.badge_celebration_ack('{cel}')")=='t')
sql(f"delete from study_sessions where user_id='{u}'");enqueue(u);process(u)
check('B20 correction keeps earned/history',len([i for i in json.loads(api(u))['items'] if i['state']=='earned'])==3)
e=uid();ea=str(uuid.uuid4());sql(f"insert into credit_accounts values('{ea}','{e}')");exam=str(uuid.uuid4());parent=str(uuid.uuid4());child=str(uuid.uuid4())
sql(f"insert into essay_exam_private.runs values('{parent}','{ea}','{exam}',null,'failed',null,'2026-11-01','2026-11-01')")
check('B21 failed essay cannot qualify',metrics(e)['essay_first']==0)
sql(f"update essay_exam_private.runs set state='completed',result='{{}}'where id='{parent}';insert into essay_exam_private.runs values('{child}','{ea}','{exam}','{parent}','completed','{{}}','2026-11-02','2026-11-02')")
check('B22 parent-linked essay revision only',metrics(e)['essay_revision']==1)
sql(f"update essay_exam_private.runs set exam_id='{uuid.uuid4()}'where id='{child}'")
check('B23 mismatched essay parent blocked',metrics(e)['essay_revision']==0)
y=uid();session(y);enqueue(y)
with concurrent.futures.ThreadPoolExecutor(2)as pool:rs=list(pool.map(lambda _:process(y),range(2)))
check('B24 concurrent processors and HOLD never awarded',sum(r.get('new_awards',0)for r in rs)==3 and sql("select count(*)from badge_private.awards where badge_key='essay_growth'")=='0')
sql('update badge_private.control set notifications_enabled=true');sql('select badge_private.deliver_notifications()')
check('B25 notification failure preserves grants',sql('select count(*)from badge_private.notification_outbox where attempts=1')!='0' and int(sql('select count(*)from badge_private.awards'))>0)
base=Path(__file__).parent
sql(base.joinpath('notification-extension.sql').read_text());sql('update badge_private.notification_outbox set next_attempt_at=now()');sql('select badge_private.deliver_notifications()');count=sql('select count(*)from user_notifications');sql('select badge_private.deliver_notifications()')
check('B26 outbox retry dedupe',int(count)>0 and count==sql('select count(*)from user_notifications'))
# Rule changes require a new row; existing award identity/time stays intact.
sql("insert into badge_private.policies select 2,true,definition,now()from badge_private.policies where version=1;insert into badge_private.catalog select badge_key,2,number,title,category,grade,condition,metric,threshold,unit,hold from badge_private.catalog where rule_version=1;update badge_private.control set policy_version=2")
check('B28 policy version cannot expose stale progress',all(i['value'] is None for i in json.loads(api(u))['items']))
enqueue(u);process(u);check('B29 rule version no duplicate awards',sql(f"select count(*)from badge_private.awards where user_id='{u}'")=='3')
award=sql(f"select id from badge_private.awards where user_id='{u}'limit 1")
check('B30 explicit invalidation history and idempotence',sql(f"select badge_private.invalidate_award('{award}','reviewed invalid source',9)")=='t'and sql(f"select badge_private.invalidate_award('{award}','reviewed invalid source',9)")=='f'and sql(f"select count(*)from badge_private.award_events where award_id='{award}'")=='2')
sql('update badge_private.control set policy_version=1')
failed=uid();broken=session(failed,seg='[[0,"broken"]]');enqueue(failed)
check('B31 malformed input fails atomically',process(failed)['status']=='retry'and sql(f"select count(*)from badge_private.awards where user_id='{failed}'")=='0')
for _ in range(4):
 sql(f"update badge_private.jobs set next_attempt_at=now()where user_id='{failed}'");process(failed)
check('B32 bounded retry exhaustion',sql(f"select status from badge_private.jobs where user_id='{failed}'")=='failed')
sql(f"update study_sessions set active_segments='[[0,7200000]]'where id='{broken}'");enqueue(failed)
check('B33 corrected source retry creates once',process(failed)['new_awards']==3)
enqueue(h,source='backfill');check('B34 repeated backfill safe',process(h)['new_awards']==0)
check('B35 streak interruption keeps earned',any(i['badge_key']=='streak_3'and i['state']=='earned'for i in json.loads(api(h))['items']))
sql(f"update essay_exam_private.runs set state='cancelled'where account_id='{ea}'")
check('B36 cancelled essay excluded',metrics(e)['essay_first']==0)
check('B37 rule definitions immutable',bool(sql("update badge_private.policies set definition='{}'where version=1",True))and bool(sql("update badge_private.catalog set threshold=1 where badge_key='total_100'and rule_version=1",True)))
sql('update badge_private.control set enabled=false');sql(base.joinpath('attach-events.sql').read_text())
trigger_user=uid();session(trigger_user)
check('B38 attached producers disabled do not enqueue',sql(f"select count(*)from badge_private.jobs where user_id='{trigger_user}'")=='0')
sql('update badge_private.control set enabled=true')
session(trigger_user,'2026-12-01 08:00+09','2026-12-01 09:00+09','[[0,3600000]]')
check('B39 live event includes existing history',process(trigger_user)['metrics']['total']==10800)
session(trigger_user,'2026-12-01 09:00+09','2026-12-01 10:00+09','[[0,3600000]]')
check('B40 completed dirty range not repeatedly historical',sql(f"select dirty_from from badge_private.jobs where user_id='{trigger_user}'")=='2026-12-01')
quality=uid();session(quality,seg='[[0,"bad"]]')
d=json.loads(sql("select badge_private.dry_run(null,100,'2026-12-01 10:00+09',1)"))
check('B41 dryrun isolates malformed sources',any(i.get('status')=='SOURCE_INVALID'and i['user_id']==quality for i in d['items']))
Path('/private/tmp/badge-dry-run-fixture.json').write_text(json.dumps(d))
# Captured backend payload consumed by separate Flutter parser test.
Path('/private/tmp/badge-native-backend-fixture.json').write_text(api(u))
before=sql("select md5(string_agg(row_to_json(a)::text,''order by id))from badge_private.awards a")
sql(base.joinpath('rollback.sql').read_text());sql(base.joinpath('reapply.sql').read_text())
check('B27 rollback reapply retains records gate off',before==sql("select md5(string_agg(row_to_json(a)::text,''order by id))from badge_private.awards a") and json.loads(api(u))['enabled']==False)
print('41 scenarios PASS; isolated fixtures only; production/real user/Provider NOT TESTED')

sql('update badge_private.control set enabled=true,policy_version=1')
# 100h across 20 completed 5h sessions: cumulative lower tiers must all qualify.
z=uid()
for day in range(1,21):session(z,f'2026-11-{day:02d} 10:00+09',f'2026-11-{day:02d} 15:00+09','[[0,18000000]]')
enqueue(z,source='backfill');process(z)
expected={'start_hour','total_10','total_30','total_50','total_100'}
items=json.loads(api(z))['items']
check('B42 100h backfill grants every lower cumulative tier',expected=={i['badge_key']for i in items if i['state']=='earned'and(i['badge_key'].startswith('total_')or i['badge_key']=='start_hour')})
check('B43 cumulative values progress aligned',all(i['value']==360000 and abs(i['progress']-min(1,360000/i['threshold']))<1e-9for i in items if i['badge_key'].startswith('total_')))
enqueue(z,source='backfill');check('B44 repeat backfill no duplicate',process(z)['new_awards']==0)
sql(f"delete from study_sessions where user_id='{z}'");enqueue(z);process(z)
items=json.loads(api(z))['items']
check('B45 correction preserves earned with current zero',all(i['state']=='earned'and i['value']==0 and i['progress']==0 for i in items if i['badge_key']in expected))
award=sql(f"select id from badge_private.awards where user_id='{z}'and badge_key='total_100'")
sql(f"select badge_private.invalidate_award('{award}','isolated explicit invalidation',1)")
items=json.loads(api(z))['items']
check('B46 explicit invalidation only target',next(i for i in items if i['badge_key']=='total_100')['state']=='revoked'and all(i['state']=='earned'for i in items if i['badge_key']in expected-{'total_100'}))

# Production FK uses credit account ID, never auth UID. These values differ.
sql("update badge_private.control set enabled=true,policy_version=1")
check('B47 credit owner mapping not account UUID',ea!=e and metrics(e)['essay_first']==0)
sql(f"create trigger badge_essay_identity_test after update on essay_exam_private.runs for each row execute function badge_private.essay_event();update essay_exam_private.runs set state='completed',result='{{}}'where id='{parent}'")
check('B48 completed essay event queues auth owner',sql(f"select count(*)from badge_private.jobs where user_id='{e}'")=='1' and metrics(e)['essay_first']==1 and sql(f"select count(*)from badge_private.jobs where user_id='{ea}'")=='0')
check('B49 completion cannot leak to other user',metrics(u)['essay_first']==0)
process(e)
check('B50 owner mapped essay grants exactly once',any(x['badge_key']=='essay_first'and x['state']=='earned'for x in json.loads(api(e))['items']))
sql(f"update credit_accounts set user_id=null where id='{ea}';update essay_exam_private.runs set completed_at=completed_at where id='{parent}'")
check('B51 erased credit owner cannot backfill',metrics(e)['essay_first']==0 and metrics(u)['essay_first']==0)

# Owner-approved P01 change: interval union in a completed valid session.
p01=uid();short=session(p01,end='2026-11-30 10:05+09',seg='[[0,299999]]')
check('P01a 299999ms below first threshold',metrics(p01)['first']==0)
sql(f"update study_sessions set active_segments='[[0,300000],[0,300000]]'where id='{short}'")
check('P01b 300000ms union qualifies exactly once',metrics(p01)['first']==1 and metrics(p01)['total']==300)
enqueue(p01);check('P01c one first award',process(p01)['new_awards']==1)
enqueue(p01);check('P01d retry no duplicate award or celebration',process(p01)['new_awards']==0 and sql(f"select count(*)from badge_private.celebrations where user_id='{p01}'")=='1')

# Preview exclusion accounting uses the same auth-owner mapping as eligibility.
sql(f"update credit_accounts set user_id='{e}' where id='{ea}';insert into badge_private.exclusions(source_kind,source_id,reason,approval_reference)values('essay','{parent}','verified isolated QA','isolated-test')")
preview=json.loads(sql("select badge_private.dry_run(null,100,'2026-12-01 10:00+09',1)"))
check('P09a excluded essay preview maps credit account to auth owner',next(i for i in preview['items']if i['user_id']==e)['excluded_records']==1 and next(i for i in preview['items']if i['user_id']==p01)['excluded_records']==0)

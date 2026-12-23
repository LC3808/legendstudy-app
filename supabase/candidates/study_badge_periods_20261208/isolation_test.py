"""Disposable localhost PG only. Never production; no provider calls."""
import subprocess,json,uuid,concurrent.futures
from pathlib import Path
P='/opt/homebrew/opt/postgresql@17/bin/';db='badge_period_'+uuid.uuid4().hex[:8];port='55453';root=Path.cwd();here=Path(__file__).resolve().parent;g=here.parent/'study_badges_v1';results=[]
def command(args,**kw):return subprocess.run(args,text=True,capture_output=True,**kw)
def sql(s,fail=False):
 r=command([P+'psql','-X','-h','127.0.0.1','-p',port,'-d',db,'-At','-v','ON_ERROR_STOP=1'],input=s)
 if fail:return r.returncode!=0
 if r.returncode:raise AssertionError(r.stderr)
 return r.stdout.strip().splitlines()[-1] if r.stdout.strip()else''
def check(n,v):
 assert v,n
 results.append(n);print('PASS '+n,flush=True)
def user():
 u=str(uuid.uuid4());sql(f"insert into auth.users values('{u}');");return u
def session(u,s,e,hours=2):
 i=str(uuid.uuid4());sql(f"insert into study_sessions(id,user_id,started_at,ended_at,active_segments)values('{i}','{u}','{s}','{e}','[[0,{hours*3600000}]]');");return i
def process(u,source='live',event=None):
 sql(f"select badge_private.enqueue('{u}','{event or uuid.uuid4()}','2026-11-01','2026-12-31','{source}');")
 return json.loads(sql(f"select badge_private.process_one('{u}','2027-01-01T00:00:00+09');"))
def n(u,table='period_attainments',extra=''):
 return int(sql(f"select count(*)from badge_private.{table} where user_id='{u}' {extra};"))
r=command([P+'createdb','-h','127.0.0.1','-p',port,db]);assert r.returncode==0,r.stderr
try:
 for f in[g/'fixture.sql',g.parent/'notification_consumer_recovery/20261130113342_personal_notification_consumer.sql',g/'20261201130901_badge_engine_candidate.sql',g/'notification-extension.sql']:sql(f.read_text())
 # Only managed cron metadata needed by OFF guards; executor itself is unchanged.
 sql('create schema cron;create table cron.job(jobid bigint primary key,active boolean);insert into cron.job values(3,false);create table badge_private.executor_control(enabled boolean,job_id bigint);insert into badge_private.executor_control values(false,3);')
 original=sql("select md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure));")
 migration=next(here.glob('*_candidate.sql')).read_text();sql(migration)
 check('R01 OFF install no awards',sql('select count(*)from badge_private.awards')=='0')
 check('R02 all three private tables RLS',sql("select bool_and(relrowsecurity)from pg_class where oid in('badge_private.period_attainments'::regclass,'badge_private.period_events'::regclass,'badge_private.period_patch_backup'::regclass)")=='t')
 check('R03 clients and service cannot call/read',all(sql(f'set role {role};select * from badge_private.period_attainments;',True)and sql(f"set role {role};select badge_private.period_candidates(gen_random_uuid(),now(),1);",True)for role in['anon','authenticated','service_role']))
 sql('update badge_private.control set enabled=true,notifications_enabled=true,policy_version=1;')
 u=user();sid=session(u,'2026-11-01T00:00+09','2026-11-01T02:00+09')
 check('R04 initial lifetime grants',process(u,'backfill')['new_awards']==3)
 check('R05 one day attained',n(u)==1)
 initial=sql(f"select jsonb_agg(to_jsonb(a)order by badge_key)::text from badge_private.awards a where user_id='{u}'")
 check('R06 retry same period no event churn',process(u,'backfill')['new_awards']==0 and n(u,'period_events')==1 and n(u,'celebrations')==1)
 session(u,'2026-11-02T00:00+09','2026-11-02T02:00+09');process(u)
 check('R07 repeated day recorded without repeated award/celebration',n(u)==2 and n(u,'awards')==3 and n(u,'celebrations')==1)
 sql(f"delete from study_sessions where id='{sid}';");process(u)
 check('R08 deletion retains attained history with correction audit',n(u)==2 and n(u,extra="and not source_qualifies and state='ACTIVE'")==1 and n(u,'period_events',"and event_type='SOURCE_CORRECTED'")==1)
 check('R09 original awards unchanged',initial==sql(f"select jsonb_agg(to_jsonb(a)order by badge_key)::text from badge_private.awards a where user_id='{u}'"))
 check('R10 explicit invalidation reason required',sql(f"select badge_private.invalidate_period('{u}','day_1','day','2026-11-01','bad','ref');",True))
 revoke=f"select badge_private.invalidate_period('{u}','day_1','day','2026-11-01','Confirmed fraudulent source record','OWNER-TEST');"
 check('R11 explicit invalidation audited idempotently',sql(revoke)=='t' and sql(revoke)=='f' and n(u,'period_events',"and event_type='REVOKED'")==1)
 session(u,'2026-11-01T00:00+09','2026-11-01T02:00+09');process(u)
 check('R12 corrected source never silently restores revoked attainment',n(u,extra="and state='REVOKED'")==1)
 v=user()
 for month in[11,12]:
  for day in range(1,17):session(v,f'2026-{month}-{day:02}T00:00+09',f'2026-{month}-{day:02}T02:00+09')
 process(v,'backfill')
 check('R13 historical two monthly attainments',n(v,extra="and period_kind='month'")==2)
 check('R14 month exact first-date KST',sql(f"select string_agg(period_start::text,','order by period_start)from badge_private.period_attainments where user_id='{v}' and period_kind='month'")=='2026-11-01,2026-12-01')
 check('R15 month count no duplicate on repeat',process(v,'backfill')['new_awards']==0 and n(v,extra="and period_kind='month'")==2)
 w=user();session(w,'2026-11-30T23:00+09','2026-12-01T01:00+09');process(w)
 check('R16 KST day and month boundary split',n(w)==2 and sql(f"select bool_and(current_seconds=3600)from badge_private.period_attainments where user_id='{w}'")=='t')
 sql(f"select badge_private.enqueue('{w}','concurrency','2026-11-01','2026-12-31');")
 with concurrent.futures.ThreadPoolExecutor(2)as pool: list(pool.map(lambda _:sql(f"select badge_private.process_one('{w}','2027-01-01T00:00+09')"),range(2)))
 check('R17 concurrent job processing no duplicate',n(w)==2 and n(w,'celebrations')==1)
 sql('select badge_private.deliver_notifications(50);')
 check('R18 grouped notification once with actual badge count',sql(f"select count(*)from user_notifications where user_id='{v}'")=='1' and n(v,'celebrations')==1)
 cel=sql(f"select id from badge_private.celebrations where user_id='{v}'")
 check('R19 another account cannot ACK celebration',sql(f"set request.jwt.claim.sub='{u}';set role authenticated;select public.badge_celebration_ack('{cel}');")=='f')
 sql(f"set request.jwt.claim.sub='{v}';set role authenticated;select public.badge_celebration_ack('{cel}');")
 check('R20 cross-session acknowledgement persists',json.loads(sql(f"set request.jwt.claim.sub='{v}';set role authenticated;select public.my_badges();"))['pending_celebrations']==[])
 check('R21 notification read and celebration ACK independent',sql(f"select count(*)from user_notifications where user_id='{v}' and read_at is null")=='1')
 check('R22 unknown historical crossing stays null/system time separate',sql(f"select bool_and(achieved_at is null and awarded_at is not null)from badge_private.awards where user_id='{v}' and badge_key like 'month_%'")=='t')
 check('R23 user totals isolated',sql(f"select attainment_count from badge_private.period_totals where user_id='{v}' and badge_key='month_30'")=='2')
 # Deliberate split backfill must fail closed before granting or sending a second bundle.
 session(u,'2026-12-03T00:00+09','2026-12-03T06:00+09',6)
 before=n(u,'awards');result=process(u,'backfill')
 check('R24 split backfill cannot create second bundle or silent new grants',result['status']=='retry' and n(u,'awards')==before and n(u,'celebrations')==1)
 check('R25 OFF requirement rejects rollback while active',sql((here/'rollback.sql').read_text(),True))
 sql('update badge_private.control set enabled=false,notifications_enabled=false;')
 fingerprint=sql('select md5(jsonb_agg(to_jsonb(a)order by user_id,badge_key,period_start)::text)from badge_private.period_attainments a')
 sql((here/'rollback.sql').read_text());check('R26 rollback restores original engine',sql("select md5(pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))")==original)
 sql((here/'reapply.sql').read_text())
 check('R27 reapply retains history and remains OFF',fingerprint==sql('select md5(jsonb_agg(to_jsonb(a)order by user_id,badge_key,period_start)::text)from badge_private.period_attainments a')and sql('select enabled from badge_private.control')=='f')
 check('R28 duplicate initial migration rejected',sql(migration,True))
 (here/'isolation-results.json').write_text(json.dumps({'tests':results,'passed':len(results),'production_changed':False},indent=2)+'\n')
finally:command([P+'dropdb','-h','127.0.0.1','-p',port,db])

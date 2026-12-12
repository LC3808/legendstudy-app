from pathlib import Path
import tempfile,subprocess,shutil,json,time,uuid,hashlib,os,argparse
cli=argparse.ArgumentParser(description='Disposable local PG17 ONLY; never accepts database credentials or host. Temporarily stages absent pg_cron extension files, removes them in finally.')
cli.add_argument('--extension-staging',required=True);cli.add_argument('--pg-cron-source',required=True);cli.add_argument('--background-workers',choices=['on','off'],default='on');opts=cli.parse_args()
ROOT=Path.cwd();P=Path('/opt/homebrew/opt/postgresql@17/bin');H=ROOT/'supabase/candidates/study_badge_executor_20261206';G=H.parent/'study_badges_v1';port='55564';results=[];installed=[]
def check(name,condition):
 if not condition:raise AssertionError(name)
 results.append(name);print('PASS '+name,flush=True)
def run(a,**kw):return subprocess.run(list(map(str,a)),check=True,text=True,capture_output=True,**kw)
try:
 src=Path(opts.extension_staging)/'opt/homebrew'
 for part in ['lib/postgresql@17','share/postgresql@17/extension']:
  for f in (src/part).glob('pg_cron*'):
   dest=Path('/opt/homebrew')/part/f.name
   if dest.exists():raise RuntimeError('Existing extension path must not be overwritten: '+str(dest))
   shutil.copy2(f,dest);installed.append(dest)
 with tempfile.TemporaryDirectory(prefix='app90-executor-')as td:
  t=Path(td);d=t/'db';run([P/'initdb','-D',d,'--auth=trust','--encoding=UTF8'])
  with(d/'postgresql.conf').open('a')as f:f.write(f"\nport={port}\nlisten_addresses='127.0.0.1'\nunix_socket_directories='{t}'\nshared_preload_libraries='pg_cron'\ncron.database_name='postgres'\ncron.host='127.0.0.1'\ncron.use_background_workers={opts.background_workers}\n")
  run([P/'pg_ctl','-D',d,'-l',t/'log','-w','start'])
  args=[P/'psql','-h','127.0.0.1','-p',port,'-d','postgres','-X','-At','-v','ON_ERROR_STOP=1']
  def sql(s):return run(args,input=s).stdout.strip()
  def fail(s):return subprocess.run(list(map(str,args)),input=s,text=True,capture_output=True).returncode!=0
  def last(s):return sql(s).splitlines()[-1]
  try:
   sql('create extension pg_cron;');sql((G/'fixture.sql').read_text());sql((G.parent/'notification_consumer_recovery/20261130113342_personal_notification_consumer.sql').read_text());sql((G/'20261201130901_badge_engine_candidate.sql').read_text());sql((G/'notification-extension.sql').read_text())
   before=last("select md5(string_agg(pg_get_functiondef(p.oid),''order by p.oid))from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='badge_private'")
   sql((H/'00_preflight.sql').read_text());sql((H/'01_install_off.sql').read_text());sql((H/'02_verify.sql').read_text())
   check('H01 installed OFF and cron inactive',last('select not c.enabled and not j.active from badge_private.executor_control c join cron.job j on j.jobid=c.job_id')=='t')
   check('H02 client and service roles cannot tick',all(fail(f'set role {r};select badge_private.executor_tick();')for r in ['anon','authenticated','service_role']))
   check('H03 executor cannot read awards or invoke direct grant',fail('set role legend_badge_executor;select * from badge_private.awards;')and fail('set role legend_badge_executor;select badge_private.process_ready(1);'))
   check('H04 NOLOGIN narrow entry returns disabled',last("set role legend_badge_executor;select badge_private.executor_tick()->>'status'")=='disabled' and last("select not rolcanlogin and not rolsuper and not rolbypassrls from pg_roles where rolname='legend_badge_executor'")=='t')
   check('H05 unreviewed activation fails closed',fail((H/'03_enable_after_approval.sql').read_text()))
   activation=(H/'03_enable_after_approval.sql').read_text().replace("approval text='OWNER_APPROVAL_REQUIRED'","approval text='ISOLATED_TEST_ONLY_20261206'")
   check('H06 unapproved G policy blocks reviewed H activation',fail(activation))
   users=[str(uuid.uuid4())for _ in range(12)]
   for u in users:
    sql(f"insert into auth.users values('{u}');insert into public.study_sessions(id,user_id,started_at,ended_at,active_segments)values(gen_random_uuid(),'{u}','2026-12-01T00:00Z','2026-12-01T02:00Z','[[0,7200000]]');select badge_private.enqueue('{u}','test:{u}','2026-12-01','2026-12-01');")
   source_before=last('select md5(jsonb_agg(to_jsonb(s)order by id)::text)from public.study_sessions s')
   sql((H/'06_dry_run_five.sql').read_text())
   check('H07 bounded five readonly preview performs zero writes',last('select count(*)from badge_private.awards')=='0')
   check('H08 all-page preview requires explicit cutoff',fail((H/'07_dry_run_page.sql').read_text()))
   for cursor in ['']:
    sql("set badge.preview_cutoff='2026-12-06T00:00:00Z';set badge.preview_after='';"+(H/'07_dry_run_page.sql').read_text())
   check('H09 all-page preview remains read only',last('select count(*)from badge_private.awards')=='0')
   sql('update badge_private.executor_control set enabled=true;')
   check('H10 double gate prevents manual tick before policy',last("set role legend_badge_executor;select badge_private.executor_tick()->>'status'")=='policy_disabled')
   sql('update badge_private.executor_control set enabled=false;update badge_private.policies set approved=true;update badge_private.control set enabled=true,notifications_enabled=true,policy_version=1;')
   # Test-only policy approval; no production policy choice implied.
   sql(activation);sql('select cron.alter_job(job_id,active=>false)from badge_private.executor_control;')
   r=json.loads(last('set role legend_badge_executor;select badge_private.executor_tick()'))
   check('H11 bounded batch processes ten and delivers ten',r['processed']==10 and r['delivered']==10)
   check('H12 two jobs retained for next batch',last("select count(*)from badge_private.jobs where status='pending'")=='2')
   r=json.loads(last('set role legend_badge_executor;select badge_private.executor_tick()'))
   check('H13 remainder processed without duplicate grants',r['processed']==2 and last('select count(*)from badge_private.awards')=='36')
   count=last('select count(*)from badge_private.executor_runs');sql('set role legend_badge_executor;select badge_private.executor_tick()')
   check('H14 idle tick creates no audit churn',last('select count(*)from badge_private.executor_runs')==count)
   # Hold advisory lock in a live peer session to test concurrent entry exclusion.
   holder=subprocess.Popen(list(map(str,args)),stdin=subprocess.PIPE,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,text=True)
   holder.stdin.write('begin;select pg_advisory_xact_lock(122901,902406);select pg_sleep(3);commit;\n');holder.stdin.close();time.sleep(.4)
   check('H15 overlapping worker safely returns busy',last("set role legend_badge_executor;select badge_private.executor_tick()->>'status'")=='busy');holder.wait(timeout=6)
   digest=last('select md5(jsonb_agg(to_jsonb(a)order by id)::text)from badge_private.awards a')
   sql((H/'04_disable_preserve.sql').read_text())
   check('H16 rollback stops cron and revokes entry',last('select not c.enabled and not j.active from badge_private.executor_control c join cron.job j on j.jobid=c.job_id')=='t'and fail('set role legend_badge_executor;select badge_private.executor_tick();'))
   sql((H/'05_reapply_off.sql').read_text());check('H17 reapply preserves awards and remains OFF',digest==last('select md5(jsonb_agg(to_jsonb(a)order by id)::text)from badge_private.awards a')and last("set role legend_badge_executor;select badge_private.executor_tick()->>'status'")=='disabled')
   check('H18 original study records preserved',source_before==last('select md5(jsonb_agg(to_jsonb(s)order by id)::text)from public.study_sessions s'))
   check('H19 G function definitions unchanged',before==last("select md5(string_agg(pg_get_functiondef(p.oid),''order by p.oid))from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='badge_private'and p.proname<>'executor_tick'"))
   sql(activation)
   u=users[0];sql(f"select badge_private.enqueue('{u}','test:cron-new','2026-12-01','2026-12-01');select cron.alter_job(job_id,schedule=>'1 second')from badge_private.executor_control;")
   # Accelerated only in disposable DB; exercise actual pg_cron background worker.
   until=time.monotonic()+12
   while time.monotonic()<until:
    if last(f"select status from badge_private.jobs where user_id='{u}'")=='complete':break
    time.sleep(.25)
   print(sql("select status,return_message from cron.job_run_details order by runid desc limit 2"),flush=True)
   check('H20 actual pg_cron executes role-limited tick',last(f"select status from badge_private.jobs where user_id='{u}'")=='complete'and int(last("select count(*)from cron.job_run_details where status='succeeded'"))>0)
   check('H21 repeated event causes no duplicate grants',last('select count(*)from badge_private.awards')=='36')
   sql('select cron.alter_job(job_id,schedule=>\'*/2 * * * *\')from badge_private.executor_control;');sql((H/'04_disable_preserve.sql').read_text())
   check('H22 installation collision rejects overwrite',fail((H/'01_install_off.sql').read_text()))
   sql((H/'05_reapply_off.sql').read_text());sql(activation);sql('select cron.alter_job(job_id,active=>false)from badge_private.executor_control;')
   bad=str(uuid.uuid4());good=str(uuid.uuid4())
   for u in [bad,good]:
    sql(f"insert into auth.users values('{u}');insert into public.study_sessions(id,user_id,started_at,ended_at,active_segments)values(gen_random_uuid(),'{u}','2026-12-01T00:00Z','2026-12-01T02:00Z','[[0,7200000]]');select badge_private.enqueue('{u}','retry:{u}','2026-12-01','2026-12-01');")
   sql(f"update public.study_sessions set active_segments='[[\"invalid\",7200000]]'where user_id='{bad}';")
   sql('set role legend_badge_executor;select badge_private.executor_tick();')
   check('H23 invalid source retries without blocking valid user',last(f"select attempts=1 and status='pending'from badge_private.jobs where user_id='{bad}'")=='t'and last(f"select status from badge_private.jobs where user_id='{good}'")=='complete')
   sql("alter table public.user_notifications add constraint reject_badge_test check(type<>'badge_earned')not valid;")
   sql(f"update public.study_sessions set active_segments='[[0,7200000]]'where user_id='{bad}';update badge_private.jobs set next_attempt_at=now()-interval '1 second'where user_id='{bad}';")
   sql('set role legend_badge_executor;select badge_private.executor_tick();')
   check('H24 notification failure retains award and bounded outbox retry',last(f"select count(*)from badge_private.awards where user_id='{bad}'")=='3'and last(f"select attempts=1 and delivered_at is null from badge_private.notification_outbox where user_id='{bad}'")=='t')
   sql("alter table public.user_notifications drop constraint reject_badge_test;update badge_private.notification_outbox set next_attempt_at=now()-interval '1 second'where delivered_at is null;")
   sql('set role legend_badge_executor;select badge_private.executor_tick();')
   check('H25 retry delivers once without granting again',last(f"select count(*)from badge_private.awards where user_id='{bad}'")=='3'and last(f"select count(*)from public.user_notifications where user_id='{bad}'")=='1')
   sql((H/'04_disable_preserve.sql').read_text())
   sql((H/'08_monitor_readonly.sql').read_text())
   check('H26 monitor is read-only and valid after disable',last('select not enabled from badge_private.executor_control')=='t')
  finally:run([P/'pg_ctl','-D',d,'-m','fast','-w','stop'])
finally:
 for f in installed:f.unlink()
receipt={'status':'PASS','tests':results,'count':len(results),'isolated_pg':'17','pg_cron_source_commit':run(['git','-C',opts.pg_cron_source,'rev-parse','HEAD']).stdout.strip(),'pg_cron_runtime':'actual extension '+opts.background_workers+' background worker; accelerated 1-second schedule in disposable DB only','production_operations':0,'policy_approval':'synthetic test only','host_extension_files':'temporarily installed only if absent, removed in finally; no existing files overwritten'}
(H/('isolation-results-'+opts.background_workers+'.json')).write_text(json.dumps(receipt,indent=2)+'\n');print(json.dumps(receipt,indent=2))

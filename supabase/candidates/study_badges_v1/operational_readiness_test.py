#!/usr/bin/env python3
"""Targeted queue-starvation regression. Local disposable PG17 only; no full suite rerun."""
import argparse,json,pathlib,subprocess,uuid
p=argparse.ArgumentParser();p.add_argument('--port',type=int,default=55453);a=p.parse_args()
base=pathlib.Path(__file__).resolve().parent;pg='/opt/homebrew/opt/postgresql@17/bin/';db='badge_review_'+uuid.uuid4().hex
args=['-h','127.0.0.1','-p',str(a.port)]
def sql(text):
 r=subprocess.run([pg+'psql',*args,'-X','-d',db,'-v','ON_ERROR_STOP=1','-At'],input=text,text=True,capture_output=True,check=True)
 return r.stdout.strip().splitlines()[-1]if r.stdout.strip()else''
def check(name,condition):
 assert condition,name
 print('PASS '+name)
subprocess.run([pg+'createdb',*args,db],check=True)
try:
 sql((base/'fixture.sql').read_text());sql((base.parent/'notification_consumer_recovery/20261130113342_personal_notification_consumer.sql').read_text())
 source=(base/'20261201130901_badge_engine_candidate.sql').read_text()
 sql(source)
 fixed=source.split('create function badge_private.process_one',1)[1].split('-- Called only by a separately reviewed trusted executor',1)[0]
 fixed='create or replace function badge_private.process_one'+fixed
 old=fixed.replace("update badge_private.jobs set status='failed',last_error='ACCOUNT_BLOCKED'where user_id=p_user;",'null;')
 sql(old)
 blocked=[str(uuid.uuid4()),str(uuid.uuid4())];valid=str(uuid.uuid4())
 for n,u in enumerate(blocked+[valid]):
  sql(f"insert into auth.users values('{u}');select badge_private.enqueue('{u}','qa:{u}','2026-12-01','2026-12-01');update badge_private.jobs set next_attempt_at=now()-interval '{3-n} hours'where user_id='{u}';")
 for u in blocked:sql(f"insert into account_private.blocked values('{u}');")
 sql('update badge_private.policies set approved=true;update badge_private.control set enabled=true,policy_version=1;')
 sql('select badge_private.process_ready(2);');sql('select badge_private.process_ready(2);')
 check('R01 old blocked rows starve eligible job',sql(f"select status from badge_private.jobs where user_id='{valid}'")=='pending')
 sql(fixed);sql('select badge_private.process_ready(2);')
 check('R02 blocked jobs quarantined without attempt reset',sql("select count(*)from badge_private.jobs where status='failed'and last_error='ACCOUNT_BLOCKED'and attempts=0")=='2')
 sql('select badge_private.process_ready(2);')
 check('R03 eligible job progresses on next bounded batch',sql(f"select status from badge_private.jobs where user_id='{valid}'")=='complete')
 check('R04 no award or notification for blocked accounts',sql('select count(*)from badge_private.awards')=='0'and sql('select count(*)from badge_private.notification_outbox')=='0')
 check('R05 source events preserved',sql('select count(*)from badge_private.source_events')=='3')
 for u in blocked:sql(f"delete from account_private.blocked where id='{u}';select badge_private.enqueue('{u}','qa:reviewed-new:{u}','2026-12-01','2026-12-01');")
 sql('select badge_private.process_ready(2);')
 check('R06 restored account needs new event and processes safely',sql("select count(*)from badge_private.jobs where status='complete'")=='3')
finally:subprocess.run([pg+'dropdb',*args,db],check=True)

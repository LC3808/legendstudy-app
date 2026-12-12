"""Validate generated approval packet on a disposable localhost database only."""
from pathlib import Path
import subprocess,json,uuid,tempfile
P='/opt/homebrew/opt/postgresql@17/bin/';common=['-h','127.0.0.1','-p','55453'];db='badge_packet_'+uuid.uuid4().hex[:8];h=Path(__file__).resolve().parent;g=h.parent/'study_badges_v1';results=[]
def sql(s,fail=False):
 r=subprocess.run([P+'psql',*common,'-d',db,'-X','-At','-v','ON_ERROR_STOP=1'],input=s,text=True,capture_output=True)
 if fail:return r.returncode!=0
 assert r.returncode==0,r.stderr
 return r.stdout.strip().splitlines()[-1]if r.stdout.strip()else''
def ck(n,v):
 assert v,n
 results.append(n);print('PASS '+n,flush=True)
subprocess.run([P+'createdb',*common,db],check=True)
try:
 for f in[g/'fixture.sql',g.parent/'notification_consumer_recovery/20261130113342_personal_notification_consumer.sql',g/'20261201130901_badge_engine_candidate.sql',g/'notification-extension.sql']:sql(f.read_text())
 sql('create schema cron;create table cron.job(jobid bigint primary key,active boolean);insert into cron.job values(3,false);create table badge_private.executor_control(enabled boolean,job_id bigint);insert into badge_private.executor_control values(false,3);')
 sql(next(h.glob('*_candidate.sql')).read_text())
 u=str(uuid.uuid4());sid=str(uuid.uuid4());sql(f"insert into auth.users values('{u}');insert into study_sessions(id,user_id,started_at,ended_at,active_segments)values('{sid}','{u}','2026-11-01T00:00+09','2026-11-01T02:00+09','[[0,7200000]]');")
 # psql emits ROLLBACK last: use same SELECT without transaction statements for fixture.
 q=h.joinpath('preview.sql').read_text();q=q[q.index('with eligible'):q.rindex('rollback;')]
 x=json.loads(sql(q));
 with tempfile.TemporaryDirectory(prefix='badge-packet-test-')as tmp:
  t=Path(tmp);t.joinpath('preview.json').write_text(json.dumps({'rows':[{'evidence':x}]}))
  subprocess.run(['python3',str(h/'build_approval_packet.py'),'--preview',str(t/'preview.json'),'--private-dir',str(t),'--summary',str(t/'summary.json')],check=True,stdout=subprocess.DEVNULL)
  s=json.loads(t.joinpath('summary.json').read_text());packet=t.joinpath('approved-payout-candidate.sql').read_text();approval=f"set badge.owner_payout_approval='APPROVED:{s['manifest_sha256']}';\n"
  ck('Q01 no approval fails closed',sql(packet,True)and sql('select count(*)from badge_private.awards')=='0')
  sql(f"update study_sessions set include_in_study_total=false where id='{sid}';")
  ck('Q02 changed source stops before payout',sql(approval+packet,True)and sql('select count(*)from badge_private.awards')=='0')
  sql(f"update study_sessions set include_in_study_total=true where id='{sid}';")
  broken=packet.replace("(r->>'new_awards')::integer<>3", "(r->>'new_awards')::integer<>99")
  ck('Q08 result mismatch rolls back grants periods and gate',sql(approval+broken,True)and sql('select count(*)from badge_private.awards')=='0'and sql('select count(*)from badge_private.period_attainments')=='0'and sql('select enabled from badge_private.control')=='f')
  sql("create function public.packet_fail()returns trigger language plpgsql as $$begin raise exception 'TEST_OUTBOX_FAILURE';end$$;create trigger packet_fail before insert on user_notifications for each row execute function public.packet_fail();")
  ck('Q09 notification failure rolls back complete payout',sql(approval+packet,True)and sql('select count(*)from badge_private.awards')=='0'and sql('select count(*)from badge_private.celebrations')=='0')
  sql('drop trigger packet_fail on user_notifications;drop function public.packet_fail();')
  sql(approval+packet)
  ck('Q03 exact frozen payout and period counts',sql('select count(*)from badge_private.awards')=='3' and sql('select count(*)from badge_private.period_attainments')=='1')
  ck('Q04 one bundle and one notification',sql('select count(*)from badge_private.celebrations')=='1'and sql('select count(*)from user_notifications')=='1')
  ck('Q05 feed open but automatic delivery and executor OFF',sql('select enabled and not notifications_enabled from badge_private.control')=='t'and sql('select not enabled from badge_private.executor_control')=='t')
  ck('Q10 recipient can view awarded badges and grouped celebration',len([i for i in json.loads(sql(f"set request.jwt.claim.sub='{u}';set role authenticated;select public.my_badges();"))['items']if i['state']=='earned'])==3)
  ck('Q06 replay cannot pay or notify again',sql(approval+packet,True)and sql('select count(*)from user_notifications')=='1')
  ck('Q07 original study untouched',sql(f"select include_in_study_total and active_segments='[[0,7200000]]'::jsonb from study_sessions where id='{sid}'")=='t')
 h.joinpath('payout-packet-test-results.json').write_text(json.dumps({'passed':len(results),'tests':results,'production_changed':False},indent=2)+'\n')
finally:subprocess.run([P+'dropdb',*common,db],check=True)

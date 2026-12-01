"""Local-only synthetic database tests. Run against a NEW database, never production."""
import concurrent.futures, json, os, subprocess, time
from pathlib import Path
P=Path(__file__).resolve().parent
HOST=os.environ.get('PGHOST','/private/tmp/ack-token-pg/socket')
assert HOST.startswith('/private/tmp/'), 'Local socket required'
DB=os.environ.get('PGDATABASE','ack_token_contract')
PSQL=['/opt/homebrew/opt/postgresql@17/bin/psql','-h',HOST,'-p',os.environ.get('PGPORT','55442'),'-d',DB,'-v','ON_ERROR_STOP=1','-At']
def sql(s,ok=True):
 r=subprocess.run(PSQL+['-c',s],capture_output=True,text=True)
 if ok: assert r.returncode==0,r.stderr
 else: assert r.returncode!=0,'Expected denial/failure'
 return r.stdout.strip()
def file(f,ok=True):
 r=subprocess.run(PSQL+['-f',str(f)],capture_output=True,text=True)
 assert (r.returncode==0)==ok,r.stderr
 return r
file(P.parent/'baseline.fixture.sql')
# Original DB/Worker contract remains as captured; original terminal bug is known.
uid=lambda i:f'30000000-0000-0000-0000-{i:012d}'
def seed(i,state='ERASED'):
 u=uid(i);sql(f"insert into public.account_deletion_requests(id,state,requested_at,scheduled_deletion_at,phase,notification_pending) values('{u}','{state}',now(),now()+interval '14 days','DONE',true)");return u
def pending(u):return sql(f"select notification_pending from public.account_deletion_requests where id='{u}'")=='t'
def ack(e,token=None):sql(f"set role account_lifecycle_worker;select public.account_deletion_notification_ack_v2('{e['request_id']}','{token or e['claim_token']}')")
def claim():return json.loads(sql("set role account_lifecycle_worker;select public.account_deletion_notifications_v2() ").splitlines()[-1])
def due(u):sql(f"update account_private.notification_delivery_v2 set next_attempt_at=now()-interval '1 second' where request_id='{u}'")
def pass_(s): print(s+' PASS',flush=True)
u=seed(1)
sql(f"select public.account_deletion_notification_ack('{u}')",ok=False)
# Simulate DB-install prerequisite failure: original guard drift => atomic no install.
sql("create or replace function account_private.guard_request() returns trigger language plpgsql as $$begin return new;end$$")
file(P/'20261201042231_account_notification_token_recovery.sql',ok=False)
assert sql("select to_regclass('account_private.notification_gate_v2') is null")=='t'
# Restore exact fixture guard without recreating the schema.
baseline=(P.parent/'baseline.fixture.sql').read_text()
a=baseline.index('CREATE OR REPLACE FUNCTION account_private.guard_request()');b=baseline.index('create trigger',a)
sql(baseline[a:b])
# A late DDL failure rolls back created tables and function replacements as well.
installation=(P/'20261201042231_account_notification_token_recovery.sql').read_text()
sql(installation.replace('commit;', 'select 1/0;commit;'),ok=False)
assert sql("select to_regclass('account_private.notification_gate_v2') is null")=='t'
assert sql("select md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))")=='1ad4b8b75e09962770107b96c62871a8'
file(P/'20261201042231_account_notification_token_recovery.sql')
assert claim()==[]
for _ in range(10): assert sql("select public.account_deletion_notifications()")=='[]'
sql(f"select public.account_deletion_notification_ack('{u}')")
assert pending(u) and sql('select count(*) from account_private.notification_delivery_v2')=='0'
pass_('A16 oldDB-oldWorker baseline / failedDB atomic / newDB-oldWorker paused')
sql("select account_private.notification_control_v2(true,'test verified worker')")
e=claim()[0];assert e['request_id']==u
ack(e);assert not pending(u);pass_('A01 normal claim ACK')
n=sql('select count(*) from account_private.notification_audit_v2');ack(e);assert sql('select count(*) from account_private.notification_audit_v2')==n;pass_('A02 duplicate ACK')
u=seed(2,'DELETION_PENDING');e1=claim()[0]
ack(e1,'00000000-0000-0000-0000-000000000000');assert pending(u);pass_('A03 wrong token')
sql(f"update public.account_deletion_requests set state='ERASING' where id='{u}'")
ack(e1);assert pending(u);pass_('A04 E1 -> E2 -> old ACK')
e2=claim()[0];assert e1['claim_token']!=e2['claim_token'];ack(e1);sql(f"select public.account_deletion_notification_ack('{u}')");assert pending(u);pass_('A05 E1 -> E2 -> E2 claim -> E1 ACK')
ack(e2);assert not pending(u);pass_('A06 E2 ACK')
u=seed(3);e1=claim()[0];due(u);e2=claim()[0];ack(e1);assert pending(u);ack(e2);assert not pending(u);pass_('A07 previous retry token')
u=seed(4)
with concurrent.futures.ThreadPoolExecutor() as pool:
 a=pool.submit(sql,"begin;set local role account_lifecycle_worker;select public.account_deletion_notifications_v2();select pg_sleep(1);commit")
 time.sleep(.2); b=pool.submit(claim)
 first=a.result();second=b.result()
 assert second==[]
 e=json.loads(next(x for x in first.splitlines() if x.startswith('[')))[0]
ack(e);pass_('A08 concurrent claims')
u=seed(5);e=claim()[0]
# Sink succeeds but DB ACK transaction fails. Pending and journal remain retryable.
sql(f"begin;select public.account_deletion_notification_ack_v2('{u}','{e['claim_token']}');select 1/0;commit",ok=False)
assert pending(u);due(u);new=claim()[0];ack(e);assert pending(u);ack(new);assert not pending(u);pass_('A09 sink success then failed ACK transaction')
u=seed(6);e=claim()[0];assert claim()==[];due(u);new=claim()[0];assert new['claim_token']!=e['claim_token'];pass_('A10 crashed worker retries later')
for i in range(3,9):due(u);new=claim()[0]
assert claim()==[] and pending(u)
assert sql(f"select account_private.notification_retry_v2('{u}','{new['claim_token']}','too early final attempt')")=='f'
due(u);assert claim()==[] and pending(u);pass_('A11 exhausted eight remains pending; early reset denied')
old_count=int(sql(f"select count(*) from account_private.notification_audit_v2 where request_id='{u}'"))
token=new['claim_token']
# Owner only, expected token CAS. Two operators cannot reset the same cycle twice.
with concurrent.futures.ThreadPoolExecutor() as pool:
 results=list(pool.map(lambda _:sql(f"select account_private.notification_retry_v2('{u}','{token}','verified sink failure fixed')"),range(2)))
assert sorted(results)==['f','t'];assert pending(u);new=claim()[0];assert new['claim_token']!=token
ack(e);assert pending(u);ack(new);pass_('A12 owner individual retry / duplicate CAS')
assert int(sql(f"select count(*) from account_private.notification_audit_v2 where request_id='{u}'"))==old_count+3
assert sql(f"select count(*) from account_private.notification_audit_v2 where request_id='{u}' and action='claim' and cycle=1")=='8';pass_('A13 attempt and retry history preserved')
for change in ["state='ERASING'","phase='PERSONAL'","notification_pending=true","scheduled_deletion_at=now()","requested_at=now()","subject_id=gen_random_uuid()","notification_pending=false,state='ERASING'"]:
 sql(f"update public.account_deletion_requests set {change} where id='{uid(1)}'",ok=False)
pass_('A14 terminal changes denied')
for role in ['anon','authenticated','service_role','account_lifecycle_worker']:
 sql(f"set role {role};select account_private.notification_retry_v2('{u}','{token}','attempt unauthorized')",ok=False)
 sql(f"set role {role};select account_private.notification_control_v2(true,'attempt unauthorized')",ok=False)
 sql(f"set role {role};select * from account_private.notification_audit_v2",ok=False)
for role in ['anon','authenticated']:
 sql(f"set role {role};select public.account_deletion_notifications_v2()",ok=False)
pass_('A15 client/worker cannot control or retry/read audit')
u=seed(7);e=claim()[0]
# Independent B installation & rollback cannot alter A; A pause cannot alter B.
sql("create function auth.uid() returns uuid language sql stable as $$select null::uuid$$;create function account_private.allowed(u uuid) returns boolean language sql stable as $$select true$$")
bdir=P.parent.parent/'notification_consumer_recovery'
file(bdir/'20261130113342_personal_notification_consumer.sql')
bhash=sql("select md5(pg_get_functiondef('public.user_notifications_list(integer,integer,boolean)'::regprocedure))")
audit_before=int(sql('select count(*) from account_private.notification_audit_v2'))
file(P/'rollback.sql');ack(e);assert pending(u) and claim()==[]
for _ in range(10):assert sql('select public.account_deletion_notifications()')=='[]'
assert sql("select md5(pg_get_functiondef('public.user_notifications_list(integer,integer,boolean)'::regprocedure))")==bhash
assert int(sql('select count(*) from account_private.notification_audit_v2'))==audit_before+1
file(bdir/'rollback.review.sql');assert pending(u);pass_('A17 independent safe DB/Worker rollback; histories retained')
attempts=sql(f"select attempts from account_private.notification_delivery_v2 where request_id='{u}'")
# Reapply must reject ACL drift, leaving delivery paused.
sql('grant execute on function account_private.notification_retry_v2(uuid,uuid,text) to authenticated')
file(P/'reapply.sql',ok=False)
assert sql('select enabled from account_private.notification_gate_v2')=='f'
sql('revoke execute on function account_private.notification_retry_v2(uuid,uuid,text) from authenticated')
sql('alter table account_private.notification_delivery_v2 add column unexpected integer')
file(P/'reapply.sql',ok=False)
assert sql('select enabled from account_private.notification_gate_v2')=='f'
sql('alter table account_private.notification_delivery_v2 drop column unexpected')
file(P/'reapply.sql');ack(e);assert pending(u)
assert sql(f"select attempts from account_private.notification_delivery_v2 where request_id='{u}'")==attempts
due(u);new=claim()[0];ack(new);assert not pending(u)
assert sql(f"select notification_pending from public.account_deletion_requests where id='{uid(1)}'")=='f'
pass_('A18 reapply without recreate/reset; old in-flight token rejected')
print('A01-A18 SQL portions PASS; A16 Worker transport matrix in token_worker_test.ts')

# Missing control row fails closed, never enabling implicit transport.
sql("begin;delete from account_private.notification_gate_v2;do $$begin if public.account_deletion_notifications_v2()<>'[]'::jsonb then raise exception 'FAIL_OPEN';end if;end$$;rollback")
print('CONTROL_FAIL_CLOSED PASS')

import subprocess,concurrent.futures,time,os
from pathlib import Path
root=Path(__file__).resolve().parents[3]
# Explicit local-only fixture endpoint; never accept an operational database URL.
assert os.environ.get('PGHOST','/private/tmp/activation-p0-pg/socket').startswith('/private/tmp/')
psql=['/opt/homebrew/opt/postgresql@17/bin/psql','-h',os.environ.get('PGHOST','/private/tmp/activation-p0-pg/socket'),'-p',os.environ.get('PGPORT','55441'),'-d',os.environ.get('PGDATABASE','ack_a'),'-v','ON_ERROR_STOP=1','-At']
def sql(s): return subprocess.check_output(psql+['-c',s],text=True).strip()
sql("insert into public.account_deletion_requests(id,state,requested_at,scheduled_deletion_at,phase,notification_pending) values('10000000-0000-0000-0000-000000000004','DELETION_PENDING',now(),now()+interval '14 days','PERSONAL',true)")
with concurrent.futures.ThreadPoolExecutor() as ex:
 a=ex.submit(sql,"begin;set local role service_role;select jsonb_array_length(public.account_deletion_notifications());select pg_sleep(1);commit;")
 time.sleep(.2)
 b=ex.submit(sql,"set role account_lifecycle_worker;select jsonb_array_length(public.account_deletion_notifications());")
 aa,bb=a.result(),b.result()
 assert '\n1\n' in '\n'+aa+'\n' and bb.endswith('0'),(aa,bb)
print('CONCURRENT_CLAIM_SINGLE_DELIVERY_PASS')
sql("select public.account_deletion_notification_ack('10000000-0000-0000-0000-000000000004')")
sql("create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;create function account_private.allowed(u uuid) returns boolean language sql stable as $$select exists(select 1 from auth.users where id=u)$$;")
get_a="select md5(string_agg(pg_get_functiondef(oid),'|' order by oid)) from pg_proc where oid in ('account_private.guard_request()'::regprocedure,'public.account_deletion_notifications(integer)'::regprocedure,'public.account_deletion_notification_ack(uuid)'::regprocedure)"
before=sql(get_a)
b=root/'supabase/candidates/notification_consumer_recovery'
a=root/'supabase/candidates/account_notification_ack_recovery'
subprocess.run(psql+['-f',str(b/'20261130113342_personal_notification_consumer.sql')],check=True,stdout=subprocess.DEVNULL)
assert sql(get_a)==before
get_b="select md5(string_agg(pg_get_functiondef(oid),'|' order by oid)) from pg_proc where proname in ('user_notifications_list','user_notifications_unread_count','user_notification_mark_read','user_notifications_mark_all_read')"
before_b=sql(get_b)
subprocess.run(psql+['-f',str(a/'rollback.sql')],check=True,stdout=subprocess.DEVNULL)
assert sql(get_b)==before_b
assert sql('select count(*) from public.account_deletion_requests')=='4'
assert sql('select count(*) from account_private.notification_delivery')=='4'
assert sql('select count(*) from public.account_deletion_requests where notification_pending')=='0'
a_rolled=sql(get_a)
subprocess.run(psql+['-f',str(b/'rollback.review.sql')],check=True,stdout=subprocess.DEVNULL)
assert sql(get_a)==a_rolled
assert sql("select has_function_privilege('authenticated','public.user_notifications_list(integer,integer,boolean)','EXECUTE')")=='f'
print('A_B_INDEPENDENT_INSTALL_ROLLBACK_PRESERVATION_PASS')

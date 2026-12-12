"""Synthetic PostgreSQL 17 on loopback: no production credentials accepted."""
import json,subprocess,uuid,concurrent.futures
from pathlib import Path
P=['psql','-X','-h','127.0.0.1','-p','55447','-U','postgres','-v','ON_ERROR_STOP=1','-Atq']
A='00000000-0000-4000-8000-000000000001';B=A[:-1]+'2';ADMIN=A[:-1]+'3';count=0
def sql(q,actor=A,role='authenticated',ok=True):
 r=subprocess.run(P+['-c',f"set test.uid='{actor or ''}';set role {role};"+q],text=True,capture_output=True)
 if ok and r.returncode:raise AssertionError(r.stderr)
 if not ok and not r.returncode:raise AssertionError('unexpected success: '+q)
 return r.stdout.strip() if ok else r.stderr
def call(action,data={},actor=A,ok=True):
 if action=='moderate' and data.get('decision')=='approve' and 'expected_updated_at' not in data and ok:
  data={**data,'expected_updated_at':call('detail',{'id':data['id']},actor)['updated_at']}
 s=json.dumps(data,ensure_ascii=False).replace("'","''")
 out=sql(f"select public.meal_community('{action}','{s}'::jsonb)",actor,ok=ok)
 return json.loads(out) if ok else out
def check(value,label):
 global count
 assert value,label
 count+=1;print('PASS',label)
def image(actor=A,ready=True):
 i=str(uuid.uuid4());sql(f"select public.meal_media_register('{actor}','{i}',1000)",role='service_role')
 if ready:sql(f"select public.meal_media_ready('{actor}','{i}')",role='service_role')
 return i
def post(actor=A,images=None,body='맛있어요'):
 return call('create',{'id':str(uuid.uuid4()),'images':images or [image(actor)],'body':body},actor)

sql('update meal_private.policy set enabled=true',role='postgres')
# Muselry 54e20f0: user_blocks ownership/no-self/cascade, report-self regression,
# user_activity_likes_test filter-before-page scenarios. Bilateral/race tests are new.
for u in (A,B,ADMIN):call('accept',actor=u)
posts={}
for u in (A,B,ADMIN):
 posts[u]=post(u);call('moderate',{'id':posts[u]['id'],'decision':'approve'},ADMIN)
neutral=posts[ADMIN]['id']
comments={}
for u in (A,B):
 comments[u]=str(uuid.uuid4());call('comment',{'id':neutral,'request_id':comments[u],'body':'댓글'},u)
check('SELF_REPORT_DENIED' in call('report',{'id':posts[A]['id'],'reason':'other'},A,False),'ported self-report post denied')
check('SELF_REPORT_DENIED' in call('report_comment',{'id':comments[A],'reason':'other'},A,False),'self-report comment denied')
check('check constraint' in call('block',{'id':A,'value':True},A,False),'ported self block constraint')
check('foreign key' in call('block',{'id':str(uuid.uuid4()),'value':True},A,False),'unknown block target denied')
with concurrent.futures.ThreadPoolExecutor(8) as pool:list(pool.map(lambda _:call('block',{'id':B,'value':True},A),range(16)))
check(len(call('blocks',actor=A))==1,'16 concurrent blocks idempotent')
check(call('blocks',actor=B)==[],'ported own-only block list')
check(set(call('blocks',actor=A)[0])=={'id','nickname'},'profile privacy regression minimal block DTO')
for viewer,target in ((A,B),(B,A)):
 pid=posts[target]['id'];iid=posts[target]['images'][0]['id']
 check(all(x['author_id']!=target for x in call('feed',actor=viewer)),'bilateral feed excludes '+viewer[-1])
 check('NOT_FOUND' in call('detail',{'id':pid},viewer,False),'bilateral direct detail denied '+viewer[-1])
 check('NOT_FOUND' in call('comments',{'id':pid},viewer,False),'bilateral parent comments denied '+viewer[-1])
 check('NOT_FOUND' in call('image',{'id':iid},viewer,False),'bilateral image gateway denied '+viewer[-1])
 check('NOT_FOUND' in call('comment',{'id':pid,'request_id':str(uuid.uuid4()),'body':'bypass'},viewer,False),'bilateral comment insertion denied '+viewer[-1])
 check('NOT_FOUND' in call('like',{'id':pid,'value':True},viewer,False),'bilateral post like denied '+viewer[-1])
 check('NOT_FOUND' in call('comment_like',{'id':comments[target],'value':True},viewer,False),'bilateral comment like denied '+viewer[-1])
 rows=call('comments',{'id':neutral},viewer)
 check(len(rows)==1 and rows[0]['author_id']==viewer,'neutral parent comments filtered '+viewer[-1])
 check(call('detail',{'id':neutral},viewer)['comments']==len(rows),'filtered comment count '+viewer[-1])
 check(all(x['author_id']!=target for x in call('feed',{'sort':'popular','limit':1},viewer)),'ported filter before ordered paging '+viewer[-1])
check(len(call('feed',actor=None))==3,'public guest contract unchanged; block is authenticated relation')
call('block',{'id':A,'value':True},B)
call('block',{'id':B,'value':False},A)
check('NOT_FOUND' in call('detail',{'id':posts[B]['id']},A,False),'one-way unblock cannot remove reverse relation')
check(len(call('blocks',actor=B))==1,'cannot remove another users block')
call('block',{'id':A,'value':False},B)
check(len(call('feed',actor=A))==3,'unblock restores feed')
check(len(call('comments',{'id':neutral},A))==2,'unblock restores comments')
for table in ('user_blocks','meal_posts','meal_comments','meal_post_likes','meal_comment_likes'):
 check('permission denied' in sql('select * from public.'+table,ok=False),'direct RLS/RPC bypass denied '+table)
check('permission denied' in sql("select meal_private.blocked(null,null)",ok=False),'private relation helper not public oracle')
# Hold the block transaction, start the interaction while it is in flight.
process=subprocess.Popen(P+['-c',f"begin;select pg_advisory_xact_lock(5513,1);insert into public.user_blocks values('{A}','{B}',now());select 'LOCKED';select pg_sleep(0.7);commit;"],stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
while True:
 line=process.stdout.readline()
 if 'LOCKED' in line:break
 if not line:raise AssertionError(process.stderr.read())
check('NOT_FOUND' in call('like',{'id':posts[A]['id'],'value':True},B,False),'in-flight block serializes before later like visibility')
assert process.wait()==0
check(sql(f"select count(*) from public.meal_post_likes where post_id='{posts[A]['id']}'",role='postgres')=='0','blocked racing write leaves no like')
# A malicious author cannot prevent privileged review by blocking an operator.
call('block',{'id':ADMIN,'value':True},A)
check('NOT_FOUND' in call('detail',{'id':posts[A]['id']},ADMIN,False),'operator normal feed respects block')
check(call('detail',{'id':posts[A]['id'],'moderation':True},ADMIN)['id']==posts[A]['id'],'explicit operator review survives author block')
check(call('image',{'id':posts[A]['images'][0]['id'],'moderation':True},ADMIN)['path'],'explicit operator image review survives author block')
check('OPERATOR_REQUIRED' in call('detail',{'id':posts[A]['id'],'moderation':True},B,False),'ordinary user cannot forge moderation bypass')
check('NOT_FOUND' in call('like',{'id':posts[A]['id'],'value':True,'moderation':True},ADMIN,False),'moderation read exception does not grant social writes')
# Erasure removes both directions and private blocks; media paths remain only in cleanup.
call('block',{'id':A,'value':True},B)
sql(f"delete from public.profiles where id='{A}';delete from auth.users where id='{A}'",role='postgres')
check(call('blocks',actor=B)==[],'ported deleted user block cascade')
check(sql(f"select count(*) from public.user_blocks where blocker_user_id='{A}' or blocked_user_id='{A}'",role='postgres')=='0','erasure clears both directions')
check(sql(f"select count(*) from meal_private.cleanup where path like '{A}/%'",role='postgres')=='2','erasure queues both photo variants')
print(f'{count} block/reuse checks passed')

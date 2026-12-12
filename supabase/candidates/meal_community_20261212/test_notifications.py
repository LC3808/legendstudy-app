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
 if action=='moderate' and data.get('decision')=='restore' and 'expected_updated_at' not in data and ok:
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

def prefs(actor=A,values=None):
 data='null' if values is None else "'%s'::jsonb"%json.dumps(values)
 return json.loads(sql('select public.meal_notification_settings('+data+')',actor))
def inbox(actor=A):return json.loads(sql('select public.user_notifications_list()',actor))
def unread(actor=A):return int(sql('select public.user_notifications_unread_count()',actor))
def kinds(actor=A,kind=None):return [x for x in inbox(actor)['items'] if kind is None or x['type']==kind]
def comment(pid,actor,body='검수고유본문XYZ'):
 cid=str(uuid.uuid4());call('comment',{'id':pid,'request_id':cid,'body':body},actor);return cid
check('COMMUNITY_PAUSED' in call('feed',ok=False),'server gate defaults OFF')
sql('update meal_private.policy set enabled=true',role='postgres')
for u in (A,B,ADMIN):call('accept',actor=u)
check(prefs(B)=={'enabled':True,'comments':True,'likes':True,'school':False},'default comment/like ON school opt-in OFF')
check(prefs(A,{'claim_school_prompt':True})['show_school_prompt'],'school welcome first account claim')
check(not prefs(A,{'claim_school_prompt':True})['show_school_prompt'],'school welcome repeat/device claim suppressed')
check(prefs(A)=={'enabled':True,'comments':True,'likes':True,'school':False},'welcome leaves notification preferences unchanged')
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
 claims=list(pool.map(lambda _:prefs(B,{'claim_school_prompt':True})['show_school_prompt'],range(2)))
check(sum(claims)==1,'concurrent account welcome only once')
check(prefs(ADMIN,{'claim_school_prompt':True})['show_school_prompt'],'different account independent welcome')
check(not prefs(A,{'claim_school_prompt':False}) .get('show_school_prompt',False) and not prefs(A,{'claim_school_prompt':True})['show_school_prompt'],'false cannot reset seen marker')
p=post(A);pid=p['id']
c0=comment(pid,B)
check(kinds(A)==[],'notification rollout gate defaults OFF')
sql('update meal_private.policy set notifications_enabled=true',role='postgres')
check(kinds(A)==[],'activation does not backfill old activity')
comment(pid,A)
check(kinds(A)==[],'self comment suppressed')
c1=comment(pid,B)
check(len(kinds(A,'meal_comment'))==1 and unread(A)==1,'comment enters canonical inbox and unread count')
row=kinds(A)[0]
check(row['target_type']=='meal_post' and row['target_id']==pid,'typed post navigation reference')
check('학생' not in row['body'] and '검수고유본문XYZ' not in row['body'],'notification avoids copying UGC or identity')
call('comment',{'id':pid,'request_id':c1,'body':'검수고유본문XYZ'},B)
check(len(kinds(A))==1,'idempotent comment retry emits once')
check(sql("select public.user_notification_mark_read('%s')"%row['id'],B)=='f','foreign read mutation denied')
check(sql("select public.user_notification_mark_read('%s')"%row['id'],A)=='t','canonical mark read reused')
check(unread(A)==0,'read count consistent')
prefs(A,{'comments':False});comment(pid,B)
check(kinds(A)==[],'comment settings respected during create and read')
prefs(A,{'comments':True})
check(len(kinds(A))==1,'enabling does not backfill suppressed comments')
call('like',{'id':pid,'value':True},A)
check(kinds(A,'meal_like')==[],'self post like suppressed')
with concurrent.futures.ThreadPoolExecutor(8) as pool:list(pool.map(lambda _:call('like',{'id':pid,'value':True},B),range(16)))
check(len(kinds(A,'meal_like'))==1,'16 concurrent like retries produce one notification')
like=kinds(A,'meal_like')[0];sql("select public.user_notification_mark_read('%s')"%like['id'])
call('like',{'id':pid,'value':True},ADMIN)
check(len(kinds(A,'meal_like'))==1 and kinds(A,'meal_like')[0]['is_read'],'likes grouped daily without unread reset')
call('block',{'id':B,'value':True},A)
check(kinds(A,'meal_comment')==[] and len(kinds(A,'meal_like'))==1,'blocked commenter hidden while other like actor remains')
call('block',{'id':ADMIN,'value':True},A)
check(kinds(A)==[] and unread(A)==0,'all blocked actors excluded from list and unread')
call('block',{'id':B,'value':False},A);call('block',{'id':ADMIN,'value':False},A)
call('block',{'id':A,'value':True},B)
check(kinds(A,'meal_comment')==[],'reverse block excludes notifications')
call('block',{'id':A,'value':False},B)
call('like',{'id':pid,'value':False},B);call('like',{'id':pid,'value':False},ADMIN)
check(kinds(A,'meal_like')==[],'unlike removes eligible like events')
call('like',{'id':pid,'value':True},B)
check(kinds(A,'meal_like')[0]['id']==like['id'] and kinds(A,'meal_like')[0]['is_read'],'unlike relike does not reset same-day notification')
call('comment_like',{'id':c1,'value':True},A)
check(len(kinds(B,'meal_like'))==1,'comment author receives grouped comment like')
prefs(A,{'enabled':False});call('like',{'id':pid,'value':True},ADMIN)
check(kinds(A)==[],'global meal preference suppresses all meal kinds')
sql(f"insert into public.user_notifications(user_id,type,title,body,dedupe_key) values('{A}','service_notice','기존 소식','기존 알림','fixture:existing')",role='postgres')
check(len(kinds(A))==1 and kinds(A)[0]['type']=='service_notice','existing unrelated notification and setting unaffected')
prefs(A,{'enabled':True,'likes':False})
check(kinds(A,'meal_like')==[],'individual like preference')
check('INVALID_SETTINGS' in sql("select public.meal_notification_settings('{\"user_id\":\"other\"}')",ok=False),'cannot set another users preferences')
check('permission denied' in sql('select * from meal_private.notification_settings',ok=False),'private preference RLS denied')
check('permission denied' in sql('select * from meal_private.notification_events',ok=False),'private event access denied')
# Opt-in recipients only, current school checked at read time too.
prefs(B,{'school':True});p2=post(A)
check(len(kinds(B,'meal_school'))==1 and kinds(A,'meal_school')==[],'school publication notifies opt-in other user only')
call('edit',{'id':p2['id'],'body':'수정'},A)
check(len(kinds(B,'meal_school'))==1,'edit does not resend school notification')
call('moderate',{'id':p2['id'],'decision':'hide'},ADMIN)
call('edit',{'id':p2['id'],'body':'숨김 수정'},A)
check(kinds(B,'meal_school')==[],'hidden edit cannot reveal school notification')
call('moderate',{'id':p2['id'],'decision':'restore'},ADMIN)
check(len(kinds(B,'meal_school'))==1,'restore does not duplicate school publication')
check(sql(f"select dedupe_key from public.user_notifications where user_id='{B}' and target_id='{p2['id']}' and type='meal_school'",role='postgres')=='meal_school:'+p2['id'],'school dedupe independent of date')
sql(f"update public.profiles set neis_school_code='100002' where id='{B}'",role='postgres')
check(kinds(B,'meal_school')==[],'school change hides mismatched school notice')
sql(f"update public.profiles set neis_school_code='100001' where id='{B}'",role='postgres')
prefs(B,{'school':False});check(kinds(B,'meal_school')==[],'school opt-out respected')
call('moderate',{'id':pid,'decision':'hide'},ADMIN)
check(kinds(A,'meal_comment')==[] and kinds(B,'meal_like')==[],'hidden post suppresses child notifications')
call('moderate',{'id':pid,'decision':'restore'},ADMIN)
call('delete_comment',{'id':c1},B)
check(kinds(A,'meal_comment')==[] and kinds(B,'meal_like')==[],'deleted comment suppresses notification and likes')
sql(f"insert into public.account_deletion_requests values('{B}','DELETION_PENDING')",role='postgres')
check('ACCOUNT_UNAVAILABLE' in sql('select public.user_notifications_list()',B,ok=False),'pending account cannot read inbox')
sql('delete from public.account_deletion_requests',role='postgres')
call('delete',{'id':pid},A)
check(sql(f"select count(*) from public.user_notifications where target_type='meal_post' and target_id='{pid}'",role='postgres')=='0','post deletion physically cleans canonical inbox targets')
sql(f"delete from public.profiles where id='{B}';delete from auth.users where id='{B}'",role='postgres')
check(sql(f"select count(*) from meal_private.notification_settings where user_id='{B}'",role='postgres')=='0','account erasure cascades preferences')
check(sql(f"select count(*) from meal_private.notification_events where actor_id='{B}'",role='postgres')=='0','account erasure cascades private event identities')
check(sql(f"select count(*) from public.user_notifications where user_id='{B}'",role='postgres')=='0','existing inbox FK erases recipient rows')
sql('update meal_private.policy set notifications_enabled=false',role='postgres')
check(all(x['type']=='service_notice' for x in kinds(A)),'notification kill switch preserves unrelated inbox')
print(f'{count} notification checks passed')

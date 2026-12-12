"""Creates only synthetic meal_review DB on fixed loopback port."""
from pathlib import Path
import subprocess,json,uuid,shutil
repo=Path(__file__).resolve().parents[2]
base=['psql','-X','-h','127.0.0.1','-p','55447','-U','postgres','-v','ON_ERROR_STOP=1','-Atq']
exists=subprocess.check_output(base+['-c',"select 1 from pg_database where datname='meal_review'"],text=True).strip()
if exists:raise SystemExit('meal_review already exists; preserving review data')
subprocess.run(base+['-c','create database meal_review'],check=True)
P=base+['-d','meal_review']
fixture=(repo/'supabase/candidates/meal_community_20261212/fixture.sql').read_text().replace('create role anon;create role authenticated;create role service_role;','')
subprocess.run(P,input=fixture,text=True,check=True,stdout=subprocess.DEVNULL)
subprocess.run(P+['-f',str(repo/'supabase/candidates/meal_community_20261212/apply.sql')],check=True,stdout=subprocess.DEVNULL)
for file in ['supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql', 'supabase/candidates/study_badges_v1/notification-extension.sql', 'supabase/candidates/meal_community_20261212/notifications.sql']:
 subprocess.run(P+['-f',str(repo/file)],check=True,stdout=subprocess.DEVNULL)
subprocess.run(P+['-c','update meal_private.policy set enabled=true, notifications_enabled=true'],check=True)
A='00000000-0000-4000-8000-000000000001';B=A[:-1]+'2';ADMIN=A[:-1]+'3'
def sql(q,actor=A,role='authenticated'):
 return subprocess.check_output(P+['-c',f"set test.uid='{actor}';set role {role};"+q],text=True).strip()
def rpc(action,data={},actor=A):return json.loads(sql("select public.meal_community('%s','%s')"%(action,json.dumps(data).replace("'","''")),actor))
for u in [A,B,ADMIN]:rpc('accept',actor=u)
root=Path('/private/tmp/legendstudy-meal-review-media');root.mkdir(exist_ok=True)
for idx,u in enumerate([B,A,B]):
 image=str(uuid.uuid4());post=str(uuid.uuid4());folder=root/u;folder.mkdir(exist_ok=True)
 for size in ['detail','feed']:shutil.copy(repo/'test/fixtures/meal_community/tray.png',folder/f'{image}-{size}.png')
 sql(f"select public.meal_media_register('{u}','{image}',1000);select public.meal_media_ready('{u}','{image}')",role='service_role')
 rpc('create',{'id':post,'images':[image],'body':['오늘 달걀말이가 정말 맛있었어요!','내일 급식도 기대돼요.','따뜻한 점심, 잘 먹었습니다.'][idx]},u)
 if idx<2:
  rpc('moderate',{'id':post,'decision':'approve','expected_updated_at':rpc('detail',{'id':post},ADMIN)['updated_at']},ADMIN)
  rpc('comment',{'id':post,'request_id':str(uuid.uuid4()),'body':'든든한 한 끼네요!'},A)
  rpc('like',{'id':post,'value':True},A)
print('Synthetic review database ready; 3 posts, 2 public, 1 pending.')

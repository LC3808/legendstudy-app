"""Disposable local PostgreSQL only; candidate install/stop/reapply and preservation."""
import json,os,subprocess,tempfile,uuid
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/app90_registry_20261206';PG=Path('/opt/homebrew/opt/postgresql@17/bin')
def main():
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')};env['LC_ALL']='C';checks=[]
 with tempfile.TemporaryDirectory(prefix='app90-registry-') as td:
  d=Path(td);sock=d/'s';sock.mkdir();db=d/'db'
  def run(args,**kw):return subprocess.run(list(map(str,args)),capture_output=True,text=True,env=env,timeout=90,**kw)
  for cmd in [[PG/'initdb','-D',db,'-U','postgres','--auth=trust','--encoding=UTF8'],[PG/'pg_ctl','-D',db,'-l',d/'log','-o',f"-k {sock} -c listen_addresses=''",'-w','start']]:
   p=run(cmd);assert not p.returncode,p.stderr
  def sql(s,error=None):
   p=run([PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'],input=s)
   if error:assert p.returncode and error in p.stderr,p.stderr;return
   assert not p.returncode,p.stderr;return p.stdout.strip()
  def ok(n,c=True):assert c,n;checks.append(n);print('PASS',n)
  def fingerprint():return sql("select md5(string_agg(p::text,'|' order by p::text)) from (select pg_get_functiondef(oid) p from pg_proc where pronamespace='public'::regnamespace union all select row_to_json(t)::text from pg_policies t union all select row_to_json(t)::text from information_schema.role_table_grants t where table_schema='public') t;")
  try:
   sql("create role anon;create role authenticated;create role service_role bypassrls;create schema auth;create table auth.users(id uuid primary key);create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;")
   sql((R/'supabase/migrations/20260912000100_initial_content_schema.sql').read_text())
   masters=json.loads((O/'preflight_snapshot.json').read_text())['subjects']
   for s in masters:sql("insert into subjects(id,code,name,taxonomy_version,is_active) values('%s','%s','%s','%s',true);"%(s['id'],s['code'],s['name'],s['taxonomy_version']))
   uid=str(uuid.uuid4());sid=str(uuid.uuid4());cid=str(uuid.uuid4())
   sql(f"insert into auth.users values('{uid}');insert into source_posts(id,source,external_post_id,url,title) values('{sid}','synthetic','preserved','https://example.invalid/old','preserved');insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active) values('{cid}','{sid}','preserved','preserved','exam','preserved','https://example.invalid/old',true);insert into exams(content_item_id,year,exam_month,grade_level,exam_type) values('{cid}',2025,3,1,'national_mock');insert into bookmarks(user_id,content_item_id) values('{uid}','{cid}');")
   saved=sql('select row_to_json(b) from bookmarks b;');fp=fingerprint()
   sql((O/'00_preflight.sql').read_text());sql((O/'01_install_inactive.sql').read_text());ok('install 4 exams / 96 identities / 110 inactive rows')
   sql((O/'02_validate.sql').read_text());ok('typed payload equality and inactive flags')
   ok('RLS policies, function definitions, grants unchanged',fp==fingerprint())
   ok('existing user bookmark unchanged',saved==sql('select row_to_json(b) from bookmarks b;'))
   ok('existing exam remains active',sql(f"select is_active from content_items where id='{cid}';")=='t')
   ok('anon sees no new content',sql(f"set role anon;select count(*) from content_items where id<>'{cid}';")=='0')
   ok('authenticated sees no new subjects',sql('set role authenticated;select count(*) from exam_subjects;')=='0')
   sql('set role authenticated;insert into exams(content_item_id) values(gen_random_uuid());','permission denied');ok('user cannot create exams')
   snapshot=sql("select md5(string_agg(t::text,'|' order by t::text)) from exam_subjects t;")
   sql((O/'01_install_inactive.sql').read_text());ok('idempotent reapply unchanged',snapshot==sql("select md5(string_agg(t::text,'|' order by t::text)) from exam_subjects t;"))
   sql((O/'03_disable.sql').read_text());sql((O/'01_install_inactive.sql').read_text());sql((O/'02_validate.sql').read_text());ok('non-destructive stop and preserved-ID reapply')
   # An existing canonical ID must not silently change meaning between review and install.
   used=json.loads((O/'registry_payload.json').read_text())['exam_subjects'];master_id=next(r['subject_id'] for r in used if r['subject_id']);original=next(m for m in masters if m['id']==master_id)
   sql(f"update subjects set name='unexpected taxonomy' where id='{master_id}';")
   sql((O/'01_install_inactive.sql').read_text(),'APP90_SUBJECT_MASTER_CHANGED');ok('changed master identity fails closed')
   sql("update subjects set name='%s' where id='%s';"%(original['name'].replace("'","''"),master_id))
   sql(f"update subjects set is_active=false where id='{master_id}';")
   sql((O/'01_install_inactive.sql').read_text(),'APP90_SUBJECT_MASTER_CHANGED');ok('disabled master fails closed')
   sql(f"update subjects set is_active=true where id='{master_id}';")
   # Another ingester need not use this package's advisory lock. Its write lock must block our check.
   holder=subprocess.Popen(list(map(str,[PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'])),stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,env=env)
   try:
    holder.stdin.write("begin;lock table exams in row exclusive mode;select 'LOCKED';select pg_sleep(5);rollback;\n");holder.stdin.flush();assert holder.stdout.readline().strip()=='LOCKED'
    sql((O/'01_install_inactive.sql').read_text().replace("lock_timeout='5s'","lock_timeout='100ms'"),'lock timeout');ok('concurrent non-advisory exam writer blocked before duplicate check')
   finally:
    holder.communicate(timeout=10)
   data=json.loads((O/'registry_payload.json').read_text());target=data['content_items'][0]['id']
   sql(f"update content_items set title='conflict' where id='{target}';")
   sql((O/'01_install_inactive.sql').read_text(),'APP90_EXISTING_ROW_CHANGED');ok('modified candidate row fails closed')
   title=data['content_items'][0]['title'];sql(f"update content_items set title='{title}' where id='{target}';")
   sql(f"update exams set year=2026,exam_month=10,grade_level=1,exam_type='national_mock' where content_item_id='{cid}';")
   sql((O/'01_install_inactive.sql').read_text(),'APP90_EXISTING_EXAM_COLLISION');ok('same exam different ID collision fails closed')
   ok('no invented subject master',sql('select count(*) from subjects;')==str(len(masters)))
   ok('missing taxonomy retained unmapped',sql("select count(*) from exam_subjects where mapping_status='unmapped';")=='36')
   ok('CSAT academic and execution years separate',sql("select academic_year||'/'||year from exams where exam_type='csat';")=='2027/2026')
   ok('source and subject identities unique',sql('select count(distinct (content_item_id,source_subject_key)) from exam_subjects;')=='96')
   (O/'isolated_validation.json').write_text(json.dumps({'environment':'disposable PostgreSQL17, no remote DB calls','status':'PASS','checks':checks,'not_tested':['production installation','public activation','answer-key readiness','device flow for absent exams']},ensure_ascii=False,indent=2)+'\n')
  finally:run([PG/'pg_ctl','-D',db,'-m','immediate','-w','stop'])
 print(len(checks),'PASS')
if __name__=='__main__':main()

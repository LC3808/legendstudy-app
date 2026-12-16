"""Own disposable PostgreSQL cluster only; no production connection accepted."""
import subprocess,tempfile,pathlib,socket,os,json
BIN='/opt/homebrew/opt/postgresql@17/bin/'
ROOT=pathlib.Path(__file__).parent
with tempfile.TemporaryDirectory(prefix='school-exam-pg-') as t:
 p=pathlib.Path(t);s=socket.socket();s.bind(('127.0.0.1',0));port=s.getsockname()[1];s.close()
 def run(args,**kw):
  r=subprocess.run(args,text=True,capture_output=True,**kw)
  if r.returncode: print(r.stderr);r.check_returncode()
  return r
 run([BIN+'initdb','-D',str(p/'db'),'-A','trust','-U','postgres','--no-locale','-E','UTF8'])
 run([BIN+'pg_ctl','-D',str(p/'db'),'-l',str(p/'pg.log'),'-o',f'-p {port} -h 127.0.0.1 -k {t}','start'])
 try:
  def sql(v):return run([BIN+'psql','-h','127.0.0.1','-p',str(port),'-U','postgres','-v','ON_ERROR_STOP=1','-At'],input=v).stdout
  sql('''create role anon; create role authenticated; create schema auth; create schema storage;
create table auth.users(id uuid primary key);create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('request.uid',true),'')::uuid$$;
create function public.account_service_allowed()returns boolean language sql stable as $$select coalesce(current_setting('request.blocked',true),'no')<>'yes'$$;
create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text,name text,unique(bucket_id,name));alter table storage.objects enable row level security;
grant usage on schema auth,storage to anon,authenticated;grant select,insert on storage.objects to anon,authenticated;
insert into auth.users values('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');''')
  sql("set legendstudy.isolated='yes';"+(ROOT/'candidate.sql').read_text())
  uid='00000000-0000-0000-0000-000000000001';rid='10000000-0000-0000-0000-000000000001'
  meta=dict(office_code='SYNTH',school_code='001',school_name='합성학교',academic_year=2026,grade=1,semester=1,exam_type='midterm',exam_name='중간',subject='수학',curriculum='2022',private_note='DO_NOT_PUBLISH')
  files=[dict(hash='a'*64,mime='image/png',size=100,page_count=1,ordinal=0),dict(hash='b'*64,mime='application/pdf',size=100,page_count=2,ordinal=1)]
  begin=f"select public.school_exam_begin_upload('{rid}','{json.dumps(meta,ensure_ascii=False)}','question','{json.dumps(files)}');"
  prefix=f"set role authenticated;set request.uid='{uid}';"
  first=json.loads(sql(prefix+begin).strip().splitlines()[-1]); eid=first['id'];checks=[]
  def check(name,cond):assert cond,name;checks.append(name)
  check('two ordered immutable private paths',len(first['paths'])==2)
  check('idempotent retry',json.loads(sql(prefix+begin).strip().splitlines()[-1])['id']==eid)
  def denied(name,query):
   try:sql(query)
   except subprocess.CalledProcessError:checks.append(name);return
   raise AssertionError(name)
  denied('changed request denied',prefix+begin.replace('중간','기말'))
  denied('finish without objects denied',prefix+f"select school_exam_finish_upload('{rid}');")
  for path in first['paths']:sql(prefix+f"insert into storage.objects(bucket_id,name)values('school-exam-private','{path}');")
  sql(prefix+f"select school_exam_finish_upload('{rid}');")
  check('uploaded stays quarantined',sql(f"select status from school_exam_uploads where id='{eid}';").strip()=='quarantined')
  check('public search empty',sql("set role anon;select school_exam_search('{}',false);").strip().endswith('[]'))
  denied('other user files denied',"set role authenticated;set request.uid='00000000-0000-0000-0000-000000000002';"+f"select school_exam_files('{eid}');")
  check('other user storage invisible',sql("set role authenticated;set request.uid='00000000-0000-0000-0000-000000000002';select count(*)from storage.objects;").strip().endswith('0'))
  denied('client self approval denied',prefix+f"update school_exam_uploads set status='approved'where id='{eid}';")
  denied('pending lifecycle blocked',prefix+"set request.blocked='yes';"+begin)
  denied('no privacy attestation',f"update school_exam_uploads set status='approved' where id='{eid}'")
  sql(f"update school_exam_versions set privacy_checked=true where upload_id='{eid}'")
  sql(f"update school_exam_assets set validated=true,public_path='synthetic/'||id,public_sha256=source_sha256,public_mime=mime,public_page_count=page_count;update school_exam_uploads set status='approved',rights_approved=true,technical_approved=true,synthetic=true where id='{eid}';")
  student_b=prefix.replace(uid,uid[:-1]+'2')
  request=f"select school_exam_request('{eid}',10,'standard','');"
  denied('separate AI consent',student_b+request)
  sql(f"update school_exam_versions set ai_allowed=true,reward='test' where upload_id='{eid}'")
  check('one request per version and options',sql(student_b+request)==sql(student_b+request))
  check('no paid calls', 'hold' in sql(student_b+"select school_exam_library()"))
  check('A cannot see B jobs',sql(prefix+"select school_exam_library()").strip().endswith('[]'))
  check('approved synthetic searchable',len(json.loads(sql("set role anon;select school_exam_search('{}',false);").strip().splitlines()[-1]))==1)
  denied('private filter inference denied',"set role anon;select school_exam_search('{\"private_note\":\"DO_NOT_PUBLISH\"}',false);")
  check('private metadata not exposed', 'DO_NOT_PUBLISH' not in sql("set role anon;select school_exam_search('{}',false);"))
  denied('null CAS denied',prefix+f"select school_exam_withdraw('{eid}',null);")
  check('school filter exact pair',sql("set role anon;select school_exam_search('{\"school_code\":\"002\"}',false);").strip().endswith('[]'))
  check('subject filter',sql("set role anon;select school_exam_search('{\"subject\":\"영어\"}',false);").strip().endswith('[]'))
  check('public only derivative',all(r['bucket']=='school-exam-public'for r in json.loads(sql(f"set role anon;select school_exam_files('{eid}');").strip().splitlines()[-1])))
  check('owner approved can withdraw',json.loads(sql(prefix+"select school_exam_search('{}',true);").strip().splitlines()[-1])[0]['can_withdraw'] is True)
  check('public search cannot withdraw',json.loads(sql("set role anon;select school_exam_search('{}',false);").strip().splitlines()[-1])[0]['can_withdraw'] is False)
  public_files=json.loads(sql(f"set role anon;select school_exam_files('{eid}');").strip().splitlines()[-1])
  check('public manifest digest mime page role',all(set(['sha256','mime','page_count','material_role']).issubset(f) for f in public_files))
  for key,value in [('academic_year',2025),('grade',2),('semester',2),('exam_type','final'),('office_code','OTHER')]:
   check('filter '+key,sql("set role anon;select school_exam_search('"+json.dumps({key:value})+"',false);").strip().endswith('[]'))
  sql("update school_exam_assets set public_mime=null;")
  check('incomplete derivative hidden',sql("set role anon;select school_exam_search('{}',false);").strip().endswith('[]'))
  check('incomplete derivative no files',sql(f"set role anon;select school_exam_files('{eid}');").strip().endswith('[]'))
  sql("update school_exam_assets set public_mime='application/pdf',public_page_count=7;")
  check('derivative metadata separate from original',all(f['mime']=='application/pdf' and f['page_count']==7 for f in json.loads(sql(f"set role anon;select school_exam_files('{eid}');").strip().splitlines()[-1])))
  check('owner retains original metadata',json.loads(sql(prefix+f"select school_exam_files('{eid}');").strip().splitlines()[-1])[0]['mime']=='image/png')
  denied('CAS mismatch',prefix+f"select school_exam_withdraw('{eid}',2);")
  sql(prefix+f"select school_exam_withdraw('{eid}',1);")
  check('withdraw removes search',sql("set role anon;select school_exam_search('{}',false);").strip().endswith('[]'))
  denied('withdraw removes access',prefix+f"select school_exam_files('{eid}');")
  sql(f"delete from auth.users where id='{uid}';")
  check('erasure outbox preserves file cleanup',sql('select count(*)from school_exam_erasure_jobs;').strip()=='4')
  check('account cascade metadata',sql('select count(*)from school_exam_uploads;').strip()=='0')
  check('account cascade assets',sql('select count(*)from school_exam_assets;').strip()=='0')
  check('account cascade contributions',sql('select count(*)from school_exam_contribution_events;').strip()=='0')
  check('orphan storage no client access',sql(prefix+'select count(*)from storage.objects;').strip().endswith('0'))
  if '--journey' in __import__('sys').argv:
   from journey import journey
   sql(f"insert into auth.users values('{uid}') on conflict do nothing")
   journey(p,sql,prefix,student_b,check,denied,meta,port)
  result=dict(checks=checks,count=len(checks),status='PASS',scope='local PostgreSQL RLS/RPC only; hosted storage/JWT/native picking NOT_TESTED')
  (ROOT/'test-result.json').write_text(json.dumps(result,ensure_ascii=False,indent=2));print(json.dumps(result,ensure_ascii=False))
 finally:run([BIN+'pg_ctl','-D',str(p/'db'),'stop','-m','immediate'])

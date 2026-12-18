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
  from member_release import build as member_sql
  from subject_upgrade import build as subject_sql
  sql("begin;"+member_sql()+"drop function public.school_exam_subject_key(text);"+subject_sql()+"""
select public.school_exam_subject_key('일본어Ⅰ');
do $$ begin
 if public.school_exam_subject_key('기술·가정')<>public.school_exam_subject_key('기술 가정')
 or public.school_exam_subject_key('일본어Ⅰ')<>'일본어1'
 or has_function_privilege('authenticated','public.school_exam_subject_key(text)','execute') then raise exception 'SUBJECT_RULE';end if;
end $$;
set local role authenticated;
set local request.uid='00000000-0000-0000-0000-000000000001';
select school_exam_search();
do $$ begin
 if has_function_privilege('anon','public.school_exam_search(jsonb,boolean)','EXECUTE')
 or exists(select 1 from pg_proc where proname='school_exam_pilot') then raise exception 'MEMBER_ACL'; end if;
end $$;
rollback;""")
  from private_pilot import build
  pilot=build('00000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000002')
  sql(pilot.rstrip()[:-7]+"""
set local role authenticated;
set local request.uid='00000000-0000-0000-0000-000000000001';
select school_exam_search();
set local request.uid='00000000-0000-0000-0000-000000000002';
select school_exam_search();
set local request.uid='00000000-0000-0000-0000-000000000003';
do $$ begin
 if school_exam_pilot() or has_function_privilege('anon','public.school_exam_search(jsonb,boolean)','EXECUTE') then raise exception 'PILOT_ACL'; end if;
 begin perform school_exam_search(); raise exception 'PILOT_LEAK';
 exception when others then if sqlerrm <> 'AUTH_REQUIRED' then raise; end if; end;
end $$;
rollback;""")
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
  # Keep earlier assertions on the original exam independent of private uploads.
  sql(f"insert into auth.users values('{uid}') on conflict do nothing")
  def add_batch(owner,req,metadata,role):
   record=json.loads(sql(owner+f"select school_exam_begin_upload('{req}','{json.dumps(metadata)}','{role}','{json.dumps(files)}');").strip().splitlines()[-1])
   for path in record['paths']:
    sql(owner+f"insert into storage.objects(bucket_id,name)values('school-exam-private','{path}');")
   sql(owner+f"select school_exam_finish_upload('{req}')")
   return record['id']
  lid=add_batch(student_b,'40000000-0000-0000-0000-000000000001',dict(subject='수학',kinds=['textbook','scope']),'lesson')
  exam=add_batch(prefix,'40000000-0000-0000-0000-000000000002',dict(meta,academic_year=2024),'question')
  sql(f"update school_exam_versions set privacy_checked=true,ai_allowed=true where upload_id='{exam}';update school_exam_uploads set status='approved',technical_approved=true,rights_approved=true where id='{exam}'")
  check('no lesson points or registry',sql(f"select count(*) from school_exam_versions where upload_id='{lid}' and registry_id is null and reward='void' and not exists(select 1 from school_exam_contribution_events where upload_id='{lid}')").strip()=='1')
  denied('private upload cannot publish',f"update school_exam_versions set privacy_checked=true where upload_id='{lid}'; update school_exam_uploads set status='approved' where id='{lid}'")
  denied('other student cannot download lesson',prefix+f"select school_exam_files('{lid}')")
  lesson=f"select school_exam_request(null,10,'standard','','{lid}')"
  combined=f"select school_exam_request('{exam}',10,'standard','','{lid}')"
  denied('other student cannot attach',prefix+combined)
  denied('no source',student_b+"select school_exam_request(null,10,'standard','')")
  check('lesson only idempotent',sql(student_b+lesson)==sql(student_b+lesson))
  check('combined distinct',sql(student_b+combined)!=sql(student_b+lesson))
  library=sql(student_b+"select school_exam_library()")
  check('private source ids not displayed','combined' in library and 'lesson' in library and lid not in library)
  if '--journey' in __import__('sys').argv:
   import psycopg
   from worker import prepare_generation
   from tool.essay_lab.school_generation_v2 import SchoolContentWorker
   def job_id(q):return sql(student_b+q).strip().splitlines()[-1]
   with psycopg.connect(host='127.0.0.1',port=port,user='postgres',dbname='postgres') as db:
    sql(f"update school_exam_uploads set technical_approved=true,status='review_pending' where id='{lid}'")
    again=begin.replace(rid,'40000000-0000-0000-0000-000000000003').replace(json.dumps(meta,ensure_ascii=False),json.dumps(dict(subject='수학',kinds=['textbook','scope']))).replace("'question'","'lesson'")
    check('reuse only own verified material',json.loads(sql(student_b+again).strip().splitlines()[-1])==dict(id=lid,complete=True))
    try:prepare_generation(db,job_id(lesson))
    except ValueError as e:check('lesson consent required',str(e)=='SOURCE_NOT_READY')
    else:raise AssertionError('missing permission')
    pages=json.dumps([dict(ordinal=0,pages=[dict(page=1,ocr='x + 5 = 9')])])
    sql(f"update school_exam_versions set pages='{pages}' where upload_id in ('{lid}','{exam}')")
    from process_scan import allow_private_analysis
    v=db.execute('select version from school_exam_versions where upload_id=%s',(lid,)).fetchone()[0]
    allow_private_analysis(db,lid,v,privacy=True,allow_ai=True)
    db.commit()
    check('lesson no contribution',sql(f"select count(*) from school_exam_contribution_events where upload_id='{lid}'").strip()=='0')
    for query,roles in [(lesson,['lesson']),(combined,['exam','lesson']),(f"select school_exam_request('{exam}',10,'standard','')",['exam'])]:
     spec=prepare_generation(db,job_id(query))
     value=SchoolContentWorker.prepare_input(None,dict(input=spec))
     check('worker '+spec['spec']['mode'],[s['source_role'] for s in value['sources']]==roles and lid not in str(value) and 'school-exam-private' not in str(value))
    from test_delivery import exercise
    exercise(db,job_id(lesson),check)
  sql(student_b+f"select school_exam_withdraw('{lid}',1)")
  check('withdraw revokes both jobs',sql(f"select count(*) from school_exam_jobs where lesson_id='{lid}'").strip()=='0')
  denied('withdrawn unavailable',student_b+lesson)
  result=dict(checks=checks,count=len(checks),status='PASS',scope='local PostgreSQL RLS/RPC only; hosted storage/JWT/native picking NOT_TESTED')
  (ROOT/'test-result.json').write_text(json.dumps(result,ensure_ascii=False,indent=2));print(json.dumps(result,ensure_ascii=False))
 finally:run([BIN+'pg_ctl','-D',str(p/'db'),'stop','-m','immediate'])

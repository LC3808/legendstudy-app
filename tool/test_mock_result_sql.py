"""Disposable PostgreSQL 17 only; no network, DSN, production writes or Provider calls."""
import concurrent.futures,json,os,subprocess,tempfile,uuid
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/mock_results_20261206';PG=Path('/opt/homebrew/opt/postgresql@17/bin')
def quote(x):return "'"+str(x).replace("'","''")+"'"
def lit(x):return quote(json.dumps(x))+'::jsonb'
def main():
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')};env['LC_ALL']='C';checks=[]
 def uid(s):return str(uuid.uuid5(uuid.NAMESPACE_URL,'mock-result-test:'+s))
 with tempfile.TemporaryDirectory(prefix='mock-result-') as td:
  d=Path(td);sock=d/'s';sock.mkdir();db=d/'db'
  def run(args,**kw):return subprocess.run([str(x) for x in args],capture_output=True,text=True,env=env,timeout=120,**kw)
  for args in [[PG/'initdb','-D',db,'-U','postgres','--auth=trust','--encoding=UTF8'],[PG/'pg_ctl','-D',db,'-l',d/'log','-o',f"-k {sock} -c listen_addresses=''",'-w','start']]:
   p=run(args);assert p.returncode==0,p.stderr
  def sql(s,error=None):
   p=run([PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'],input=s)
   if error:assert p.returncode and error in p.stderr,(error,p.stderr);return
   assert p.returncode==0,p.stderr;return p.stdout.strip()
  def ok(name,condition=True):assert condition,name;checks.append(name)
  a,b,source,cid,sid,subj,kid=[uid(x) for x in ('a','b','source','content','occurrence','subject','key')]
  def submit(aid,choice=1,who=a,key=kid):return f"set role authenticated;set request.jwt.claim.sub='{who}';select public.submit_mock_attempt('{aid}',null,'{key}',null,'mixed-v2',{lit([dict(question_number=i+1,choice=choice) for i in range(10)])});"
  def own(query,who=a):return f"set role authenticated;set request.jwt.claim.sub='{who}';{query}"
  try:
   sql("create role anon;create role authenticated;create role service_role bypassrls;create schema auth;create table auth.users(id uuid primary key);create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;grant usage on schema public,auth to anon,authenticated,service_role;grant execute on function auth.uid() to public;")
   for f in sorted((R/'supabase/migrations').glob('*.sql')):
    if f.name<='20260914000200_mock_exam_scoring.sql':sql(f.read_text())
   sql((R/'supabase/candidates/task19_grade_cutoff/app63-production.sql').read_text())
   sql((R/'supabase/candidates/task03_scoring_v2/candidate.sql').read_text())
   live=json.loads((R/'data/mock_expansion/task03b/production_schema_contract.json').read_text())
   sql('create schema account_private;revoke all on schema account_private from public,anon,authenticated,service_role;create table public.account_deletion_requests(subject_id uuid,state text);')
   for f in live['account_dependencies']:
    sql(f['definition']);fn=f['name'] if '.' in f['name'].split('(')[0] else 'public.'+f['name'];sql('revoke all on function '+fn+' from public,anon,authenticated,service_role;')
   sql(f"insert into auth.users values('{a}'),('{b}');insert into source_posts(id,source,external_post_id,url,title) values('{source}','synthetic','r','https://example.invalid/r','Synthetic');insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active) values('{cid}','{source}','r','r','exam','2024년 3월 고1 모의고사','https://example.invalid/r',true);insert into exams(content_item_id,year,grade_level,exam_month,exam_date,exam_type) values('{cid}',2024,1,3,'2024-03-28','national_mock');insert into subjects(id,code,name,taxonomy_version,is_active) values('{subj}','synthetic_math','수학','test',true);insert into exam_subjects(id,content_item_id,source_subject_key,subject_id,taxonomy_version,raw_subject_label,is_active,mapping_status,verified_at) values('{sid}','{cid}','r','{subj}','test','수학',true,'verified',now());")
   def key(keyid,variant='공통'):
    sql(f"insert into answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,fetched_at,scoring_version,verification_status) values('{keyid}','{sid}','{cid}',{quote(variant)},1,10,100,'Synthetic','https://example.invalid/r',repeat('1',64),now(),'mixed-v2','READY');insert into exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id) select '{keyid}',i,'multiple_choice',10,array[1]::smallint[],false,gen_random_uuid() from generate_series(1,10)i;update answer_key_versions set status='published',is_current=true,verified_at=now() where id='{keyid}';")
   key(kid)
   old=uid('old');old_result=sql(submit(old));before=sql(f"select to_jsonb(a) from mock_exam_attempts a where id='{old}';")
   old_functions=sql("select md5(string_agg(pg_get_functiondef(oid),'|' order by oid)) from pg_proc where oid in('public.submit_mock_attempt(uuid,uuid,uuid,uuid,text,jsonb)'::regprocedure,'public.fetch_own_mock_attempt(uuid)'::regprocedure);")
   sql((O/'01_install.sql').read_text());ok('install');ok('capture initially OFF',sql("select tgenabled from pg_trigger where tgname='mock_result_capture';")=='D');sql((O/'05_resume.sql').read_text())
   ok('legacy functions byte-identical',old_functions==sql("select md5(string_agg(pg_get_functiondef(oid),'|' order by oid)) from pg_proc where oid in('public.submit_mock_attempt(uuid,uuid,uuid,uuid,text,jsonb)'::regprocedure,'public.fetch_own_mock_attempt(uuid)'::regprocedure);"))
   ok('no automatic backfill',sql('select count(*) from mock_exam_result_snapshots;')=='0')
   aid=uid('new');result=json.loads(sql(submit(aid)));row=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{aid}');")))[0]
   ok('raw score and metadata',row['raw_score']==100 and row['exam_title']=='2024년 3월 고1 모의고사' and row['year']==2024 and row['exam_date']=='2024-03-28')
   ok('missing cutoff does not block scoring',row['grade_kind']=='unavailable' and row['grade_best'] is None and row['actual_grade'] is None)
   ok('existing unsnapshotted attempt counted',row['attempt_number']==2)
   sql(f"select public.capture_mock_result('{old}','backfill_current_registry');")
   ok('backfill gets original sequence',json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{old}');")))[0]['attempt_number']==1)
   ok('original record unchanged',before==sql(f"select to_jsonb(a) from mock_exam_attempts a where id='{old}';"))
   ok('legacy retry unchanged',old_result==sql(submit(old)))
   sql(submit(aid));ok('retry no duplicate',sql('select count(*) from mock_exam_result_snapshots;')=='2')
   ok('other user cannot read',sql(own('select public.list_own_mock_results();',b))=='[]')
   ok('other user ID filter denied',sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{aid}');",b))=='[]')
   sql('set role anon;select public.list_own_mock_results();','permission denied')
   sql('set role authenticated;select * from public.mock_exam_result_snapshots;','permission denied')
   sql(own("select public.capture_mock_result('"+old+"','submission');"),'permission denied');ok('RPC and direct table privileges')
   sql(own('select public.list_own_mock_results(p_limit=>51);'),'INVALID_RESULT_FILTER')
   sql(own("select public.list_own_mock_results(p_before_at=>now());"),'INVALID_RESULT_FILTER');sql(own("select public.list_own_mock_results(p_before_at=>'infinity',p_before_id=>'"+aid+"');"),'INVALID_RESULT_FILTER');ok('invalid filters fail closed')
   filt=json.loads(sql(own('select public.own_mock_result_filters();')));ok('full filters canonical subjects',filt==dict(years=[2024],grade_levels=[1],subjects=[dict(id=subj,label='수학')]))
   ok('filters owner isolated',json.loads(sql(own('select public.own_mock_result_filters();',b)))==dict(years=[],grade_levels=[],subjects=[]))
   ok('filter applies before pagination',sql(own('select public.list_own_mock_results(p_year=>2025);'))=='[]')
   page=json.loads(sql(own('select public.list_own_mock_results(p_limit=>1);')));nextpage=json.loads(sql(own(f"select public.list_own_mock_results(p_limit=>1,p_before_at=>'{page[0]['submitted_at']}',p_before_id=>'{page[0]['attempt_id']}');")));ok('keyset no duplicate',len(nextpage)==1 and page[0]['attempt_id']!=nextpage[0]['attempt_id'])
   sql(f"insert into account_deletion_requests values('{a}','DELETION_PENDING');")
   sql(own('select public.list_own_mock_results();'),'LOGIN_REQUIRED');sql(own('select public.own_mock_result_filters();'),'LOGIN_REQUIRED');sql('delete from account_deletion_requests;');ok('deletion-pending access denied')
   refs=[]
   for i in range(1,9):
    rid=uid('ref'+str(i));refs.append(rid);lo=100-i*10;hi=lo+2
    sql(f"insert into grade_cutoff_references(id,content_item_id,exam_subject_id,elective_key,grade,revision,raw_score_min,raw_score_max,assessment_method,raw_certainty,standard_certainty,source_url,raw_source_url,source_digest,source_name,fetched_at,verified_at,status,is_current) values('{rid}','{cid}','{sid}','',{i},1,{lo},{hi},'relative','estimated','unspecified','https://example.invalid/ref','https://example.invalid/ref',repeat('2',64),'One source',now(),now(),'published',true);")
   sql(f"insert into mock_grade_reference_bindings values('{kid}',1,'',array{refs}::uuid[],true,now());")
   mixed=uid('boundary');answers=[1]*9+[2];sql(own(f"select public.submit_mock_attempt('{mixed}',null,'{kid}',null,'mixed-v2',{lit([dict(question_number=i+1,choice=x) for i,x in enumerate(answers)])});"))
   row=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{mixed}');")))[0]
   ok('range boundaries retained',row['raw_score']==90 and row['grade_best']==1 and row['grade_worst']==2 and row['grade_kind']=='estimated' and row['actual_grade'] is None)
   ok('eight source snapshots',len(row['grade_basis']['references'])==8 and row['cutoff_revision']==kid+':1')
   sql("update mock_exam_result_snapshots set raw_score=0;",'RESULT_SNAPSHOT_IMMUTABLE');ok('snapshot immutable')
   wrongkey=uid('wrong-key');key(wrongkey,'미적분 · 공통')
   sql(f"insert into mock_grade_reference_bindings values('{wrongkey}',1,'확통',array{refs}::uuid[],true,now());",'WRONG_ELECTIVE_BINDING');ok('same canonical subject wrong elective rejected')
   sql(f"insert into mock_grade_reference_bindings values('{wrongkey}',1,'',array{refs}::uuid[],true,now());",'WRONG_ELECTIVE_BINDING');ok('empty elective cannot bypass selected paper')
   cutoff=uid('pinned-cutoff')
   sql(f"insert into grade_cutoff_versions(id,exam_subject_id,content_item_id,paper_variant,version,basis,certainty,max_score,minimum_scores,source_name,source_url,source_digest,fetched_at) values('{cutoff}','{sid}','{cid}','공통',1,'raw_estimate','estimated',100,array[90,80,70,60,50,40,30,20,0]::smallint[],'Synthetic estimated','https://example.invalid/cut',repeat('3',64),now());update grade_cutoff_versions set status='published',is_current=true,verified_at=now() where id='{cutoff}';")
   pinned=uid('pinned-attempt');result=json.loads(sql(own(f"select public.submit_mock_attempt('{pinned}',null,'{kid}','{cutoff}','mixed-v2',{lit([dict(question_number=i+1,choice=1 if i<8 else None) for i in range(10)])});")))
   snapshot=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{pinned}');")))[0]
   ok('existing cutoff version snapshot',snapshot['raw_score']==80 and snapshot['grade_best']==2 and snapshot['grade_kind']=='estimated' and snapshot['cutoff_revision']==cutoff and len(snapshot['grade_basis']['minimum_scores'])==9)
   ok('original pinned cutoff result preserved',result['grade']==2 and result['unanswered_count']==2)
   same=uid('same-concurrent')
   with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    list(pool.map(lambda _:sql(submit(same)),range(2)))
   ok('concurrent identical retry one snapshot',sql(f"select count(*) from mock_exam_result_snapshots where attempt_id='{same}';")=='1')
   failid=uid('temporary-failure');sql("create function public.test_snapshot_failure() returns trigger language plpgsql as $$begin raise exception 'SYNTHETIC_TEMPORARY_FAILURE';end$$;create trigger test_snapshot_failure before insert on mock_exam_result_snapshots for each row execute function public.test_snapshot_failure();")
   sql(submit(failid),'SYNTHETIC_TEMPORARY_FAILURE');ok('capture failure no false saved source',sql(f"select count(*) from mock_exam_attempts where id='{failid}';")=='0')
   sql('drop trigger test_snapshot_failure on mock_exam_result_snapshots;drop function public.test_snapshot_failure();');sql(submit(failid));ok('same request retry after transient failure',sql(f"select count(*) from mock_exam_result_snapshots where attempt_id='{failid}';")=='1')
   futures=[]
   with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
    futures=[pool.submit(sql,submit(uid('concurrent'+str(i)))) for i in range(3)]
    for f in futures:f.result()
   ok('concurrent independent retakes',sql("select count(*)=count(distinct attempt_number) from mock_exam_result_snapshots;")=='t')
   # Existing reviewed production candidate replay, with synthetic users and local-only Registry fixture.
   registry=json.loads((R/'data/mock_expansion/task03/registry_snapshot.json').read_text())
   data=json.loads((R/'data/mock_expansion/task03b/load_data.json').read_text())
   seen_subjects=set();statements=[]
   for exam in registry:
    ecid=exam['content_item_id'];statements.append(f"insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active) values('{ecid}','{source}','{ecid}','{ecid}','exam','Official isolated replay','https://example.invalid/replay',true);insert into exams(content_item_id,year,academic_year,exam_month,grade_level,exam_type) values('{ecid}',{exam['year']},{exam['academic_year']},{exam['exam_month']},3,{quote(exam['exam_type'])});")
    for sub in exam['subjects']:
     if sub['subject_id'] and sub['subject_id'] not in seen_subjects:
      seen_subjects.add(sub['subject_id']);statements.append(f"insert into subjects(id,code,name,taxonomy_version,is_active) values('{sub['subject_id']}',{quote(sub['code'])},{quote(sub['label'])},'replay',true);")
     fields=','.join([quote(sub['subject_id']) if sub['subject_id'] else 'null',"'replay'" if sub['subject_id'] else 'null',"'verified'" if sub['subject_id'] else "'unmapped'","now()" if sub['subject_id'] else 'null'])
     statements.append(f"insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,subject_id,taxonomy_version,mapping_status,verified_at,is_active) values('{sub['id']}','{ecid}','{sub['id']}',{quote(sub['label'])},{fields},true);")
   sql('begin;'+''.join(statements)+'commit;')
   def rows_insert(table,rows):
    cols=','.join(rows[0]);sql(f"insert into {table}({cols}) select {cols} from jsonb_populate_recordset(null::{table},{lit(rows)});")
   rows_insert('grade_cutoff_references',json.loads((R/'data/grade_cutoffs/task19/reviewed_rows.json').read_text()))
   rows_insert('grade_cutoff_references',data['grade_cutoff_references']);sql("update grade_cutoff_references set status='published',is_current=true where status='draft';")
   rows_insert('answer_key_versions',data['answer_key_versions']);rows_insert('exam_questions',data['exam_questions']);sql("update answer_key_versions set status='published',is_current=true where status='draft';")
   sql((O/'02_bind_reviewed_cutoffs.sql').read_text());ok('357 real same-exam bindings',sql('select count(*) from mock_grade_reference_bindings;')=='358')
   bind_before=sql("select md5(string_agg(to_jsonb(x)::text,'|' order by answer_key_version_id,version)) from mock_grade_reference_bindings x;")
   sql((O/'02_bind_reviewed_cutoffs.sql').read_text());ok('binding seed idempotent',bind_before==sql("select md5(string_agg(to_jsonb(x)::text,'|' order by answer_key_version_id,version)) from mock_grade_reference_bindings x;"))
   real_examples=[]
   for variant in ['언어와 매체 · 공통','화법과 작문 · 공통','미적분 · 공통','기하 · 공통','확률과 통계 · 공통','공통']:
    for k in data['answer_key_versions']:
     if k['paper_variant']!=variant:continue
     if sql(f"select count(*) from mock_grade_reference_bindings where answer_key_version_id='{k['id']}';")!='1':continue
     questions=sorted((q for q in data['exam_questions'] if q['answer_key_version_id']==k['id']),key=lambda q:q['question_number'])
     answer=[dict(question_number=q['question_number'],choice=(q['accepted_answers'][0] if q['accepted_answers'] else None)) for q in questions]
     realid=uid('real:'+k['id']);sql(own(f"select public.submit_mock_attempt('{realid}',null,'{k['id']}',null,'mixed-v2',{lit(answer)});"))
     snap=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{realid}');")))[0]
     ok('real paper '+variant,snap['raw_score']==k['max_score'] and snap['grade_best']==1 and snap['grade_worst']==1 and snap['actual_grade'] is None)
     real_examples.append(realid);break
   # Direct absolute-rule evidence never becomes an official issued report grade.
   abskey=sql("select b.answer_key_version_id from mock_grade_reference_bindings b join grade_cutoff_references r on r.id=b.reference_ids[1] where r.assessment_method='absolute' and r.raw_certainty='confirmed' limit 1;")
   q=[x for x in data['exam_questions'] if x['answer_key_version_id']==abskey];absid=uid('absolute-real');sql(own(f"select public.submit_mock_attempt('{absid}',null,'{abskey}',null,'mixed-v2',{lit([dict(question_number=x['question_number'],choice=x['accepted_answers'][0]) for x in q])});"))
   snap=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{absid}');")))[0];ok('official absolute calculation distinct from issued grade',snap['grade_kind']=='confirmed' and snap['grade_best']==1 and snap['actual_grade'] is None)
   # Integration: new three-year published candidate -> existing submit -> new list -> unchanged detail.
   fresh=R/'data/mock_expansion/three_year_20261206'
   fresh_papers=json.loads((fresh/'verified_math_packages.json').read_text())['papers']
   fresh_registry={e['id']:e for e in json.loads((fresh/'registry_snapshot.json').read_text())['exams']}
   for paper in fresh_papers:
    e=fresh_registry[paper['exam_id']];ecid=e['id'];esid=paper['exam_subject_id'];psid=paper['subject_id'];edate='null' if e['date'] is None else quote(e['date'])
    sql(f"insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active) values('{ecid}','{source}','{ecid}','{ecid}','exam',{quote(e['title'])},{quote(e['url'])},true);insert into exams(content_item_id,year,exam_month,exam_date,grade_level,exam_type) values('{ecid}',{e['year']},{e['month']},{edate},{e['grade']},'national_mock');insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,subject_id,taxonomy_version,mapping_status,verified_at,is_active) values('{esid}','{ecid}','math','수학','{psid}','replay','verified',now(),true);")
   new_seed=(fresh/'owner_sql/02_seed_publish_candidate.sql').read_text()
   review_guard="do $$ begin raise exception 'FINAL_CORRECTION_REVIEW_PENDING'; end $$;"
   assert new_seed.count(review_guard)==1,'Final correction guard changed; review fixture explicitly'
   count_before=sql('select count(*) from answer_key_versions;')
   sql(new_seed,'FINAL_CORRECTION_REVIEW_PENDING');ok('unreviewed final correction prevents operational seed')
   ok('blocked seed preserves all keys',count_before==sql('select count(*) from answer_key_versions;'))
   # This substitution exists only in the disconnected temporary DB test process.
   # Never write or execute an unguarded production package.
   isolated_seed=new_seed.replace(review_guard,'-- Isolated downstream contract test only; not publication approval.')
   sql(isolated_seed);ok('22 new papers seed with result capture contract')
   flutter_fixture=[]
   for paper in [fresh_papers[0],fresh_papers[-1]]:
    fid=uid('integration:'+paper['answer_key_version_id']);choices=[dict(question_number=q['number'],choice=q['accepted_answers'][0]) for q in paper['questions']]
    submitted=json.loads(sql(own(f"select public.submit_mock_attempt('{fid}',null,'{paper['answer_key_version_id']}','{paper['grade_cutoff_version_id']}','mixed-v2',{lit(choices)});")))
    summary=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{fid}');")))[0]
    detail=json.loads(sql(own(f"select public.fetch_own_mock_attempt('{fid}');")))
    metadata=json.loads(sql(f"select to_jsonb(k)-'source_digest'-'content_digest'-'points_source_digest' from answer_key_versions k where id='{paper['answer_key_version_id']}';"))
    e=fresh_registry[paper['exam_id']]
    ok('integrated new result '+paper['exam_subject_id'],submitted==detail and summary['raw_score']==detail['raw_score']==100 and summary['grade_best']==detail['grade']==1 and summary['grade_kind']=='estimated' and summary['grade_basis']['source_url']==detail['cutoff_source']['source_url'] and summary['exam_title']==e['title'] and summary['year']==e['year'] and summary['grade_level']==e['grade'] and summary['exam_date']==e['date'])
    flutter_fixture.append(dict(summary=summary,detail=detail,key_metadata=metadata))
   (O/'flutter_contract_fixture.json').write_text(json.dumps(dict(environment='isolated synthetic users, real candidate papers; NOT production',final_correction_review='NOT_TESTED; operational seed intentionally BLOCKED',results=flutter_fixture),ensure_ascii=False,indent=2))
   # Rollback disables only new capture/API. Original scoring still works; resume preserves all rows.
   count=sql('select count(*) from mock_exam_result_snapshots;');sql((O/'04_rollback.sql').read_text());sql(submit(uid('during-rollback')));ok('rollback scoring compatibility',sql('select count(*) from mock_exam_result_snapshots;')==count)
   sql(own('select public.list_own_mock_results();'),'permission denied');sql((O/'05_resume.sql').read_text());ok('resume preserves history',sql('select count(*) from mock_exam_result_snapshots;')==count)
   sql(submit(uid('resumed')));ok('resumed capture',int(sql('select count(*) from mock_exam_result_snapshots;'))==int(count)+1)
   sql(f"select public.capture_mock_result('{uid('during-rollback')}','backfill_current_registry');");ok('missed interval safe backfill')
   snap=sql('select count(*) from mock_exam_result_snapshots;');sql(f"select public.capture_mock_result('{old}','backfill_current_registry');");ok('backfill idempotent',snap==sql('select count(*) from mock_exam_result_snapshots;'))
   sql(own(f"delete from public.mock_exam_attempts where id='{aid}';"));ok('explicit original deletion cascades derivative',sql(f"select count(*) from mock_exam_result_snapshots where attempt_id='{aid}';")=='0')
   if os.environ.get('MOCK_GRADE_POLICY_TEST')=='1':
    from test_grade_policy_sql import extend
    extend(sql,own,uid,quote,lit,ok,a,b,kid,sid,cid,subj)
   print(json.dumps(dict(status='PASS',count=len(checks),checks=checks),ensure_ascii=False,indent=2))
  finally:run([PG/'pg_ctl','-D',db,'-m','immediate','-w','stop'])
if __name__=='__main__':main()

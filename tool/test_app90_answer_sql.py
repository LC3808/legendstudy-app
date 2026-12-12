"""Local disposable PG17; shared existing scoring schema, no remote network/DSN."""
from pathlib import Path
from decimal import Decimal
import json,os,subprocess,tempfile,uuid,hashlib
R=Path(__file__).resolve().parents[1];O=R/os.environ.get('APP90_ANSWER_PACKAGE','supabase/candidates/app90_answers_20261206');PG=Path('/opt/homebrew/opt/postgresql@17/bin')
def q(x):return "'"+str(x).replace("'","''")+"'"
def lit(x):return q(json.dumps(x,separators=(',',':')))+'::jsonb'
def main():
 payload=json.loads((O/'payload.json').read_text());papers=json.loads((R/os.environ.get('APP90_ANSWER_INPUT','data/mock_expansion/app90_answers_20261206/verified_publish_subset.json')).read_text())['papers'];registry={e['id']:e for e in json.loads((R/os.environ.get('APP90_REGISTRY_SNAPSHOT','data/mock_expansion/three_year_20261206/registry_snapshot.json')).read_text())['exams']};checks=[];env={k:v for k,v in os.environ.items()if not k.startswith('PG')};env['LC_ALL']='C'
 registry_package=Path(os.environ['APP90_REGISTRY_PACKAGE']) if os.environ.get('APP90_REGISTRY_PACKAGE') else None
 registry_payload=json.loads((registry_package/'payload.json').read_text()) if registry_package else None
 planned_subjects={x['id'] for x in registry_payload['exam_subjects']} if registry_package else set()
 planned_exams={x['content_item_id'] for x in registry_payload.get('exams',[])} if registry_package else set()
 context=json.loads((registry_package/'context.json').read_text()) if registry_package and (registry_package/'context.json').exists() else {'masters':[],'exams':[],'sources':[]}
 masters={x['id']:x for x in context['masters']};existing_exams={x['content_item_id']:x for x in context['exams']}
 unavailable_mode=os.environ.get('APP90_GRADE_UNAVAILABLE_TEST')=='1'
 if unavailable_mode:assert json.loads((O/'unavailable_manifest.json').read_text())['status']=='EXPLICIT_E_RAW_SCORE_ONLY'
 n=len(papers);qn=sum(p['question_count']for p in papers);integer_n=sum(k['scoring_version']=='mixed-v2'for k in payload['keys'])
 assert n==len(payload['keys'])and qn==len(payload['questions'])
 def uid(x):return str(uuid.uuid5(uuid.NAMESPACE_URL,'app90-answer-test:'+x))
 def check(n,c=True):assert c,n;checks.append(n)
 with tempfile.TemporaryDirectory(prefix='app90-answer-sql-')as td:
  d=Path(td);sock=d/'s';sock.mkdir();db=d/'db'
  def run(cmd,**kw):return subprocess.run(list(map(str,cmd)),capture_output=True,text=True,env=env,timeout=90,**kw)
  for cmd in [[PG/'initdb','-D',db,'-U','postgres','--auth=trust','--encoding=UTF8'],[PG/'pg_ctl','-D',db,'-l',d/'log','-o',f"-k {sock} -c listen_addresses=''",'-w','start']]:
   r=run(cmd);assert r.returncode==0,r.stderr
  def sql(s,error=None):
   r=run([PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'],input=s)
   if error:assert r.returncode and error in r.stderr,(error,r.stderr);return
   assert r.returncode==0,r.stderr;return r.stdout.strip()
  def fp():return sql("select md5(string_agg(v,'|'order by v))from(select pg_get_functiondef(oid)||coalesce(proacl::text,'')v from pg_proc where pronamespace='public'::regnamespace union all select row_to_json(p)::text from pg_policies p union all select row_to_json(p)::text from information_schema.role_table_grants p where table_schema='public')x")
  try:
   sql("create role anon;create role authenticated;create role service_role bypassrls;create schema auth;create table auth.users(id uuid primary key);create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;grant usage on schema public,auth to anon,authenticated,service_role;")
   for f in sorted((R/'supabase/migrations').glob('*.sql')):
    if f.name<='20260914000200_mock_exam_scoring.sql':sql(f.read_text())
   sql((R/'supabase/candidates/task19_grade_cutoff/app63-production.sql').read_text());sql((R/'supabase/candidates/task03_scoring_v2/candidate.sql').read_text())
   sql('create schema account_private;revoke all on schema account_private from public,anon,authenticated,service_role;create table public.account_deletion_requests(subject_id uuid,state text);')
   for f in json.loads((R/'data/mock_expansion/task03b/production_schema_contract.json').read_text())['account_dependencies']:
    sql(f['definition']);fn=f['name']if'.'in f['name'].split('(')[0]else'public.'+f['name'];sql('revoke all on function '+fn+' from public,anon,authenticated,service_role;')
   a,b,src=uid('a'),uid('b'),uid('src');sql(f"insert into auth.users values('{a}'),('{b}');insert into source_posts(id,source,external_post_id,url,title)values('{src}','synthetic','app90','https://example.invalid/app90','Isolated');")
   for sp in context['sources']:
    cols=list(sp);sql('insert into public.source_posts('+','.join(cols)+')select '+','.join('s.'+c for c in cols)+' from jsonb_populate_record(null::public.source_posts,'+lit(sp)+')s;')
   seen_e=set();seen_s=set();seen_es=set()
   for p in papers:
    e=registry[p['exam_id']];s=next(s for s in e['subjects']if s['id']==p['exam_subject_id']);cid=e['id'];sid=s['id'];sub=s['subject_id']
    if sub is not None and sub not in seen_s:
     m=masters.get(sub,{'id':sub,'code':s['code'],'name':s['label'],'taxonomy_version':'replay','is_active':True})
     cols=list(m);sql('insert into subjects('+','.join(cols)+')select '+','.join('m.'+c for c in cols)+' from jsonb_populate_record(null::public.subjects,'+lit(m)+')m;');seen_s.add(sub)
    if cid not in seen_e and cid not in planned_exams:
     sql(f"insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active)values('{cid}','{src}','{cid}','{cid}','exam',{q(e['title'])},{q(e['url'])},true);insert into exams(content_item_id,year,exam_month,grade_level,exam_type)values('{cid}',{e['year']},{e['month']},{e['grade']},{q(e['type'])});");seen_e.add(cid)
     if cid in existing_exams:
      er=existing_exams[cid];sql('update public.exams e set (exam_date,curriculum_version)=(m.exam_date,m.curriculum_version)from jsonb_populate_record(null::public.exams,'+lit(er)+')m where e.content_item_id=m.content_item_id;')
    if sid not in planned_subjects and sid not in seen_es:sql(f"insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,subject_id,taxonomy_version,mapping_status,verified_at,is_active)values('{sid}','{cid}','{sid}',{q(s['label'])},{q(sub) if sub is not None else 'null'},{q(masters.get(sub,{}).get('taxonomy_version','replay')) if sub is not None else 'null'},{q('verified') if sub is not None else q('unmapped')},{'now()' if sub is not None else 'null'},true);")
    seen_es.add(sid)
   # An existing unrelated published key and real-shaped attempt predate all new installation.
   cid=next((p['exam_id']for p in papers if p['exam_id']not in planned_exams),uid('unrelated-exam'))
   if cid not in seen_e:sql(f"insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active)values('{cid}','{src}','unrelated','unrelated','exam','Preserved','https://example.invalid/old',true);insert into exams(content_item_id,year,exam_month,grade_level,exam_type)values('{cid}',2023,3,1,'national_mock');")
   oldkey=uid('old-key');oldsub=uid('old-sub');sql(f"insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,is_active)values('{oldsub}','{cid}','old','Preserved',true);insert into answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,fetched_at,scoring_version,verification_status)values('{oldkey}','{oldsub}','{cid}','공통',1,1,100,'Preserved','https://example.invalid/old',repeat('1',64),now(),'mixed-v2','READY');insert into exam_questions(answer_key_version_id,question_number,answer_type,accepted_answers,all_credit,points,question_id)values('{oldkey}',1,'multiple_choice',array[1]::smallint[],false,100,gen_random_uuid());update answer_key_versions set is_current=true,status='published',verified_at=now()where id='{oldkey}';")
   oldattempt=uid('old-attempt');sql(f"set role authenticated;set request.jwt.claim.sub='{a}';select submit_mock_attempt('{oldattempt}',null,'{oldkey}',null,'mixed-v2','[{{\"question_number\":1,\"choice\":1}}]');")
   oldrow=sql(f"select to_jsonb(a)from mock_exam_attempts a where id='{oldattempt}';");oldkeyrow=sql(f"select to_jsonb(k)from answer_key_versions k where id='{oldkey}';")
   candidate=(O/'01_seed_draft.sql').read_text();sql(candidate,'APP90_NUMERIC_MIGRATION_REQUIRED');check('numeric migration prerequisite blocks atomic install')
   A=R/'supabase/candidates/mock_results_20261206';B=R/'supabase/candidates/grade_policy_20261206'
   for file in [A/'01_install.sql',A/'05_resume.sql',B/'01_grade_policy.sql',B/'02_decimal_scoring.sql']:sql(file.read_text())
   if os.environ.get('APP90_FULL_MIGRATION'):
    full=Path(os.environ['APP90_FULL_MIGRATION']).read_text()
    assert full.rstrip().endswith('commit;')
    enable=(B/'06_enable_after_approval.sql').read_text().replace('begin;','').replace('commit;','')
    full=full.replace('begin;','begin;'+enable,1)
    full=full.rstrip()[:-len('commit;')]+"select count(*) from public.mock_exam_scoring_availability_v3 where availability='scoring_available';rollback;"
    full_result=sql(full)
    check('exact production transaction installs all keys then rolls back',full_result.splitlines()[-1]==str(n+1))
    if planned_subjects:check('exact transaction rollback leaves no new subjects',sql("select count(*)from exam_subjects where id in("+','.join(q(x)+'::uuid' for x in planned_subjects)+");")=='0')
    check('exact transaction rollback leaves no new keys',sql("select count(*)from answer_key_versions where id in("+','.join(q(k['id'])+'::uuid' for k in payload['keys'])+");")=='0')
   if registry_package:
    before_registry=fp()
    tables=['source_posts','content_items','exams','exam_subjects','resources']
    def registry_fp(table,exclude=False):
     pk='content_item_id' if table=='exams' else 'id'
     ids=[r[pk] for r in registry_payload.get(table,[])]
     where=' where '+pk+' not in('+','.join(q(x)+'::uuid' for x in ids)+')' if exclude and ids else ''
     return sql("select md5(string_agg(to_jsonb(t)::text,'|'order by to_jsonb(t)::text))from public."+table+' t'+where)
    registry_before={t:registry_fp(t) for t in tables}
    sql((registry_package/'00_preflight.sql').read_text())
    sql((registry_package/'01_insert_exact_subjects.sql').read_text())
    sql((registry_package/'02_validate.sql').read_text())
    check('exact new subjects and PDFs inserted; existing rows preserved',registry_before=={t:registry_fp(t,True) for t in tables})
    check('registry insert preserves all functions ACL and RLS',before_registry==fp())
    sql((registry_package/'01_insert_exact_subjects.sql').read_text(),'APP90_SUBJECT_DUPLICATE')
    check('registry duplicate reapply blocked atomically')
   before=fp();sql((O/'00_preflight.sql').read_text());sql(f"update exams set exam_month=12 where content_item_id='{papers[0]['exam_id']}';");sql(candidate,'APP90_REGISTRY_CHANGED');check('Registry semantic mismatch blocked');sql(f"update exams set exam_month={papers[0]['month']} where content_item_id='{papers[0]['exam_id']}';")
   sql(candidate);sql((O/'02_verify_draft.sql').read_text());check(f'{n} draft keys and {qn} questions exact payload')
   check('no new keys exposed before grade connection',sql('set role anon;select count(*)from mock_exam_scoring_availability_v3 where availability=\'scoring_available\';')=='1')
   publish=(O/'03_publish_after_grade_approval.sql').read_text()
   if not unavailable_mode:sql(publish,'APP90_GRADE_POLICIES_REQUIRED');check('publication blocks missing grade policies')
   if os.environ.get('APP90_GRADE_KEYS_TEST')=='1':
    from test_app90_new_key_grade_sql import install
    install(sql,check)
   elif not unavailable_mode:
    # Exact guard remains mandatory in Owner file. This standalone test deliberately
    # tests only answer contracts; integrated mode exercises unchanged publication SQL.
    guard=(O/'policy_publication_guard.txt').read_text().strip();assert publish.count(guard)==1
    publish=publish.replace(guard,'/* ISOLATED ANSWER-ONLY: grade contract verified separately */')
   sql(publish,'APP90_GRADE_FEATURE_ACTIVATION_REQUIRED');check('feature flags never enabled implicitly')
   sql((B/'06_enable_after_approval.sql').read_text());sql(publish);sql((O/'04_postflight.sql').read_text());check(f'{n} reviewed keys published after explicit gates')
   check('schema functions ACL and RLS unchanged',before==fp());check('existing published key unchanged',oldkeyrow==sql(f"select to_jsonb(k)from answer_key_versions k where id='{oldkey}';"));check('existing attempt unchanged',oldrow==sql(f"select to_jsonb(a)from mock_exam_attempts a where id='{oldattempt}';"));check('grade cutoffs not invented',sql('select count(*)from grade_cutoff_versions;')=='0')
   ids=','.join(q(k['id'])for k in payload['keys']);check(f'anon sees {n} new ready keys',sql(f"set role anon;select count(*)from mock_exam_scoring_availability_v3 where answer_key_version_id in({ids})and availability='scoring_available';")==str(n));check(f'legacy APP88/89 view excludes {n-integer_n} decimal',sql(f"set role anon;select count(*)from mock_exam_scoring_availability where answer_key_version_id in({ids});")==str(integer_n))
   ks={k['id']:k for k in payload['keys']};attempts=[];unavailable_fixtures=[]
   def submit(p,aid,answers,who=a):return f"set role authenticated;set request.jwt.claim.sub='{who}';select submit_mock_attempt('{aid}',null,'{p['answer_key_version_id']}',null,{q(ks[p['answer_key_version_id']]['scoring_version'])},{lit(answers)});"
   for p in papers:
    qs=p['questions'];key=p['answer_key_version_id'];right=[(None if x['all_credit'] else x['accepted_answers'][0])for x in qs];wrong=[next(i for i in range(1,6)if i not in x['accepted_answers'])if x['answer_type']=='multiple_choice'else next(i for i in range(1000)if i not in x['accepted_answers'])for x in qs]
    for name,choices in [('perfect',right),('wrong',wrong),('blank',[None]*len(qs)),('partial',[v if i%2==0 else None for i,v in enumerate(right)])]:
     expected=sum((Decimal(str(x['points']))for i,x in enumerate(qs)if x['all_credit']or choices[i]in x['accepted_answers']),Decimal(0));answers=[{'question_number':i+1,'choice':v}for i,v in enumerate(choices)];aid=uid(key+name);r=json.loads(sql(submit(p,aid,answers)));attempts.append(aid)
     check(key+':'+name,Decimal(str(r['raw_score']))==expected and r['max_score']==int(p['max_score'])and r['grade_status']=='unavailable');check(key+':idempotent:'+name,r==json.loads(sql(submit(p,aid,answers))))
     snap=json.loads(sql(f"set role authenticated;set request.jwt.claim.sub='{a}';select list_own_mock_results(p_attempt_id=>'{aid}');"))[0];check(key+':snapshot:'+name,Decimal(str(snap['raw_score']))==expected and snap['actual_grade']is None)
     if unavailable_mode:
      check(key+':explicit-E:'+name,snap['grade_kind']=='unavailable' and snap['grade_best']is None and snap['grade_worst']is None and snap['grade_basis']['evidence_tier']=='E')
      if len(unavailable_fixtures)<8:unavailable_fixtures.append({'summary':snap,'detail':r})
   check('other user has no results',sql(f"set role authenticated;set request.jwt.claim.sub='{b}';select count(*)from mock_exam_attempts;")=='0');check('other user cannot fetch',sql(f"set role authenticated;set request.jwt.claim.sub='{b}';select fetch_own_mock_attempt('{attempts[0]}');")in('','null'))
   sql("set role anon;select submit_mock_attempt(null,null,null,null,'mixed-v2','[]');",'permission denied');check('anonymous submit blocked')
   sql(candidate,'APP90_SCORING_CONFLICT');check('duplicate reapply blocked without modification')
   if os.environ.get('APP90_GRADE_KEYS_TEST')=='1':
    from test_app90_new_key_grade_sql import extend
    extend(sql,uid,q,lit,check,a,b,papers,payload)
   digest=sql("select md5(string_agg(to_jsonb(a)::text,'|'order by id))from mock_exam_attempts a;");snaps=sql("select md5(string_agg(to_jsonb(a)::text,'|'order by attempt_id))from mock_exam_result_snapshots a;")
   sql((O/'05_withdraw_preserve.sql').read_text());check(f'withdraw {n} without hiding existing key',sql(f"set role anon;select count(*)from mock_exam_scoring_availability_v3 where availability='scoring_available';")=='1');check('withdraw preserves attempts',digest==sql("select md5(string_agg(to_jsonb(a)::text,'|'order by id))from mock_exam_attempts a;"));check('withdraw preserves saved result snapshots',snaps==sql("select md5(string_agg(to_jsonb(a)::text,'|'order by attempt_id))from mock_exam_result_snapshots a;"));check('withdraw preserves question rows',sql(f"select count(*)from exam_questions where answer_key_version_id in({ids});")==str(qn))
   p=papers[0];answers=[dict(question_number=i+1,choice=(None if x['all_credit'] else x['accepted_answers'][0]))for i,x in enumerate(p['questions'])];aid=uid(p['answer_key_version_id']+'perfect');check('historical retry survives withdrawal',json.loads(sql(submit(p,aid,answers)))['raw_score']==int(p['max_score']))
   sql(submit(p,uid('withdrawn-new'),answers),'KEY_UNAVAILABLE');check('new submission blocked after withdrawal')
   if registry_package:
    old_registry={t:registry_fp(t,True) for t in tables}
    sql((registry_package/'03_disable_preserve.sql').read_text())
    check('registry stop preserves existing rows',old_registry=={t:registry_fp(t,True) for t in tables})
    check('registry stop disables only new subjects',sql("select count(*)from exam_subjects where is_active and id in("+','.join(q(x)+'::uuid' for x in planned_subjects)+");")=='0')
    sql((registry_package/'04_resume_exact_rows.sql').read_text());sql((registry_package/'02_validate.sql').read_text())
    check('registry resume retains exact rows and IDs',old_registry=={t:registry_fp(t,True) for t in tables})
    sql((O/'03_publish_after_grade_approval.sql').read_text())
    check('full resume preserves historical scores',digest==sql("select md5(string_agg(to_jsonb(a)::text,'|'order by id))from mock_exam_attempts a;") and snaps==sql("select md5(string_agg(to_jsonb(a)::text,'|'order by attempt_id))from mock_exam_result_snapshots a;"))
   if unavailable_mode:(O/'flutter_result_fixture.json').write_text(json.dumps({'results':unavailable_fixtures,'source':'Disposable PostgreSQL actual RPC output, no production mutation'},ensure_ascii=False,indent=2)+'\n')
   (O/('isolated_integrated_results.json'if os.environ.get('APP90_GRADE_KEYS_TEST')=='1'else'isolated_results.json')).write_text(json.dumps(dict(status='PASS',checks_passed=len(checks),checks=checks,papers=n,questions=qn,environment='Disposable PG17 unix socket; TCP disabled',production_changes=0,grade_policy_binding=f'INTEGRATED_REAL_{n}_POLICIES'if os.environ.get('APP90_GRADE_KEYS_TEST')=='1'else'EXPLICIT_E_RAW_SCORE_ONLY_VERIFIED'if unavailable_mode else'NOT_TESTED_SEPARATE_PACKAGE',not_tested=['production application','authenticated live student submit','physical devices','later official corrections']),ensure_ascii=False,indent=2)+'\n');print('PASS',len(checks))
  finally:run([PG/'pg_ctl','-D',db,'-m','immediate','-w','stop'])
if __name__=='__main__':main()

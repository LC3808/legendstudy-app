"""Isolated PostgreSQL only. No network, credentials, production or Provider calls."""
import json,os,subprocess,tempfile,uuid,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/three_year_20261206';PG=Path('/opt/homebrew/opt/postgresql@17/bin')
def main():
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')};env['LC_ALL']='C';checks=[]
 def run(args,**kw):return subprocess.run(list(map(str,args)),text=True,capture_output=True,env=env,**kw)
 def uid(n):return str(uuid.uuid5(uuid.NAMESPACE_URL,'isolated-three-year:'+str(n)))
 def quote(v):return "'"+str(v).replace("'","''")+"'"
 def lit(v):return quote(json.dumps(v,separators=(',',':')))+'::jsonb'
 def check(name,value):
  assert value,name;checks.append(name)
 papers=json.loads((D/'verified_math_packages.json').read_text())['papers']
 registry={e['id']:e for e in json.loads((D/'registry_snapshot.json').read_text())['exams']}
 with tempfile.TemporaryDirectory(prefix='mock-three-year-') as tmp:
  d=Path(tmp);sock=d/'s';sock.mkdir();db=d/'db'
  p=run([PG/'initdb','-D',db,'-U','postgres','--auth=trust','--encoding=UTF8']);assert p.returncode==0,p.stderr
  p=run([PG/'pg_ctl','-D',db,'-l',d/'log','-o',f"-k {sock} -c listen_addresses=''",'-w','start']);assert p.returncode==0,p.stderr
  def sql(s,error=None):
   p=run([PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'],input=s)
   if error:assert p.returncode and error in p.stderr,p.stderr;return
   assert p.returncode==0,p.stderr;return p.stdout.strip()
  try:
   sql("create role anon;create role authenticated;create role service_role bypassrls;create schema auth;create table auth.users(id uuid primary key);create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;grant usage on schema public,auth to anon,authenticated,service_role;grant execute on function auth.uid() to public;")
   for f in sorted((R/'supabase/migrations').glob('*.sql')):
    if f.name<='20260914000200_mock_exam_scoring.sql':sql(f.read_text())
   sql((R/'supabase/candidates/task03_scoring_v2/candidate.sql').read_text())
   a,b,source=uid('a'),uid('b'),uid('source')
   sql(f"insert into auth.users values('{a}'),('{b}');insert into source_posts(id,source,external_post_id,url,title) values('{source}','synthetic','three-year','https://example.invalid/three-year','Isolated');")
   for p in papers:
    e=registry[p['exam_id']];sid=p['exam_subject_id'];cid=p['exam_id']
    sql(f"insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active) values('{cid}','{source}','{cid}','{cid}','exam',{quote(e['title'])},{quote(e['url'])},true);insert into exams(content_item_id,year,exam_month,grade_level,exam_type) values('{cid}',{e['year']},{e['month']},{e['grade']},'national_mock');insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,is_active) values('{sid}','{cid}','math','수학',true);")
   definitions=sql("select md5(string_agg(oid::text||':'||pg_get_functiondef(oid),'|' order by oid)) from pg_proc where pronamespace='public'::regnamespace;")
   policies=sql("select md5(string_agg(row_to_json(p)::text,'|' order by tablename,policyname)) from pg_policies p where schemaname='public';")
   candidate=(D/'owner_sql/02_seed_publish_candidate.sql').read_text()
   guard="do $$ begin raise exception 'FINAL_CORRECTION_REVIEW_PENDING'; end $$;"
   assert candidate.count(guard)==1
   sql(candidate,'FINAL_CORRECTION_REVIEW_PENDING')
   check('unreviewed operational SQL blocked',True)
   candidate=candidate.replace(guard,'-- Local isolated fixture: downstream SQL verification only.')
   sql("update exams set exam_month=12 where content_item_id='"+papers[0]['exam_id']+"';")
   sql(candidate,'REGISTRY_CHANGED')
   sql("update exams set exam_month="+str(papers[0]['month'])+" where content_item_id='"+papers[0]['exam_id']+"';")
   check('Registry semantic drift blocked',True)
   sql(candidate)
   check('all reviewed keys published locally',int(sql("select count(*) from answer_key_versions where is_current and verification_status='READY';"))==len(papers))
   check('functions unchanged',definitions==sql("select md5(string_agg(oid::text||':'||pg_get_functiondef(oid),'|' order by oid)) from pg_proc where pronamespace='public'::regnamespace;"))
   check('policies unchanged',policies==sql("select md5(string_agg(row_to_json(p)::text,'|' order by tablename,policyname)) from pg_policies p where schemaname='public';"))
   attempts=[]
   def rpc(p,aid,choices,who=a):
    return f"set role authenticated;set request.jwt.claim.sub='{who}';select public.submit_mock_attempt('{aid}',null,'{p['answer_key_version_id']}','{p['grade_cutoff_version_id']}','mixed-v2',{lit([{'question_number':i+1,'choice':v} for i,v in enumerate(choices)])});"
   for p in papers:
    qs=p['questions'];right=[x['accepted_answers'][0] for x in qs];wrong=[(x['accepted_answers'][0]%5+1 if x['answer_type']=='multiple_choice' else (x['accepted_answers'][0]+1)%1000) for x in qs]
    for name,choices,score in [('perfect',right,100),('wrong',wrong,0),('blank',[None]*30,0),('mixed',[right[i] if i%2==0 else None for i in range(30)],sum(x['points'] for i,x in enumerate(qs) if i%2==0))]:
     aid=uid(p['exam_subject_id']+name);r=json.loads(sql(rpc(p,aid,choices)));check(p['exam_subject_id']+':'+name,r['raw_score']==score and r['max_score']==100 and r['grade_status']=='estimated');attempts.append(aid)
     check(p['exam_subject_id']+':retry:'+name,json.loads(sql(rpc(p,aid,choices)))==r)
    # Actual question points -> subset answers at every grade boundary.
    subsets={0:set()}
    for i,x in enumerate(qs):
     for total,selected in list(subsets.items()):subsets.setdefault(total+x['points'],selected|{i})
    for grade,boundary in enumerate(p['cutoff']['minimum_scores'][:8],1):
     for target,wanted in [(boundary,grade),(boundary-1,grade+1)]:
      assert target in subsets
      choices=[right[i] if i in subsets[target] else None for i in range(30)]
      aid=uid(p['exam_subject_id']+f':boundary:{target}');r=json.loads(sql(rpc(p,aid,choices)))
      check(p['exam_subject_id']+f':boundary:{target}',r['raw_score']==target and r['grade']==wanted)
   check('private results isolated',sql(f"set role authenticated;set request.jwt.claim.sub='{b}';select count(*) from mock_exam_attempts;")=='0')
   check('other owner fetch returns no result',sql(f"set role authenticated;set request.jwt.claim.sub='{b}';select public.fetch_own_mock_attempt('{attempts[0]}');") in ('','null'))
   sql("set role anon;select public.submit_mock_attempt(null,null,null,null,'mixed-v2','[]');",'permission denied')
   before=sql("select md5(string_agg(to_jsonb(a)::text,'|' order by id)) from mock_exam_attempts a;")
   sql((D/'owner_sql/04_rollback_visibility.sql').read_text())
   check('rollback hides candidate keys',sql("set role anon;select count(*) from mock_exam_scoring_availability where availability='scoring_available';")=='0')
   check('rollback keeps attempts',before==sql("select md5(string_agg(to_jsonb(a)::text,'|' order by id)) from mock_exam_attempts a;"))
   check('rollback keeps immutable answer keys',int(sql('select count(*) from answer_key_versions;'))==len(papers))
   # Historical fetch and idempotent retries remain readable after visibility rollback.
   p=papers[0];aid=uid(p['exam_subject_id']+'perfect');check('historical result survives',json.loads(sql(rpc(p,aid,[x['accepted_answers'][0] for x in p['questions']])))['raw_score']==100)
   sql(candidate,'SCORING_CONFLICT')
   (D/'isolated_test_results.json').write_text(json.dumps({'status':'PASS','network':'disabled PostgreSQL TCP','production_changed':False,'papers':len(papers),'questions':sum(len(p['questions']) for p in papers),'checks_passed':len(checks),'checks':checks,'not_tested':['production application','physical devices','live account submit','final correction authority reconciliation']},ensure_ascii=False,indent=2))
   print('PASS',len(checks),'checks;',len(papers),'papers;',sum(len(p['questions']) for p in papers),'questions',flush=True)
  finally:run([PG/'pg_ctl','-D',db,'-m','immediate','-w','stop'])
if __name__=='__main__':main()

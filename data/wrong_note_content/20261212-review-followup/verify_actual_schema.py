import json,re,os,subprocess,tempfile,uuid
from pathlib import Path
R=Path(__file__).resolve().parents[3];PG=Path('/opt/homebrew/opt/postgresql@17/bin')
rs=json.load(open(Path(__file__).with_name('schema.json')));fs=json.load(open(Path(__file__).with_name('functions.json')));extra=json.load(open(Path(__file__).with_name('extra.json')))[0]['jsonb_build_object'];fs+=extra['functions']
generated={(g['table'].removeprefix('public.'),g['column']) for g in extra['generated']}
def ident(s):return '"'+s.replace('"','""')+'"'
def table(r):return r['nspname']+'.'+r['relname']
def aclentries(acl):return re.findall(r'(?:^|,)([^=,{}]*)=([^/,{}]*)/[^,{}]+',(acl or '').strip('{}'))
roles={'anon','authenticated','service_role'}
for r in rs:
 for role,_ in aclentries(r['acl']):
  if role:roles.add(role)
 for p in r['policies'] or []:roles.update(p['roles'])
for f in fs:
 for role,_ in aclentries(f['acl']):
  if role:roles.add(role)
roles-={'postgres','public'}
sqls=['create role '+ident(r)+';' for r in sorted(roles)]+['create schema auth;create schema account_private;create schema badge_private;set check_function_bodies=off;','create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting(\'request.jwt.claim.sub\',true),\'\')::uuid$$;grant usage on schema auth,account_private to authenticated,anon;']
for r in rs:
 cols=[]
 for c in r['columns']:
  if (table(r).removeprefix('public.'),c['name']) in generated:continue
  cols.append(ident(c['name'])+' '+c['type']+(' not null' if c['notnull'] else '')+(' default '+c['default'] if c['default'] else ''))
 sqls.append('create table '+table(r)+'('+','.join(cols)+');')
sqls += [f['definition']+';' for f in fs]
for r in rs:
 for c in r['columns']:
  if (table(r).removeprefix('public.'),c['name']) in generated:sqls.append('alter table '+table(r)+' add column '+ident(c['name'])+' '+c['type']+' generated always as ('+c['default']+') stored;')
for typ in ['p','u','c','f']:
 for r in rs:
  for c in r['constraints'] or []:
   if c['type']==typ:sqls.append('alter table '+table(r)+' add constraint '+ident(c['name'])+' '+c['definition']+';')
sqls+= [i+';' for i in extra['indexes']]
priv={'r':'select','a':'insert','w':'update','d':'delete','D':'truncate','x':'references','t':'trigger','m':'maintain','X':'execute'}
for r in rs:
 t=table(r);sqls.append('revoke all on '+t+' from public,anon,authenticated;')
 for role,permissions in aclentries(r['acl']):
  if role=='postgres':continue
  perms=[priv[c] for c in permissions if c in priv]
  if perms:sqls.append('grant '+','.join(perms)+' on '+t+' to '+(ident(role) if role else 'public')+';')
 for c in r['column_acl'] or []:
  for role,permissions in aclentries(c['acl']):
   if role=='postgres':continue
   for code in permissions:
    if code in priv:sqls.append('grant '+priv[code]+'('+ident(c['column'])+') on '+t+' to '+(ident(role) if role else 'public')+';')
 if r['relrowsecurity']:sqls.append('alter table '+t+' enable row level security;')
 if r['relforcerowsecurity']:sqls.append('alter table '+t+' force row level security;')
 for p in r['policies'] or []:
  sqls.append('create policy '+ident(p['policyname'])+' on '+t+' as '+p['permissive']+' for '+p['cmd']+' to '+','.join(ident(x) for x in p['roles'])+(' using ('+p['qual']+')' if p['qual'] else '')+(' with check ('+p['with_check']+')' if p['with_check'] else '')+';')
 for tr in r['triggers'] or []:sqls.append(tr['definition']+';')
for f in fs:
 if f['acl'] is None:continue
 sqls.append('revoke all on function '+f['signature']+' from public,anon,authenticated;')
 for role,permissions in aclentries(f['acl']):
  if role!='postgres' and 'X' in permissions:sqls.append('grant execute on function '+f['signature']+' to '+(ident(role) if role else 'public')+';')
Path('/private/tmp/wn-clone-schema.sql').write_text('\n'.join(sqls))
env={k:v for k,v in os.environ.items() if not k.startswith('PG')};env['LC_ALL']='C';checks=[]
with tempfile.TemporaryDirectory(prefix='wn-fullgraph-') as td:
 d=Path(td);sock=d/'s';sock.mkdir()
 def run(args,**kw):return subprocess.run(list(map(str,args)),text=True,capture_output=True,env=env,**kw)
 assert run([PG/'initdb','-D',d/'db','-U','postgres','--auth=trust','--encoding=UTF8']).returncode==0
 assert run([PG/'pg_ctl','-D',d/'db','-l',d/'log','-o',f"-k {sock} -c listen_addresses=''",'-w','start']).returncode==0
 def sql(s,name,error=None):
  r=run([PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'],input=s)
  if error:assert r.returncode and error in r.stderr,(name,r.stderr)
  else:assert not r.returncode,(name,r.stderr)
  checks.append(name);return r.stdout.strip()
 try:
  sql('\n'.join(sqls),'restore actual 20-table graph')
  sql((R/'supabase/candidates/wrong_note_phase2/preflight.sql').read_text(),'preflight')
  ids=[str(uuid.uuid5(uuid.NAMESPACE_URL,'wn-review-fixture-'+str(i))) for i in range(8)];u,v,src,cid,sid,kid,a,b=ids
  sql(f"insert into auth.users(id)values('{u}'),('{v}');insert into source_posts(id,source,external_post_id,url,title)values('{src}','synthetic','review','https://example.invalid/review','Synthetic');insert into content_items(id,source_post_id,source_content_key,slug,content_type,title,source_url,is_active)values('{cid}','{src}','review','review','exam','Synthetic','https://example.invalid/review',true);insert into exams(content_item_id,year,grade_level,exam_month,exam_type)values('{cid}',2025,1,3,'national_mock');insert into exam_subjects(id,content_item_id,source_subject_key,raw_subject_label,is_active)values('{sid}','{cid}','math','수학',true);insert into mock_grade_feature_control(singleton,policy_enabled,decimal_enabled)values(true,true,true);insert into answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,fetched_at,scoring_version,verification_status)values('{kid}','{sid}','{cid}','공통',1,3,6,'Synthetic','https://example.invalid/review',repeat('1',64),now(),'mixed-v3-decimal','READY');insert into exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)values('{kid}',1,'multiple_choice',1.5,array[1]::smallint[],false,gen_random_uuid()),('{kid}',2,'multiple_choice',2.5,array[2]::smallint[],false,gen_random_uuid()),('{kid}',3,'multiple_choice',2,array[3]::smallint[],false,gen_random_uuid());update answer_key_versions set status='published',is_current=true,verified_at=now()where id='{kid}';",'synthetic catalog publish')
  ctx=f"set role authenticated;set request.jwt.claim.sub='{u}';";other=f"set role authenticated;set request.jwt.claim.sub='{v}';"
  call=f"select submit_mock_attempt('{a}',null,'{kid}',null,'mixed-v3-decimal',jsonb_build_array(jsonb_build_object('question_number',1,'choice',2),jsonb_build_object('question_number',3,'choice',3)));"
  before=sql(ctx+call,'APP90 submit before candidate');print('APP90 submission passed')
  fingerprint="select md5(jsonb_build_object('attempts',(select jsonb_agg(to_jsonb(t) order by id) from mock_exam_attempts t),'answers',(select jsonb_agg(to_jsonb(t) order by attempt_id,question_number) from mock_exam_answers t),'snapshots',(select jsonb_agg(to_jsonb(t) order by attempt_id) from mock_exam_result_snapshots t))::text);"
  h=sql(fingerprint,'source fingerprint before')
  package=R/'supabase/candidates/wrong_note_phase2'
  sql((package/'candidate.sql').read_text(),'candidate')
  sql((package/'verify.sql').read_text(),'verify')
  sql((package/'dry_run.sql').read_text(),'dry-run')
  assert sql(fingerprint,'source fingerprint after')==h
  assert sql(ctx+call,'APP90 retry after candidate')==before
  notes=json.loads(sql(ctx+"select list_own_wrong_notes('all');",'own notes'));assert len(notes)==2 and {x['points'] for x in notes}=={1.5,2.5}
  assert sql(other+"select list_own_wrong_notes('all');",'other owner')=='[]'
  sql((package/'stop.sql').read_text(),'stop');sql(ctx+"select list_own_wrong_notes('all');",'stopped access','permission denied')
  assert sql(ctx+call,'APP90 retry while notebook stopped')==before
  sql((package/'resume.sql').read_text(),'resume');assert len(json.loads(sql(ctx+"select list_own_wrong_notes('all');",'resumed notes')))==2
  sql((package/'candidate.sql').read_text(),'candidate replay safe refusal','already exists');assert sql(fingerprint,'replay source unchanged')==h
  sql(ctx+f"delete from mock_exam_attempts where id='{a}';",'APP90 delete score')
  assert len(json.loads(sql(ctx+"select list_own_wrong_notes('all');",'notes preserved after score deletion')))==2
  sql(ctx+call.replace(a,b),'new attempt before erasure')
  sql(f"insert into account_deletion_requests(subject_id,requested_at,scheduled_deletion_at,state)values('{u}',now(),now()+interval '14 days','DELETION_PENDING');",'lifecycle pending')
  sql(ctx+"select list_own_wrong_notes('all');",'pending denied','AUTH_REQUIRED')
  sql(f"update account_deletion_requests set state='ERASING' where subject_id='{u}';delete from mock_exam_attempts where id='{b}';",'erasure personal phase removes attempt')
  assert sql('select count(*) from wrong_note_preserved_answers;','no archive recreation during ERASING')=='2'
  sql(f"delete from auth.users where id='{u}';",'auth erasure cascade')
  assert sql('select count(*) from wrong_note_preserved_answers;','erased notebook count')=='0'
  result=dict(checks=checks,passed=len(checks),tables=len(rs),functions=len(fs),production_writes=0,synthetic_only=True,external_limits=['Auth/JWT harness supplied locally; hosted Auth/Worker HTTP E2E NOT_TESTED','study-event badge queue dependency outside captured graph; no study write exercised','No live migration; full platform clone not claimed'])
  Path('/private/tmp/wn-clone-result.json').write_text(json.dumps(result,indent=2));print(json.dumps(result))
 finally:run([PG/'pg_ctl','-D',d/'db','-m','immediate','-w','stop'])

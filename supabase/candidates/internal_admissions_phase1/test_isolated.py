"""Disposable local PostgreSQL 17 tests. Synthetic identities; no remote connection."""
from contextlib import contextmanager
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from uuid import UUID,uuid4
import json
import os
import socket
import subprocess
import tempfile
import unittest
import sys

ROOT=Path(__file__).resolve().parents[3]
HERE=Path(__file__).resolve().parent
BIN=Path('/opt/homebrew/opt/postgresql@17/bin')
A='00000000-0000-0000-0000-000000000001';B='00000000-0000-0000-0000-000000000002'
C=json.loads((ROOT/'data/internal_admissions/track_a_catalog.json').read_text())['catalog']

def literal(value):return "'"+str(value).replace("'","''")+"'"

@contextmanager
def database():
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')}
 def run(args,**kw):return subprocess.run([str(a) for a in args],capture_output=True,text=True,check=True,timeout=30,env=env,**kw)
 with tempfile.TemporaryDirectory(prefix='ls-adm-',dir='/private/tmp') as name:
  base=Path(name)
  with socket.socket() as sock:sock.bind(('127.0.0.1',0));port=sock.getsockname()[1]
  run([BIN/'initdb','-D',base/'pg','-A','trust','-U','postgres','--no-locale','-E','UTF8'])
  run([BIN/'pg_ctl','-D',base/'pg','-l',base/'postgres.log','-o',f'-p {port} -h 127.0.0.1 -k {name}','start'])
  try:
   def sql(q):return run([BIN/'psql','-X','-qAt','-h','127.0.0.1','-p',port,'-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1'],input=q).stdout.strip()
   sql((ROOT/'supabase/candidates/internal_grades_phase1/fixture.sql').read_text())
   sql((ROOT/'supabase/candidates/internal_grades_phase1/candidate.sql').read_text())
   sql((HERE/'fixture.sql').read_text());sql((HERE/'candidate.sql').read_text());sql((HERE/'catalog_seed.sql').read_text())
   yield sql
  finally:run([BIN/'pg_ctl','-D',base/'pg','-m','fast','stop'])

class GoalSqlTest(unittest.TestCase):
 @classmethod
 def setUpClass(cls):cls.db=database();cls.sql=staticmethod(cls.db.__enter__())
 @classmethod
 def tearDownClass(cls):cls.db.__exit__(None,None,None)
 def setUp(self):
  self.sql('delete from public.internal_admissions_goals;delete from public.student_target_universities;update public.internal_admissions_rule_catalog set active=true;')
 def call(self,name,args='',owner=A,allowed=True):
  q=f"set test.uid={literal(owner)};set test.allowed={literal('true' if allowed else 'false')};set role authenticated;select public.{name}({args});"
  raw=self.sql(q);return json.loads(raw) if raw else None
 def save(self,key=None,expected=0,request=None,catalog=0,owner=A):
  return self.call('internal_admissions_goal_save',','.join((literal(key or str(uuid4())),str(expected),literal(request or str(uuid4())),literal(C[catalog]['id']))),owner)
 def remove(self,g,request=None,owner=A):return self.call('internal_admissions_goal_remove',','.join((literal(g['id']),str(g['revision']),literal(request or str(uuid4())))),owner)
 def fails(self,code,fn):
  with self.assertRaises(subprocess.CalledProcessError) as caught:fn()
  self.assertIn(code,caught.exception.stderr)
 def test_catalog(self):self.assertEqual(len(self.call('internal_admissions_catalog')),3)
 def test_save_reuses_existing_interest_and_preserves_fields(self):
  key=str(uuid4());self.sql(f"insert into public.student_target_universities(id,user_id,university_id,status,source,priority,intended_division) values('{key}','{A}','{C[0]['university_id']}','interested','onboarding',3,'기존관심');")
  g=self.save();self.assertEqual(g['target_university_id'],key)
  self.assertEqual(self.sql(f"select priority||':'||intended_division||':'||source from public.student_target_universities where id='{key}'"),'3:기존관심:onboarding')
 def test_other_campus_reuses_same_university_interest(self):
  g=self.save();h=self.save(catalog=1);self.assertEqual(g['target_university_id'],h['target_university_id'])
 def test_application_is_not_repurposed(self):
  key=str(uuid4());self.sql(f"insert into public.student_target_universities(id,user_id,university_id,admission_year,status,source) values('{key}','{A}','{C[0]['university_id']}',2028,'planned','my');")
  g=self.save();self.assertNotEqual(g['target_university_id'],key)
  self.assertEqual(self.sql(f"select status from public.student_target_universities where id='{key}'"),'planned')
 def test_same_request_returns_original_revision_after_later_save(self):
  key=str(uuid4());q=str(uuid4());g=self.save(key=key,request=q);self.save(key=key,expected=1,catalog=1)
  replay=self.save(key=key,request=q);self.assertEqual(g,replay)
 def test_changed_request_rejected(self):
  key=str(uuid4());q=str(uuid4());self.save(key=key,request=q)
  self.fails('REQUEST_REUSED',lambda:self.save(key=key,request=q,catalog=1))
 def test_cas_conflict(self):
  g=self.save();self.fails('REVISION_CONFLICT',lambda:self.save(key=g['id'],expected=0,catalog=1))
 def test_history_keeps_catalog_snapshot(self):
  g=self.save();self.save(key=g['id'],expected=1,catalog=1)
  self.assertEqual(self.sql(f"select string_agg(catalog_snapshot->>'campus',',' order by revision) from public.internal_admissions_goal_revisions where id='{g['id']}'"),'서울,미래')
 def test_duplicate_active_goal_rejected(self):
  self.save();self.fails('GOAL_ALREADY_EXISTS',lambda:self.save())
 def test_cross_owner_list_and_write(self):
  g=self.save();self.assertEqual(self.call('internal_admissions_goal_list',owner=B),[])
  self.fails('REVISION_CONFLICT',lambda:self.save(key=g['id'],expected=1,catalog=1,owner=B))
  self.fails('REVISION_CONFLICT',lambda:self.remove(g,owner=B))
 def test_cross_owner_same_catalog_allowed(self):self.save();self.assertEqual(self.save(owner=B)['revision'],1)
 def test_rls_hides_history(self):
  self.save();self.assertEqual(self.sql(f"set test.uid='{B}';set role authenticated;select count(*) from public.internal_admissions_goal_revisions"),'0')
 def test_direct_write_forbidden(self):
  self.fails('permission denied',lambda:self.sql(f"set test.uid='{A}';set role authenticated;delete from public.internal_admissions_goals;"))
 def test_account_gate(self):
  self.fails('AUTH_REQUIRED',lambda:self.call('internal_admissions_catalog',allowed=False))
  self.fails('AUTH_REQUIRED',lambda:self.call('internal_admissions_goal_list',allowed=False))
 def test_no_auth(self):self.fails('AUTH_REQUIRED',lambda:self.call('internal_admissions_catalog',owner=''))
 def test_remove_keeps_general_interest_and_erases_snapshots(self):
  g=self.save();self.remove(g);self.assertEqual(self.call('internal_admissions_goal_list'),[])
  self.assertEqual(self.sql('select count(*) from public.internal_admissions_goal_revisions'),'0')
  self.assertEqual(self.sql('select count(*) from public.student_target_universities'),'1')
 def test_delete_idempotency_and_replay_tombstone(self):
  key=str(uuid4());q=str(uuid4());g=self.save(key=key,request=q);deleteq=str(uuid4());self.remove(g,deleteq);self.remove(g,deleteq)
  self.fails('RECORD_DELETED',lambda:self.save(key=key,request=q));self.fails('RECORD_DELETED',lambda:self.save(key=key))
 def test_parent_deletion_erases_and_prevents_replay(self):
  key=str(uuid4());q=str(uuid4());g=self.save(key=key,request=q)
  self.sql(f"set test.uid='{A}';set role authenticated;delete from public.student_target_universities where id='{g['target_university_id']}'")
  self.assertEqual(self.sql('select count(*) from public.internal_admissions_goal_revisions'),'0')
  self.fails('RECORD_DELETED',lambda:self.save(key=key,request=q));self.assertEqual(self.call('internal_admissions_goal_list'),[])
 def test_catalog_immutable_and_revocable(self):
  self.fails('CATALOG_IMMUTABLE',lambda:self.sql("update public.internal_admissions_rule_catalog set metadata=jsonb_set(metadata,'{campus}','\"changed\"')"))
  self.sql(f"update public.internal_admissions_rule_catalog set active=false where id='{C[0]['id']}'")
  self.fails('CATALOG_NOT_FOUND',lambda:self.save())
 def test_interest_limit(self):
  for i in range(100,105):
   key=str(UUID(int=i));self.sql(f"insert into public.universities values('{key}','합성대학') on conflict do nothing;insert into public.student_target_universities(user_id,university_id,status,source) values('{A}','{key}','interested','my');")
  self.fails('INTEREST_LIMIT',lambda:self.save())
 def test_same_request_concurrent(self):
  key=str(uuid4());q=str(uuid4())
  with ThreadPoolExecutor(max_workers=2) as pool:results=list(pool.map(lambda _:self.save(key=key,request=q),range(2)))
  self.assertEqual(results[0],results[1]);self.assertEqual(self.sql('select count(*) from public.internal_admissions_goal_revisions'),'1')
 def test_concurrent_same_catalog_one_goal(self):
  def action(_):
   try:return self.save()
   except subprocess.CalledProcessError as e:return 'GOAL_ALREADY_EXISTS' if 'GOAL_ALREADY_EXISTS' in e.stderr else e.stderr
  with ThreadPoolExecutor(max_workers=2) as pool:results=list(pool.map(action,range(2)))
  self.assertEqual(sum(isinstance(r,dict) for r in results),1);self.assertIn('GOAL_ALREADY_EXISTS',results)
 def test_sql_to_engine_owner_adapter(self):
  sys.path.insert(0,str(ROOT))
  from tool.internal_admissions.service import dispatch
  context=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,curriculum='2022',school_office='SYNTHETIC',school_code='SYNTHETIC')
  values=dict(subject_name='합성 국어',subject_group='국어',category='common',scheme='rank5',rank_grade=2,credits=3,achievement='B',achievement_distribution={'A':20,'B':30,'C':20,'D':20,'E':10})
  self.call('internal_grade_save',','.join([literal(str(uuid4())),'0',literal(str(uuid4())),literal(json.dumps(context))+"::jsonb",literal(json.dumps(values))+"::jsonb"]))
  test=self
  class Backend:
   def rpc(self,name,params):
    if params:raise AssertionError('No write or supplied actual rows expected')
    return test.call(name)
  result=dispatch('internal_admissions_analyze',dict(p_catalog_id=C[0]['id'],p_scenario=None,p_csat=None),Backend())
  self.assertEqual(result['actual']['components']['grade_a']['value'],'90')
  self.assertEqual(result['actual']['input_snapshot'][0]['revision'],1)
 def test_application_identity_conflict_is_explicit(self):
  self.sql(f"insert into public.student_target_universities(user_id,university_id,status,source) values('{A}','{C[0]['university_id']}','planned','my');")
  self.fails('INTEREST_IDENTITY_CONFLICT',lambda:self.save())
 def test_actual_grade_records_unchanged(self):
  before=self.sql("select coalesce(jsonb_agg(to_jsonb(t))::text,'[]') from public.internal_grade_records t")
  g=self.save();self.remove(g);self.assertEqual(self.sql("select coalesce(jsonb_agg(to_jsonb(t))::text,'[]') from public.internal_grade_records t"),before)

if __name__=='__main__':
 suite=unittest.defaultTestLoader.loadTestsFromTestCase(GoalSqlTest);result=unittest.TextTestRunner(verbosity=2).run(suite)
 (HERE/'test-result.json').write_text(json.dumps(dict(synthetic=True,production_changes=False,tests=result.testsRun,failures=len(result.failures),errors=len(result.errors),passed=result.wasSuccessful()),indent=2)+'\n')
 raise SystemExit(0 if result.wasSuccessful() else 1)

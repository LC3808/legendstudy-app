"""Pure import contract + actual existing calendar SQL on disposable PG17 only."""
from concurrent.futures import ThreadPoolExecutor
from copy import deepcopy
from datetime import date,timedelta,datetime,timezone
import hashlib
import json
from pathlib import Path
import socket
import subprocess
import tempfile
import unittest
from uuid import uuid4
from calendar_import import CalendarError,apply_plan,plan_import,schedule_payload,digest

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'supabase/candidates/internal_admissions_calendar_20261212'
SOURCE='64460758af9a70be5c84e93006113aef6ea29345'
RECORDS=json.loads((OUT/'reviewed-events.json').read_text())['records']
ADMIN='00000000-0000-4000-8000-000000000001';OWNER='00000000-0000-4000-8000-000000000002';OTHER='00000000-0000-4000-8000-000000000003'
HASHES={}
def original(path):
    value=subprocess.run(['git','show',SOURCE+':'+path],cwd=ROOT,check=True,capture_output=True).stdout
    HASHES[path]=hashlib.sha256(value).hexdigest();return value.decode()
def lab_fixture(path):
    # Reuse the exact isolated LAB dependencies without adding LAB product SQL
    # to this independent meal/calendar delivery branch.
    value=subprocess.run(['git','show','e782a722966388252601c0d722852ee0c072a6ca:'+path],cwd=ROOT,check=True,capture_output=True).stdout
    HASHES[path]=hashlib.sha256(value).hexdigest()
    return value.decode()

def literal(v):
    if v is None:return 'null'
    if isinstance(v,(dict,list)):v=json.dumps(v,ensure_ascii=False)
    return "'"+str(v).replace("'","''")+"'"
def first():return deepcopy(RECORDS[0])
def plan(records,existing=()):return plan_import(records,list(existing),request_namespace=str(uuid4()))

class Contract(unittest.TestCase):
    def test_actual_six_official_events(self):
        self.assertEqual(len(RECORDS),6)
        self.assertEqual({x['campus'] for x in RECORDS},{'서울','죽전'})
        self.assertTrue(all(schedule_payload(x)['verification_status']=='VERIFIED' for x in RECORDS))
    def test_planned_never_published(self):
        r=first();r.update(date_status='planned',publish=True)
        with self.assertRaisesRegex(CalendarError,'UNCONFIRMED'):schedule_payload(r)
        r['publish']=False;self.assertEqual(schedule_payload(r)['verification_status'],'PENDING')
    def test_national_not_cast_to_university(self):
        r=first();r['scope_kind']='national'
        with self.assertRaisesRegex(CalendarError,'NATIONAL'):schedule_payload(r)
    def test_explicit_exact_scope(self):
        for key,value in [('division_names',['전체']),('admission_names',[]),('division_names',['국어 국문학과','국어국문학과'])]:
            r=first();r[key]=value
            with self.assertRaises(CalendarError):schedule_payload(r)
    def test_invalid_types_dates_time(self):
        for key,value in [('academic_year',True),('reviewed','true'),('publish','true'),('event_date','2026-02-30'),('event_time','25:00')]:
            r=first();r[key]=value
            with self.assertRaises(CalendarError):schedule_payload(r)
    def test_source_conflict_cannot_publish(self):
        r=first();r['source_conflicts']=['earlier public notice differs']
        with self.assertRaisesRegex(CalendarError,'UNCONFIRMED'):schedule_payload(r)
    def test_unsupported_regular_separate(self):
        r=first();r['admission_type']='정시'
        with self.assertRaisesRegex(CalendarError,'SUSI_ONLY'):schedule_payload(r)
    def test_missing_hash_or_revision_rejected(self):
        for k in ('sha256','revision','checked_on'):
            r=first();r['source'].pop(k)
            with self.assertRaises(CalendarError):schedule_payload(r)
    def test_no_change_skipped(self):
        r=first();old=dict(schedule_payload(r),id=str(uuid4()),revision=1)
        self.assertEqual(plan([r],[old])['items'],[])
    def test_correction_requires_explicit_id(self):
        r=first();old=dict(schedule_payload(r),id=str(uuid4()),revision=1);r['event_date']='2026-12-19'
        with self.assertRaisesRegex(CalendarError,'CORRECTION_EVENT_ID_REQUIRED'):plan([r],[old])
        r['event_id']=old['id'];self.assertEqual(plan([r],[old])['items'][0]['params']['p_id'],old['id'])
    def test_other_title_correction_preserves_key(self):
        r=first();r.update(event_type='OTHER',milestone='application_open');old=dict(schedule_payload(r),id=str(uuid4()),revision=1);r['title']='접수 시작 정정'
        with self.assertRaisesRegex(CalendarError,'CORRECTION_EVENT_ID_REQUIRED'):plan([r],[old])
        r['event_id']=old['id'];self.assertEqual(plan([r],[old])['items'][0]['params']['p_id'],old['id'])
    def test_multistage_uses_other(self):
        r=first();r.update(event_type='STAGE_RESULT',milestone='stage_result',stage=2)
        with self.assertRaisesRegex(CalendarError,'MILESTONE_EVENT_TYPE'):schedule_payload(r)
        r['event_type']='OTHER';self.assertEqual(schedule_payload(r)['event_type'],'OTHER')
    def test_source_key_identity_cannot_move(self):
        r=first();old=dict(schedule_payload(r),id=str(uuid4()),revision=1);r['campus']='미래'
        with self.assertRaisesRegex(CalendarError,'IDENTITY_CHANGED'):plan([r],[old])
    def test_campus_ambiguity_rejected(self):
        r=first();old=dict(schedule_payload(r),id=str(uuid4()),revision=1);old['campus']='미래';old['source_note']='legacy'
        with self.assertRaisesRegex(CalendarError,'AMBIGUOUS_CAMPUS'):plan([r],[old])
    def test_overlap_not_silent_broader_scope_rewrite(self):
        r=first();old=dict(schedule_payload(r),id=str(uuid4()),revision=1);old['division_names']+=['영어영문학과'];old['source_note']='legacy'
        with self.assertRaisesRegex(CalendarError,'OVERLAPPING_SCOPE'):plan([r],[old])
    def test_duplicate_request_scope_rejected(self):
        r=first();other=deepcopy(r);other['key']+='-duplicate'
        with self.assertRaisesRegex(CalendarError,'OVERLAPPING_SCOPE'):plan([r,other])
    def test_plan_tamper_rejected_before_rpc(self):
        p=plan([first()]);p['items'][0]['params']['p_schedule']['event_date']='2026-12-22'
        with self.assertRaisesRegex(CalendarError,'PLAN_CHANGED'):apply_plan(p,None)

class ExistingSql(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory(prefix='calendar-adapter-pg-');t=Path(cls.tmp.name);cls.t=t
        cls.bin=Path('/opt/homebrew/opt/postgresql@17/bin')
        with socket.socket() as s:s.bind(('127.0.0.1',0));cls.port=s.getsockname()[1]
        def command(args):subprocess.run(args,check=True,capture_output=True)
        command([str(cls.bin/'initdb'),'-D',str(t/'db'),'-A','trust','-U','fixture_admin','--no-locale','-E','UTF8'])
        command([str(cls.bin/'pg_ctl'),'-D',str(t/'db'),'-l',str(t/'log'),'-o',f'-p {cls.port} -h 127.0.0.1 -k {t}','start'])
        cls.sql('create role postgres login nosuperuser;create role anon;create role authenticated;create role service_role;grant anon,authenticated to postgres;create database calendar_test owner postgres;',bootstrap=True)
        for p in ['supabase/validation/admissions_dday/fixture.sql','supabase/migrations/20260926000100_day_targets.sql','supabase/migrations/20260930000100_day_targets_least_privilege.sql','supabase/migrations/20261008000600_student_application_foundation.sql','supabase/validation/admissions_dday/lifecycle_fixture.sql','supabase/candidates/admissions_dday_20261120/preimage_my_application_save.sql','supabase/candidates/admissions_dday_20261120/install.sql']:
            cls.sql(original(p))
        for r in RECORDS:
            cls.sql(f"insert into universities(id,name,slug)values('{r['university_id']}','공개대학','{r['university_id']}') on conflict do nothing;")
    @classmethod
    def tearDownClass(cls):
        subprocess.run([str(cls.bin/'pg_ctl'),'-D',str(cls.t/'db'),'stop','-m','immediate'],check=True,capture_output=True);cls.tmp.cleanup()
    @classmethod
    def sql(cls,q,actor=None,bootstrap=False):
        if actor:q='set role authenticated;set request.jwt.claims='+literal(dict(sub=actor,role='authenticated',exp=4102444800))+';'+q
        p=subprocess.run([str(cls.bin/'psql'),'-X','-h','127.0.0.1','-p',str(cls.port),'-U','fixture_admin' if bootstrap else 'postgres','-d','postgres' if bootstrap else 'calendar_test','-Atq','-v','ON_ERROR_STOP=1'],input=q,text=True,capture_output=True)
        if p.returncode:raise RuntimeError(p.stderr)
        return p.stdout.strip()
    def rpc(self,name,params,actor=ADMIN):
        raw=self.sql(f"select public.{name}({','.join(literal(x) for x in params.values())});",actor)
        return json.loads(raw) if raw else None
    def catalog(self):return self.rpc('admin_admission_schedules',{})['schedules']
    def events(self,actor=OWNER):return self.rpc('my_admission_day_events',{},actor)['events']
    def test_full_existing_contract(self):
        outer=self
        class Backend:
            def rpc(self,name,params):return outer.rpc(name,params)
        backend=Backend();p=plan(RECORDS)
        receipts=apply_plan(p,backend);self.assertEqual(len(receipts),6)
        self.assertEqual(apply_plan(p,backend),receipts,'Exact persisted plan replay returns original receipts')
        self.assertEqual(self.sql('select count(*) from admission_schedule_revisions;'),'6')
        self.assertEqual(plan_import(RECORDS,self.catalog(),request_namespace=str(uuid4()))['items'],[])
        r=first();app_params=dict(p_id=None,p_revision=0,p_year=2027,p_university=r['university_id'],p_division='국어국문학과',p_admission_type='수시',p_admission_name='추천형',p_request_key=str(uuid4()))
        application=self.sql("select my_application_save("+','.join(literal(x) for x in app_params.values())+');',OWNER)
        self.assertEqual(len(self.events()),3);self.assertEqual(self.events(OTHER),[])
        event=next(x for x in self.events() if x['event_type']=='INITIAL_RESULT')
        self.rpc('my_admission_day_event_action',dict(p_event_id=event['official_event_id'],p_action='dismiss',p_expected_revision=event['revision'],p_request_key=str(uuid4())),OWNER)
        old=next(x for x in self.catalog() if x['id']==event['official_event_id'])
        corrected=first();corrected.update(event_id=old['id'],supersedes_revision=old['revision'],event_date='2026-12-19')
        corrected['source']['revision']='SYNTHETIC_CORRECTION_TEST';corrected['source']['note']='합성 정정 테스트 전용, 실제 공식 일자 아님'
        correction=plan([corrected],self.catalog());apply_plan(correction,backend)
        hidden=next(x for x in self.events() if x['official_event_id']==old['id']);self.assertEqual(hidden['status'],'DISMISSED');self.assertIsNone(hidden['day_target_id'])
        self.assertEqual(self.sql(f"select count(*) from admission_schedule_revisions where event_id='{old['id']}';"),'2')
        self.rpc('my_admission_day_event_action',dict(p_event_id=old['id'],p_action='restore',p_expected_revision=hidden['revision'],p_request_key=str(uuid4())),OWNER)
        restored=next(x for x in self.events() if x['official_event_id']==old['id']);self.assertEqual(restored['event_date'],'2026-12-19');self.assertEqual(restored['status'],'ACTIVE')
        # Nonadmin import, stale CAS and source-revision edits remain server rejected.
        with self.assertRaisesRegex(RuntimeError,'ADMIN_REQUIRED'):self.rpc('admin_admission_schedule_save',p['items'][0]['params'],OTHER)
        stale=deepcopy(correction['items'][0]['params']);stale['p_request_key']=str(uuid4())
        with self.assertRaisesRegex(RuntimeError,'SCHEDULE_CHANGED'):self.rpc('admin_admission_schedule_save',stale)
        with self.assertRaisesRegex(RuntimeError,'IMMUTABLE'):self.sql("update admission_schedule_revisions set snapshot='{}';")
        # Exact scope excludes regular admission; no inferred application or outcome.
        app_params.update(p_id=None,p_admission_type='정시',p_request_key=str(uuid4()))
        self.sql("select my_application_save("+','.join(literal(x) for x in app_params.values())+');',OTHER);self.assertEqual(self.events(OTHER),[])
        self.sql(f"insert into account_deletion_requests(subject_id,state)values('{OWNER}','DELETION_PENDING');")
        with self.assertRaisesRegex(RuntimeError,'ACCOUNT_RESTRICTED'):self.events()
        self.sql(f"delete from auth.users where id='{OWNER}';")
        self.assertEqual(self.sql(f"select count(*) from student_schedule_preferences where owner_id='{OWNER}';"),'0')
        self.assertEqual(self.sql(f"select count(*) from student_schedule_actions where owner_id='{OWNER}';"),'0')
        self.assertEqual(self.sql('select count(*) from admission_schedule_revisions;'),'7','public source history survives account erasure')
    def test_z_interest_projection_default_off(self):
        # New interest bridge is separate from the free LAB installation package.
        fixture=lab_fixture('supabase/candidates/internal_admissions_phase1/fixture.sql')
        self.sql('create table public.student_target_universities'+fixture.split('create table public.student_target_universities',1)[1])
        self.sql((OUT/'interest-install.sql').read_text())
        self.assertEqual(self.sql('select admissions_private.interest_calendar_enabled();'),'f')
        uni=RECORDS[0]['university_id'];tid=str(uuid4())
        self.sql(f"insert into student_target_universities(id,user_id,university_id,admission_year,intended_division,status,source)values('{tid}','{OTHER}','{uni}',2027,'국어국문학과','interested','my');",OTHER)
        self.assertEqual(self.events(OTHER),[],'OFF preserves existing actual-application-only behavior')
        with self.assertRaisesRegex(RuntimeError,'REAL_APPWEB_AUTH_ERASURE'):self.sql((OUT/'interest-enable.sql').read_text())
        self.sql("set legendstudy.calendar_interest_verified='yes';"+(OUT/'interest-enable.sql').read_text())
        rows=self.events(OTHER);self.assertEqual(len(rows),3)
        self.assertTrue(all(x['association_kind']=='interest' for x in rows))
        self.assertTrue(all('import_key=' not in x['source_note'] for x in rows),'No importer internals in student source note')
        event=rows[0]
        self.rpc('my_admission_day_event_action',dict(p_event_id=event['official_event_id'],p_action='dismiss',p_expected_revision=event['revision'],p_request_key=str(uuid4())),OTHER)
        self.sql(f"delete from student_target_universities where id='{tid}';",OTHER)
        hidden=next(x for x in self.events(OTHER) if x['official_event_id']==event['official_event_id']);self.assertEqual(hidden['status'],'DISMISSED');self.assertFalse(hidden['can_restore'])
        self.sql(f"insert into student_target_universities(id,user_id,university_id,admission_year,intended_division,status,source)values('{tid}','{OTHER}','{uni}',2027,'국어국문학과','interested','my');",OTHER)
        hidden=next(x for x in self.events(OTHER) if x['official_event_id']==event['official_event_id']);self.assertEqual(hidden['status'],'DISMISSED');self.assertTrue(hidden['can_restore'])
        self.rpc('my_admission_day_event_action',dict(p_event_id=event['official_event_id'],p_action='restore',p_expected_revision=hidden['revision'],p_request_key=str(uuid4())),OTHER)
        self.assertEqual(next(x for x in self.events(OTHER) if x['official_event_id']==event['official_event_id'])['status'],'ACTIVE')
        # Null year is not guessed. Explicit LAB goal context is separately reused.
        fresh='00000000-0000-4000-8000-000000000004';unknown=str(uuid4())
        self.sql(f"insert into student_target_universities(id,user_id,university_id,status,source)values('{unknown}','{fresh}','{uni}','interested','my');",fresh)
        self.assertEqual(self.events(fresh),[])
        self.sql(lab_fixture('supabase/candidates/internal_grades_phase1/candidate.sql'))
        self.sql(lab_fixture('supabase/candidates/internal_admissions_phase1/candidate.sql'))
        seed=lab_fixture('supabase/candidates/internal_admissions_phase1/catalog_seed.sql')
        import re
        for university in set(re.findall(r'"university_id": "([0-9a-f-]{36})"',seed)):
            self.sql(f"insert into universities(id,name,slug)values('{university}','공개대학','{university}') on conflict do nothing;")
        self.sql(seed);self.sql((OUT/'interest-connect-lab.sql').read_text())
        cat=json.loads(self.sql("select metadata from internal_admissions_rule_catalog where metadata->>'key'='yonsei-seoul-2028-korean';"))
        synthetic=schedule_payload(first());synthetic.update(academic_year=2028,event_date='2027-12-20',admission_names=[cat['track']],source_note='SYNTHETIC INTEREST-GOAL SQL TEST ONLY',title='합성 목표 일정')
        event2028=self.rpc('admin_admission_schedule_save',dict(p_id=None,p_expected_revision=0,p_request_key=str(uuid4()),p_schedule=synthetic))
        goal=self.rpc('internal_admissions_goal_save',dict(p_id=str(uuid4()),p_expected=0,p_request=str(uuid4()),p_catalog_id=cat['id']),fresh)
        self.assertEqual([x['official_event_id'] for x in self.events(fresh) if x['status']=='ACTIVE'],[event2028['id']])
        self.rpc('internal_admissions_goal_remove',dict(p_id=goal['id'],p_expected=1,p_request=str(uuid4())),fresh)
        self.assertFalse(any(x['status']=='ACTIVE' for x in self.events(fresh)))
        # New target and publication may overlap; entry reconciliation is the
        # documented repair boundary, without a late catalog/owner lock reversal.
        racer=str(uuid4());self.sql(f"insert into auth.users values('{racer}');insert into profiles(id)values('{racer}');")
        concurrent_event=schedule_payload(first());concurrent_event.update(event_type='OTHER',title='합성 동시 일정',source_note='SYNTHETIC CONCURRENCY TEST ONLY')
        def publish():return self.rpc('admin_admission_schedule_save',dict(p_id=None,p_expected_revision=0,p_request_key=str(uuid4()),p_schedule=concurrent_event))
        def interest():return self.sql(f"set statement_timeout='5s';insert into student_target_universities(user_id,university_id,admission_year,intended_division,status,source)values('{racer}','{uni}',2027,'국어국문학과','interested','my');",racer)
        with ThreadPoolExecutor(2) as pool:
            one=pool.submit(publish);two=pool.submit(interest);published=one.result(timeout=10);two.result(timeout=10)
        self.assertEqual(sum(x['official_event_id']==published['id'] and x['status']=='ACTIVE' for x in self.events(racer)),1)
        self.assertEqual(self.sql(f"select count(*) from student_schedule_preferences where owner_id='{racer}' and official_event_id='{published['id']}';"),'1')
        # Same user/event shared between interest and application: no second card.
        self.sql("select my_application_save(null,0,2027,"+literal(uni)+",'국어국문학과','수시','추천형',"+literal(str(uuid4()))+");",OTHER)
        self.assertEqual(len([x for x in self.events(OTHER) if x['status']=='ACTIVE']),4)
        self.assertTrue(all(x['association_kind']=='both' for x in self.events(OTHER)))
        manual=self.sql(f"insert into day_targets(owner_id,title,event_date)values('{OTHER}','수동 보존','2027-01-01') returning id;",OTHER)
        self.sql((OUT/'interest-off.sql').read_text())
        self.assertEqual(len([x for x in self.events(OTHER) if x['status']=='ACTIVE']),4,'Application dates survive interest OFF')
        self.assertEqual(self.sql(f"select count(*) from day_targets where id='{manual}';"),'1')
        self.assertFalse(any(x['status']=='ACTIVE' for x in self.events(fresh)))
        self.sql("set legendstudy.calendar_interest_verified='yes';"+(OUT/'interest-enable.sql').read_text())
        self.sql(f"insert into account_deletion_requests(subject_id,state)values('{OTHER}','DELETION_PENDING');")
        with self.assertRaisesRegex(RuntimeError,'ACCOUNT_RESTRICTED'):self.events(OTHER)
        self.sql(f"delete from auth.users where id='{OTHER}';")
        self.assertEqual(self.sql(f"select count(*) from student_schedule_preferences where owner_id='{OTHER}';"),'0')
        self.assertEqual(self.sql(f"select count(*) from student_schedule_actions where owner_id='{OTHER}';"),'0')
        self.assertEqual(self.sql(f"select count(*) from student_target_universities where user_id='{OTHER}';"),'0')

    def test_live_function_definition_match(self):
        expected={'admin_admission_schedule_save(uuid,integer,uuid,jsonb)':'140c93a464e4f50b059e6d15589aa981','admin_admission_schedules()':'daac7c8f6b2a383c9bfdff797d7f8de8','my_admission_day_event_action(uuid,text,integer,uuid)':'33aeae17b471ad76e3bb0a01027a12ce','my_admission_day_events()':'e19f6f6dd7bb91ecbe636f6e0eb18b5d'}
        for signature,md5 in expected.items():self.assertEqual(self.sql(f"select md5(pg_get_functiondef('public.{signature}'::regprocedure));"),md5)

if __name__=='__main__':
    suite=unittest.TestSuite([unittest.defaultTestLoader.loadTestsFromTestCase(Contract),unittest.defaultTestLoader.loadTestsFromTestCase(ExistingSql)])
    result=unittest.TextTestRunner(verbosity=2).run(suite)
    report=dict(status='PASS' if result.wasSuccessful() else 'FAIL',tests_run=result.testsRun,source_commit=SOURCE,original_source_sha256=HASHES,official_public_events=len(RECORDS),production_writes=0,verified_at=datetime.now(timezone.utc).isoformat(),scope='Pure adapter + existing deployed-equivalent SQL/RLS/lifecycle on disposable PG17; synthetic users, real official event facts; positive Auth/Storage/APPWEB not tested')
    report['interest_manifest']=json.loads((OUT/'interest-manifest.json').read_text())
    report['test_sha256']=hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
    (OUT/'test-result.json').write_text(json.dumps(report,indent=2)+'\n');raise SystemExit(not result.wasSuccessful())

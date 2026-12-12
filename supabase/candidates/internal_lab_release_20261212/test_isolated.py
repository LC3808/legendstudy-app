"""Disposable loopback PG only; no host/DSN arguments, no real Auth/JWT claim."""
import concurrent.futures
import datetime
import json
import pathlib
import socket
import subprocess
import tempfile
import time
import uuid
from build_release import build, HERE, ROOT

BIN=pathlib.Path('/opt/homebrew/opt/postgresql@17/bin')
U='00000000-0000-0000-0000-000000000001'
V='00000000-0000-0000-0000-000000000002'
checks=[]
def check(name,ok=True):
    assert ok,name
    checks.append(name)
def j(v): return "'"+json.dumps(v,ensure_ascii=False).replace("'","''")+"'::jsonb"
def rid():return str(uuid.uuid4())
def run(args,**kw):
    p=subprocess.run(args,text=True,capture_output=True,**kw)
    if p.returncode:raise RuntimeError(p.stderr)
    return p

with tempfile.TemporaryDirectory(prefix='internal-lab-release-pg-') as tmp:
    t=pathlib.Path(tmp)
    with socket.socket() as s:s.bind(('127.0.0.1',0));port=s.getsockname()[1]
    run([str(BIN/'initdb'),'-D',str(t/'db'),'-A','trust','-U','postgres','--no-locale','-E','UTF8'])
    run([str(BIN/'pg_ctl'),'-D',str(t/'db'),'-l',str(t/'pg.log'),'-o',f'-p {port} -h 127.0.0.1 -k {tmp}','start'])
    base=[str(BIN/'psql'),'-X','-h','127.0.0.1','-p',str(port),'-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1','-Atq']
    def sql(q,error=None):
        p=subprocess.run(base,input=q,text=True,capture_output=True)
        if error:
            assert p.returncode and error in p.stderr,(error,p.stderr)
            return None
        assert not p.returncode,p.stderr
        return p.stdout.strip()
    def owner(q,error=None,user=U):return sql(f"set role authenticated;set test.uid='{user}';"+q,error)
    def enable(name):sql(f"select internal_lab_release.set_feature('{name}',true);")
    try:
        # Synthetic dependencies only. auth.uid() session setting is NOT a JWT.
        sql('''create role anon;create role authenticated;create role service_role;create schema auth;create schema account_private;create schema storage;
create table auth.users(id uuid primary key);
create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('test.uid',true),'')::uuid$$;
create table public.account_deletion_requests(subject_id uuid primary key,state text not null);
create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text,name text,unique(bucket_id,name));alter table storage.objects enable row level security;
grant usage on schema auth,storage to anon,authenticated;grant select,insert on storage.objects to anon,authenticated;
create policy unrelated_fixture_read on storage.objects for select to authenticated using(bucket_id='unrelated-fixture');
insert into storage.buckets values('unrelated-fixture','unrelated-fixture',false,1000,array['image/png']);
insert into storage.objects(bucket_id,name)values('unrelated-fixture','safe');
insert into auth.users values('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');
set check_function_bodies=false;'''+(HERE/'observed-lifecycle.sql').read_text()+'''
set check_function_bodies=true;
revoke all on schema account_private from public,anon,authenticated;
revoke all on all functions in schema account_private from public,anon,authenticated;
''')
        sql((ROOT/'supabase/candidates/internal_admissions_phase1/fixture.sql').read_text())
        # Observed hosted defaults are intentionally broad. Candidate access must
        # be safe under these defaults, not just a vanilla PostgreSQL installation.
        sql('alter default privileges in schema public grant all on tables to anon,authenticated,service_role;alter default privileges in schema public grant execute on functions to anon,authenticated,service_role;')
        manifest=build();install=(HERE/'install.sql').read_text()
        # A failure at end must roll back the entire installation and all grants.
        sql(install.replace('\ncommit;\n',"\nselect 1/0;\ncommit;\n"),error='division by zero')
        check('atomic_install_failure_no_partial_schema',sql("select to_regclass('public.internal_grade_records') is null and to_regnamespace('internal_lab_release') is null;")=='t')
        sql(install)
        check('initial_all_capabilities_off',all(v is False for k,v in json.loads(sql('select internal_lab_capabilities();')).items() if k!='revision'))
        check('anon_capability_safe_dto',json.loads(sql('set role anon;select internal_lab_capabilities();'))['peer_comparison'] is False)
        sql((HERE/'20-postflight.sql').read_text());check('postflight_off_acl_rls_buckets')
        sql(install,error='RELEASE_ALREADY_INSTALLED');check('reinstall_refused_preserves_data')
        sql("select internal_lab_release.set_feature('grades',true);",error='REAL_VERIFICATION_REQUIRED');check('enable_requires_real_checks')
        sql("update internal_lab_release.evidence set status='PASS_ISOLATED',reference='synthetic',verified_at=now();select internal_lab_release.set_feature('grades',true);",error='REAL_VERIFICATION_REQUIRED');check('isolated_evidence_cannot_enable')
        owner("select internal_lab_release.set_feature('grades',true);",error='permission denied');check('client_cannot_enable')
        owner('select internal_grade_list();',error='permission denied');check('off_grade_rpc_denied')
        check('off_does_not_break_other_storage',owner('select count(*) from storage.objects;')=='1')
        # Control-path test only. These attestations exist solely in this disposable
        # database, never in installation SQL or persisted operational evidence.
        sql("update internal_lab_release.evidence set status='PASS_REAL',reference='SYNTHETIC_CONTROL_PATH_ONLY_NOT_ACTUAL_AUTH',verified_at=now();")
        sql("select internal_lab_release.set_feature('targets',true);",error='GRADES_DEPENDENCY_OFF');check('target_dependency_guard')
        enable('grades');enable('targets');enable('personal_insights');enable('admissions_analysis');enable('school_exams')
        check('enabled_capabilities_scoped',json.loads(sql('select internal_lab_capabilities();'))['grades'] is True)
        check('anon_upload_default_grant_not_restored',sql("select has_function_privilege('anon','school_exam_begin_upload(uuid,jsonb,text,jsonb)','EXECUTE');")=='f')
        check('service_default_table_grant_removed',sql("select has_table_privilege('service_role','internal_grade_records','SELECT');")=='f')
        check('service_default_rpc_grant_removed',sql("select has_function_privilege('service_role','internal_grade_list()','EXECUTE');")=='f')
        check('private_helper_default_grant_not_restored',sql("select has_function_privilege('authenticated','school_exam_queue_erasure()','EXECUTE');")=='f')
        check('peer_ai_remain_off',json.loads(sql('select internal_lab_capabilities();'))['ai_generation'] is False)
        owner("insert into internal_grade_records values(gen_random_uuid(),auth.uid(),1,false);",error='permission denied');check('direct_write_denied_when_enabled')
        c=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,school_office='SYNTHETIC',school_code='SYNTHETIC_A',curriculum='2022')
        v=dict(subject_name='합성 과목',subject_group='수학',scheme='rank5',credits=3,rank_grade=2)
        gid=rid();request=rid()
        save=f"select internal_grade_save('{gid}',0,'{request}',{j(c)},{j(v)});"
        first=json.loads(owner(save));check('grade_save_enabled',first['revision']==1)
        check('idempotent_retry',json.loads(owner(save))==first)
        check('other_owner_no_rows',json.loads(owner('select internal_grade_list();',user=V))==[])
        owner(f"select internal_grade_save('{gid}',1,'{rid()}',{j(c)},{j(v)});",user=V,error='NOT_FOUND');check('foreign_cas_denied')
        cat=sql('select id from internal_admissions_rule_catalog order by id limit 1;');goal=rid()
        goalq=f"select internal_admissions_goal_save('{goal}',0,'{rid()}','{cat}');"
        savedgoal=json.loads(owner(goalq));check('goal_enabled_real_contract',savedgoal['revision']==1)
        sid=rid();sp=dict(title='합성 가정',scenario=None,csat=dict(source_kind='scenario',areas={'math':2}))
        check('scenario_saved_separate',json.loads(owner(f"select internal_admissions_scenario_save('{sid}',0,'{rid()}','{cat}',{j(sp)});"))['revision']==1)
        check('scenario_did_not_mutate_actual',sql(f"select revision from internal_grade_records where id='{gid}';")=='1')
        meta=dict(office_code='SYNTH',school_code='001',school_name='합성학교',academic_year=2026,grade=2,semester=1,exam_type='midterm',exam_name='합성',subject='수학',curriculum='2022')
        files=[dict(hash='a'*64,mime='image/png',size=100,page_count=1,ordinal=0)]
        uploadrequest=rid();uploadq=f"select school_exam_begin_upload('{uploadrequest}',{j(meta)},'question',{j(files)});"
        upload=json.loads(owner(uploadq));path=upload['paths'][0]
        check('school_idempotent_upload',json.loads(owner(uploadq))==upload)
        owner(f"insert into storage.objects(bucket_id,name)values('school-exam-private','{path}');")
        check('school_owner_storage_visible',owner("select count(*) from storage.objects where bucket_id='school-exam-private';")=='1')
        check('school_other_storage_hidden',owner("select count(*) from storage.objects where bucket_id='school-exam-private';",user=V)=='0')
        owner(f"select school_exam_finish_upload('{uploadrequest}');")
        check('school_raw_not_public',json.loads(sql("set role anon;select school_exam_search('{}',false);"))==[])
        # Synthetic control-path derivative attestation only. No production review
        # adapter exists, and these SQL updates are NOT an operator release recipe.
        sql(f"update school_exam_assets set validated=true,public_path='synthetic/derivative',public_sha256=source_sha256,public_mime=mime,public_page_count=page_count where upload_id='{upload['id']}';update school_exam_uploads set status='approved',technical_approved=true,rights_approved=true,synthetic=true where id='{upload['id']}';insert into storage.objects(bucket_id,name)values('school-exam-public','synthetic/derivative');")
        check('school_reviewed_derivative_visible',sql("set role anon;select count(*) from storage.objects where bucket_id='school-exam-public';")=='1')
        # Concurrency CAS: a single correction wins, no duplicate revision.
        def correction(_):
            try:return owner(f"select internal_grade_save('{gid}',1,'{rid()}',{j(c)},{j(v)});")
            except AssertionError:return None
        with concurrent.futures.ThreadPoolExecutor(2) as pool:replies=list(pool.map(correction,range(2)))
        check('concurrent_cas_one_winner',sum(r is not None for r in replies)==1)
        check('revision_history_preserved',sql(f"select count(*) from internal_grade_revisions where id='{gid}';")=='2')
        # Batch late CAS failure rolls back its first successful insert.
        bnew=rid();items=[dict(id=bnew,expected_revision=0,context=c,values=v),dict(id=gid,expected_revision=0,context=c,values=v)]
        owner(f"select internal_grade_save_batch('{rid()}',{j(items)});",error='REVISION_CONFLICT')
        check('batch_atomic_rollback',sql(f"select count(*) from internal_grade_records where id='{bnew}';")=='0')
        # Preserve draft and reject raw source photos.
        draft=dict(version=1,context={},rows=[dict(id=rid(),expected_revision=0,values={'subject_name':''})])
        check('draft_saved',json.loads(owner(f"select internal_grade_draft_save('{rid()}',0,{j(draft)});"))['revision']==1)
        owner(f"select internal_grade_draft_save('{rid()}',1,{j(dict(draft,source_photo='RAW'))});",error='DRAFT_PAYLOAD');check('raw_photo_draft_forbidden')
        # Actual observed lifecycle lock is held while deletion moves to PENDING.
        # Wait for advisory acquisition in pg_locks, no timing-only success claim.
        blocker=subprocess.Popen(base,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True)
        blocker.stdin.write(f"begin;select account_private.lock_subject('{U}');insert into account_deletion_requests values('{U}','DELETION_PENDING');select pg_sleep(1.5);commit;\n");blocker.stdin.close()
        for _ in range(100):
            if sql("select count(*) from pg_locks where locktype='advisory' and granted;")!='0':break
            time.sleep(.01)
        else:raise AssertionError('lifecycle lock never acquired')
        start=time.monotonic();owner(f"select internal_grade_save('{rid()}',0,'{rid()}',{j(c)},{j(v)});",error='AUTH_REQUIRED')
        check('pending_lifecycle_wait_then_denied',time.monotonic()-start>.3)
        blocker.wait(timeout=5);assert blocker.returncode==0,blocker.stderr.read()
        check('pending_owner_read_hidden',json.loads(owner('select internal_grade_list();'))==[])
        # Existing deletion phase erases target interests while pending. New hooks
        # must not obstruct that trusted cleanup or immutable revision purge.
        sql(f"delete from student_target_universities where user_id='{U}';")
        check('pending_target_cleanup_not_blocked',sql(f"select deleted from internal_admissions_goals where id='{goal}';")=='t')
        sql(f"delete from account_deletion_requests where subject_id='{U}';")
        sql((HERE/'30-off.sql').read_text())
        check('off_cascades_dependent_flags',all(x is False for k,x in json.loads(sql('select internal_lab_capabilities();')).items() if k!='revision'))
        owner('select internal_grade_list();',error='permission denied');check('off_existing_client_rpc_denied')
        check('off_preserves_history_and_draft',sql(f"select (select count(*) from internal_grade_revisions where id='{gid}')=2 and (select count(*) from internal_grade_drafts)=1;")=='t')
        check('off_other_bucket_unchanged',owner('select count(*) from storage.objects;')=='1')
        check('off_school_helper_returns_false',sql("set role anon;select school_exam_object_allowed('synthetic/derivative',false,true);")=='f')
        sql("create policy synthetic_bad_permissive on storage.objects for select to anon using(bucket_id='school-exam-public');")
        check('off_storage_restrictive_blocks_or_bypass',sql("set role anon;select count(*) from storage.objects where bucket_id='school-exam-public';")=='0')
        sql('drop policy synthetic_bad_permissive on storage.objects;')
        enable('grades');check('guarded_reenable_existing_history',len(json.loads(owner('select internal_grade_list();')))==1)
        # Final auth deletion cascades facts, revisions, drafts, requests, goals.
        sql(f"delete from auth.users where id='{U}';")
        for table in ['internal_grade_records','internal_grade_revisions','internal_grade_requests','internal_grade_command_requests','internal_grade_drafts','internal_admissions_goals','internal_admissions_goal_revisions','internal_admissions_goal_requests','internal_grade_scenarios','internal_admissions_scenario_revisions','internal_admissions_scenario_requests','school_exam_uploads','school_exam_assets','school_exam_contribution_events']:
            check('auth_cascade_'+table,sql(f'select count(*) from {table};')=='0')
        check('school_erasure_outbox_kept',sql("select count(*) from school_exam_erasure_jobs where completed_at is null;")=='2')
        check('storage_purge_not_falsely_claimed',sql("select count(*) from storage.objects where bucket_id like 'school-exam-%';")=='2')
        owner(save,error='AUTH_REQUIRED');check('erased_subject_cannot_replay')
        sql((HERE/'30-off.sql').read_text());sql((HERE/'20-postflight.sql').read_text())
        result={'status':'PASS','count':len(checks),'checks':checks,'install_sha256':manifest['install_sha256'],'verified_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'scope':'Disposable PostgreSQL 17 SQL/RLS/ACL/lifecycle concurrency; auth.uid synthetic GUC only. Real Auth/JWT/PostgREST/Storage APIs/account-worker/app-web NOT_TESTED.'}
        (HERE/'test-result.json').write_text(json.dumps(result,indent=2)+'\n')
        print(json.dumps(result,ensure_ascii=False))
    finally:
        run([str(BIN/'pg_ctl'),'-D',str(t/'db'),'stop','-m','immediate'])

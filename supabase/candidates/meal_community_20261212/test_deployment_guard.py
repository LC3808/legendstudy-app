"""Fail-closed deployment guard against fixed synthetic PostgreSQL and mocked CLI execution."""
from pathlib import Path
import importlib.util
import subprocess
from unittest.mock import patch

HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
P=['psql','-X','-h','127.0.0.1','-p','55447','-U','postgres','-v','ON_ERROR_STOP=1','-Atq']
DB='meal_guard_test'
count=0

def sql(q, success=True):
    r=subprocess.run(P+['-d',DB],input=q,text=True,capture_output=True)
    assert (r.returncode==0)==success, r.stderr
    return r

def guard(success,label):
    global count
    sql((HERE/'deployment_guard.sql').read_text(),success)
    count+=1; print('PASS',label)
for q in ['drop database if exists '+DB,'create database '+DB]:
    subprocess.run(P+['-d','postgres','-c',q],check=True)
sql((HERE/'fixture.sql').read_text().replace('create role anon;create role authenticated;create role service_role;',''))
guard(False,'absent schema stops deployment')
sql((HERE/'apply.sql').read_text())
guard(False,'core without notifications stops deployment')
for path in ['supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql','supabase/candidates/study_badges_v1/notification-extension.sql']:
    sql((ROOT/path).read_text())
sql((HERE/'notifications.sql').read_text())
guard(True,'complete private schema with gates OFF permits deployment')
sql("update storage.buckets set public=true where id='meal-photos'")
guard(False,'public bucket stops deployment')
sql("update storage.buckets set public=false where id='meal-photos';update meal_private.policy set enabled=true")
guard(False,'active service stops staged deployment')
sql('update meal_private.policy set enabled=false;drop policy meal_media_gateway_only on storage.objects')
guard(False,'missing restrictive policy stops deployment')
spec=importlib.util.spec_from_file_location('deploy',HERE/'deploy_functions.py')
module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
commands=[]
def fail_guard(command,**kwargs):
    commands.append(command)
    if command[0]=='supabase': raise subprocess.CalledProcessError(1,command)
with patch.object(module.subprocess,'run',side_effect=fail_guard):
    try: module.run(Path('/synthetic/prepared'),True)
    except subprocess.CalledProcessError: pass
    else: raise AssertionError('guard failure ignored')
assert not any('deploy' in c for c in commands)
count+=1;print('PASS wrapper never executes functions deploy after guard failure')
commands=[]
with patch.object(module.subprocess,'run',side_effect=lambda command,**kw:commands.append(command)):
    module.run(Path('/synthetic/prepared'),True)
assert [c[1:3] for c in commands[2:]]==[['db','query'],['functions','deploy'],['functions','deploy']]
assert '--workdir' in commands[-1] and '/synthetic/prepared' in commands[-1]
count+=1;print('PASS wrapper orders guard before isolated worker deployment')
print(f'{count} deployment guard checks passed')

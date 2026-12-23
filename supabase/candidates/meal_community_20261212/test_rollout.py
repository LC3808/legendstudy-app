"""Repeatable rollout smoke test. Only a fixed loopback synthetic DB is replaced."""
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[3]
candidate = Path(__file__).resolve().parent
psql = ['psql', '-X', '-h', '127.0.0.1', '-p', '55447', '-U', 'postgres',
        '-v', 'ON_ERROR_STOP=1', '-Atq']
db = 'meal_rollout_test'

def sql(text, allowed_error=None):
    result = subprocess.run(psql + ['-d', db], input=text, text=True,
                            capture_output=True)
    if allowed_error:
        assert result.returncode and allowed_error in result.stderr, result.stderr
    else:
        assert not result.returncode, result.stderr
    return result.stdout.strip()

def apply(name):
    return sql((candidate / name).read_text())

subprocess.run(psql + ['-d', 'postgres', '-c', 'drop database if exists ' + db], check=True)
subprocess.run(psql + ['-d', 'postgres', '-c', 'create database ' + db], check=True)
sql((candidate / 'fixture.sql').read_text().replace(
    'create role anon;create role authenticated;create role service_role;', ''))
apply('apply.sql')
for file in ['supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql',
             'supabase/candidates/study_badges_v1/notification-extension.sql']:
    sql((root / file).read_text())
apply('notifications.sql')
assert sql('select not enabled and not notifications_enabled from meal_private.policy') == 't'
print('PASS both default gates OFF')
apply('image_privacy.sql')
apply('report_visibility.sql')
apply('activate.sql')
assert sql('select enabled and not notifications_enabled from meal_private.policy') == 't'
apply('disable.sql')
assert sql('select not enabled and not notifications_enabled from meal_private.policy') == 't'
print('PASS activate and disable')
sql("insert into meal_private.notification_settings(user_id) values('00000000-0000-4000-8000-000000000001')")
sql((candidate / 'notifications_rollback.sql').read_text(), 'LIVE_NOTIFICATION_DATA_PRESERVE')
print('PASS used notification settings prevent removal')
sql('delete from meal_private.notification_settings')  # synthetic fixture only
apply('notifications_rollback.sql')
print('PASS unused notification rollback')
apply('notifications.sql')
print('PASS notification reapply')
apply('notifications_rollback.sql')
sql("insert into meal_private.acceptance values('00000000-0000-4000-8000-000000000001','meal-v1',now())")
sql((candidate / 'rollback.sql').read_text(), 'LIVE_DATA_PRESERVE_AND_REVIEW')
print('PASS accepted terms prevent core removal even without posts')
sql('delete from meal_private.acceptance')  # synthetic fixture only
apply('rollback.sql')
assert sql("select to_regnamespace('meal_private') is null") == 't'
print('PASS unused core rollback')
print('7 rollout checks passed')

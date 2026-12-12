#!/usr/bin/env python3
"""Create/delete ONLY a new local badge_test_<uuid> database; no production connection.
Requires disposable PG17 server already running locally on --port (default55453).
Runs original B consumer install, candidate, scenario tests, then drops its own test DB.
"""
import argparse,subprocess,uuid
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--port',type=int,default=55453);p.add_argument('--pg-bin',default='/opt/homebrew/opt/postgresql@17/bin');a=p.parse_args()
base=Path(__file__).resolve().parent;db='badge_test_'+uuid.uuid4().hex
args=['-h','127.0.0.1','-p',str(a.port)]
def run(program,more):subprocess.run([str(Path(a.pg_bin)/program),*args,*more],check=True)
run('createdb',[db])
try:
 run('psql',['-X','-d',db,'-v','ON_ERROR_STOP=1','-f',str(base/'fixture.sql'),'-f',str(base.parent/'notification_consumer_recovery/20261130113342_personal_notification_consumer.sql'),'-f',str(base/'20261201130901_badge_engine_candidate.sql')])
 subprocess.run(['python3',str(base/'isolation_test.py'),'--database',db,'--port',str(a.port)],check=True)
finally:run('dropdb',[db])

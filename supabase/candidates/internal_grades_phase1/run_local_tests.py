"""Create, test, then remove a disposable PostgreSQL cluster; never connect remotely."""
from pathlib import Path
import json
import os
import shutil
import socket
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
PG = Path('/opt/homebrew/opt/postgresql@17/bin')
if not (PG / 'initdb').is_file():
    raise SystemExit('PostgreSQL 17 binaries required at /opt/homebrew/opt/postgresql@17/bin')
# The fixture runner deliberately has a fixed localhost-only endpoint. Never
# reset or use an already-running instance at this port.
with socket.socket() as probe:
    try:
        probe.bind(('127.0.0.1', 55479))
    except OSError:
        raise SystemExit('Port 55479 occupied: refusing to touch an existing server')

def run(args, **kwargs):
    return subprocess.run([str(x) for x in args], check=True, capture_output=True,
                          text=True, **kwargs)

cluster = Path(tempfile.mkdtemp(prefix='internal-grades-synthetic-'))
data = cluster / 'data'
started = False
try:
    run([PG / 'initdb', '-D', data, '-A', 'trust', '--encoding=UTF8', '--locale=C'])
    run([PG / 'pg_ctl', '-D', data, '-l', cluster / 'postgres.log', '-o',
         f'-p 55479 -h 127.0.0.1 -k {cluster}', '-w', 'start'])
    started = True
    run([PG / 'psql', '-X', '-h', '127.0.0.1', '-p', '55479', '-d', 'postgres',
         '-v', 'ON_ERROR_STOP=1', '-f', HERE / 'fixture.sql', '-f', HERE / 'candidate.sql'])
    env = {**os.environ, 'PATH': str(PG) + os.pathsep + os.environ.get('PATH', '')}
    result = run(['python3', HERE / 'test_runtime.py'], env=env)
    parsed = json.loads(result.stdout)
    assert parsed['status'] == 'PASS'
    (HERE / 'test-result.json').write_text(result.stdout)
    print(result.stdout, end='')
    batch_result = run(['python3', HERE / 'test_batch_runtime.py'], env=env)
    assert json.loads(batch_result.stdout)['status'] == 'PASS'
    (HERE / 'batch-test-result.json').write_text(batch_result.stdout)
    print(batch_result.stdout, end='')
except subprocess.CalledProcessError as error:
    print(error.stderr)
    raise
finally:
    if started:
        run([PG / 'pg_ctl', '-D', data, '-m', 'immediate', '-w', 'stop'])
    shutil.rmtree(cluster)

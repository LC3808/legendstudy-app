"""Own disposable synthetic PostgreSQL cluster, never an existing/hosted DB."""
import json,os,shutil,socket,subprocess,tempfile
from pathlib import Path
HERE=Path(__file__).resolve().parent
GRADE=HERE.parent/'internal_grades_phase1'
PG=Path('/opt/homebrew/opt/postgresql@17/bin')
with socket.socket() as probe:
 try:probe.bind(('127.0.0.1',55481))
 except OSError:raise SystemExit('Refusing occupied test port 55481')
(HERE/'test-result.json').unlink(missing_ok=True)
env={k:v for k,v in os.environ.items() if not k.startswith('PG')};env['PATH']=str(PG)+os.pathsep+env.get('PATH','')
def run(args,**kw):return subprocess.run([str(x) for x in args],capture_output=True,text=True,check=True,env=env,**kw)
folder=Path(tempfile.mkdtemp(prefix='insight-synthetic-'));started=False
try:
 run([PG/'initdb','-D',folder/'pg','-A','trust','-U','postgres','--locale=C','--encoding=UTF8'])
 run([PG/'pg_ctl','-D',folder/'pg','-l',folder/'log','-o',f'-p 55481 -h 127.0.0.1 -k {folder}','start']);started=True
 run([PG/'psql','-X','-h','127.0.0.1','-p','55481','-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1','-f',GRADE/'fixture.sql','-f',GRADE/'candidate.sql','-f',HERE/'fixture.sql','-f',HERE/'candidate.sql'])
 result=run(['python3',HERE/'test_runtime.py']);assert json.loads(result.stdout)['status']=='PASS'
 (HERE/'test-result.json').write_text(result.stdout);print(result.stdout)
except subprocess.CalledProcessError as e:
 print(e.stderr);raise
finally:
 if started:run([PG/'pg_ctl','-D',folder/'pg','-m','immediate','stop'])
 shutil.rmtree(folder)

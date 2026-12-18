"""Own disposable PostgreSQL cluster only; no production connection accepted."""
import subprocess,tempfile,pathlib,socket,os,json
BIN='/opt/homebrew/opt/postgresql@17/bin/'
ROOT=pathlib.Path(__file__).resolve().parent
from pathlib import Path
import hashlib,time,uuid
import psycopg
from digital_queue import consume,pending
from exam_read import SCHEMA,PROMPT
from validate_source import inspect

def exercise(folder,port):
 db=psycopg.connect(host=folder,port=port,dbname='postgres',user='postgres',autocommit=True)
 run=db.execute
 def role(i):
    run('reset role')
    if i:
        run('set role authenticated')
        run("select set_config('request.uid',%s,false)",(str(uuid.UUID(int=i)),))
 class Store:
    def __init__(self):self.objects={}
    def from_(self,b):self.bucket=b;return self
    def upload(self,path,data,file_options=None):
        run('insert into storage.objects(bucket_id,name) values(%s,%s)',(self.bucket,path))
        self.objects[self.bucket,path]=data
    def download(self,path):
        assert run('select 1 from storage.objects where bucket_id=%s and name=%s',(self.bucket,path)).fetchone()
        return self.objects[self.bucket,path]
    def remove(self,paths):
        for p in paths:self.objects.pop((self.bucket,p),None)
 store=Store()
 wire=json.load(open('begin.json'))
 files=[Path(f'upload{i}.jpg') for i in range(len(wire['p_files']))]
 start=time.monotonic()
 manifest=[]
 for i,p in enumerate(files):
    a=inspect(p)
    manifest.append(dict(hash=a['sha256'],mime=a['mime'],ordinal=i,size=a['size'],page_count=1))
 role(1)
 assert wire['p_files']==manifest and wire['p_role']=='question'
 meta=wire['p_metadata']
 rid=uuid.UUID(wire['p_request'])
 assert str(rid)==json.load(open('finish.json'))['p_request']
 begin=run("select school_exam_begin_upload(%s,%s::jsonb,'question',%s::jsonb)",(rid,json.dumps(meta),json.dumps(manifest))).fetchone()[0]
 uid=begin['id']
 for path,src in zip(begin['paths'],files,strict=True):
    store.from_('school-exam-private').upload(path,src.read_bytes())
 run("select school_exam_finish_upload(%s)",(rid,))
 role(0)
 assert str(pending(db)[0][0])==uid
 def ocr(p):
    return json.loads(subprocess.check_output([os.environ['VISION_CLI'],str(p)]))
 def auth(upload,hashes):
    from exam_read import scoped_readers
    import exam_read
    from unittest.mock import patch
    def cached(png,model,cache,limit,key,*,prompt=PROMPT):
        name=hashlib.sha256(png+model.encode()+prompt.encode()+json.dumps(SCHEMA).encode()).hexdigest()
        row=json.loads((cache/(name+'.json')).read_text())
        assert row['status']=='received' and row['hash']==name
        return row
    base,detail=scoped_readers(Path('replay'),1,'offline')
    def wrap(fn):
        def invoke(*args):
            with patch.object(exam_read,'read_once',cached):
                return fn(*args)
        return invoke
    return wrap(base),wrap(detail)
 def work(fn):return consume(db,store,uid,'work',ocr,fn)
 print('begin',uid,flush=True)
 assert work(lambda *_:None)=='scan_only'
 print('scan',time.monotonic()-start,flush=True)
 def versions():
    return run('select public.school_exam_private_versions(%s)',(uid,)).fetchone()[0]
 role(1)
 print('preview before digital',len(versions()),flush=True)
 role(0)
 db.close()
 db=psycopg.connect(host=folder,port=port,dbname='postgres',user='postgres',autocommit=True)
 run=db.execute
 assert str(pending(db)[0][0])==uid
 assert work(auth)=='staged'
 print('stored',time.monotonic()-start,flush=True)
 assert work(auth)=='reused' and not pending(db)
 doc=run('select document from school_exam_digital').fetchone()[0]
 ref=json.load(open('reference.json'))
 assert doc['source_id']==ref['source_id']
 for x,y in zip(doc['questions'],ref['questions'],strict=True):
    assert x==dict(y,registry_id=doc['registry_id'])
 role(1)
 vs=versions()
 original=run("select school_exam_files(%s)",(uid,)).fetchone()[0]
 print('versions',len(original),[v['kind'] for v in vs],flush=True)
 dest=Path('preview');dest.mkdir(exist_ok=True)
 for v in vs+original:
    b=store.from_(v['bucket']).download(v['path'])
    assert hashlib.sha256(b).hexdigest()==v['sha256']
    if 'kind' in v:(dest/(v['kind']+str(v.get('ordinal',''))+'.pdf')).write_bytes(b)
 assert {'digital1','digital2','scanned'}<=set(v['kind'] for v in vs)
 (dest/'files.json').write_text(json.dumps(vs))
 print('download',time.monotonic()-start,flush=True)
 role(2)
 assert not versions() and not run('select 1 from storage.objects').fetchone()
 role(1)
 run('select school_exam_withdraw(%s,1)',(uid,))
 assert not versions() and not run('select 1 from storage.objects').fetchone()
 role(0)
 assert not run('select 1 from school_exam_digital').fetchone()
 assert run("select count(*) from school_exam_erasure_jobs where path like 'digital/%'").fetchone()[0]==3+sum(bool(q['graph']) for q in doc['questions'])
 print('withdraw and other owner PASS')

if __name__ != "__main__":
 raise RuntimeError("standalone only")
os.umask(0o077)
with tempfile.TemporaryDirectory(prefix='school-exam-pg-') as t:
 p=pathlib.Path(t);s=socket.socket();s.bind(('127.0.0.1',0));port=s.getsockname()[1];s.close()
 def run(args,**kw):
  r=subprocess.run(args,text=True,capture_output=True,**kw)
  if r.returncode: print(r.stderr);r.check_returncode()
  return r
 run([BIN+'initdb','-D',str(p/'db'),'-A','trust','-U','postgres','--no-locale','-E','UTF8'])
 run([BIN+'pg_ctl','-D',str(p/'db'),'-l',str(p/'pg.log'),'-o',f"-p {port} -h '' -k {t}",'start'])
 try:
  def sql(v):return run([BIN+'psql','-h',t,'-p',str(port),'-U','postgres','-v','ON_ERROR_STOP=1','-At'],input=v).stdout
  sql('''create role anon; create role authenticated; create schema auth; create schema storage;
create table auth.users(id uuid primary key);create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('request.uid',true),'')::uuid$$;
create function public.account_service_allowed()returns boolean language sql stable as $$select coalesce(current_setting('request.blocked',true),'no')<>'yes'$$;
create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
create table storage.objects(id uuid primary key default gen_random_uuid(),bucket_id text,name text,unique(bucket_id,name));alter table storage.objects enable row level security;
grant usage on schema auth,storage to anon,authenticated;grant select,insert on storage.objects to anon,authenticated;
insert into auth.users values('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');''')
  sql("set legendstudy.isolated='yes';"+(ROOT/'candidate.sql').read_text()+(ROOT/'digital_review.sql').read_text())
  from verify_queue import check
  check(t,port)
  exercise(t,port)
 finally:run([BIN+'pg_ctl','-D',str(p/'db'),'stop','-m','immediate'])

"""Loopback-only synthetic review gateway; NOT a Supabase/production server.
Run with PGDATABASE=meal_review. No caller credentials or external DB accepted.
"""
import json,subprocess,uuid,io
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
from pathlib import Path
from PIL import Image
P=['psql','-X','-h','127.0.0.1','-p','55447','-U','postgres','-d','meal_review','-v','ON_ERROR_STOP=1','-Atq']
ROOT=Path('/private/tmp/legendstudy-meal-review-media');ROOT.mkdir(exist_ok=True)
USERS=['00000000-0000-4000-8000-00000000000'+str(n) for n in (1,2,3)]
def sql(q,actor,role='authenticated'):
 r=subprocess.run(P+['-c',f"set test.uid='{actor}';set role {role};"+q],capture_output=True,text=True)
 if r.returncode:raise ValueError(r.stderr)
 return r.stdout.strip()
def rpc(a,d,actor):return json.loads(sql("select public.meal_community('%s','%s'::jsonb)"%(a.replace("'","''"),json.dumps(d).replace("'","''")),actor))
class Handler(BaseHTTPRequestHandler):
 def log_message(self,*args):pass
 def send(self,data,status=200,mime='application/json'):
  b=json.dumps(data).encode() if mime=='application/json' else data
  self.send_response(status);self.send_header('Content-Type',mime);self.send_header('Access-Control-Allow-Origin','*');self.send_header('Cache-Control','no-store');self.end_headers();self.wfile.write(b)
 def do_OPTIONS(self):
  self.send_response(204);self.send_header('Access-Control-Allow-Origin','*');self.send_header('Access-Control-Allow-Headers','content-type,x-review-user');self.send_header('Access-Control-Allow-Methods','POST,OPTIONS');self.end_headers()
 def do_POST(self):
  try:
   n=int(self.headers.get('Content-Length','0'))
   if n<0 or n>5242880:raise ValueError('LIMIT')
   actor=self.headers.get('x-review-user',USERS[0])
   if actor not in USERS:raise ValueError('AUTH')
   body=self.rfile.read(n)
   if self.path.startswith('/upload/'):
    key=str(uuid.UUID(self.path.split('/')[-1]));im=Image.open(io.BytesIO(body));im.load();im=im.convert('RGB');im.thumbnail((1600,1600));out=io.BytesIO();im.save(out,format='PNG');data=out.getvalue()
    sql(f"select public.meal_media_register('{actor}','{key}',{len(data)})",actor,'service_role')
    folder=ROOT/actor;folder.mkdir(exist_ok=True)
    for size,maxdim in [('detail',1600),('feed',640)]:
     copy=im.copy();copy.thumbnail((maxdim,maxdim));copy.save(folder/f'{key}-{size}.png')
    sql(f"select public.meal_media_ready('{actor}','{key}')",actor,'service_role');return self.send({'id':key})
   data=json.loads(body)
   if self.path=='/image':
    path=rpc('image',data,actor)['path'];return self.send((ROOT/path).read_bytes(),mime='image/png')
   if self.path=='/prepare':return self.send({'ready':True})
   if self.path=='/rpc':return self.send(rpc(data['action'],data.get('data',{}),actor))
   self.send({'error':'NOT_FOUND'},404)
  except Exception as e:self.send({'error':str(e)},400)
ThreadingHTTPServer(('127.0.0.1',8765),Handler).serve_forever()

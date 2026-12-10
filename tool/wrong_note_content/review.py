"""Loopback-only review server with revision-scoped append-only SQLite decisions."""
import argparse, copy, hashlib, json, math, secrets, sqlite3, time
from pathlib import Path
from http.server import HTTPServer,BaseHTTPRequestHandler
from urllib.parse import urlparse,parse_qs
import pymupdf as fitz
from refine import digest
CHECKS=['identity','question_complete','shared_complete','explanation_match','answer_points','variant','audio_or_not_applicable']
def validate_regions(regions,sources,ids):
 if set(regions)!= {'question','explanation'}:raise ValueError('REGION_ROLES')
 for role,segs in regions.items():
  if not isinstance(segs,list) or len(segs)>100:raise ValueError('SEGMENTS')
  for s in segs:
   r=s['rect'];p=s['page']
   if type(p)!=int or not 0<=p<sources[ids[role]]['pages']:raise ValueError('PAGE')
   if len(r)!=4 or any(type(v) not in (float,int) or not math.isfinite(v) or not 0<=v<=1 for v in r) or r[0]>=r[2] or r[1]>=r[3]:raise ValueError('RECT')
class ReviewStore:
 def __init__(self,manifest,state):
  self.data=json.loads(Path(manifest).read_text());self.items={i['id']:i for i in self.data['items']};self.state=Path(state).resolve();
  if any(self.state==Path(s['path']).resolve().parent or self.state in Path(s['path']).resolve().parents for s in self.data['sources'].values()):raise ValueError('STATE_MUST_BE_SEPARATE_FROM_SOURCES')
  self.state.mkdir(parents=True,exist_ok=True)
  self.db=sqlite3.connect(self.state/'review.sqlite');self.db.execute('CREATE TABLE IF NOT EXISTS events(seq INTEGER PRIMARY KEY, item TEXT, source_revision TEXT, revision INTEGER, event_id TEXT UNIQUE, payload TEXT, recorded REAL, UNIQUE(item,source_revision,revision))');self.db.commit()
 def get(self,id):
  i=copy.deepcopy(self.items[id]);r=self.db.execute('SELECT payload,revision FROM events WHERE item=? AND source_revision=? ORDER BY revision DESC LIMIT 1',(id,i['content_revision'])).fetchone();i['review_revision']=0
  if r:i.update(json.loads(r[0]));i['review_revision']=r[1]
  return i
 def save(self,id,body):
  if body.get('status') not in ['PENDING','NEEDS_FIX','HOLD','APPROVED']:raise ValueError('STATUS')
  if not isinstance(body.get('reviewer'),str) or not body['reviewer'].strip():raise ValueError('REVIEWER_REQUIRED')
  if not isinstance(body.get('event_id'),str) or not 1<=len(body['event_id'])<=100:raise ValueError('EVENT_ID')
  self.db.execute('BEGIN IMMEDIATE')
  try:
   item=self.get(id)
   if body['source_revision']!=item['content_revision']:raise ValueError('SOURCE_REVISION_CONFLICT')
   old=self.db.execute('SELECT item,source_revision,payload FROM events WHERE event_id=?',(body['event_id'],)).fetchone()
   payload={k:body[k] for k in ['status','reviewer','regions','shared','checks','note','seconds']};payload['publication_allowed']=False
   if type(payload['seconds']) not in (int,float) or not math.isfinite(payload['seconds']) or payload['seconds']<0:raise ValueError('SECONDS')
   if old:
    if old[0]!=id or old[1]!=item['content_revision'] or json.loads(old[2])!=payload:raise ValueError('IDEMPOTENCY_CONFLICT')
    self.db.rollback();return self.get(id)
   if body['expected_revision']!=item['review_revision']:raise ValueError('REVIEW_CONFLICT')
   validate_regions(payload['regions'],self.data['sources'],item['sources'])
   if set(payload['shared'])!={'question','explanation'}:raise ValueError('SHARED_ROLES')
   for role,blocks in payload['shared'].items():
    if len(blocks)>30:raise ValueError('SHARED_LIMIT')
    for b in blocks:
     validate_regions({role:b['segments'],('question' if role=='explanation' else 'explanation'):[]},self.data['sources'],item['sources'])
   if payload['status']=='APPROVED':
    if payload['regions']!=item['regions'] or payload['shared']!=item['shared']:raise ValueError('SAVE_REGIONS_BEFORE_APPROVAL')
    for sid in item['sources'].values():
     if hashlib.sha256(Path(self.data['sources'][sid]['path']).read_bytes()).hexdigest()!=sid:raise ValueError('SOURCE_CHANGED')
    if not all(payload['checks'].get(k) is True for k in CHECKS):raise ValueError('ALL_CHECKS_REQUIRED')
    if not all(payload['regions'].values()):raise ValueError('SOURCE_PAIR_REQUIRED')
   self.db.execute('INSERT INTO events(item,source_revision,revision,event_id,payload,recorded) VALUES(?,?,?,?,?,?)',(id,item['content_revision'],item['review_revision']+1,body['event_id'],json.dumps(payload,ensure_ascii=False),time.time()));self.db.commit();return self.get(id)
  except Exception:self.db.rollback();raise
 def render(self,id,role,index,shared=False):
  i=self.get(id);sid=i['sources'][role];source=self.data['sources'][sid];path=Path(source['path'])
  if hashlib.sha256(path.read_bytes()).hexdigest()!=sid:raise ValueError('SOURCE_CHANGED')
  segs=[s for b in i['shared'][role] for s in b['segments']] if shared else i['regions'][role]
  seg=segs[index];key=digest([sid,seg,2,'png-v1']);dest=self.state/(key+'.png')
  if not dest.exists():
   with fitz.open(path) as doc:
    p=doc[seg['page']];r=seg['rect'];clip=fitz.Rect(*[v*(p.rect.width if n%2==0 else p.rect.height) for n,v in enumerate(r)])
    p.get_pixmap(matrix=fitz.Matrix(2,2),clip=clip).save(dest)
  return dest.read_bytes()
 def summary(self):
  groups={}
  for id in self.items:
   i=self.get(id);key=i['exam_id']+' / '+i['subject'];g=groups.setdefault(key,dict(total=0,approved=0,needs_fix=0,hold=0,seconds=0));g['total']+=1;g['approved']+=i['status']=='APPROVED';g['needs_fix']+=i['status']=='NEEDS_FIX';g['hold']+=i['status']=='HOLD';g['seconds']+=i.get('seconds',0)
  return groups

def serve(manifest,state,port):
 store=ReviewStore(manifest,state);token=secrets.token_urlsafe(24)
 class Handler(BaseHTTPRequestHandler):
  def log_message(self,*args):pass
  def reply(self,data,kind='application/json',code=200):
   if not isinstance(data,bytes):data=json.dumps(data,ensure_ascii=False).encode()
   self.send_response(code);self.send_header('Content-Type',kind);self.send_header('Cache-Control','no-store');self.send_header('X-Content-Type-Options','nosniff');self.send_header('Referrer-Policy','no-referrer');self.end_headers();self.wfile.write(data)
  def authorized(self,q):return self.headers.get('Host')==f'127.0.0.1:{port}' and secrets.compare_digest(q.get('token',[''])[0],token)
  def do_GET(self):
   u=urlparse(self.path);q=parse_qs(u.query)
   if not self.authorized(q):return self.reply({'error':'LOCAL_TOKEN_REQUIRED'},code=403)
   try:
    if u.path=='/':return self.reply(Path(__file__).with_name('review.html').read_bytes(),'text/html; charset=utf-8')
    if u.path=='/items':return self.reply({'items':[store.get(id) for id in store.items],'summary':store.summary()})
    id=q.get('id',[''])[0]
    if u.path=='/render':return self.reply(store.render(id,q['role'][0],int(q['index'][0]),q.get('shared',['0'])[0]=='1'),'image/png')
    if u.path=='/pdf':
     i=store.get(id);sid=i['sources'][q['role'][0]];data=Path(store.data['sources'][sid]['path']).read_bytes()
     if hashlib.sha256(data).hexdigest()!=sid:raise ValueError('SOURCE_CHANGED')
     return self.reply(data,'application/pdf')
    self.reply({'error':'NOT_FOUND'},code=404)
   except (ValueError,KeyError,IndexError) as e:self.reply({'error':str(e)},code=400)
  def do_POST(self):
   u=urlparse(self.path);q=parse_qs(u.query)
   if not self.authorized(q) or self.headers.get('Origin')!=f'http://127.0.0.1:{port}':return self.reply({'error':'LOCAL_ORIGIN_REQUIRED'},code=403)
   if u.path!='/review':return self.reply({'error':'NOT_FOUND'},code=404)
   try:
    size=int(self.headers.get('Content-Length','0'))
    if not 0<size<=200000:raise ValueError('BODY_SIZE')
    b=json.loads(self.rfile.read(size));self.reply(store.save(b['id'],b))
   except (ValueError,KeyError,TypeError) as e:self.reply({'error':str(e)},code=409)
 print(f'http://127.0.0.1:{port}/?token={token}',flush=True);HTTPServer(('127.0.0.1',port),Handler).serve_forever()
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--manifest',type=Path,required=True);p.add_argument('--state',type=Path,required=True);p.add_argument('--port',type=int,default=8766);a=p.parse_args();serve(a.manifest,a.state,a.port)

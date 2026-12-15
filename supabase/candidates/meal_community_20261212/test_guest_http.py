"""Real loopback HTTP through unmodified meal-media handler and real PostgreSQL RPC.
Synthetic Auth/Storage adapter only: NOT hosted Auth/Storage or device evidence.
Fixed synthetic database is replaced; never accepts production credentials.
"""
import base64
import http.server
import json
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import threading
import time
import urllib.request
import urllib.error
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
P = ['psql','-X','-h','127.0.0.1','-p','55447','-U','postgres','-v','ON_ERROR_STOP=1','-Atq']
DB = 'meal_guest_http_test'
A = '00000000-0000-4000-8000-000000000001'
B = A[:-1]+'2'
ADMIN = A[:-1]+'3'

def sql(text, actor=None, role='postgres', fail=False):
    result = subprocess.run(P+['-d',DB], input=f"set test.uid='{actor or ''}';set role {role};"+text, text=True,capture_output=True)
    if not fail: assert result.returncode == 0, result.stderr
    return result

for command in ['drop database if exists '+DB, 'create database '+DB]:
    subprocess.run(P+['-d','postgres','-c',command],check=True)
sql((HERE/'fixture.sql').read_text().replace('create role anon;create role authenticated;create role service_role;',''))
sql((HERE/'apply.sql').read_text())
sql((HERE/'image_privacy.sql').read_text())
sql((HERE/'report_visibility.sql').read_text())
sql('update meal_private.policy set enabled=true')

rows = {}
for state in ['published','pending','hidden','unready','unbound','deleted']:
    pid, iid = str(uuid.uuid4()), str(uuid.uuid4())
    rows[state] = (pid,iid)
    sql(f"insert into public.meal_posts values('{pid}','{A}','합성 학생','T10','100001','합성 학교','합성 본문','{state if state in ('published','pending','hidden') else 'published'}',now(),now());")
    sql(f"insert into public.meal_post_images(id,author_id,post_id,detail_path,feed_path,bytes,ready) values('{iid}','{A}',{('null' if state=='unbound' else chr(39)+pid+chr(39))},'{A}/{iid}-detail.png','{A}/{iid}-feed.png',1,{str(state!='unready').lower()});")
    if state=='deleted': sql(f"delete from public.meal_posts where id='{pid}'")

payload = base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jT1sAAAAASUVORK5CYII=')
downloads = []
class Gateway(http.server.BaseHTTPRequestHandler):
    def log_message(self, *_): pass
    def send(self, status, data, mime='application/json'):
        self.send_response(status); self.send_header('Content-Type',mime); self.end_headers(); self.wfile.write(data)
    def do_POST(self):
        if self.path != '/rest/v1/rpc/meal_community': return self.send(404,b'{}')
        body = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        token = self.headers.get('Authorization','').removeprefix('Bearer ')
        actor = { 'ey.test.reader': B, 'ey.test.admin': ADMIN }.get(token)
        args = json.dumps(body['p_data']).replace("'","''")
        result = sql("select public.meal_community('image','"+args+"'::jsonb)",actor,'authenticated' if actor else 'anon',True)
        if result.returncode: return self.send(400,json.dumps({'code':'P0001','message':'NOT_FOUND'}).encode())
        self.send(200,result.stdout.strip().encode())
    def do_GET(self):
        if self.path.startswith('/rest/v1/meal_post_images?'):
            from urllib.parse import parse_qs, urlsplit
            query = parse_qs(urlsplit(self.path).query)
            assert self.headers.get('Authorization') == 'Bearer synthetic-service'
            assert query['ready'] == ['eq.true']
            iid = str(uuid.UUID(query['id'][0].removeprefix('eq.')))
            pid = str(uuid.UUID(query['post_id'][0].removeprefix('eq.')))
            assert (pid, iid) in rows.values()
            return self.send(200,json.dumps({'detail_path':f'{A}/{iid}-detail.png','feed_path':f'{A}/{iid}-feed.png'}).encode())
        if not self.path.startswith('/storage/v1/object/'): return self.send(404,b'{}')
        downloads.append(self.path)
        self.send(200,payload,'image/png')

server = http.server.ThreadingHTTPServer(('127.0.0.1',0),Gateway)
thread = threading.Thread(target=server.serve_forever,daemon=True);thread.start()
with socket.socket() as sock:
    sock.bind(('127.0.0.1',0)); port=sock.getsockname()[1]
count=0
try:
    with tempfile.TemporaryDirectory(prefix='meal-http-') as folder:
        wrapper=Path(folder)/'serve.js'
        wrapper.write_text(f"const original = Deno.serve; Deno.serve = (handler) => original({{hostname:'127.0.0.1',port:{port}}}, handler); await import({json.dumps((ROOT/'supabase/functions/meal-media/index.ts').as_uri())});")
        env={**os.environ,'SUPABASE_URL':f'http://127.0.0.1:{server.server_port}','SUPABASE_ANON_KEY':'synthetic-anon','SUPABASE_SERVICE_ROLE_KEY':'synthetic-service'}
        with open(Path(folder)/'edge.log','w+') as log:
            process=subprocess.Popen(['deno','run','--allow-net=127.0.0.1,deno.land','--allow-env','--allow-read',str(wrapper)],env=env,stdout=log,stderr=log)
            try:
                for _ in range(100):
                    try:
                        with socket.create_connection(('127.0.0.1',port),timeout=.1): break
                    except OSError:
                        if process.poll() is not None:
                            log.seek(0); raise AssertionError(log.read())
                        time.sleep(.1)
                else: raise AssertionError('local Edge did not start')
                def check(state, allowed=False, token=None, moderation=False):
                    global count
                    before=len(downloads)
                    req=urllib.request.Request(f'http://127.0.0.1:{port}',data=json.dumps({'action':'image','id':rows[state][1],'moderation':moderation}).encode(),headers={'Content-Type':'application/json',**({'Authorization':'Bearer '+token} if token else {})})
                    try:
                        with urllib.request.urlopen(req) as res:
                            assert res.headers.get_content_type() == 'application/octet-stream'
                            assert res.headers.get('Cache-Control') == 'private, no-store'
                            status,body=res.status,res.read()
                    except urllib.error.HTTPError as res: status,body=res.code,res.read()
                    assert (status==200 and body==payload and len(downloads)==before+1) if allowed else (status>=400 and body!=payload and len(downloads)==before), (state,status,body)
                    count+=1; print('PASS HTTP',state,token or 'guest','allowed' if allowed else 'denied before Storage')
                for state in rows: check(state,state=='published')
                for state in ['pending','hidden','unready']:
                    for action in ['detail','comments']:
                        result=sql(f"select public.meal_community('{action}','{{\"id\":\"{rows[state][0]}\"}}')",None,'anon',True)
                        assert result.returncode and 'NOT_FOUND' in result.stderr
                        count+=1;print('PASS guest',state,action)
                feed=json.loads(sql("select public.meal_community('feed')",None,'anon').stdout)
                assert [x['id'] for x in feed]==[rows['published'][0]]
                count+=1; print('PASS guest feed only complete public post')
                check('hidden',False,'ey.test.reader')
                check('hidden',False,'ey.test.reader',True)
                check('hidden',True,'ey.test.admin',True)
                sql(f"insert into public.user_blocks values('{A}','{B}',now())")
                check('published',False,'ey.test.reader')
                sql(f"insert into public.account_deletion_requests values('{A}','DELETION_PENDING')")
                check('published')
                sql('delete from public.account_deletion_requests;update meal_private.policy set enabled=false')
                check('published')
                print(f'{count} guest/HTTP checks passed (synthetic gateway; hosted NOT_TESTED)')
            finally:
                process.terminate();process.wait(timeout=10)
finally:
    server.shutdown();server.server_close()

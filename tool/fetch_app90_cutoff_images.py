from pathlib import Path
from html.parser import HTMLParser
import json,hashlib,urllib.request,concurrent.futures
R=Path(__file__).resolve().parents[1];O=R/'data/mock_expansion/app90_cutoffs_20261206';O.mkdir(parents=True,exist_ok=True);C=Path('/private/tmp/legendstudy-mock-evidence/cutoffs');rows=[]
class P(HTMLParser):
 def __init__(self):super().__init__();self.rows=[]
 def handle_starttag(self,t,a):
  d=dict(a)
  if t=='img' and 'blog.kakaocdn.net' in d.get('src',''):
   self.rows.append(d)
for post in sorted({int(e['url'].rsplit('/',1)[1]) for e in json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams']}):
 text=(C.parent/f'{post}.html').read_text();p=P();p.feed(text[text.index('tt_article_useless'):]);
 for i,img in enumerate(p.rows):
  if i==0:continue
  if int(img.get('data-origin-height','0'))<350:continue
  rows.append({'post_url':f'https://legendstudy.com/{post}','url':img['src'].split('?')[0],'fetch_url':img['src'],'file':f'{post}_{i}.png','original_filename':img.get('data-filename')})
def fetch(r):
 p=C/r['file']
 if not p.exists():
  with urllib.request.urlopen(urllib.request.Request(r['fetch_url'],headers={'User-Agent':'Mozilla/5.0'}),timeout=25) as f:p.write_bytes(f.read())
 r.pop('fetch_url',None);r['sha256']=hashlib.sha256(p.read_bytes()).hexdigest();return r
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:rows=list(pool.map(fetch,rows))
(O/'captured_images.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n');print('Captured',len(rows))

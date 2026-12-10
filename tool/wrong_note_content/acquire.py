"""Explicit public-source acquisition. New files only; never touches Owner originals."""
import argparse, hashlib, html, json, re, urllib.request, urllib.parse
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import pymupdf as fitz

def links(url):
 text=urllib.request.urlopen(url,timeout=30).read().decode()
 out=[]
 for attrs,body in re.findall(r'<a\b([^>]*href=[^>]+)>(.*?)</a>',text,re.S):
  m=re.search(r'''href=["'](.*?)["']''',attrs)
  if m:out.append((urllib.parse.urljoin(url,html.unescape(m[1])),html.unescape(re.sub('<[^>]+>','',body)).strip()))
 return out

def acquire(job,dest):
 url,title,page=job;name=re.sub(r'\s+',' ',title).split('.pdf')[0]+'.pdf';target=dest/(hashlib.sha256(url.encode()).hexdigest()[:12]+'.pdf')
 r=dict(title=name,source_page=page,url=url,rights='NOT_VERIFIED',publication_allowed=False)
 try:
  if not target.exists():
   data=urllib.request.urlopen(url,timeout=40).read(50_000_001)
   if len(data)>50_000_000 or not data.startswith(b'%PDF'):raise ValueError('NOT_PDF_OR_OVERSIZE')
   with target.open('xb') as f:f.write(data)
  data=target.read_bytes();doc=fitz.open(target);text='\n'.join(p.get_text() for p in doc)
  r.update(path=str(target),sha256=hashlib.sha256(data).hexdigest(),bytes=len(data),pages=len(doc),text_chars=len(text),header=text[:800],role='explanation' if len(text)>700 and any(t in text for t in ['해설','풀이','출제']) else 'answer' if '정답' in title else 'question',status='ACQUIRED_REVIEW_REQUIRED')
  (dest/(r['sha256']+'.txt')).write_text(text)
 except Exception as e:r.update(status='FAILED',error=str(e))
 return r

def main():
 p=argparse.ArgumentParser();p.add_argument('--output',type=Path,required=True);a=p.parse_args();a.output.mkdir(parents=True,exist_ok=True);jobs=[];discovery=[]
 for id,terms in [(1662,['한국사']),(1665,['정답,해설']),(1649,['제2외국어','한문']),(1708,['세계지리'])]:
  page='https://legendstudy.com/m/'+str(id)
  for url,title in links(page):
   if '.pdf' in title and any(t in title for t in terms):jobs.append((url,title,page))
   if '듣기' in title and 'box.com' in url:discovery.append(dict(page=page,url=url,title=title,status='LINK_ONLY_NOT_DOWNLOADED'))
 with ThreadPoolExecutor(max_workers=4) as pool:results=list(pool.map(lambda j:acquire(j,a.output),jobs))
 (a.output/'acquisition.json').write_text(json.dumps(dict(files=results,audio_links=discovery),ensure_ascii=False,indent=2));print(json.dumps([(r['title'],r['status'],r.get('role'),r.get('pages')) for r in results],ensure_ascii=False))
if __name__=='__main__':main()

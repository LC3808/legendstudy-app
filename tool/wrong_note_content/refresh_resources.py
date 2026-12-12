"""Refresh public attachment URLs from their catalog source pages, verify bytes."""
import json,hashlib,urllib.parse,urllib.request
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from acquire import links
from map_catalog import clean

def main(w):
 rows=json.loads((w/'resource-hashes.json').read_text());pages=json.loads((w/'content-pages.json').read_text());cache={}
 needed={r['content_item_id'] for r in rows if r['status']=='FAILED'}
 for p in pages:
  if p['id'] not in needed or not p['source_url'].startswith('https://legendstudy.com/'):continue
  url=p['source_url'].replace('legendstudy.com/','legendstudy.com/m/')
  try:cache[p['id']]=links(url)
  except Exception:cache[p['id']]=[]
 def run(r):
  if r['status']!='FAILED':return r
  basename=urllib.parse.unquote(urllib.parse.urlparse(r['url']).path.split('/')[-1]);matches=[u for u,t in cache.get(r['content_item_id'],[]) if urllib.parse.unquote(urllib.parse.urlparse(u).path.split('/')[-1])==basename]
  if len(set(matches))!=1:return r
  try:
   data=urllib.request.urlopen(matches[0],timeout=30).read(65_000_001)
   if len(data)>65_000_000 or not data.startswith(b'%PDF'):raise ValueError('PDF_REQUIRED')
   dest=w/'catalog-files'/(r['id']+'.bin')
   if not dest.exists():dest.write_bytes(data)
   elif dest.read_bytes()!=data:raise ValueError('EXISTING_BYTES_DIFFER')
   r.update(status='FETCHED',sha256=hashlib.sha256(data).hexdigest(),bytes=len(data),is_pdf=True,path=str(dest),refresh_evidence='Exact attachment basename found on scoped source page');r.pop('error',None)
  except Exception as e:r['refresh_error']=str(e)
  return r
 with ThreadPoolExecutor(max_workers=4) as pool:rows=list(pool.map(run,rows))
 (w/'resource-hashes.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2))
 from collections import Counter
 print(Counter(r['status'] for r in rows))
if __name__=='__main__':
 import argparse
 p=argparse.ArgumentParser();p.add_argument('--work',type=Path,required=True);main(p.parse_args().work)

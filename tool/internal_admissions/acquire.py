"""Read-only bounded official document acquisition; archives outside Git."""
import argparse, hashlib, json
from pathlib import Path
from urllib.request import Request, urlopen
from concurrent.futures import ThreadPoolExecutor

def acquire(row, dest):
 row=dict(row)
 if row.get('source_sha256'):
  row.setdefault('prior_observations', []).append({k:row[k] for k in ('source_sha256','archive_relative','bytes','revision') if k in row})
 if not row['url']: return row
 try:
  with urlopen(Request(row['url'],headers={'User-Agent':'Mozilla/5.0'}),timeout=25) as response:
   data=response.read(32*1024*1024+1)
   if len(data)>32*1024*1024:raise ValueError('SIZE_LIMIT')
   kind=('pdf' if data.startswith(b'%PDF-') else 'html' if b'<html' in data[:4096].lower() or b'<!doctype html' in data[:4096].lower() else 'bin')
   if row['source_stage'].endswith('_pdf') and kind!='pdf':raise ValueError('EXPECTED_PDF')
   sha=hashlib.sha256(data).hexdigest();folder=dest/row['id'];folder.mkdir(parents=True,exist_ok=True)
   name=sha+'.'+kind;(folder/name).write_bytes(data)
   row.update(source_sha256=sha,bytes=len(data),archive_relative=str(Path(row['id'])/name),status={'pdf':'PDF_ACQUIRED','html':'NOTICE_ARCHIVED','bin':'BINARY_UNCLASSIFIED'}[kind],content_kind=kind,resolved_url=response.url)
 except Exception as e:row.update(status='ACQUISITION_FAILED',error=type(e).__name__+':'+str(e)[:180])
 return row
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--catalog',type=Path,required=True);p.add_argument('--archive',type=Path,required=True);a=p.parse_args()
 catalog=json.loads(a.catalog.read_text())
 with ThreadPoolExecutor(max_workers=4) as pool:catalog['sources']=list(pool.map(lambda r:acquire(r,a.archive),catalog['sources']))
 a.catalog.write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n')
 print(json.dumps({r['id']:r['status'] for r in catalog['sources']},ensure_ascii=False))

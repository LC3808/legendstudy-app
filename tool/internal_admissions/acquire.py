"""Read-only bounded official document acquisition; archives outside Git."""
import argparse, hashlib, json, io, zipfile, copy
from pathlib import Path
from urllib.request import Request, urlopen
from concurrent.futures import ThreadPoolExecutor

def content_kind(data):
 if data.startswith(b'%PDF-'):return 'pdf'
 if data.startswith(bytes.fromhex('d0cf11e0a1b11ae1')):return 'ole'
 if data.startswith(b'PK'):
  try:
   with zipfile.ZipFile(io.BytesIO(data)) as z:
    if 'mimetype' in z.namelist() and z.getinfo('mimetype').file_size<200 and b'hwp' in z.read('mimetype'):return 'hwpx'
  except (zipfile.BadZipFile,KeyError):pass
 if b'<html' in data[:4096].lower() or b'<!doctype html' in data[:4096].lower():return 'html'
 return 'bin'

def acquire(row, dest, *, refresh=False):
 row=copy.deepcopy(row)
 if not refresh and row.get('source_sha256') and row.get('archive_relative'):
  cached=(dest/row['archive_relative']).resolve()
  if cached.is_relative_to(dest.resolve()) and cached.is_file() and cached.stat().st_size<=32*1024*1024:
   data=cached.read_bytes()
   if hashlib.sha256(data).hexdigest()==row['source_sha256']:
    row['acquisition']='REUSED_HASH_VERIFIED';return row
 if row.get('source_sha256'):
  row.setdefault('prior_observations', []).append({k:row[k] for k in ('source_sha256','archive_relative','bytes','revision') if k in row})
 if not row['url']: return row
 try:
  with urlopen(Request(row['url'],headers={'User-Agent':'Mozilla/5.0'}),timeout=25) as response:
   data=response.read(32*1024*1024+1)
   if len(data)>32*1024*1024:raise ValueError('SIZE_LIMIT')
   kind=content_kind(data)
   if row['source_stage'].endswith('_pdf') and kind!='pdf':raise ValueError('EXPECTED_PDF')
   if row['source_stage'].endswith('_hwp') and kind not in ('ole','hwpx'):raise ValueError('EXPECTED_HWP_CONTAINER')
   sha=hashlib.sha256(data).hexdigest();folder=dest/row['id'];folder.mkdir(parents=True,exist_ok=True)
   name=sha+'.'+kind;(folder/name).write_bytes(data)
   row.update(source_sha256=sha,bytes=len(data),archive_relative=str(Path(row['id'])/name),status={'pdf':'PDF_ACQUIRED','html':'NOTICE_ARCHIVED','bin':'BINARY_UNCLASSIFIED','ole':'OLE_CONTAINER_ACQUIRED','hwpx':'HWPX_ACQUIRED'}[kind],content_kind=kind,resolved_url=response.url,acquisition='DOWNLOADED')
 except Exception as e:row.update(status='ACQUISITION_FAILED',error=type(e).__name__+':'+str(e)[:180])
 return row
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--catalog',type=Path,required=True);p.add_argument('--archive',type=Path,required=True);p.add_argument('--refresh',action='store_true');a=p.parse_args()
 catalog=json.loads(a.catalog.read_text())
 with ThreadPoolExecutor(max_workers=4) as pool:catalog['sources']=list(pool.map(lambda r:acquire(r,a.archive,refresh=a.refresh),catalog['sources']))
 a.catalog.write_text(json.dumps(catalog,ensure_ascii=False,indent=2)+'\n')
 print(json.dumps({r['id']:r['status'] for r in catalog['sources']},ensure_ascii=False))

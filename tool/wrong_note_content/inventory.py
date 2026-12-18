"""Read-only source survey. Outputs must live outside the source tree."""
import argparse, hashlib, json, re, time, unicodedata
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
from collections import Counter
import pymupdf as fitz

def norm(s): return unicodedata.normalize('NFC',s)
def sha(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for b in iter(lambda:f.read(1024*1024),b''): h.update(b)
 return h.hexdigest()
def inspect(arg):
 root,path,out=map(Path,arg); before=path.stat(); rel=path.relative_to(root)
 row={'path':str(rel),'display_path':norm(str(rel)),'bytes':before.st_size,'mtime_ns':before.st_mtime_ns,'sha256':sha(path),'extension':path.suffix.lower(),'status':'UNMATCHED','rights':'NOT_VERIFIED','visual_review':'NOT_REVIEWED'}
 if row['extension']!='.pdf': row['status']='EXCLUDED';row['reason']='NON_PDF';return row
 try:
  doc=fitz.open(path)
  if doc.needs_pass: raise ValueError('PASSWORD_REQUIRED')
  texts=[]; pages=[]
  for p in doc:
   t=p.get_text();texts.append(t)
   # Every page is parsed AND rendered at thumbnail scale to detect stream failures.
   p.get_pixmap(matrix=fitz.Matrix(.12,.12),alpha=False)
   pages.append({'page':p.number,'width':p.rect.width,'height':p.rect.height,'rotation':p.rotation,'chars':len(t)})
  row.update(page_count=len(doc),pages=pages,text_chars=sum(map(len,texts)),repaired=doc.is_repaired)
  (out/'text'/f"{row['sha256']}.json").write_text(json.dumps(texts,ensure_ascii=False))
  row['pdf_status']='PARSED_RENDERED';row['header']=norm(texts[0][:2000]) if texts else ''
  row['academic_labels']=sorted(set(re.findall(r'(20\d{2})\s*학년도','\n'.join(texts[:2]))))
  row['month_labels']=sorted(set(re.findall(r'(\d{1,2})\s*월','\n'.join(texts[:1]))))
  row['grade_labels']=sorted(set(re.findall(r'(?:고등학교\s*|고\s*)([123])\s*학?년?','\n'.join(texts[:1]))))
  row['date_labels']=sorted(set(re.findall(r'20\d{2}[.년\s]+\d{1,2}[.월\s]+\d{1,2}[.일]?', '\n'.join(texts[:2]))))
  doc.close()
 except Exception as e: row.update(status='INVALID',pdf_status='ERROR',error=str(e))
 after=path.stat()
 if (before.st_size,before.st_mtime_ns)!=(after.st_size,after.st_mtime_ns):raise RuntimeError('SOURCE_CHANGED_DURING_READ')
 return row

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--source',type=Path,required=True);ap.add_argument('--output',type=Path,required=True);a=ap.parse_args();root=a.source.resolve();out=a.output.resolve()
 if out==root or root in out.parents:raise ValueError('OUTPUT_MUST_BE_OUTSIDE_SOURCE')
 out.mkdir(parents=True,exist_ok=True);(out/'text').mkdir(exist_ok=True)
 files=sorted(p for p in root.rglob('*') if p.is_file() and not p.is_symlink());start=time.monotonic();rows=[]
 with ProcessPoolExecutor(max_workers=4) as pool:
  for i,row in enumerate(pool.map(inspect,[(str(root),str(p),str(out)) for p in files])):
   rows.append(row)
   if i%100==0: print('processed',i,flush=True)
 (out/'inventory.json').write_text(json.dumps({'source':str(root),'duration_seconds':time.monotonic()-start,'files':rows},ensure_ascii=False,indent=2))
 print(json.dumps({'files':len(rows),'bytes':sum(x['bytes'] for x in rows),'pdf':sum(x['extension']=='.pdf' for x in rows),'errors':[x['display_path'] for x in rows if x['status']=='INVALID'],'seconds':time.monotonic()-start},ensure_ascii=False))
if __name__=='__main__':main()

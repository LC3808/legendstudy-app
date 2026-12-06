"""Download only exact published education-office answer resources, immutable cache."""
import re,json,hashlib,urllib.request,concurrent.futures
from pathlib import Path
D=Path(__file__).resolve().parents[1]/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers')
def f(p):
 id=p.stem.split('-')[-1];out=[]
 for name,path in re.findall(r"AddUploadedFile\('[^']+',\s*'([^']+)',\s*'([^']+)'",p.read_text()):
  if '듣기' in name:continue
  if not any(k in name for k in ['정답','해설']) and not path.endswith('.zip'):continue
  url='https://www.cbe.go.kr'+path;file='official-'+id+'-'+hashlib.sha256(url.encode()).hexdigest()[:10]+Path(path).suffix;local=C/file
  try:
   if not local.exists():local.write_bytes(urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=30).read())
   b=local.read_bytes();out.append({'post_id':id,'title':name,'url':url,'landing_url':'https://www.cbe.go.kr/cbe/na/ntt/selectNttInfo.do?mi=11576&nttSn='+id,'cache_file':file,'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b),'retrieved_at':'2026-12-06'});print('official',name,len(b),flush=True)
  except Exception as e:print('HOLD',name,str(e),flush=True)
 return out
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:rows=[x for r in pool.map(f,C.glob('cbe-post-*.html')) for x in r]
 (D/'current_official_answers.json').write_text(json.dumps({'sources':rows,'note':'Currently available authoritative files; publication does not alone prove absence of later correction notices.'},ensure_ascii=False,indent=2)+'\n')

"""Read-only official school/education-office exam guides; cached originals immutable."""
import concurrent.futures,hashlib,json,re,struct,sys,urllib.request,urllib.parse,zlib
from pathlib import Path
from bs4 import BeautifulSoup
sys.path.insert(0,'/private/tmp/mock-score-official/pydeps')
import olefile
C=Path('/private/tmp/app90-answers');D=Path(__file__).resolve().parents[1]/'data/mock_expansion/app90_answers_20261206'
BASE='https://deokso-h.goegn.kr'

def read(url,path):
 if path.exists():return path.read_bytes()
 b=urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=20).read();path.write_bytes(b);return b

def hwp_text(path):
 o=olefile.OleFileIO(path);compressed=bool(struct.unpack('<I',o.openstream('FileHeader').read()[36:40])[0]&1);out=[]
 for n in o.listdir():
  if len(n)!=2 or n[0]!='BodyText':continue
  b=o.openstream(n).read();b=zlib.decompress(b,-15) if compressed else b;i=0
  while i+4<=len(b):
   h=struct.unpack_from('<I',b,i)[0];i+=4;tag=h&1023;size=h>>20
   if size==4095:size=struct.unpack_from('<I',b,i)[0];i+=4
   part=b[i:i+size];i+=size
   if tag==67:out.append(re.sub(r'[\x00-\x08\x0b-\x1f]','',part.decode('utf-16le','replace')))
 return '\n'.join(out)

ids={}
for p in C.glob('list-search-*.html'):
 for a in BeautifulSoup(p.read_text(),'html.parser').select('a.nttInfoBtn'):
  title=a.get_text(' ',strip=True)
  if any(y in title for y in ['2024','2025','2026']) and ('요강' in title or '요령' in title):ids[a['data-id']]=title

def post(item):
 id,title=item;url=BASE+'/deokso-h/na/ntt/selectNttInfo.do?bbsId=2102&mi=2132&nttSn='+id
 try:
  b=read(url,C/f'post-{id}.html');html=b.decode();found=re.findall(r"AddUploadedFile\('[^']+', '([^']+)', '([^']+)'",html);out=[]
  for name,link in found:
   if not name.endswith(('.hwp','.pdf')):continue
   full=urllib.parse.urljoin(BASE,link);file='guide-'+id+'-'+hashlib.sha256(full.encode()).hexdigest()[:10]+Path(link).suffix
   raw=read(full,C/file);text=hwp_text(C/file) if file.endswith('.hwp') else '\n'.join(p.get_text() for p in __import__('pymupdf').open(C/file))
   (C/(file+'.txt')).write_text(text)
   out.append({'post_title':title,'landing_url':url,'url':full,'filename':name,'cache_file':file,'sha256':hashlib.sha256(raw).hexdigest(),'text_file':file+'.txt','text':text})
  print('guides',id,len(out),flush=True);return out
 except Exception as e:print('BLOCKED',id,type(e).__name__,str(e)[:100],flush=True);return []
if __name__=='__main__':
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:result=[r for group in pool.map(post,ids.items()) for r in group]
 D.mkdir(exist_ok=True);(D/'official_guide_sources.json').write_text(json.dumps({'sources':result},ensure_ascii=False,indent=2)+'\n');print('TOTAL',len(result),flush=True)

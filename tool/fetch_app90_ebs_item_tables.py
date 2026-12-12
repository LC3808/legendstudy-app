from pathlib import Path
import json,urllib.request,urllib.parse,hashlib,time,concurrent.futures,re
from decimal import Decimal
from bs4 import BeautifulSoup
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion';C=Path('/private/tmp/app90-ebs-items');C.mkdir(exist_ok=True);read=lambda p:json.loads(p.read_text());scope=read(D/'app90_scope_20261206/scope_report.json')['subjects'];done=set()
for name in ['verified_union_subset','verified_march_followup','verified_ebs_followup','verified_chem_followup']:done.update(p['exam_subject_id']for p in read(D/f'app90_answers_20261206/{name}.json')['papers'])
rows=[s for s in scope if s['grade']<3 and len(s['registry_ids'])==1 and not s['published_ready_key_ids'] and not done.intersection(s['registry_ids'])]
def fetch(s):
 u='https://www.ebsi.co.kr/ebs/xip/xipa/retrieveWrongAnswerNoteList.ajax?'+urllib.parse.urlencode({'irecord':s['ebs_exam_id'],'paperId':s['ebs_subject_id'],'isCorrect':''});f=C/(s['identity'].replace(':','-')+'.html');r={'scope':s,'source':{'url':u,'file':f.name,'checked_on':'2026-12-06'}}
 try:
  if not f.exists():
   b=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0','Referer':'https://www.ebsi.co.kr/ebs/xip/xipa/retrieveWrongAnswerNote.ebs'}),timeout=25).read();f.write_bytes(b);time.sleep(.15)
  b=f.read_bytes();r['source']['sha256']=hashlib.sha256(b).hexdigest();soup=BeautifulSoup(b,'html.parser');t=next(t for t in soup.select('table')if '배점'in t.get_text()and'정답'in t.get_text());qs=[]
  for tr in t.select('tbody tr'):
   cells=[c.get_text(' ',strip=True)for c in tr.select('td')];assert len(cells)>=5,cells
   n,pts,ans=cells[:3];assert n.isdigit()and re.fullmatch(r'\d+(\.\d+)?',pts)and ans.isdigit(),cells
   qs.append({'number':int(n),'points':str(Decimal(pts)),'answer':int(ans)})
  assert [q['number']for q in qs]==list(range(1,len(qs)+1))and len(qs)in(20,25,30,45),len(qs)
  r.update(status='COMPLETE_PUBLIC_TABLE',questions=qs,max_score=str(sum(Decimal(q['points'])for q in qs)));assert Decimal(r['max_score'])in(50,100)
 except Exception as e:r.update(status='BLOCKED',error=type(e).__name__+':'+str(e))
 return r
out=[]
with concurrent.futures.ThreadPoolExecutor(max_workers=2)as ex:
 for r in ex.map(fetch,rows):out.append(r);print(r['scope']['year'],r['scope']['month'],r['scope']['grade'],r['scope']['subject'],r['status'],r.get('error',''),flush=True)
(C/'tables.json').write_text(json.dumps({'rows':out},ensure_ascii=False,indent=2)+'\n')
print('TOTAL',len(out),'complete',sum(r['status']=='COMPLETE_PUBLIC_TABLE'for r in out))

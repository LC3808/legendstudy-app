import re,json
from pathlib import Path
from bs4 import BeautifulSoup
labels={'tabCon01_01':'화법과 작문','tabCon01_02':'언어와 매체','tabCon02_01':'확률과 통계','tabCon02_02':'미적분','tabCon02_03':'기하'};out=[]
for src in json.load(open('/private/tmp/remaining-jongro.json')):
 doc=BeautifulSoup(Path(src['file']).read_bytes().decode('euc-kr',errors='replace'),'html.parser')
 for tid,label in labels.items():
  tag=doc.find(id=tid);link=doc.find('a',href='#'+tid)
  if not tag:print(src['date'],tid,'MISSING');continue
  assert label in link.find('img')['alt'];t=tag.find('table');headers=[i.get('alt')for i in t.select('thead img')];assert headers==['등급','원점수','표준점수','백분위'];values=[]
  for tr in t.select('tbody tr'):
   grade=int(re.search(r'(\d+)등급',tr.find('img')['alt'])[1]);cells=[x.get_text(strip=True)for x in tr.find_all('td',recursive=False)]
   if grade:values.append((grade,cells[0]))
  assert [g for g,v in values]==list(range(1,9));rx=re.findall(r'alt="([1-8])등급"[^>]*>.*?</th>\s*<td[^>]*>(.*?)</td>',str(t),re.S);assert[(int(g),re.sub('<.*?>','',v).strip())for g,v in rx]==values;bounds=[int(v)for g,v in values]if all(v.isdigit()for g,v in values)else None
  if bounds:assert len(set(bounds))==8 and bounds==sorted(bounds,reverse=True)
  out.append({'subject':label,'source':src,'table_id':tid,'raw_values':values,'lower_bounds':bounds,'header_evidence':[x['alt']for x in doc.find_all('img')if x.get('alt')and any(z in x['alt']for z in ['2025','2026','월'])][:15]});print(src['date'],label,bounds)
Path('/private/tmp/remaining-jongro-parsed.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')

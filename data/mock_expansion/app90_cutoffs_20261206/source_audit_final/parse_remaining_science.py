import json,re,hashlib
from pathlib import Path
from bs4 import BeautifulSoup
sources=json.load(open('/private/tmp/remaining-jongro-g2.json'))+[dict(s,grade=3)for s in json.load(open('/private/tmp/remaining-jongro.json'))if s['date']in('20251014','20261020')];out=[]
want={('20241015',2):{'tabCon05_05':'세계지리'},('20251014',2):{'tabCon06_01':'물리학Ⅰ'},('20251014',3):{'tabCon06_08':'지구과학Ⅱ'},('20261020',3):{'tabCon05_07':'세계사','tabCon05_09':'정치와 법','tabCon06_05':'물리학Ⅱ','tabCon06_08':'지구과학Ⅱ'}}
for src in sources:
 doc=BeautifulSoup(Path(src['file']).read_bytes().decode('euc-kr',errors='replace'),'html.parser')
 for tid,label in want[(src['date'],src['grade'])].items():
  tag=doc.find(id=tid);link=doc.find('a',href='#'+tid);t=tag.find('table');headers=[i.get('alt')for i in t.select('thead img')];assert headers==['등급','원점수','표준점수','백분위'];vals=[]
  for tr in t.select('tbody tr'):
   g=int(re.search(r'(\d+)등급',tr.find('img')['alt'])[1]);cells=[c.get_text(strip=True)for c in tr.find_all('td',recursive=False)]
   if g:vals.append((g,cells[0]))
  rx=re.findall(r'alt="([1-8])등급"[^>]*>.*?</th>\s*<td[^>]*>(.*?)</td>',str(t),re.S);assert[(int(g),re.sub('<.*?>','',v).strip())for g,v in rx]==vals;assert[g for g,v in vals]==list(range(1,9));bounds=[int(v)for g,v in vals]if all(v.isdigit()for g,v in vals)else None
  if bounds:assert len(set(bounds))==8 and bounds==sorted(bounds,reverse=True)
  out.append({'subject':label,'source_label':link.find('img')['alt'],'source':src,'table_id':tid,'raw_values':vals,'lower_bounds':bounds});print(src['date'],src['grade'],label,bounds)
Path('/private/tmp/remaining-jongro-science.json').write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')

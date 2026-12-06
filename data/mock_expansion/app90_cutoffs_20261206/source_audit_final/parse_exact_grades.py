import re,json,hashlib,html
from pathlib import Path
from bs4 import BeautifulSoup
from html.parser import HTMLParser
C=Path('/private/tmp/ebs-exact-grades');out=[]
class Cells(HTMLParser):
 def __init__(self):super().__init__();self.rows=[];self.cur=None
 def handle_starttag(self,t,a):
  if t=='td': self.cur={'attrs':dict(a),'text':''}
  elif t=='br' and self.cur:self.cur['text']+=' '
 def handle_data(self,d):
  if self.cur is not None:self.cur['text']+=d
 def handle_endtag(self,t):
  if t=='td'and self.cur is not None:self.rows.append(self.cur);self.cur=None
for e in json.loads((C/'manifest.json').read_text())['rows']:
 for tab in e['tabs']:
  source=tab['source'];b=Path(source['file']).read_bytes();assert hashlib.sha256(b).hexdigest()==source['sha256'];s=b.decode();hs=list(re.finditer(r'<h3[^>]*>(.*?)</h3>',s,re.S))
  for i,h in enumerate(hs):
   sec=s[h.start():hs[i+1].start()if i+1<len(hs)else len(s)];head=BeautifulSoup(sec,'html.parser');name=BeautifulSoup(h[1],'html.parser').get_text(' ',strip=True);ths=head.select('thead tr');labels=[x.get_text(' ',strip=True)for x in ths[-1].select('th')]if len(ths)>1 else[name];assert '원점수'in head.get_text();scores=[]
   for tr in re.findall(r'<tr\b.*?</tr>',sec,re.S):
    a=BeautifulSoup(tr,'html.parser');td=a.select('td');c=Cells();c.feed(tr);assert [x.get_text(' ',strip=True)for x in td]==[' '.join(x['text'].split())for x in c.rows]
    if not td:continue
    grade=td[0].get_text(strip=True);raw=[x.get_text(' ',strip=True)for x in td if 'c_blue'in x.get('class',[])];alt=[' '.join(x['text'].split())for x in c.rows if x['attrs'].get('class')=='c_blue'];assert raw==alt
    if not raw:continue
    if grade.isdigit() and 1<=int(grade)<=8:scores.append({'grade':int(grade),'raw':raw})
   for j,label in enumerate(labels):
    vals=[z['raw'][j]for z in scores if j<len(z['raw'])];good=len(scores)==8 and [z['grade']for z in scores]==list(range(1,9)) and all(re.fullmatch(r'\d+(?:\.\d+)?',v)for v in vals) and len(vals)==8
    bounds=list(map(float,vals)) if good else None;good=good and len(set(bounds))==8 and bounds==sorted(bounds,reverse=True)
    out.append({'ebs_exam_id':e['ebs_exam_id'],'subject':label,'area_label':name,'source':source,'source_confirmed':tab['confirmed'],'raw_values':vals,'raw_grades':[z['grade']for z in scores],'lower_bounds':bounds if good else None,'status':'TWO_PARSERS_COMPLETE_RAW' if good else'RAW_INCOMPLETE_OR_NONNUMERIC','never_used':['last_year','standard_score','percentile']})
(C/'parsed.json').write_text(json.dumps({'rows':out},ensure_ascii=False,indent=2)+'\n')
print('tables',len(out),'complete',sum(r['lower_bounds']is not None for r in out));rs=json.load(open('/Users/woojinchang/.codex/worktrees/student-activation-precision-neon/legendstudy-app/data/mock_expansion/app90_release_20261206/scoring_live_summary/coverage.json'))['units'];norm=lambda s:re.sub(r'[\s·ㆍ]','',s).replace('Ⅰ','I').replace('Ⅱ','II')
match=[]
for r in rs:
 if r['operational_ready']:continue
 ts=[t for t in out if t['ebs_exam_id']==r['ebs_exam_id'] and norm(t['subject'])==norm(r['subject'])];good=len(ts)==1 and ts[0]['lower_bounds']is not None
 match.append(r|{'raw_table_status':'READY_CANDIDATE'if good else'BLOCKED','raw_tables':ts})
(C/'remaining_matches.json').write_text(json.dumps({'rows':match},ensure_ascii=False,indent=2)+'\n')
from collections import Counter
print(Counter(r['raw_table_status']for r in match));print([(r['year'],r['month'],r['grade'],r['subject'],[t['raw_values']for t in r['raw_tables']])for r in match if r['raw_table_status']!='READY_CANDIDATE'])

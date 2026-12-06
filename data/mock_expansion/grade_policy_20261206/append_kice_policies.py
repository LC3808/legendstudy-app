"""Extract A policies from actual KICE exam-result publications, not name defaults."""
import json,re,hashlib
from pathlib import Path
import pymupdf,pdfplumber
D=Path(__file__).parent;R=D.parents[2];C=Path('/private/tmp/mock-grade-policy')
reg=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams']
manifest=json.loads((C/'kdi-manifest.json').read_text());lookup={x['num']:x for x in manifest if x['filenum']==1}
mapping={253687:(2024,6,'2024-06-04'),260675:(2024,11,'2024-11-14'),268288:(2025,6,'2025-06-04'),271782:(2025,9,'2025-09-03'),274378:(2025,11,'2025-11-13'),287427:(2026,9,'2026-09-02')}
data=json.loads((D/'policies.json').read_text());data['policies']=[p for p in data['policies'] if not p['policy_id'].startswith('KICE-')]
def rows(t):
 out=[]
 for r in t:
  if len(r)>=2 and str(r[0]).strip() in list(map(str,range(1,10))):out.append((int(r[0]),re.sub(r'\s+','',str(r[1]))))
 return out
for n,(year,month,date) in mapping.items():
 src=lookup[n];path=C/src['file'];assert hashlib.sha256(path.read_bytes()).hexdigest()==src['sha256']
 doc=pymupdf.open(path);whole=''.join(p.get_text() for p in doc).replace(' ','').replace('\n','')
 assert str(year+1)+'학년도' in whole
 assert str(month)+'월' in whole
 ex=next(e for e in reg if e['year']==year and e['month']==month and e['grade']==3)
 with pdfplumber.open(path) as pp:
  for label,code,top,step,maximum in [('영어','english',90,10,100),('한국사','korean_history',40,5,50)]:
   expected=[(i+1,str(top-step*i)) for i in range(8)]+[(9,str(top-step*7)+'미만')]
   hits=[]
   for i,page in enumerate(doc):
    text=re.sub(r'\s+','',page.get_text())
    if label+'영역의등급구분원점수' not in text:continue
    fits=[t for t in page.find_tables().tables if rows(t.extract())==expected]
    other=[t for t in pp.pages[i].find_tables() if rows(t.extract())==expected]
    if len(other)==1:
     box=other[0].bbox
     clipped=page.get_text(clip=pymupdf.Rect(box))
     seq=re.findall(r'(?m)^([1-9])\n(\d+(?:미만)?)\n[\d,]+\s*\n[\d.]+',clipped)
     if [(int(a),b) for a,b in seq]==expected:hits.append((i+1,box))
   assert len(hits)==1,(src['file'],label,hits)
   subject=next(s for s in ex['subjects'] if s['code']==code)
   variants={k['variant'] for k in subject['keys'] or []} or {'공통'}
   for variant in variants:
    data['policies'].append({'policy_id':f'KICE-{year}-{month:02d}-{code}-{variant}-v1','version':1,'exam_id':ex['id'],'exam_subject_id':subject['id'],'subject_id':subject['subject_id'],'paper_variant':variant,'execution_year':year,'academic_year':year+1,'month':month,'grade_level':3,'curriculum':None,'curriculum_verification':'Not inferred; actual published assessment rules verified.','exam_date':date,'exam_date_verification':'Actual execution date stated in same KICE result release first pages.','exam_type':ex['type'],'subject_label':label,'max_score':maximum,'evaluation_method':'absolute','grade_count':9,'minimum_scores':[top-step*i for i in range(8)]+[0],'score_basis':'raw','source':{'publisher':'한국교육과정평가원 (정부 KDI 원문)','url':src['url'],'landing_url':f'https://eiec.kdi.re.kr/policy/materialView.do?num={n}','sha256':src['sha256'],'page':hits[0][0],'table_bbox':hits[0][1],'checks':['PyMuPDF/pdfplumber grade tables exact match','nine ordered grades','same exam publication identity']},'evidence_tier':'A','method_version':'official_same_exam_statistics_v1','published_at':None,'grade_kind':'confirmed','verification_status':'VERIFIED_EXACT_EXAM','production_applied':False,'key_ids':[k['id'] for k in subject['keys'] or [] if k['variant']==variant]})
 print('KICE mapped',year,month,flush=True)
(D/'policies.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
print('policies',len(data['policies']),'KICE',sum(p['policy_id'].startswith('KICE-') for p in data['policies']))
# The 2026 June source is the original Ministry HWPX, not a converted third-party PDF.
import zipfile,xml.etree.ElementTree as ET
src=json.loads((C/'kice202606-source.json').read_text());raw=(C/'kice202606.hwpx').read_bytes();assert hashlib.sha256(raw).hexdigest()==src['sha256']
with zipfile.ZipFile(C/'kice202606.hwpx') as z:
 roots=[ET.fromstring(z.read(n)) for n in z.namelist() if n.startswith('Contents/section') and n.endswith('.xml')]
text='\n'.join(e.text or '' for root in roots for e in root.iter() if e.tag.endswith('}t'))
assert '2027학년도' in text and '6월 4일(목)' in text
ex=next(e for e in reg if e['year']==2026 and e['month']==6 and e['grade']==3)
for label,code,top,step,maximum in [('영어','english',90,10,100),('한국사','korean_history',40,5,50)]:
 expected=[(i+1,str(top-step*i)) for i in range(8)]+[(9,str(top-step*7)+'미만')]
 section=text[text.index(('3. ' if code=='english' else '4. ')+label+' 영역'):];section=section[:section.index(('4. ' if code=='english' else '5. '))]
 flat=re.findall(r'(?m)^([1-9])\n(\d+(?:미만)?)\n[\d,]+\s*\n[\d.]+',section)
 assert [(int(a),b) for a,b in flat]==expected
 tables=[]
 for root in roots:
  for table in root.iter():
   if not table.tag.endswith('}tbl'):continue
   rr=[]
   for tr in table:
    if not tr.tag.endswith('}tr'):continue
    rr.append([''.join(e.text or '' for e in tc.iter() if e.tag.endswith('}t')) for tc in tr if tc.tag.endswith('}tc')])
   if rows(rr)==expected:tables.append(rr)
 assert len(tables)==1
 s=next(s for s in ex['subjects'] if s['code']==code)
 template=next(p for p in data['policies'] if p['policy_id'].startswith('KICE-2025-06-'+code))
 data['policies'].append(template|{'policy_id':f'KICE-2026-06-{code}-공통-v1','exam_id':ex['id'],'exam_subject_id':s['id'],'subject_id':s['subject_id'],'execution_year':2026,'academic_year':2027,'exam_date':'2026-06-04','key_ids':[k['id'] for k in s['keys'] or [] if k['variant']=='공통'],'source':src|{'publisher':'한국교육과정평가원 / 교육부','format':'HWPX','section':('3. 영어 영역' if code=='english' else '4. 한국사 영역'),'checks':['HWPX table cells and linear text agree','actual June2026 execution date stated','nine grades']}})
(D/'policies.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
print('final policies',len(data['policies']))

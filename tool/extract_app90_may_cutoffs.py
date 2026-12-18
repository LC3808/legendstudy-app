"""Exact May 2026 science raw columns; one publisher per curve, no inferred boundary."""
import json,hashlib,re
from pathlib import Path
from bs4 import BeautifulSoup
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/app90_cutoffs_20261206';C=Path('/private/tmp/legendstudy-mock-evidence/jongro-20260507.html')
NAMES=[('physics_1','물리학I'),('chemistry_1','화학I'),('life_science_1','생명과학I'),('earth_science_1','지구과학I'),('physics_2','물리학II'),('chemistry_2','화학II'),('life_science_2','생명과학II'),('earth_science_2','지구과학II')]
def main():
 raw=C.read_bytes();doc=BeautifulSoup(raw.decode('euc-kr'),'html.parser');assert '2026 고3' in doc.get_text() and '5.7'in doc.get_text();reg=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams'];exam=next(e for e in reg if(e['year'],e['month'],e['grade'])==(2026,5,3));rows=[]
 for n,(code,label) in enumerate(NAMES,1):
  tid=f'tabCon06_{n:02d}';tag=doc.find(id=tid);assert tag.find('h4').get_text(strip=True)==label;table=tag.find('table');heads=[x.get('alt')for x in table.select('thead img')];assert heads==['등급','원점수','표준점수','백분위'];cells=[]
  for tr in table.select('tbody tr'):
   grade=int(re.search(r'(\d+)등급',tr.find('img')['alt'])[1]);vals=[x.get_text(strip=True)for x in tr.find_all('td',recursive=False)];assert len(vals)==3
   if grade==0:assert vals[0]=='50';continue
   assert all(v.isascii()and v.isdigit()for v in vals);cells.append({'grade':grade,'raw_score':int(vals[0]),'standard_score':int(vals[1]),'percentile':int(vals[2])})
  rx=re.findall(r'alt="([1-8])등급"[^>]*>.*?</th>\s*<td[^>]*>(.*?)</td>\s*<td[^>]*>(.*?)</td>',str(table),re.S)
  assert [(int(g),int(re.sub('<.*?>','',v).strip()),int(re.sub('<.*?>','',st).strip()))for g,v,st in rx]==[(r['grade'],r['raw_score'],r['standard_score'])for r in cells]
  assert [r['grade']for r in cells]==list(range(1,9));bounds=[r['raw_score']for r in cells];assert bounds==sorted(bounds,reverse=True)and len(set(bounds))==8
  s=next(s for s in exam['subjects']if s['code']==code);rows.append({'exam_id':exam['id'],'exam_subject_id':s['id'],'subject_id':s['subject_id'],'subject_code':code,'paper_variant':'공통','max_score':50,'grade_count':9,'evidence_tier':'C','lower_bounds':bounds,'upper_bounds':bounds,'table_rows':cells,'source':{'name':'종로학원 동일 시험 원점수 참고','original_publisher':'종로학원','url':'https://web2.jongro.co.kr/service/examResult/ex20260507/go3_resultCut.asp?page=1','sha256':hashlib.sha256(raw).hexdigest(),'table_id':tid,'score_kind':'raw_estimate','collection_path':'LegendStudy article checked (science raw images absent) → direct same-exam publisher table','assessment_context':{'execution_year':2026,'exam_date':'2026-05-07','grade_level':3,'subject_code':code},'announced_at':None,'verified_on':'2026-12-06'},'verification':'EXACT_TITLE_HEADERS_AND_INDEPENDENT_REGEX_AGREE'})
 (D/'may_science_external_curves.json').write_text(json.dumps({'rows':rows,'count':8,'production_applied':False},ensure_ascii=False,indent=2)+'\n');print('8 science curves / 64 raw cells / raw-standard separation PASS')
if __name__=='__main__':main()

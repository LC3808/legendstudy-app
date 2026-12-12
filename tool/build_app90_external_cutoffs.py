"""Exact-exam raw columns from the publisher; never mix institutions or fill blank cells."""
from pathlib import Path
from bs4 import BeautifulSoup
import json,hashlib,re,uuid
R=Path(__file__).resolve().parents[1];O=R/'data/mock_expansion/app90_cutoffs_20261206';C=Path('/private/tmp/legendstudy-mock-evidence');runtime=json.loads((R/'supabase/candidates/grade_policy_20261206/runtime_key_scope.json').read_text());registry=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams'];old=json.loads((R/'data/mock_expansion/task03/registry_snapshot.json').read_text());exams={(e['year'],e['month']):e['id'] for e in registry if e['grade']==3 and e['type'] in('evaluation_mock','csat')};exams.update({(e['year'],e['exam_month']):e['content_item_id'] for e in old})
labels={'tabCon01_01':('korean','화법과 작문'),'tabCon01_02':('korean','언어와 매체'),'tabCon02_01':('math','확률과 통계'),'tabCon02_02':('math','미적분'),'tabCon02_03':('math','기하')};policies=[];tables=[];blocked=[]
for date in ['20250903','20251113','20260604','20220609']:
 file=C/f'jongro-{date}.html';raw=file.read_bytes();html=raw.decode('euc-kr',errors='replace');doc=BeautifulSoup(html,'html.parser');url=f'https://web2.jongro.co.kr/service/examResult/ex{date}/go3_resultCut.asp';exam=exams[(int(date[:4]),int(date[4:6]))]
 for table_id,(code,elective) in labels.items():
  if date=='20220609' and elective!='미적분':continue
  tag=doc.find(id=table_id);t=tag.find('table');link=doc.find('a',href='#'+table_id);alt=link.find('img').get('alt')
  assert elective in alt,(date,table_id,alt)
  headers=[i.get('alt') for i in t.select('thead img')];assert headers==['등급','원점수','표준점수','백분위'],headers
  rows=[]
  for tr in t.select('tbody tr'):
   label=tr.find('img').get('alt');grade=int(re.search(r'(\d+)등급',label)[1]);cells=[x.get_text(strip=True) for x in tr.find_all('td',recursive=False)]
   assert len(cells)==3,(date,table_id,grade,cells)
   if grade==0:continue
   rows.append({'grade':grade,'raw_score':int(cells[0]) if cells[0].isdigit() else None,'standard_score':int(cells[1]) if cells[1].isdigit() else None})
  assert [r['grade'] for r in rows]==list(range(1,9))
  # Independent regex pass on the original table block verifies exact raw and standard cells.
  rx=re.findall(r'alt="([1-8])등급"[^>]*>.*?</th>\s*<td[^>]*>(.*?)</td>\s*<td[^>]*>(.*?)</td>',str(t),re.S)
  assert [(int(g),re.sub('<.*?>','',v).strip(),re.sub('<.*?>','',st).strip()) for g,v,st in rx]==[(r['grade'],str(r['raw_score']) if r['raw_score'] is not None else '-',str(r['standard_score']) if r['standard_score'] is not None else '-') for r in rows]
  record={'exam_id':exam,'execution_year':int(date[:4]),'exam_date':f'{date[:4]}-{date[4:6]}-{date[6:]}','subject_code':code,'elective':elective,'source_url':url,'source_sha256':hashlib.sha256(raw).hexdigest(),'table_id':table_id,'source_label':alt,'rows':rows,'collection_path':'publisher direct after LegendStudy original-image raw-column blank verification','original_publisher':'종로학원','score_kind':'raw_estimate','announced_at':None,'captured_at':'2026-12-06','verification':'HTML_SCHEMA_AND_INDEPENDENT_REGEX_AGREE'};tables.append(record)
  if any(r['raw_score'] is None for r in rows):blocked.append(record|{'reason':'RAW_GRADE_8_BLANK; no other-institution fill'});continue
  bounds=[r['raw_score'] for r in rows];assert bounds==sorted(bounds,reverse=True)
  for k in runtime:
   if k['scope']['exam_id']!=exam or not k['scope']['paper_variant'].startswith(elective):continue
   if date=='20220609' and k['key_id']!='019ae03d-9969-5f2a-bcc9-dfebe1d27c91':continue
   policies.append({'id':str(uuid.uuid5(uuid.NAMESPACE_URL,'app90-jongro:'+k['key_id']+':'+date)),**k,'evidence_tier':'C','version':1,'grade_count':9,'lower_bounds':bounds,'upper_bounds':bounds,'method_version':'jongro-exact-exam-raw-20261206','model_version':None,'confidence':None,'source':{'name':'종로학원 원점수 참고','url':url,'sha256':record['source_sha256'],'collection_path':record['collection_path'],'original_publisher':'종로학원','table_id':table_id,'assessment_context':{'exam_date':record['exam_date'],'paper_variant':elective,'score_kind':'raw_estimate'},'announced_at':None,'note':'기관 페이지 확정 표제와 별개로 원점수는 외부 예상으로 표시. 공식 성적표 등급 아님.'},'verified_at':'2026-12-06T00:00:00Z'})
(O/'external_tables.json').write_text(json.dumps({'tables':tables,'blocked':blocked},ensure_ascii=False,indent=2)+'\n');(O/'external_policy_payload.json').write_text(json.dumps({'schema_version':1,'operations':'CANDIDATE_ONLY','policies':policies},ensure_ascii=False,indent=2)+'\n');print('complete subjects',len(tables)-len(blocked),'keys',len(policies),'partial',len(blocked))

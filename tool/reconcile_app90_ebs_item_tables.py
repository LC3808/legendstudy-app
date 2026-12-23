import json,sys,hashlib,re,copy,uuid,collections
from pathlib import Path
from decimal import Decimal
import pymupdf,pdfplumber
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from extract_three_year_mock_sources import answers,explicit_points,clean
from build_app90_answer_candidates import normalize_point_marks,marked
C=Path('/private/tmp/legendstudy-mock-evidence');D=R/'data/mock_expansion';read=lambda p:json.loads(p.read_text());cov={r['exam_subject_id']:r for r in read(D/'three_year_20261206/coverage.json')['subjects']};tables=read(Path('/private/tmp/app90-ebs-items/tables.json'))['rows'];out=[];blocked=[]
for t in tables:
 s=t['scope'];sid=s['registry_ids'][0];r=cov[sid]
 try:
  assert t['status']=='COMPLETE_PUBLIC_TABLE'
  a,q=r.get('answer_pdf'),r.get('question_pdf');assert a and q,'REGISTRY_PDF_PAIR_MISSING'
  for x in [a,q]:assert hashlib.sha256((C/x['file']).read_bytes()).hexdigest()==x['sha256']
  qs,page,box=answers(C/a['file'],len(t['questions']));assert all(x['number']==y['number']and not x['all_credit']and x['accepted_answers']==[y['answer']]for x,y in zip(qs,t['questions'])),'CURRENT_TABLE_PDF_ANSWER_MISMATCH'
  pts,issues,raw=explicit_points(C/q['file'],len(qs));assert not issues,issues
  # Complete official HTML gives each point; PDF marks are independent checks, not defaults.
  assert all(Decimal(pts[y['number']])==Decimal(y['points'])for y in t['questions']if y['number']in pts),'PRINTED_POINTS_CONFLICT'
  header=clean(raw);assert str(s['year'])+'학년도'in header and '고'+str(s['grade'])in header and str(s['month'])+'월'in header,'QUESTION_HEADER_SCOPE'
  # Two HTML parsers must agree on number, raw point and answer columns.
  from bs4 import BeautifulSoup
  html=(Path('/private/tmp/app90-ebs-items')/t['source']['file']).read_bytes();h=BeautifulSoup(html,'lxml');trs=next(tb for tb in h.select('table')if'배점'in tb.get_text()and'정답'in tb.get_text()).select('tbody tr');other=[(int(v[0]),Decimal(v[1]),int(v[2]))for tr in trs if(v:=[c.get_text(' ',strip=True)for c in tr.select('td')])];assert other==[(z['number'],Decimal(z['points']),z['answer'])for z in t['questions']]
  for x,y in zip(qs,t['questions']):x['points']=y['points']
  p={k:r[k]for k in ['exam_id','exam_subject_id','subject_id','year','month','grade','exam_type','subject_label']};p.update(paper_variant='공통',question_count=len(qs),max_score=t['max_score'],questions=qs,answer_key_version_id=str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/scoring/app90-answer-20261206/'+sid+':common:v1')),answer_evidence=a|{'page':page,'table_bbox':box},points_evidence=t['source'],question_evidence=q,current_ebs_table=t,canonical_identity=s['identity'],technical_status='PDF_ANSWER_TWO_READERS_MATCH_CURRENT_EBS_FULL_POINT_TABLE',printed_point_checks=len(pts),visual_review={'status':'PENDING'},candidate_status='EXTRACTED_CANDIDATE',production_ready=False,production_applied=False,final_correction_review='CURRENT_PUBLIC_EBS_TABLE_MATCH_REVIEW_PENDING');out.append(p)
 except Exception as e:blocked.append({'exam_subject_id':sid,'scope':s,'reason':str(e)})
 print(s['year'],s['month'],s['grade'],s['subject'],'PASS'if out and out[-1]['exam_subject_id']==sid else blocked[-1]['reason'],flush=True)
Path('/private/tmp/app90-ebs-items/reconciled.json').write_text(json.dumps({'papers':out,'blocked':blocked},ensure_ascii=False,indent=2)+'\n');print('TOTAL',len(out),'BLOCKED',len(blocked),collections.Counter(r['reason']for r in blocked))

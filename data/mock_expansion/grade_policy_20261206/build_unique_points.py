"""Same-exam official point-domain proof; no default-point assumptions."""
import sys,json,hashlib,re
from pathlib import Path
from decimal import Decimal
import pymupdf,pdfplumber
D=Path(__file__).parent;R=D.parents[2];sys.path.insert(0,str(R/'tool'))
from extract_three_year_mock_sources import answers,explicit_points
C=Path('/private/tmp/legendstudy-mock-evidence');G=Path('/private/tmp/mock-grade-policy')
rows=json.loads((R/'data/mock_expansion/three_year_20261206/coverage.json').read_text())['subjects']
source=next(x for x in json.loads((G/'guide-manifest.json').read_text()) if x['id']=='g1-202506-guide')
assert hashlib.sha256((G/source['file']).read_bytes()).hexdigest()==source['sha256']
# Each constraint is transcribed from the same official guide page3, not another exam.
constraints={'국어':(45,100,[2,3]),'영어':(45,100,[2,3]),'한국사':(20,50,[2,3])}
out=[];blocked=[]
for r in rows:
 if (r['year'],r['month'],r['grade'])!=(2025,6,1) or r['subject_label'] not in constraints:continue
 try:
  count,total,domain=constraints[r['subject_label']];ap=r['answer_pdf'];qp=r['question_pdf']
  for p in (ap,qp):assert hashlib.sha256((C/p['file']).read_bytes()).hexdigest()==p['sha256']
  qs,page,box=answers(C/ap['file'],count);pts,issues,text=explicit_points(C/qp['file'],count);assert not issues,issues
  if r['subject_label']=='영어':
   starts=list(re.finditer(r'(?m)^\s*(\d{1,2})\.\s',text));pts={}
   for i,m in enumerate(starts):
    marks=re.findall(r'\[\s*([23])\s*점\s*\]',text[m.end():starts[i+1].start() if i+1<len(starts) else len(text)])
    assert len(marks)<=1,'AMBIGUOUS_ENGLISH_POINT'
    if marks:pts[int(m.group(1))]=int(marks[0])
  # Independent reader must see exactly the same number of printed 3-point marks.
  with pdfplumber.open(C/qp['file']) as doc:other='\n'.join(p.extract_text() or '' for p in doc.pages)
  printed=[int(x) for x in re.findall(r'\[\s*([23])\s*점\s*\]',other)]
  assert len(printed)==len(pts) and sorted(printed)==sorted(pts.values()),'EXPLICIT_MARK_READERS_DISAGREE'
  missing=[n for n in range(1,count+1) if n not in pts]
  assert all(v in domain for v in pts.values())
  residual=total-sum(pts.values())
  # If residual equals minimum possible sum, every unprinted value MUST equal the minimum.
  assert residual==len(missing)*min(domain),'NOT_UNIQUE_WITH_MINIMUM_BOUND_PROOF'
  for q in qs:q['points']=str(pts.get(q['number'],min(domain)))
  out.append({k:r[k] for k in ('exam_id','exam_subject_id','subject_id','year','month','grade','subject_label')}|{'paper_variant':'공통','max_score':str(total),'question_count':count,'questions':qs,'answer_evidence':ap|{'page':page,'table_bbox':box},'question_evidence':qp,'points_proof':{'official_domain_source':source|{'page':3},'allowed_points':domain,'question_count':count,'total':total,'explicit_question_points':pts,'unprinted_questions':missing,'residual':residual,'minimum_possible_sum':len(missing)*min(domain),'solution_count':1,'reason':'Residual equals sum of per-question official minima. Raising any unknown point would exceed official total.'},'exam_date':'2025-06-04','date_source':source|{'page':3},'visual_review':'PENDING','final_correction_review':'PENDING','production_ready':False})
 except Exception as e:blocked.append({'exam_subject_id':r['exam_subject_id'],'subject':r['subject_label'],'reason':str(e)})
(D/'unique_points_packages.json').write_text(json.dumps({'papers':out,'errors':blocked,'operational_apply':False},ensure_ascii=False,indent=2)+'\n')
print('unique points',len(out),'blocked',blocked)

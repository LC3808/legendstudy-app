from pathlib import Path
import sys,json,hashlib
import pymupdf,pdfplumber
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from extract_three_year_mock_sources import parse_pairs
from review_app90_answer_packages import vector,norm
D=Path('/private/tmp/app90-sen-followup');C=Path('/private/tmp/app90-answers');sources=json.loads((D/'current_official_answers.json').read_text())['sources'];out=[]
labels12={0:'국어',1:'한국사',2:'통합사회',3:'수학',4:'통합과학',5:'영어'}
labels3={0:'경제',2:'한국사',3:'정치와법',6:'사회문화',7:'생활과윤리',8:'윤리와사상',10:'물리학1',11:'한국지리',14:'화학1',15:'세계지리',17:'생명과학1',18:'동아시아사',19:'영어',20:'지구과학1',21:'세계사'}
for grade,src in enumerate(sources,1):
 f=C/f"archive-{src['post_id']}-{src['sha256'][:6]}-0.pdf";doc=pymupdf.open(f);page=doc[0]
 with pdfplumber.open(f) as pdf:
  other=[]
  for t in pdf.pages[0].extract_tables():
   try:other.append(vector(parse_pairs(t)))
   except ValueError:pass
  for i,t in enumerate(page.find_tables().tables):
   labels=labels12 if grade<3 else labels3
   if i not in labels:continue
   qs=parse_pairs(t.extract());assert vector(qs) in other,(grade,i)
   x0,y0,x1,y1=t.bbox;heading=page.get_textbox((x0-10,max(0,y0-72),x1+10,y0))
   subject=labels[i];expect=45 if subject in ('국어','영어') else 30 if subject=='수학' else 25 if subject.startswith('통합') else 20
   assert len(qs)==expect
   out.append({'year':2026,'month':3,'grade':grade,'subject':subject,'question_count':len(qs),'questions':qs,'source':src|{'archive_sha256':src['sha256'],'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'cache_file':f.name,'page':1,'table_bbox':list(t.bbox),'table_index':i,'heading_text':heading},'status':'CURRENT_OFFICIAL_TWO_READERS_MATCH'})
 page.get_pixmap(matrix=pymupdf.Matrix(1.4,1.4)).save(str(D/f'g{grade}-sheet.png'))
B=R/'data/mock_expansion';ps=[]
for f in ['three_year_20261206/verified_math_packages.json','grade_policy_20261206/fractional_packages.json','grade_policy_20261206/unique_points_packages.json','app90_answers_20261206/point_domain_packages.json','app90_answers_20261206/incremental_extracted_packages.json']:ps+=json.loads((B/f).read_text())['papers']
ps={p['exam_subject_id']:p for p in ps if p['year']==2026 and p['month']==3};comparison=[]
for p in ps.values():
 ts=[t for t in out if t['grade']==p['grade'] and norm(t['subject'])==norm(p['subject_label'])]
 if len(ts)!=1:comparison.append({'id':p['exam_subject_id'],'grade':p['grade'],'subject':p['subject_label'],'status':'MAPPING_MISSING'});continue
 t=ts[0];comparison.append({'id':p['exam_subject_id'],'grade':p['grade'],'subject':p['subject_label'],'status':'PASS' if vector(t['questions'])==vector(p['questions']) else 'MISMATCH','source':t['source']})
(D/'sheet_tables.json').write_text(json.dumps({'tables':out,'comparisons':comparison},ensure_ascii=False,indent=2)+'\n')
print('tables',len(out),'candidates',len(ps));print([(p['grade'],p['subject'],p['status']) for p in comparison])

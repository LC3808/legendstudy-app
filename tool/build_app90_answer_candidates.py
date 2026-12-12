"""Exact-exam official-domain proofs. Candidates remain unpublished until source review.
No missing point default is assumed: every unknown must have a unique extremal sum solution.
"""
import sys,json,re,hashlib,copy
from decimal import Decimal
from pathlib import Path
import pymupdf,pdfplumber
from bs4 import BeautifulSoup
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from extract_three_year_mock_sources import answers,clean
D=R/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/legendstudy-mock-evidence');G=Path('/private/tmp/app90-answers')
B=R/'data/mock_expansion/three_year_20261206';P=R/'data/mock_expansion/grade_policy_20261206'

def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def constraints():
 out={};guides=json.loads((D/'official_guide_sources.json').read_text())['sources']
 for s in guides:
  if not s['cache_file'].endswith('.hwp'):continue
  title=s['filename'];grade=re.search(r'고([123])',title);month=re.search(r'(\d{1,2})월',title)
  if not grade or not month:continue
  g,m=int(grade[1]),int(month[1]);text=s['text'];assert digest(G/s['cache_file'])==s['sha256']
  assert f'2026학년도' in text and f'{m}월' in text
  table=text[text.index('시험 시간 및'):text.index('6. 교시별')]
  assert '문항수' in clean(table) and '2,3' in clean(table)
  ss={k:v for k,v in s.items() if k!='text'}|{'section':'5. 시험 시간 및 영역별 문항수·배점','table_text':table,'source_visual_review':'PENDING_HWP_RENDER','scope_note':'Exact exam, not an annual inferred policy.'}
  out[(2026,m,g)]=ss
 h=G/'202406-g12-guide.html';soup=BeautifulSoup(h.read_text(),'html.parser')
 ts=[t.get_text(' ',strip=True) for t in soup.find_all('table') if '배점' in t.get_text()]
 assert len(ts)==2
 for g in (1,2):
  out[(2024,6,g)]={'url':'https://nunggok-h.goegy.kr/nunggok-h/na/ntt/selectNttInfo.do?bbsId=1948&mi=4464&nttSn=1040225','sha256':digest(h),'cache_file':h.name,'section':f'{g}학년 시간·배점 표','table_text':ts[g-1],'source_visual_review':'HTML_TABLE_PARSED'}
 return out

def normalize_point_marks(text):
 # HWP equation-font digit 3, visually verified in July 2026 chemistry II Q5.
 # Restrict normalization to a bracketed point label; never rewrite question math.
 return re.sub(r"(\[\s*)\ue036(\s*점\s*\])", r"\g<1>3\g<2>", text)

def marked(text,count):
 text=normalize_point_marks(text)
 text=re.sub(r'(?m)^(\s*\d{1,2}\.)(20\d\d)',r'\1 \2',text)
 raw_starts=list(re.finditer(r'(?m)^\s*(\d{1,2})\.(?!\d)\s*',text));starts=[];pts={}
 for m in raw_starts:
  if int(m[1])==len(starts)+1:starts.append(m)
  elif int(m[1])>len(starts)+1 and int(m[1])<=count:raise ValueError('QUESTION_SEQUENCE_GAP:'+m[1])
 if len(starts)!=count:raise ValueError('QUESTION_SEQUENCE_INCOMPLETE:'+str(len(starts)))
 for i,m in enumerate(starts):
  n=int(m[1]);chunk=text[m.end():starts[i+1].start() if i+1<len(starts) else len(text)]
  marks=re.findall(r'\[\s*(\d+(?:\.\d+)?)\s*점\s*\]',chunk)
  if not marks:continue
  if not 1<=n<=count or len(marks)!=1 or n in pts:raise ValueError('PRINTED_POINT_AMBIGUOUS:'+str(n))
  pts[n]=Decimal(marks[0])
 return pts

def build():
 output=Path(sys.argv[sys.argv.index('--output-dir')+1]) if '--output-dir' in sys.argv else (Path('/private/tmp/app90-answer-reproduction') if (D/'verified_publish_subset.json').exists() else D)
 output.mkdir(parents=True,exist_ok=True)
 guides=constraints();official=json.loads((D/'official_answer_tables.json').read_text())['tables'];rows=json.loads((B/'coverage.json').read_text())['subjects'];old=set()
 for file,key in [(B/'verified_math_packages.json','packages'),(P/'fractional_packages.json','papers'),(P/'unique_points_packages.json','papers')]:
  data=json.loads(file.read_text());key=key if key in data else 'papers';old.update(p['exam_subject_id'] for p in data[key])
 out=[];errors=[];scope=[];retry=None
 if '--retry' in sys.argv:
  prior=json.loads((D/'point_domain_packages.json').read_text());out=prior['papers'];retry={x['exam_subject_id'] for x in prior['errors']}
 for r in rows:
  if retry is not None and r['exam_subject_id'] not in retry:continue
  k=(r['year'],r['month'],r['grade']);s=guides.get(k)
  if (not s and not r.get('fractional_points_observed')) or r['existing_ready_keys'] or r['exam_subject_id'] in old:continue
  if not s:s={'url':r['question_pdf']['url'],'sha256':r['question_pdf']['sha256'],'section':'Every point explicitly printed on exact question PDF','source_visual_review':'PENDING'}
  label=r['subject_label'];scope.append(r['exam_subject_id'])
  try:
   if r.get('fractional_points_observed'):count,total,domain=25,Decimal(50),[Decimal('1.5'),Decimal(2),Decimal('2.5')]
   elif label in ('국어','영어'):count,total,domain=45,Decimal(100),[Decimal(2),Decimal(3)]
   elif label=='수학':raise ValueError('MATH_MULTIPLE_POINT_DOMAIN_REQUIRES_COMPLETE_MARKS')
   elif label=='한국사':count,total,domain=20,Decimal(50),[Decimal(2),Decimal(3)]
   elif k[0]==2026 and k[2]<3:
    if label not in ('사회','과학','통합사회','통합과학'):raise ValueError('SUBJECT_OUTSIDE_OFFICIAL_2026_G12_GUIDE')
    count,total,domain=25,Decimal(50),[Decimal('1.5'),Decimal(2),Decimal('2.5')]
   else:
    if any(t in label for t in ['한문','일본','중국','독일','프랑스','러시아','스페인','아랍','베트남']):raise ValueError('FOREIGN_SUBJECT_DOMAIN_SEPARATE_REVIEW')
    count,total,domain=20,Decimal(50),[Decimal(2),Decimal(3)]
   a,q=r.get('answer_pdf'),r.get('question_pdf')
   if not q:raise ValueError('EXACT_REGISTRY_QUESTION_PDF_MISSING')
   assert digest(C/q['file'])==q['sha256'],'SOURCE_HASH'
   matched=[v for v in official if (v['year'],v['month'],v['grade'])==k and clean(v['subject'])==clean(label) and v['question_count']==count]
   official_match=None
   if len(matched)==1:
    v=matched[0];qs=copy.deepcopy(v['questions']);pg=v['source']['page'];box=v['source']['table_bbox'];a=v['source']|{'file':v['source']['cache_file'],'cache_root':str(G)};official_match=v['status']
   elif a:
    assert digest(C/a['file'])==a['sha256'],'SOURCE_HASH'
    qs,pg,box=answers(C/a['file'],count)
   else:raise ValueError('EXACT_REGISTRY_ANSWER_PDF_MISSING')
   with pymupdf.open(C/q['file']) as doc:text='\n'.join(p.get_text() for p in doc)
   with pymupdf.open(C/q['file']) as geom,pdfplumber.open(C/q['file']) as doc:
    columns=[];parts=[];half_parts=[]
    for p,gp in zip(doc.pages,geom):
     from collections import Counter
     xs=[]
     for block in gp.get_text('dict')['blocks']:
      for line in block.get('lines',[]):
       line_text=''.join(span['text'] for span in line['spans'])
       if re.match(r'^\d{1,2}\.\s',line_text) and line['bbox'][0]>p.width*.35:xs.append(round(line['bbox'][0],1))
     boundary=Counter(xs).most_common(1)[0][0]-3 if xs else p.width/2
     columns.append(boundary)
     parts.extend(p.crop(b).extract_text() or '' for b in [(0,0,boundary,p.height),(boundary,0,p.width,p.height)])
     half_parts.extend(p.crop(b).extract_text() or '' for b in [(0,0,p.width/2,p.height),(p.width/2,0,p.width,p.height)])
    other='\n'.join(parts)
   pts=marked(text,count);matching=[]
   for second_text in ['\n'.join(half_parts),other]:
    try:
     second_pts=marked(second_text,count)
     if second_pts==pts:matching.append(second_text)
    except ValueError:pass
   assert matching,'PRINTED_POINTS_INDEPENDENT_READERS_DISAGREE'
   other=matching[0]
   for t in (text,other):
    allmarks=[Decimal(x) for x in re.findall(r'\[\s*(\d+(?:\.\d+)?)\s*점\s*\]',normalize_point_marks(t))]
    assert sorted(allmarks)==sorted(pts.values()),'UNASSIGNED_PRINTED_POINT'
   assert all(v in domain for v in pts.values()),'POINT_OUTSIDE_EXACT_OFFICIAL_DOMAIN'
   missing=sorted(set(range(1,count+1))-set(pts));residual=total-sum(pts.values());low=len(missing)*min(domain);high=len(missing)*max(domain)
   if not missing:assert residual==0,'POINT_TOTAL';chosen=None
   elif residual==low:chosen=min(domain)
   elif residual==high:chosen=max(domain)
   else:raise ValueError('MULTIPLE_POINT_ASSIGNMENTS_OR_INCONSISTENT_TOTAL')
   compact=clean(text);assert all(x in compact for x in [str(k[0])+'학년도','고'+str(k[2]),str(k[1])+'월']),'QUESTION_HEADER_SCOPE'
   for item in qs:item['points']=str(pts.get(item['number'],chosen))
   out.append({k:r[k] for k in ('exam_id','exam_subject_id','subject_id','year','month','grade','exam_type','subject_label')}|{'paper_variant':'공통','question_count':count,'max_score':str(total),'questions':qs,'answer_evidence':a|{'page':pg,'table_bbox':box},'question_evidence':q,'points_proof':{'official_domain_source':s,'domain':[str(x) for x in domain],'printed_points':{str(k):str(v) for k,v in pts.items()},'unknown_question_numbers':missing,'residual':str(residual),'minimum_possible_sum':str(low),'maximum_possible_sum':str(high),'unique_solution_count':1,'unknown_value':str(chosen) if chosen is not None else None},'technical_status':'TWO_READERS_AND_EXACT_DOMAIN_PROOF_PASS','parser_version':'app90-domain-v2','independent_reader_column_boundaries':columns,'visual_review':'PENDING','final_correction_review':'CURRENT_OFFICIAL_FILE_VERIFIED_NOTICE_REVIEW_PENDING' if official_match else 'PENDING','production_ready':False})
   print('PASS',*k,label,flush=True)
  except Exception as e:errors.append({'exam_subject_id':r['exam_subject_id'],'exam_id':r['exam_id'],'year':k[0],'month':k[1],'grade':k[2],'subject':label,'reason':str(e)});print('HOLD',*k,label,str(e),flush=True)
 (output/'point_domain_packages.json').write_text(json.dumps({'papers':out,'errors':errors,'operational_apply':False},ensure_ascii=False,indent=2)+'\n')
 (output/'exact_exam_guide_scopes.json').write_text(json.dumps({'exams':[{'year':y,'month':m,'grade':g,'source':s} for (y,m,g),s in sorted(guides.items())]},ensure_ascii=False,indent=2)+'\n')
 print('TOTAL',len(out),'questions',sum(p['question_count'] for p in out),'errors',len(errors),'previous_candidates',len(old),flush=True)
if __name__=='__main__':build()

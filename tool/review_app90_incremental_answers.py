import sys,json,hashlib,subprocess
from pathlib import Path
from PIL import Image,ImageDraw
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'));from review_app90_answer_packages import norm as _norm,vector
def norm(s):return _norm(s).replace("ᆞ", "").replace("․", "")
D=R/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers');B=R/'data/mock_expansion/three_year_20261206';P=R/'data/mock_expansion/grade_policy_20261206'
def load(p):return json.loads(p.read_text())
allp=load(B/'verified_math_packages.json')['papers']+load(P/'fractional_packages.json')['papers']+load(P/'unique_points_packages.json')['papers']+load(D/'point_domain_packages.json')['papers']+load(D/'incremental_extracted_packages.json')['papers']
frozen={p['exam_subject_id'] for p in load(D/'verified_publish_subset.json')['papers']};tables=load(D/'official_answer_tables_incremental.json')['tables']+load(D/'official_hwp_tables_incremental.json')['tables'];scope=load(R/'data/mock_expansion/app90_scope_20261206/scope_report.json')['subjects'];matched=[];out=[]
for p in allp:
 sid=p['exam_subject_id']
 if sid in frozen:continue
 canonical=[s for s in scope if sid in s['registry_ids']];assert len(canonical)==1
 x={k:p[k] for k in ['exam_id','exam_subject_id','subject_id','year','month','grade','subject_label']};x['canonical_subject']=canonical[0]['subject'];x['canonical_identity']=canonical[0]['identity']
 candidates=[t for t in tables if (t['year'],t['month'],t['grade'])==(p['year'],p['month'],p['grade']) and norm(t['subject']) in {norm(p['subject_label']),norm(x['canonical_subject'])} and t['question_count']==p['question_count']]
 if len(candidates)==1 and vector(candidates[0]['questions'])==vector(p['questions']):
  x.update(official_current_comparison='FULL_ANSWER_VECTOR_MATCH',official_source=candidates[0]['source'],correction_review='CURRENT_PUBLISHER_INDEX_CHECKED_NO_RELEVANT_NOTICE',correction_scope='CBE notice-title searches 정정/정오/전국연합 on 2026-12-06; no universal absence claim.',visual_review='PENDING');matched.append(x)
 else:x.update(official_current_comparison='NO_EXACT_CURRENT_OFFICIAL_TABLE' if not candidates else 'TABLE_NONUNIQUE_OR_ANSWER_MISMATCH',matching_tables=len(candidates))
 out.append(x)
boards=[]
for off in range(0,len(matched),4):
 group=matched[off:off+4];canvas=Image.new('RGB',(1200,800),'#efefef');draw=ImageDraw.Draw(canvas)
 for j,x in enumerate(group):
  original=x['official_source'];s=original.get('render_evidence',original);fp=C/s['cache_file'];assert hashlib.sha256(fp.read_bytes()).hexdigest()==s['sha256'];render=C/(s['sha256'][:12]+'-page-'+str(s['page']))
  if not render.with_suffix('.png').exists():subprocess.run(['pdftoppm','-f',str(s['page']),'-singlefile','-r','150','-png',str(fp),str(render)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=30)
  box=s['table_bbox'];im=Image.open(render.with_suffix('.png')).convert('RGB');im=im.crop(tuple(int(v*150/72)+(-3 if k<2 else 3) for k,v in enumerate(box)));im.thumbnail((570,330));left=j%2*600;top=j//2*400;draw.text((left+15,top+10),f"{x['year']}-{x['month']:02} G{x['grade']} {x['exam_subject_id'][:8]} page {s['page']}",fill='black');canvas.paste(im,(left+15,top+45));x['visual_board']=f'increment-review-{off//4+1:02}.png';x['visual_cell']=j+1
 name=f'increment-review-{off//4+1:02}.png';canvas.save(C/name);boards.append({'file':name,'exam_subject_ids':[x['exam_subject_id'] for x in group]})
(D/'incremental_official_comparison.json').write_text(json.dumps({'papers':out,'visual_boards':boards,'operational_apply':False},ensure_ascii=False,indent=2)+'\n');print('MATCH',len(matched),'BOARDS',len(boards));print([(p['year'],p['month'],p['grade'],p['subject_label']) for p in matched])

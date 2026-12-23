"""Reconcile original candidates with current official answers; preserve every old ID."""
import json,hashlib,re,math,subprocess
from pathlib import Path
import pymupdf
from PIL import Image,ImageDraw
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers');P=R/'data/mock_expansion/grade_policy_20261206';B=R/'data/mock_expansion/three_year_20261206'
def norm(s):return re.sub(r'[\s·ㆍ]','',s).replace('Ⅰ','1').replace('Ⅱ','2')
def vector(qs):return [(q['number'],q['answer_type'],q['accepted_answers'],q.get('all_credit',False)) for q in qs]
def main():
 original=json.loads((B/'verified_math_packages.json').read_text())['papers']+json.loads((P/'fractional_packages.json').read_text())['papers']+json.loads((P/'unique_points_packages.json').read_text())['papers']
 new=json.loads((D/'point_domain_packages.json').read_text())['papers'];official=json.loads((D/'official_answer_tables.json').read_text())['tables'];out=[];matched=[]
 for i,p in enumerate(original+new):
  x={k:p[k] for k in ['exam_id','exam_subject_id','subject_id','year','month','grade','subject_label']};x['cohort']='previous_38' if i<len(original) else 'new_app90';x['point_candidate']='PASS';x['operational_apply']=False
  tables=[s for s in official if (s['year'],s['month'],s['grade'],norm(s['subject']))==(p['year'],p['month'],p['grade'],norm(p['subject_label'])) and s['question_count']==p['question_count']]
  if len(tables)!=1:x['official_current_comparison']='NO_EXACT_CURRENT_OFFICIAL_TABLE';x['correction_review']='NOT_TESTED'
  elif vector(tables[0]['questions'])!=vector(p['questions']):x['official_current_comparison']='MISMATCH';x['correction_review']='BLOCKED';x['official_source']=tables[0]['source']
  else:
   x['official_current_comparison']='FULL_ANSWER_VECTOR_MATCH';x['official_source']=tables[0]['source'];x['correction_review']='CURRENT_PUBLISHER_INDEX_CHECKED_NO_RELEVANT_NOTICE';x['correction_scope']='CBE notice-title searches 정정/정오/전국연합 on 2026-12-06; no universal absence claim.';x['visual_review']='PENDING';matched.append(x)
  out.append(x)
 boards=[]
 for off in range(0,len(matched),4):
  group=matched[off:off+4];canvas=Image.new('RGB',(1200,800),'#efefef');draw=ImageDraw.Draw(canvas)
  for j,x in enumerate(group):
   s=x['official_source'];fp=C/s['cache_file'];assert hashlib.sha256(fp.read_bytes()).hexdigest()==s['sha256'];rect=pymupdf.Rect(s['table_bbox']);render=C/(s['sha256'][:12]+'-page-'+str(s['page']))
   if not render.with_suffix('.png').exists():subprocess.run(['pdftoppm','-f',str(s['page']),'-singlefile','-r','150','-png',str(fp),str(render)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,timeout=30)
   im=Image.open(render.with_suffix('.png')).convert('RGB');scale=150/72;im=im.crop((int(rect.x0*scale)-3,int(rect.y0*scale)-3,int(rect.x1*scale)+3,int(rect.y1*scale)+3));im.thumbnail((570,330))
   left=(j%2)*600;top=(j//2)*400;draw.text((left+15,top+10),f"{x['year']}-{x['month']:02} G{x['grade']} {x['exam_subject_id'][:8]} page {s['page']}",fill='black');canvas.paste(im,(left+15,top+45));x['visual_board']=f'answer-review-{off//4+1:02}.png';x['visual_cell']=j+1
  name=f'answer-review-{off//4+1:02}.png';canvas.save(C/name);boards.append({'file':name,'exam_subject_ids':[x['exam_subject_id'] for x in group]})
 (D/'current_official_comparison.json').write_text(json.dumps({'papers':out,'visual_boards':boards,'operational_apply':False},ensure_ascii=False,indent=2)+'\n')
 from collections import Counter
 print('MATCH',len(matched),'OLD',sum(x['cohort']=='previous_38' for x in matched),'NEW',sum(x['cohort']=='new_app90' for x in matched),'BOARDS',len(boards));print(Counter(x['official_current_comparison'] for x in out))
if __name__=='__main__':main()

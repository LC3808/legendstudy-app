"""Map acquired supplemental PDFs without changing production resource rows."""
import json,re
from pathlib import Path
from map_catalog import file_meta,clean,subject

def run(base,work):
 m=json.loads((work/'manifest.json').read_text());a=json.loads((work/'acquired/acquisition.json').read_text());resources=[json.loads(l) for l in (base/'resources.jsonl').read_text().splitlines()];results=[]
 for f in a['files']:
  if f['status']!='ACQUIRED_REVIEW_REQUIRED':continue
  title=f['title'];g=re.search(r'고([123])',title);grade=int(g[1]) if g else 3 if ('수능' in title or '모의평가' in title) else None
  if grade is None:continue
  text=(work/'acquired'/(f['sha256']+'.txt')).read_text();meta=file_meta(dict(display_path=str(grade)+'학년/'+title),[text]);matches=[]
  for k in m['keys']:
   if k['status']=='EXCLUDED':continue
   if (k['year'],k['grade_level'],k['exam_month'],k['exam_type'],k['subject_normalized'])!=(meta['year'],grade,meta['month'],meta['exam_type'],meta['subject']):continue
   matches.append(k['key_id']);role=meta['role'];field=role+'_candidates'
   if field not in k:continue
   rids=[r['id'] for r in resources if r['exam_id']==k['exam_id'] and r['exam_subject_id']==k['exam_subject_id'] and r['resource_type'] in (['question'] if role=='question' else ['explanation','answer_explanation']) and clean(r['title'] or '')==clean(title)]
   elective=next((v for v in ['화법과 작문','언어와 매체','확률과 통계','미적분','기하'] if v in k['paper_variant']),None)
   variant=not elective or clean(elective) in clean(text)
   for v in ['홀수형','짝수형']:
    if v in k['paper_variant'] and v not in text:variant=False
   identity=meta['content_exam_confirmed'] and meta['content_subject_confirmed'] and meta['content_role_confirmed'] and not meta['content_mismatch']
   if any(c['sha256']==f['sha256'] for c in k[field]):continue
   k[field].append(dict(path=f['path'],sha256=f['sha256'],internal_identity=identity,variant_confirmed=variant,resource_ids=rids,resource_binding='SUPPLEMENTAL_TITLE_SCOPE_CANDIDATE',answer_key_revision_match='NOT_TESTED',supplemental=True))
   # Exact public attachment metadata plus internal title confirms local catalog mapping.
   if k['status']!='READY' and not k['catalog_gaps'] and all(any(c['internal_identity'] and c['variant_confirmed'] and len(c['resource_ids'])==1 for c in k[field]) for field in ['question_candidates','explanation_candidates']):k['status']='READY'
  results.append(dict(title=title,sha256=f['sha256'],bytes=f['bytes'],pages=f['pages'],meta=meta,key_candidates=matches,rights='NOT_VERIFIED',publication_allowed=False))
 from collections import Counter
 m['refinement']['status_counts']=dict(Counter(k['status'] for k in m['keys']));m['supplemental']=results
 (work/'manifest.json').write_text(json.dumps(m,ensure_ascii=False,indent=2));print(m['refinement']);print('supplemental matched keys',sum(len(x['key_candidates']) for x in results))
if __name__=='__main__':
 import argparse
 p=argparse.ArgumentParser();p.add_argument('--base',type=Path,required=True);p.add_argument('--work',type=Path,required=True);a=p.parse_args();run(a.base,a.work)

import json,re,hashlib
from pathlib import Path
import pymupdf as fitz
w=Path('/Users/woojinchang/development/legendstudy-content-work')
m=json.loads((w/'20261211-expansion/mapping-manifest.json').read_text())
rs={r['id']:r for r in json.loads((w/'20261210-v2/resource-hashes.json').read_text())}
meta={r['id']:r for r in map(json.loads,(w/'20261210/resources.jsonl').read_text().splitlines())}
changes=[];rejected=[]
for k in m['keys']:
 if k['status'] in ('READY','EXCLUDED'):continue
 for rid in sorted({r for c in k['explanation_candidates'] for r in c['resource_ids']}):
  r=rs.get(rid,{});rm=meta.get(rid,{})
  if r.get('status')!='FETCHED' or r.get('sha256')!=k['source_digest']:continue
  if rm.get('exam_id')!=k['exam_id'] or rm.get('exam_subject_id')!=k['exam_subject_id'] or rm.get('resource_type') not in ('explanation','answer_explanation'):continue
  p=Path(r['path']);sha=hashlib.sha256(p.read_bytes()).hexdigest();assert sha==r['sha256']
  with fitz.open(p) as d:text='\n'.join(page.get_text() for page in d)
  nums=set(map(int,re.findall(r'(?m)^\s*(\d{1,2})\.?\s+\[출제의도\]',text)))
  elective=next((e for e in ['화법과 작문','언어와 매체','확률과 통계','미적분','기하'] if e in k['paper_variant']),None)
  variant=all(v not in k['paper_variant'] or v in text for v in ['홀수형','짝수형']) and (not elective or elective.replace(' ','') in re.sub(r'\s','',text))
  if nums!=set(range(1,k['question_count']+1)) or not variant:
   rejected.append(dict(key_id=k['key_id'],headings=len(nums),expected=k['question_count'],variant=variant));continue
  candidate=dict(path=str(p),sha256=sha,internal_identity=True,variant_confirmed=True,resource_ids=[rid],resource_binding='EXACT_RESOURCE_AND_GRADING_SOURCE_SHA256',answer_key_revision_match='EXACT_SOURCE_DIGEST',supplemental=True,identity_evidence='Existing catalog exam/subject, live-source snapshot digest, byte SHA256, full numbered detailed explanation set, elective/variant text checked. Not visual approval.')
  if not any(c['sha256']==sha and c['path']==str(p) for c in k['explanation_candidates']):k['explanation_candidates'].append(candidate)
  old=k['status']
  ready=lambda field:any(c['internal_identity'] and c['variant_confirmed'] and len(c['resource_ids'])==1 for c in k[field])
  if ready('question_candidates') and ready('explanation_candidates') and not k['catalog_gaps']:k['status']='READY'
  changes.append(dict(key_id=k['key_id'],subject=k['raw_subject_label'],year=k['year'],month=k['exam_month'],previous_status=old,status=k['status'],resource_id=rid,source_digest=sha,answer_revision=k['answer_key_revision'],numbered_detailed_explanations=len(nums),rights='NOT_VERIFIED',publication_allowed=False))
from collections import Counter
counts=dict(Counter(k['status'] for k in m['keys']))
report=dict(date_kst='2026-12-12',prior_ready=665,new_ready=counts['READY'],newly_ready=counts['READY']-665,residual=765-counts['READY'],status_counts=counts,changes=changes,rejected=rejected,originals_changed=0,production_writes=0,visual_approvals_added=0,physical_merge_count=0)
m['source_revision_mapping']=report;m['refinement']['status_counts']=counts
out=w/'20261212-audit90';(out/'mapping-manifest.json').write_text(json.dumps(m,ensure_ascii=False,indent=2));(out/'mapping-delta.json').write_text(json.dumps(report,ensure_ascii=False,indent=2))
print(json.dumps({k:v for k,v in report.items() if k not in ['changes']},ensure_ascii=False))

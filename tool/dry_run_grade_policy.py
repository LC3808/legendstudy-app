"""Offline classification of read-only, identity-free production attempt aggregates."""
import json
from pathlib import Path
from collections import Counter
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/grade_policy_20261206'
payload=json.loads((O/'policy_payload.json').read_text());refs=json.loads((R/'data/mock_expansion/task03_grade_display/references.json').read_text());groups=json.loads((O/'production_attempt_groups.json').read_text());tiers=Counter();out=[]
for r in groups:
 key=r['answer_key_version_id'];candidates=[]
 if key in refs['keys']:
  c=refs['curves'][refs['keys'][key]['curve']];tier='A' if c['certainty']=='confirmed' and c['assessment_method']=='absolute' else 'B' if c['certainty']=='confirmed' else 'C';candidates.append((tier,[b[0] for b in c['bands']],[b[1] for b in c['bands']],9))
 for p in payload['policies']:
  if p['key_id']==key:candidates.append((p['evidence_tier'],p['lower_bounds'],p['upper_bounds'],p['grade_count']))
 if candidates:
  t,lo,hi,count=sorted(candidates,key=lambda x:x[0])[0];score=r['raw_score'];best=next((i for i,b in enumerate(lo,1) if score>=b),count);worst=next((i for i,b in enumerate(hi,1) if score>=b),count)
 else:t,best,worst='E',None,None
 tiers[t]+=r['records'];out.append(r|{'candidate_tier':t,'candidate_grade_best':best,'candidate_grade_worst':worst})
runtime={x['key_id']:x for x in json.loads((O/'runtime_key_scope.json').read_text())}
model={x['target_id']:x for x in json.loads((R/'data/mock_expansion/grade_estimation_20261206/model_results.json').read_text())['pooled_predictions']}
registry=json.loads((R/'data/mock_expansion/task03/registry_snapshot.json').read_text());old={e['content_item_id']:e for e in registry}
new={e['id']:e for e in json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams']}
for row in out:
 scope=runtime[row['answer_key_version_id']]['scope'];row['scope']=scope;e=new.get(scope['exam_id'],old.get(scope['exam_id'],{}));row['exam_month']=e.get('month',e.get('exam_month'));row['exam_type']=e.get('type',e.get('exam_type'))
 if row['candidate_tier']=='E':
  evidence=model.get(row['answer_key_version_id'])
  row['missing_evidence']='Exact-exam, exact-elective raw cutoff unavailable; official standard-score thresholds cannot replace raw thresholds.'
  row['internal_estimation_blocker']=evidence['blocked_reason'] if evidence else 'Historical 2022 attempt is outside the current 2024–2026 model target scope; no qualified prior-only model produced.'
  row['resolution']='Verify same-exam raw thresholds, or obtain sufficient strictly prior calibration evidence and pass model gates. Preserve raw score meanwhile.'
result={'status':'READ_ONLY_OFFLINE_DRY_RUN','production_writes':0,'attempts':sum(r['records'] for r in groups),'actual_existing_grade_records':sum(r['records'] for r in groups if r['grade'] is not None),'tiers':{k:tiers[k] for k in 'ABCDE'},'groups':out,'exclusion_policy':'No student or QA exclusion inferred. No user identifiers collected. Original grade/raw data unchanged.'}
(O/'production_grade_dry_run.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');print(result['attempts'],result['tiers'])

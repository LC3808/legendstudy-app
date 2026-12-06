"""Disjoint evidence coverage; distinguish registered subjects from published keys."""
import json
from pathlib import Path
from collections import Counter
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/grade_policy_20261206';refs=json.loads((R/'data/mock_expansion/task03_grade_display/references.json').read_text());payload=json.loads((O/'policy_payload.json').read_text());policy=json.loads((R/'data/mock_expansion/grade_policy_20261206/policies.json').read_text());registry=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams'];runtime=json.loads((O/'runtime_key_scope.json').read_text());keys=[]
for k in runtime:
 if not 2024<=k['scope']['execution_year']<=2026:continue
 available=[]
 if k['key_id'] in refs['keys']:
  c=refs['curves'][refs['keys'][k['key_id']]['curve']];available.append('A' if c['certainty']=='confirmed' and c['assessment_method']=='absolute' else 'B' if c['certainty']=='confirmed' else 'C')
 available += [p['evidence_tier'] for p in payload['policies'] if p['key_id']==k['key_id']]
 keys.append(k|{'evidence_tier':min(available) if available else 'E'})
subjects=[]
for e in registry:
 for s in e['subjects']:
  available=[p['evidence_tier'] for p in policy['policies'] if p['exam_subject_id']==s['id'] and p['minimum_scores'] is not None]
  subject_keys=[k for k in keys if k['scope']['exam_subject_id']==s['id']];available += [k['evidence_tier'] for k in subject_keys]
  subjects.append({'exam_id':e['id'],'exam_subject_id':s['id'],'year':e['year'],'grade_level':e['grade'],'subject_label':s['label'],'published_key_count':len(subject_keys),'evidence_tier':min(available) if available else 'E'})
def counts(rows):return {x:sum(r['evidence_tier']==x for r in rows) for x in 'ABCDE'}
result={'semantics':'Mutually exclusive strongest available evidence. Registered subject evidence does not imply an available answer key or deployed policy. E means no applicable raw-grade evidence; official standard-score-only documents remain insufficient for raw grade.','registered_subjects':{'count':len(subjects),'tiers':counts(subjects),'rows':subjects},'subjects_with_published_keys':{'count':sum(x['published_key_count']>0 for x in subjects),'tiers':counts([x for x in subjects if x['published_key_count']>0])},'subjects_without_keys':{'count':sum(x['published_key_count']==0 for x in subjects),'policy_only_tiers':counts([x for x in subjects if x['published_key_count']==0])},'current_published_keys_2024_2026':{'count':len(keys),'tiers':counts(keys),'rows':keys},'operations':'READ_ONLY_CANDIDATE_POLICY_CLASSIFICATION; no production change'}
(O/'coverage_by_tier.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');print('registered',len(subjects),counts(subjects));print('published keys',len(keys),counts(keys))

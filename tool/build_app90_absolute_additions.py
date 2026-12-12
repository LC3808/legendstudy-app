import json,uuid,re
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=R/'data/mock_expansion/app90_cutoffs_20261206';source=json.loads((R/'data/mock_expansion/app90_answers_20261206/kice202409_official_policy_source.json').read_text());runtime=json.loads((R/'supabase/candidates/grade_policy_20261206/runtime_key_scope.json').read_text());registry=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams'];e=next(e for e in registry if e['year']==2024 and e['month']==9 and e['grade']==3 and e['type']=='evaluation_mock');out=[]
for subject in e['subjects']:
 if subject['code'] not in ('english','korean_history'):continue
 b=list(range(90,10,-10)) if subject['code']=='english' else list(range(40,0,-5))
 for k in runtime:
  if k['scope']['exam_subject_id']!=subject['id']:continue
  out.append({'id':str(uuid.uuid5(uuid.NAMESPACE_URL,'app90-official202409:'+k['key_id'])),**k,'evidence_tier':'A','version':1,'grade_count':9,'lower_bounds':b,'upper_bounds':b,'method_version':'KICE-202409-official-absolute-v1','model_version':None,'confidence':None,'source':{'url':source['source_url'],'sha256':source['sha256'],'name':'한국교육과정평가원 2025학년도 9월 채점결과','collection_path':source['landing_url'],'original_publisher':'한국교육과정평가원','table':'Ⅱ-3' if subject['code']=='english' else 'Ⅱ-4','assessment_context':{'exam_date':'2024-09-04','execution_year':2024,'academic_year':2025,'assessment_method':'absolute','score_kind':'raw','subject':subject['code']},'announced_at':'2024-09-30T12:00:00+09:00'},'verified_at':'2026-12-06T00:00:00Z'})
assert len(out)==2;(O/'official_absolute_additions.json').write_text(json.dumps({'schema_version':1,'policies':out},ensure_ascii=False,indent=2)+'\n');print(len(out))

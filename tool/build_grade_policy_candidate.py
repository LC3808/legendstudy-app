"""Build one exact-key policy payload for isolated SQL and Flutter; no DB writes."""
import json,uuid,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/grade_policy_20261206';D=R/'data/mock_expansion/grade_policy_20261206'
registry={x['key_id']:x for x in json.loads((O/'runtime_key_scope.json').read_text())};entries=[];excluded=[]
def add(key,tier,low,high,method,source,model=None,confidence=None,assessment=None):
 r=registry.get(key)
 if not r:excluded.append({'key_id':key,'reason':'NOT_CURRENT_PUBLIC_RUNTIME_KEY'});return
 x=dict(id=str(uuid.uuid5(uuid.NAMESPACE_URL,'legendstudy-grade-policy:'+key+':'+tier+':'+method)),key_id=key,key_version=r['key_version'],question_count=r['question_count'],scope=r['scope'],evidence_tier=tier,version=1,grade_count=len(low)+1,lower_bounds=low,upper_bounds=high,method_version=method,model_version=model,confidence=confidence,source=source,verified_at='2026-12-06T00:00:00Z',assessment_context=assessment)
 entries.append(x)
for p in json.loads((D/'policies.json').read_text())['policies']:
 if p['minimum_scores'] is None:excluded.append({'policy_id':p['policy_id'],'reason':'OFFICIAL_STANDARD_SCORES_NOT_RAW_BOUNDARIES'});continue
 for key in p['key_ids']:
  add(key,p['evidence_tier'],p['minimum_scores'][:-1],p['minimum_scores'][:-1],p['method_version'],p['source']|{'assessment_context':{k:v for k,v in p.items() if k not in ('source','key_ids')}},assessment={k:p.get(k) for k in ('evaluation_method','grade_count','execution_year','academic_year','month','grade_level','paper_variant','max_score')})
models=json.loads((R/'data/mock_expansion/grade_estimation_20261206/qualified_candidates.json').read_text())
for m in models['candidates']:
 assert m['deployable_candidate'] and not m['blocked_reason']
 first=m['sources'][0]['sources'][0][0]
 source={'url':first['url'],'sha256':first['digest'],'name':'LegendStudy historical calibration','backtest_passed':True,'model_evidence':{'file':'data/mock_expansion/grade_estimation_20261206/qualified_candidates.json','sha256':hashlib.sha256((R/'data/mock_expansion/grade_estimation_20261206/qualified_candidates.json').read_bytes()).hexdigest(),'model_version':m['model_version'],'selected_model':m['selected_model'],'source_curve_ids':m['source_curve_ids'],'limitations':'Historical source range; not a probability interval; limited family calibration.','context':m['context']},'assessment_context':m['context'],'source_files':models['source_files']}
 add(m['target_id'],'D',[b[0] for b in m['bands']],[b[1] for b in m['bands']],m['model_version'],source,m['model_version'],{'level':m['confidence'],'not_probability':True},m['context'])
# Exact-source additions are verified independently; the previous D evidence is
# retained for history/fallback, while C wins at resolution time.
for filename in ('external_policy_payload.json','official_absolute_additions.json'):
 path=R/'data/mock_expansion/app90_cutoffs_20261206'/filename
 payload=json.loads(path.read_text())
 for p in payload['policies']:
  r=registry[p['key_id']]
  assert p['scope']==r['scope'], ('SCOPE_MISMATCH',p['key_id'])
  assert p['key_version']==r['key_version'] and p['question_count']==r['question_count']
  assert p['evidence_tier'] in ('A','C')
  assert len(p['lower_bounds'])==len(p['upper_bounds'])==p['grade_count']-1
  assert p['lower_bounds']==p['upper_bounds']
  assert all(0<=v<=p['scope']['max_score'] for v in p['lower_bounds'])
  assert all(a>b for a,b in zip(p['lower_bounds'],p['lower_bounds'][1:]))
  assert not any(x['key_id']==p['key_id'] and x['evidence_tier']==p['evidence_tier'] for x in entries)
  entries.append(p)
assert len({x['id'] for x in entries})==len(entries)
payload={'schema_version':1,'operations':'CANDIDATE_ONLY_NOT_PRODUCTION','precedence':['A','B','C','D','E'],'policies':entries,'excluded':excluded}
(O/'policy_payload.json').write_text(json.dumps(payload,ensure_ascii=False,indent=2)+'\n')
def q(x):return "'"+str(x).replace("'","''")+"'"
def j(x):return q(json.dumps(x,ensure_ascii=False))+'::jsonb'
lines=['-- Candidate only; official existing exact-key evidence and validated D model. No historical recalculation.','begin;']
for p in entries:
 lines.append('insert into public.mock_grade_policies(id,answer_key_version_id,version,evidence_tier,grade_count,lower_bounds,upper_bounds,method_version,model_version,confidence,source,scope,verified_at,status,is_current) values('+','.join([q(p['id']),q(p['key_id']),'1',q(p['evidence_tier']),str(p['grade_count']),'array'+str(p['lower_bounds'])+'::numeric[]','array'+str(p['upper_bounds'])+'::numeric[]',q(p['method_version']),q(p['model_version']) if p['model_version'] else 'null',j(p['confidence']),j(p['source']),j(p['scope']),q(p['verified_at']),"'published'",'true'])+');')
lines.append('commit;');(O/'03_policy_seed.sql').write_text('\n'.join(lines)+'\n')
print('Policies',len(entries),'tiers',{t:sum(x['evidence_tier']==t for x in entries) for t in 'ABCD'},'excluded',len(excluded))

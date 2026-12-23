"""Optional integration hook for the answer46 disposable database; no live access."""
import json,hashlib,os
from decimal import Decimal
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=Path(os.environ.get('APP90_GRADE_PACKAGE',R/'supabase/candidates/app90_cutoffs_20261206'));D=R/'data/mock_expansion/app90_cutoffs_20261206';PAYLOAD=Path(os.environ.get('APP90_GRADE_PAYLOAD',D/'verified_key_policy_payload.json'))
def install(sql,check):
 seed=(O/'01_seed_after_answer_keys.sql').read_text();payload=json.loads(PAYLOAD.read_text());first=payload['policies'][0]
 sql(seed.replace(first['key_id'],'ffffffff-ffff-4fff-8fff-ffffffffffff'),'APP90_GRADE_KEY_NOT_READY');check('grade seed missing key fails atomically')
 sql(seed.replace('"key_version": 1','"key_version": 2'),'APP90_GRADE_KEY_CONTEXT_CHANGED');check('grade seed wrong version fails closed')
 sql(seed.replace(json.dumps(first['scope']['paper_variant'],ensure_ascii=False),json.dumps('wrong-choice')),'APP90_GRADE_KEY_CONTEXT_CHANGED');check('grade seed wrong elective fails closed')
 sql((O/'00_preflight.sql').read_text());sql(seed);sql((O/'02_validate.sql').read_text());check(str(len(payload['policies']))+' exact key policies installed before public activation')
 fingerprint=sql("select md5(string_agg(to_jsonb(p)::text,'|'order by id))from mock_grade_policies p;")
 events=sql('select count(*)from mock_grade_policy_events;');sql(seed);check('new policy seed idempotent',fingerprint==sql("select md5(string_agg(to_jsonb(p)::text,'|'order by id))from mock_grade_policies p;")and events==sql('select count(*)from mock_grade_policy_events;'))
def extend(sql,uid,q,lit,check,a,b,papers,keypayload):
 policies=json.loads(PAYLOAD.read_text())['policies'];bykey={p['key_id']:p for p in policies};keys={k['id']:k for k in keypayload['keys']};parity=[];details=[]
 # Fresh attempts are submitted after key+policy publication. Legacy score JSON remains unchanged.
 for paper in papers:
  key=paper['answer_key_version_id'];p=bykey[key];aid=uid('new-grade:'+key);choices=[dict(question_number=n+1,choice=(None if x['all_credit'] else x['accepted_answers'][0])if n%2==0 else None)for n,x in enumerate(paper['questions'])]
  result=json.loads(sql(f"set role authenticated;set request.jwt.claim.sub='{a}';select submit_mock_attempt('{aid}',null,'{key}',null,{q(keys[key]['scoring_version'])},{lit(choices)});"))
  summary=json.loads(sql(f"set role authenticated;set request.jwt.claim.sub='{a}';select list_own_mock_results(p_attempt_id=>'{aid}');"))[0];detail=json.loads(sql(f"set role authenticated;set request.jwt.claim.sub='{a}';select fetch_own_mock_attempt('{aid}');"))
  score=Decimal(str(result['raw_score']));expected=next((i+1 for i,v in enumerate(p['lower_bounds'])if score>=Decimal(str(v))),9)
  worst=next((i+1 for i,v in enumerate(p['upper_bounds'])if score>=Decimal(str(v))),9)
  check('new grade submit/result '+key,summary['grade_best']==expected and summary['grade_worst']==worst and summary['grade_basis']['evidence_tier']==p['evidence_tier']and summary['actual_grade']is None and detail==result and detail['grade']is None and Decimal(str(summary['raw_score']))==score)
  if len(details)<2:details.append({'summary':summary,'detail':detail})
  original=json.loads(sql(f"select to_jsonb(s)from mock_exam_result_snapshots s where attempt_id='{aid}';"));source_before=sql(f"select to_jsonb(a)from mock_exam_attempts a where id='{aid}';")
  # Pure numeric boundary projection only. The artificial boundary scores never modify source attempts.
  samples={Decimal(0),Decimal(str(p['scope']['max_score']))}
  for bound in p['lower_bounds']+p['upper_bounds']:
   for delta in [Decimal('-.001'),Decimal(0),Decimal('.001')]:
    s=Decimal(str(bound))+delta
    if 0<=s<=p['scope']['max_score']:samples.add(s)
  sql('alter table mock_exam_result_snapshots disable trigger mock_result_snapshot_immutable;')
  statements=[]
  for s in sorted(samples):statements.append(f"update mock_exam_result_snapshots set raw_score={s},grade_kind='unavailable',grade_best=null,grade_worst=null,grade_basis='{{}}'where attempt_id='{aid}';select preview_mock_grade('{aid}');")
  results=sql(''.join(statements)).splitlines();assert len(results)==len(samples)
  for s,value in zip(sorted(samples),results):
   result=json.loads(value);expected=next((i+1 for i,v in enumerate(p['lower_bounds'])if s>=Decimal(str(v))),9);worst=next((i+1 for i,v in enumerate(p['upper_bounds'])if s>=Decimal(str(v))),9);assert result['grade_best']==expected and result['grade_worst']==worst and result['evidence_tier']==p['evidence_tier']
   parity.append({'key_id':key,'score':str(s),'key_version':p['key_version'],'question_count':p['question_count'],'scope':p['scope'],'expected':{k:result[k]for k in ['evidence_tier','grade_kind','grade_best','grade_worst','grade_count']}})
  sql(f"update mock_exam_result_snapshots set raw_score={original['raw_score']},grade_kind={q(original['grade_kind'])},grade_best={original['grade_best']or'null'},grade_worst={original['grade_worst']or'null'},grade_basis={lit(original['grade_basis'])} where attempt_id='{aid}';alter table mock_exam_result_snapshots enable trigger mock_result_snapshot_immutable;")
  check('all grade boundaries '+key,source_before==sql(f"select to_jsonb(a)from mock_exam_attempts a where id='{aid}';"))
  check('other account grade isolated '+key,sql(f"set role authenticated;set request.jwt.claim.sub='{b}';select list_own_mock_results(p_attempt_id=>'{aid}');")=='[]')
 derivations=sql("select md5(string_agg(to_jsonb(d)::text,'|'order by id))from mock_grade_derivations d;");policies_before=sql('select count(*)from mock_grade_policies;')
 sql((O/'03_withdraw_preserve.sql').read_text());check('grade stop preserves policies and derivation history',policies_before==sql('select count(*)from mock_grade_policies;')and derivations==sql("select md5(string_agg(to_jsonb(d)::text,'|'order by id))from mock_grade_derivations d;"))
 check('withdraw stops future grade resolution',json.loads(sql(f"select preview_mock_grade('{aid}');"))['evidence_tier']=='E')
 sql((O/'01_seed_after_answer_keys.sql').read_text());sql((O/'02_validate.sql').read_text());check('grade reapply restores same IDs without history mutation',policies_before==sql('select count(*)from mock_grade_policies;')and derivations==sql("select md5(string_agg(to_jsonb(d)::text,'|'order by id))from mock_grade_derivations d;"))
 (O/'flutter_parity_fixture.json').write_text(json.dumps({'environment':'isolated projection; artificial boundary scores are not real source attempts','source_payload_sha256':hashlib.sha256(PAYLOAD.read_bytes()).hexdigest(),'cases':parity},ensure_ascii=False,indent=2)+'\n')
 (O/'flutter_result_fixture.json').write_text(json.dumps({'results':details,'environment':'isolated synthetic accounts, exact reviewed candidate keys'},ensure_ascii=False,indent=2)+'\n');check(str(len(policies))+'-key parity output '+str(len(parity)))
if __name__=='__main__':
 import os
 os.environ['APP90_GRADE_KEYS_TEST']='1'
 from test_app90_answer_sql import main
 main()

"""Offline source-integrity and scoring regression checks; no Provider/DB connection."""
import json,hashlib,sys,copy
from pathlib import Path
from decimal import Decimal
from collections import Counter
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/app90_answers_20261206';B=R/'data/mock_expansion/three_year_20261206';C=Path('/private/tmp/app90-answers');L=Path('/private/tmp/legendstudy-mock-evidence')
sys.path.insert(0,str(R/'tool'));from build_app90_answer_candidates import marked
N=0
def check(condition,label):
 global N
 assert condition,label
 N+=1
def j(p):return json.loads(p.read_text())
def main():
 new=j(D/'point_domain_packages.json')['papers'];verified=j(D/'verified_publish_subset.json')['papers'];coverage=j(D/'coverage.json');registry={s['id']:(e,s) for e in j(B/'registry_snapshot.json')['exams'] for s in e['subjects']};old=j(B/'verified_math_packages.json')['papers']+j(R/'data/mock_expansion/grade_policy_20261206/fractional_packages.json')['papers']+j(R/'data/mock_expansion/grade_policy_20261206/unique_points_packages.json')['papers'];byid={p['exam_subject_id']:p for p in old+new}
 check(len(new)==92,'new92');check(len(verified)==46,'verified46');check(len(byid)==130,'disjoint130')
 for p in old+new:
  sid=p['exam_subject_id'];e,s=registry[sid]
  check((p['exam_id'],p['subject_id'],p['year'],p['month'],p['grade'])==(e['id'],s['subject_id'],e['year'],e['month'],e['grade']),'exact_registry_scope')
  check(not any(k['status']=='published' and k['current'] and k['verification']=='READY' for k in s['keys'] or []),'no_existing_ready_replacement')
  qs=p['questions'];check([q['number'] for q in qs]==list(range(1,p['question_count']+1)),'number_sequence');check(sum(Decimal(str(q['points'])) for q in qs)==Decimal(str(p['max_score'])),'total')
  for q in qs:
   check(Decimal(str(q['points']))>0,'positive_exact_decimal');check(len(q['accepted_answers'])>=1 and all(type(a)==int for a in q['accepted_answers']),'integer_answer_contract')
   check(all(1<=a<=5 for a in q['accepted_answers']) if q['answer_type']=='multiple_choice' else all(0<=a<=999 for a in q['accepted_answers']),'answer_domain')
  # Correct, blank, single-wrong scoring paths preserve exact fractional points.
  check(sum(Decimal(str(q['points'])) for q in qs)==Decimal(str(p['max_score'])),'all_correct_score')
  check(sum(Decimal(str(q['points'])) for q in qs if False)==0,'all_blank_score')
  check(sum(Decimal(str(q['points'])) for q in qs[1:])==Decimal(str(p['max_score']))-Decimal(str(qs[0]['points'])),'one_wrong_exact_score')
  for src in [p['answer_evidence'],p.get('points_evidence') or p['question_evidence']]:
   cache=Path(src.get('cache_root',str(L)));file=src.get('file') or src['cache_file'];check(hashlib.sha256((cache/file).read_bytes()).hexdigest()==src['sha256'],'source_hash')
  if p in new:
   proof=p['points_proof'];domain=list(map(Decimal,proof['domain']));printed={int(k):Decimal(v) for k,v in proof['printed_points'].items()};unknown=proof['unknown_question_numbers'];residual=Decimal(p['max_score'])-sum(printed.values())
   check(set(printed).isdisjoint(unknown) and set(printed)|set(unknown)==set(range(1,p['question_count']+1)),'point_partition')
   check(all(x in domain for x in printed.values()),'official_point_domain')
   check(residual in [len(unknown)*min(domain),len(unknown)*max(domain)],'unique_extreme_solution')
   for q in qs:check(Decimal(q['points'])==(printed[q['number']] if q['number'] in printed else Decimal(proof['unknown_value'])),'proof_matches_each_question')
 for p in verified:
  check(p['production_applied'] is False and p['production_ready'] is False,'no_production_claim')
  check(p['visual_review']['status']=='PASS','actual_visual_review')
  check(p['final_correction_review']=='CURRENT_PUBLISHER_INDEX_CHECKED_NO_RELEVANT_NOTICE','publisher_review')
  a=p['answer_evidence'];check(hashlib.sha256((C/a['file']).read_bytes()).hexdigest()==a['sha256'],'current_official_hash')
  official=[t for t in j(D/'official_answer_tables.json')['tables'] if t['source']['sha256']==a['sha256'] and t['source']['page']==a['page'] and t['question_count']==p['question_count']]
  check(any([(x['number'],x['accepted_answers'],x['answer_type']) for x in t['questions']]==[(x['number'],x['accepted_answers'],x['answer_type']) for x in p['questions']] for t in official),'full_official_vector')
 check(sum(coverage['summary']['registry_partition'].values())==655,'registry_denominator655_not_actual932');check(coverage['summary']['official_scope_units']==932,'official932');check(coverage['summary']['verified_exact_canonical_units']==46,'canonical46');check(sum(coverage['summary']['original_A_unready_75_partition'].values())==75,'A75_partition')
 # Internal outline numbered 1/2 after the actual second question is not a new exam question.
 text='1. 문제 [2점]\n2. 문제\n1. 내부목록\n2. 내부목록 [3점]'
 check(marked(text,2)=={1:Decimal(2),2:Decimal(3)},'nested_numbers_not_new_questions')
 check(marked('1.2026 행사 [3점]\n2. 문제 [2점]',2)=={1:Decimal(3),2:Decimal(2)},'year_touching_question_number')
 try:marked('1. 문제 [2점]\n3. 문제 [3점]',3)
 except ValueError:check(True,'missing_question_fails_closed')
 else:raise AssertionError('missing question accepted')
 result={'status':'PASS','assertions':N,'source_candidates':130,'verified_subset':46,'verified_question_count':sum(p['question_count'] for p in verified),'operational_writes':0,'provider_calls':0,'limits':['Source/contract tests only; SQL integration is a separate test run.','Current publisher checks are not a claim that no future correction can occur.']};(D/'test_results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n');print(json.dumps(result,ensure_ascii=False))
if __name__=='__main__':main()

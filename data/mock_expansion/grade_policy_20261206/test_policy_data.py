"""Cross-file scope and exact decimal checks; no network or database writes."""
from pathlib import Path
from decimal import Decimal
import json
D=Path(__file__).parent;R=D.parents[2];passed=0
def check(value):
 global passed
 assert value
 passed+=1
p=json.loads((D/'policies.json').read_text())
registry=json.loads((R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams']
subjects={s['id']:(e,s) for e in registry for s in e['subjects']}
seen=set()
for x in p['policies']:
 pair=x['exam_subject_id'],x['paper_variant'];check(pair not in seen);seen.add(pair)
 e,s=subjects[x['exam_subject_id']]
 check((x['exam_id'],x['subject_id'],x['execution_year'],x['month'],x['grade_level'])==(e['id'],s['subject_id'],e['year'],e['month'],e['grade']))
 check(all(k in {v['id'] for v in s.get('keys') or []} for k in x['key_ids']))
 check(x['grade_count']==9 and x['production_applied'] is False)
 check(len(x['source']['sha256'])==64 and x['source']['url'].startswith('https://'))
 if x['evaluation_method']=='absolute':
  b=x['minimum_scores'];check(len(b)==9 and b[-1]==0 and all(a>b for a,b in zip(b,b[1:])))
  for grade,cut in enumerate(b,1):
   check(next(i+1 for i,bound in enumerate(b) if Decimal(str(cut))>=Decimal(str(bound)))==grade)
   if grade<9:check(next(i+1 for i,bound in enumerate(b) if Decimal(str(cut))-Decimal('.01')>=Decimal(str(bound)))==grade+1)
 else:check(x['minimum_scores'] is None and x['grade_kind']=='unavailable')
check(next(x for x in p['policies'] if x['policy_id']=='SEN-2025-03-G1-사회-v1')['evaluation_method']=='absolute')
check(next(x for x in p['policies'] if x['policy_id']=='SEN-2025-06-G1-사회탐구-v1')['evaluation_method']=='relative')
sets=[]
for filename in ['fractional_packages.json','unique_points_packages.json']:
 data=json.loads((D/filename).read_text());ids=set()
 for paper in data['papers']:
  check(paper['exam_subject_id'] not in ids);ids.add(paper['exam_subject_id'])
  check([q['number'] for q in paper['questions']]==list(range(1,paper['question_count']+1)))
  check(sum(Decimal(q['points']) for q in paper['questions'])==Decimal(paper['max_score']))
  check(paper['production_ready'] is False and paper['final_correction_review']=='PENDING')
  for q in paper['questions']:check(Decimal(q['points'])>0 and len(q['accepted_answers'])==1)
  if 'points_proof' in paper:
   proof=paper['points_proof'];check(proof['residual']==proof['minimum_possible_sum']);check(proof['solution_count']==1)
 sets.append(ids)
check(not sets[0]&sets[1])
result={'checks_passed':passed,'policies':len(p['policies']),'fractional_papers':len(sets[0]),'unique_point_papers':len(sets[1]),'production_writes':0}
(D/'test_results.json').write_text(json.dumps(result,indent=2)+'\n');print(result)

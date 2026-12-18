"""Offline exact-identity/source/point invariants; not a production or AI test."""
import json,hashlib,sys
from pathlib import Path
from decimal import Decimal
from collections import Counter
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from review_app90_answer_packages import vector
D=R/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers')
def load(p):return json.loads(p.read_text())
count=0
def check(condition):
 global count
 assert condition
 count+=1
frozen=load(D/'verified_publish_subset.json')['papers'];extra=load(D/'verified_incremental_subset.json');union=load(D/'verified_union_subset.json')['papers'];reviews={r['exam_subject_id']:r for r in load(D/'incremental_official_comparison.json')['papers']};scope=load(R/'data/mock_expansion/app90_scope_20261206/scope_report.json')['subjects'];canon={};keys=set();ids=set()
check(len(frozen)==46 and len(extra['papers'])==40 and len(union)==86)
check(extra['frozen_base_sha256']==hashlib.sha256((D/'verified_publish_subset.json').read_bytes()).hexdigest())
check(union[:46]==frozen and union[46:]==extra['papers'])
check(sum(p['question_count'] for p in union)==2210)
for p in union:
 sid=p['exam_subject_id'];check(sid not in ids);ids.add(sid);check(p['answer_key_version_id'] not in keys);keys.add(p['answer_key_version_id'])
 matches=[s for s in scope if sid in s['registry_ids']];check(len(matches)==1);s=matches[0];check(s['exam_id']==p['exam_id']);check((s['year'],s['month'],s['grade'])==(p['year'],p['month'],p['grade']));check(not s['published_ready_key_ids']);canon[s['identity']]=sid
 check(len(p['questions'])==p['question_count']);check([q['number'] for q in p['questions']]==list(range(1,p['question_count']+1)));check(sum(Decimal(q['points']) for q in p['questions'])==Decimal(str(p['max_score'])))
 check(p['production_ready'] is False and p['production_applied'] is False)
 for q in p['questions']:check(Decimal(q['points'])>0);check(bool(q['accepted_answers']));check(q['answer_type'] in ('numeric','multiple_choice'))
 source=p['answer_evidence'];check(hashlib.sha256((Path(source['cache_root'])/source['file']).read_bytes()).hexdigest()==source['sha256'])
 check(p['visual_review']['status']=='PASS');check(hashlib.sha256((C/p['visual_review']['board']).read_bytes()).hexdigest()==p['visual_review']['board_sha256'])
 if sid in reviews and reviews[sid]['official_current_comparison']=='FULL_ANSWER_VECTOR_MATCH':
  check(p['canonical_identity']==s['identity']);check(p['final_correction_review']=='CURRENT_PUBLISHER_INDEX_CHECKED_NO_RELEVANT_NOTICE')
 if source['file'].endswith('.hwp'):
  check(len(source['independent_readers'])==2);check(source['render_evidence']['sha256']==p['visual_review']['render_source_sha256']);check('NOT TESTED' in p['visual_review']['scope']);check(hashlib.sha256((C/source['render_evidence']['cache_file']).read_bytes()).hexdigest()==source['render_evidence']['sha256'])
check(len(canon)==86)
coverage=load(D/'incremental_coverage.json');check(len(coverage['registry_rows'])==655);check(Counter(r['status'] for r in coverage['registry_rows'])==Counter({'EXISTING_OPERATIONAL_READY':186,'VERIFIED_SOURCE_CANDIDATE_NOT_APPLIED':86,'EXTRACTED_CANDIDATE_NOT_READY':45,'NO_CANDIDATE':338}));check(len(coverage['remaining_candidates'])==45);check(all(r['technical_blocker'] for r in coverage['remaining_candidates']))
guides=load(D/'guide_domain_independent_review.json');proofs={p['exam_subject_id']:p['points_proof'] for p in union if 'points_proof' in p};check(len(proofs)==71);check({r['exam_subject_id'] for r in guides['matched_candidates']}==set(proofs))
for r in guides['matched_candidates']:check(r['guide_sha256']==proofs[r['exam_subject_id']]['official_domain_source']['sha256']);check(r['domain']==proofs[r['exam_subject_id']]['domain']);check(r['status']=='INDEPENDENT_EXACT_ROW_MATCH')
for v in guides['visuals']:check(v['status']=='PASS');check(hashlib.sha256((C/v['file']).read_bytes()).hexdigest()==v['sha256'])
receipt={'assertions_passed':count,'status':'PASS','verified_source_candidates':86,'questions':2210,'canonical_units':86,'new_HWP_sources':19,'HWP_original_page_layout':'NOT_TESTED','provider_calls':0,'production_changes':0}
(D/'incremental_test_results.json').write_text(json.dumps(receipt,indent=2)+'\n');print(json.dumps(receipt))

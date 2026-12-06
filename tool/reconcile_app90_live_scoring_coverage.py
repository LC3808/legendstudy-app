from pathlib import Path
import json,collections,hashlib
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion';read=lambda p:json.loads(p.read_text());O=D/'app90_release_20261206/scoring_live_summary';rest=read(O/'public_rest.json');live={k['answer_key_version_id']:k for k in rest['mock_exam_scoring_availability_v3']['rows']};papers=[];policy=[]
for batch,af,pf in [('base','verified_union_subset','verified_key_policy_payload_final'),('march','verified_march_followup','verified_key_policy_payload_march'),('ebs','verified_ebs_followup','verified_key_policy_payload_ebs'),('chem','verified_chem_followup','verified_key_policy_payload_chem'),('items','verified_items_followup','verified_key_policy_payload_items'),('tamgu','verified_tamgu_followup','verified_key_policy_payload_tamgu')]:
 papers += [p|{'batch':batch}for p in read(D/f'app90_answers_20261206/{af}.json')['papers']];policy += read(D/f'app90_cutoffs_20261206/{pf}.json')['policies']
assert len(papers)==len({p['exam_subject_id']for p in papers})==len({p['answer_key_version_id']for p in papers});assert set(p['answer_key_version_id']for p in papers)==set(p['key_id']for p in policy)
for p in papers:
 k=live[p['answer_key_version_id']];assert k['availability']=='scoring_available'and k['exam_subject_id']==p['exam_subject_id']and k['question_count']==p['question_count']and float(k['max_score'])==float(p['max_score'])
scope=read(D/'app90_scope_20261206/scope_report.json');cov={r['exam_subject_id']:r for r in read(D/'app90_answers_20261206/coverage.json')['registry_rows']};byid={p['exam_subject_id']:p for p in papers};units=[]
for s in scope['subjects']:
 old=[k for k in s['published_ready_key_ids']if k in live];new=[byid[sid]['answer_key_version_id']for sid in s['registry_ids']if sid in byid];ready=bool(old or new);reasons=[]
 if not ready:
  if not s['registry_ids']:reasons=['REGISTRY_MAPPING_MISSING']
  else:reasons=sorted({cov[sid].get('reason',cov[sid]['status'])for sid in s['registry_ids']if sid in cov})or['EXACT_VARIANT_CONNECTION_PENDING']
 units.append(s|{'operational_ready':ready,'operational_key_ids':old+new,'remaining_reasons':reasons})
assert sum(u['operational_ready']for u in units)==192+len(papers)
summary={'date_kst':'2026-12-06','status':'PARTIAL','total_exams':45,'canonical_subject_units':len(units),'operational_ready_units':sum(u['operational_ready']for u in units),'remaining_units':sum(not u['operational_ready']for u in units),'new_keys':len(papers),'new_questions':sum(p['question_count']for p in papers),'new_by_grade':dict(collections.Counter(p['grade']for p in papers)),'new_grade_tiers':dict(collections.Counter(p['evidence_tier']for p in policy)),'new_integer_keys':sum(live[p['answer_key_version_id']]['scoring_version']=='mixed-v2'for p in papers),'new_decimal_keys':sum(live[p['answer_key_version_id']]['scoring_version']=='mixed-v3-decimal'for p in papers),'global_public_legacy':rest['mock_exam_scoring_availability']['count'],'global_public_v3':len(live),'grade_coverage_note':'Old ready units are not all revalidated grade policies. New exact key policies have live rollback submit/list checks; do not label all ready units grade-complete.','app_deployment':False,'decimal_client':'Current installed QA flag OFF; decimal keys need separately authorized app release.','remaining_reason_counts':dict(collections.Counter(r for u in units if not u['operational_ready']for r in u['remaining_reasons']))}
(O/'coverage.json').write_text(json.dumps({'summary':summary,'units':units},ensure_ascii=False,indent=2)+'\n');print(json.dumps(summary,ensure_ascii=False))

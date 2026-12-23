"""Build reviewed source candidates only; no database connection or publication."""
import json,hashlib,uuid,copy,csv
from pathlib import Path
from collections import Counter
from decimal import Decimal
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/app90_answers_20261206';B=R/'data/mock_expansion/three_year_20261206';P=R/'data/mock_expansion/grade_policy_20261206';C=Path('/private/tmp/app90-answers')
def load(p):return json.loads(p.read_text())
def main():
 original=load(B/'verified_math_packages.json')['papers']+load(P/'fractional_packages.json')['papers']+load(P/'unique_points_packages.json')['papers'];new=load(D/'point_domain_packages.json')['papers'];packages={p['exam_subject_id']:p for p in original+new};reviews=load(D/'current_official_comparison.json')['papers'];visual=load(D/'visual_review_manifest.json');visuals={x['exam_subject_id']:x for x in visual['papers']};accepted=[]
 for review in reviews:
  sid=review['exam_subject_id']
  if review['official_current_comparison']!='FULL_ANSWER_VECTOR_MATCH' or sid not in visuals:continue
  p=copy.deepcopy(packages[sid]);v=visuals[sid];assert v['source_sha256']==review['official_source']['sha256'];assert v['board_sha256']==hashlib.sha256((C/v['board']).read_bytes()).hexdigest();assert v['status']=='PASS'
  p['prior_answer_evidence']=p['answer_evidence'];p['answer_evidence']=review['official_source']|{'file':review['official_source']['cache_file'],'cache_root':str(C)}
  p['answer_key_version_id']=p.get('answer_key_version_id') or str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/scoring/app90-answer-20261206/'+sid+':common:v1'))
  p['points_evidence']=p.get('points_evidence') or p['question_evidence'];p['exam_type']='national_mock';p['visual_review']=v;p['final_correction_review']=review['correction_review'];p['correction_review_scope']=review['correction_scope'];p['correction_notice_evidence']='correction_notice_checks.json';p['candidate_status']='VERIFIED_SOURCE_CANDIDATE';p['production_ready']=False;p['production_applied']=False;p['release_blocker']='Owner-approved SQL application and isolated integration validation are separate gates.'
  p['questions']=[q|{'points':str(Decimal(str(q['points'])))} for q in p['questions']];accepted.append(p)
 assert len(accepted)==46 and len({p['exam_subject_id'] for p in accepted})==46
 (D/'verified_publish_subset.json').write_text(json.dumps({'papers':accepted,'operational_apply':False,'notes':['Current publisher files checked on 2026-12-06; no prediction about later changes.','No grade cutoff creation in this answer package. Preserve separately versioned grade evidence.','Fractional points require approved numeric-engine migration before SQL installation.','Existing math candidate key IDs preserved. No existing READY keys replaced.']},ensure_ascii=False,indent=2)+'\n')
 rows=load(B/'coverage.json')['subjects'];existing={r['exam_subject_id'] for r in rows if r['existing_ready_keys']};assert not existing.intersection(packages)
 errors={e['exam_subject_id']:e for e in load(D/'point_domain_packages.json')['errors']};ready={p['exam_subject_id'] for p in accepted};out=[]
 for r in rows:
  sid=r['exam_subject_id'];x={k:r[k] for k in ['exam_id','exam_subject_id','subject_id','year','month','grade','subject_label']}
  if sid in existing:x.update(status='EXISTING_OPERATIONAL_READY',reason=None)
  elif sid in ready:x.update(status='VERIFIED_SOURCE_CANDIDATE_NOT_APPLIED',reason='ISOLATED_SQL_AND_OWNER_APPLICATION_PENDING')
  elif sid in packages:x.update(status='EXTRACTED_CANDIDATE_NOT_READY',reason='EXACT_CURRENT_OFFICIAL_ANSWER_AND_CORRECTION_REVIEW_PENDING')
  else:x.update(status='NO_CANDIDATE',reason=errors.get(sid,{}).get('reason',r.get('reason')))
  out.append(x)
 policies=load(P/'policies.json')['policies'];a={p['exam_subject_id'] for p in policies if p['evidence_tier']=='A' and p.get('minimum_scores') and not p['key_ids']};assert len(a)==75
 absolute=[x for x in out if x['exam_subject_id'] in a]
 scope=load(R/'data/mock_expansion/app90_scope_20261206/scope_report.json');canonical={x['identity'] for x in scope['subjects'] if ready.intersection(x['registry_ids'])};candidate_units={x['identity'] for x in scope['subjects'] if set(packages).intersection(x['registry_ids'])}
 summary={'registry_occurrence_rows':len(rows),'registry_partition':dict(Counter(x['status'] for x in out)),'new_extracted_candidates':len(new),'new_extracted_questions':sum(p['question_count'] for p in new),'previous_candidates':len(original),'verified_source_candidates':len(accepted),'verified_questions':sum(p['question_count'] for p in accepted),'verified_previous':sum(p['exam_subject_id'] in {x['exam_subject_id'] for x in original} for p in accepted),'verified_new':sum(p['exam_subject_id'] in {x['exam_subject_id'] for x in new} for p in accepted),'original_A_unready_75_partition':dict(Counter(x['status'] for x in absolute)),'official_scope_units':scope['summary']['actual_selectable_subject_units'],'verified_exact_canonical_units':len(canonical),'all_candidate_exact_canonical_units':len(candidate_units),'unresolved_registry_reason_counts':dict(Counter(x['reason'] for x in out if x['status']=='NO_CANDIDATE')),'operational_changes':0,'provider_calls':0}
 (D/'coverage.json').write_text(json.dumps({'summary':summary,'registry_rows':out,'absolute_priority_rows':absolute},ensure_ascii=False,indent=2)+'\n')
 with (D/'coverage.csv').open('w',newline='',encoding='utf-8-sig') as f:w=csv.DictWriter(f,fieldnames=list(out[0]),lineterminator="\n");w.writeheader();w.writerows(out)
 print(json.dumps(summary,ensure_ascii=False,indent=2))
if __name__=='__main__':main()

"""Reconcile saved EBS exam/subject identities with existing Registry, read-only."""
import json, hashlib, collections
from pathlib import Path
R=Path(__file__).resolve().parents[1]
O=R/'data/mock_expansion/app90_scope_20261206'
def read(p): return json.loads(p.read_text())
def write(p,d): p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n')
ALIASES={
 '국어(화작)':'화법과 작문','국어(언매)':'언어와 매체',
 '수학(확통)':'확률과 통계','수학(미적)':'미적분','수학(기하)':'기하',
 '사회':'통합사회','사회탐구':'통합사회','과학':'통합과학','과학탐구':'통합과학',
 '사회문화':'사회·문화','정치와법':'정치와 법',
 **{name+suffix:name+roman for name in ['물리학','화학','생명과학','지구과학'] for suffix,roman in [('', 'Ⅰ'),('1','Ⅰ'),('2','Ⅱ')]},
 **{name:name+'Ⅰ' for name in ['독일어','러시아어','베트남어','스페인어','아랍어','일본어','중국어','프랑스어','한문']},
}
def main():
 inventory=read(O/'ebs_subjects.json')
 registry=read(R/'data/mock_expansion/three_year_20261206/registry_snapshot.json')['exams']
 byid={e['id']:e for e in registry}
 coverage=read(R/'supabase/candidates/grade_policy_20261206/coverage_by_tier.json')
 keytier={r['key_id']:r['evidence_tier'] for r in coverage['current_published_keys_2024_2026']['rows']}
 subtier={r['exam_subject_id']:r['evidence_tier'] for r in coverage['registered_subjects']['rows']}
 candidate_path=R/'data/mock_expansion/app90_answers_20261206/verified_union_subset.json'
 validated={p['exam_subject_id']:p for p in read(candidate_path)['papers']} if candidate_path.exists() else {}
 units=[]; containers=[]; unmatched=[]; exams=[]; files=set()
 for item in inventory:
  e=item['exam']; assert 'error' not in item
  for source in [item['source']]+[a['source'] for a in item['areas']]:
   data=(O/'responses'/source['file']).read_bytes()
   assert hashlib.sha256(data).hexdigest()==source['sha256']; files.add(source['file'])
  names=[s['value'] for a in item['areas'] for s in a['subjects']]
  assert len(names)==len(set(names))
  found=collections.defaultdict(list)
  for s in byid.get(e['exam_id'],{}).get('subjects',[]):
   name=ALIASES.get(s['label'],s['label'])
   if e['grade']==3 and name in ['국어','수학']:
    variants={k['variant'].split(' · ')[0] for k in s['keys'] or []}
    variants=variants.intersection(names)
    containers.append({'exam_subject_id':s['id'],'exam_id':e['exam_id'],'label':s['label'],'resolved_choices':sorted(variants),'note':'Aggregate Registry container; never count as an extra selectable subject.'})
    for v in variants:found[v].append(s)
   elif name in names:found[name].append(s)
   else:unmatched.append({'exam_subject_id':s['id'],'exam_id':e['exam_id'],'label':s['label'],'reason':'No exact subject or documented alias in this exam EBS response; preserved, not deleted.'})
  for a in item['areas']:
   for s in a['subjects']:
    ids=found[s['value']]; keys=[]
    for reg in ids:
     for k in reg['keys'] or []:
      if e['grade']==3 and reg['code'] in ['math','korean'] and k['variant'].split(' · ')[0]!=s['value']:continue
      if k['status']=='published' and k['current'] and k['verification']=='READY':keys.append(k['id'])
    tiers=[keytier[k] for k in keys if k in keytier]
    # Aggregate parent evidence cannot be transferred across choice subjects.
    tiers += [subtier[x['id']] for x in ids if not(e['grade']==3 and x['label'] in ['국어','수학'])]
    units.append({'identity':e['ebs_irecord']+':'+s['code'],'ebs_exam_id':e['ebs_irecord'],'ebs_subject_id':s['code'],
     'year':e['year'],'month':e['month'],'grade':e['grade'],'exam_type':e['exam_type'],'exam_id':e['exam_id'],
     'subject':s['value'],'area':a['area']['value'],'source':a['source'],
     'registry_ids':sorted({x['id'] for x in ids}),'published_ready_key_ids':sorted(set(keys)),
     'new_verified_candidate':any(x['id'] in validated for x in ids),
     'candidate_evidence_tier':min(tiers) if tiers else 'E'})
  exams.append({**e,'actual_selectable_subjects':len(names),'registry_rows':len(byid.get(e['exam_id'],{}).get('subjects',[]))})
 assert len(units)==len({x['identity'] for x in units})
 summary={'checked_on':'2026-12-06','exam_count':len(exams),'actual_selectable_subject_units':len(units),
  'by_year':dict(collections.Counter(str(x['year']) for x in units)),
  'registered_exam_count':len(byid),'registry_occurrence_rows':sum(len(x['subjects']) for x in registry),
  'units_with_exact_registry_mapping':sum(bool(x['registry_ids']) for x in units),
  'units_with_published_ready_key':sum(bool(x['published_ready_key_ids']) for x in units),
  'candidate_grade_evidence':dict(collections.Counter(x['candidate_evidence_tier'] for x in units)),
  'ready_and_candidate_grade_evidence':sum(bool(x['published_ready_key_ids']) and x['candidate_evidence_tier']!='E' for x in units),
  'new_verified_candidate_units':sum(x['new_verified_candidate'] for x in units),
  'ready_if_candidates_approved':sum(bool(x['published_ready_key_ids']) or x['new_verified_candidate'] for x in units),
  'ready_and_grade_if_approved':sum((bool(x['published_ready_key_ids']) or x['new_verified_candidate']) and x['candidate_evidence_tier']!='E' for x in units),
  'saved_response_count':len(files),'missing_exams':[x for x in exams if x['status']!='REGISTERED'],
  'counting_rule':'One actual exam + selectable subject. Korean/math choices separate; odd/even keys and duplicate Registry aliases do not add units. EBS identifiers are opaque, never parsed as exam dates.',
  'operations':'READ_ONLY snapshot and locally derived candidate evidence; no production changes; candidate grade coverage is not deployed coverage.'}
 write(O/'scope_report.json',{'summary':summary,'exams':exams,'subjects':units,'aggregate_containers':containers,'unmatched_registry_rows':unmatched})
 print(json.dumps(summary,ensure_ascii=False,indent=2))
if __name__=='__main__':main()

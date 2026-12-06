"""Exact-exam official statistics; never infer raw thresholds from standard scores."""
import hashlib,json,re,uuid
from pathlib import Path
from collections import defaultdict,Counter
from python_calamine import CalamineWorkbook
ROOT=Path(__file__).resolve().parents[3]
DEST=Path(__file__).parent
CACHE=Path('/private/tmp/mock-grade-policy')
registry=json.loads((ROOT/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams']
manifest=json.loads((CACHE/'official-stat-manifest.json').read_text())
archives={x['file']:x for x in manifest}
entries=json.loads((CACHE/'stat-entries.json').read_text())
statistics=[];policies=[];unmapped=[]
for ent in entries:
 if not ent['file'].endswith(('.xls','.xlsx')):continue
 name=ent['entry'].split('/')[-1]
 match=re.search(r'(202[456])학년도\s*(\d+)월\s*고([123])',name)
 assert match,name
 year,month,grade=map(int,match.groups())
 path=CACHE/ent['file'];assert hashlib.sha256(path.read_bytes()).hexdigest()==ent['sha256']
 wb=CalamineWorkbook.from_path(str(path));sheet=next(s for s in wb.sheet_names if '등급구분' in s)
 rows=wb.get_sheet_by_name(sheet).to_python()
 header_i=next(i for i,r in enumerate(rows) if r[0]=='영역명')
 header=rows[header_i];gi=header.index('등급');si=header.index('점수')
 declarations=[r[0] for r in rows[:header_i] if isinstance(r[0],str) and '점수에 의한' in r[0]]
 raw_names=[];std_names=[]
 for d in declarations:
  names=re.sub(r'^\s*-\s*','',d.split(':')[0]).replace(' ','').split(',')
  (raw_names if '원점수에' in d else std_names).extend(names)
 curves=defaultdict(list)
 for n,r in enumerate(rows[header_i+1:],header_i+2):
  if str(r[gi]).replace('.0','') not in list(map(str,range(1,10))):continue
  domain=str(r[0]);subject=str(r[1]) if gi==2 and r[1] else domain
  assert domain in raw_names+std_names,(name,domain,declarations)
  curves[(domain,subject)].append({'grade':int(float(r[gi])),'minimum_score':None if r[si] in ('-','') else int(r[si]),'count':0 if r[si+1] in ('-','') else int(r[si+1]),'percentage':r[si+2],'row_1based':n})
 source={'publisher':'서울특별시교육청','url':archives[ent['archive']]['url'],'archive_sha256':archives[ent['archive']]['sha256'],'original_entry':ent['entry'],'sha256':ent['sha256'],'sheet':sheet,'declarations':declarations,'published_at':None}
 ex=next((e for e in registry if (e['year'],e['month'],e['grade'],e['type'])==(year,month,grade,'national_mock')),None)
 stat={'year':year,'month':month,'grade':grade,'exam_type':'national_mock','exam_id':ex['id'] if ex else None,'source':source,'curves':[]}
 for (domain,subject),curve in curves.items():
  assert [x['grade'] for x in curve]==list(range(1,10)),(name,subject)
  basis='raw' if domain in raw_names else 'standard'
  stat['curves'].append({'domain':domain,'subject':subject,'score_basis':basis,'grades':curve})
  wanted=domain in ('영어','한국사') or (grade==1 and subject in ('사회','과학','통합사회','통합과학','사회탐구','과학탐구')) or (year==2026 and grade==2 and subject in ('사회탐구','과학탐구'))
  if not wanted:continue
  label={'사회탐구':'사회','과학탐구':'과학','통합사회':'사회','통합과학':'과학'}.get(subject,subject)
  code={'영어':'english','한국사':'korean_history','사회':'integrated_social','과학':'integrated_science'}[label]
  candidates=[s for s in ex['subjects'] if s['code']==code and s['label'] in (label,'통합'+label,label+'탐구')] if ex else []
  assert len(candidates)<=1,(name,subject)
  sid=candidates[0] if candidates else None
  boundary=[r['minimum_score'] for r in curve]
  # Absolute policy requires official raw declaration AND the published complete nine-grade series.
  absolute=basis=='raw' and (boundary==list(range(90,10,-10))+[0] if domain=='영어' else boundary==list(range(40,0,-5))+[0])
  if basis=='raw':assert absolute,(name,subject,boundary)
  identifier=f'SEN-{year}-{month:02d}-G{grade}-{subject}-v1'
  p={'policy_id':identifier,'version':1,'exam_id':ex['id'] if ex else None,'exam_subject_id':sid['id'] if sid else None,'subject_id':sid['subject_id'] if sid else None,'paper_variant':'공통','execution_year':year,'academic_year':year,'month':month,'grade_level':grade,'curriculum':None,'curriculum_verification':'Grade system verified from exact exam results; curriculum edition not inferred from grade/year.','exam_date':None,'exam_date_verification':'Official statistics identify year/month, not execution day.','exam_type':'national_mock','subject_label':sid['label'] if sid else label,'max_score':100 if domain=='영어' else 50,'evaluation_method':'absolute' if absolute else 'relative','grade_count':9,'minimum_scores':boundary if absolute else None,'official_standard_score_thresholds':None if absolute else boundary,'score_basis':basis,'source':source|{'grade_rows_1based':[x['row_1based'] for x in curve]},'evidence_tier':'A','method_version':'official_same_exam_statistics_v1','published_at':None,'grade_kind':'confirmed' if absolute else 'unavailable','verification_status':'VERIFIED_EXACT_EXAM' if sid else 'REGISTRY_NOT_REGISTERED','production_applied':False,'key_ids':[k['id'] for k in sid.get('keys') or []] if sid else []}
  if not absolute:p['raw_grade_blocker']='Official standard-score boundaries cannot be applied to raw scores; exact conversion/model needed.'
  (policies if sid else unmapped).append(p)
 statistics.append(stat)
assert len(statistics)==36
assert len({(x['year'],x['month'],x['grade']) for x in statistics})==36
assert len({p['exam_subject_id'] for p in policies})==len(policies)
for f,v in [('official_statistics.json',{'exams':statistics}),('policies.json',{'policies':policies,'unregistered_policies':unmapped,'scope':'Exact national-mock exam. No subject-name-only fallback. No internal-school 5-grade substitution.','operations':'CANDIDATE_ONLY'})]:
 (DEST/f).write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n')
print('official exams',len(statistics),'mapped policies',len(policies),'unregistered',len(unmapped),'methods',Counter(x['evaluation_method'] for x in policies))

"""Bind reviewed sources to the exact approved candidate keys; no inference or DB call."""
import json,uuid,hashlib,collections,argparse
from pathlib import Path
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/app90_cutoffs_20261206';O=R/'supabase/candidates/app90_cutoffs_20261206'
def read(p):return json.loads(p.read_text())
def write(p,v):p.write_text(json.dumps(v,ensure_ascii=False,indent=2)+'\n')
def q(v):return "'"+str(v).replace("'","''")+"'"
REVIEWED={
'1707_5.png':[50,46,42.5,38.5,32.5,23,13,9.5], '1709_4.png':[42.5,36,28.5,21,15,11.5,8.5,6.5], '1709_3.png':[42.5,38,33.5,26.5,19,12,9,7.5],
'1711_4.png':[44,38.5,31.5,24.5,18,12,9,6.5], '1711_3.png':[42.5,37.5,32.5,27.5,21,15,11,9],
'1619_9.png':[48,45,40,31,19,13,9,6], '1619_7.png':[48,43,36,26,18,13,10,7], '1619_8.png':[47,40,31,22,15,13,10,6],
'1619_3.png':[47,44,40,36,27,18,11,8], '1619_6.png':[48,45,41,35,27,19,13,8], '1619_4.png':[47,41,33,29,22,13,10,7],
'1619_10.png':[44,39,32,25,19,13,10,7], '1619_5.png':[48,45,40,33,25,16,11,7],
'1707_6.png':[48,43,38,30.5,23,15.5,11,8.5], '1712_4.png':[47,43.5,36,27,19.5,12,9.5,7], '1712_3.png':[42.5,39,35.5,29.5,23.5,13,9,7]}
# These 31 exact raw columns were visually checked against the source images.
REVIEWED.update({'1619_11.png': [48, 44, 38, 30, 22, 15, 11, 7], '1619_12.png': [47, 42, 34, 26, 18, 13, 10, 7], '1619_13.png': [50, 45, 41, 32, 23, 18, 15, 11], '1619_14.png': [47, 42, 36, 28, 21, 16, 11, 8], '1619_15.png': [46, 42, 36, 30, 22, 15, 10, 8], '1708_6.png': [47, 41, 32, 25, 17, 13, 10, 6], '1708_7.png': [47, 42, 34, 23, 14, 10, 7, 6], '1708_8.png': [42, 34, 28, 20, 13, 10, 8, 5], '1708_9.png': [45, 40, 31, 22, 15, 11, 9, 5], '1708_10.png': [48, 44, 37, 27, 17, 10, 8, 6], '1708_11.png': [50, 45, 36, 27, 17, 12, 8, 6], '1708_12.png': [47, 42, 32, 24, 16, 12, 9, 6], '1708_13.png': [46, 38, 27, 18, 12, 10, 8, 6], '1708_14.png': [45, 42, 37, 31, 22, 15, 10, 8], '1708_15.png': [46, 44, 38, 29, 18, 11, 9, 6], '1708_16.png': [43, 27, 17, 12, 9, 7, 6, 4], '1708_17.png': [44, 39, 31, 24, 18, 14, 11, 9], '1708_18.png': [34, 25, 19, 15, 11, 10, 7, 5], '1708_19.png': [42, 38, 34, 29, 23, 17, 11, 8], '1708_20.png': [37, 26, 19, 15, 12, 9, 7, 5], '1708_21.png': [47, 42, 35, 27, 18, 13, 10, 7], '1708_22.png': [34, 20, 16, 12, 10, 8, 6, 3], '1705_4.png': [45, 40, 35, 29, 23, 16, 12, 8], '1705_5.png': [44, 36, 31, 24, 17, 13, 10, 7], '1705_6.png': [45, 39, 31, 25, 17, 14, 10, 8], '1705_7.png': [47, 43, 39, 32, 24, 17, 12, 8], '1705_8.png': [50, 43, 35, 26, 17, 12, 8, 6], '1705_9.png': [50, 45, 37, 27, 17, 10, 8, 6], '1705_10.png': [36, 28, 22, 16, 13, 11, 8, 5], '1705_11.png': [47, 42, 33, 25, 18, 13, 8, 7], '1705_12.png': [45, 42, 37, 31, 23, 15, 10, 7]})
TITLE_BY_CODE={"integrated_social":"통합사회","integrated_science":"통합과학","physics_1":"물리학1","physics_2":"물리학2","chemistry_1":"화학1","chemistry_2":"화학2","life_science_1":"생명과학1","life_science_2":"생명과학2","earth_science_1":"지구과학1","earth_science_2":"지구과학2","society_culture":"사회문화"}

def main():
 global O
 parser=argparse.ArgumentParser();parser.add_argument("--input",type=Path,default=R/"data/mock_expansion/app90_answers_20261206/verified_publish_subset.json");parser.add_argument("--answer-package",type=Path,default=R/"supabase/candidates/app90_answers_20261206");parser.add_argument("--output",type=Path,default=O);parser.add_argument("--policy-file",type=Path,default=D/"verified_key_policy_payload.json");parser.add_argument('--exclude-baseline',type=Path);parser.add_argument('--reviewed-curves',type=Path);parser.add_argument('--external-curves',type=Path);parser.add_argument('--choice-curves',type=Path);parser.add_argument('--registry-snapshot',type=Path,default=R/'data/mock_expansion/three_year_20261206/registry_snapshot.json');parser.add_argument('--absolute-policies',type=Path,default=R/'data/mock_expansion/grade_policy_20261206/policies.json');args=parser.parse_args();O=args.output
 if args.reviewed_curves:
  for item in read(args.reviewed_curves)['rows']:
   assert item['status']=='VISUALLY_VERIFIED' and item['file'] not in REVIEWED
   REVIEWED[item['file']]=item['lower_bounds']
 O.mkdir(parents=True,exist_ok=True)
 src=args.input;papers=read(src)['papers'];keypayload=read(args.answer_package/'payload.json');keys={k['id']:k for k in keypayload['keys']}
 registry={e['id']:e for e in read(args.registry_snapshot)['exams']};absolute=read(args.absolute_policies)['policies'];math=read(R/'data/mock_expansion/three_year_20261206/reviewed_math_cutoffs.json')['rows'];korean=read(D/'verified_legendstudy_curves.json')['rows'];images=read(D/'image_table_audit.json')['tables'];external=read(D/'may_science_external_curves.json')['rows']+(read(args.external_curves)['rows'] if args.external_curves else []);assert len({(c['exam_subject_id'],c['paper_variant'])for c in external})==len(external);policies=[];excluded=[];new_curves=[]
 choice_curves=read(args.choice_curves)['rows'] if args.choice_curves else []
 assert len({(c['exam_subject_id'],c['paper_variant']) for c in choice_curves})==len(choice_curves)
 for p in papers:
  upper=None
  k=keys[p['answer_key_version_id']];e=registry[p['exam_id']];sub=next(s for s in e['subjects'] if s['id']==p['exam_subject_id']);assert (k['exam_subject_id'],k['content_item_id'],k['paper_variant'],k['question_count'],k['max_score'])==(sub['id'],e['id'],p['paper_variant'],p['question_count'],int(p['max_score']));assert sub['subject_id']==p['subject_id']
  scope=dict(exam_id=e['id'],exam_subject_id=sub['id'],subject_id=sub['subject_id'],execution_year=e['year'],exam_date=e['date'],grade_level=e['grade'],curriculum=e.get('curriculum_version'),paper_variant=k['paper_variant'],max_score=k['max_score'])
  aps=[a for a in absolute if a['exam_subject_id']==sub['id'] and a['minimum_scores'] is not None and a['paper_variant']==k['paper_variant']]
  if any(c['exam_subject_id']==sub['id'] and c['paper_variant']==k['paper_variant'] for c in choice_curves):
   c=next(c for c in choice_curves if c['exam_subject_id']==sub['id'] and c['paper_variant']==k['paper_variant']);assert c['status']=='VISUALLY_VERIFIED' and c['exam_id']==e['id'] and c['subject_id']==sub['subject_id'] and c['paper_variant']==k['paper_variant'] and c['max_score']==k['max_score']
   assert hashlib.sha256((Path('/private/tmp/legendstudy-mock-evidence/cutoffs')/c['source']['file']).read_bytes()).hexdigest()==c['source']['sha256']
   tier='C';bounds=c['lower_bounds'];upper=c['upper_bounds'];method=c['method_version'];source=c['source'];new_curves.append(c)
  elif aps:
   assert len(aps)==1;ap=aps[0];assert ap['exam_id']==e['id'] and ap['subject_id']==sub['subject_id'] and ap['max_score']==k['max_score'] and ap['evidence_tier']=='A' and ap['evaluation_method']=='absolute'
   tier='A';bounds=ap['minimum_scores'][:-1];method=ap['method_version'];source=ap['source']|{'assessment_context':{key:v for key,v in ap.items() if key not in ('source','key_ids')}}
  elif any(c['exam_subject_id']==sub['id'] and c['paper_variant']==k['paper_variant'] for c in external):
   c=next(c for c in external if c['exam_subject_id']==sub['id'] and c['paper_variant']==k['paper_variant']);assert c['exam_id']==e['id'] and c['subject_id']==sub['subject_id'] and c['paper_variant']==k['paper_variant'] and c['max_score']==k['max_score']
   tier='C';bounds=c['lower_bounds'];method=c.get('method_version','jongro-exact-exam-raw-20261206');source=c['source']
   if method!='jongro-exact-exam-raw-20261206':
    assert method=='ebsi-exact-irecord-raw-v1' and c['status']=='TWO_PARSERS_COMPLETE_RAW'
    assert source['ebs_exam_id']==p['canonical_identity'].split(':')[0] and c['canonical_identity']==p['canonical_identity'] and source['score_kind']=='raw_estimate'
    assert hashlib.sha256(Path(source['file']).read_bytes()).hexdigest()==source['sha256']
   new_curves.append(c|{'status':'PUBLISHER_EXACT_RAW_TABLE_VERIFIED_CANDIDATE'})
  elif p['subject_label']=='수학':
   m=next(m for m in math if m['exam_id']==e['id']);assert p['paper_variant']=='공통' and p['grade']in(1,2)
   tier='C';bounds=m['minimum_scores'][:-1];method='legendstudy-exact-reviewed-raw-v1';source={'name':m['source_name'],'url':m['image_url'],'sha256':m['source_digest'],'post_url':m['source_url'],'original_publisher':'NOT_ATTRIBUTED_IN_SOURCE_TABLE','score_kind':'raw_estimate','verified_on':m['verified_on']}
  elif p['subject_label']=='국어':
   c=next(c for c in korean if c['exam_subject_id']==sub['id'] and c['paper_variant']==k['paper_variant']);assert c['exam_id']==e['id'] and c['subject_id']==sub['subject_id'] and c['paper_variant']==k['paper_variant']
   tier='C';bounds=c['lower_bounds'];method='legendstudy-exact-reviewed-raw-v1';source=c['source']|{'score_kind':'raw_estimate'}
  else:
   ts=[t for t in images if t['exam_id']==e['id'] and (t['title']==TITLE_BY_CODE.get(sub['code'],p['subject_label']) or (t['file']=='1705_10.png' and sub['code']=='economics') or (e['year']==2026 and e['month']==3 and e['grade']==1 and ((t['file']=='1704_3.png' and p['subject_label']=='통합사회') or (t['file']=='1704_4.png' and p['subject_label']=='통합과학')))) and t['file'] in REVIEWED]
   if len(ts)!=1:excluded.append({'key_id':k['id'],'key_version':k['version'],'question_count':k['question_count'],'scope':scope,'exam_subject_id':sub['id'],'reason':'No fully reviewed exact-exam raw boundaries; official standard score cannot replace raw'});continue
   t=ts[0];bounds=REVIEWED[t['file']];assert hashlib.sha256((Path('/private/tmp/legendstudy-mock-evidence/cutoffs')/t['file']).read_bytes()).hexdigest()==t['sha256'];tier='C';method='legendstudy-exact-reviewed-raw-v1';source={'name':'LegendStudy 동일 시험 원점수 참고','url':t['url'],'sha256':t['sha256'],'post_url':t['post_url'],'file':t['file'],'original_publisher':'NOT_ATTRIBUTED_IN_SOURCE_TABLE','collection_path':'existing post → exact subject image → visually reviewed raw column','score_kind':'raw_estimate','ignored_columns':['표준점수','작년컷','백분위'],'reviewed_on':'2026-12-06'};new_curves.append({'exam_id':e['id'],'exam_subject_id':sub['id'],'subject_label':p['subject_label'],'lower_bounds':bounds,'upper_bounds':bounds,'max_score':k['max_score'],'grade_count':9,'evidence_tier':'C','source':source,'status':'VISUALLY_VERIFIED_CANDIDATE'})
  assert len(bounds)==8 and len(set(bounds))==8 and all(0<=b<=k['max_score']for b in bounds) and bounds==sorted(bounds,reverse=True)
  upper=bounds if upper is None else upper
  assert len(upper)==8 and upper==sorted(upper,reverse=True) and len(set(upper))==8 and all(0<=lo<=hi<=k['max_score'] for lo,hi in zip(bounds,upper))
  policies.append(dict(id=str(uuid.uuid5(uuid.NAMESPACE_URL,'legendstudy-app90-new-key-policy:'+k['id']+':'+tier+':v1')),key_id=k['id'],key_version=k['version'],question_count=k['question_count'],scope=scope,evidence_tier=tier,version=1,grade_count=9,lower_bounds=bounds,upper_bounds=upper,method_version=method,model_version=None,confidence=None,source=source,verified_at='2026-12-06T00:00:00Z'))
 assert len(policies)==len({p['key_id']for p in policies});assert len(policies)+len(excluded)==len(papers)
 if args.exclude_baseline:
  prior=read(args.exclude_baseline)['policies'];assert not {p['key_id']for p in prior}.intersection(p['key_id']for p in policies),'FOLLOWUP_OVERLAPS_BASELINE'
 elif args.policy_file.name!='verified_key_policy_payload.json':
  frozen={p['key_id']:p for p in read(D/'verified_key_policy_payload.json')['policies']}
  assert all(next(p for p in policies if p['key_id']==key)==row for key,row in frozen.items()),'Frozen first46 policy changed'
 payload=dict(schema_version=1,operations='CANDIDATE_ONLY_NOT_PRODUCTION',answer_source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),policies=policies,excluded=excluded)
 if args.policy_file.name.endswith('_final.json'):
  payload['source_batches']=[{'file':str(f.resolve().relative_to(R)),'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'count':len(read(f)['papers']),'key_ids':[p['answer_key_version_id'] for p in read(f)['papers']]}for f in [src.parent/'verified_publish_subset.json',src.parent/'verified_incremental_subset.json']]
  payload['unavailable']=excluded
 write(args.policy_file,payload);write((O/'reviewed_raw_curves.json') if args.exclude_baseline else D/('verified_additional_raw_curves_final.json' if args.policy_file.name.endswith('_final.json') else 'verified_additional_raw_curves.json'),{'rows':new_curves,'count':len(new_curves)})
 rows=[dict(id=p['id'],answer_key_version_id=p['key_id'],version=p['version'],evidence_tier=p['evidence_tier'],grade_count=p['grade_count'],lower_bounds=p['lower_bounds'],upper_bounds=p['upper_bounds'],method_version=p['method_version'],model_version=None,confidence=None,source=p['source'],scope=p['scope'],verified_at=p['verified_at'],status='published',is_current=True)for p in policies]
 setup='create temporary table app90_grade_candidates(data jsonb) on commit drop;\ninsert into app90_grade_candidates values('+q(json.dumps(rows,ensure_ascii=False))+'::jsonb);\n'
 keycheck="do $$ declare p jsonb;k public.answer_key_versions;actual_scope jsonb;begin for p in select value from jsonb_array_elements("+q(json.dumps(policies,ensure_ascii=False))+"::jsonb) loop select * into k from public.answer_key_versions where id=(p->>'key_id')::uuid; if not found or not ((k.status='draft' and not k.is_current) or (k.status='published' and k.is_current)) or k.verification_status<>'READY' then raise exception 'APP90_GRADE_KEY_NOT_READY';end if;if k.exam_subject_id<>(p->'scope'->>'exam_subject_id')::uuid or k.content_item_id<>(p->'scope'->>'exam_id')::uuid or k.paper_variant<>(p->'scope'->>'paper_variant') or k.version<>(p->>'key_version')::int or k.question_count<>(p->>'question_count')::int or k.max_score<>(p->'scope'->>'max_score')::numeric then raise exception 'APP90_GRADE_KEY_CONTEXT_CHANGED';end if;select jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,'paper_variant',k.paper_variant,'max_score',k.max_score) into actual_scope from public.exams e join public.exam_subjects s on s.content_item_id=e.content_item_id where s.id=k.exam_subject_id and e.content_item_id=k.content_item_id;if actual_scope is distinct from p->'scope' then raise exception 'APP90_GRADE_REGISTRY_CONTEXT_CHANGED';end if;end loop;end $$;\n"
 check="do $$ declare x jsonb;actual jsonb;begin for x in select value from app90_grade_candidates,jsonb_array_elements(data) loop select to_jsonb(p) into actual from public.mock_grade_policies p where p.id=(x->>'id')::uuid;if actual is not null and not(select bool_and(actual->key is not distinct from to_jsonb(jsonb_populate_record(null::public.mock_grade_policies,x))->key)from jsonb_object_keys(x)key where key not in('status','is_current'))then raise exception 'APP90_GRADE_POLICY_CONFLICT';end if;end loop;end $$;\n"
 lock="set local lock_timeout='5s';set local statement_timeout='60s';select pg_advisory_xact_lock(20261206,46);\ndo $$begin perform id from public.answer_key_versions where id in("+','.join(q(p['key_id'])+'::uuid'for p in policies)+") order by id for share;end $$;\n"
 columns=list(rows[0]);insert='insert into public.mock_grade_policies('+','.join(columns)+')select '+','.join('r.'+c for c in columns)+' from app90_grade_candidates c cross join lateral jsonb_populate_recordset(null::public.mock_grade_policies,c.data)r where not exists(select 1 from public.mock_grade_policies p where p.id=r.id);\n'
 ids=','.join(q(p['id'])+'::uuid'for p in policies)
 resume="update public.mock_grade_policies set status='published',is_current=true where id in("+ids+") and (status,is_current)is distinct from('published',true);\n"
 (O/'00_preflight.sql').write_text('-- Read only. Apply answer46 and grade schema first. No key or grade changes.\nbegin read only;\n'+keycheck+'commit;\n')
 (O/'01_seed_after_answer_keys.sql').write_text('-- Owner approval required. No feature flag, old policy, cutoff, or student result changes.\nbegin;\n'+lock+setup+keycheck+check+insert+resume+check+'commit;\n')
 (O/'02_validate.sql').write_text('begin;\n'+setup+keycheck+check+"do $$begin if(select count(*)from public.mock_grade_policies where id in("+ids+")and status='published'and is_current)<>"+str(len(policies))+" then raise exception 'APP90_GRADE_POLICY_COUNT';end if;end $$;\ncommit;\n")
 (O/'03_withdraw_preserve.sql').write_text("-- Stop only this candidate set; preserve policy and derivation history.\nbegin;\nset local lock_timeout='5s';set local statement_timeout='60s';\nupdate public.mock_grade_policies set status='withdrawn',is_current=false where id in("+ids+")and(status,is_current)is distinct from('withdrawn',false);\ncommit;\n")
 print('new key policies',len(policies),dict(collections.Counter(p['evidence_tier']for p in policies)),'excluded',len(excluded))
if __name__=='__main__':main()

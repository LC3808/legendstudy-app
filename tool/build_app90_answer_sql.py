"""Owner candidate only. Reuses reviewed IDs and v2/v3 SQL contracts; no network/DB."""
from pathlib import Path
from decimal import Decimal
import json,hashlib,uuid,re,argparse
R=Path(__file__).resolve().parents[1];D=R/'data/mock_expansion/app90_answers_20261206';O=R/'supabase/candidates/app90_answers_20261206'
def q(x):return "'"+str(x).replace("'","''")+"'"
def uid(x):return str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/scoring/three-year-v1/'+x))
def build(input_file=None, output=None, exclude_baseline=None, registry_snapshot=None, unavailable_manifest=None):
 global O
 if output:O=R/output
 raw=(R/input_file if input_file else D/'verified_publish_subset.json').read_bytes();papers=json.loads(raw)['papers'];snapshot=json.loads((Path(registry_snapshot) if registry_snapshot else R/'data/mock_expansion/three_year_20261206/registry_snapshot.json').read_text())['exams'];occ={s['id']:(e,s)for e in snapshot for s in e['subjects']};old={p['exam_subject_id']:p for p in json.loads((R/'data/mock_expansion/three_year_20261206/verified_math_packages.json').read_text())['papers']}
 n=len(papers);assert n>0 and len({p['answer_key_version_id']for p in papers})==n and len({(p['exam_subject_id'],p['paper_variant'])for p in papers})==n
 if exclude_baseline:
  prior=json.loads((R/exclude_baseline).read_text())['papers'];assert not {p['exam_subject_id']for p in prior}.intersection(p['exam_subject_id']for p in papers),'FOLLOWUP_OVERLAPS_BASELINE'
 elif input_file:
  frozen=json.loads((D/'verified_publish_subset.json').read_text())['papers'];by_id={p['answer_key_version_id']:p for p in papers};assert all(by_id.get(p['answer_key_version_id'])==p for p in frozen),'FROZEN_46_MODIFIED'
 targets=[];keys=[];questions=[];scopes=[]
 for p in papers:
  assert p['candidate_status']=='VERIFIED_SOURCE_CANDIDATE'and p['visual_review']['status']=='PASS'and p['final_correction_review'] in ('CURRENT_PUBLISHER_INDEX_CHECKED_NO_RELEVANT_NOTICE','CURRENT_PUBLISHER_CORRECTION_APPLIED','CURRENT_PUBLISHER_FULL_TABLE_VERIFIED')
  if p['final_correction_review']=='CURRENT_PUBLISHER_CORRECTION_APPLIED':
   c=p['official_correction'];assert c['status']=='TWO_READERS_AND_VISUAL_PASS' and c['source_sha256']==p['answer_evidence']['sha256']
   assert c['all_credit_question_numbers']==[x['number']for x in p['questions']if x['all_credit']]
  if p['final_correction_review']=='CURRENT_PUBLISHER_FULL_TABLE_VERIFIED':
   t=p['current_ebs_table'];assert t['status']=='COMPLETE_PUBLIC_TABLE' and t['scope']['registry_ids']==[p['exam_subject_id']]
   assert t['scope']['identity']==p['canonical_identity'] and (t['scope']['year'],t['scope']['month'],t['scope']['grade'])==(p['year'],p['month'],p['grade'])
   assert len(t['questions'])==p['question_count'] and Decimal(t['max_score'])==Decimal(str(p['max_score']))
   assert t['source']['sha256']==p['points_evidence']['sha256']
   assert all(a['number']==b['number'] and a['accepted_answers']==[b['answer']] and not a['all_credit'] and Decimal(a['points'])==Decimal(b['points']) for a,b in zip(p['questions'],t['questions']))
  e,s=occ[p['exam_subject_id']];assert e['id']==p['exam_id']and e['year']==p['year']and e['month']==p['month']and e['grade']==p['grade']and s['subject_id']==p['subject_id']and not s['keys']
  assert p['exam_type']==e['type'] and p['exam_type'] in ('national_mock','evaluation_mock','csat')
  variant=p['paper_variant']
  if variant!='공통':
   labels={'언어와 매체':'국어(언매)','화법과 작문':'국어(화작)','기하':'수학(기하)','미적분':'수학(미적)','확률과 통계':'수학(확통)'}
   choice=p['current_ebs_table']['scope']['subject'];assert choice in labels and variant in (choice+' · 공통',choice+' · 홀수형') and p['grade']==3
   if variant.endswith('홀수형'):assert p['exam_type']=='csat' and '홀수형' in p['answer_evidence']['verified_form']
   if s['label']==choice:
    m=p['current_ebs_table']['scope']['registry_mapping_evidence'];assert m['status']=='EXACT_PLANNED_ELECTIVE_REGISTRY' and m['exam_id']==e['id'] and m['exam_subject_id']==s['id'] and m['choice']==choice and m['original_registry_ids']==[]
   elif s['label']!=labels[choice]:
    area='국어' if choice in ('언어와 매체','화법과 작문') else '수학'
    assert s['label']==area and s['code']==('korean' if area=='국어' else 'math')
    m=p['current_ebs_table']['scope']['registry_mapping_evidence'];assert m['status']=='EXISTING_SHARED_REGISTRY_EXACT_ELECTIVE' and m['original_registry_ids']==[] and m['exam_id']==e['id'] and m['exam_subject_id']==s['id'] and m['choice']==choice
   parts=p['answer_evidence']['tables'];assert len(parts)==2 and all(x['two_readers'] and x['ebs_match'] for x in parts)
   assert sorted(x['number'] for part in parts for x in part['questions'])==list(range(1,p['question_count']+1))

  if p['exam_subject_id']in old:assert p['answer_key_version_id']==old[p['exam_subject_id']]['answer_key_version_id']
  else:assert p['answer_key_version_id']==str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/scoring/app90-answer-20261206/'+p['exam_subject_id']+':'+('common' if variant=='공통' else variant)+':v1'))
  qs=p['questions'];count=p['question_count'];maximum=Decimal(str(p['max_score']));assert len(qs)==count and [x['number']for x in qs]==list(range(1,count+1))and sum(Decimal(str(x['points']))for x in qs)==maximum
  fractional=any(Decimal(str(x['points']))%1 for x in qs);engine='mixed-v3-decimal'if fractional else'mixed-v2'
  for x in qs:
   pts=Decimal(str(x['points']));assert 0<pts<=100 and pts.as_tuple().exponent>=-3 and x['answer_type']in('multiple_choice','numeric')
   assert isinstance(x['all_credit'],bool)and all(isinstance(a,int)and not isinstance(a,bool)and 0<=a<=999 for a in x['accepted_answers'])
   if x['answer_type']=='multiple_choice':assert all(1<=a<=5 for a in x['accepted_answers'])
   questions.append(dict(answer_key_version_id=p['answer_key_version_id'],question_number=x['number'],answer_type=x['answer_type'],points=str(pts),accepted_answers=x['accepted_answers'],all_credit=x['all_credit'],question_id=uid(p['answer_key_version_id']+':q:'+str(x['number']))))
  a=p['answer_evidence'];b=p['points_evidence'];assert re.fullmatch('[a-f0-9]{64}',a['sha256'])and re.fullmatch('[a-f0-9]{64}',b['sha256'])
  # ZIP URL is pinned to ZIP hash; extracted-member PDF hash and page remain in input evidence.
  key=dict(id=p['answer_key_version_id'],exam_subject_id=p['exam_subject_id'],content_item_id=p['exam_id'],paper_variant=variant,version=1,question_count=count,max_score=int(maximum),source_name='공식 시행기관 정답·해설 · APP90 검수',source_url=a['url'],source_digest=a.get('archive_sha256',a['sha256']),points_source_name='공식 문제 및 동일 시험 배점 근거 · APP90 검수',points_source_url=b['url'],points_source_digest=b['sha256'],scoring_version=engine,verification_status='READY');keys.append(key)
  targets.append(dict(exam_subject_id=p['exam_subject_id'],exam_id=p['exam_id'],subject_id=p['subject_id'],year=p['year'],month=p['month'],grade=p['grade'],exam_type=p['exam_type']))
  scopes.append(dict(key_id=key['id'],key_version=1,question_count=count,exam_subject_id=p['exam_subject_id'],exam_id=p['exam_id'],subject_id=p['subject_id'],paper_variant=variant,max_score=int(maximum),scoring_version=engine,year=p['year'],month=p['month'],grade=p['grade']))
 O.mkdir(exist_ok=True);payload=dict(source_sha256=hashlib.sha256(raw).hexdigest(),targets=targets,keys=keys,questions=questions,key_scopes=scopes,grade_cutoffs_created=0,production_applied=False)
 (O/'payload.json').write_text(json.dumps(payload,ensure_ascii=False,indent=2)+'\n')
 relation="jsonb_to_recordset("+q(json.dumps(targets))+"::jsonb)as t(exam_subject_id uuid,exam_id uuid,subject_id uuid,year integer,month integer,grade integer,exam_type text)"
 matches=f"select count(*)from {relation}join exam_subjects s on s.id=t.exam_subject_id and s.content_item_id=t.exam_id and s.subject_id is not distinct from t.subject_id and s.is_active join content_items c on c.id=t.exam_id and c.is_active join exams e on e.content_item_id=t.exam_id and e.year=t.year and e.exam_month=t.month and e.grade_level=t.grade and e.exam_type=t.exam_type"
 sids=','.join(q(p['exam_subject_id'])for p in papers);ids=','.join(q(k['id'])for k in keys)
 guard=f"do $$begin if to_regprocedure('public.scoring_mixed_v3_decimal(jsonb,jsonb,smallint[],text)')is null or(select data_type from information_schema.columns where table_schema='public'and table_name='exam_questions'and column_name='points')is distinct from 'numeric'then raise exception 'APP90_NUMERIC_MIGRATION_REQUIRED';end if;if ({matches})<>{n} then raise exception 'APP90_REGISTRY_CHANGED';end if;if exists(select 1 from answer_key_versions where exam_subject_id in({sids})or id in({ids}))then raise exception 'APP90_SCORING_CONFLICT';end if;end$$;"
 pre=f"-- Read-only. Require{n} exact scopes and no keys. B numeric migration + separate activation required.\nbegin read only;\nselect ({matches})exact_scopes;\nselect id,exam_subject_id,status,is_current from answer_key_versions where exam_subject_id in({sids})or id in({ids});\nselect to_regprocedure('public.scoring_mixed_v3_decimal(jsonb,jsonb,smallint[],text)')numeric_engine;\nselect count(*)existing_attempts from mock_exam_attempts;\ncommit;\n"
 statements=['-- Owner candidate. Source review2026-12-06; confirm no later correction before application. No invented grade cutoffs.','begin;',"set local lock_timeout='5s';set local statement_timeout='60s';",'lock table public.content_items,public.exams,public.exam_subjects in share mode;','lock table public.answer_key_versions,public.exam_questions in share row exclusive mode;',guard]
 for k in keys:
  cols=','.join(k)+',fetched_at';vals=','.join(str(v)if isinstance(v,int)else q(v)for v in k.values())+',now()';statements.append('insert into public.answer_key_versions('+cols+')values('+vals+');')
 for x in questions:
  statements.append('insert into public.exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id)values('+','.join([q(x['answer_key_version_id']),str(x['question_number']),q(x['answer_type']),x['points'],'array'+str(x['accepted_answers'])+'::smallint[]','true'if x['all_credit']else'false',q(x['question_id'])])+');')
 statements+= ['commit;']
 # Postflight compares every semantic key and question field to exact reviewed payload.
 keycols=list(keys[0]);keydefs=','.join(c+' '+('integer'if isinstance(keys[0][c],int)else'uuid'if c in('id','exam_subject_id','content_item_id')else'text')for c in keycols)
 qdefs='answer_key_version_id uuid,question_number integer,answer_type text,points numeric,accepted_answers smallint[],all_credit boolean,question_id uuid';qcols=list(questions[0]);km=' and '.join('k.'+c+' is not distinct from t.'+c for c in keycols);qm=' and '.join('k.'+c+' is not distinct from t.'+c for c in qcols)
 kcheck=f"select count(*)from jsonb_to_recordset({q(json.dumps(keys))}::jsonb)as t({keydefs})join public.answer_key_versions k on {km} and k.status='published'and k.is_current and k.verified_at is not null"
 qcheck=f"select count(*)from jsonb_to_recordset({q(json.dumps(questions))}::jsonb)as t({qdefs})join public.exam_questions k on {qm}"
 post=f"begin read only;do $$begin if({kcheck})<>{n} then raise exception 'APP90_KEY_POSTFLIGHT';end if;if({qcheck})<>{len(questions)} then raise exception 'APP90_QUESTION_POSTFLIGHT';end if;end$$;select count(*)ready_keys from public.mock_exam_scoring_availability_v3 where answer_key_version_id in({ids})and availability='scoring_available';commit;\n"
 draft=post.replace("k.status='published'and k.is_current and k.verified_at is not null", "k.status='draft'and not k.is_current").replace('ready_keys','visible_keys_expected_zero')
 policy_scope="jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,'paper_variant',k.paper_variant,'max_score',k.max_score)"
 policy_guard=f"do $$begin if(select count(distinct k.id)from public.answer_key_versions k join public.exam_subjects s on s.id=k.exam_subject_id join public.exams e on e.content_item_id=k.content_item_id join public.mock_grade_policies p on p.answer_key_version_id=k.id and p.status='published'and p.is_current and p.scope={policy_scope} where k.id in({ids}))<>{n} then raise exception 'APP90_GRADE_POLICIES_REQUIRED';end if;end$$;"
 if unavailable_manifest:
  manifest=json.loads((R/unavailable_manifest).read_text());unavailable={x['key_id']:x for x in manifest['rows']}
  assert manifest['status']=='EXPLICIT_E_RAW_SCORE_ONLY' and len(unavailable)==len(manifest['rows']) and set(unavailable)=={k['id']for k in keys}
  assert all(x['raw_table_evidence']['raw_table_status']=='BLOCKED' for x in unavailable.values())
  assert all(unavailable[p['answer_key_version_id']]['canonical_identity']==p['canonical_identity'] and unavailable[p['answer_key_version_id']]['evidence_tier']=='E' and unavailable[p['answer_key_version_id']]['grade_status']=='unavailable' and unavailable[p['answer_key_version_id']]['reason'] and unavailable[p['answer_key_version_id']]['resolution'] for p in papers)
  # This exact manifest permits raw-score publication, never an invented grade policy.
  policy_guard=f"do $$begin if exists(select 1 from public.mock_grade_policies where answer_key_version_id in({ids}))then raise exception 'APP90_UNAVAILABLE_POLICY_CONFLICT';end if;end$$;"
  (O/'unavailable_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
 publish=f"-- Separate Owner publication approval. D{n} policies must be installed first. No flags automatically enabled.\n"+post.replace('begin read only;', "begin;set local lock_timeout='5s';set local statement_timeout='60s';lock table public.content_items,public.exams,public.exam_subjects in share mode;lock table public.answer_key_versions,public.exam_questions,public.mock_grade_policies in share row exclusive mode;"+f"do $$begin if({matches})<>{n} then raise exception 'APP90_REGISTRY_CHANGED';end if;end$$;"+policy_guard+"do $$begin if not exists(select 1 from public.mock_grade_feature_control where singleton and policy_enabled and decimal_enabled)then raise exception 'APP90_GRADE_FEATURE_ACTIVATION_REQUIRED';end if;end$$;"+f"update public.answer_key_versions set status='published',is_current=true,verified_at=coalesce(verified_at,now())where id in({ids});")
 stop=f"-- Non-destructive withdrawal. Retain question IDs, source evidence, historical attempts and snapshots.\nbegin;set local lock_timeout='5s';lock table public.answer_key_versions in share row exclusive mode;update public.answer_key_versions set is_current=false,status='withdrawn'where id in({ids});commit;select count(*)visible_candidate_keys from public.mock_exam_scoring_availability_v3 where answer_key_version_id in({ids})and availability='scoring_available';\n"
 for name,body in [('00_preflight.sql',pre),('01_seed_draft.sql','\n'.join(statements)+'\n'),('02_verify_draft.sql',draft),('03_publish_after_grade_approval.sql',publish),('04_postflight.sql',post),('05_withdraw_preserve.sql',stop)]: (O/name).write_text(body)
 (O/'package.json').write_text(json.dumps(dict(status='CANDIDATE_NOT_DEPLOYED',papers=len(keys),questions=len(questions),integer_keys=sum(k['scoring_version']=='mixed-v2'for k in keys),decimal_keys=sum(k['scoring_version']=='mixed-v3-decimal'for k in keys),existing_math_key_ids_preserved=sum(p['exam_subject_id']in old for p in papers),existing_ready_replaced=0,grade_cutoffs_created=0,dependency=f'A then B01/B02; draft keys; D{n} policies; separate B feature activation; C publication approval. No automatic global switch.',input_sha256=payload['source_sha256'],source_review_limit='Official current files and checked issuer index as of2026-12-06; no claim about future corrections',sequence=['00_preflight.sql','01_seed_draft.sql','02_verify_draft.sql',f'D{n}_GRADE_POLICY_SEED','03_publish_after_grade_approval.sql','04_postflight.sql'],rollback='05_withdraw_preserve.sql',rollback_history_preserved=True,files_sha256={p.name:hashlib.sha256(p.read_bytes()).hexdigest()for p in O.glob('*.sql')}),ensure_ascii=False,indent=2)+'\n')
 if unavailable_manifest:
  meta=json.loads((O/'package.json').read_text());meta.update(grade_policy_mode='EXPLICIT_E_RAW_SCORE_ONLY',dependency='Existing A/B; exact source manifest; raw score only; no new grade policies',sequence=['00_preflight.sql','01_seed_draft.sql','02_verify_draft.sql','03_publish_after_grade_approval.sql','04_postflight.sql']);(O/'package.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
  p=O/'03_publish_after_grade_approval.sql';p.write_text(p.read_text().replace(f'D{n} policies must be installed first.','Exact E manifest: raw score available, grade unavailable. No grade policy is installed.'))
  meta['files_sha256']={p.name:hashlib.sha256(p.read_bytes()).hexdigest()for p in O.glob('*.sql')};(O/'package.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
 (O/'policy_publication_guard.txt').write_text(policy_guard+'\n')
 print('Prepared',len(keys),'keys',len(questions),'questions')
if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('--input');parser.add_argument('--output');parser.add_argument('--exclude-baseline',help='Independent follow-up must be disjoint from this preserved published batch');parser.add_argument('--registry-snapshot');parser.add_argument('--unavailable-manifest');args=parser.parse_args();build(args.input,args.output,args.exclude_baseline,args.registry_snapshot,args.unavailable_manifest)

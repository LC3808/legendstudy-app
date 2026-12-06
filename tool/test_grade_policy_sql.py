"""Extends the existing disposable scoring fixture; never reaches a remote DB."""
import json,os,hashlib,concurrent.futures
from pathlib import Path
from decimal import Decimal
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/grade_policy_20261206'
def extend(sql,own,uid,quote,lit,ok,a,b,kid,sid,cid,subj):
 sql((O/'01_grade_policy.sql').read_text());sql('update mock_grade_feature_control set policy_enabled=true;');ok('grade-policy install without retroactive writes',sql('select count(*) from mock_grade_derivations;')=='0')
 def policy(key,tier,bounds,version=101,grade_count=9,upper=None,model='synthetic-model-v1'):
  pid=uid(f'policy:{key}:{tier}:{version}')
  scope=json.loads(sql(f"select jsonb_build_object('exam_id',e.content_item_id,'exam_subject_id',s.id,'subject_id',s.subject_id,'execution_year',e.year,'exam_date',e.exam_date,'grade_level',e.grade_level,'curriculum',e.curriculum_version,'paper_variant',k.paper_variant,'max_score',k.max_score) from answer_key_versions k join exams e on e.content_item_id=k.content_item_id join exam_subjects s on s.id=k.exam_subject_id where k.id='{key}';"))
  source={'url':'https://example.invalid/verified-policy-fixture','sha256':'4'*64,'name':'Synthetic isolated contract evidence','backtest_passed':True}
  sql(f"insert into mock_grade_policies(id,answer_key_version_id,version,evidence_tier,grade_count,lower_bounds,upper_bounds,method_version,model_version,confidence,source,scope,verified_at,status,is_current) values('{pid}','{key}',{version},'{tier}',{grade_count},array{bounds}::numeric[],array{upper or bounds}::numeric[],'synthetic-policy-v1',{quote(model) if tier=='D' else 'null'},'{json.dumps({'level':'synthetic-test'})}'::jsonb,{lit(source)},{lit(scope)},now(),'published',true);")
  return pid
 target=uid('resumed');sql(f"alter table mock_exam_result_snapshots disable trigger mock_result_snapshot_immutable;update mock_exam_result_snapshots set grade_kind='unavailable',grade_best=null,grade_worst=null,grade_basis='{{}}',cutoff_revision=null where attempt_id='{target}';alter table mock_exam_result_snapshots enable trigger mock_result_snapshot_immutable;");snapshot_before=sql(f"select to_jsonb(r) from mock_exam_result_snapshots r where attempt_id='{target}';")
 initial_attempt=sql(f"select to_jsonb(a) from mock_exam_attempts a where id='{target}';")
 ids={}
 for tier in ['D','C','B','A']:
  ids[tier]=policy(kid,tier,[90,80,70,60,50,40,30,20]);sql(f"select public.recalculate_mock_grade('{target}');")
  row=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{target}');")))[0]
  ok('priority '+tier,row['grade_basis']['evidence_tier']==tier and row['grade_basis']['method']=={'A':'official_absolute','B':'official_raw','C':'external_estimate','D':'internal_estimate'}[tier])
 ok('append-only four derivations',sql(f"select count(*) from mock_grade_derivations where attempt_id='{target}';")=='4')
 sql(f"select public.recalculate_mock_grade('{target}');");ok('same policy recalculation idempotent',sql(f"select count(*) from mock_grade_derivations where attempt_id='{target}';")=='4')
 sql(f"update mock_grade_policies set is_current=false,status='withdrawn' where id='{ids['A']}';select public.recalculate_mock_grade('{target}');")
 ok('withdrawal appends fallback history',sql(f"select evidence_tier from mock_grade_derivations where attempt_id='{target}' order by revision desc limit 1;")=='B' and sql(f"select count(*) from mock_grade_derivations where attempt_id='{target}';")=='5')
 ok('grade recalculation preserves raw attempt and initial snapshot',initial_attempt==sql(f"select to_jsonb(a) from mock_exam_attempts a where id='{target}';") and snapshot_before==sql(f"select to_jsonb(r) from mock_exam_result_snapshots r where attempt_id='{target}';"))
 sql('update mock_grade_derivations set grade_best=9;','GRADE_DERIVATION_IMMUTABLE');sql('update mock_grade_policies set lower_bounds=array[1]::numeric[];','GRADE_POLICY_IMMUTABLE');ok('published policies and derivations immutable')
 sql(own(f"select public.recalculate_mock_grade('{target}');"),'permission denied');sql('set role anon;select * from mock_grade_policies;','permission denied');ok('policy execution private')
 ok('latest result remains user isolated',sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{target}');",b))=='[]')
 # Seed a hypothetical preexisting report grade in the isolated fixture; no runtime writer is added.
 sql(f"alter table mock_exam_result_snapshots disable trigger mock_result_snapshot_immutable;update mock_exam_result_snapshots set actual_grade=3 where attempt_id='{target}';alter table mock_exam_result_snapshots enable trigger mock_result_snapshot_immutable;")
 sql(f"select public.recalculate_mock_grade('{target}');");ok('actual report grade preserved',json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{target}');")))[0]['actual_grade']==3)
 # Repeated concurrent recalculations cannot create duplicate history revisions.
 concurrent_before=sql(f"select count(*) from mock_grade_derivations where attempt_id='{target}';")
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(lambda _:sql(f"select public.recalculate_mock_grade('{target}');"),range(4)))
 ok('concurrent recalculation idempotent',concurrent_before==sql(f"select count(*) from mock_grade_derivations where attempt_id='{target}';"))
 for tier in ['B','C']:
  sql(f"update mock_grade_policies set is_current=false where id='{ids[tier]}';")
 row=json.loads(sql(f"select public.preview_mock_grade('{uid('boundary')}');"));ok('external snapshot outranks internal model',row['evidence_tier']=='C')
 legacy=uid('boundary');saved=json.loads(sql(f"select to_jsonb(s) from mock_exam_result_snapshots s where attempt_id='{legacy}';"))
 sql(f"alter table mock_exam_result_snapshots disable trigger mock_result_snapshot_immutable;update mock_exam_result_snapshots set grade_kind='confirmed',grade_best=2,grade_worst=2,grade_basis='{{\"assessment_method\":\"relative\"}}' where attempt_id='{legacy}';")
 ok('confirmed relative raw source classified B',json.loads(sql(f"select public.preview_mock_grade('{legacy}');"))['evidence_tier']=='B')
 sql(f"update mock_exam_result_snapshots set grade_kind='{saved['grade_kind']}',grade_best={saved['grade_best']},grade_worst={saved['grade_worst']},grade_basis={lit(saved['grade_basis'])} where attempt_id='{legacy}';alter table mock_exam_result_snapshots enable trigger mock_result_snapshot_immutable;")
 def key_for(code):return sql(f"select k.id from answer_key_versions k join exam_subjects e on e.id=k.exam_subject_id join subjects s on s.id=e.subject_id where s.code='{code}' and k.status='published' and k.is_current order by k.id limit 1;")
 def submit_target(key,target,tag):
  q=json.loads(sql(f"select public.scoring_key_questions('{key}');"));subsets={Decimal(0):set()}
  for i,x in enumerate(q):
   for total,selected in list(subsets.items()):subsets.setdefault(total+Decimal(str(x['points'])),selected|{i})
  assert Decimal(str(target)) in subsets,(key,target)
  chosen=subsets[Decimal(str(target))];answers=[dict(question_number=i+1,choice=x['accepted_answers'][0] if i in chosen else None) for i,x in enumerate(q)]
  aid=uid(tag);engine=sql(f"select scoring_version from answer_key_versions where id='{key}';")
  detail=json.loads(sql(own(f"select public.submit_mock_attempt('{aid}',null,'{key}',null,'{engine}',{lit(answers)});")))
  row=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{aid}');")))[0];return row,detail
 for code,bands,example in [('english',[90,80,70,60,50,40,30,20],87),('korean_history',[40,35,30,25,20,15,10,5],38)]:
  key=key_for(code);assert key;policy(key,'A',bands)
  for i,cut in enumerate(bands,1):
   for score,expected in [(cut,i),(cut-1,i+1)]:
    row,detail=submit_target(key,score,code+str(score));ok(code+' absolute boundary '+str(score),row['grade_best']==expected and row['grade_kind']=='confirmed' and row['actual_grade'] is None and detail['grade'] is None)
  row,_=submit_target(key,example,code+'example');ok(code+' owner example',row['grade_best']==2)
 # Non-nine-band policy stays a five-band policy; no 9-grade coercion.
 five=uid('five-policy-key');sql(f"insert into answer_key_versions select (jsonb_populate_record(null::answer_key_versions,to_jsonb(k)||jsonb_build_object('id','{five}','paper_variant','five-fixture','status','draft','published_at',null,'content_digest',null,'is_current',false))).* from answer_key_versions k where id='{kid}';")
 policy(five,'A',[80,60,40,20],grade_count=5);ok('five-grade policy preserved',sql(f"select grade_count from mock_grade_policies where answer_key_version_id='{five}';")=='5')

 # Decimal patch preserves all existing integer JSON snapshots and v1/v2 function outputs.
 before=sql("select md5(string_agg(to_jsonb(a)::text,'|' order by id)) from mock_exam_attempts a;")
 answers_before=sql("select md5(string_agg(to_jsonb(a)::text,'|' order by attempt_id,question_number)) from mock_exam_answers a;")
 v2=sql("select public.scoring_mixed_v2('[{\"question_number\":1,\"question_id\":\"v2\",\"answer_type\":\"numeric\",\"accepted_answers\":[0],\"all_credit\":false,\"points\":2}]','[0]',null,'unavailable');")
 sql((O/'02_decimal_scoring.sql').read_text());sql('update mock_grade_feature_control set decimal_enabled=true;');ok('decimal schema preserves existing JSON data',before==sql("select md5(string_agg(to_jsonb(a)::text,'|' order by id)) from mock_exam_attempts a;") and answers_before==sql("select md5(string_agg(to_jsonb(a)::text,'|' order by attempt_id,question_number)) from mock_exam_answers a;"))
 ok('v2 pure engine unchanged',v2==sql("select public.scoring_mixed_v2('[{\"question_number\":1,\"question_id\":\"v2\",\"answer_type\":\"numeric\",\"accepted_answers\":[0],\"all_credit\":false,\"points\":2}]','[0]',null,'unavailable');"))
 q=[dict(question_number=i+1,question_id='decimal-'+str(i),answer_type='multiple_choice',accepted_answers=[1],all_credit=False,points=p) for i,p in enumerate([1.5,2,2.5])]
 for choices,want in [([1,1,1],6),([1,None,1],4),([1,1,None],3.5),([None,None,None],0)]:
  actual=json.loads(sql(f"select public.scoring_mixed_v3_decimal({lit(q)},{lit(choices)},null,'unavailable');"));ok('decimal exact '+str(choices),Decimal(str(actual['raw_score']))==Decimal(str(want)))
 bad=[dict(q[0],points=1.0001)];sql(f"select public.scoring_mixed_v3_decimal({lit(bad)},'[1]',null,'unavailable');",'INVALID_DECIMAL_POINTS');ok('precision beyond 3 rejected')
 dec=uid('decimal-real-key');sql(f"insert into answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,fetched_at,scoring_version,verification_status) values('{dec}','{sid}','{cid}','decimal-fixture',1,3,6,'Isolated','https://example.invalid/decimal',repeat('9',64),now(),'mixed-v3-decimal','READY');")
 for i,pts in enumerate(['1.5','2','2.5'],1):sql(f"insert into exam_questions(answer_key_version_id,question_number,answer_type,points,accepted_answers,all_credit,question_id) values('{dec}',{i},'multiple_choice',{pts},array[1]::smallint[],false,gen_random_uuid());")
 sql(f"update answer_key_versions set status='published',is_current=true,verified_at=now() where id='{dec}';")
 ok('legacy availability hides v3',sql(f"set role anon;select count(*) from mock_exam_scoring_availability where answer_key_version_id='{dec}';")=='0')
 ok('opt-in availability exposes v3',sql(f"set role anon;select count(*) from mock_exam_scoring_availability_v3 where answer_key_version_id='{dec}';")=='1')
 policy(dec,'C',[5,4,3,2,1,0.5,0.2,0.1]);row,detail=submit_target(dec,3.5,'decimal-submit')
 ok('decimal submit snapshot and detail',Decimal(str(detail['raw_score']))==Decimal('3.5') and Decimal(str(row['raw_score']))==Decimal('3.5') and row['grade_best']==3)
 ok('decimal awarded points',sql(f"select sum(awarded_points) from mock_exam_answers where attempt_id='{row['attempt_id']}';")=='3.5')
 policy(dec,'A',[5,4,3.5,3,2.5,2,1.5,1]);sql(f"select public.recalculate_mock_grade('{row['attempt_id']}');");latest=json.loads(sql(own(f"select public.list_own_mock_results(p_attempt_id=>'{row['attempt_id']}');")))[0];ok('decimal policy boundary exact',latest['grade_best']==3 and latest['grade_basis']['method']=='official_absolute')
 # Real official extracted fractional weights: all/wrong/partial exact arithmetic.
 for paper in json.loads((R/'data/mock_expansion/grade_policy_20261206/fractional_packages.json').read_text())['papers']:
  questions=[dict(question_number=x['number'],question_id=str(x['number']),answer_type=x['answer_type'],accepted_answers=x['accepted_answers'],all_credit=x['all_credit'],points=float(x['points'])) for x in paper['questions']]
  for mode in ['all','wrong','partial']:
   choices=[x['accepted_answers'][0] if mode=='all' or(mode=='partial' and i%2==0) else None for i,x in enumerate(questions)]
   expected=sum((Decimal(str(x['points'])) for i,x in enumerate(questions) if choices[i] is not None),Decimal(0))
   result=json.loads(sql(f"select public.scoring_mixed_v3_decimal({lit(questions)},{lit(choices)},null,'unavailable');"))
   ok('official fractional '+paper['exam_subject_id']+' '+mode,Decimal(str(result['raw_score']))==expected and result['max_score']==50)
 # Candidate policies reproduce the same payload used by Flutter without recalculating old attempts.
 sql("update mock_grade_policies set is_current=false where source->>'url' like 'https://example.invalid/%' and answer_key_version_id in(select id from answer_key_versions where source_url not like 'https://example.invalid/%');");sql((O/'03_policy_seed.sql').read_text());ok('shared policy payload installed',sql("select count(*) from mock_grade_policies where evidence_tier='D' and method_version like 'legendstudy-%';")=='3')
 before=sql('select count(*) from mock_grade_derivations;')
 sql((O/'05_disable.sql').read_text())
 sql(f"select public.recalculate_mock_grade('{row['attempt_id']}');");ok('rollback preserves derivations',before==sql('select count(*) from mock_grade_derivations;'))
 erranswers=[dict(question_number=i+1,choice=1) for i in range(3)]
 sql(own(f"select public.submit_mock_attempt('{uid('disabled-decimal')}',null,'{dec}',null,'mixed-v3-decimal',{lit(erranswers)});"),'DECIMAL_SCORING_DISABLED');ok('rollback blocks only new decimal submission')
 preserved=json.loads(sql(own(f"select public.fetch_own_mock_attempt('{row['attempt_id']}');")));ok('rollback preserves decimal detail',preserved['raw_score']==3.5)
 sql((O/'06_enable_after_approval.sql').read_text())
 sql(f"select public.recalculate_mock_grade('{row['attempt_id']}');");ok('resume reuses history idempotently',before==sql('select count(*) from mock_grade_derivations;'))
 ok('policy transition history',int(sql('select count(*) from mock_grade_policy_events;'))>len(ids))
 sql('delete from mock_grade_policy_events;','GRADE_DERIVATION_IMMUTABLE');ok('policy event history immutable')
 # Pure projection boundary parity. Isolated snapshot override only; no source attempt UPDATE.
 parity=[];original=json.loads(sql(f"select to_jsonb(s) from mock_exam_result_snapshots s where attempt_id='{target}';"))
 sql('alter table mock_exam_result_snapshots disable trigger mock_result_snapshot_immutable;')
 payload=json.loads((O/'policy_payload.json').read_text())
 for p in payload['policies']:
  samples={Decimal(0),Decimal(str(p['scope']['max_score']))}
  for threshold in p['lower_bounds']+p['upper_bounds']:
   for delta in [Decimal('-.001'),Decimal(0),Decimal('.001')]:
    score=Decimal(str(threshold))+delta
    if 0<=score<=p['scope']['max_score']:samples.add(score)
  statements=[]
  for score in sorted(samples):
   statements.append(f"update mock_exam_result_snapshots set answer_key_version_id='{p['key_id']}',raw_score={score},max_score={p['scope']['max_score']},grade_kind='unavailable',grade_best=null,grade_worst=null,grade_basis='{{}}' where attempt_id='{target}';select public.preview_mock_grade('{target}');")
  outputs=sql(''.join(statements)).splitlines()
  assert len(outputs)==len(samples),(len(outputs),len(samples))
  for score,result in zip(sorted(samples),outputs):
   result=json.loads(result);expected_tier=min(x['evidence_tier'] for x in payload['policies'] if x['key_id']==p['key_id']);assert result['evidence_tier']==expected_tier
   parity.append({'key_id':p['key_id'],'score':str(score),'key_version':p['key_version'],'question_count':p['question_count'],'scope':p['scope'],'expected':{k:result[k] for k in ['evidence_tier','grade_kind','grade_best','grade_worst','grade_count']}})
 sql(f"update mock_exam_result_snapshots set answer_key_version_id='{original['answer_key_version_id']}',raw_score={original['raw_score']},max_score={original['max_score']},grade_kind='{original['grade_kind']}',grade_best={original['grade_best'] or 'null'},grade_worst={original['grade_worst'] or 'null'},grade_basis={lit(original['grade_basis'])} where attempt_id='{target}';alter table mock_exam_result_snapshots enable trigger mock_result_snapshot_immutable;")
 (O/'flutter_parity_fixture.json').write_text(json.dumps({'environment':'isolated pure projection boundary fixtures; not submitted student scores','source_payload_sha256':hashlib.sha256((O/'policy_payload.json').read_bytes()).hexdigest(),'cases':parity},ensure_ascii=False,indent=2)+'\n');ok('DB Flutter parity boundaries '+str(len(parity)))
 (O/'decimal_flutter_fixture.json').write_text(json.dumps(dict(summary=latest,detail=detail,environment='isolated synthetic fixture; NOT production'),ensure_ascii=False,indent=2))

if __name__=='__main__':
 os.environ['MOCK_GRADE_POLICY_TEST']='1'
 from test_mock_result_sql import main
 main()

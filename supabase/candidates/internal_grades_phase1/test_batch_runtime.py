"""Synthetic batch/draft contract regression against the disposable localhost fixture."""
import concurrent.futures
import json
import subprocess
import uuid

BASE=['psql','-X','-h','127.0.0.1','-p','55479','-d','postgres','-v','ON_ERROR_STOP=1','-At']
U='00000000-0000-0000-0000-000000000001';V='00000000-0000-0000-0000-000000000002'
checks=[]
def uid(): return str(uuid.uuid4())
def admin(q):
 p=subprocess.run(BASE+['-c',q],capture_output=True,text=True,check=True)
 return p.stdout.strip().splitlines()[-1] if p.stdout.strip() else ''
def sql(q,user=U,error=None,allowed=True):
 p=subprocess.run(BASE,input=f"set role authenticated;set test.uid='{user}';set test.allowed='{str(allowed).lower()}';"+q+';',capture_output=True,text=True)
 if error:
  assert p.returncode and error in p.stderr,(error,p.stderr)
  return None
 assert not p.returncode,p.stderr
 return p.stdout.strip().splitlines()[-1] if p.stdout.strip() else ''
def check(name,condition=True):
 assert condition,name
 checks.append(name)
def j(value): return "'"+json.dumps(value,ensure_ascii=False).replace("'","''")+"'::jsonb"
def batch(items,request=None,**kw):
 r=sql(f"select public.internal_grade_save_batch('{request or uid()}',{j(items)})",**kw)
 return json.loads(r) if r else None
def draft(payload,expected=0,request=None,**kw):
 r=sql(f"select public.internal_grade_draft_save('{request or uid()}',{expected},{j(payload)})",**kw)
 return json.loads(r) if r else None
def remove_draft(expected,request=None,**kw):
 r=sql(f"select public.internal_grade_draft_remove('{request or uid()}',{expected})",**kw)
 return json.loads(r) if r else None
def get_draft(**kw): return json.loads(sql('select public.internal_grade_draft_get()',**kw))
c=dict(entry_year=2025,academic_year=2026,grade=2,semester=1,school_office='SYNTHETIC',school_code='SYNTHETIC_A',curriculum='2022')
v=dict(subject_name='합성 과목',subject_group='수학',scheme='rank5',credits=3,rank_grade=2)
def item(**changes): return dict(id=uid(),expected_revision=0,context=c.copy(),values=v.copy(),**changes)
def snapshot_count(): return int(sql('select count(*) from public.internal_grade_revisions'))
admin(f"insert into auth.users values('{U}') on conflict do nothing")
items=[item(),item()];request=uid()
first=batch(items,request)
check('batch_create_input_order',[r['id'] for r in first]==[r['id'] for r in items])
check('batch_exact_retry',batch(items,request)==first)
modified=[dict(items[0],values={**v,'rank_grade':3}),items[1]]
batch(modified,request,error='REQUEST_REUSED');check('batch_request_payload_binding')
# CAS fails after the first item would have inserted: all data and child receipts roll back.
new=item();bad=dict(items[1],expected_revision=0)
before=snapshot_count();receipt_before=sql('select count(*) from public.internal_grade_requests')
batch([new,bad],error='REVISION_CONFLICT')
check('batch_late_conflict_atomic',snapshot_count()==before and sql('select count(*) from public.internal_grade_requests')==receipt_before)
check('batch_failed_new_id_absent',sql(f"select count(*) from public.internal_grade_records where id='{new['id']}'")=='0')
for name,payload,error in [
 ('empty',[],'BATCH_SIZE'),('too_many',[item() for _ in range(101)],'BATCH_SIZE'),
 ('nonarray',{},'BATCH_ITEMS'),('null',None,'BATCH_ITEMS'),
 ('duplicate',[items[0],items[0]],'BATCH_DUPLICATE_ID'),
 ('duplicate_case',[items[0],dict(items[0],id=items[0]['id'].upper())],'BATCH_DUPLICATE_ID'),
 ('missing_fields',[{'id':uid()}],'BATCH_ITEM'),
 ('unknown_field',[dict(item(),owner=V)],'BATCH_ITEM'),
 ('boolean_expected',[dict(item(),expected_revision=True)],'BATCH_ITEM'),
 ('negative_expected',[dict(item(),expected_revision=-1)],'BATCH_ITEM'),
 ('fraction_expected',[dict(item(),expected_revision=0.5)],'BATCH_ITEM'),
 ('bad_id',[dict(item(),id='bad')],'BATCH_ITEM'),
 ('boolean_id',[dict(item(),id=True)],'BATCH_ITEM'),
 ('invalid_second',[item(),dict(item(),values={**v,'rank_grade':6})],'GRADE_RANGE'),
 ('bytes',[dict(item(),values={**v,'subject_name':'합'*400000})],'INPUT_TOO_LARGE'),
]:
 batch(payload,error=error);check('batch_'+name+'_rejected')
foreign=batch([item()],user=V)[0]
batch([item(),dict(id=foreign['id'],expected_revision=1,context=c,values=v)],error='NOT_FOUND');check('batch_foreign_atomic')
batch([item()],allowed=False,error='AUTH_REQUIRED');check('batch_pending_denied')
# Historical replay holds exact input revisions despite later correction.
correction=[dict(x,expected_revision=1,values={**v,'rank_grade':3}) for x in items]
batch(correction);check('batch_historical_retry',batch(items,request)==first)
# Concurrent CAS on the same pair commits both rows once or none.
race_items=[dict(x,expected_revision=2) for x in items]
def race(_):
 try: return batch(race_items)
 except AssertionError: return None
with concurrent.futures.ThreadPoolExecutor(2) as pool: outcomes=list(pool.map(race,range(2)))
check('batch_concurrent_CAS_single_winner',sum(x is not None for x in outcomes)==1)
check('batch_concurrent_pair_same_revision',sql(f"select string_agg(revision::text,',' order by id) from public.internal_grade_records where id in ('{items[0]['id']}','{items[1]['id']}')")=='3,3')
retry_items=[item(),item()];retry_request=uid()
with concurrent.futures.ThreadPoolExecutor(2) as pool: replies=list(pool.map(lambda _:batch(retry_items,retry_request),range(2)))
check('batch_concurrent_identical_request',replies[0]==replies[1])
# Legacy mutation and batch/draft share request UUID collision boundaries.
sql(f"select public.internal_grade_save('{uid()}',0,'{request}',{j(c)},{j(v)})",error='REQUEST_REUSED');check('batch_namespace_blocks_single')
legacy_request=uid();legacy_id=uid()
sql(f"select public.internal_grade_save('{legacy_id}',0,'{legacy_request}',{j(c)},{j(v)})")
batch([item()],legacy_request,error='REQUEST_REUSED');check('single_namespace_blocks_batch')
sql(f"select public.internal_grade_remove('{items[0]['id']}',3,'{uid()}')")
batch(items,request,error='RECORD_DELETED');check('batch_deleted_member_retry_no_resurrection')
check('batch_deleted_member_stays_erased',sql(f"select count(*) from public.internal_grade_revisions where id='{items[0]['id']}'")=='0')
# Drafts preserve partial typed input only and never appear in grade projections.
empty=get_draft();check('draft_absent_contract',empty==dict(revision=0,payload=None,updated_at=None))
payload=dict(version=1,context={},rows=[dict(id=uid(),expected_revision=0,values={'subject_name':'','credits':None})])
dreq=uid();count=snapshot_count();saved=draft(payload,request=dreq)
check('draft_partial_roundtrip',saved['revision']==1 and saved['payload']==payload and saved['updated_at'])
check('draft_get_current',get_draft()==saved)
check('draft_not_confirmed_grade',snapshot_count()==count)
check('draft_retry_exact',draft(payload,request=dreq)==saved)
draft(dict(payload,context=c),request=dreq,error='REQUEST_REUSED');check('draft_payload_binding')
draft(payload,expected=0,error='REVISION_CONFLICT');check('draft_stale_CAS')
check('draft_other_owner_empty',get_draft(user=V)['payload'] is None)
check('draft_pending_read_empty',get_draft(allowed=False)['payload'] is None)
draft(payload,expected=1,allowed=False,error='AUTH_REQUIRED');check('draft_pending_write_denied')
remove_draft(1,allowed=False,error='AUTH_REQUIRED');check('draft_pending_delete_denied')
for name,p,error in [
 ('raw_photo',dict(payload,source_photo='base64'),'DRAFT_PAYLOAD'),
 ('name',dict(payload,name='SYNTHETIC PERSON'),'DRAFT_PAYLOAD'),
 ('email',dict(payload,context={'email':'synthetic@example.invalid'}),'DRAFT_PAYLOAD'),
 ('raw_ocr',dict(payload,rows=[dict(payload['rows'][0],values={'raw_ocr':'TEXT'})]),'DRAFT_PAYLOAD'),
 ('nested_photo',dict(payload,rows=[dict(payload['rows'][0],values={'recording_context':{'photo':'x'}})]),'DRAFT_PAYLOAD'),
 ('unconfirmed_ocr',dict(payload,rows=[dict(payload['rows'][0],values={'ocr_provenance':{'source_sha256':'a'*64,'source_row':'p1r1','engine_version':'synthetic','user_confirmed':False}})]),'DRAFT_PAYLOAD'),
 ('row_boolean',dict(payload,rows=[True]),'DRAFT_PAYLOAD'),
 ('value_boolean',dict(payload,rows=[dict(payload['rows'][0],values={'credits':True})]),'DRAFT_PAYLOAD'),
 ('numeric_string',dict(payload,rows=[dict(payload['rows'][0],values={'credits':'3'})]),'DRAFT_PAYLOAD'),
 ('negative',dict(payload,rows=[dict(payload['rows'][0],values={'credits':-1})]),'DRAFT_PAYLOAD'),
 ('too_many',dict(payload,rows=[dict(id=uid(),expected_revision=0,values={}) for _ in range(101)]),'DRAFT_SIZE'),
 ('too_large',dict(payload,rows=[dict(id=uid(),expected_revision=0,values={'subject_name':'합'*500}) for _ in range(100)]),'INPUT_TOO_LARGE'),
 ('duplicate',dict(payload,rows=payload['rows']*2),'BATCH_DUPLICATE_ID'),
 ('unknown_version',dict(payload,version=2),'DRAFT_PAYLOAD'),
 ('boolean_version',dict(payload,version=True),'DRAFT_PAYLOAD'),
 ('null',None,'DRAFT_PAYLOAD'),
]:
 draft(p,expected=1,error=error);check('draft_'+name+'_rejected')
second=draft(dict(payload,context=c),expected=1)
draft(payload,request=dreq,error='DRAFT_CHANGED');check('draft_old_retry_never_overwrites_newer')
# Delete tombstone is a CAS generation; old saves cannot recreate its payload.
delreq=uid();deleted=remove_draft(2,delreq)
check('draft_delete_tombstone',deleted['revision']==3 and deleted['payload'] is None)
check('draft_delete_retry',remove_draft(2,delreq)==deleted)
draft(payload,request=dreq,error='RECORD_DELETED');check('draft_deleted_old_save_blocked')
draft(payload,expected=0,error='REVISION_CONFLICT');check('draft_generation_not_reset')
restored=draft(payload,expected=3)
check('draft_new_generation',restored['revision']==4)
check('draft_old_delete_replay_does_not_erase_new',remove_draft(2,delreq)==deleted and get_draft()['revision']==4)
draft(payload,expected=4,request=request,error='REQUEST_REUSED');check('batch_namespace_blocks_draft')
batch([item()],dreq,error='REQUEST_REUSED');check('draft_namespace_blocks_batch')
sql(f"select public.internal_grade_save('{uid()}',0,'{dreq}',{j(c)},{j(v)})",error='REQUEST_REUSED');check('draft_namespace_blocks_single')
draft(payload,expected=4,request=legacy_request,error='REQUEST_REUSED');check('single_namespace_blocks_draft')
def draft_race(_):
 try:return draft(payload,expected=4)
 except AssertionError:return None
with concurrent.futures.ThreadPoolExecutor(2) as pool: outcomes=list(pool.map(draft_race,range(2)))
check('draft_concurrent_CAS_single_winner',sum(x is not None for x in outcomes)==1)
for table in ('internal_grade_drafts','internal_grade_command_requests'):
 sql(f'delete from public.{table}',error='permission denied')
 sql(f'update public.{table} set user_id=user_id',error='permission denied')
 check('direct_writes_denied_'+table)
 check('foreign_RLS_'+table,sql(f"select count(*) from public.{table} where user_id='{U}'",user=V)=='0')
check('receipt_has_no_payload',sql("select count(*) from public.internal_grade_command_requests where result_manifest::text like '%subject_name%' or result_manifest::text like '%credits%'")=='0')
# Same confirmed source row is unique per owner regardless of entered semester.
provenance=dict(source_sha256='a'*64,source_row='p0:y0.150000',engine_version='synthetic',user_confirmed=True)
ocr_item=dict(item(),values={**v,'ocr_provenance':provenance})
ocr_first=batch([ocr_item])[0]
batch([dict(item(),values={**v,'ocr_provenance':provenance})],error='OCR_SOURCE_DUPLICATE');check('ocr_same_source_row_duplicate_denied')
batch([dict(item(),context={**c,'semester':2},values={**v,'ocr_provenance':provenance})],error='OCR_SOURCE_DUPLICATE');check('ocr_duplicate_other_term_denied')
batch([dict(item(),values={**v,'ocr_provenance':{**provenance,'source_sha256':'A'*64,'source_row':' p0:y0.150000 '}})],error='OCR_SOURCE_DUPLICATE');check('ocr_duplicate_case_space_normalized')
corrected=batch([dict(ocr_item,expected_revision=1,values={**ocr_item['values'],'rank_grade':3})])[0]
check('ocr_existing_id_correction_allowed',corrected['revision']==2)
batch([dict(item(),values={**v,'ocr_provenance':{**provenance,'source_row':'p0:r99'}})],error='OCR_SOURCE_DUPLICATE');check('ocr_reparsed_row_same_file_denied')
fresh_file=[dict(item(),values={**v,'ocr_provenance':{**provenance,'source_sha256':'d'*64,'source_row':f'p0:r{x}'}}) for x in range(3)]
check('ocr_new_file_multirow_batch_allowed',len(batch(fresh_file))==3)
check('ocr_owner_independence',batch([dict(item(),values=ocr_item['values'])],user=V)[0]['revision']==1)
for name,extra in [('false_confirmation',{'user_confirmed':False}),('bad_hash',{'source_sha256':'bad'}),('raw_text',{'raw_text':'SYNTHETIC OCR'}),('null_row',{'source_row':None})]:
 batch([dict(item(),values={**v,'ocr_provenance':{**provenance,**extra}})],error='OCR_PROVENANCE');check('ocr_'+name+'_denied')
# Two brand-new rows of one source in the same batch are all-or-nothing.
double_provenance={**provenance,'source_sha256':'c'*64,'source_row':'p0:r2'}
duplicate_items=[dict(item(),values={**v,'ocr_provenance':double_provenance}) for _ in range(2)]
before=snapshot_count();batch(duplicate_items,error='OCR_SOURCE_DUPLICATE');check('ocr_batch_duplicate_atomic',snapshot_count()==before)
concurrent_provenance={**provenance,'source_sha256':'b'*64,'source_row':'p0:r3'}
def ocr_race(_):
 try:return batch([dict(item(),values={**v,'ocr_provenance':concurrent_provenance})])
 except AssertionError:return None
with concurrent.futures.ThreadPoolExecutor(2) as pool:ocr_outcomes=list(pool.map(ocr_race,range(2)))
check('ocr_concurrent_duplicate_one_winner',sum(x is not None for x in ocr_outcomes)==1)
sql(f"select public.internal_grade_remove('{ocr_item['id']}',2,'{uid()}')")
check('ocr_explicit_reimport_after_erasure',batch([dict(item(),values=ocr_item['values'])])[0]['revision']==1)
float_integer_item=dict(item(),expected_revision=0.0,context={**c,'entry_year':2025.0,'academic_year':2026.0,'grade':2.0,'semester':1.0})
float_integer_saved=batch([float_integer_item])[0]
check('JSON_numeric_integer_context_normalized',all(type(float_integer_saved['context'][k]) is int for k in ['entry_year','academic_year','grade','semester']))
check('JSON_numeric_integer_expected_revision',batch([dict(float_integer_item,expected_revision=1.0)])[0]['revision']==2)
byte_payload=dict(version=1,context={},rows=[dict(id=f'00000000-0000-0000-0000-{i:012d}',expected_revision=0,values={'subject_name':'a'*100,'recording_context':{'notes':'n'*945,'exception_evidence':'e'*100}}) for i in range(100)])
check('draft_boundary_compact_payload_below_limit',len(json.dumps(byte_payload,separators=(',',':')).encode())==129935)
draft(byte_payload,expected=5,error='INPUT_TOO_LARGE');check('draft_boundary_JSONB_bytes_over_limit')
# Latest two entered terms are independent from cumulative mean; gaps are not invented.
for year,grade,semester,rank,weight in [(2025,1,1,4,9),(2026,2,2,2,1)]:
 batch([dict(item(),context={**c,'academic_year':year,'grade':grade,'semester':semester},values={**v,'scheme':'rank9','rank_grade':rank,'credits':weight})],error='SCHEME_CONTEXT')
# Use another owner whose rank5 data are intentionally isolated from the comparison scheme.
for year,grade,semester,rank,weight in [(2024,1,1,4,9),(2026,3,2,2,1)]:
 batch([dict(item(),context={**c,'curriculum':'2015','entry_year':2024,'academic_year':year,'grade':grade,'semester':semester},values={**v,'scheme':'rank9','rank_grade':rank,'credits':weight})],user=V)
metric=next(x for x in json.loads(sql('select public.internal_grade_metrics()',user=V)) if x['scheme']=='rank9' and x['group']=='overall')
check('term_change_distinct_from_cumulative',metric['average']==3.8 and metric['change']==-2)
check('term_change_actual_input_gap_metadata',metric['latest_term']['academic_year']==2026 and metric['prior_term']['academic_year']==2024 and metric['change_label']=='입력한 최근 두 학기 평균 차이')
missing=dict(item(),context={**c,'curriculum':'2015','entry_year':2024,'academic_year':2026,'grade':3,'semester':2},values={**v,'scheme':'rank9','rank_grade':None})
batch([missing],user=V)
metric=next(x for x in json.loads(sql('select public.internal_grade_metrics()',user=V)) if x['scheme']=='rank9' and x['group']=='overall')
check('term_change_missing_suppressed',metric['change'] is None and metric['latest_term']['missing_count']==1)
# Boundary 100 is accepted atomically; there is no per-item external transport limit.
hundred=batch([item() for _ in range(100)])
check('batch_100_boundary_accepted',len(hundred)==100 and all(x['revision']==1 for x in hundred))
admin(f"delete from auth.users where id='{U}'")
for table in ('internal_grade_drafts','internal_grade_command_requests'):
 check('account_cascade_'+table,admin(f"select count(*) from public.{table} where user_id='{U}'")=='0')
print(json.dumps(dict(status='PASS',count=len(checks),checks=checks,scope='isolated PostgreSQL17 synthetic batch/draft; no Hosted writes'),ensure_ascii=False,indent=2))

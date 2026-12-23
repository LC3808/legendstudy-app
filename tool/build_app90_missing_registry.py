"""Prepare four absent exams, inactive; no answer-key or public activation writes."""
import json,sys,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[1];sys.path.insert(0,str(R/'tool'))
from ingestion.apply import row_id
O=R/'supabase/candidates/app90_registry_20261206'
def dump(p,d):p.write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n')
def q(x):return "'"+str(x).replace("'","''")+"'"
def main():
 O.mkdir(parents=True,exist_ok=True)
 scope=json.loads((R/'data/mock_expansion/app90_scope_20261206/ebs_subjects.json').read_text())
 live=json.loads((O/'preflight_snapshot.json').read_text())
 names={x['name'].replace(' ',''):x for x in live['subjects']}
 aliases={'화법과 작문':'국어','언어와 매체':'국어','확률과 통계':'수학','미적분':'수학','기하':'수학'}
 evidence=json.loads((O/'official_sources.json').read_text());sources={}
 data={t:[] for t in ['source_posts','content_items','exams','exam_subjects','resources']}
 for item in scope:
  e=item['exam']
  if e['status']=='REGISTERED':continue
  source=evidence['october' if e['month']==10 else 'csat']
  if source['url'] not in sources:
   sid=row_id('source_post',source['source'],source['external_post_id']);sources[source['url']]=sid
   data['source_posts'].append(dict(id=sid,source=source['source'],external_post_id=source['external_post_id'],url=source['url'],title=source['title'],source_status='available',parser_version='app90-official-registry-v1',raw_metadata={'official_evidence':source,'approval':'PENDING'}))
  sid=sources[source['url']];slug=f"2026-{e['month']:02d}-grade-{e['grade']}-{e['exam_type'].replace('_','-')}";cid=row_id('content_item',slug)
  title=f"2026년 10월 고{e['grade']} 전국연합학력평가" if e['month']==10 else '2027학년도 대학수학능력시험 (2026년 시행)'
  data['content_items'].append(dict(id=cid,source_post_id=sid,source_content_key=slug,slug=slug,content_type='exam',title=title,source_url=source['url'],is_active=False))
  data['exams'].append(dict(content_item_id=cid,year=2026,academic_year=2026 if e['month']==10 else 2027,exam_month=e['month'],exam_date=source['exam_date'],grade_level=e['grade'],exam_type=e['exam_type'],raw_exam_type=title,normalization_note='Official source + EBS exact exam/subject IDs; no score keys or public activation.'))
  i=0
  for area in item['areas']:
   for subject in area['subjects']:
    name=subject['value'];master=names.get(aliases.get(name,name).replace(' ',''));i+=1
    data['exam_subjects'].append(dict(id=row_id('exam_subject',cid,'ebs-'+subject['code']),content_item_id=cid,source_subject_key='ebs-'+subject['code'],subject_id=master['id'] if master else None,taxonomy_version=master['taxonomy_version'] if master else None,raw_subject_label=name,mapping_status='verified' if master else 'unmapped',verified_at='2026-12-06T09:38:01Z' if master else None,mapping_note=json.dumps({'ebs_exam':e['ebs_irecord'],'ebs_subject':subject['code'],'source':area['source'],'master':'existing exact taxonomy or explicit Korean/math choice' if master else 'No existing master; retained unmapped, no invented taxonomy'},ensure_ascii=False),display_order=i,is_active=False))
  resource=source['answers'][str(e['grade'])] if e['month']==10 else source['confirmation']
  key='official-answer' if e['month']==10 else 'official-final-answer-confirmation'
  data['resources'].append(dict(id=row_id('resource',cid,sid,key),content_item_id=cid,source_post_id=sid,source_resource_key=key,resource_type='answer_explanation' if e['month']==10 else 'reference',title=title+(' 정답 및 해설' if e['month']==10 else ' 최종 정답 확정 공지'),source_label=source['source'],source_url=resource['url'],link_kind='file',file_url=resource['url'],mime_type='application/pdf' if e['month']==10 else 'application/hwp+zip',file_extension='pdf' if e['month']==10 else 'hwpx',link_status='available',is_active=False))
 assert [len(data[t]) for t in data]==[2,4,4,96,4]
 dump(O/'registry_payload.json',data)
 used_subject_ids={r['subject_id'] for r in data['exam_subjects'] if r['subject_id']}
 masters=[m for m in live['subjects'] if m['id'] in used_subject_ids]
 setup='create temporary table app90_registry_payload(data jsonb) on commit drop;\ninsert into app90_registry_payload values('+q(json.dumps(data,ensure_ascii=False))+'::jsonb);\n'
 master_json=q(json.dumps(masters,ensure_ascii=False))
 checks="do $$ begin if exists (select 1 from jsonb_to_recordset("+master_json+"::jsonb) m(id uuid,code text,name text,taxonomy_version text,is_active boolean) left join public.subjects s on s.id=m.id where s.id is null or (s.code,s.name,s.taxonomy_version,s.is_active) is distinct from (m.code,m.name,m.taxonomy_version,m.is_active)) then raise exception 'APP90_SUBJECT_MASTER_CHANGED'; end if; end $$;\n"
 checks+="""do $$ declare x jsonb; actual jsonb; begin
 for x in select value from app90_registry_payload,jsonb_array_elements(data->'exams') loop
  if exists(select 1 from public.exams e where e.year=(x->>'year')::int and e.exam_month=(x->>'exam_month')::int and e.grade_level=(x->>'grade_level')::int and e.exam_type=x->>'exam_type' and e.content_item_id<>(x->>'content_item_id')::uuid) then raise exception 'APP90_EXISTING_EXAM_COLLISION'; end if;
 end loop;
end $$;
"""
 for table,rows in data.items():
  cols=list(rows[0]);pk='content_item_id' if table=='exams' else 'id'
  checks+=f"do $$ declare x jsonb; actual jsonb; begin for x in select value from app90_registry_payload,jsonb_array_elements(data->'{table}') loop select to_jsonb(t) into actual from public.{table} t where t.{pk}=(x->>'{pk}')::uuid; if actual is not null and not (select bool_and(actual->key is not distinct from to_jsonb(jsonb_populate_record(null::public.{table},x))->key) from jsonb_object_keys(x) key) then raise exception 'APP90_EXISTING_ROW_CHANGED:{table}'; end if; end loop; end $$;\n"
 pre="-- READ ONLY. Abort on nonempty collision or unexpected current state.\nbegin read only;\n"
 # SELECT-only preflight has no temporary payload table.
 pre+="select content_item_id,year,exam_month,grade_level,exam_type from public.exams where year=2026 and ((exam_month=10 and exam_type='national_mock') or (exam_month=11 and exam_type='csat'));\n"
 pre+="select id,code,name,taxonomy_version,is_active from public.subjects where id in ("+','.join(q(m['id'])+'::uuid' for m in masters)+");\n"
 pre+="select id,source,url from public.source_posts where url in ("+','.join(q(x['url']) for x in data['source_posts'])+");\ncommit;\n"
 (O/'00_preflight.sql').write_text(pre)
 master_lock="do $$ begin perform id from public.subjects where id in ("+','.join(q(m['id'])+'::uuid' for m in masters)+") order by id for share; end $$;\n"
 install='-- OWNER APPROVAL REQUIRED. Inactive Registry only. No runtime RPC, grants, policies, keys or student data changes.\nbegin;\nset local lock_timeout=\'5s\';\nset local statement_timeout=\'60s\';\nselect pg_advisory_xact_lock(20261206,4);\n-- Serialize the natural-key check with all exam writers, not only this package.\nlock table public.exams in share row exclusive mode;\n'+setup+master_lock+checks
 for t,rows in data.items():
  cols=list(rows[0]);pk='content_item_id' if t=='exams' else 'id'
  install+=f"insert into public.{t} ({','.join(cols)}) select {','.join('r.'+c for c in cols)} from app90_registry_payload p cross join lateral jsonb_populate_recordset(null::public.{t},p.data->'{t}') r where not exists(select 1 from public.{t} t where t.{pk}=r.{pk});\n"
 install+=checks+'commit;\n'
 (O/'01_install_inactive.sql').write_text(install)
 validate='-- Every assertion must pass; no runtime activation.\nbegin;\n'+setup+checks
 for t,rows in data.items():
  pk='content_item_id' if t=='exams' else 'id'
  validate+=f"do $$ begin if (select count(*) from public.{t} t where t.{pk} in(select (value->>'{pk}')::uuid from app90_registry_payload,jsonb_array_elements(data->'{t}'))) <> {len(rows)} then raise exception 'APP90_MISSING_ROWS:{t}'; end if; end $$;\n"
 validate+="select 'PASS: 4 exams, 96 subject identities, all inactive; no automatic-scoring READY claim' as result;\ncommit;\n"
 (O/'02_validate.sql').write_text(validate)
 rollback='-- Non-destructive stop. Preserve all new and old IDs/history.\nbegin;\n'+setup
 for t in ['resources','exam_subjects','content_items']:
  rollback+=f"update public.{t} set is_active=false where id in(select (value->>'id')::uuid from app90_registry_payload,jsonb_array_elements(data->'{t}')) and is_active;\n"
 rollback+='commit;\n';(O/'03_disable.sql').write_text(rollback)
 print('4 exams / 96 identities /',sum(len(x) for x in data.values()),'inactive rows; missing master',sum(x['subject_id'] is None for x in data['exam_subjects']))
if __name__=='__main__':main()

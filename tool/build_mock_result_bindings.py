"""Reuse reviewed same-exam raw sources. Never mix institutions/years or fabricate cuts."""
import json
from pathlib import Path
R=Path(__file__).resolve().parents[1];O=R/'supabase/candidates/mock_results_20261206'
def build():
 data=json.loads((R/'data/mock_expansion/task03_grade_display/references.json').read_text());out=[];blocked=list(data.get('blocked',[]))
 rows=json.loads((R/'data/grade_cutoffs/task19/reviewed_rows.json').read_text())+json.loads((R/'data/mock_expansion/task03b/load_data.json').read_text())['grade_cutoff_references']
 for key,m in data['keys'].items():
  c=data['curves'][m['curve']]
  if c['method']!='same-exam-raw-v1':blocked.append(dict(key=key,reason='different-exam inference excluded'));continue
  sources=c['sources']
  if len(sources)!=8 or any(len(s)!=1 for s in sources):blocked.append(dict(key=key,reason='ambiguous source'));continue
  src=[x[0] for x in sources];first=src[0]
  if any(any(s[k]!=first[k] for k in ('content_item_id','exam_subject_id','url','digest','revision')) for s in src):blocked.append(dict(key=key,reason='mixed source'));continue
  if [s['grade'] for s in src]!=list(range(1,9)) or [s['raw'] for s in src]!=c['bands']:blocked.append(dict(key=key,reason='band changed'));continue
  raw=[r for r in rows if r['content_item_id']==first['content_item_id'] and r['exam_subject_id']==first['exam_subject_id'] and r['source_digest']==first['digest'] and r['revision']==first['revision'] and r['grade'] in range(1,9) and r['elective_key']==m['curve'].split(':')[-1]]
  if len(raw)!=8 or any(r['assessment_method']=='absolute' and (r['raw_certainty']!='confirmed' or (r['raw_score'] is None and r['raw_score_min']!=r['raw_score_max'])) for r in raw):blocked.append(dict(key=key,reason='absolute rule requires confirmed source classification'));continue
  out.append(dict(key=key,reference_exam_subject_id=first['exam_subject_id'],content_item_id=first['content_item_id'],elective_key=m['curve'].split(':')[-1],revision=first['revision'],source_digest=first['digest'],bands=c['bands'],max_score=m['max_score'],question_count=m['question_count'],variant=m['variant']))
 return out,blocked
if __name__=='__main__':
 out,blocked=build();O.mkdir(parents=True,exist_ok=True)
 payload=json.dumps(out,ensure_ascii=False,separators=(',',':')).replace("'","''")
 sql="""-- Candidate only. Reviewed same-exam reference bindings; no new answers or cutoff values.
-- Run AFTER install, BEFORE first production submission/backfill. Fails atomically on evidence drift.
begin;
do $$
declare m jsonb; k public.answer_key_versions; ids uuid[]; n int;
begin
 for m in select value from jsonb_array_elements('PAYLOAD'::jsonb) loop
  select * into k from public.answer_key_versions where id=(m->>'key')::uuid and status='published';
  if not found or k.content_item_id<>(m->>'content_item_id')::uuid or k.paper_variant<>m->>'variant'
   or k.max_score<>(m->>'max_score')::int or k.question_count<>(m->>'question_count')::int then raise exception 'MOCK_BINDING_KEY_DRIFT: %',m->>'key';end if;
  select array_agg(r.id order by r.grade),count(*) into ids,n from public.grade_cutoff_references r
  where r.exam_subject_id=(m->>'reference_exam_subject_id')::uuid and r.content_item_id=(m->>'content_item_id')::uuid
   and r.elective_key=m->>'elective_key' and r.revision=(m->>'revision')::int and r.source_digest=m->>'source_digest'
   and r.grade between 1 and 8 and r.status='published' and r.is_current and r.verified_at is not null
   and coalesce(r.raw_score,r.raw_score_min)=((m->'bands'->(r.grade-1))->>0)::int
   and coalesce(r.raw_score,r.raw_score_max)=((m->'bands'->(r.grade-1))->>1)::int;
  if n<>8 then raise exception 'MOCK_BINDING_EVIDENCE_DRIFT: %',m->>'key';end if;
  if exists(select 1 from public.mock_grade_reference_bindings where answer_key_version_id=k.id and version=1 and (reference_ids<>ids or elective_key<>m->>'elective_key')) then raise exception 'MOCK_BINDING_CONFLICT';end if;
  insert into public.mock_grade_reference_bindings(answer_key_version_id,version,elective_key,reference_ids,is_current)
   values(k.id,1,m->>'elective_key',ids,true) on conflict(answer_key_version_id,version) do nothing;
 end loop;
end $$;
alter table public.mock_exam_attempts enable trigger mock_result_capture;
commit;
""".replace('PAYLOAD',payload)
 (O/'02_bind_reviewed_cutoffs.sql').write_text(sql);(O/'binding_audit.json').write_text(json.dumps(dict(bound=len(out),blocked=blocked),ensure_ascii=False,indent=2));print('bindings',len(out),'excluded',len(blocked))

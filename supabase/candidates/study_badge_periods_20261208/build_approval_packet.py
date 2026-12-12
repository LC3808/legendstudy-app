"""Build private frozen target list and approval-gated SQL. NEVER executes SQL."""
import argparse,json,hashlib,collections,uuid
from pathlib import Path
ap=argparse.ArgumentParser();ap.add_argument('--preview',type=Path,required=True);ap.add_argument('--private-dir',type=Path,required=True);ap.add_argument('--summary',type=Path);a=ap.parse_args();h=Path(__file__).resolve().parent
x=json.loads(a.preview.read_text())['rows'][0]['evidence'];items=[i for p in x['pages']for i in p['items']]
assert all(i['status']=='EVALUATED'for i in items)
assert len({i['user_id']for i in items})==len(items)
targets=[i for i in items if any(not s['already_awarded']for s in i['suggestions'])]
for i in targets:uuid.UUID(i['user_id'])
aw=[(i,s)for i in targets for s in i['suggestions']if not s['already_awarded']]
m={k:x[k]for k in ['version','cutoff','periods','engine_md5','source_counts','source_fingerprint']};m['targets']=targets
raw=json.dumps(m,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n';sha=hashlib.sha256(raw.encode()).hexdigest()
a.private_dir.mkdir(parents=True,exist_ok=True);a.private_dir.joinpath('manifest.json').write_text(raw)
summary={'version':m['version'],'cutoff':m['cutoff'],'manifest_sha256':sha,'source_fingerprint':m['source_fingerprint'],'source_counts':m['source_counts'],'evaluated_users':len(items),'target_users':len(targets),'awards':len(aw),'per_badge':dict(collections.Counter(s['badge_key']for i,s in aw)),'per_grade':dict(collections.Counter(s['grade']for i,s in aw)),'unknown_achieved_at':sum(s['achieved_at']is None for i,s in aw),'period_count':len(m['periods']),'period_by_badge':dict(collections.Counter(p['badge_key']for p in m['periods'])),'max_bundles':len(targets),'source_invalid':0,'production_applied':False}
(a.summary or h.joinpath('final-preview-summary.json')).write_text(json.dumps(summary,ensure_ascii=False,indent=2)+'\n')
# No UUIDs in Git. This generated SQL stays in the private directory.
fingerprint=h.joinpath('source-fingerprint-expression.sql').read_text().strip()
sql="""-- PRIVATE APPROVAL CANDIDATE. DO NOT RUN before separate payout/notification approval.
-- Set badge.owner_payout_approval='APPROVED:<manifest-sha256>' only after Owner approval.
begin isolation level serializable;
set local lock_timeout='5s';
set local statement_timeout='60s';
select pg_advisory_xact_lock(122901,120108);
do $payout$
declare approval text=current_setting('badge.owner_payout_approval',true); r jsonb; actual integer;
begin
"""
sql+=f" if approval is distinct from 'APPROVED:{sha}' then raise exception 'OWNER_PAYOUT_APPROVAL_REQUIRED';end if;\n"
sql+=" perform 1 from badge_private.control for update;\n if(select enabled or notifications_enabled from badge_private.control) or(select enabled from badge_private.executor_control)or exists(select 1 from cron.job where jobid=(select job_id from badge_private.executor_control)and active)then raise exception 'ALL_GATES_MUST_START_OFF';end if;\n"
sql+=" if position('sync_periods' in pg_get_functiondef('badge_private.process_one(uuid,timestamptz)'::regprocedure))=0 then raise exception 'PERIOD_PATCH_REQUIRED';end if;\n"
sql+=f" if {fingerprint}<>'{m['source_fingerprint']}' then raise exception 'SOURCE_CHANGED_REVIEW_NEW_MANIFEST';end if;\n"
sql+=" if exists(select 1 from badge_private.awards)or exists(select 1 from badge_private.celebrations)or exists(select 1 from badge_private.period_attainments)or exists(select 1 from badge_private.jobs) then raise exception 'INITIAL_BACKFILL_BASELINE_CHANGED';end if;\n update badge_private.control set enabled=true,policy_version=1,notifications_enabled=false;\n"
for i in targets:
 count=sum(not s['already_awarded']for s in i['suggestions']);u=i['user_id'];expected_keys=json.dumps(sorted(s['badge_key']for s in i['suggestions']if not s['already_awarded']))
 sql+=f" perform badge_private.enqueue('{u}','approved-backfill:{sha}:{u}','1900-01-01',('{m['cutoff']}'::timestamptz at time zone 'Asia/Seoul')::date,'backfill');\n r=badge_private.process_one('{u}','{m['cutoff']}');\n if r->>'status'<>'complete' or(r->>'new_awards')::integer<>{count} then raise exception 'PAYOUT_RESULT_MISMATCH';end if;\n if(select jsonb_agg(k order by k)from jsonb_array_elements_text(r->'badge_keys')k) is distinct from '{expected_keys}'::jsonb then raise exception 'PAYOUT_KEYS_MISMATCH';end if;\n"
sql+=f" if(select count(*)from badge_private.awards)<>{len(aw)} or(select count(*)from badge_private.period_attainments)<>{len(m['periods'])} or(select count(*)from badge_private.celebrations)<>{len(targets)} then raise exception 'FINAL_COUNT_MISMATCH';end if;\n"
sql+=" update badge_private.control set notifications_enabled=true;\n actual=badge_private.deliver_notifications(50);\n"
sql+=f" if actual<>{len(targets)} or(select count(*)from badge_private.notification_outbox where delivered_at is not null)<>{len(targets)} then raise exception 'BUNDLE_DELIVERY_MISMATCH';end if;\n"
sql+=" update badge_private.control set enabled=true,notifications_enabled=false;\nend$payout$;\ncommit;\n-- Student feed/event queue ON is part of this one-time payout approval. Executor/cron/automatic notifications remain OFF.\n"
a.private_dir.joinpath('approved-payout-candidate.sql').write_text(sql)
print(json.dumps(summary,ensure_ascii=False))

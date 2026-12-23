"""Render an atomic trial or an explicit post-compatibility rollout package."""
import argparse
import hashlib
import json
import uuid
from verify import ROOT, build

def render(mode='trial'):
    ready,_=build()
    # Bind apply and withdrawal to the reviewed keys, source digests, answers and thresholds.
    payload=json.dumps(ready,ensure_ascii=False,sort_keys=True,separators=(',',':'))
    if hashlib.sha256(payload.encode()).hexdigest()!='3091ef5a44a899efbe70c57b4bf5bbcf505f7d25acff797daa3c5636ffb3f4ce':
        raise ValueError('historical snapshot changed: repeat evidence review and dry run')
    if mode=='catalog':
        exams=','.join("'"+str(uuid.UUID(eid))+"'" for eid in sorted({r['eid'] for r in ready}))
        return (ROOT/'catalog.sql').read_text().replace('EXAM_IDS',exams)
    if mode=='withdraw':
        ids=','.join("'"+r['k']+"'" for r in ready)
        return f"""begin;
create temp table withdrawn_keys on commit drop as select id from public.answer_key_versions
where id in ({ids}) and is_current and status='published';
update public.mock_grade_policies set status='withdrawn',is_current=false
where is_current and id in(select md5('hist-cut/'||id::text)::uuid from withdrawn_keys);
update public.answer_key_versions set status='withdrawn',is_current=false
where id in(select id from withdrawn_keys);
commit;"""
    data=payload
    if not ready or '$hist$' in data:
        raise ValueError('invalid batch')
    sql=(ROOT/'install.sql').read_text().replace('PAPER_COUNT',str(len(ready))).replace('PAYLOAD',data)
    sql=sql.replace('do $$begin',(ROOT/'guard.sql').read_text()+'do $$begin',1)
    if mode=='apply':
        return sql.replace('begin;',"""begin;
do $$begin
 if current_setting('legendstudy.legacy_catalog_ready',true) is distinct from 'yes'
 then raise exception 'Verify legacy APP compatibility before import';end if;
end$$;""",1)+'commit;'
    return sql+(ROOT/'smoke.sql').read_text()+'rollback;'

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('mode',choices=['catalog','trial','apply','withdraw'],default='trial',nargs='?')
    print(render(parser.parse_args().mode))

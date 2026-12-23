"""Render an atomic trial or an explicit post-compatibility rollout package."""
import argparse
import hashlib
import json
from verify import ROOT, build

def render(mode='trial'):
    ready,_=build()
    # Bind apply and withdrawal to the reviewed keys, source digests, answers and thresholds.
    payload=json.dumps(ready,ensure_ascii=False,sort_keys=True,separators=(',',':'))
    if hashlib.sha256(payload.encode()).hexdigest()!='a4b781e0b8697cc5abc4c99b4396b3cba555d9d11ca2ba641e23b0a1ed43c8d9':
        raise ValueError('historical snapshot changed: repeat evidence review and dry run')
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
    if mode=='apply':
        return sql.replace('begin;',"""begin;
do $$begin
 if current_setting('legendstudy.legacy_catalog_ready',true) is distinct from 'yes'
 then raise exception 'Verify legacy APP compatibility before import';end if;
end$$;""",1)+'commit;'
    return sql+(ROOT/'smoke.sql').read_text()+'rollback;'

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('mode',choices=['trial','apply','withdraw'],default='trial',nargs='?')
    print(render(parser.parse_args().mode))

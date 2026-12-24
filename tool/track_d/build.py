"""Assemble only inside private storage. The percentile table never enters Git."""
from pathlib import Path
from hashlib import sha256
import json
import os
from rules import NEW, CSAT, rules

ROOT = Path.home() / 'LegendStudy_Private'
OUT = ROOT / 'TrackD_20261224'
SRC = Path('supabase/candidates/app96_d')


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def build(dest):
    os.umask(0o077)
    dest.mkdir(mode=0o700, parents=True, exist_ok=True)
    for filename, (_, h) in NEW.items():
        if digest(OUT / (filename+'.pdf')) != h:
            raise ValueError(filename)
    source = ROOT / 'TrackC_20261223/Additional_candidates/calendar_delta_2027_yonsei'
    table = source / 'percentiles.json'
    if digest(table) != CSAT['private_lookup_sha256'] or digest(source / 'ksat.pdf') != CSAT['sha256']:
        raise ValueError('percentile source')
    lookup = {k:v['value'] for k,v in json.loads(table.read_text()).items()}
    assert set(lookup)==set(map(str,range(101)))
    items = rules()
    rows = [dict(id=r['id'], rule=r, lookup=lookup if r['mode']=='percentile' else None) for r in items]
    data = json.dumps(rows, ensure_ascii=False, sort_keys=True, separators=(',',':'), allow_nan=False)
    if '$catalog$' in data:
        raise ValueError('invalid source')
    insert = ('insert into app96_private.admission_d select * from jsonb_to_recordset($catalog$'
              + data + '$catalog$::jsonb) as r(id text,rule jsonb,lookup jsonb);')
    pre = (SRC / '01_preflight.sql').read_text()
    post = (SRC / '03_postflight.sql').read_text()
    post += f"""do $$ begin if (select count(*) from app96_private.admission_d)<>{len(rows)}
then raise exception 'D_COUNT'; end if; end $$;
"""
    sql = (SRC / '02_install.sql.in').read_text().replace('-- @CATALOG@',insert)
    files = {'01_preflight.sql':pre, '02_install.sql':'begin;\n'+pre+sql+post+'commit;\n',
             '03_postflight.sql':post, '04_withdraw.sql':(SRC / '04_withdraw.sql').read_text()}
    for name,text in files.items():
        (dest / name).write_text(text)
    manifest = dest / 'SHA256SUMS'
    manifest.write_text(''.join(f'{digest(dest/name)}  {name}\n' for name in files))
    print('rules', len(rows), 'SHA256SUMS', digest(manifest))


if __name__=='__main__':
    build(OUT / 'app96_d')

"""Resolve only the 2025 KNU two-level header exception. No prior batch rebuild.
Usage: python3 -B tool/track_c/knu_pending_delta.py C0_ROOT ARCHIVE NEW_PRIVATE_DIRECTORY
"""
from collections import Counter
from decimal import Decimal
from hashlib import sha256
import json
import os
from pathlib import Path
import sys

DATA = Path(__file__).resolve().parents[2]/'data/track_c'
PIN = 'b7936a003295416ecf541bd516fded4a1eb97f21273277b878f4714a00a3ad28'
SOURCE = 'adiga-0000005-2026'
ADDITIONS = {
    5: ('enrolled_count', '명', 'entrants', '지원 및 등록 현황|입학인원'),
    11: ('school_grade_stddev', '등급', 'entrants', '입학자 학생부 등급|표준편차'),
    14: ('school_grade_cut_85', '등급', 'entrants', '입학자 학생부 등급|85%'),
}


def check(ok, context):
    if not ok:
        raise ValueError(context)


def generate(c0, archive, out):
    check(not out.resolve().is_relative_to(DATA.parents[1]), 'Use a private folder outside Git')
    sys.path.insert(0,str(c0/'tool/internal_admissions'))
    from official_data import PublicTables, compact
    from portal_history import knu_2025
    doc = json.loads((DATA/'outcomes_pending.json').read_text())
    source, = [s for s in doc['sources'] if s['id']==SOURCE]
    raw = (archive/'0000005-2026.html').read_bytes()
    check(sha256(raw).hexdigest()==source['source_sha256']==PIN, 'KNU revision changed')
    parsed = PublicTables()
    parsed.feed(raw.decode())
    groups = {k:v for k,v in doc['routes'].items() if v['source']==SOURCE}
    expected = {}
    for key, item in groups.items():
        for index,value,status,*loc in item['metrics']:
            check(tuple(loc) not in expected, loc)
            expected[tuple(loc)] = (key,doc['definitions'][index],value,status)
    rows = {}
    grids = {i:parsed.grid(parsed.tables[i]) for i in [9,20]}
    for fact in knu_2025(raw,source):
        l = fact['locator']
        section,t,i,c = (l[k] for k in ['section','table_index','row_index','column_index'])
        grid = grids[t]
        key,definition,v,status = expected.pop((section,t,i,c))
        check(fact['route_id']==key and fact['route']==groups[key]['route'], (t,i))
        check([fact['metric_key'],fact['unit'],fact['population']['kind'],l['header']]==definition
              and (fact['value'],fact['value_status'])==(v,status), (t,i,c))
        track = fact['route']['track']
        check(compact('◈'+track+'※') in compact(parsed.sections[section][:80]), track)
        check(compact(definition[3].split('|')[0])!=compact(track),'Already eligible in base batch')
        if key not in rows:
            ratio = Decimal(grid[i][4])
            check(abs(Decimal(grid[i][3])/Decimal(grid[i][2])-ratio)
                  <= Decimal(5).scaleb(ratio.as_tuple().exponent-1), (t,i,'ratio'))
            rows[key] = dict(route_id=key,source=source,route=fact['route'],revision=PIN,
                             denominator=None,public=False,comparison_allowed=False,
                             prediction_allowed=False,metrics=[])
            for col, extra in ADDITIONS.items():
                check(grid[0][col]+'|'+grid[1][col]==extra[-1], extra)
                value = grid[i][col]
                if value!='-':
                    n = Decimal(value)
                    check(n.is_finite() and n>=0 and (col!=5 or n==int(n)), (i,col))
                rows[key]['metrics'].append(dict(definition=extra,locator=[section,t,i,col],
                    value=None if value=='-' else value,status='dash_unspecified' if value=='-' else 'reported'))
        cell = grid[i][c]
        check((cell=='-' and v is None) or (v is not None and Decimal(cell)==Decimal(v)), (i,c))
        rows[key]['metrics'].append(dict(definition=definition, locator=[section,t,i,c],
            value=v,status='dash_unspecified' if v is None else status))
    check(not expected and len(rows)==160 and all(len(r['metrics'])==11 for r in rows.values()),'incomplete')
    stats = Counter(m['status'] for r in rows.values() for m in r['metrics'])
    payload = json.dumps(list(rows.values()),ensure_ascii=False,sort_keys=True,separators=(',',':'))
    check('$facts$' not in payload, 'delimiter')
    table = 'admissions_private.track_c_knu_2025_delta'
    sql = f"""begin;
create table {table}(
 route_id uuid primary key, university_id uuid not null references public.universities(id),
 payload jsonb not null check(payload @> '{{"public":false,"comparison_allowed":false,"prediction_allowed":false}}'));
revoke all on {table} from public,anon,authenticated,service_role;
alter table {table} enable row level security;
insert into {table}
select (v->>'route_id')::uuid,(v->'route'->>'university_id')::uuid,v
from jsonb_array_elements($facts${payload}$facts$::jsonb) v;
do $guard$
begin
 if exists(select from {table} d join public.universities u on d.university_id=u.id
           where u.is_active is not true)
 or has_table_privilege('anon','{table}','select')
 or has_table_privilege('authenticated','{table}','select') then raise exception 'INVALID_SCOPE'; end if;
 if to_regclass('admissions_private.track_c_review_20261223') is not null then
  if exists(select from {table} d join admissions_private.track_c_review_20261223 b
     on b.kind='history' and b.payload->>'route_id'=d.route_id::text)
  then raise exception 'DUPLICATE_HISTORY'; end if;
 end if;
end $guard$;
commit;
"""
    os.umask(0o077)
    out.mkdir(mode=0o700)
    (out/'review.sql').write_text(sql)
    (out/'SHA256SUMS').write_text(sha256(sql.encode()).hexdigest()+'  review.sql\n')
    print(len(rows),dict(stats))


if __name__ == '__main__':
    generate(*map(Path,sys.argv[1:]))

"""Build a private, fresh-install psql package. No database or network access."""
from collections import Counter
import json
import os
from pathlib import Path
import shutil
import sys

from import96 import compact_units, emit, long_history
from regular96 import attach
from series96 import DATA, digest, require

BASE = '4689a63d3023074795bbe853ab9dffa1e4e0012b44f4c6567cb4bee003865456'
M9 = 'ae4615223b16f3ec6971ee1a33a2f07814bc78714500a1d00d9195591ec8139c'
INSTALL = '2e5f0fab4d3c1ed145af03bfb824824b3326d1f6aef4ff07e7e65cd080b751dd'


def verified(folder, expected):
    manifest = folder/'SHA256SUMS'
    require(digest(manifest) == expected, 'unexpected manifest')
    for line in manifest.read_text().splitlines():
        key, name = line.split()
        require(digest(folder/name) == key, 'changed input ' + name)
        yield name


def once(text, before, after):
    require(text.count(before) == 1, 'unexpected package structure')
    return text.replace(before, after)


def projection(root, package):
    spec = json.loads((DATA/'official26_khu.json').read_text())
    raw = root/'official26/rows.json'
    require(digest(raw) == spec['rows_sha256'], 'different source revision')
    histories = attach(long_history(root/'series96/long_history.json'),
                       json.loads(raw.read_text()), json.loads((DATA/'series96.json').read_text()),
                       spec['source'])
    file = package/'projection.sql'
    annual = json.loads(file.read_text().split('$data96$')[1])
    lookup = {(a['year'], a['name'], a['campus']): a for a in annual}
    require(len(lookup) == len(annual) == 201, 'ambiguous annual key')
    ids, cells = set(), Counter()
    for history in histories:
        for year, name, part in compact_units(history):
            item = lookup[year, name, part['routes'][0]['campus']]
            if year != 2026:
                require(item['dto'] == part, 'historical drift')
                continue
            prior, regular = part['routes']
            old = item['dto']
            n = len(old['metric_rows'])
            require(old['routes'] == [prior] and prior['phase'] == '수시'
                    and regular['phase'] == '정시' and regular['id'] not in ids
                    and old['sources'] == part['sources']
                    and old['metric_rows'] == part['metric_rows'][:n]
                    and old['comparison_contracts'] == part['comparison_contracts'][:n]
                    and old['metric_units'].items() <= part['metric_units'].items(),
                    'changed existing evidence')
            ids.add(regular['id'])
            for row in part['metric_rows'][n:]:
                require(row[0] == 1 and (row[2] is None) == (row[3] == 'dash_unspecified')
                        and part['comparison_contracts'][row[9]]['comparison_allowed'] is False,
                        'invalid regular metric')
                cells[row[3]] += 1
            item['dto'] = part
    require(len(ids) == 53 and cells == {'reported': 1036, 'dash_unspecified': 24}, 'scope drift')
    with file.open('w') as stream:
        emit(stream, 'tmp_annual96', annual)


# Match every additional route to evidence already loaded by the original package.
LINKS = """
do $links$
begin
 if (select count(distinct r->>'id') from tmp_annual96 a
     cross join lateral jsonb_array_elements(a.dto->'routes') r
     join tmp_review96 b on b.kind='history' and b.university_id=a.university_id
     and b.payload->>'route_id'=r->>'id'
     where a.year=2026 and r->>'phase'='정시')<>53
 then raise exception 'REGULAR_EVIDENCE_MISMATCH'; end if;
end $links$;
"""

FRESH = """
do $fresh$
begin
 if to_regclass('material_download_private.permissions') is null
 or to_regprocedure('public.resource_download_policy_v2(uuid)') is null
 or to_regclass('public.mock_exam_scoring_availability_v4') is null
 or to_regprocedure('public.scoring_mixed_v2(jsonb,jsonb,smallint[],text)') is null
 or exists(select from pg_proc where pronamespace='public'::regnamespace
           and proname in ('app96_m9','app96_m9_session','app96_m9_pdf_allowed'))
 or exists(select from unnest(array['list_own_wrong_notes','set_wrong_note_review_state',
     'scoring_mixed_v3_decimal','account_deletion_request']) names(p)
     where not exists(select from pg_proc where pronamespace='public'::regnamespace and proname=p))
 then raise exception 'APP95_OR_M9_CONTRACT_CONFLICT'; end if;
end $fresh$;
"""

AFTER = """
do $preserved$
begin
 if exists(select from baseline96 a full join pg_temp.legacy96() b using (object_name)
           where a.signature is distinct from b.signature)
 then raise exception 'APP95_DATA_OR_ACCESS_CHANGED'; end if;
end $preserved$;
"""


def inner(path):
    sql = once(path.read_text(), '\ncommit;', '\n')
    return sql.removeprefix('begin;\n') if sql.startswith('begin;\n') else once(sql, '\nbegin;\n', '\n')


def build(root, m9, out):
    for path in (root, m9, out):
        require(not any((p/'.git').exists() for p in (path, *path.parents)), 'outside Git only')
    os.umask(0o077)
    base = root/'app96_integrated'
    files = list(verified(base, BASE))
    list(verified(m9, M9))
    require(digest(m9/'02_install.sql') == INSTALL, 'M9 revision mismatch')
    out.mkdir(mode=0o700)
    for name in files:
        shutil.copyfile(base/name, out/name)
    projection(root, out)
    shutil.copyfile(Path(__file__).with_name('preserve96.sql'), out/'preserve.sql')
    start = out/'start.sql'
    start.write_text(once(start.read_text(), '\nbegin;', '\nbegin isolation level repeatable read;'))
    check = out/'check.sql'
    check.write_text(FRESH + once(check.read_text(),
        " or (select sum(jsonb_array_length(dto->'metric_rows')) from public.admissions_history where is_active)\n"
        "    is distinct from 13551::bigint\n", '') + LINKS + '\\ir preserve.sql\n')
    verify = out/'verify.sql'
    verify.write_text(once(verify.read_text(),
        "from public.admissions_history where is_active)\n      is distinct from 14691::bigint",
        "from public.admissions_history h join tmp_annual96 a on a.history_id=h.id where h.is_active)\n"
        "      is distinct from 2200::bigint").replace("jsonb_array_length(dto->", "jsonb_array_length(h.dto->"))
    install = out/'02_install.sql'
    install.write_text(once(install.read_text(), '\ncommit;',
        '\n' + inner(m9/install.name) + '\n\\ir verify.sql\n\\ir bundle_post.sql\n' + AFTER + 'commit;'))
    post = out/'03_postflight.sql'
    post.write_text(once(post.read_text(), '\nrollback;', '\n'+(m9/post.name).read_text()+'\nrollback;'))
    revoke = out/'04_withdraw.sql'
    revoke.write_text(once(revoke.read_text(), '\\ir start.sql\n',
                           '\\ir start.sql\n' + inner(m9/revoke.name) + '\n'))
    manifest = out/'SHA256SUMS'
    manifest.write_text(''.join(f'{digest(f)}  {f.name}\n' for f in sorted(out.glob('*.sql'))))
    print('manifest', digest(manifest), 'install', digest(install))


if __name__ == '__main__':
    build(*(Path(name).resolve() for name in sys.argv[1:4]))

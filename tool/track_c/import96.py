"""Generate private psql package, never connect. Usage: import96.py Additional_candidates NEW_PRIVATE_DIR.

Only append university publications to the existing private review contract.
Keep original IDs, year and source revisions, and store annual DTOs as projections.
No student identity, goal, application, result event or grade input is collected.
"""
import json
import os
import re
import sys
from collections import Counter
from hashlib import sha256
from pathlib import Path
from uuid import UUID, uuid5

from catalog_seed import compact_units, identity

ROOT = Path(__file__).resolve().parents[2]
SQL = ROOT / 'supabase/candidates/track_c/import96'
DATA = ROOT / 'data/track_c'
PINS = {
    'review_20261223': '92733065e9501b2980ef777a433d723a158d9d6b203790711306cb1137eef3c9',
    'plan_delta_20261223': '027059dffb8bc830fb0be2989834b702dc61f267e1afb6e992ed5304153bbb01',
    'outcomes_delta_20261223/knu_2025': 'e0afb5bd9ea0e7d00c8bf001b4dd715a722283b847c1b21fe14609c1ebedebb6',
    'outcomes_delta_20261223/regular_2026': 'bec2258505c12d078f9e28f3af62ab757fe27437011c995227a4cbaee0ce38f5',
    'series96': '05063aeaa0cf15a601d37b52ad620caf145eadae7849c569054797e1f874e135',
}


def check(ok, message):
    if not ok:
        raise ValueError(message)


def encode(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':'), sort_keys=True)


def reviewed(root, name, tag=None):
    raw = (root/name/'review.sql').read_bytes()
    check(sha256(raw).hexdigest() == PINS[name], name)
    if tag is None:
        return raw.decode()
    _, data, _ = raw.decode().split('$'+tag+'$')
    return json.loads(data)


def records(root):
    # Parse pinned data literals only. Never concatenate executable upstream SQL.
    for line in reviewed(root, 'review_20261223').splitlines():
        if line.startswith('insert into '):
            prefix, value = line.split(" from (select '", 1)
            kind = re.search(r"select '(\w+)'", prefix)[1]
            check(value.endswith("'::jsonb v) s;"), 'base encoding')
            yield kind, json.loads(value[:-len("'::jsonb v) s;")].replace("''", "'")), prefix[-65:-1]
    for row in reviewed(root, 'plan_delta_20261223', 'delta'):
        yield row['kind'], row['payload'], row['fingerprint']
    for row in reviewed(root, 'outcomes_delta_20261223/knu_2025', 'facts'):
        yield 'history', dict(row, university_id=row['route']['university_id']), row['route_id']
    for key, tag in [('outcomes_delta_20261223/regular_2026', 'facts'), ('series96', 'batch')]:
        for row in reviewed(root, key, tag):
            row.setdefault('route_id', str(uuid5(UUID(row['university_id']), row['group_id'])))
            yield 'history', row, row['group_id']
    for name in ['calendar_2027_pending', 'calendar_delta_2027']:
        calendar = json.loads((DATA/(name+'.json')).read_text())
        check(calendar['public'] is False and calendar['verification_status'] == 'PENDING', name)
        for src in calendar['sources']:
            fields = {k: v for k, v in src.items() if k != 'events'}
            for event in src.get('events', []):
                data = dict(fields, event=event, year=calendar['year'], verification_status='PENDING')
                yield 'calendar', data, event.get('event_key') or sha256(encode(data).encode()).hexdigest()


    new = json.loads((DATA/'expansion_ewha.json').read_text())
    raw = (root/'expansion_ewha/rows.json').read_bytes()
    check(sha256(raw).hexdigest() == new['results']['rows_sha256'], 'Ewha version')
    for r in json.loads(raw):
        yield 'history', r, r['group_id']
    calendar = new['calendar']
    check(calendar['verification_status']=='PENDING' and not new['public'], 'calendar state')
    for e in calendar['events']:
        yield 'calendar', dict(university_id=new['university_id'], event=e,
              **{k:v for k,v in calendar.items() if k!='events'}), e['event_key']
    raw = (root/'zero96/conditions.json').read_bytes()
    check(sha256(raw).hexdigest()==json.loads((DATA/'zero96.json').read_text())['private_sha256'],
          '2028 revision')
    conditions = json.loads(raw)
    for key in ('zeros','ratios'):
        for item in conditions[key]:
            check(item.get('seats') is None and not item['public'], 'unexpected quota')
            yield 'conditional_'+key, dict(item, university_id=item['group'][0]), sha256(encode(item).encode()).hexdigest()
    # Additional 2025 metrics reference existing IDs. Do not create a second route.
    for dto in long_history(root/'series96/long_history.json'):
        extra = [r for r in dto['metric_rows'] if r[0]==0 and r[4]==2]
        if extra:
            route = dto['routes'][0]
            check({r[1] for r in extra}=={'minimum_met_rate','effective_competition_ratio'}, 'extra metric')
            payload = dict(university_id=route['university_id'], route_id=route['id'],
                           year=2025, source=dto['sources'][2], public=False,
                           metrics=[dict(key=r[1],value=r[2],unit=dto['metric_units'][r[1]],
                                         status=r[3],locator=r[5:9]+[r[10]],
                                         contract=dto['comparison_contracts'][r[9]]) for r in extra])
            yield 'history_extension', payload, route['id']


def long_history(path):
    raw = path.read_bytes()
    check(sha256(raw).hexdigest()=='b10f2b71085a1cfed425ad6dc5902651c823dd048f27eb636b8a1042b560def2',
          'unreviewed projection')
    return json.loads(raw)


def projections(path, routes):
    keys = set()
    for dto in long_history(path):
        check(dto['schema_version'] == 3 and 2 <= len(dto['routes']) <= 4, 'unexpected DTO')
        first, last = dto['routes'][:2]
        uid, campus, unit = first['university_id'], first['campus'], first['unit']
        check(campus in ('서울', '국제') and first['admission_year'] == 2025
              and last['admission_year'] == 2026 and unit and all(first[k] == other[k] for other in dto["routes"] for k in
              ('campus','unit','track','university_id','phase','selection_type','applicant_scope')),
              'unverified scope')
        group = identity(uid, 'history96', campus, unit)
        for year, name, part in compact_units(dto):
            route, = part['routes']
            source_row = routes[route['id']]
            check((year, group) not in keys and source_row['university_id'] == uid
                  and source_row.get('year', source_row.get('route', {}).get('admission_year')) == year
                  and source_row.get('unit', source_row.get('route', {}).get('unit')) == name,
                  'existing key mismatch')
            keys.add((year, group))
            observations = set()
            for row in part['metric_rows']:
                revision = source_row['revision']
                if row[1] in ('minimum_met_rate','effective_competition_ratio') and year==2025:
                    revision = '230471d05c236ac0ef6ae9ef8a2b8a272d8fa3f8828bbbed87cd0c7850f3a9fd'
                check(row[1] not in observations and part['sources'][row[4]]['source_sha256'] == revision
                      and part['comparison_contracts'][row[9]]['comparison_allowed'] is False
                      and (row[3] == 'reported') == (row[2] is not None), 'unsafe projection')
                observations.add(row[1])
            check({'competition_ratio', 'recruitment_places'} <= observations, 'missing annual series')
            key = identity(uid, year, campus, None, None, name)
            yield dict(id=key, university_id=uid, campus_id=identity(uid, campus), campus=campus,
                       history_group=group, year=year, name=name, dto=part, history_id=identity(key, 'history', 1))


def emit(file, table, items):
    data = encode(items)
    check('$data96$' not in data, 'SQL delimiter')
    file.write(f'insert into {table} select * from jsonb_populate_recordset(null::{table},$data96$'
               + data + '$data96$::jsonb);\n')


def package(root, out):
    check(not any((p/'.git').exists() for p in out.parents), 'outside git only')
    os.umask(0o077)
    out.mkdir(mode=0o700)
    counts, routes = Counter(), {}
    with (out/'data.sql').open('x') as f:
        batch = []
        for kind, payload, fingerprint in records(root):
            counts[kind] += 1
            if kind == 'history_extension':
                check(payload['route_id'] in routes, 'orphan extension')
                counts['metrics'] += len(payload['metrics'])
            if kind == 'history':
                counts['metrics'] += len(payload['metrics'])
                rid = payload['route_id']
                check(rid not in routes, 'duplicate route')
                routes[rid] = payload
            batch.append(dict(kind=kind, university_id=payload['university_id'],
                              payload=payload, fingerprint=fingerprint))
            if len(batch) == 128:
                emit(f, 'tmp_review96', batch)
                batch = []
        if batch:
            emit(f, 'tmp_review96', batch)
    check(counts == dict(history=8767, metrics=53357, history_extension=51, conditional_zeros=9264, conditional_ratios=773, ratios=1439, ratio_links=91,
                         plan=27949, calendar=67), counts)
    dtos = list(projections(root/'series96/long_history.json', routes))
    check(len(dtos) == 201, 'missing projection')
    with (out/'projection.sql').open('x') as f:
        emit(f, 'tmp_annual96', dtos)
    for path in SQL.glob('*.sql'):
        (out/path.name).write_bytes(path.read_bytes())
    (out/'SHA256SUMS').write_text(''.join(
        f'{sha256(p.read_bytes()).hexdigest()}  {p.name}\n' for p in sorted(out.glob('*.sql'))))
    print(counts, 'projected metrics',sum(len(d['dto']['metric_rows']) for d in dtos))


if __name__ == '__main__':
    package(Path(sys.argv[1]).resolve(strict=True), Path(sys.argv[2]).resolve())

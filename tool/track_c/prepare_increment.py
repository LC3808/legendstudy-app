"""Generate a private, non-serving review batch from audited extracts and C0.
Usage: python3 -B tool/track_c/prepare_increment.py C0_ROOT NEW_PRIVATE_DIRECTORY
"""
from collections import Counter, defaultdict
from hashlib import sha256
from pathlib import Path
import json
import os
import re
import sys

from catalog_seed import identity

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'data/track_c'


def compact(s):
    return ''.join(s.split())


def read(path):
    return json.loads(path.read_bytes())


def track_key(r):
    return tuple(map(compact, [r['university_id'], r['region'], r['campus_label'],
                               r['phase'], r.get('scope', r.get('quota_scope')),
                               r['category'], r['track']]))


def scope_tracks(scope, candidates):
    # Accept complete lists only. Avoid splitting commas in parenthesized names.
    parts = re.split(r'(?:^|\n)(?:자연과학|공학|예체능|인문사회|의학)계열\s*:', scope)
    if parts[0].strip() or len(parts) < 2:
        return []
    index = defaultdict(list)
    for label, uid in candidates:
        index[label].append(uid)
    ids = []
    for part in parts[1:]:
        if ':' in part or re.search(r'[(（][^()（）]*,', part):
            return []
        for name in compact(part).split(','):
            if not name or len(index[name]) != 1:
                return []
            ids.append(index[name][0])
    return ids if len(set(ids)) == len(ids) else []


def plans(old, stats):
    sources = read(DATA/'monitor.json')
    installed = set()
    mapping = defaultdict(list)
    for r in read(old/'institutional_quotas_2028.json')['records']:
        k = track_key(dict(r, region=r['region_as_published'], campus_label=r['campus_as_published'],
                           category=r['selection_type']))
        installed.add((*k, compact(r['unit'])))
        mapping[k].append((compact(r['unit']), r['id']))
    for kind, source in [('plan', sources[0]), ('ratios', sources[3])]:
        audit = read(DATA/f'{kind}_scope_audit.json')
        raw = (DATA/f'{kind}_2028_pending.json').read_bytes()
        if (audit['candidate_sha256'] != sha256(raw).hexdigest()
                or audit['source_sha256'] != source['source_sha256'] or audit['year'] != 2028):
            raise ValueError('Audit revision changed')
        doc = json.loads(raw)
        passed = set(audit['passed'])
        batch = []
        for i, r in enumerate(doc['rows']):
            split = kind == 'plan' and audit['review'].get(str(i)) == ['zero_notice']
            if i not in passed and not split:
                stats[kind+'_held'] += len(r['units']) if kind == 'plan' else 1
                continue
            k = track_key(r)
            meta = dict(source=source, year=2028, document='입학전형 시행계획', campus_id=None,
                        revision=source['source_sha256'], group=k, page=r['page'], table=r['table'],
                        row=r['row'], university_id=r['university_id'])
            if kind == 'ratios':
                match = scope_tracks(r['unit_scope'], mapping[k])
                exact = bool(match)
                stats['ratio_track_links'] += len(match)
                stats['ratio_exact' if exact else 'ratio_scope_only'] += 1
                yield kind, dict(meta, record=r, fields=doc['fields'], conversion=False,
                                 track_ids=match)
                continue
            for pos, (unit, count) in enumerate(r['units']):
                if count <= 0:
                    stats['plan_held'] += 1
                    continue
                if split:
                    stats['positive_split'] += 1
                key = (*k, compact(unit))
                unit_id = identity(k[0], 2028, None, ' '.join(r['region'].split()), k[2], unit)
                batch.append((key, dict(meta, unit=unit, unit_id=unit_id, places=count,
                                        track_id=identity('plan', key), unit_index=pos,
                                        labels={a: b for a, b in r.items() if a not in ('units','total')})))
        frequency = Counter(k for k, _ in batch)
        for key, item in batch:
            if key in installed or frequency[key] > 1 or ('연세대학교' == item['labels']['university']
                    and key[-1] == '간호학과'):
                stats['plan_overlap_review'] += 1
                continue
            mapping[key[:-1]].append((key[-1], item['track_id']))
            yield kind, item


def outcomes(old, stats):
    doc = read(DATA/'outcomes_pending.json')
    base = read(old/'official_outcomes.json')
    urls = {s['url'] for s in base['sources']}
    hashes = {r['source_sha256'] for r in base['records']}
    sources = {s['id']: s for s in doc['sources']}
    def key(r):
        return (r['university_id'], r['admission_year'], compact(r['unit']), compact(r['track']))
    installed = {key(r['route']) for r in base['records']}
    repeats = Counter(key(x['route']) for x in doc['routes'].values())
    locations = set()
    for rid, x in doc['routes'].items():
        r = x['route']
        s = sources[x['source']]
        if (s['url'] in urls or s['source_sha256'] in hashes or key(r) in installed
                or repeats[key(r)] > 1):
            stats['outcome_overlap_review'] += len(x['metrics'])
            continue
        if (s['university_id'] != r['university_id'] or s['university_name'] != r['university_name']
                or s['portal_year'] != r['admission_year'] + 1 or s['campus'] != r['campus']
                or s['portal_label'] != r['university_name']+'[본교]' or not compact(r['unit'])):
            raise ValueError(rid)
        items = []
        for index, value, status, *loc in x['metrics']:
            definition = doc['definitions'][index]
            metric, unit, population, header = definition
            address = (s['source_sha256'], *loc)
            if address in locations or not ((status == 'not_disclosed' and value is None)
                    or (status == 'reported' and value is not None)):
                raise ValueError(address)
            locations.add(address)
            if (not all((metric, unit, population, header, r['track']))
                    or compact(header.split('|')[0]) != compact(r['track'])):
                stats['header_review'] += 1
                continue
            items.append(dict(definition=definition, value=value, status=status, locator=loc))
            stats[status] += 1
        if items:
            yield 'history', dict(university_id=r['university_id'], source=s, route_id=rid, route=r,
                                  metrics=items, revision=s['source_sha256'], denominator=None,
                                  comparison_allowed=False, prediction_allowed=False)


def generate(root, dest):
    if dest.resolve().is_relative_to(ROOT):
        raise ValueError('Choose a new directory outside Git')
    os.umask(0o077)
    dest.mkdir(mode=0o700)
    old = root/'data/internal_admissions'
    stats = Counter()
    table = 'admissions_private.track_c_review_20261223'
    with (dest/'review.sql').open('x') as out:
        print(f"""begin;
set local standard_conforming_strings=on;
create table {table} (
 kind text not null, university_id uuid not null references public.universities(id),
 payload jsonb not null, public_release boolean not null default false check(not public_release),
 fingerprint text not null, primary key(kind, university_id, fingerprint)
);
revoke all on {table} from public,anon,authenticated,service_role;
alter table {table} enable row level security;""", file=out)
        for group in (plans, outcomes):
            for kind, item in group(old, stats):
                raw = json.dumps(item, ensure_ascii=False, separators=(',', ':'), sort_keys=True)
                digest = sha256(raw.encode()).hexdigest()
                print(f"insert into {table}(kind,university_id,payload,fingerprint) "
                      f"select '{kind}', (v->>'university_id')::uuid,v,'{digest}' from "
                      "(select '"+raw.replace("'", "''")+"'::jsonb v) s;", file=out)
                stats[kind] += 1
        print(f"""do $check$
begin
 if exists(select from {table} b join public.universities u on b.university_id=u.id
           where u.is_active is not true)
 or has_table_privilege('authenticated','{table}','select')
 or has_table_privilege('anon','{table}','select')
 or (select count(*) from {table}) <> {stats['plan']+stats['ratios']+stats['history']}
 then raise exception 'CHECK_REVIEW_SCOPE'; end if;
end $check$;
commit;""", file=out)
    print(dict(stats))


if __name__ == '__main__':
    generate(*map(Path, sys.argv[1:]))

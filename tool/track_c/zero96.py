"""Classify previously held 2028 zeros. No serving writes or confirmed seats.
Usage: python -B tool/track_c/zero96.py C0_ROOT PRIVATE_PDFS PRIVATE_BATCHES NEW_DIR
"""
from collections import Counter, defaultdict
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import sys

import pdfplumber
from plan_delta import BASE, link, require
from prepare_increment import DATA, compact, identity, read, track_key

CARRY = 'REGULAR_IF_EARLY_UNFILLED'
RULE = 'adiga-2028-summary-1:p3:v1'
PLAN = '51b01215ae6492fef4872d55b696a535dc454ecd0a99a305f61d3e59ab64e87d'


def classify(phase, scope, total, values):
    require(values and all(type(x) is int and x >= 0 for x in values)
            and 0 in values and type(total) is int and sum(values) == total,
            'not an audited zero row')
    require(scope in ('정원내', '정원외'), scope)
    if re.fullmatch(r'정시\([가나다]\)', phase):
        if total == 0:
            return CARRY
        return 'REGULAR_MIXED_' + scope
    require(phase == '수시', phase)
    return ('EARLY_MIXED_' if total else 'EARLY_UNASSIGNED_') + scope


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def review_zeros(archive):
    plan = DATA/'plan_2028_pending.json'
    doc = read(plan)
    audit = read(DATA/'plan_scope_audit.json')
    pdf = archive/(PLAN+'.pdf')
    require(PLAN == digest(pdf) == doc['source_sha256'] == audit['source_sha256']
            and digest(plan) == audit['candidate_sha256'] and doc['year'] == 2028, 'revision')
    with pdfplumber.open(pdf) as src:
        legend = compact(src.pages[2].extract_text())
        require(all(t in legend for t in ('모집단위별모집인원(합계):0',
                     '미충원인원이발생한경우,정시모집으로이월', '총모집인원이제시된정원외전형')),
                'source legend')
    rows = []
    inactive = 0
    for index, issues in audit['review'].items():
        r = doc['rows'][int(index)]
        if 'inactive_university' in issues:
            inactive += len(r['units'])
            continue
        if 'zero_notice' not in issues:
            continue
        # Institution and merged-campus exceptions were scoped in plan_delta.
        require(set(issues) <= {'zero_notice','campus','institution'}, issues)
        if 'campus' in issues:
            require(r['page'] == 297 and r['row'] in (14,15,18)
                    and compact(r['campus_label']) == '제2캠퍼스', 'merged campus')
        if 'institution' in issues:
            require((r['page'], r['university']) in {
                (149,'동신대학교'), (163,'목포가톨릭대학교'),
                (291,'조선대학교'), (292,'조선대학교')}, 'previous resolution')
        kind = classify(r['phase'], r['quota_scope'], r['total'], [v for _,v in r['units']])
        group = track_key(r)
        for i, (unit, value) in enumerate(r['units']):
            if value != 0:
                continue
            rows.append(dict(group=group, unit=unit, raw=0, seats=None, total=r['total'],
                             page=r['page'], table=r['table'], row=r['row'], unit_index=i,
                             classification=kind, rule=RULE, revision=PLAN, public=False))
    require(inactive == 328 and len(rows) == 9264, 'baseline scope')
    return rows


def prior_index(c0, batches):
    units = defaultdict(list)
    for r in read(c0/'data/internal_admissions/institutional_quotas_2028.json')['records']:
        group = track_key(dict(r,region=r['region_as_published'],campus_label=r['campus_as_published'],
                               category=r['selection_type']))
        units[group].append((compact(r['unit']), r['id']))
    base = batches/'review_20261223/review.sql'
    delta = batches/'plan_delta_20261223/review.sql'
    require(digest(base) == BASE and digest(delta) == read(DATA/'plan_delta_2028.json')['sql_sha256'],
            'unrecognized private SQL revision')
    pending, active_ids = {}, set()

    def add(fp, item):
        if 'track_id' in item:
            units[tuple(item['group'])].append((compact(item['unit']), item['track_id']))
        elif item['track_ids']:
            active_ids.update(item['track_ids'])
            if 'base_fingerprint' in item:
                del pending[item['base_fingerprint']]
        else:
            pending[fp] = item

    for line in base.open():
        if "select 'history'," in line:
            break
        if "select 'plan'," not in line and "select 'ratios'," not in line:
            continue
        before, data = line.split(" from (select '", 1)
        add(before.split("'")[-2], json.loads(data.split("'::jsonb v)")[0].replace("''", "'")))
    for change in json.loads(delta.read_text().split('$delta$')[1]):
        add(change['fingerprint'], change['payload'])
    require(len(pending) == 773 and len(active_ids) == 3305, 'baseline links')
    return units, pending, active_ids


def proposals(rows, units, pending, active_ids):
    # Only fully mapped lists whose *entire group* is conditional. No ordinary
    # track/route ID is allocated for a seat count that has yet to be announced.
    groups = defaultdict(list)
    for z in rows:
        groups[z['group']].append(z)
    candidates = {}
    for key, entries in groups.items():
        if units.get(key) or any(x['classification'] != CARRY for x in entries):
            continue
        if len({compact(x['unit']) for x in entries}) != len(entries):
            continue
        for x in entries:
            x['conditional_id'] = identity('conditional', PLAN, x['page'], x['table'],
                                           x['row'], x['unit_index'])
            require(x['conditional_id'] not in active_ids, 'existing mapping')
        candidates[key] = [(compact(x['unit']), x['conditional_id']) for x in entries]
    proposed = {}
    for fp, item in pending.items():
        key = tuple(item['group'])
        if key not in candidates:
            continue
        require(track_key(item['record']) == key, 'record identity')
        ids = link(item['record']['unit_scope'], candidates[key])
        if ids:
            proposed[fp] = ids
    counts = Counter(uid for ids in proposed.values() for uid in ids)
    return {fp: ids for fp, ids in proposed.items() if all(counts[i] == 1 for i in ids)}


def extra_fields(archive, pending):
    """Read previously uncaptured fields only for the 773 pending rows."""
    source = read(DATA/'monitor.json')[3]
    pdf = archive/(source['source_sha256'] + '.pdf')
    require(digest(pdf) == source['source_sha256'], '4-4 revision')
    pages = defaultdict(list)
    for fp, item in pending.items():
        require(item['revision'] == source['source_sha256'], 'row revision')
        pages[item['page']].append((fp, item))
    with pdfplumber.open(pdf) as doc:
        for page, targets in sorted(pages.items()):
            p = doc.pages[page-1]
            tables = p.find_tables()
            words = p.extract_words()
            for fp, item in targets:
                t = tables[item['table']]
                if not hasattr(t, 'grid'):
                    t.grid = t.extract()
                header = [compact(v or '') for v in t.grid[1]]
                require(header[13:20] == ['영어','탐구','','제2외국어/한문','한국사',
                                          '반영영역수','세부내용'], (page, header))
                pos = item['row']
                row = t.grid[pos]
                require(compact(row[7]) == compact(item['record']['unit_scope']), 'locator')

                def column(i):
                    if i == 19 and row[i] is None:
                        # Right edge open in print. Require both horizontal
                        # boundaries to span the detail column of this row.
                        left, _, right, _ = t.rows[1].cells[19]
                        _, top, _, bottom = t.rows[pos].cells[7]
                        if not all(any(e['x0'] <= left + 0.5 and e['x1'] >= right - 0.5
                                       and abs(e['top'] - y) < 0.5 for e in p.horizontal_edges)
                                   for y in (top, bottom)):
                            return None, None
                        text = ' '.join(w['text'] for w in words if left <= w['x0'] < right
                                        and top <= (w['top']+w['bottom'])/2 < bottom)
                        return text, pos
                    # Follow a vertically merged cell only within this physical table.
                    if row[i] is not None:
                        return row[i], pos
                    y = t.rows[pos].cells[7][1]
                    match = [(r[i], j) for j, r in enumerate(t.grid[:pos])
                             if (box := t.rows[j].cells[i]) and box[1] <= y < box[3]
                             and abs(box[0] - t.rows[1].cells[i][0]) < 0.5]
                    return match[0] if len(match) == 1 else (None, None)

                fields = {}
                for name, i in [('english_percent',13),('history_percent',17),
                                ('inquiry_subjects',15),('area_count',18),('details',19)]:
                    v, j = column(i)
                    fields[name] = dict(raw=v or None, source_row=j, column=i)
                yield fp, fields
            p.close()


def conditions(detail, inquiry):
    from decimal import Decimal
    s = compact(detail or '')
    facts = {}
    if s == '한국사가산점미적용':
        facts['history_bonus'] = 'not_applied'
    if s == 'o한국사등급점수-1~5등급:10점,6등급:9점,7등급:8점,8등급:7점,9등급:0점':
        facts['history_points_by_grade'] = [10,10,10,10,10,9,8,7,0]
    if '영어영역및한국사는등급에따라점수를부여함' in s:
        facts['english_and_history'] = 'grade_points'
    if '한국사응시필수' in s:
        facts['history_required'] = True
    if '이수학점의3%가산적용' in s and '수학교과,과학교과진로선택과목' in s:
        facts['math_science_career_credit_bonus_percent'] = 3
    if '가산점을포함한환산점수기준' in s and '탐구영역상위1개과목선택반영' in s:
        facts['inquiry_selection'] = 'best_one_after_bonus'
    if '탐구영역은대학자체변환표준점수활용' in s:
        facts['inquiry_transform'] = 'institution_specific_table_required'
    if '영어영역은대학자체변환표준점수활용' in s:
        facts['english_transform'] = 'institution_specific_table_required'
    split = re.fullmatch(r'(?:탐구영역(?:은|반영비율:)?)?통합사회(\d+(?:\.\d+)?)%[,/]'
                         r'통합과학(\d+(?:\.\d+)?)%(?:반영)?', s)
    if split and inquiry and sum(map(Decimal, split.groups())) == Decimal(inquiry):
        facts['inquiry_percent'] = dict(zip(['통합사회','통합과학'], split.groups()))
    return facts


def package(rows, pending, links, fields, dest):
    require(set(pending) == set(fields), 'field coverage')
    seen = set()
    for z in rows:
        key = (z['page'],z['table'],z['row'],z['unit_index'])
        require(key not in seen and z['seats'] is None and not z['public'], 'source identity')
        seen.add(key)
    details = []
    counts = Counter()
    for fp, f in fields.items():
        item = pending[fp]
        info = conditions(f['details']['raw'], item['record']['percentages'][3])
        if info:
            counts.update(info.keys())
        details.append(dict(base_fingerprint=fp, group=item['group'], page=item['page'],
                            table=item['table'], row=item['row'], revision=item['revision'],
                            fields=f, conditions=info, conditional_ids=links.get(fp, []),
                            conversion=False, public=False))
    supplement = dict(year=2028, document='입학전형 시행계획', public=False, conversion=False,
                      zeros=rows, ratios=details)
    require(not any((p/'.git').exists() for p in [dest, *dest.parents]), 'outside Git only')
    dest.mkdir(mode=0o700)
    result = dest/'conditions.json'
    result.write_text(json.dumps(supplement,ensure_ascii=False,sort_keys=True,separators=(',',':')))
    summary = dict(year=2028,kind='시행계획',rule=RULE,sources=[read(DATA/'monitor.json')[i] for i in (0,3)],
                   zero_classes=Counter(z['classification'] for z in rows),
                   held=sum(z['classification'] != CARRY for z in rows),
                   additional_confirmed_seats=0, inactive_separate=dict(plan=328,ratios=15),
                   ratio_rows=len(pending), conditional_rows=len(links),
                   conditional_links=sum(map(len, links.values())),
                   institutions=len({pending[fp]['university_id'] for fp in links}),
                   scope_only=len(pending)-len(links), conditions=counts,
                   detail_texts=sum(bool(f['details']['raw']) for f in fields.values()),
                   rows_with_structured_rules=sum(bool(x['conditions']) for x in details),
                   private_sha256=digest(result), public=False, conversion=False)
    print(json.dumps(summary,ensure_ascii=False,indent=2))


if __name__ == '__main__':
    os.umask(0o077)
    root, archive, batches, dest = (Path(p).resolve() for p in sys.argv[1:])
    rows = review_zeros(archive)
    units, pending, used = prior_index(root, batches)
    links = proposals(rows, units, pending, used)
    package(rows, pending, links, dict(extra_fields(archive,pending)), dest)

"""Check existing candidate locators only. Never writes to release SQL or downloads files."""
from collections import Counter, defaultdict
from decimal import Decimal
from hashlib import sha256
import json
from pathlib import Path
import re
import sys
import pdfplumber

BASE = Path(__file__).resolve().parents[2]
DATA = BASE / 'data/track_c'


def compact(value):
    return re.sub(r'\s+', '', value or '')


def check(doc, name, region, campus, raw, ratio, parse_units):
    errors = []
    if name != doc['university'] or compact(region) != compact(doc['region']):
        errors.append('institution')
    if not campus or compact(campus) != compact(doc['campus_label']):
        errors.append('campus')
    for i, key in enumerate(('phase','scope' if ratio else 'quota_scope','category','track'),3):
        if not compact(raw[i]) or compact(doc[key]) != compact(raw[i]):
            errors.append(key)
    if not re.fullmatch(r'정시\([가나다]\)' if ratio else r'수시|정시\([가나다]\)', doc['phase']):
        errors.append('round')
    if ratio:
        if compact(raw[7]) != compact(doc['unit_scope']) or compact(raw[8]) != compact(doc['metric']):
            errors.append('scope_or_metric')
        if [raw[i] or None for i in (9,11,13,14,16,17)] != doc['percentages'] or sum(
                Decimal(v or '0') for v in doc['percentages']) != 100:
            errors.append('weight')
    else:
        if parse_units(raw[7]) != [tuple(u) for u in doc['units']] or sum(v for k,v in doc['units']) != doc['total']:
            errors.append('quota')
        if any(not v for _,v in doc['units']):
            errors.append('zero_notice')
    return errors


def verify(root, archive, kind):
    sys.path.insert(0, str(root/'tool/internal_admissions'))
    from import_institutional_quotas import parse_units
    ratio = kind == 'ratios'
    packet = json.loads((DATA/f'{kind}_2028_pending.json').read_text())
    source = json.loads((root/'data/internal_admissions/institutional_adiga_sources.json').read_text())['sources'][3 if ratio else 0]
    digest = source['source_sha256']
    pdf = archive/(digest+'.pdf')
    if sha256(pdf.read_bytes()).hexdigest() != digest or packet['year'] != 2028 or '2028' not in source['title'] or digest != (packet['source'] if ratio else packet)['source_sha256']:
        raise ValueError('Source mismatch')
    groups = defaultdict(dict)
    for index, rec in enumerate(packet['rows']):
        groups[rec['page']][rec['table'],rec['row']] = (index,rec)
    registry = (BASE/'supabase/candidates/track_c/registry.sql').read_text()
    ids = dict(re.findall(r"\('([0-9a-f-]{36})','([^']+)'",registry))
    active = {v['id'] for v in json.loads((DATA/'members_pending.json').read_text())['members'].values()
              if v['status']=='active'}
    out = dict(kind=kind, source_sha256=digest, public=False, year=2028,
               candidate_sha256=sha256((DATA/f'{kind}_2028_pending.json').read_bytes()).hexdigest(),
               source_scope_only=True, campus_mapping='NOT_INFERRED', passed=[], review={})
    counts = Counter()
    with pdfplumber.open(pdf) as book:
        for n, targets in groups.items():
            page = book.pages[n-1]
            words = page.extract_words()
            tables = page.find_tables()
            for (ti,ri),(index,rec) in targets.items():
                if ids.get(rec['university_id']) != rec['university']:
                    raise ValueError('UUID mismatch')
                t = tables[ti]
                cells = t.rows[ri].cells
                # Resolve the containing region/campus box at this exact row, including merged cells.
                middle = (cells[7][1]+cells[7][3])/2
                def covering(col):
                    return next((r.cells[col] for r in t.rows if r.cells[col] and
                                 r.cells[col][1] <= middle < r.cells[col][3]), None)
                def text(box):
                    a,b,c,d = box
                    return ''.join(w['text'] for w in words if a <= (w['x0']+w['x1'])/2 < c and b <= (w['top']+w['bottom'])/2 < d)
                box, cb = covering(1), covering(2)
                if not box or not cb:
                    errors = ['merged_scope']
                else:
                    name = text((35,box[1],box[0],box[3]))
                    if not hasattr(t,'checked_rows'):
                        t.checked_rows = t.extract()
                    errors = check(rec,name,text(box),text(cb),t.checked_rows[ri],ratio,parse_units)
                if rec['university_id'] not in active:
                    errors.append('inactive_university')
                size = 1 if ratio else len(rec['units'])
                if errors:
                    out['review'][index] = errors
                    counts['review'] += size
                else:
                    out['passed'].append(index)
                    counts['passed'] += size
            page.close()
    assert len(out['passed'])+len(out['review']) == len(packet['rows'])
    out['counts'] = dict(counts)
    print(kind,counts,Counter(e for reasons in out['review'].values() for e in reasons),flush=True)
    (DATA/f'{kind}_scope_audit.json').write_text(json.dumps(out,indent=1)+'\n')


if __name__ == '__main__':
    for kind in ('plan','ratios'):
        verify(Path(sys.argv[1]), Path(sys.argv[2]), kind)

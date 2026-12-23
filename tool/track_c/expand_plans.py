"""Extract additional 2028 plan rows only. No publication or campus inference."""
import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import re
import sys

import pdfplumber


def extract(root, pdf):
    sys.path.insert(0, str(root / 'tool/internal_admissions'))
    from import_institutional_quotas import parse_units, SHA
    baseline = json.loads((root / 'data/internal_admissions/institutional_quotas_2028.json').read_text())
    if sha256(pdf.read_bytes()).hexdigest() != SHA:
        raise ValueError('Review changed source')
    existing = {x['locator']['pdf_page'] for x in baseline['records']}
    registry = (Path(__file__).resolve().parents[2] / 'supabase/candidates/track_c/registry.sql').read_text()
    schools = {name: uid for uid, name in re.findall(r"\('([0-9a-f-]{36})','([^']+)'", registry)}
    rows = []
    exceptions = Counter()
    with pdfplumber.open(pdf) as doc:
        for page_no, page in enumerate(doc.pages, 1):
            if page_no < 5 or page_no in existing:
                continue
            words = page.extract_words()

            def column(box, left, right):
                return ''.join(w['text'] for w in words if left <= w['x0'] < right
                               and box[1] <= (w['top'] + w['bottom']) / 2 < box[3])

            for ti, table in enumerate(page.find_tables()):
                data = table.extract()
                if data[0] != ['대학명','지역','캠퍼스','모집시기','정원구분','전형유형','전형명','모집단위별 모집인원','합계']:
                    continue
                scope = None
                for ri, row in enumerate(data[1:], 1):
                    cells = table.rows[ri].cells
                    if row[1]:
                        scope = None
                        if row[1] != '소계' and row[2]:
                            name = column(cells[1], 40, 88)
                            if name in schools:
                                scope = (schools[name], name, row[1].replace('\n',' '), row[2].replace('\n',''))
                    if not row[7]:
                        continue
                    if not scope or not all(row[3:7]):
                        exceptions['scope'] += 1
                        continue
                    if not row[3].startswith(('수시', '정시')):
                        exceptions['other_phase'] += 1
                        continue
                    total = column(cells[7], cells[7][2], 825).replace(',', '')
                    try:
                        units = parse_units(row[7])
                    except ValueError:
                        exceptions['parse'] += 1
                        continue
                    if not total.isdecimal() or sum(v for _, v in units) != int(total):
                        exceptions['total'] += 1
                        continue
                    if any(not k.strip() for k,v in units) or len(dict(units)) != len(units):
                        exceptions['ambiguous'] += 1
                        continue
                    rows.append(dict(page=page_no, table=ti, row=ri, university_id=scope[0],
                                     university=scope[1], region=scope[2], campus_label=scope[3],
                                     phase=row[3], quota_scope=row[4], category=row[5].replace('\n',''),
                                     track=row[6].replace('\n',''), total=int(total), units=units))
            page.close()
    return dict(source_id='adiga-2028-summary-1', source_sha256=SHA, year=2028,
                kind='시행계획', data_as_of=baseline['data_as_of'], published_on=baseline['published_on'],
                checked_on='2026-12-23', status='PENDING_UNIVERSITY_REVIEW', public=False,
                campus_mapping='UNKNOWN', zero='Published zero does not imply no recruitment',
                excluded_rows=exceptions, rows=rows)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    for arg in ('source', 'pdf', 'out'):
        parser.add_argument('--'+arg, type=Path, required=True)
    args = parser.parse_args()
    result = extract(args.source, args.pdf)
    with args.out.open('x') as out:
        out.write(json.dumps(result, ensure_ascii=False, separators=(',', ':')).replace('},{"page":','},\n{"page":')+'\n')
    print(len(result['rows']), result['excluded_rows'])

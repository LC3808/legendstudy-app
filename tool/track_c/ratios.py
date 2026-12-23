"""Review queue for explicit 2028 regular-admission percentage rows, no score conversion."""
from pathlib import Path
import sys
import hashlib
import re
import json
from decimal import Decimal

import pdfplumber


def extract(path):
    base = Path(__file__).resolve().parents[2]
    source = json.loads((base / 'data/track_c/monitor.json').read_text())[3]
    if hashlib.sha256(path.read_bytes()).hexdigest() != source['source_sha256']:
        raise ValueError('Changed 4-4 source')
    names = {r['university']: r['university_id'] for r in
             json.loads((base / 'data/track_c/plan_2028_pending.json').read_text())['rows']}
    records = []
    with pdfplumber.open(path) as pdf:
        for n, page in enumerate(pdf.pages[4:], 5):
            words = page.extract_words()
            for ti, table in enumerate(page.find_tables()):
                rows = table.extract()
                if len(rows)<3 or rows[1][9:19] != ['국어', None, '수학', None, '영어', '탐구', None,
                                                   '제2외국어/\n한문', '한국사', '반영\n영역수']:
                    continue
                name = None
                for ri, row in enumerate(rows[2:], 2):
                    if row[1]:
                        box = table.rows[ri].cells[1]
                        name = ''.join(w['text'] for w in words if 35 <= w['x0'] < box[0]
                                       and box[1] <= (w['top']+w['bottom'])/2 < box[3])
                        region, campus = row[1:3]
                    if name not in names or not campus or not all(row[3:9]) or not row[3].startswith('정시'):
                        continue
                    values = [row[i] for i in (9,11,13,14,16,17)]
                    if not all(v == '' or (v and re.fullmatch(r'\d+(?:\.\d+)?',v)) for v in values):
                        continue
                    if sum(Decimal(v or '0') for v in values) != 100:
                        continue
                    records.append(dict(page=n, table=ti, row=ri, university_id=names[name], university=name,
                                        region=region, campus_label=campus, phase=row[3], scope=row[4],
                                        category=row[5], track=row[6], unit_scope=row[7], metric=row[8],
                                        percentages=[v or None for v in values]))
            page.close()
    return dict(source=source, year=2028, kind='시행계획', status='PENDING_UNIVERSITY_REVIEW',
                public=False, conversion=False, checked_on='2026-12-23',
                fields=['국어','수학','영어','탐구','제2외국어/한문','한국사'], rows=records)


if __name__ == '__main__':
    data = extract(Path(sys.argv[1]))
    with Path(sys.argv[2]).open('x') as f:
        f.write(json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('},{"page":','},\n{"page":')+'\n')
    print(len(data['rows']), len({r['university_id'] for r in data['rows']}))

"""Offline checks for extra.json against immutable, non-redistributable originals.

Run from the APP root with lxml and pypdfium2. Never fetch sources or export text.
"""
import argparse
import hashlib
import json
import re
from decimal import Decimal
from functools import lru_cache
from pathlib import Path

import lxml.html
import pypdfium2

ROOT = Path(__file__).resolve().parents[2]
RULES = ROOT / 'data/track_d/extra.json'


def verify(condition, detail):
    if not condition:
        raise ValueError(detail)


def numbers(text):
    return tuple(Decimal(n) for n in re.findall(r'-?\d+(?:\.\d+)?', text))


def portal_tables(html):
    """Read horizontal rows including colspans, and the vertical Hanyang grid."""
    for table in html.xpath('//table'):
        columns = []
        grade_range = '1~4등급' in ''.join(table.text_content().split())
        for tr in table.xpath('./tr|./tbody/tr'):
            cells = []
            for td in tr.xpath('./td|./th'):
                content = ''.join(''.join(td.itertext()).split())
                if content in ('만점', '감점없음'):
                    content = '0'
                cells.extend([content] * int(td.get('colspan', 1)))
            if len(cells) >= 9:
                row = numbers(' '.join(cells[-9:]))
                # HUFS prints positive amounts under a deduction heading.
                yield tuple(-v for v in row) if cells[0] == '감점점수' else row
            if grade_range and len(cells) == 7 and cells[0] == '점수':
                yield numbers(' '.join([cells[1]] * 3 + cells[1:]))
            if len(cells) == 7 and cells[0] == str(len(columns) + 1):
                columns.append(cells)
        if len(columns) == 9:
            for column in zip(*columns):
                yield numbers(' '.join(column))


@lru_cache(maxsize=None)
def read_source(path, digest):
    raw = path.read_bytes()
    verify(hashlib.sha256(raw).hexdigest() == digest, path.name)
    return raw


@lru_cache(maxsize=None)
def read_guide(path, digest, pages):
    document = pypdfium2.PdfDocument(read_source(path, digest))
    try:
        return '\n'.join(document[p - 1].get_textpage().get_text_bounded()
                         for p in pages if p > 0)
    finally:
        document.close()


def guide_tables(text):
    for line in text.splitlines():
        row = numbers(line)
        yield row
        # Merged 1–4 history grade cell in the Cheonan and Soongsil guides.
        if '한국사 영역 등급별 가산점' in line and len(row) == 6:
            yield (row[0],) * 3 + row
        if '감점 없음' in line and len(row) == 5:
            yield (Decimal(0),) * 4 + row


def check_minimum(rule, text):
    group = rule['minimum']
    verify(group['areas'] == ['ko','math','en','inq'] and not group['required'],
           rule['id'])
    text = re.sub(r'\s+', '', text)
    track = rule['track'].replace(' ', '')
    verify(track in text, rule['id'] + ' track')
    pattern = rf"국어,수학,영어,.{{1,20}}중{group['count']}개영역(?:등급)?합{group['limit']}(?:등급)?이내"
    # Bind each cutoff to the adjacent source heading. Multiple cutoffs
    # for different departments can occur in the same university document.
    scope = {
        '인문계·자유전공(A)·미래융합전공(A)': '인문계,자유전공(A),미래융합전공(A)▶',
        '인문·자연계열': '인문계열/자연계열:',
        '해당 전형 모집단위': '수능최저학력기준적용※※',
        '인문계열': '인문',
        '자연계열(의예과 제외)': '자연(의예과외)',
        '의예과': '자연(의예과)',
    }[rule['scope']]
    verify(re.search(re.escape(scope) + pattern, text), rule['id'] + ' minimum')
    if group['inquiry'] == 'floor':
        verify('과학탐구는2개과목평균(소수점절사)' in text and rule['scope']=='의예과',
               rule['id'] + ' inquiry')
    else:
        verify(group['inquiry']=='best' and
               re.search(r'상위1개?과목|사회/과학탐구\(1과목\)', text),
               rule['id'] + ' inquiry')


def main(private):
    previous = private / 'TrackC_20261223'
    current = private / 'TrackD_20261224'
    registry = (ROOT / 'supabase/candidates/track_c/registry.sql').read_text()
    ids = {n: u for u, n in re.findall(r"\('([0-9a-f-]{36})','([^']+)'", registry)}
    codes = dict(re.findall(r'<label for="UNI_(\d+)">\s*([^<\s]+)',
                            (previous/'univ.html').read_text()))
    rules = json.loads(RULES.read_text())
    seen = set()
    for rule in rules:
        key = rule['id']
        source = rule['source']
        name = rule['university']
        verify(ids[name] == rule['university_id'] and rule['year'] == 2027, key)
        scope = tuple(rule[x] for x in ('university_id','campus','year','phase','track','scope'))
        verify(scope not in seen and key not in seen, key)
        seen.update((key,scope))
        if rule['stage'] == 'guide':
            code = key.split('-')[2]
            path = (previous / {'19':'snu27.pdf','69':'korea27.pdf'}[code]
                    if code in {'19','69'} else current / (code+'27.pdf'))
            verify(source['pages'] and min(source['pages']) > 0, key)
            verify(re.match(r'https://[a-z0-9.-]+\.ac\.kr/', source['url']), key)
            text = read_guide(path, source['sha256'], tuple(source['pages']))
            tables = set(guide_tables(text))
        else:
            verify(rule['stage'] == 'portal' and source['section'], key)
            code = key.split('-')[2].zfill(7)
            path = previous / (code+'-2027.html')
            page = read_source(path, source['sha256']).decode()
            verify(codes[code]==name+'[본교]' and 'name="searchSyr" value="2027"' in page
                   and source['url'].startswith('https://www.adiga.kr/ucp/')
                   and source['url'].endswith('searchSyr=2027&unvCd=' + code), key)
            block = '31' if rule['phase'] == '수시' else '41'
            html = lxml.html.fromstring(page.split('id="con_'+block+'"')[1].split('</html>')[0])
            if rule.get('minimum'):
                check_minimum(rule, html.text_content())
                continue
            tables = set(portal_tables(html))
        verify('english' in rule, key)
        for field in ('english', 'history'):
            if field not in rule:
                continue
            values = rule[field]
            verify(len(values) == 9 and values == sorted(values, reverse=True), key)
            # Seoul National and Korea list amounts to subtract, without minus signs.
            direction = -1 if rule['stage'] == 'guide' and code in {'19','69'} else 1
            verify(tuple(direction * Decimal(str(x)) for x in values) in tables, key + ' ' + field)
    print(f"Verified {len(rules)} rules from {len({r['source']['sha256'] for r in rules})} originals")


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--private', type=Path, default=Path.home()/'LegendStudy_Private')
    main(parser.parse_args().private)

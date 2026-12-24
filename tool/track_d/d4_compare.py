"""Source-year comparisons against pinned Track C records, with no write to LAB.

Only the applicant's original official score for exactly that historical basis
is comparable. Never project a current or assumed score into these tables.
"""
from collections import defaultdict
from functools import lru_cache
from hashlib import sha256
import html
import json
from pathlib import Path
import re

from audit import PREVIOUS, rows
from build import ROOT, digest
from rules import field

REV = 'd-20261224.4'
# Explicit school code, campus and address in each portal snapshot. The admission
# year, not the portal edition, selects the transcript component maximum.
SCOPE = {
    # school, main address, campus (None = per-table or per-unit only), 2023/24/25
    5: ('경북대학교', '대구광역시북구', None, (None, 500, None)),
    14: ('부산대학교', '부산광역시금정구', None, (100, 80, 80)),
    40: ('서울시립대학교', '서울특별시동대문구', '서울', (1000, 1000, 1000)),
    52: ('건국대학교', '서울특별시광진구', '서울', (1000, 1000, 700)),
    69: ('고려대학교', '서울특별시성북구', '서울', (80, 80, 80)),
    78: ('국민대학교', '서울특별시성북구', '서울', (1000, 1000, None)),
    100: ('동국대학교', '서울특별시중구', '서울', (None, None, None)),
    120: ('서강대학교', '서울특별시마포구', '서울', (900, 900, 900)),
    143: ('숭실대학교', '서울특별시동작구', '서울', (100, 100, 100)),
    163: ('이화여자대학교', '서울특별시서대문구', '서울', (800, 800, 800)),
    # The 2025 Inha result table displays two formula years. Do not collapse them.
    169: ('인하대학교', '인천광역시미추홀구', '인천', (1000, 1000, None)),
    192: ('한국외국어대학교', '서울특별시동대문구', None, (None, None, 200)),
    203: ('한양대학교', '서울특별시성동구', '서울', (1000, 1000, 900)),
}

# Office location / unchanged unit names only. These secondary references
# supply no score, admission quota, eligibility or formula for a different year.
LOCATIONS = {
    5: dict(title='경북대 2024 학과사무실 위치 · 인쇄 22~23쪽', pages=[12],
            url='https://en.knu.ac.kr/download/gra_guide_kr2024-2.pdf',
            sha256='271fa8ba4da50483e2508a29c12e166eeb1ccc6145b700254a680b68ae499c48'),
    14: dict(title='부산대 2027 수시모집요강 · 모집단위 소재지만 확인', pages=[16, 17, 18],
             url='https://go.pusan.ac.kr/down/mojib/RF%280%29_260611154120.pdf',
             sha256='9dad1ad962e1133d92ee69ca5dc506bd68b58b2d8f7c486ddbd233a2aa5ab3d5'),
}
UNITS = {
    5: {
        '대구': """국어국문학과 영어영문학과 사학과 철학과 불어불문학과 독어독문학과 중어중문학과 고고인류학과
        일어일문학과 한문학과 노어노문학과 정치외교학과 사회학과 지리학과 심리학과 문헌정보학과 사회복지학부
        미디어커뮤니케이션학과 수학과 물리학과 화학과 생명공학부 생물학과 지구시스템과학부 통계학과 경제통상학부
        경영학부 금속재료공학과 신소재공학과 기계공학부 응용화학과 화학공학과 건축학부(건축학전공) 건축학부(건축공학전공)
        고분자공학과 토목공학과 섬유시스템공학과 환경공학과 에너지공학부 전자공학부 전기공학과 응용생명과학부 식물의학과
        식품공학부 산림과학ㆍ조경학부 원예과학과 농업토목공학과 스마트생물산업기계공학과 바이오섬유소재학과
        식품자원경제학과 역사교육과 아동학부 의류학과 식품영양학과 행정학부""".split(),
        '상주': """식물자원학과 산림생태보호학과 곤충생명과학과 관광학과 축산학과 동물생명공학과 말/특수동물학과
        건설방재공학과 환경안전공학과 정밀기계공학과 자동차공학부 소프트웨어학과 식품외식산업학과 나노신소재공학과
        에너지화학공학과 위치정보시스템학과 스마트플랜트공학과 섬유패션디자인학부(섬유공학전공)""".split(),
    },
    14: {
        '부산': """국어국문학과 중어중문학과 일어일문학과 영어영문학과 불어불문학과 독어독문학과 노어노문학과
        한문학과 언어정보학과 사학과 철학과 고고학과 행정학과 정치외교학과 사회복지학과 사회학과 심리학과
        문헌정보학과 미디어커뮤니케이션학과 수학과 물리학과 화학과 생명과학과 미생물학과 분자생물학과 지질환경과학과
        해양학과 대기환경과학과 기계공학부 고분자공학과 유기소재시스템공학과 화공생명공학과 환경공학과 재료공학부
        전기전자공학부(전기공학전공) 전기전자공학부(전자공학전공) 전기전자공학부(반도체공학전공) 건축학과 건축공학과
        도시공학과 사회기반시스템공학과 항공우주공학과 국어교육과 영어교육과 교육학과 유아교육과 특수교육과
        일반사회교육과 역사교육과 지리교육과 윤리교육과 수학교육과 물리교육과 화학교육과 생물교육과 지구과학교육과
        무역학부 경제학부 국제학부 관광컨벤션학과 공공정책학부 경영학과 의류학과 식품영양학과 실내환경디자인학과
        아동가족학과 스포츠과학과 예술문화영상학과 통계학과 약학부""".split(),
        '밀양': """원예생명과학과 식품공학과 생명환경화학과 바이오소재과학과 바이오산업기계공학과 IT응용공학과
        바이오환경에너지학과 조경학과 식품자원경제학과""".split(),
        '양산': ['간호학과', '의예과'],
    },
}


def compact(text):
    return re.sub(r'\s+', '', html.unescape(re.sub('<[^>]+>', '', text))).replace('\0', '')


@lru_cache(maxsize=4)
def snapshot(code, year, checksum):
    path = PREVIOUS.parent.parent / f'{code:07d}-{year+1}.html'
    assert digest(path) == checksum
    text = path.read_text()
    flat = compact(text)
    assert '주소' + SCOPE[code][1] in flat and f'{year}학년도' in flat
    return text, [x.start() for x in re.finditer(r'<table\b', text, re.I)]


@lru_cache(maxsize=8)
def table_cells(code, year, checksum, section, table):
    text, starts = snapshot(code, year, checksum)
    start = starts[table]
    end = re.compile(r'</table', re.I).search(text, start).start()
    prefix = text[:start]
    assert prefix.rfind(f'id="{section}"') >= 0
    if code == 192:
        campus = {28: '서울', 29: '글로벌'}[table]
        assert campus+'캠퍼스' in compact(prefix[-2500:])
    return [[compact(cell) for cell in re.findall(r'<t[dh]\b.*?>(.*?)</t[dh]>', row, re.I | re.S)]
            for row in re.findall(r'<tr\b.*?>(.*?)</tr>', text[start:end], re.I | re.S)]


def resolve(code, name, table):
    if code in UNITS:
        found = [c for c, names in UNITS[code].items() if name in names]
        return found[0] if len(found) == 1 else None
    if code == 192:
        return {28: '서울', 29: '글로벌'}.get(table)
    return SCOPE[code][2]


def pick(p):
    src, route = p['source'], p['route']
    year, name = route['admission_year'], route['unit']
    code = int(src['id'][6:13])
    if code not in SCOPE or year not in (2023, 2024, 2025):
        return
    section, idx, line, _ = p['metrics'][0]['locator']
    unit = '점'
    maximum = SCOPE[code][3][year-2023]
    if section == 'con_22' and code == 52 and year in (2023, 2024):
        unit, maximum, label = '등급', 9, '국어·영어·수학·사회·과학 단순평균 등급'
        keys = [('school_grade_cut_50', '교과 평균 등급 50% 컷'), ('school_grade_cut_70', '교과 평균 등급 70% 컷')]
    elif section == 'con_22' and code == 100 and year == 2024 and idx == 11:
        unit, maximum, label = '등급', 9, '전 과목 단순평균 등급'
        keys = [('school_grade_mean', '교과 등급 평균')]
    elif section == 'con_32' and maximum is not None:
        label = f'{year}학년도 학생부 환산점수 ({maximum}점 만점)'
        keys = [('converted_score_cut_50', '학생부 환산점수 50% 컷'), ('converted_score_cut_70', '학생부 환산점수 70% 컷')]
    else:
        return
    campus = resolve(code, name, idx)
    if not campus:
        return
    values = {m['definition'][0]: m for m in p['metrics'] if m['status'] == 'reported'}
    if unit == '점' and 'conversion_maximum' not in values:
        return
    if not any(k in values for k, _ in keys):
        return
    source_id = f'adiga-{code:07d}-{year+1}'
    assert src['id'] == source_id and src['portal_year'] == year+1
    assert src['source_sha256'] == p['revision'] and src['portal_label'] == SCOPE[code][0]+'[본교]'
    assert route['university_name'] == src['university_name'] == SCOPE[code][0]
    assert route['university_id'] == src['university_id'] == p['university_id']
    cells = table_cells(code, year, p['revision'], section, idx)
    assert cells[0] == ['모집단위', compact(route['track'])] and compact(name) == cells[line][0]
    if unit == '점':
        assert cells[2] == ['최종등록자환산점수', '총점(학생부)'] and cells[3][:2] == ['50%cut', '70%cut']
        scale = values['conversion_maximum']
        assert scale['definition'][1:3] == ['점', 'score_scale'] and float(scale['value']) == maximum
        assert scale['locator'] == [section, idx, line, 6]
        # HUFS prints the max once as a vertically merged cell over the entire table.
        assert float(cells[4 if code == 192 else line][6].replace(',', '')) == maximum
    else:
        assert '최종등록자교과성적학생부등급' in cells[1]
        if code == 52:
            assert '국어,영어,수학,사회,과학' in cells[3][-1] and '단순산술평균' in cells[3][-1]
            assert cells[2] == ['50%cut', '70%cut']
        else:
            assert '전과목산술평균' in cells[3] and cells[2] == ['평균', '최저']
    out = []
    for col, (key, title) in enumerate(keys, 4):
        if key not in values:
            continue
        m = values[key]
        assert m['definition'][1:3] == [unit, 'final_enrolled']
        assert m['locator'] == [section, idx, line, col]
        value = float(m['value'])
        assert value == float(cells[line][col].replace(',', ''))
        if not (1 if unit == '등급' else 0) <= value <= maximum or not value:
            continue
        out.append(dict(key='mean', source_metric=key, label=title, unit=unit, value=value,
                        locator=m['locator']))
    # Do not silently swap reversed cuts or use ambiguous data.
    if len(out) == 2 and ((out[0]['value'] > out[1]['value']) if unit == '등급'
                          else (out[0]['value'] < out[1]['value'])):
        return
    if out:
        return code, campus, label, maximum, out


def comparisons():
    base = ROOT / 'TrackD_20261224'
    for n, f in [(5, 'knu2024-campus.pdf'), (14, 'expand27/pnu.pdf')]:
        assert digest(base / f) == LOCATIONS[n]['sha256']
    schools = {s['id']: s['name'] for s in json.loads(Path('data/track_d/required.json').read_text())}
    groups = defaultdict(list)
    seen = set()
    for entry in rows('data.sql'):
        if entry['kind'] != 'history' or 'route' not in entry['payload']:
            continue
        p = entry['payload']
        picked = pick(p)
        if not picked:
            continue
        code, campus, label, maximum, metrics = picked
        route, src = p['route'], p['source']
        year, track, name = route['admission_year'], route['track'], route['unit']
        uid = p['university_id']
        assert schools[uid] == SCOPE[code][0] and p['route_id'] not in seen
        seen.add(p['route_id'])
        group = (code, uid, year, campus, track, label, maximum)
        groups[group].append(dict(name=name, route_id=p['route_id'], university_id=uid, metrics=metrics,
                                  source=src['url'], sha256=p['revision'], revision=REV, page=None,
                                  basis=f'{year}학년도 {campus} {track} · {name} · 최종등록자 · {label}'))
    for group, refs in sorted(groups.items()):
        code, uid, year, campus, track, label, maximum = group
        school = schools[uid]
        assert len({compact(x['name']) for x in refs}) == len(refs)
        assert len({(x['sha256'], x['source']) for x in refs}) == 1
        refs.sort(key=lambda x: x['name'])
        converted = refs[0]['metrics'][0]['unit'] == '점'
        rid = 'd4-ref-' + sha256('|'.join(map(str, group)).encode()).hexdigest()[:16]
        src = dict(title=f'어디가 {year+1} 공개 자료 · {school} {year}학년도 수시 전형 결과',
                   url=refs[0]['source'], sha256=refs[0]['sha256'], pages=[], published=None, revised=None,
                   section='학생부교과 전형 결과' if converted else '학생부종합 전형 결과')
        note = (f'{year}학년도 {campus} {track}의 해당 모집단위에서 대학 공식 산식으로 확인한 '
                f'{maximum}점 만점의 학생부 환산점수만 입력하세요. 다른 학년도 점수와 추정값은 제외해요.'
                if converted else f'{year}학년도 기준의 9등급제 석차등급만 사용하세요. 5등급제나 다른 교과 구성은 제외해요.')
        confirm = (f'{year}학년도 {campus} {track}의 같은 모집단위에서 확인한 {maximum}점 만점 공식 환산점수인가요?'
                   if converted else f'{year}학년도 {label} 기준이 같은가요?')
        yield dict(id=rid, university=school, university_id=uid, year=year, campus=campus, phase='수시',
                   track=track, scope=label, stage='statistics', mode='indicator', school=False, complete=False,
                   checks={}, basis_kind='manual', revision=REV, source=src, benchmarks=refs,
                   basis=[LOCATIONS[code]] if code in LOCATIONS else [],
                   note=note+' 개인 성적과 최종등록자 통계를 비교하며 합격을 예측하지 않아요.',
                   fields=[dict(field('mean', label, 0 if converted else 1, maximum), step=0.01),
                           field('department', '같은 모집단위', options=[x['name'] for x in refs]),
                           field('same_basis', confirm, options=['확인 필요', '일치해요'])])

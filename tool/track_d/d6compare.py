"""Bind historical comparisons to exact portal editions, preserving route IDs.
Reads immutable private snapshots only. Run from the APP repository root.
"""
from collections import defaultdict
from copy import deepcopy
from functools import lru_cache
from hashlib import sha256
import re

from audit import PREVIOUS, rows
from build import OUT, digest
from d4_compare import SCOPE, compact, table_cells
from rules import field
from d6compare_r4 import comparisons as additional_comparisons
from d6compare_r6 import comparisons as profile_comparisons

REV = 'd-20261224.6'
SRC = OUT / 'd6compare'
# The 2023 portal is the criterion for 2023 applicants; outcomes are in 2024.
PINS = {
    '0000014-2023.html': 'c5ca546e792db421de8553dd2ac182c28e4364350f0d58bdc4340795d8877ad1',
    '0000040-2023.html': 'ad754c3d9dd14fe823f42dc96a0ed2c157eab75d1825c5358eff88656966b4df',
    '0000052-2023.html': '8055ec7366dbd57dec55f4dffd2bfbcfb037303c8e1f1174973cb6b0e35f49e5',
    '0000069-2023-4.gif': 'aa3808d397b29e5ada44f1c61d219e1cbd3d0332276449ba2782401ca8523f42',
    '0000069-2023.html': '764b9b20328620346ec0b951585bb74455ab257dc18044dccee0159bccec2e4c',
    '0000069-2024-4.gif': 'fa9576ce11edd430ec784fbb0e9de608a8d14aff8053d62175cd37b5468db51e',
    '0000069-2025-0.png': 'c283bc498f95ea4d967d8d8cac52497339aac1961098eb00c192f21632bdf1bd',
    '0000078-2023.html': 'f2d52f0a7dac3893ecc6fe6c6740b2d720e09a222ee6d477a6b63b23374ae093',
    '0000120-2023.html': '2f8d1abc53adf9ed28cff4e9a862be97d9f3022e4c5d31bc5d9eeaf2ade662c7',
    '0000143-2023.html': 'e9d4fa0d5ec2cff8441b955dd1681721d0779ad810ad9792916900e0339122ba',
    '0000163-2023.html': 'b14b276816a3705ffcb4c00bf29fe38aaa48e484153f20db778d3192813585f4',
    '0000169-2023-1.gif': '908c2ee5c22efc3a2e2b47c98921b776e50cadd4b0c381f763def0a5ec7a74cd',
    '0000169-2023.html': 'b1319d5a2cb65601cc27d6c1067dfd0de02de13a3b99b83e9dc602660737af49',
    '0000169-2024-1.gif': '908c2ee5c22efc3a2e2b47c98921b776e50cadd4b0c381f763def0a5ec7a74cd',
    '0000203-2023.html': '9f4b682142a2fae22b1282c79fb0ee6e4143a57cff9078aa3b5beff2723907c7',
}

# Portal code, edition -> historical policy, transcript component maximum,
# hints to the applicant and machine-checked source anchors.
SSU = ('ssu', 100, '해당 계열의 교과 가중치와 진로선택 성취도를 적용해요.',
       '35%15%35%15%', '15%35%35%15%', '15%35%25%-25%',
       '10.09.59.08.58.07.05.03.00', '여섯째자리절사')
INHA = ('inha', 1000, '계열별 4교과와 진로선택 상위 3과목을 반영해요. 성취도가 같으면 이수단위가 높은 순이에요.',
        '상위3개과목반영(A=1등급,B=2등급,C=4등급)', '109.89.69.49.08.04.02.00.0',
        '기본점수900', '소수3째자리에서반올림')
KOREA = ('korea', 80, '전 교과 석차등급과 진로선택 성취도별 분포가 필요해요. 당시 학교추천 전형의 반영 과목을 확인하세요.',
         '100989486705540200', '4.1~11.011.1~23.023.1~40.0', '교과평균등급점수')
RULES = {
    (14, 2023): ('pnu23', 100, '공통과목은 국어·수학·영어·통합사회·통합과학·한국사 이름으로 구분해요. 일반선택은 계열별 10과목 이상 필요해요.',
                 '100999897969590600', '공통과목30%6개과목', '일반선택과목50%10개과목이상',
                 '진로선택과목20%3개과목', '성취도점수1009998', '다섯째자리에서버림'),
    (40, 2023): ('uos23', 1000, '석차등급이 있는 전 교과와 계열별 진로선택 상위 3과목을 반영해요.',
                 '반영점수100989586715030150', '반영점수1009790', '교과의과목70%+그외교과의과목30%'),
    # Konkuk 2023 and 2024 have a 1,000-point table with cuts around 697.
    # Do not reconstruct the 70% transcript component on an ambiguous scale.
    (78, 2023): ('kmu23', 1000, '3학년 1학기까지 계열별 4개 교과의 석차등급을 반영해요. 전문교과와 성취도만 있는 과목은 제외해요.',
                 '졸업자도3학년1학기까지만반영', '반영교과목이수단위×반영교과목석차등급별배점', '인문계열:국어/영어/수학/사회'),
    (120, 2023): ('sg23', 900, '졸업예정자 기준이에요. 한국사를 포함한 6교과의 석차등급과 성취도 분포를 이수단위로 가중해요.',
                  '최고점900점', '(9-등급평균)*100', '취득성취비율/2+성취도하단성취비율합계', '성취비율*단위수'),
    (203, 2023): ('hy23', 1000, '한국사 포함 6교과와 진로선택 상위 3과목을 반영해요. 동점으로 환산값이 달라지면 보류해요.',
                  '1009689776040231101009998', '총이수단위}×10', '상위3개과목'),
    (69, 2023): KOREA + ('변환석차등급산출식A1+성취도A의학생비율100', '점수×0.8'),
    (69, 2024): ('korea25', 80, '석차등급 과목은 수강자 수, 진로선택은 성취도 분포가 필요해요. 12명 이하 과목의 등급을 보정해요.',
                 *KOREA[3:], '변환석차등급A1B', '점수X0.8'),
    (69, 2025): ('korea25', 80, '석차등급 과목은 수강자 수, 진로선택은 성취도 분포가 필요해요. 12명 이하 과목의 등급을 보정해요.',
                 *KOREA[3:], '변환석차등급A1B', '학교추천전형일괄합산:학생부(교과)80+서류20', '12명이하소인수과목'),
    (143, 2023): SSU + ('최종점수(96.469)',),
    (143, 2024): SSU + ('76.56619.33395.899',),
    (143, 2025): SSU + ('76.56619.33395.899', '30%20%30%20%'),
    (163, 2023): ('ew23', 800, '3학년 1학기까지 한국사를 포함한 6교과예요. 석차등급과 진로선택 성취도를 90 대 10으로 반영해요.',
                  '90%10%', '졸업생동일', '평균성취도점수', '진로선택과목'),
    (169, 2023): INHA,
    (169, 2024): INHA,
}


@lru_cache(None)
def evidence(code, year):
    file = f'{code:07d}-{year}.html'
    if year == 2023:
        path = SRC / file
        expected = PINS[file]
    else:
        path = PREVIOUS.parent.parent / file
        expected, = {row['payload']['revision'] for row in rows('data.sql') if row['kind'] == 'history'
                     and row['payload']['source'].get('id') == f'adiga-{code:07d}-{year}'}
    assert digest(path) == expected
    text = path.read_text()
    intro, section = text.split('id="con_31"')
    assert '주소'+SCOPE[code][1] in compact(intro)
    assert f'{year}학년도' in compact(intro) and SCOPE[code][0] in compact(intro)
    section = section.split('id="con_32"')[0]
    _, _, _, *anchors = RULES[code, year]
    body = compact(section)
    assert all(a in body for a in anchors), (code, year, [a for a in anchors if a not in body])
    result = [dict(title=f'{SCOPE[code][0]} {year}학년도 학생부교과 산출 기준',
                   url='https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000'
                       f'&searchSyr={year}&unvCd={code:07d}', sha256=expected, pages=[],
                   section='학생부교과 전형별 주요사항')]
    if code == 78 and year == 2023:
        key = '2ce40602c9d8bdbf7656a2e3df694a4566fac5c1dbd520104605c01fb1ef025d'
        assert digest(SRC/'r4'/'km23.pdf') == key
        result.append(dict(title='국민대학교 2023학년도 수시모집요강', sha256=key, pages=[75],
                           url='https://admission.kookmin.ac.kr/datafiles/contents/2023_%EA%B5%AD%EB%AF%BC%EB%8C%80%ED%95%99%EA%B5%90_%EC%88%98%EC%8B%9C%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95_220531.pdf',
                           section='인쇄 67쪽 · 계열별 반영 교과와 석차등급별 배점'))
    elif code == 163 and year == 2023:
        key = '057843cb84ab73c31834e1d32adc5c46643dd52d7f53b03da00c29c2ac69099f'
        assert digest(SRC/'ew23.pdf') == key
        result.append(dict(title='이화여자대학교 2023학년도 수시모집요강', sha256=key, pages=[46, 47],
                           url='https://admission.ewha.ac.kr/upload/GUIDES/2022081015361185M3JR.pdf',
                           section='인쇄 47~48쪽 · 고교추천전형 교과 반영방법 및 배점'))
    elif code == 69 and year in (2024, 2025):
        # The 2025 formula yields 100 before the 80% component weight.
        # Compare the weighted result with the portal's 80-point column only.
        doc, key, pages = {
            2024: ('202306/1688015004296_0', 'fecd79c481a89f08fa11144a603cd544af1e040e2e86a01502db85ccf0110976', [17, 18]),
            2025: ('202408/1724218250755_0', 'f624dd6acc4ba204f178c3f98467578bdd1d9d2643b0d2e546d2e05376757710', [18, 19]),
        }[year]
        assert digest(SRC/f'ko{year % 100}.pdf') == key
        result.append(dict(title=f'고려대학교 {year}학년도 수시모집요강', sha256=key, pages=pages,
                           url=f'https://oku.korea.ac.kr/attach/{doc}.pdf',
                           section='학교추천전형 전형요소·학생부 산출식·수강자 수에 따른 조정등급'))
    elif code in (69, 169):
        idx = 4 if code == 69 else 1
        link = re.findall(r'<img[^>]*?src="([^"]+)', section, re.I)[idx]
        assert link.startswith('https://adiga.kr/cmm/com/file/astFileHandler.do?')
        image = f'{code:07d}-{year}-{idx}.gif'
        assert digest(SRC/image) == PINS[image]
        result.append(dict(title=f'{year}학년도 교과점수 산출식', url=link, sha256=PINS[image],
                           pages=[], section='교과 반영점수 수식'))
    return result


def dongguk():
    # Old two-level header produced "department / places" in Track C. Require
    # an exact cell match and retain both the route and its original locator.
    refs = []
    for item in rows('data.sql'):
        p = item['payload']
        if item['kind'] != 'history' or p['source'].get('id') != 'adiga-0000100-2024':
            continue
        m = p['metrics'][0]
        section, table, line, col = m['locator']
        if (section, table) != ('con_22', 10):
            continue
        src, rt, checksum = p['source'], p['route'], p['revision']
        assert src['source_sha256'] == checksum and src['portal_year'] == 2024
        assert rt['admission_year'] == 2023 and rt['university_name'] == '동국대학교'
        assert src['university_id'] == p['university_id'] == rt['university_id']
        cells = table_cells(100, 2023, checksum, section, table)
        assert cells[0] == ['모집단위', compact(rt['track'])]
        assert cells[1][3] == '최종등록자학생부교과성적' and cells[2][0] == '평균'
        assert cells[3][6] == '전과목산술평균등급'
        row = cells[line]
        assert compact(rt['unit']) == '/'.join(row[:2]) and col == 2 and m['definition'][0] == 'competition_ratio'
        assert row[col] == m['value'] and re.fullmatch(r'[1-9][.][0-9]+', row[4])
        assert 1 <= float(row[4]) <= 9
        scope = '전 과목 단순평균 등급'
        name, track, uid = rt['unit'].rsplit(' / ', 1)[0], rt['track'], p['university_id']
        refs.append(dict(name=name, route_id=p['route_id'], university_id=uid, source=src['url'],
                         sha256=checksum, page=None, revision=REV,
                         basis=f'2023학년도 서울 {track} · {name} · 최종등록자 · {scope}',
                         metrics=[dict(key='mean', source_metric='school_grade_mean',
                                       locator=[section, table, line, 4], unit='등급',
                                       label='교과 등급 평균', value=float(row[4]))]))
    refs.sort(key=lambda x: x['name'])
    assert len(refs) == len({x['name'] for x in refs}) == 48
    return dict(id='d6-ref-dgu23', university='동국대학교', university_id=uid, year=2023,
                campus='서울', phase='수시', track=track, scope=scope, stage='statistics',
                mode='indicator', school=True, all_subjects=True, scale=9, basis_kind='manual',
                complete=False, checks={}, revision=REV, formula='d5cmp_all', benchmarks=refs,
                note='2023학년도 전 과목 석차등급의 산술평균이에요. 전형 평가점수가 아니에요.',
                source=dict(title='동국대 2023학년도 전형 결과', url=src['url'], sha256=checksum,
                            pages=[], section='학생부종합 전형 결과'),
                fields=[dict(field('mean', scope, 1, 9), step=0.01),
                        field('department', '같은 모집단위', options=[x['name'] for x in refs]),
                        field('same_basis', '2023학년도 반영 기준이 일치하나요?', options=['확인 필요', '일치해요'])])


def additions(base):
    for prev in base.values():
        if (prev['mode'] != 'indicator' or prev.get('basis_kind') != 'manual'
                or prev.get('school') or prev['phase'] != '수시'):
            continue
        code, year = int(prev['source']['url'].split('unvCd=')[-1]), prev['year']
        if (code, year) not in RULES:
            continue
        policy, maximum, hint, *_ = RULES[code, year]
        r = deepcopy(prev)
        assert r['university'] == SCOPE[code][0] and r['fields'][0]['max'] == maximum
        r.setdefault('basis', []).extend(evidence(code, year))
        for ref in r['benchmarks']:
            ref['revision'] = REV
        r.update(id='d6-ref-'+sha256(prev['id'].encode()).hexdigest()[:16],
                 supersedes=prev['id'], revision=REV, school=True, all_subjects=policy in ('korea', 'korea25', 'uos23'),
                 scale=9, formula='d5cmp_'+policy)
        if policy in ('pnu23', 'uos23', 'inha', 'ssu', 'kmu23'):
            opts = ['확인 필요', '인문', '자연']
            if policy == 'pnu23':
                opts[1] = '인문·사회·체육'
            if policy == 'ssu':
                opts.extend(['경상', '자유전공학부(인문)' if year == 2025 else '융합특성화자유전공학부'])
            r['fields'].insert(-1, field('series', '당시 모집요강의 모집단위 계열', options=opts))
        r['fields'][-1] = field('same_basis', f'{year}학년도 지원 당시의 과목·학기와 산출 기준이 모두 일치하나요?',
                                options=['확인 필요', '일치해요'])
        r['note'] = (f'{year}학년도 9등급제 내신 기준이에요. {hint} 계산에 필요한 성적을 확인하고, '
                     '직접 입력할 때는 해당 학년도·전형의 공식 환산점수만 사용하세요.')
        yield r
    yield dongguk()
    yield from hongik()
    yield from additional_comparisons(REV)
    yield from profile_comparisons(REV)


def hongik():
    # Edition 2024 for the formula, 2025 for outcomes, 2026 solely for
    # campus labels of identically named departments (matched one by one).
    docs = {}
    sources = {}
    for y, h, label in [
        (2024, '0281fe0857422b9680c2c15b314bdeec26cacaab9bed380e7a63123f0dc57912', '교과 성적 산출 방법'),
        (2025, '01eb77b13e4ba172411753db63be1ebf009e50d1715cb9af78f97a0814f5249d', '2024학년도 학생부교과 최종등록자'),
        (2026, '9469d0e8c14eb7c754a92a1ac95cd8f51575c70d1644ef06a4d51e84f3caa523', '명칭 일치 모집단위의 캠퍼스만 대조'),
    ]:
        path = PREVIOUS.parent.parent / f'0000212-{y}.html'
        assert digest(path) == h
        docs[y] = path.read_text()
        sources[y] = dict(title=f'홍익대학교 {y}학년도 어디가 공개 자료', pages=[], sha256=h, section=label,
                          url=f'https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr={y}&unvCd=0000212')
    intro, section = docs[2024].split('id="con_31"')
    assert '주소서울특별시마포구' in compact(intro)
    body = compact(section.split('id="con_32"')[0])
    assert all(x in body for x in ('3학년1학기까지계산', '90%(90점만점)10%(10점만점)', '1009689776040231101097',
                                   '‘사회’는한국사,역사/도덕을포함함', '과목별이수단위', '교과우수자전형'))
    result = compact(docs[2025].split('id="con_32"')[1])
    assert result.count('*50%cut은평균값임') == 2 and '나노신소재학과등록자0명' in result

    def cells(year, table):
        html = docs[year]
        start = list(re.finditer(r'<table\b', html, re.I))[table].start()
        assert start > html.index('id="con_32"')
        table_html = re.split('</table', html[start:], maxsplit=1, flags=re.I)[0]
        return [[compact(c) for c in re.findall(r'<t[hd]\b.*?>(.*?)</t[hd]>', row, re.I | re.S)]
                for row in re.findall(r'<tr\b.*?>(.*?)</tr>', table_html, re.I | re.S)]

    grouped = defaultdict(list)
    campus_of = {}
    tables = {}
    for idx in (24, 25):
        tables[idx] = cells(2025, idx)
        assert tables[idx][2] == ['최종등록자환산점수', '총점(학생부)']
        assert tables[idx][3][:2] == ['50%cut*', '70%cut']
        campus = None
        for row in cells(2026, idx - 3)[4:]:
            if row[0] in ('서울', '세종'):
                campus = row[0]
            for name in row:
                if name and name not in ('서울', '세종') and re.search('[가-힣]', name):
                    assert campus and campus_of.setdefault(name.rstrip('*'), campus) == campus
    scope = '2024학년도 학생부 환산점수 (100점 만점)'
    for item in rows('data.sql'):
        p = item['payload']
        if item['kind'] != 'history' or p['source'].get('id') != 'adiga-0000212-2025':
            continue
        section, idx, line, _ = p['metrics'][0]['locator']
        if section != 'con_32' or idx not in tables:
            continue
        rt, src = p['route'], p['source']
        assert rt['admission_year'] == 2024 and rt['university_name'] == '홍익대학교'
        uid = p['university_id']
        assert src['university_id'] == uid == rt['university_id']
        assert p['revision'] == src['source_sha256'] == sources[2025]['sha256'] and src['url'] == sources[2025]['url']
        assert tables[idx][0] == ['모집단위', compact(rt['track'])]
        row = tables[idx][line]
        name = rt['unit'].split(' / ')[-1]
        if '*' in name:  # single enrollee or a different population
            continue
        assert row[-9] == compact(name) and row[-3] == '100'
        campus = campus_of[compact(name)]
        track = ('농어촌학생전형' if idx == 25 else '학교장추천자전형' if campus == '서울' else '교과우수자전형')
        metrics = []
        for m in p['metrics']:
            key, unit, pop, _ = m['definition']
            if key not in ('converted_score_cut_50', 'converted_score_cut_70') or m['status'] != 'reported':
                continue
            avg = key.endswith('50')
            col = len(row) - (5 if avg else 4)
            assert (unit, pop) == ('점', 'final_enrolled') and m['locator'] == [section, idx, line, 5 if avg else 6]
            assert float(row[col]) == float(m['value'])
            if 0 < float(m['value']) <= 100:
                metrics.append(dict(key='mean', source_metric='converted_score_mean' if avg else key,
                                    locator=m['locator'], label='학생부 환산점수 '+('평균' if avg else '70% 컷'),
                                    unit='점', value=float(m['value'])))
        if metrics:
            grouped[campus, track].append(dict(name=name, university_id=uid, route_id=p['route_id'], revision=REV,
                  basis=f'2024학년도 {campus} {track} · {name} · 최종등록자 · {scope}', page=None,
                  source=src['url'], sha256=p['revision'], metrics=metrics))
    assert len(grouped) == 4
    for (campus, track), refs in sorted(grouped.items()):
        refs.sort(key=lambda x: x['name'])
        assert len({compact(x['name']) for x in refs}) == len(refs)
        yield dict(id='d6-ref-hi24-'+sha256((campus+track).encode()).hexdigest()[:12], university='홍익대학교',
                   university_id=uid, campus=campus, year=2024, phase='수시', track=track, scope=scope,
                   stage='statistics', mode='indicator', school=True, scale=9, basis_kind='manual',
                   complete=False, checks={}, revision=REV, formula='d5cmp_hongik24', benchmarks=refs,
                   note='3학년 1학기까지 계열별 4교과와 진로선택을 반영해요. 인문은 한국사를 포함해요. '
                        '최종등록자 평균은 대학 각주를 따랐어요. 직접 입력 시 당시 공식 환산점수만 사용하세요.',
                   source=sources[2025], basis=[sources[2024], sources[2026]],
                   fields=[dict(field('mean', scope, 0, 100), step=0.01),
                           field('department', '같은 모집단위', options=[x['name'] for x in refs]),
                           field('series', '해당 학과의 반영 교과', options=['확인 필요', '인문·사회', '자연']),
                           field('same_basis', '2024학년도 과목·학기·계열이 모두 일치하나요?', options=['확인 필요', '일치해요'])])

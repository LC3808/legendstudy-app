"""D5. Reuse certified Track C observations. Never project modern scores back.
The formula is from the admission edition, the observation from the next edition.
"""
from collections import defaultdict
from hashlib import sha256

import d3_compare
import d4_compare
from audit import rows
from d4_compare import compact, snapshot
from rules import field

REV = 'd-20261224.5'
# edition, university, maximum, policy and evidence anchors in the pinned con_31.
# A contradictory conversion table or missing quantitative rule stays manual.
POLICIES = {
    (14, 2024): ('pnu', 80, '등급점수100999897969590600', '다섯째자리에서버림', '전형별교과배점(80점)÷100'),
    (14, 2025): ('pnu', 80, '등급점수100999897969590600', '다섯째자리에서버림', '전형별교과배점(80점)÷100'),
    (40, 2024): ('uos24', 1000, '반영점수100989586715030150', '반영점수1009790', '상위3개과목'),
    (40, 2025): ('uos25', 1000, '반영점수100989586715030150', '반영점수1009790', '여덟째자리에서반올림'),
    (52, 2025): ('ku', 700, '109.979.949.99.869.8860', '학생부(교과정량)70%', '기준점수×과목별이수단위'),
    (78, 2024): ('kmu', 1000, '배점100999895907050300', '배점1009890', '상위3개과목', '85%15%'),
    (120, 2024): ('sg', 900, '최고점900점', '(9-등급평균)*100', '취득성취비율/2+성취도하단성취비율합계'),
    (120, 2025): ('sg', 900, '최고점900점', '(9-등급평균)*100', '취득성취비율/2+성취도하단성취비율합계'),
    (163, 2024): ('ew24', 800, '109.69.28.67.87.05.02.00.0108.65.0', '90%10%', '평균성취도점수'),
    (163, 2025): ('ew25', 800, '109.69.28.67.87.05.02.00.0108.65.0', '80%20%', '평균성취도점수'),
    (203, 2024): ('hy24', 1000, '100968977604023110', '1009998', '상위3과목', '넷째자리에서반올림'),
    (203, 2025): ('hy25', 900, '100968977604023110', '이수단위총합x9', '교과정성평가10'),
}
GRADES = {'국어·영어·수학·사회·과학 단순평균 등급': 'five',
          '국어·영어·수학·사회·과학 이수단위 가중평균 등급': 'weighted',
          '전 과목 단순평균 등급': 'all'}
SPECIAL = {
    'pnu': '한국사를 포함한 6개 교과의 석차등급만 반영해요.',
    'ku': '한국사를 포함한 6개 교과의 석차등급만 반영해요.',
    'hy25': '한국사를 포함한 6개 교과의 석차등급만 반영해요.',
    'hy24': '한국사를 포함한 6개 교과와 진로선택 상위 3과목을 반영해요. 경계 동점으로 과목이 불분명하면 보류해요.',
    'sg': '전 교과와 진로선택별 성취도 분포가 필요해요. 졸업예정자 기준이에요.',
    'ew24': '한국사를 포함한 6개 교과와 진로선택 성취도를 90 대 10으로 반영해요.',
    'ew25': '한국사를 포함한 6개 교과와 진로선택 성취도를 80 대 20으로 반영해요.',
    'uos24': '원점수·평균·표준편차·등급이 기재된 전 교과와 계열별 진로선택 상위 3과목을 확인하세요.',
    'uos25': '원점수·평균·표준편차·등급이 기재된 전 교과와 성취도가 있는 진로선택을 확인하세요.',
    'kmu': '계열별 4개 교과와 진로선택 상위 3과목을 확인하세요.',
}
SERIES = {'uos24', 'kmu', 'hufs'}
ALL = {'all', 'sg', 'uos24', 'uos25'}


def historical_sources():
    sources = {}
    for row in rows('data.sql'):
        if row['kind'] != 'history':
            continue
        src = row['payload']['source']
        if src.get('id', '').startswith('adiga-'):
            k = int(src['id'][6:13]), src['portal_year']
            if k in POLICIES:
                assert sources.setdefault(k, src)['source_sha256'] == src['source_sha256']
    for (code, year), (_, _, *anchors) in POLICIES.items():
        src = sources[code, year]
        assert f'searchSyr={year}&unvCd={code:07d}' in src['url']
        raw, _ = snapshot(code, year-1, src['source_sha256'])
        intro, section = raw.split('id="con_31"')
        assert f'Q1.{year}학년도전형별주요사항' in compact(intro[-1800:])
        body = compact(section.split('id="con_32"')[0])
        assert all(x in body for x in anchors), (code, year, [x for x in anchors if x not in body])
    return sources


def hufs():
    # Only unambiguous tables. In 11/12, the caption and the header disagree on SW.
    campus = {10: '서울', 13: '서울', 14: '글로벌', 15: '서울', 16: '글로벌'}
    groups = defaultdict(list)
    scope = '계열별 4개 교과 단순평균 등급'
    for row in rows('data.sql'):
        p = row['payload']
        if row['kind'] != 'history' or p['source'].get('id') != 'adiga-0000192-2025':
            continue
        route, src = p['route'], p['source']
        section, table, line, _ = p['metrics'][0]['locator']
        if section != 'con_22' or table not in campus:
            continue
        assert route['admission_year'] == 2024 and route['university_id'] == src['university_id'] == p['university_id']
        assert src['source_sha256'] == p['revision'] and route['university_name'] == '한국외국어대학교'
        raw, starts = snapshot(192, 2024, p['revision'])
        track = route['track']
        assert compact(raw[starts[table]-2500:starts[table]]).endswith('2024학년도]'+campus[table]+'캠퍼스'+compact(track))
        body = compact(raw[starts[table]:starts[table+1]])
        assert '최종등록자교과성적학생부등급(주요교과단순평균,계열적용*)' in body
        assert '인문:국어,수학,영어,사회/자연:국어,수학,영어,과학' in body
        metrics = []
        for m in p['metrics']:
            key, unit, pop, desc = m['definition']
            if m['status'] != 'reported' or key not in ('school_grade_cut_50', 'school_grade_cut_70'):
                continue
            assert m['locator'] == [section, table, line, 4 if key.endswith('50') else 5]
            assert unit == '등급' and pop == 'final_enrolled' and '단순평균' in desc
            assert 1 <= float(m['value']) <= 9
            metrics.append(dict(key='mean', source_metric=key, locator=m['locator'], unit=unit,
                                label='교과 평균 등급 '+key[-2:]+'% 컷', value=float(m['value'])))
        metrics.sort(key=lambda m: m['source_metric'])
        if not metrics or metrics[0]['value'] > metrics[-1]['value']:
            continue
        name, uid = route['unit'], p['university_id']
        groups[campus[table], track, uid, src['url'], p['revision']].append(
            dict(name=name, route_id=p['route_id'], university_id=uid, metrics=metrics,
                 source=src['url'], sha256=p['revision'], revision=REV, page=None,
                 basis=f'2024학년도 {campus[table]} {track} · {name} · 최종등록자 · {scope}'))
    for (site, track, uid, url, sha), refs in sorted(groups.items()):
        refs.sort(key=lambda x: x['name'])
        assert len(refs) == len({compact(x['name']) for x in refs})
        yield dict(university='한국외국어대학교', university_id=uid, year=2024, campus=site, phase='수시',
                   track=track, scope=scope, stage='statistics', mode='indicator', complete=False, checks={},
                   basis_kind='manual', benchmarks=refs, source=dict(title='한국외대 2024학년도 전형 결과',
                   url=url, sha256=sha, pages=[], section='학생부종합 전형 결과'), fields=[
                       dict(field('mean', scope, 1, 9), step=0.01),
                       field('department', '같은 모집단위', options=[x['name'] for x in refs])])


def comparisons():
    sources = historical_sources()
    for r in (*d3_compare.comparisons(), *d4_compare.comparisons(), *hufs()):
        year = r['year']
        if r['phase'] != '수시':
            continue
        if 'id' not in r:
            policy = 'hufs'
            rid = r['campus'] + r['track']
        else:
            rid = r.pop('id')
            r['supersedes'] = rid
            policy = GRADES.get(r['scope'])
            if not policy:
                code = int(r['source']['url'].split('unvCd=')[-1])
                if (code, year) not in POLICIES:
                    continue
                policy, maximum, *_ = POLICIES[code, year]
                assert r['fields'][0]['max'] == maximum
                src = sources[code, year]
                assert src['university_id'] == r['university_id']
                r.setdefault('basis', []).append(dict(title=f"{r['university']} {year}학년도 학생부교과 산출 기준",
                    url=src['url'], sha256=src['source_sha256'], section='학생부교과 전형별 주요사항', pages=[]))
        for ref in r['benchmarks']:
            ref['revision'] = REV
        r.update(id='d5-ref-'+sha256(rid.encode()).hexdigest()[:16], formula='d5cmp_'+policy,
                 revision=REV, school=True, scale=9, all_subjects=policy in ALL)
        r['fields'] = [f for f in r['fields'] if f['key'] != 'same_basis']
        if policy in SERIES:
            r['fields'].append(field('series', '모집요강에서 확인한 해당 모집단위 계열', options=['확인 필요', '인문', '자연']))
        r['fields'].append(field('same_basis', f'{year}학년도 지원 당시의 과목·학기와 산출 기준이 모두 일치하나요?',
                                 options=['확인 필요', '일치해요']))
        detail = SPECIAL.get(policy, '석차등급을 사용해요. 전형 평가점수가 아니에요.')
        if policy == 'hufs':
            detail = '국어·수학·영어에 인문은 사회, 자연은 과학을 더해요.'
        r['note'] = (f'{year}학년도 당시의 9등급제 성적만 비교해요. {detail} '
                     '빠진 과목은 내신 LAB에서 보완하세요. 직접 입력할 때는 해당 학년도·전형·모집단위의 '
                     f'공식 기준으로 확인한 {r["scope"]}만 사용하세요. 합격 예측이 아니에요.')
        yield r

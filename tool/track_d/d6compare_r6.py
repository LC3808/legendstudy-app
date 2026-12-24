"""Read-only historical cohorts from the existing 2026 portal captures.

The 50/70 profiles belong to the students at those positions in the university's
ordering. They are not independent cutoffs for each subject. Never convert the
profiles into a total, or link a 2025 name to a current goal or campus ID.
"""
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path
import re

from build import digest
from d4_compare import compact, snapshot
from d6compare_r4 import ROOT
from rules import field


# Capture, school, address, digest and tables within con_42.
EXAMS = {
    7: ('경상국립대학교', '경상남도진주시진주대로501',
        'c58ed59a85d312d0c3fa0f8d0b08b6d5ec985c38d4b381ff7bc6ade658b2650c', [0]),
    23: ('전남대학교', '광주광역시북구용봉로77',
         '0573597a9bb22e8a07f945d759741cb77bcb045f0b7b7d6b35322be30ee4fa36', [0, 1]),
    25: ('전북대학교', '전라북도전주시덕진구백제대로567',
         'd3686a75bf543012eeb1bbdbd6d56a3946b25eb471e3eed430feedab1864b4d5', [0]),
    27: ('제주대학교', '제주특별자치도제주시제주대학로102',
         'a6686f75c9533f0e46315c7be65d6d521f5cecb67021714a35115b4d0584e100', [0]),
}
SUBJECTS = [('ko_pct', '국어', '백분위', 0), ('math_pct', '수학', '백분위', 1),
            ('english', '영어', '등급', 4)]


def source(code, school, checksum, section):
    return dict(title=f'{school} 어디가 2026 공개 자료', sha256=checksum, pages=[], section=section,
                url='https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000'
                    f'&searchSyr=2026&unvCd={code:07d}')


def cells(block):
    for tr in re.findall(r'<tr\b.*?>(.*?)</tr>', re.split('</table', block, flags=re.I)[0], re.I | re.S):
        row = re.findall(r'<t[dh]\b([^>]*)>(.*?)</t[dh]>', tr, re.I | re.S)
        span = re.search(r'rowspan="(\d+)"', row[0][0], re.I)
        yield int(span[1]) if span else 1, [compact(v) for _, v in row]


def entries(code, table, block):
    rows = list(cells(block))
    first = 5 if code == 23 else 4
    labels = ['국', '수', '탐1', '탐2', '영'] + ([] if code == 7 else ['한'])
    assert rows[first-1][1] == 2*labels
    header = ''.join(''.join(r) for _, r in rows[:first]).replace('%', '')
    assert '대학별환산' in header and '최종등록자50cut최종등록자70cut총점(수능)' in header
    assert '최종등록자50학생성적최종등록자70학생성적' in header
    assert '과목별백분위(영어,한국사는등급표기)' in header
    if code == 23:
        assert rows[0][1][-1] == ('수능(일반)', '수능(지역인재)')[table]
    # Parse the row-spanned group labels, keeping the original physical cell
    # coordinates. There are no column omissions except those verified here.
    left = 0
    for line, (span, row) in enumerate(rows[first:], first):
        inherited = int(left > 0)
        shift = int(code == 27) - inherited
        assert len(row) == 13 + 2*len(labels) + shift
        if inherited:
            left -= 1
        else:
            group = row[0]
            left = span - 1
        assert re.fullmatch(r'[가나다]군.*', group)
        unit = row[1+shift]
        track = group
        if code == 23:
            track += ' ' + rows[0][1][-1]
        elif code == 27:
            if row[1] != '일반학생':
                continue
            track += ' ' + row[1]
        elif code == 7:
            # Exclude mixed performance-test or ambiguous arts units.
            if unit in ('미술교육과','음악교육과','휴먼헬스케어학과','디자인비즈니스학과','민속예술무용학과'):
                continue
            track += ' ' + ('지역인재전형' if unit.endswith('(지역)') else '일반전형')
        elif group[2:] not in ('일반전형', '지역인재전형', '지역인재2유형'):
            continue
        yield track, unit, line, row, shift


def exam_refs(code, uid, src, edition, revision):
    head, body = edition.split('id="con_42"')
    assert 'Q2.2025학년도전형결과' in compact(head[-1200:])
    if code == 27:
        assert '최종등록자50%및70%에위치한학생의' in compact(body)
    blocks = re.split(r'<table\b', body, flags=re.I)[1:]
    for table in EXAMS[code][3]:
        parsed = list(entries(code, table, blocks[table]))
        names = Counter((t, n) for t, n, *_ in parsed)
        for track, name, line, row, shift in parsed:
            if names[track, name] != 1 or not name:
                continue
            # Omitted cells, small cohorts, identical profiles and results not
            # ordered by the printed university score are not used.
            if not row[4+shift].isdigit() or int(row[4+shift]) < 5:
                continue
            marks = row[7+shift:9+shift]
            if not all(re.fullmatch(r'\d+(?:\.\d+)?', x) for x in marks) or not float(marks[0]) > float(marks[1]) > 0:
                continue
            metrics = []
            width = 5 if code == 7 else 6
            for i, position in enumerate((50, 70)):
                for key, subject, unit, offset in SUBJECTS:
                    col = 10 + shift + i*width + offset
                    cell = row[col]
                    if not cell.isdigit() or not 1 <= int(cell) <= (9 if unit == '등급' else 100):
                        continue
                    metrics.append(dict(key=key, unit=unit, value=int(cell),
                        label=f'등록자 {position}% 위치 · {subject} {unit}',
                        source_metric=f'final_enrolled_position_{position}_{key}',
                        locator=['con_42', table, line, col]))
            if len(metrics) != 6 or [m['value'] for m in metrics[:3]] == [m['value'] for m in metrics[3:]]:
                continue
            rid = f'{uid}|2025|정시|{code}|{track}|{name}'
            yield track, dict(name=name, university_id=uid, revision=revision, source=src['url'],
                sha256=src['sha256'], page=None, metrics=metrics,
                route_id='adiga25-'+sha256(rid.encode()).hexdigest()[:24],
                basis=f'2025학년도 {EXAMS[code][0]} 정시 {track} · {name} · 최종등록자 50%·70% 위치 학생 성적')


def hufs(uid, revision):
    # No campus in the SW table caption. Three tables from the same edition
    # give explicit campus evidence and no Seoul table has either unit.
    checksum = '92fedd35ea07b8288b1f8ed93bef1e530a003f30e908634c61a460ad8e28b264'
    text, starts = snapshot(192, 2025, checksum)
    def table(i):
        return [r for _, r in cells(text[starts[i]:starts[i+1]])]
    assert text.index('id="con_22"') < starts[14] < text.index('id="con_31"')
    track = '학생부종합전형(SW인재)'
    assert compact(text[starts[14]-2500:starts[14]]).endswith('[2025학년도]'+track)
    data = table(14)
    assert data[0] == ['모집단위', track]
    assert data[1][3] == '최종등록자교과성적학생부등급(국,수,영,사,과단순평균)'
    assert data[2] == ['50%cut','70%cut']
    names = [r[0] for r in data[3:]]
    assert names == ['컴퓨터공학부','정보통신공학과']
    for seoul, global_ in [(12,13),(17,18),(28,29)]:
        assert '[2025학년도]글로벌캠퍼스' in compact(text[starts[global_]-2700:starts[global_]])
        assert '[2025학년도]서울캠퍼스' in compact(text[starts[seoul]-2700:starts[seoul]])
        assert set(names) <= {r[0] for r in table(global_)}
        assert not set(names) & {r[0] for r in table(seoul)}
    src = source(192, '한국외국어대학교', checksum, '2025학년도 학생부종합전형 SW인재 · 글로벌캠퍼스 교차 확인')
    refs = []
    for i, row in enumerate(data[3:], 3):
        name = row[0]
        assert 1 <= float(row[4]) <= float(row[5]) <= 9 and int(row[1]) >= 5
        metrics = [dict(key='mean', label=f'교과 평균 등급 {k}% 컷', value=float(row[col]), unit='등급',
                        source_metric=f'school_grade_cut_{k}', locator=['con_22',14,i,col])
                   for k,col in [(50,4),(70,5)]]
        refs.append(dict(name=name, university_id=uid, revision=revision, source=src['url'], page=None,
            sha256=checksum, metrics=metrics, route_id='hufs25-sw-'+sha256(name.encode()).hexdigest()[:16],
            basis=f'2025학년도 한국외대 글로벌 {track} · {name} · 최종등록자 5교과 단순평균'))
    scope = '국어·영어·수학·사회·과학 단순평균 등급'
    return dict(id='d6-ref-hufs25-sw', university='한국외국어대학교', university_id=uid,
                year=2025, campus='글로벌', phase='수시', track=track, scope=scope, stage='statistics',
                mode='indicator', school=True, scale=9, formula='d5cmp_five', basis_kind='manual',
                revision=revision, source=src, benchmarks=refs, complete=False, checks={},
                note='2025학년도 국어·수학·영어·사회·과학의 9등급제 석차등급만 단순평균해요. 서류평가 점수와 구분하세요.',
                fields=[dict(field('mean',scope,1,9),step=.01), field('department','같은 모집단위',options=names),
                        field('same_basis','2025학년도 지원 당시의 반영 과목·학기·모집단위가 일치하나요?',options=['확인 필요','일치해요'])])


def comparisons(revision):
    ids = {r['name']:r['id'] for r in json.loads(Path('data/track_d/required.json').read_text())}
    yield hufs(ids['한국외국어대학교'],revision)
    for code,(school,address,checksum,_) in EXAMS.items():
        path = ROOT / f'{code:07d}-2026.html'
        assert digest(path) == checksum
        edition = path.read_text()
        head = compact(edition.split('id="con_31"')[0])
        assert school+'즐겨찾기' in head and '주소'+address in head
        uid = ids[school]
        src = source(code,school,checksum,'2025학년도 정시 전형 결과 · 최종등록자 위치별 수능 성적')
        groups = defaultdict(list)
        for track,ref in exam_refs(code,uid,src,edition,revision):
            groups[track].append(ref)
        assert groups, code
        for track, refs in sorted(groups.items()):
            refs.sort(key=lambda r:r['name'])
            names = [r['name'] for r in refs]
            assert len(set(names)) == len(names)
            yield dict(id=f'd6-ref-25-csat-{code}-'+sha256(track.encode()).hexdigest()[:10],
                university=school, university_id=uid, campus='대학 공시', year=2025, phase='정시',
                track=track, scope='최종등록자 위치별 국어·수학 백분위와 영어 등급', stage='statistics',
                mode='indicator', school=False, basis_kind='csat', formula='csat_profile',
                complete=False, checks={}, revision=revision, source=src, benchmarks=refs,
                note='2025학년도 수능 성적표와 비교해요. 대학 환산점수 순서로 50%·70%에 위치한 학생의 성적이에요. 과목별 컷이 아니에요. 당시 캠퍼스와 모집단위를 직접 확인하세요.',
                fields=[field(k,subject+' '+unit,1 if k=='english' else 0,9 if k=='english' else 100)
                        for k,subject,unit,_ in SUBJECTS]+[
                        field('department','2025학년도 모집단위',options=names),
                        field('same_basis','당시 캠퍼스·전형·모집단위와 수능 성적표 기준이 일치하나요?',options=['확인 필요','일치해요'])])

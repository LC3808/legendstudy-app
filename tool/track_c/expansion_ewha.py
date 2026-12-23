"""Ewha admissions office PDFs. Offline only, pypdfium2. No serving DB access."""
from decimal import Decimal
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import sys
import uuid

import pypdfium2 as pdf

UID = "fdc7e693-15a2-47fc-b080-4f14e9274d95"
HOST = "https://admission.ewha.ac.kr"
DATA = Path(__file__).resolve().parents[2] / 'data/track_c'
BOARD = HOST + '/admission/html/ewharo/noticeView.asp?idx=15334'
GUIDE = HOST + '/upload/GUIDES/20260901162227VPFXS9.pdf'
RESULT = 'https://admission.ewha.ac.kr/common/download.File.asp?strRealFileName=/upload/BBS0004/20260528160210YBS9YB.PDF&strFileName=%5B%ED%99%88%ED%8E%98%EC%9D%B4%EC%A7%80+%EC%97%85%EB%A1%9C%EB%93%9C%EC%9A%A9%5D+2024%2D2026%ED%95%99%EB%85%84%EB%8F%84%5F%EC%A0%84%ED%98%95%EA%B2%B0%EA%B3%BC%5F%EC%9E%85%ED%95%99%EC%BD%98%EC%84%9C%ED%8A%B8%5F%EB%B0%B0%EB%B6%80%EC%9E%90%EB%A3%8C%2Epdf'
REV = "2f1cf013340ecb2b17d57b61fccf0db59b98eff6009b2298ab2b5e08039ee4dc"
GREV = "b00b851d9b9bb7e75f7bcacd0a333c6e303ba882419f5ad9a244887a6a3773c2"
HIGH = "학생부교과(고교추천전형)"
DOC = "학생부종합(미래인재전형-서류형)"
INT = "학생부종합(미래인재전형-면접형)"
REG = "수능(수능전형)"
EARLY = ["모집인원", "경쟁률", "충원인원", "최초합격자평균", "최종등록자평균", "학생부등급50%컷", "학생부등급70%컷"]
LATE = ["모집인원(이월포함)", "충원인원", "경쟁률", "국수탐평균백분위50%컷", "국수탐평균백분위70%컷"]
POP = ["모집인원", "지원인원/모집인원", "충원인원", "최초합격자", "최종등록자", "최종등록자", "최종등록자"]
REG_POP = ["모집인원(이월포함)", "충원인원", "발표 경쟁률", "최종등록자", "최종등록자"]


def check(valid, error):
    if not valid:
        raise ValueError(error)


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def render(obj):
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, indent=2) + '\n'


def early(page, row, line, text):
    prefix, values = line.split(" : 1 ")
    parts = prefix.split()
    unit = parts[-3].rstrip('*') if len(parts) >= 3 else None
    if unit in ['역사교육전공', '사회교육전공', '지리교육전공']:
        unit = '사회과교육과 ' + unit
    cells = parts[-2:] + values.split()
    if page == 4 and row == 3:
        # The 2024 merged observation spans two units. Only take 2026.
        tail = text.split(line)[1].split('생명과학과')[0].split()
        check(len(tail) == 6, tail)
        cells += [tail[2], tail[5]]
    elif page == 7 and row == 11:
        unit = '인공지능데이터사이언스학부'
        tail = text.split(line)[1].split('데이터사이언스학과')[0].split()
        check(len(tail) == 6, tail)
        cells += [tail[2], tail[5]]
    elif page == 8:
        if int(cells[0]) <= 3:
            check(len(cells) == 5, cells)
            cells += [None, None]
    elif len(cells) == 9:
        check((page, row) in {(4, 4), (4, 17), (7, 13)}, cells)
        cells = cells[:5] + [cells[6], cells[8]]
    else:
        check(len(cells) == 11, cells)
        cells = cells[:5] + [cells[7], cells[10]]
    check(unit and len(cells) == 7, cells)
    if page <= 4:
        scope = '모집단위'
    elif page == 5 or (page == 6 and row <= 4) or (page == 8 and row <= 11):
        scope = '인문'
    elif (page == 7 and row >= 12) or (page == 8 and row in (12, 31)):
        scope = '계열구분없음'
    else:
        scope = '자연'
    return unit, scope, cells


def late(row, line):
    first, second, tail = line.split(" : 1 ")
    parts = first.split()
    unit = parts[-5].rstrip('*') if len(parts) >= 5 else None
    if not unit:
        unit = {8: '계열별 통합선발', 9: '계열별 통합선발',
                14: '의예과', 15: '의예과', 18: '뇌·인지과학부', 19: '뇌·인지과학부',
                21: '인공지능데이터사이언스학부', 22: '인공지능데이터사이언스학부'}[row]
    scores = tail.split()
    check(len(scores) == 4, line)
    return unit, parts[-4], parts[-3:-1] + [second, scores[1], scores[3]]


def extract(doc):
    output = []
    for page, expected in enumerate([25, 17, 27, 18, 13, 31, 22], 3):
        text = doc[page-1].get_textpage().get_text_range()
        track = HIGH if page < 5 else DOC if page < 8 else INT if page == 8 else REG
        check(track in text and '2026학년도 기준' in text and '최종등록자' in text, page)
        lines = [line for line in text.splitlines() if " : 1 " in line]
        check(len(lines) == expected, page)
        for i, line in enumerate(lines, 1):
            if page == 9:
                unit, scope, cells = late(i, line)
                phase, names, pops, cols = '정시', LATE, REG_POP, [1, 2, 4, 6, 8]
                group = '가' if i <= 7 else '나' if i <= 19 else '다'
            else:
                unit, scope, cells = early(page, i, line, text)
                phase, names, pops = '수시', EARLY, POP
                cols = [1, 2, 3, 4, 5, 8, 11] if page != 8 else list(range(1, 8))
                group = None
            key = [UID, 2026, phase, track, group, unit, scope]
            gid = sha256(json.dumps(key, ensure_ascii=False).encode()).hexdigest()
            metrics = []
            for col, label, pop, value in zip(cols, names, pops, cells, strict=True):
                check(value is None or re.fullmatch(r'\d+(?:\.\d+)?', value), (page, i, label))
                metrics.append(dict(metric=label, population=pop, value=value, pdf_page=page,
                                    table=1, row=i, column=col,
                                    status='reported' if value else 'withheld',
                                    marker=None if value else '모집인원 3명 이하 컷 미공개'))
            output.append(dict(year=2026, university_id=UID, phase=phase, track=track, unit=unit,
                               scope=scope, group=group, group_id=gid, campus_id=None,
                               route_id=str(uuid.uuid5(uuid.UUID(UID), gid)), metrics=metrics,
                               revision=REV, status='PENDING_SCOPE_REVIEW', comparison_allowed=False,
                               prediction_allowed=False, public=False, source=dict(url=RESULT, sha256=REV)))
    check(len(set(r['group_id'] for r in output)) == len(output), 'repeated scope')
    return output


def histories(doc, rows):
    """Compare newly published columns to prior IDs. Never add duplicate history cells."""
    old = json.loads((DATA / 'outcomes_pending.json').read_text())
    links = []
    sources = [s for s in old["sources"] if s['id'] in ('adiga-0000163-2025', 'adiga-0000163-2026')]
    check(len(sources) == 2 and all(s['university_id'] == UID and
          s['portal_label'] == '이화여자대학교[본교]' for s in sources), 'prior sources')
    prior = {(r['source'], r['route']['unit']): (k, r) for k, r in old['routes'].items()
             if r['source'] in {s['id'] for s in sources} and r['route']['track'] in {HIGH, '고교추천전형'}}
    for row in rows:
        check(row['route_id'] not in old['routes'], 'route conflict')
        if row['track'] != HIGH:
            continue
        page, idx = (row['metrics'][0][key] for key in ('pdf_page', 'row'))
        if page == 4 and idx in (3, 4, 17):
            continue  # merger or no 2024 column
        lines = doc[page-1].get_textpage().get_text_range().splitlines()
        fields = [line for line in lines if " : 1 " in line][idx-1].split()[-6:]
        for offset, cut in enumerate((50, 70)):
            key = f'school_grade_cut_{cut}'
            values = fields[offset*3:offset*3+3]
            ids = []
            for year in [2024, 2025]:
                match = prior.get((f'adiga-0000163-{year+1}', row['unit']))
                if not match:
                    break
                rid, prev = match
                cells = [m for m in prev['metrics']
                         if old['definitions'][m[0]][:3] == [key, '등급', 'final_enrolled']]
                if (len(cells) != 1 or cells[0][2] != 'reported'
                        or prev['route']['admission_year'] != year
                        or Decimal(cells[0][1]) != Decimal(values[year-2024])):
                    break
                ids.append(rid)
            if len(ids) == 2:
                check(values[-1] == row['metrics'][5+offset]['value'], 'column mismatch')
                links.append(dict(metric_key=key, unit=row['unit'], years=[2024, 2025, 2026],
                                  population='final_enrolled', page=page, row=idx,
                                  columns=list(range(6+offset*3, 9+offset*3)),
                                  route_ids=ids+[row['route_id']], values=values,
                                  comparison_allowed=False, status='DESCRIPTIVE_ONLY_PENDING_CAMPUS_UUID'))
    return links, sources


def schedule(doc):
    t = ''.join(doc[9].get_textpage().get_text_range().split())
    for token in ['1.4.(월)10:00~1.6.(수)17:00', '1.7.(목)17:00', '1.14.(목)', '1.17.(일)',
                  '1.23.(토)', '1.13.(수)~1.15.(금)', '2.4.(목)예정', '2.10.(수)~2.12.(금)',
                  '09:00~16:00', '2.17.(수)18:00까지']:
        check(token in t, token)
    cal = []

    def add(kind, scope, **bounds):
        event_id = str(uuid.uuid5(uuid.UUID(UID), f"2027/정시/{kind}/{scope}"))
        cal.append(dict(event_key=event_id, event_type=kind, scope=scope, pdf_pages=[10], **bounds))

    add('APPLICATION_PERIOD', '정시 전체', start='2027-01-04T10:00:00+09:00', end='2027-01-06T17:00:00+09:00')
    add('DOCUMENT_SUBMISSION', '정시 서류 제출 해당자 온라인 제출',
        start='2027-01-04T10:00:00+09:00', end='2027-01-07T17:00:00+09:00')
    for track, unit, day in [('수능(예체능실기전형)', '조형예술대학', 17),
                            ('수능(예체능실기전형)', '신산업융합대학 체육과학부', 23),
                            ('실기/실적(예체능실기전형)', '조형예술대학 디자인학부', 17),
                            ('수능/실기/실적(기회균형전형)', '조형예술대학', 17),
                            ('수능/실기/실적(기회균형전형)', '신산업융합대학 체육과학부', 23)]:
        add('STAGE_RESULT', track+' '+unit, date='2027-01-14', stage=1)
        add('PRACTICAL', track+' '+unit, date=f'2027-01-{day}')
    for track in ['실기/실적(예체능실기전형)', '수능/실기/실적(기회균형전형)']:
        add('PRACTICAL', track+' 음악대학', start='2027-01-13', end='2027-01-15')
    add('INITIAL_RESULT', '정시 최종 합격자 및 장학생 발표', date='2027-02-04', tentative=True)
    add('REGISTRATION_DEADLINE', '정시 등록금 납부', start='2027-02-10T09:00:00+09:00',
        end='2027-02-12T16:00:00+09:00', daily_window=['09:00', '16:00'])
    add('ADDITIONAL_RESULT', '정시 미등록 충원 발표 마감', end='2027-02-17T18:00:00+09:00')
    check(len({e['event_key'] for e in cal}) == 17, 'repeated event')
    return cal


def build(folder):
    check(not any((p/'.git').exists() for p in [folder, *folder.parents]), 'outside Git only')
    check(digest(folder/'r.pdf') == REV and digest(folder/'g.pdf') == GREV, 'source revision')
    with pdf.PdfDocument(str(folder/'r.pdf')) as doc:
        rows = extract(doc)
        links, sources = histories(doc, rows)
    with pdf.PdfDocument(str(folder/'g.pdf')) as doc:
        events = schedule(doc)
    for file, data in [('rows.json', rows), ('links.json', links)]:
        path = folder/file
        if path.exists():
            check(path.read_text() == render(data), f'{file} differs')
        else:
            with path.open('x') as out:
                out.write(render(data))
    summary = dict(university='이화여자대학교', university_id=UID, public=False,
                   comparison_allowed=False, prediction_allowed=False, raw_redistribution=False,
                   checked_on='2026-12-23', status='PENDING_SCOPE_REVIEW',
                   results=dict(year=2026, board=BOARD, source_url=RESULT, sha256=REV,
                                locator='1-based PDF page, data row, value column excluding labels',
                                rows_sha256=digest(folder/'rows.json'), scopes=[]),
                   history=dict(years=[2024, 2025, 2026], track=HIGH, pdf_pages=[3, 4],
                                metrics=['school_grade_cut_50', 'school_grade_cut_70'],
                                population='최종등록자', descriptive_candidates=len(links),
                                links_sha256=digest(folder/'links.json'), campus_uuid=None,
                                grade_comparison=False, changes=[
                                    '2024 교과80 면접20 일괄, 진로선택 10%',
                                    '2025 1단계 교과100 5배수, 2단계 1단계80 면접20, 진로선택20%',
                                    '2026 교과100 일괄, 국수영탐 2개 등급 합 5 이내, 지원 자격 변경'],
                                evidence=[dict(url=s['url'], sha256=s['source_sha256'],
                                               section='con_11', table=0, campus=s['portal_label'])
                                          for s in sources]),
                   calendar=dict(year=2027, phase='정시', verification_status='PENDING',
                                 source_url=GUIDE, sha256=GREV, timezone='Asia/Seoul', events=events))
    for track in [HIGH, DOC, INT, REG]:
        matched = [x for x in rows if x['track'] == track]
        cells = [m for r in matched for m in r['metrics']]
        summary['results']['scopes'].append(dict(track=track, phase=matched[0]['phase'],
            routes=len(matched), cells=len(cells), reported=sum(m['value'] is not None for m in cells),
            pdf_pages=sorted({m['pdf_page'] for m in cells}), metrics=LATE if track==REG else EARLY))
    return summary


if __name__ == '__main__':
    os.umask(0o077)
    print(render(build(Path(sys.argv[1]).resolve(strict=True))), end='')

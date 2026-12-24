"""D5 regular admissions. Source spreadsheets and PDFs stay outside Git."""
from copy import deepcopy
from hashlib import sha256
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from zipfile import ZipFile

import d4
from rules import CHECK, field

ROOT = Path.home() / 'LegendStudy_Private/TrackD_20261224'
DEST = Path('data/track_d/d5special.json')
WORKBOOK = dict(
    title='고려대학교 2027학년도 정시모집 대학수학능력시험 점수 산출',
    notice='https://oku.korea.ac.kr/oku/cms/FR_BBS_CON/BoardView.do?BBS_SEQ=1829&BOARD_SEQ=5&CONTENTS_NO=4&MENU_ID=750&SEARCH_SEQ=3&SITE_NO=2&pageNo=1&pagePerCnt=10',
    url='https://oku.korea.ac.kr/ajaxfile/FR_SVC/FileDown.do?GBN=X01&BOARD_SEQ=5&SITE_NO=2&BBS_SEQ=1829&FILE_SEQ=1',
    sha256='763632c9725eecac90752992891ed8cbdb8e234db3dbffc1955e1b65929f9911',
    section='점수산출_게시용 C12:H19, C23:H26 · 변환점수 A2:C102 · 영어 및 한국사 A4:B12',
    pages=[], published=None, revised=None)


def cells(sheet):
    """Read the cached numeric results only. Never execute workbook formulas."""
    path = ROOT/'d5special/ku27.xlsx'
    assert sha256(path.read_bytes()).hexdigest() == WORKBOOK['sha256']
    with ZipFile(path) as book:
        sheet = ET.fromstring(book.read(f'xl/worksheets/sheet{sheet}.xml'))
        return {c.get('r'): float(c.findtext('{*}v')) for c in sheet.iter('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}c')
                if c.get('t', 'n') == 'n' and c.findtext('{*}v')}


def education(previous):
    # The hash identifies the actual HWP member. Its ZIP has a separate digest.
    for n, school, sha, container in [
        (1, '광주교육대학교', 'a38b0b539222235d4e9e507e0f548fa1e3d16f560113513189c172c48e3db900',
         'b759e3ee0bf5251cd7065986500ba2f3f108477d9001a8e878e29697949917b9'),
        (4, '춘천교육대학교', 'f9435dbb5719eec27d2ce71b50ba9a90e4ee4cef9b71d6a1494fe24268ac4645',
         '47b1a4c5dd319fc692088279b5807cb11baec7dfb8dfedc37b600843cab5d1b6'),
    ]:
        gj = n == 1
        path = ROOT/f'd5special/ad{n}.zip'
        assert sha256(path.read_bytes()).hexdigest() == container
        with ZipFile(path) as archive:
            member, = [f for f in archive.infolist() if sha256(archive.read(f)).hexdigest() == sha]
            name = member.filename if member.flag_bits & 0x800 else member.filename.encode('cp437').decode('cp949')
            assert name.startswith(school) and name.endswith('.hwp')
        url = 'https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000'
        src = dict(title=school+' 2028학년도 대학입학전형 시행계획'+('안' if gj else ''),
                   section=('Ⅳ 정시모집 1~6' if gj else '정시모집 1~4')+' · 대교협 1차 공시 모음 '+str(n)+'권',
                   notice=f'https://www.adiga.kr/uct/ces/archiveView.do?menuId=PCUCTCES1000&prtlBbsId={27032+n}',
                   pages=[], url=url+('256172&fileSn=1' if gj else '256181&fileSn=2'),
                   sha256=sha, archive_sha256=container, member=name, published='2026-05-15', revised=None)
        entries = [('general', '일반전형', 56), ('adult', '만학도전형', 15), ('rural', '농어촌학생전형', None),
                   ('support', '기초/차상위/한부모전형', None)] if gj else [
                   ('general', 5, 120), ('support', 6, None), ('rural', 7, None), ('access', 8, None)]
        for key, track, seats in entries:
            prior = 'd3edu-x28-general' if gj else f'p28-630-{track}'
            r = deepcopy(previous[prior])
            checks = dict(graduate='고교 졸업(예정)자이거나 법령상 동등 이상의 학력이 있나요?',
                          csat='2028학년도 수능 국어·수학·영어·통합사회·통합과학·한국사에 모두 응시했나요?'
                          if gj else '국어·수학·영어·사회 또는 과학탐구·한국사 성적이 모두 있나요?')
            if key == 'rural':
                checks.update(graduate='초·중등교육법 제2조의 고교 졸업(예정)자인가요?' if gj else
                              '국내 고교 졸업(예정)자로 특수목적고 출신이 아닌가요?',
                              rural='지정 농어촌·도서벽지 중고교 6년과 부모·본인 거주, 또는 초중고 12년과 본인 거주 요건을 충족하나요?')
                if not gj:
                    checks['continuity'] = '태백시도 인정돼요. 연속 이수와 행정구역 변경 등 대학의 거주 기준을 확인했나요?'
            elif key == 'adult':
                checks['age'] = '2028년 3월 1일 기준 만 30세 이상인가요?'
            elif key == 'support':
                checks['support'] = '법정 수급자·수급권자·차상위계층·한부모가족 지원 대상 중 하나에 해당하나요?'
            elif key == 'access':
                checks['access'] = '본인이 장애인복지법 제32조의 등록 장애인 또는 보훈 등록 상이등급자인가요?'
            intro = f'{seats}명 계획이에요. ' if seats else '수시 결원이 있을 때만 이월 선발해요. '
            if gj:
                intro += '전형기간 자율화 대상이에요. ' if key == 'adult' else ''
                r.update(id='d5special-gj28-'+key, track='수능위주('+track+')', formula='gj',
                         mode='d5special', complete=True, precision=2, maximum=1002,
                         english=list(range(250, 160, -10)), history=[2, 2, 1.5, 1.5, 1, 1, .5, .5, 0],
                         fields=[field(k, label+' 백분위', 0, 100) for k, label in
                                 [('ko', '국어'), ('math', '수학'), ('inq1', '통합사회'), ('inq2', '통합과학')]]
                                + [field('english', '영어 등급'), field('history', '한국사 등급')],
                         note=intro+'시행계획안의 수능 환산점수예요. 국어 백분위, 수학 백분위, 탐구 두 과목의 평균 백분위에 각각 2.5를 곱하고 '
                         '영어와 한국사 가산점을 더해요. 최저는 없어요. 수능 90%와 출결 10%의 합계는 출결표가 없어 계산하지 않아요. 학교폭력 감점 전 기준이에요.')
                if key == 'general':
                    r.update(supersedes=prior, basis=[r['source']])
            else:
                r.update(id='d5special-cc28-'+key, supersedes=prior, formula='cc',
                         mode='d5special-cc', minimum_source=r['source'],
                         english=[100,95,88,76,59,39,22,10,0], history=[10,9.8,9.6,9.4,0,0,0,0,0],
                         note=intro+r['note']+' 국어·수학 각 33.3%, 영어·탐구 각 16.7%예요. '
                         '표준점수의 최종 환산식이 없어 영어와 한국사 가점만 계산해요.')
                r['fields'].append(field('history', '한국사 등급'))
            r.update(revision='d-20261224.5', places=seats, source=src, checks=checks)
            r['fields'].extend(field(k, text, options=CHECK) for k, text in checks.items())
            yield r


def build():
    previous = d4.d3.merge(d4.previous(), d4.additions())
    rows = []

    def upgrade(key, doc, complete=True):
        r = deepcopy(previous[key])
        assert not r['complete'] and r['phase'] == '정시'
        assert sha256((ROOT/doc).read_bytes()).hexdigest() == r['source']['sha256']
        r.update(id='d5special-'+key, revision='d-20261224.5', supersedes=key,
                 complete=complete, mode='d5special')
        rows.append(r)
        return r

    table = cells(2)
    assert all(table[f'A{102-i}'] == i for i in range(101))
    english, history = ([-cells(n)[f'B{i}'] for i in range(4, 13)] for n in (3, 4))
    for suffix in ('general', 'academic', 'social', 'rural', 'special', 'vocational'):
        r = upgrade('guide-2027-69-'+suffix, '../TrackC_20261223/korea27.pdf')
        assert r['english'] == english and r['history'] == history
        r['basis'] = [r['source']]
        r['basis'][0]['pages'] = [4, 5, 17, 18]
        vocational = suffix == 'vocational'
        kinds = ['선택', '사회', '과학'] + (['직업'] if vocational else [])
        categories = ['선택', '자연' if suffix in ('special', 'vocational') else '자연·의학',
                      '가정교육·간호', '인문']
        if suffix in ('general', 'social', 'rural'):
            categories.extend(['체육교육', '디자인조형'])
        if suffix == 'general':
            categories.append('사이버국방')
        if suffix == 'special':
            categories[2] = '가정교육'
        elif vocational:
            categories[2] = '간호'
        r.update(formula='ku', precision=4, source=WORKBOOK,
                 inquiry=[table[f'B{102-i}'] for i in range(101)],
                 fields=[field('stream', '요강에서 지원 가능한 모집단위의 계열', options=categories),
                         field('ko', '국어 표준점수', 0, 200), field('math', '수학 표준점수', 0, 200),
                         *[f for i in (1, 2) for f in (
                             field(f'inq{i}', f'탐구 {i} 백분위', 0, 100),
                             field(f'inq{i}_kind', f'탐구 {i} 구분', options=kinds))],
                         *r['fields']],
                 ratio=[None]+[.8 if suffix == 'academic' or i == 6 else .7 if i in (4, 5) else 1
                                for i in range(1, len(categories))],
                 note='서울캠퍼스 공식 계산기의 수능 반영점수예요. 자연·의학·가정교육·간호·사이버국방은 과탐 과목별 3%를 더해요. '
                      '디자인조형은 수학을 제외해요. 지원 가능 모집단위는 요강을 확인하세요. 학생부·실기·면접과 학교폭력 감점 전이에요.')
        if vocational:
            r['vocational'] = [table[f'C{102-i}'] for i in range(101)]
    for suffix in ('regional', 'general'):
        r = upgrade('guide-2027-19-'+suffix, '../TrackC_20261223/snu27.pdf', False)
        regional = suffix == 'regional'
        group = '지원자' if regional else '1단계 합격자'
        r['source']['pages'] += [79, 80]
        types = ['선택', '① 제2외국어·한문 필수', '②-1·②-2 과탐 조정']
        if not regional:
            types.append('③ 학부대학 광역·자유전공학부')
        r.update(formula='snu', precision=4, maximum=60 if regional else 80,
                 fields=[field('stream', '요강 75~76쪽의 수능 응시 유형', options=types),
                         field('ko', '국어 표준점수', 0, 200), field('math', '수학 표준점수', 0, 200),
                         *[field(f'inq{i}', f'탐구 {i} 표준점수', 0, 100) for i in (1, 2)],
                         *r['fields'], field('language', '①만 · 제2외국어 또는 한문 등급'),
                         field('science', '②만 · 과탐 응시 조합', options=['선택', 'Ⅰ+Ⅰ', 'Ⅰ+Ⅱ', 'Ⅱ+Ⅱ', '허용 직업탐구']),
                         *[dict(field(k, f'공식 자료가 있을 때만 · 모집단위 {group} 수능 {t}점', -30, 605), step=.1)
                           for k, t in [('cohort_min', '최저'), ('cohort_max', '최고')]]],
                 note='국어·수학·탐구에 영어·한국사와 유형별 감점·조정을 반영해요. '
                      '②는 미적분 또는 기하, ②-1은 물리·화학 중 한 과목 이상이 필요해요. Ⅰ+Ⅱ는 서로 다른 분야여야 해요. '
                      '직업탐구 허용 조합과 복수 유형은 요강 76쪽을 확인하세요. '
                      f'같은 모집단위 {group}의 실제 최고·최저점이 없으면 환산 전 합계만 보여드려요.')
    for name, count in [('jj', 7), ('cb', 4)]:
        for i in range(1, count+1):
            r = upgrade(f'p28-{name}-exam-{i}', f'expand28/{name}.pdf')
            if name == 'cb':
                for f in r['fields']:
                    if f['key'].startswith('max_'):
                        f['key'] = f['key'][4:]+'_max'
                r['note'] += ' 영역별 기본점수와 실질점수를 더해 최종 합계만 소수 둘째 자리까지 반올림해요.'
            else:
                if 'inq' in r['weights']:
                    r['fields'].append(field('voc', '직업탐구 응시 때만 · 직업탐구 백분위', 0, 100))
                    r['note'] += ' 응시한 탐구 중 가장 높은 백분위 하나를 반영해요.'
                elif 'inq2' in r['weights']:
                    r['note'] += ' 통합과학만 반영해요.'
                r['checks']['csat'] = '한국사를 포함해 해당 모집단위의 필수 수능 영역에 모두 응시했나요?'
                r['fields'].append(field('csat', r['checks']['csat'], options=CHECK))
                r['note'] += ' 가산점으로 배점을 넘겨도 인정하며 소수 첫째 자리까지 반올림해요.'
    for school in ('tech28-sat-stem', 'tech28-sat-social', 'unist28-sat', 'kent28-sat'):
        r = upgrade('sp-'+school, 'special/'+school.split('-')[0]+'.pdf')
        if school.startswith('unist'):
            r['source']['pages'] = [2, 4, 11, 12]
            r['scope'] = '이공 무학과'
            r['note'] += ' 2028학년도에는 정시 반도체 모집이 폐지됐어요. 필수 반영영역 미충족은 0점이에요.'
        elif school.startswith('tech'):
            if r['stem']:
                r['fields'][2].update(key='inq2')
            else:
                r['fields'][2:3] = [field('inq1', '통합사회 백분위', 0, 100),
                                     field('inq2', '통합과학 백분위', 0, 100),
                                     field('voc', '직업탐구 응시 때만 · 성공적인 직업생활 백분위', 0, 100)]
                r['note'] += ' 응시한 탐구 중 상위 1개를 자동으로 반영해요.'
        else:
            r['note'] += ' 대학 공식 예시의 수능 400점과 A등급은 최종 380점이에요.'
    rows.extend(education(previous))
    assert len(rows) == 31 and len({r['supersedes'] for r in rows if 'supersedes' in r}) == 28
    return rows


if __name__ == '__main__':
    DEST.write_text(json.dumps(build(), ensure_ascii=False, indent=2)+'\n')

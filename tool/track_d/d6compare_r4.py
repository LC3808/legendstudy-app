"""Additional 2025 comparisons, independent of Track C import and student records."""
from hashlib import sha256
import json
from pathlib import Path
import re

from build import OUT, digest
from d4_compare import compact
from rules import field

ROOT = OUT / 'd6compare' / 'r4'
# 2025 formula and 2026 results of 2025 entrants, respectively.
PINS = {
    29: (
        '8fadfb00ca3205e7820e37caa69e31efa1bebc63869f21026967cc1177e02ebd',
        '5770fed4dcb98d5481a5f7abc54b81689a8cdbe19a04ebfb4401356b7a4511c1',
    ),
    30: (
        '8b59dca8d3d281421788d31d3d471e8179dae03b047b6212accdcc0bd5f91b34',
        '5ebc3297d1e39cdc5b3ef2dc2b1eb463a69df0d18765ceda0c192c4561f1426f',
    ),
    138: (
        'd587645f8cc202d14617370340011ebdf4e4d9deb8280756da9251f6b90103da',
        'be502c2f7295d7a1be8fab33fe59db4f8f0e7134f7dd54e0dc80d0b88c3f364b',
    ),
    36: (
        'd91a4fd1cc652bb428d5448327cee66403eb24fd3ecd5dfbacc34086309d1081',
        'd3146e149895f6dfaf36163860284d80619d983d2d2239aefc99f1d72fc2f881',
    ),
    141: (
        'e9fec740db3b1a45a3221048736292bcc81ff74f772e910d8ea90f40c09c43b8',
        '69d279bc632b762b64fad42c4390d8ad8352b0aef36c0526e1e63b5c7bff69f6',
    ),
    146: (
        '4e874e7a9da1ef1986767c31bffb55069512035a2fcfaa889d0fe32222159428',
        '821c56366f4e1df9f493493c0b576fe7348e56eb28096d61cd268ea6d60410b2',
    ),
    2660: (
        'd6f8aab05eb53e66c22ff18394f8458406040bac3922d65c610f1b0581021b27',
        '08edd005b5bdb9614d2208b9ce858665aec48b3cf059b3d4179aa87396a6eaac',
    ),
}

# Each group stays under its own published track, population, unit and cohort.
POLICY = {
    29: ('충남대학교', '대전광역시유성구', 'cnu25', 100, {1:'일반전형', 2:'지역인재전형'},
         '기술·가정, 제2외국어, 한문까지 확인해요. 진로선택은 성취도 분포가 필요해요. 전문교과는 제외한 일반계 기준이에요.',
         '1009080706050403020', '성취도B의학생비율+성취도C의학생비율', '100.0~96.196.0~89.1', '졸업자:3학년2학기까지계산'),
    30: ('충북대학교', '충청북도청주시서원구', 'cbnu25', 80,
         {0:'학생부교과(학생부교과전형)',1:'학생부교과(지역인재전형)'},
         '모집요강에 지정된 과목인지 확인해요. 같은 학년 두 학기에 걸친 과목의 등급점수를 평균해요. 진로선택 B·C는 성취도 분포가 필요해요.',
         '졸업자:3학년2학기까지계산', '×4.0+40', '109.598.587.5740', '학기별과목석차등급점수를산술평균하여반영',
         '사회(한국사포함)', '성취도B의학생비율+성취도C의학생비율', '100.0~96.196.0~89.1'),
    138: ('세종대학교', '서울특별시광진구', 'sejong25', 1000, {0:'지역균형전형',1:'항공시스템공학특별전형'},
          '3학년 1학기까지 인문은 국어·수학·영어·사회, 자연은 국어·수학·영어·과학을 반영해요. 자유전공은 국어·수학·영어 50단위 초과 시 공통·일반 80%, 진로 20%로 계산해요.',
          '자유전공학부80%20%', '반영교과(국어,수학,영어)교과목총이수단위가50단위이하',
          '100099098095090080070050001000980900', '인문,자연,예체능계열반영비율가중치미적용',
          '점수산출활용지표:석차등급및이수단위', '소수점아홉째자리에서절사하여여덟째자리까지사용함', '졸업자:3학년1학기까지계산'),
    36: ('서울과학기술대학교', '서울특별시노원구', 'seoultech25', 1000, {0:'학생부교과(고교추천전형)'},
         '3학년 1학기까지 반영 과목 90단위 이상이 필요해요. 창의융합대학 자유전공은 자연계열을 선택하세요.',
         '90단위이상', '1,00099098097096080050025001,000980960', '소수셋째자리에서반올림', '건축학부건축학전공'),
    141: ('숙명여자대학교', '서울특별시용산구', 'smwu25', 1000, {0:'지역균형선발전형'},
          '한국사 포함 6개 교과와 진로선택 상위 3과목을 반영해요. 성취도가 같으면 이수단위가 높은 과목부터 반영해요.',
          '(11-환산석차등급)×100', '성취도ABC등급135', '졸업자는3학년2학기까지반영'),
    146: ('아주대학교', '경기도수원시', 'ajou25', 100, {0:'학생부교과(고교추천전형)'},
          '3학년 1학기까지 국어·수학·영어·사회·과학을 교과별로 계산해요. 진로선택은 교과별 상위 3개까지 반영해요.',
          '1009998959085756501009890', '교과별로상위3개까지반영', '총점(100점만점)=∑(교과별평균등급점수)반영교과수'),
    2660: ('인천대학교', '인천광역시연수구', 'inu25', 9,
           {0:'학생부교과(교과성적우수자전형)', 1:'학생부교과(지역균형전형)'},
           '3학년 1학기까지 반영 4교과의 석차등급만 산술평균해요. 패션산업학과와 디자인학부는 인문 기준이에요.',
           '사회(한국사포함)', '고교졸업자및졸업예정자모두3학년1학기까지만반영함', '자연계열(패션산업학과제외)'),
}


def document(code, year, section):
    school, address = POLICY[code][:2]
    path = ROOT / f'{code:07d}-{year}.html'
    key = PINS[code][year-2025]
    assert digest(path) == key
    head, block = path.read_text().split(f'id="con_{section}"')
    assert school+'즐겨찾기' in compact(head) and '주소'+address in compact(head)
    title = '2025학년도전형별주요사항' if year==2025 else '2025학년도전형결과'
    assert title in compact(head[-1250:])
    src = dict(title=f'{school} 어디가 {year} 공개 자료',
               url='https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000'
                   f'&searchSyr={year}&unvCd={code:07d}', sha256=key, pages=[],
               section='2025학년도 학생부교과 '+('산출 방법' if year==2025 else '최종등록자 전형 결과'))
    return block.split('id="con_')[0], src


def observations(code, table, text, track, maximum):
    body = re.split(r'<table\b', text, flags=re.I)[table+1]
    cells = [[compact(v) for v in re.findall(r'<t[dh]\b.*?>(.*?)</t[dh]>', row, re.I | re.S)]
             for row in re.findall(r'<tr\b.*?>(.*?)</tr>', re.split('</table',body, flags=re.I)[0], re.I | re.S)]
    assert cells[0] == ['모집단위',track]
    grade = code==2660
    start = 3 if code==36 else 4
    assert any('최종등록자교과성적학생부등급(산술평균등급)' in cell if grade else
               '환산점수' in cell for row in cells[:start] for cell in row)
    assert '최종등록자' in compact(text)
    col = 7 if grade else 4
    assert [re.sub('[^0-9]', '', v) for v in cells[start-1]] == ['50','70','50','70']
    if code==36:
        assert cells[3][6]=='1,000점' and re.search(r'rowspan="28"',body[:22000])
    if code==138:
        assert '최종등록자1인의성적을기입함' in compact(text)
        if table==0:
            assert cells[4][0]=='자유전공학부' and cells[4][6]=='1000' and len(cells)==38
            assert re.search(r'rowspan="34"',body[:22000])
    for i,row in enumerate(cells[start:],start):
        inherited = (code==36 or (code==138 and table==0)) and i>start
        assert len(row)==(8 if inherited else 9)
        if code!=36 and not inherited and not grade:
            assert float(row[6])==maximum
        if not all(re.fullmatch(r'[0-9]+(?:[.][0-9]+)?',x) for x in row[col:col+2]):
            continue
        a,b = map(float,row[col:col+2])
        if code==138 and a==b:
            # Both published cells could refer to the same lone enrollee.
            continue
        if not (0<a<=maximum and 0<b<=maximum) or (a>b if grade else a<b):
            continue
        label = '교과 평균 등급' if grade else '학생부 환산점수'
        yield row[0], [dict(key='mean', label=f'{label} {stat}% 컷', value=value,
                            unit='등급' if grade else '점', locator=['con_32',table,i,col+j],
                            source_metric=('school_grade' if grade else 'converted_score')+f'_cut_{stat}')
                       for j,(stat,value) in enumerate([(50,a),(70,b)])]


def comparisons(revision):
    ids = {s['name']:s['id'] for s in json.loads(Path('data/track_d/required.json').read_text())}
    for code,(school,_,formula,maximum,tracks,note,*anchors) in POLICY.items():
        policy,basis = document(code,2025,31)
        outcome,src = document(code,2026,32)
        assert all(key in compact(policy) for key in anchors), code
        for table,track in tracks.items():
            assert track in compact(policy)
            scope = ('반영 4교과 산술평균 등급' if code==2660 else f'학생부 환산점수 ({maximum}점 만점)')
            uid = ids[school]
            refs = []
            for name,metrics in observations(code,table,outcome,track,maximum):
                route = '|'.join((uid, '2025', '본교', track, name))
                refs.append(dict(name=name, route_id='adiga25-'+sha256(route.encode()).hexdigest()[:24],
                    university_id=uid, metrics=metrics, source=src['url'], sha256=src['sha256'], revision=revision,
                    page=None,basis=f'2025학년도 {school} 본교 {track} · {name} · 최종등록자 · {scope}'))
            refs.sort(key=lambda x:x['name'])
            assert len(refs)==len({ref['name'] for ref in refs}) and refs
            fields = [dict(field('mean',scope,1 if code==2660 else 0,maximum),step=0.01),
                      field('department','같은 모집단위',options=[ref['name'] for ref in refs])]
            if code in (36,138,2660):
                options = ['확인 필요','인문','자연']
                if code==36:
                    options.append('건축학부 건축학전공')
                if code==138 and table==0:
                    options.append('자유전공학부')
                fields.append(field('series','해당 모집단위의 반영 계열',options=options))
            fields.append(field('same_basis','2025학년도 반영 교과와 학기, 모집단위가 모두 일치하나요?',options=['확인 필요','일치해요']))
            yield dict(id=f'd6-ref-25-{code}-{table}',university=school,university_id=uid,campus='본교',
                       year=2025,phase='수시',track=track,scope=scope,stage='statistics',mode='indicator',
                       school=True,scale=9,all_subjects=code==29,basis_kind='manual',complete=False,checks={},
                       revision=revision,formula='d5cmp_'+formula,benchmarks=refs,source=src,basis=[basis],
                       fields=fields,note=f'2025학년도 9등급제 기준이에요. {note} 직접 입력할 때는 당시 동일 기준의 공식 수치만 사용하세요.')

"""Compile approved 2028 plan tables against the existing D2 minimum rules."""
from copy import deepcopy
from hashlib import sha256
import json
from pathlib import Path

from rules import field, CHECK

DATA = Path('data/track_d')
PRIVATE = Path.home() / 'LegendStudy_Private/TrackD_20261224'
SOURCES = {
    'gn28': ('강원대학교 강릉캠퍼스 2028학년도 대학입학전형시행계획',
             'https://admission.kangwon.ac.kr/admission/cmmn/download.do?dn=temp_1779943330342100.tmp&path=/DATA/gwnu/1606',
             '1e8f3973d8e4ac3968cb5f869ed7c662733f689ddf691d8045627d5947237268'),
    'kw': ('강원대학교 춘천캠퍼스 2028학년도 대학입학전형시행계획',
           'https://admission.kangwon.ac.kr/admission/cmmn/download.do?dn=20260611034926546.pdf&path=/bbs/20260611135835',
           '61c542430f68670397b52474fd08dc9413a044d5c2f5d7eead72cdfb56106d9b'),
    'gnu': ('경상국립대학교 2028학년도 대입전형 기본계획',
            'https://www.gnu.ac.kr/common/nttFileDownload.do?fileKey=e1af667e8d0e114ba69780c916a4be2a',
            '93b0a9cbf35ac345567c2ae99c280538d739c4cc9e0762cfcb3f60dd1a9386d2'),
}
BASIC = '국어 영어 수학 사회 과학'.split()
AID = '기초생활 수급권자·수급자, 차상위계층, 한부모가족 지원 대상 중 하나에 해당하나요?'
DOMESTIC = '고교 졸업(예정) 또는 법령상 동등 이상 학력인가요?'


def residency(area):
    return ('2022학년도 이후 중학교 입학자는 비수도권 중학교와 '+area+
            ' 고교 전 과정 이수와 재학 중 각 학교 소재 지역 거주 조건을 충족하나요? 이전 입학자는 예를 선택하세요.')


def official(r, key, pages):
    title, url, digest = SOURCES[key]
    r['minimum_source'] = r['source']
    r['source'] = dict(title=title, url=url, sha256=digest, pages=pages, published=None if key=='gn28' else '2026-04-30',
        revised=None, section='수시 지원 자격·배점·학생부 반영·수능 최저 (PDF 페이지)')


def kangwon(r, scale):
    track, scope = r['track'], r['scope']
    pe = '실기' in track
    regional = '강원인재' in track
    checks = dict(graduate=DOMESTIC)
    page = 15
    if regional:
        checks = dict(region='강원 지역 고교에서 입학부터 졸업(예정)까지 전 과정을 이수했나요?')
        if '간호학과' in scope or '정성' in track or '저소득' in track:
            checks['resident'] = residency('강원')
    if '저소득' in track:
        checks['aid'] = AID
        page = 16 if regional else 23
    elif '지역의사' in track:
        checks = dict(service_intent='복무형 지역의사가 되려는 지원자인가요?',
            middle='시행령 별표 2 지정 지역 중학교 전 과정 이수·졸업과 그 기간 지역 거주 요건을 충족하나요?',
            region='시행령 별표 2 해당 진료권 고교 전 과정 이수·졸업(예정)과 그 기간 거주 요건을 충족하나요?')
        page = 19
    elif '정성' in track:
        page = 18 if regional else 17
    elif '특수교육' in track:
        checks['special'] = '대학이 정한 특수교육대상자 자격에 해당하고 증명 서류를 제출할 수 있나요?'
        page = 24
    elif pe:
        page = 21
    gangneung = r['campus']=='제3캠퍼스'
    if gangneung:
        assert '치의예과' in scope
        official(r,'gn28',[17,26,27,28,29])
    else:
        official(r,'kw',[page,32,33,34,35])
    r.update(formula='rank_attendance', checks=checks, subjects=['국어','영어','사회'] if pe else BASIC,
        rank=[500,470,430,380,100] if scale==5 else [500,500,470,455,430,395,380,100,100],
        career=[500,481,461,441,400] if scale==5 else [500,500,481,471,461,451,441,400,400],
        semesters=5, maximum=1003)
    r['fields'] += [field('absences','미인정 결석 일수',0,1100),field('late','미인정 지각·조퇴·결과 합계',0,3300)]
    return (('강릉캠퍼스 ' if gangneung else '춘천캠퍼스 ')+('국어·영어·사회' if pe else '국영수·사회·과학')+' 석차 과목의 등급과 '+
        ('성취도' if scale==5 else '대학 지정 등급별 성취도 환산점')+
        '를 학점으로 가중해요. 졸업자도 3학년 1학기까지, 출결은 +3점부터 −15점까지 반영해요.'+
        (' 1단계 교과점수예요.' if '정성' in track else ' 실기·면접은 제외해요.' if pe or page==24 else ''))


def gyeongsang(r):
    track, scope = r['track'], r['scope']
    official(r,'gnu',[8,9,10])
    checks = dict(domestic='국내 고교 졸업(예정) 또는 동등 이상 학력인가요?')
    if '지역인재' in track:
        checks = dict(region='경남·부산·울산의 초중등교육법상 고교에서 입학부터 졸업(예정)까지 전 과정을 이수했나요?')
        if '간호' in scope or '의예' in scope or '약학' in scope:
            checks['resident'] = '의·약·간호 지원자만 확인하고 수의예과는 예를 선택하세요. '+residency('경남·부산·울산')
    if '수급자' in track:
        checks['aid'] = AID
    special = any(x in scope for x in ['수의예','약학','의예'])
    if '체육교육' in scope:
        r['fields'].append(field('department','선택한 모집단위',options=['선택 전','체육교육과','그 외']))
    r.update(formula='rank_share', checks=checks, subjects=BASIC+['한국사'], rank=[200,160,120,80,0],
             semesters=5, maximum=800 if special else 1000)
    return ('국영수·사회·과학·한국사에서 등급 80%와 성취도 20%를 반영해요. 체육교육과는 수학을 빼요. '
            '사회·과학 융합선택이 있으면 최소 학점 기준 확인 전까지 합계를 표시하지 않아요. '
            '수의예·의예·약학·체육교육과는 교과 800점, 나머지는 1,000점 기준이에요.')


def kyungpook(r):
    track, scope = r['track'], r['scope']
    checks = r['checks']
    page = 13
    if '지역인재' in track:
        page = 14
        checks['region'] = '대구·경북 소재 초중등교육법상 인정 고교에서 모든 교육과정을 이수하고 2028년 2월까지 졸업(예정)인가요?'
        if any(x in scope for x in ['간호','약학','치의예','의예과']) and '수의예' not in scope:
            checks['middle'] = ('간호·약학·의예·치의예 지원자가 아니면 예를 선택하세요. '+residency('대구·경북'))
        if '기초' in track:
            page = 15
            checks['aid'] = '원서접수 마감일 기준 '+AID+' 차상위는 급여 수급자와 주민등록상 동거해야 해요.'
    if r['phase']=='정시':
        checks['transfer'] = '수시 미충원 이월 모집이 열려 수시와 동일한 방법으로 선발하나요?'
        r['source']['pages'].append(48)
    r['source']['pages'] = sorted(set(r['source']['pages']+[page,46,49,50]))
    r['source']['section'] = '교과 이수·등급 환산·지원 자격·수능 최저'
    if '체육교육과' in scope:
        r['fields'].append(field('department','선택한 모집단위',options=['선택 전','체육교육과','그 외']))
    r.update(formula='rank_only', subjects=BASIC+['한국사'], rank=[400,380,360,300,0],
             semesters=5, maximum=400)
    return ('국영수·사회·과학·한국사 중 석차가 있는 과목을 3학년 1학기까지 학점으로 가중해요. '
            '체육교육과는 과학을 빼요. 교과 400점 기준이며 서류 정성평가 100점은 별도예요. '
            '상위 10개 과목 대상인 생태환경대학·과학기술대학·자율미래인재학부는 제외해요.')


def jeju(r, scale):
    track = r['track']
    checks = r['checks']
    page = 10 if '일반' in track else 12
    if '수의예과' in r['scope'] and 'middle' in checks:
        checks['middle'] = '수의예과 지원자는 예를 선택하세요. 약학과 지원자 중 '+residency('제주')
    if '고른기회' in track:
        page = 14
        checks.update(region='제주도 내 인정 고교에서 입학부터 졸업(예정)까지 전 과정을 이수했나요?',
                      middle=residency('제주'),aid=AID)
    if '지역의사' in track:
        district, page = ('서귀포시',16) if '서귀포시' in track else ('제주시',15) if '제주시' in track else ('제주도',17)
        checks.update(middle='제주도 내 인정 중학교에서 전 과정을 이수·졸업하고 그 기간 제주도에 거주했나요?',
            region=district+' 소재 인정 고교에서 입학부터 졸업(예정)까지 전 과정을 이수하고 그 기간 해당 지역에 거주했나요?',
            service_intent='의사 면허를 취득한 후 '+district+'에서 10년간 의무복무할 의사가 있나요?')
    checks['calc'] = '학생부 성적이 국내 고교에서 2개 학기 이상 있고 대학 기준에 맞게 산출 가능한가요?'
    if 'minimum_source' not in r:
        r['minimum_source'] = r['source']
    r['source'] = deepcopy(JJ_SOURCE)
    r['source'].update(pages=[page,41,42,43,48],section='전형별 자격·배점·상대점수·진로 및 융합선택·최저')
    r.update(formula='relative_mean', subjects=BASIC+['한국사'], rank=JJ_BASE['points'], mids=JJ_BASE['mids'],
             bounds=JJ_BASE['bounds'], career=[1000,1000,970,970,940] if scale==5 else [1000,970,940],
             semesters=5 if scale==5 else 6, maximum=850 if '체육교육' in r['scope'] else 1000)
    return ('국영수·사회(역사·도덕 포함)·과학을 학점으로 가중해요. '+
            ('2028년 2월 졸업 예정자는 3학년 1학기까지 원점수·평균·성취도 분포로 상대점수를 계산해요. 융합선택은 반영할 3과목만 입력하세요.'
             if scale==5 else '2022년 2월부터 2027년 2월까지 졸업자는 전 학기와 진로선택 상위 3과목을 반영해요.')+
            (' 교과 850점이며 실기는 별도예요.' if r['maximum']==850 else ''))


# Adiga 2028 first submission. Pin both the outer ZIP and the actual
# university document. Publication date refers to Adiga's collection.
ARCHIVES = {
    1: ('256172',1,'b759e3ee0bf5251cd7065986500ba2f3f108477d9001a8e878e29697949917b9'),
    4: ('256181',2,'47b1a4c5dd319fc692088279b5807cb11baec7dfb8dfedc37b600843cab5d1b6'),
}
FILES = {
    '전북대학교[전북][본교]': '864a752c954349f9777868999abf83448e94e78b9b7f1f6dc61203adfed13a15',
    '전남대학교[광주][본교]': 'cf28bf1bcfc666e1f37add1fe1d4343ec438ecf28bbb5cf64b1d8cb4a00c17a1',
    '전남대학교[전남][제2캠퍼스]': 'cf28bf1bcfc666e1f37add1fe1d4343ec438ecf28bbb5cf64b1d8cb4a00c17a1',
    '충남대학교[대전][본교]': 'a9c04e1f24760a84f5cc9d7358bcb355afb5e20af9a112f94e618fd67466630c',
    '가톨릭대학교[경기][본교]': '188be0b7f709dc4d11cac58ee4154b049893f1bb7100aa98e3110a0fc2c88f5d',
    '가톨릭대학교[서울][제2캠퍼스]': '2686839eb071d1a2deff67cb67b45e684065abab0c712c965c788f05af5578ea',
}


def archive_members():
    import zipfile
    verified = {}
    for part,(file_id,sn,digest) in ARCHIVES.items():
        path = PRIVATE/f'd5special/ad{part}.zip'
        assert sha256(path.read_bytes()).hexdigest()==digest
        with zipfile.ZipFile(path) as bundle:
            for name in bundle.namelist():
                label = name
                key = label.split('_2028_')[0]
                if key not in FILES:
                    continue
                assert sha256(bundle.read(name)).hexdigest()==FILES[key]
                verified[key] = dict(url=f'https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId={file_id.zfill(20)}&fileSn={sn}',
                    sha256=FILES[key],archive_sha256=digest,member=label,published='2026-05-15',revised=None)
    assert set(verified)==set(FILES)
    return verified


def source_plan(r,archive,key,pages):
    r['minimum_source'] = r['source']
    draft = r['university'] in ('전북대학교','전남대학교')
    r['source'] = dict(archive[r['university']+key],pages=pages,
        title=r['university']+' 2028학년도 대학입학전형 시행계획'+('(안)' if draft else ''),
        section='대교협 1차수 배포본 · 지원 자격·교과성적·수능 최저 (원문 파일 기준)')


def choose(r,*options):
    r['fields'].append(field('department','지원 모집단위',options=['선택 전',*options]))


def attendance(r):
    r['fields'] += [field('absences','미인정 결석 일수',0,1100),field('late','미인정 지각·조퇴·결과 합계',0,3300)]


def jeonbuk(r,scale,archive):
    track,scope=r['track'],r['scope']
    page=25
    checks=dict(graduate=DOMESTIC)
    honam='호남권(전북·광주·전남)'
    if '지역의사' in track:
        district=track.split('-')[-1][:-1]
        area={'광역권':(31,honam),'전주권':(32,'전주·김제·완주·진안·무주'),'군산권':(33,'군산'),
              '익산권':(34,'익산'),'정읍권':(35,'정읍·고창·부안'),'남원권':(36,'남원·장수·임실·순창')}
        page,high=area[district]
        checks=dict(middle=honam+' 내 인정 중학교 전 과정을 마치고 그 기간 학교 소재 지역에 거주했나요?',
            region=high+' 소재 인정 고교 전 과정 이수·졸업(예정)과 그 기간 거주 요건을 충족하나요?',
            service_intent=district+' 전형에 지정된 지역에서 의사 면허 취득 후 10년간 의무복무할 의사가 있나요?')
    elif '지역인재' in track:
        page=28 if '기회균형' in track else 27 if '2유형' in track else 26
        area='전북' if page==27 else honam
        checks=dict(region=area+' 인정 고교에서 전 과정을 이수하고 졸업(예정)인가요?')
        if page==28:
            checks['aid']=AID+' 차상위는 복지급여 또는 확인서 발급 대상 가구인지 확인하세요.'
        if any(s in scope for s in ('간호학','약학','치의예','의예과')):
            checks['resident']='간호·약학·의예·치의예 외 지원자는 예를 선택하세요. '+residency(area)
        if page==27 and '수의예' in scope:
            checks['family']='수의예 지원자는 전북 소재 고교 입학부터 졸업까지 부모 중 한 분과 본인이 모두 전북에 거주했나요? 그 외는 예를 선택하세요.'
    # Ordered Korean, maths, English, social studies, science.
    human=[30,20,20,20,10]
    bio=[20,30,20,10,20]
    science=[20,30,20,5,25]
    if '생활과학계열' in scope:
        choose(r,'인문사회계열','생활과학계열','환경생명자원계열')
        groups=[human,[25,25,20,15,15],bio]
    elif '자연과학계열1' in scope:
        choose(r,'자연과학계열1(스포츠과학과 제외)','그 외')
        groups=[bio,science]
    elif '어문교육' in scope and '간호학' in scope:
        choose(r,'어문교육계열','간호학과')
        groups=[human,bio]
    elif '수의예' in scope and '약학' in scope:
        choose(r,'수의예과','약학과')
        groups=[bio,science]
    elif '융합자율전공' in scope:
        groups=[[30,20,20,15,15]]
    elif '수학과학교육' in scope:
        groups=[[15,30,20,5,30]]
    elif '간호학과' in scope:
        groups=[bio]
    else:
        assert '의예과' in scope or '약학과' in scope,scope
        groups=[science]
    source_plan(r,archive,'[전북][본교]',([11] if page>=31 else [])+[page,44,45,47,48,49])
    r.update(formula='subject_share',checks=checks,weights=groups,semesters=5,maximum=1000,
        subjects=['국어','수학','영어','사회','과학']+(['한국사'] if scale==9 else []),
        rank=[100,80,60,40,20] if scale==5 else [100,96,88,77,62,47,36,28,24],
        career=[100,90,80,70,60] if scale==5 else [100,80,60])
    return ('전북대 시행계획(안). 졸업자도 3학년 1학기까지 반영해요. '+
            ('등급 80%·성취도 20%이며 5단계 성취도 과목 기준이에요.' if scale==5 else '한국사는 사회에 포함하며 진로선택은 3단계 성취도 기준이에요.')+
            ' 교과별 학점 평균에 모집단위 가중치를 적용해요. 미이수 교과는 0점이니 빠진 과목이 없는지 확인하세요.')


def jeonnam(r,archive):
    track,scope=r['track'],r['scope']
    source_plan(r,archive,'[전남][제2캠퍼스]' if r['campus']=='여수' else '[광주][본교]',[5,6,9,10,11,12,19])
    checks=dict(domestic='국내 고교 졸업(2028년 2월 예정 포함) 또는 동등 이상 학력인가요?')
    if '지역인재' in track or '지역균형' in track:
        checks=dict(region='광주·전남·전북의 인정 고교에서 전 과정을 이수하고 졸업(예정)인가요?')
        if any(s in scope for s in ('간호학','약학','치의학','의학과')) and '수산' not in scope:
            checks['resident']='간호·약학·의학·치의학 외 지원자는 예를 선택하세요. '+residency('호남권')
    if '사회배려' in track:
        checks['aid']='보훈 교육지원, 기초생활·차상위·한부모 지원 또는 아동복지법상 자립지원 대상인가요?'
    if '지역균형' in track or '한부모' in track:
        checks['aid']=AID
    if '국어국문' in scope:
        r['all_subjects']=True
        choose(r,'인문대학','그 외')
    attendance(r)
    r.update(formula='career_attendance',checks=checks,subjects=BASIC,semesters=5,maximum=800 if '실기' in track else 1000,
             rank=[100,90,80,70,0],career=[5,4,3,2,1])
    return ('전남대 시행계획(안). 2028년 졸업 예정자 중 5단계 성취도 기준이에요. 국영수·사회·과학과 진로·융합선택 상위 3과목, '
            '3학년 1학기까지 미인정 출결을 반영해요. 실기 점수는 별도예요.'+
            (' 인문대학은 기타 과목 중 제2외국어·한문만 선택하세요.' if '국어국문' in scope else ''))


def catholic(r,archive):
    regional='지역균형' in r['track']
    source_plan(r,archive,'[서울][제2캠퍼스]' if r['campus']=='제2캠퍼스' else '[경기][본교]',[9 if regional else 10,23,24,25])
    checks=dict(domestic='인정 국내 고교 졸업 예정자로 3학년 1학기까지 일반고 5등급제 성적이 4개 학기 이상인가요?',
        subjects='국영수·사회·과학 각 교과의 반영 과목이 있고 지원 불가 학교·교육과정에 한 학기도 재학하지 않았나요?')
    if regional:
        checks['principal']='학교폭력 조치사항이 없고 출신 고등학교 추천을 받았나요?'
    else:
        checks['rural']='농어촌·도서벽지 인정 학교 전 과정과 거주 조건(중·고 6년 부모·본인 또는 초·중·고 12년 본인)을 연속 충족하나요?'
    attendance(r)
    r.update(formula='choice_attendance',checks=checks,subjects=BASIC+['한국사'],semesters=5,maximum=100,
             rank=[100,98,96,85,70])
    return ('3학년 1학기까지 공통·일반·전문교과는 석차, 진로·융합 및 석차 미제공은 성취도를 학점으로 가중해요. '
            '교과 90점과 미인정 출결 10점을 합산해요. 출결은 횟수 그대로 더해요.')


def chungnam(r,scale,archive):
    scope,track=r['scope'],r['track']
    page=9 if '저소득' in track else 8 if '지역인재' in track else 7
    source_plan(r,archive,'[대전][본교]',[page,28,29])
    checks=dict(domestic='국내 고교 졸업(예정) 또는 동등 이상 학력인가요?')
    if page!=7:
        checks=dict(region='대전·충남·충북·세종의 인정 고교 전 과정을 이수하고 2028년 2월까지 졸업(예정)인가요?')
        if '간호학과' in scope or '약학과' in scope or ('의예과' in scope and '수의예과' not in scope):
            checks['resident']='의예·약학·간호 지원자 중 2022학년도 이후 중학교 입학자는 비수도권 중학교와 충청권 고교 전 과정 이수 및 고교 재학 중 학교 소재 지역 거주 요건을 충족하나요? 그 외는 예를 선택하세요.'
    if page==9:
        checks['aid']=AID+' 차상위는 급여 수급자와 주민등록상 동거해야 해요.'
    r.update(formula='pair_distribution',checks=checks,all_subjects=True,subjects=BASIC+['한국사'],
             semesters=5 if scale==5 else 6,maximum=100,rank=[50,40,30,10,0] if scale==5 else [100,95,90,80,70,60,45,25,0],
             career=[50,45,35,15,0])
    return ('국영수·사회·과학·기술가정/정보·제2외국어/한문만 선택하세요. 전문교과는 빼세요. '
            +('졸업 예정자 3학년 1학기까지 사회·과학 융합선택은 인접 성취도 분포를 반영해요.' if scale==5 else
              '2015 개정 교육과정 졸업자는 전 학기를 반영하고 진로선택은 성취도 분포가 필요해요.')+' 교과 100점 기준이며 정성평가·면접은 별도예요.')


ROWS = json.loads((DATA/'expand28.json').read_text())
JJ_BASE = next(r for r in ROWS if r['id']=='p28-jj-relative')
JJ_SOURCE = JJ_BASE['source']


def build():
    for code, path in [('kw','d5region'),('gn28','d5region'),('gnu','d5region'),('knu','expand28'),('jj','expand28')]:
        digest = sha256((PRIVATE/path/(code+'.pdf')).read_bytes()).hexdigest()
        if code in SOURCES:
            assert digest == SOURCES[code][2]
        else:
            uni = '경북대학교' if code=='knu' else '제주대학교'
            assert digest in {r['source']['sha256'] for r in ROWS if r['university']==uni}
    archive = archive_members()
    extra={'전북대학교','전남대학교','충남대학교','가톨릭대학교'}
    for row in ROWS:
        name = row['university']
        if ('학생부교과' not in row['track'] or (row['phase']!='수시' and not (name=='경북대학교' and '기초생활' in row['track'])) or 'minimum' not in row
                or name not in extra|{'강원대학교','경상국립대학교','경북대학교','제주대학교'}
                ):
            continue
        for scale in ([5,9] if name in ('강원대학교','제주대학교','전북대학교','충남대학교') else [5]):
            r = deepcopy(row)
            r.update(id='d5region-'+row['id']+'-'+str(scale), revision='d-20261224.5',
                     mode='d5region-school', scale=scale, complete=True, school=True)
            if scale==5:
                r['supersedes'] = row['id']
            r['scope'] += f' · {scale}등급제'
            r['fields'] = [f for f in r['fields'] if f['key'].startswith('g_') or f['key']=='history']
            policy = (jeonbuk(r,scale,archive) if name=='전북대학교' else jeonnam(r,archive) if name=='전남대학교'
                      else catholic(r,archive) if name=='가톨릭대학교' else chungnam(r,scale,archive) if name=='충남대학교'
                      else kangwon(r,scale) if name=='강원대학교' else jeju(r,scale) if name=='제주대학교'
                      else kyungpook(r) if name=='경북대학교' else gyeongsang(r))
            r['attendance'] = r.get('attendance','2028 수능에서 한국사와 반영 영역에 응시했나요?')
            r['checks']['attended'] = r['attendance']
            r['fields'] += [field('confirmed','대상 학기·등급제·반영 과목과 학점을 확인했나요?',options=['확인 전','확인했어요'])]
            r['fields'] += [field(k,q,options=CHECK) for k,q in r['checks'].items()]
            r['note'] = r['note'].split('시행계획')[0]+policy+' 학폭 감점 전이며 시행계획은 변경될 수 있어요.'
            yield r


if __name__=='__main__':
    items = list(build())
    assert len(items)==len({r['id'] for r in items})==262
    (DATA/'d5region.json').write_text(json.dumps(items, indent=2, ensure_ascii=False)+'\n')

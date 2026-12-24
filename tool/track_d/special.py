"""Build public rule facts. The source PDFs stay in the private archive."""
import json
from itertools import combinations
from pathlib import Path

from rules import CHECK, field, source

DATA = Path('data/track_d')
CATALOG = json.loads((DATA / 'required.json').read_text())
SOURCES = {
    'gist27': ('https://www.gist.ac.kr/download/?file_id=sqfortm6tm7o0mkxkgtqpnurromtdu',
        'a27465144c03ae79c45681964ea1bb203815dffa9bda18950009399333cd71cc'),
    'gist28': ('https://www.gist.ac.kr/uadm/html/sub03/0301.html?mode=D&no=221389&file_id=81573',
        '035bea7254c7d9bde8fc56ab2536ead875f37895a106864e2f74daa5812b69a6'),
    'kaist27': ('https://admission.kaist.ac.kr/wz/api/common/files/download/undergraduate/pdf/2027%ED%95%99%EB%85%84%EB%8F%84%20%ED%95%99%EC%82%AC%EA%B3%BC%EC%A0%95%20%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95_%EC%A0%84%ED%98%95%EA%B0%9C%EC%9A%94.pdf',
        'e8ec99dd15e1cd72fd064ae17d20b3079097c2f42bf13944b44faddfb7ce895e'),
    'kaist28': ('https://admission.kaist.ac.kr/wz/api/board/52/2224/download/1',
        '6f889ffc74483e4c412a52a551f4019c25cbac2c0a8667b6de07ececdf982624'),
    'kaistE': ('https://admission.kaist.ac.kr/wz/api/common/files/download/undergraduate/pdf/2027%ED%95%99%EB%85%84%EB%8F%84%20%ED%95%99%EC%82%AC%EA%B3%BC%EC%A0%95%20%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95_%ED%95%99%EA%B5%90%EC%9E%A5%EC%B6%94%EC%B2%9C%EC%A0%84%ED%98%95.pdf',
        'c958be3cd49d21bfce29aa113c662579d2ad359986be7f64ebdcb23e4f1a37ba'),
    'kaistQs': ('https://admission.kaist.ac.kr/wz/api/common/files/download/undergraduate/pdf/2027%ED%95%99%EB%85%84%EB%8F%84%20%ED%95%99%EC%82%AC%EA%B3%BC%EC%A0%95%20%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95_%EC%88%98%EB%8A%A5%EC%9A%B0%EC%88%98%EC%9E%90%EC%A0%84%ED%98%95.pdf',
        'f993925dae880581a220d0b48c632083c875cd048b24d029a4daedb58e5f1861'),
    'kaistR': ('https://admission.kaist.ac.kr/wz/api/common/files/download/undergraduate/pdf/2027%ED%95%99%EB%85%84%EB%8F%84%20%ED%95%99%EC%82%AC%EA%B3%BC%EC%A0%95%20%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95_%EC%9D%BC%EB%B0%98%EC%A0%84%ED%98%95.pdf',
        '107350b377d00b343b76ff089a0bc844effe7e99d2d50055ee63be8d2a93f4a0'),
    'kaistS': ('https://admission.kaist.ac.kr/wz/api/common/files/download/undergraduate/pdf/2027%ED%95%99%EB%85%84%EB%8F%84%20%ED%95%99%EC%82%AC%EA%B3%BC%EC%A0%95%20%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95_%EC%B0%BD%EC%9D%98%EB%8F%84%EC%A0%84%EC%A0%84%ED%98%95.pdf',
        '91b5ca12248f1f9fb986768e55531a562d3673e4864a1bdf5deca905d5294e6e'),
    'kent27': ('https://admission.kentech.ac.kr/file/pdfDown.pdf?ofn=260526_%EC%BC%84%ED%85%8D_%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95+%EB%82%B4%EC%A7%80%28%EC%9B%B9%EC%9A%A9_%ED%8E%98%EC%9D%B4%EC%A7%80%29.pdf&sfn=20260527103925824_260526_%EC%BC%84%ED%85%8D_%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95+%EB%82%B4%EC%A7%80%28%EC%9B%B9%EC%9A%A9_%ED%8E%98%EC%9D%B4%EC%A7%80%29.pdf',
        '81aa748ee4fe8286f33efb23f336e8cf3b69ff9486cda44982466073844eb6c4'),
    'kent28': ('https://admission.kentech.ac.kr/file/download.do?sfn=20260429015809812_2028%ed%95%99%eb%85%84%eb%8f%84+KENTECH+%ed%95%99%eb%b6%80+%ec%9e%85%ed%95%99%ec%a0%84%ed%98%95+%ec%8b%9c%ed%96%89%ea%b3%84%ed%9a%8d.pdf&ofn=2028%ed%95%99%eb%85%84%eb%8f%84+KENTECH+%ed%95%99%eb%b6%80+%ec%9e%85%ed%95%99%ec%a0%84%ed%98%95+%ec%8b%9c%ed%96%89%ea%b3%84%ed%9a%8d.pdf',
        'ce89962996150f1f9fdb057b9567ef5b08624ab9e27abe79b7c8fb886cc183d4'),
    'post27': ('https://adm-u.postech.ac.kr/wp-content/uploads/2025/05/2027학년도_POSTECH_모집요강_web.pdf',
        'f8fbe108fca21ae7ec6e7141e2c1794e56ac0b86c688777dbcffc117a679b524'),
    'post28': ('https://adm-u.postech.ac.kr/wp-content/uploads/2026/03/2028학년도_POSTECH_대학입학전형_시행계획_통합.pdf',
        '0f63baca87187cf5a7493b28e656fcdc64d8c2f40a8f0096e9816d040fbe0323'),
    'tech27A': ('https://www.koreatech.ac.kr/menuDownload.es?file_seq=255&mid=0201010100&sid=a4',
        '8f837ebc38766d5ec3cd5a5000e8af9e70160f93c96b2cc8dfaa88483269f10a'),
    'tech27C': ('https://www.koreatech.ac.kr/boardDownload.es?mid=a40601000000&bid=0036&list_no=55805&seq=3',
        '25f6f65a011317d52e6d210103cabe1d749fa8284d6a26e4c71debd312c09f2d'),
    'tech28': ('https://www.koreatech.ac.kr/boardDownload.es?mid=a40601000000&bid=0036&list_no=55718&seq=1',
        '796848a4d1eba2c6ee79f750a9d1c985476f9034c04a605f9f1d2493846fb5b5'),
    'unist27': ('https://adm-u.unist.ac.kr/admission/guide/admissions-process.do?articleNo=105830&attachNo=591638&mode=download',
        '22669632c92233b3abc95086ecfd11fad29fe296e3775ecb5f0e7acb31abc290'),
    'unist28': ('https://adm-u.unist.ac.kr/admission/community/etc.do?mode=download&articleNo=280136&attachNo=575151',
        '31f171b6992c0f28045433f0093b515c29ca49010b0b9c6dc0fb97163836043b'),
}

SCHOOLS = {'kaist': ('KAIST','대전'), 'gist': ('(GIST)','광주'), 'unist': ('UNIST','울산'),
           'post': ('POSTECH','포항'), 'kent': ('한국에너지공과','나주'), 'tech': ('한국기술교육','천안')}
DATES = {
    'kaist': ('9.1~9 18시','1.4~7 18시'), 'gist': ('9.7~11 18시','1.4~6 18시'),
    'unist': ('9.3~10 18시','1.4~7 18시'), 'kent': ('9.7~11 18시','1.4~7 18시'),
    'post': ('9.7~9 18시', None), 'tech': ('9.7~11 19시','1.4~7 19시')
}
RESULT = []
GRAD = '고등학교 졸업(예정)이나 동등 학력에 해당하나요?'
EARLY = '고교 졸업(예정)·동등 학력 또는 대학이 인정한 조기입학 자격이 있나요?'
OPPORTUNITY = '해당 전형의 세부 자격 유형과 증빙 요건에 해당하나요?'
CALC = field('calculus', '수학 선택과목', options=['확률과 통계','미적분·기하'])


def threshold(year, post=False, required=None):
    areas = ['ko','math','en','inq2' if post and year == 28 else 'inq']
    fixed = [required] if required else []
    sets = [list(c) for c in combinations(areas,2) if set(fixed) <= set(c)]
    groups = [dict(areas=areas, sets=sets, count=2, limit=4 if post else 8,
                   required=fixed, inquiry='average' if post else 'best')]
    labels = dict(ko='국어',math='수학',en='영어')
    if year == 28:
        if not post:
            labels['inq1'] = '통합사회'
        labels['inq2'] = '통합과학'
    else:
        prefix = '과학탐구' if post else '사회·과학탐구'
        labels.update(inq1=prefix+' 1', inq2=prefix+' 2')
    return dict(minimum=groups, fields=([CALC] if post and year == 27 else []) +
                [field('g_'+k, '최저 · '+label+' 등급') for k,label in labels.items()])


def make(key, year, code, track, scope, pages, seats, explanation, checks,
         doc=None, exam=False, school=False, fields=(), complete=False, **params):
    match,campus = SCHOOLS[key]
    university, = [u for u in CATALOG if match in u['name']]
    doc = doc or key+str(year)
    phase = '정시' if exam else '수시'
    title = university['name']+f' 20{year}학년도 '+('입학전형 시행계획' if year == 28 else phase+' 모집요강')
    src = source(title, list(pages), *SOURCES[doc])
    if year == 27:
        when = '접수 '+('2027.' if exam else '2026.')+DATES[key][exam]+'. '+calendar(key,code,exam)
    else:
        when = '시행계획 기준이며 세부 내용은 바뀔 수 있어요.'
        if key=='tech' and exam:
            when += ' 접수 예정 2028.1.3~6.'
    mode = 'special' if exam or school else 'information'
    rule = dict(id=f'sp-{key}{year}-{code}', university_id=university['id'],
                university=university['name'], campus=campus, year=2000+year,
                phase=phase, track=track, scope=scope, stage='guide' if year == 27 else 'plan',
                mode=mode, school=school, complete=complete, revision='d-20261224.2',
                source=src, note=' '.join([seats+'.',when,explanation]), checks=checks,
                fields=list(fields)+[field(k,label,options=CHECK) for k,label in checks.items()],
                precision=2, **params)
    assert len(rule['fields']) == len({f['key'] for f in rule['fields']})
    RESULT.append(rule)


def kaist(y):
    common = '상급학교 조기입학 자격자는 수시 지원이 안 돼요. 창의도전과 일반만 함께 지원할 수 있어요.'
    normal = '고교 졸업(예정)·동등 학력 또는 KAIST 과학영재 선발 자격이 있나요?'
    no_early = '조기졸업 예정자를 제외한 고교 졸업(예정)·동등 학력 또는 KAIST 과학영재 자격이 있나요?'
    document = '학업·학교생활·인성·잠재력을 서류로 평가해요.'
    interview = '서류 40%와 구술면접 60%를 반영해요. 수학·영어와 물리·화학·생명과학 중 한 과목, 적합성을 평가해요.'
    entries = [
        ('creative','창의도전',270 if y==27 else 300, 'S',[8],dict(grad=no_early), document),
        ('principal','학교장추천',85 if y==27 else 100,'E',[9],
         dict(grad='국내 일반고·특성화고·자율고의 2월 졸업 예정자(조기졸업 제외)인가요?',
              principal='수학·과학 성과 등 추천 기준을 충족하고 교당 2명 이내로 추천받았나요?'),document),
        ('general','일반',380,'R',[10],dict(grad=normal),interview),
        ('equity','고른기회',60,'27',[11,12],dict(grad=normal if y==27 else no_early,
            category='저소득·국가보훈·농어촌 등 대학의 세부 유형과 증빙 조건을 확인했나요?'),
            '서류와 면접을 거쳐 선발해요.' if y==27 else interview),
        ('semi','반도체시스템인재',40,'27',[13],dict(grad=normal if y==27 else no_early),
         '서류와 면접을 거쳐 선발해요.' if y==27 else interview)]
    if y == 27:
        entries.append(('talent','특기자',30,'27',[],dict(grad=normal,
                        talent='융합 등 특정 분야에서 최상위 역량을 입증할 수 있나요?'),'서류와 면접을 거쳐 선발해요.'))
    for code,name,n,suffix,pages,checks,method in entries:
        make('kaist',y,code,name+'전형','반도체시스템공학과(계약)' if code=='semi' else '새내기과정학부(무학과)',
             ([3,4,5] if suffix=='27' else [1,2]) if y==27 else [6,*pages],f'{n}명 내외',method+' '+common,
             checks,doc='kaist'+suffix if y==27 else 'kaist28')


def gist(y):
    normal = dict(grad='국내 고교 졸업(예정)·동등 학력 또는 GIST가 인정한 조기입학·과학영재 자격이 있나요?')
    entries = [
        ('general','일반','195명과 반도체 25명 내외' if y==27 else '200명 내외',normal),
        ('principal','학교장추천','60명 내외' if y==27 else '65명 내외',
         dict(grad='국내 일반·자율·특성화고 3학년 재학생인가요?',
              principal='학교장 추천을 받았나요?' if y==27 else '고교당 2명 이내로 추천받았나요?')),
        ('equity','고른기회','25명 내외',dict(**normal, category='저소득·국가보훈·농어촌·군인 자녀 등 세부 증빙 조건에 맞나요?')),
        ('talent','특기자','10명 내외',dict(**normal,talent='대학이 인정하는 분야의 우수성을 증빙할 수 있나요?'))]
    if y == 28:
        entries.append(('semi','반도체공학인재','30명 내외',normal))
    for code,name,seats,checks in entries:
        scope = '반도체공학과' if code=='semi' else '도전탐색과정'
        if code=='general' and y==27:
            scope += '·반도체공학과'
        method = '특기 종합평가 100%.' if code=='talent' else '서류 50%와 면접 50%를 반영해요.'
        make('gist',y,code,name+'전형',scope,[32,33] if y==27 else [2,3,4],seats,
             method+(' 수시 전형끼리 중복 지원할 수 없고 수능 최저가 없어요.' if y==27 else
                     ' 이공계 적합성을 평가해요. 정시모집은 운영하지 않아요.'),checks)


def unist(y):
    grad = '고교 졸업(예정)·동등 학력, 조기입학 또는 UNIST 과학영재 자격이 있나요?'
    text = '수시 6회 제한과 수능 최저가 없어요. 일반 이공 무학과와 반도체만 함께 지원할 수 있어요.'
    doc = '학업·계열 관심·학교생활·인성을 서류로 평가해요.'
    entries = [
        ('general','일반','이공·경영','무학과 320명·반도체 35명·경영 25명 내외' if y==27 else
         '무학과 300명·반도체 40명·경영 25명 내외',dict(grad=grad),doc,34),
        ('regional','지역인재','이공·경영','무학과 60명·경영 5명 내외',
         dict(grad=grad,region='고교 입학부터 졸업까지 울산 소재 학교에서 전 과정을 이수했나요?',
              resident='그 기간 내내 주민등록상 울산에 거주했나요?'),doc,39),
        ('explore','탐구우수','이공 무학과','70명 내외' if y==27 else '90명 내외',
         dict(grad=grad,activity='수학·과학 탐구활동에 참여하고 성장 비전을 보여 줄 수 있나요?'),'서류 50%와 면접 50%를 반영해요.',42),
        ('grit','그릿인재','계열 무관','10명 내외',dict(grad=grad,
         talent='한 분야에 꾸준히 몰입한 경험과 과학기술을 융합한 역량이 있나요?'),'서류 30%와 면접 70%를 반영해요.',48),
        ('equity','고른기회','이공 무학과','40명 내외',dict(grad=grad,category=OPPORTUNITY),doc,54)]
    for code,name,scope,seats,checks,method,page in entries:
        make('unist',y,code,name+'전형',scope,[32,33,page-1,page] if y==27 else list(range(4,12)),seats,
             method+' '+text,checks)


def postech(y):
    general = '고교 졸업(예정)·동등 학력 또는 조기입학 자격이 있나요?'
    entries = [
        ('i','일반전형Ⅰ',220,dict(grad=general),'서류 50%·면접 50%.' if y==27 else '서류 40%·면접 60%.'),
        ('ii','일반전형Ⅱ',70,dict(grad=general),'서류 67%·면접 33%.' if y==27 else '서류 70%·면접 30%.'),
        ('regional','기회균형 지역인재전형',20,dict(grad='고교 졸업(예정) 또는 학교장 승인을 받은 조기졸업·조기입학 대상인가요?',
           region='대구·경북 고교에서 입학부터 졸업까지 전 과정을 이수했나요?'),'서류 100%.'),
        ('integrated','기회균형 통합전형',10,dict(grad=general, category=OPPORTUNITY),'서류 100%.'),
        ('income','기회균형 저소득층전형',10,dict(grad=general,
         category='기초생활수급·차상위·한부모가족 등 전형의 증빙 요건에 해당하나요?'),'서류 100%.'),
        ('semi','반도체공학인재전형',40,dict(grad=general),'서류 평가 후 면접을 진행해요.')]
    for code,name,n,checks,method in entries:
        scope = '반도체공학과(계약)' if code=='semi' else '무은재학부(단일계열)'
        minimum = ''
        if code == 'ii':
            minimum = ('수학(미적분·기하)과 국어·영어·과탐 2과목 평균 중 하나의 합이 4 이내여야 해요.'
                       if y==27 else '수학과 국어·영어·통합과학 중 하나의 합이 4 이내여야 해요.')
        make('post',y,code,name,scope,[7,8,12,14,17,18,19,21,23,24,26,28,40,51] if y==27 else list(range(2,12)),
             f'최대 {n}명',method+minimum+(' 수시 6회 제한이 적용돼요.' if y==27 else '')+' 같은 모집단위에서는 한 전형만 지원할 수 있어요.',
             checks, **(threshold(y,True,'math') if code=='ii' else {}))


def kentech(y):
    for code,name,n,checks in [
            ('general','일반전형',90,dict(grad=EARLY)),
            ('rural','고른기회전형 농어촌',7,dict(grad=GRAD,
                category='농어촌 중·고 6년(부모 동반 거주) 또는 초·중·고 12년(본인 거주) 이수·거주 요건에 해당하나요?')),
            ('income','고른기회전형 저소득',3,dict(grad=EARLY,
                category='기초생활수급·차상위·한부모가족 등 세부 증빙 조건에 해당하나요?'))]:
        make('kent',y,code,name,'에너지공학부',[56,57,58,59] if y==27 else [2,3,4],f'{n}명',
             '서류 50%와 창의성 면접 50%를 반영해요. 수능 최저와 수시 6회 제한은 없고, 교내 수시 중복 지원은 안 돼요.',checks)


# Standard-score subjects and their weights. Inquiry conversion tables are
# separate publications. Missing tables never become zero-credit subjects.
UNIST_EN = [100,95,90,85,80,75,70,65,60]
UNIST_HI = [5,5,4,4,3,3,2,2,1]
KENT_EN = [0,-1,-5,-10,-15,-20,-25,-30,-35]
KENT_HI = [0,0,0,-1,-2,-3,-4,-5,-6]
EXAMS = [
    ('kaist',27,'kaistQs',[1,2],'무학과','15명 내외',
     [100,95,88,79,68,55,40,23,4],[10,9,8,7,6,5,4,3,2],[1,1],
     '다른 대학 합격과 무관하게 지원 가능해요. 과탐Ⅱ 과목별 5% 가산.'),
    ('gist',27,'gist27',[32,33,47,48],'도전탐색과정·반도체공학과','10명과 반도체 5명 내외',
     [100,97,91,82,70,55,40,25,10],[5,5,5,4.5,4,3.5,3,2,1],[1,1.5],
     '군외 선발. 수학·과탐 150%, 과탐Ⅱ 10% 가산. 영역별 가중점수와 등급 감점은 따로 표시해요.'),
    ('unist',27,'unist27',[32,61,62],'이공 무학과·반도체','10명과 반도체 5명 내외',
     UNIST_EN,UNIST_HI,[1,1],'군외 선발. 과탐Ⅱ 과목별 5% 가산.'),
    ('unist',28,'unist28',[4,11,12],'이공 무학과','10명 내외',
     UNIST_EN,UNIST_HI,[1,1.2,.5,1.2],'군외 선발. 국어 100%·수학 120%·사회 50%·과학 120%에 영어와 한국사 점수를 더해요.'),
    ('kent',27,'kent27',[56,57,64],'에너지공학부','10명',
     KENT_EN,KENT_HI,[1,1,1,1],'다른 대학 합격과 무관한 군외 선발. 국어·수학·과탐 2과목의 표준점수 합에 영어·한국사 감점을 적용해요.'),
    ('kent',28,'kent28',[2,3,4,5],'에너지공학부','10명',
     KENT_EN,KENT_HI,[1,1,1,1],'군외 선발. 국어·수학·사회·과학 합에 영어·한국사 감점을 적용한 수능 점수예요. 수능 90%와 공학역량 정성평가 10% 합산은 대학의 공식 평가 등급이 있는 경우에만 표시해요.')]


def exam(key,y,doc,pages,scope,seats,en,hi,weights,text):
    checks = dict(sat=f'20{y}학년도 수능 국어·수학·영어·탐구·한국사에 응시했나요?')
    if y==27:
        checks['subjects_ok'] = ('수학은 미적분·기하 중 하나, 탐구는 과학 두 과목을 선택했나요?' if key=='kent' else
                                 '수학은 미적분·기하 중 하나, 과탐은 서로 다른 두 교과를 선택했나요?')
    else:
        checks['subjects_ok'] = '통합사회와 통합과학 모두 응시했나요?'
    if len(weights)<4:
        text += ' 과탐 변환표를 확보하기 전까지 일부 영역만 표시해요.'
    labels = ['국어','수학']+(['통합사회','통합과학'] if y==28 else ['과학탐구 1','과학탐구 2'])
    fields = [field(k,label+' 표준점수',0,100 if k.startswith('inq') else 200)
              for k,label in zip(('ko','math','inq1','inq2')[:len(weights)],labels)]
    fields += [field('english','영어 등급'),field('history','한국사 등급')]
    if key=='gist':
        fields += [field('g_math','수학 등급')]
        for i in ('1','2'):
            fields += [field('g_inq'+i,'과탐 '+i+' 등급'),
                       field('type'+i,'과탐 '+i+' 수준',options=['Ⅰ','Ⅱ'])]
        checks['discipline'] = '학교폭력 조치 4~9호에 해당하지 않나요?'
    if key=='kent' and y==28:
        fields.append(field('engineering','대학에서 받은 공학역량 평가 등급',options=['결과 없음','A','B','C','D','E']))
    make(key,y,'sat','수능우수자전형',scope,pages,seats,text+' 별도 감점 적용 전 기준이에요.',checks,
         doc=doc,exam=True,fields=fields,complete=y==27 and key=='kent',formula='standard',
         weights=weights,english=en,history=hi)


def tech(y):
    for regional in [False,True]:
        for code,scope in [('stem','공학·ICT융합(디자인공학 제외)'), ('design','디자인공학과'), ('social','사회융합')]:
            social = code=='social'
            if not regional and code!='design':
                scope += '·자율전공('+('인문' if social else '자연')+')'
            required = None
            if code=='stem' and (not regional or y==28):
                required = 'math'
            if social and not regional:
                required = 'ko'
            need = threshold(y,required=required)
            fields = need.pop('fields')
            subjects = ['국어','영어','수학','사회' if social else '과학']
            if y==27:
                fields += [field('semester','졸업 시기',options=['졸업 예정(3학년 1학기까지)','졸업(3학년 2학기까지)'])]
                info = '9등급 석차 과목과 체육·예술 외 모든 진로선택을 입력해 주세요. 진로 상위 3개로 최대 3% 가산해요. 석차만 있는 졸업자는 제외해요.'
            else:
                info = '5등급제 졸업예정자 3학년 1학기까지, 융합선택 제외. '+(
                    '공통·일반·진로 모두 성취도를 반영해요.' if regional else '공통·일반은 석차등급, 진로는 성취도를 반영해요.')
            fields += [field('confirmed','해당 학기와 반영 대상 과목을 빠짐없이 입력했나요?',options=['확인 전','모두 확인했어요'])]
            checks = dict(grad='국내 정규고 졸업(예정)자이며 검정고시가 아닌가요?')
            if regional:
                checks['region'] = '고교 입학일부터 졸업일까지 대전·세종·충남·충북 정규고에서 3년 전 과정을 이수했나요?'
            qualifier = {None:'','math':'(수학 필수)','ko':'(국어 필수)'}[required]
            make('tech',y,('regional-' if regional else 'general-')+code,
                 '학생부교과 '+('지역인재' if regional else '일반전형'),scope,
                 [13,21,22,30,31,33,34] if y==27 else [4,7,10,12,13],
                 '해당 범위 '+str(({'stem':63,'design':5,'social':17} if regional else {'stem':151,'design':9,'social':32})[code])+'명',
                 '·'.join(subjects)+' 반영. '+info+' 최저는 국·수·영·사과탐 상위 1과목 중 2개 합 8 이내'+qualifier+'.'+
                 (' 자격이 맞으면 최대 6개 전형까지 복수 지원할 수 있어요.' if y==27 else ''),
                 checks,doc='tech27C' if y==27 else 'tech28',school=True,fields=fields,complete=y==27,
                 formula='weighted', all_subjects=y==27, achievement_only=regional and y==28,maximum=100,subjects=subjects,
                 scale=9 if y==27 else 5,rank=[100,99,98,95.5,93,90.5,61.5,32.5,3.5] if y==27 else [100,95,80,50,20],
                 career=[3,2,1] if y==27 else [100,92,80,50,20],**need)
            if y==28:
                # The plan publishes separate 9-grade and A/B/C tables for graduates.
                # Preserve native grades. No 9↔5 scale conversion.
                plan = RESULT[-1]
                graduate = dict(plan,id=plan['id']+'-graduate',scale=9,scope=scope+' · 9등급제 졸업자',
                                achievement_only=regional,graduate=True,
                                rank=[100,99,95,85,80,55,50,40,20],career=[92,75,30],
                                note=plan['note'].replace('5등급제 졸업예정자 3학년 1학기까지','2027년 2월 이전 졸업자 3학년 2학기까지'),
                                fields=[field('semester','졸업 여부',options=['졸업 예정','2027년 2월 이전 졸업'])]+plan['fields'])
                RESULT.append(graduate)
                plan.update(scope=scope+' · 5등급제 졸업예정자')
    for stem in [True,False]:
        best = stem and y==27
        scope = '공학·ICT융합·자율전공(자연)' if stem else '사회융합·자율전공(인문)'
        if stem and y==28:
            scope += '·AI·SW학석사통합'
        inquiry = '통합과학' if stem and y==28 else '탐구 상위 1과목'
        fields = [dict(field(k,label+' 백분위',0,100),step=0.1)
                  for k,label in [('ko','국어'),('math','수학'),('inq1',inquiry)]]
        fields += [field('english','영어 등급')]+([CALC] if best else [])
        checks = dict(grad=GRAD,sat=f'20{y}학년도 수능 모집단위별 필수 영역에 응시했나요?')
        if y==27:
            checks['history_ok'] = '한국사에 응시하고 수능성적 온라인 제공에 동의했나요?'
        seats = ('가군 공학 50명·나군 ICT 31명·다군 자율전공 자연 38명' if y==27 else
                 '가군 공학 50명·나군 ICT 24명과 AI·SW 6명·다군 자율전공 자연 38명') if stem else '나군 사회 25명·다군 자율전공 인문 6명'
        text = ('수학 35%에 미적분·기하는 수학 점수 10%를 가산해요. 국어와 탐구 중 높은 쪽 30%, 낮은 쪽 20%, 영어 15%예요.'
                if best else ('국어 20%·수학 35%·통합과학 25%·영어 20%.' if stem else '국어 35%·수학 20%·탐구 25%·영어 20%.'))
        make('tech',y,'sat-'+('stem' if stem else 'social'),'일반전형',scope,
             [11,12,13,15,16] if y==27 else [7,14],seats,text+' 학교폭력 감점 전 기준이에요.',checks,
             doc='tech27A' if y==27 else 'tech28',exam=True,fields=fields,complete=y==27,maximum=100,
             formula='percentile',stem=stem,english=[15,14.6,14.3,13.5,12,10.5,9,7.5,6] if best else [20,19.5,19,18,16,14,12,10,8])



def holistic(y):
    graduate = '국내 정규고 졸업(예정)자로서 지원 전공의 재능과 열정을 보여 줄 수 있나요?'
    entries = [
        ('file','창의인재(서류형)',124 if y==27 else 118,dict(grad=graduate)),
        ('interview','창의인재(면접형)',110,dict(grad=graduate)),
        ('social','사회통합',25,dict(grad=GRAD,category='저소득·보훈·산업재해 근로자 자녀·군인 및 소방공무원 자녀 등 세부 요건에 맞나요?')),
        ('vocational','특성화고졸업자',12,dict(grad='특성화고 졸업(예정)자이며 마이스터고가 아닌가요?',
            major='지정 학과 3년 이수 또는 동일 계열이 아닐 때 대학이 인정한 전문교과 30단위 이상 이수에 해당하나요?')),
        ('rural','농어촌학생',33,dict(grad='특목고·검정고시가 아닌 졸업(예정)자인가요?',
            residence='농어촌 중·고 6년(부모 동반 거주) 또는 초·중·고 12년(본인 거주) 연속 이수와 거주 기준에 맞나요?')),
        ('education','특수교육대상자',5,dict(grad=GRAD,category='모집요강의 등록 및 증빙 요건에 해당하나요?')),
        ('contract','충남형계약학과(조기취업형)',60 if y==27 else 40,dict(grad=GRAD)),
        ('essay','논술전형',150,dict(grad=GRAD))]
    if y==28:
        entries.append(('ai','AI·SW인재',6,dict(grad='대전·세종·충남·충북 소재 정규고에서 고교 3년 전 과정을 이수했나요?',
            major='AI·SW 분야에 대한 열정과 재능을 보여 줄 수 있나요?')))
    for key,title,n,checks in entries:
        scope = {'contract':'반도체·디스플레이공학과','ai':'AI·SW학석사통합','essay':'공학·ICT·사회융합'}.get(key,'전형별 지정 모집단위')
        if key=='essay':
            method = '논술 100%. 공학·ICT는 수리논술, 사회는 자료제시형 언어논술이에요.'
            pages = [10,13,24,25] if y==27 else [4,7,11]
        else:
            method = ('1단계 서류, 2단계는 서류 60%와 면접 40%를 반영해요.' if key in ('interview','contract')
                      else '학교생활기록부를 서류로 종합 평가해요.')
            method += ' 수능 최저는 없어요.'
            pages = [10,13,14,15,16,17,18] if y==27 else [4,7,8,9]
        make('tech',y,'other-'+key,title,scope,pages,f'전형 합계 {n}명',method,checks,
             doc='tech27C' if y==27 else 'tech28')


def calendar(key,code,exam):
    if exam:
        return {
            'kaist':'발표 2.5, 등록 2.5~12.',
            'gist':'발표 2.3 예정, 등록 2.10~12.',
            'unist':'발표 2.5 이전, 등록 2.10~12.',
            'kent':'발표 1.29, 등록 2.10~12.',
            'tech':'발표 1.29, 등록 2.10~12. 수시 이월로 모집인원이 바뀔 수 있어요.'
        }[key]
    if key=='kaist':
        if code in ('creative','principal'):
            return '발표 10.12, 등록 10.29~11.6. 등록 프로그램 참여 필수.'
        return '면접 11.26, 발표 12.18, 등록 12.18~23.'
    if key=='post':
        date = {'i':'면접 11.28, ','ii':'면접 11.29, ','semi':'면접 11.29, '}.get(code,'')
        return date+'발표 12.18, 예비등록 12.21~23.'
    if key=='unist':
        date = {'explore':'면접 11.7, ','grit':'면접 11.8, '}.get(code,'')
        return date+'발표 12.18 이전, 등록 12.21~23.'
    if key=='gist':
        return '면접 10.22~23, 발표 12.18 예정, 등록 12.21~23.'
    if key=='kent':
        return '면접 11.30, 발표 12.11, 등록 12.21~23.'
    if key=='tech':
        date = {'other-essay':'논술 11.25. ','other-contract':'면접 11.1. ','other-interview':'면접 10.31. '}.get(code,'')
        return date+'최초 합격자 문서등록 12.21~23.'
    raise ValueError(key)



def build():
    RESULT.clear()
    for year in [27,28]:
        for add in (kaist,gist,unist,kentech,postech,tech,holistic):
            add(year)
    for args in EXAMS:
        exam(*args)
    assert len(RESULT)==len({r['id'] for r in RESULT})
    return RESULT


if __name__ == '__main__':
    (DATA / 'special.json').write_text(json.dumps(build(), ensure_ascii=False, indent=2)+'\n')

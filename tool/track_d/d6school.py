"""Sheet-based 2028 admission plans. Keep D5 minimums, cohort and campus identities."""
from copy import deepcopy
from hashlib import sha256
from zipfile import ZipFile

from d5region import PRIVATE, attendance, choose, source_plan
from rules import CHECK, field

ARCHIVES = {
    1: (256172, 1, 'b759e3ee0bf5251cd7065986500ba2f3f108477d9001a8e878e29697949917b9'),
    2: (256175, 2, 'aaf585611d59f5ce459ca7fc62544a8a7952480843b603b08a2ff5a97b4106cd'),
    3: (256178, 1, 'ab3a3188a7a71b61c900cbe04e0c07f3f8247f4679b32e838be51986f97da541'),
    4: (256181, 2, '47b1a4c5dd319fc692088279b5807cb11baec7dfb8dfedc37b600843cab5d1b6'),
}

# Only exact positive D5 scopes are superseded. D5's campus string is the
# cohort key; use the physical labels in d6_scope for exact target matching.
PLANS = {
    '부산': ('[부산][본교]', [11,12,14,27], 'credit_trunc', 80, (5,)),
    '삼육': ('[서울][본교]', [5,6,12,17], 'credit_convergence', 1000, (5,)),
    '동덕여자': ('[서울][본교]', [15,16,26,27,28], 'equal_groups', 1000, (5,9)),
    '상명': ('[충남][제2캠퍼스]', [11,21,22], 'rank_absence', 1000, (5,9)),
    '서울과학기술': ('[서울][본교]', [8,16], 'credit_minimum', 1000, (5,)),
    '인천': ('[인천][본교]', [], 'rank_intervals', 350, (5,9)),
    '고려': ('[서울][본교]', [11,12], 'grade_or_achievement', 80, (5,)),
    '성균관': ('[서울][본교]', [], 'category_split5', 700, (5,)),
    '덕성여자': ('[서울][본교]', [6,7,8,9], 'better_achievement', 1000, (5,)),
    '명지': ('[경기][본교]', [], 'credit_bonus', 1000, (5,9)),
    '가천': ('[경기][본교]', [6,9], 'medical_credit', 100, (5,9)),
    '홍익': ('[서울][본교]', [9], 'achievement_ten', None, (5,)),
    '숭실': ('[서울][본교]', [19,38,39], 'career_three', None, (5,)),
    '경인교육': ('[인천][본교]', [2,3,4], 'rank_or_achievement_attendance', 1000, (5,9)),
    '한국공학': ('[경기][본교]', [6,14], 'top_four', None, (5,)),
}
IDS = {
    '부산': '550-3 550-4 550-5 550-6 550-7 551-3 551-4 551-5 551-6 551-7 551-8 551-9 552-3 552-4 552-5 552-6',
    '삼육': '556-4 556-5 556-6 557-6',
    '동덕여자': '543-3 543-4',
    '상명': '557-9 558-3',
    '서울과학기술': '563-3',
    '인천': '605-8 605-9',
    '고려': '504-4',
    '성균관': '567-4 567-5',
    '덕성여자': '538-5 538-6 538-7',
    '명지': '549-3 549-5',
    '가천': '463-3 463-4 463-5 463-6 463-7 gc-ach',
    '홍익': '660-6 661-6',
    '숭실': '577-5',
    '경인교육': '495-11',
    '한국공학': '648-3',
}

HWP_LOCATOR = {
    '경인교육': '인쇄면 2~4쪽 수시 학교장추천전형 지원 자격·수능 최저·교과성적 및 출결 반영표',
    '성균관': '추천인재 전형 3. 나. 학생부 정량평가 평가 방법 · 공통·선택',
    '명지': '학교장추천전형 · 학생부 교과 반영방법 나~마 · 출결 반영방법',
    '인천': '학생부교과(교과성적우수자전형) · 학교생활기록부 교과성적 산출방법 및 환산점수표',
}

# Preserve independent eligibility and minimum checks even where only the
# grade/credit inputs of a future point table are known.
CHECKS_ONLY = [
    ('건국', '[서울][본교]', [17,46], '477-3 477-4',
     dict(principal='소속 고교장의 추천을 받았나요?',
          school_record='지원 가능한 국내 고교에서 3학년 1학기까지 5학기 이상의 성적을 취득했나요?',
          calc='학생부 교과 정량 성적을 산출할 수 있나요?',
          exam_all='한국사·국어·수학·영어·탐구 반영 영역에 모두 응시했나요?'),
     '교과 정량 700점과 정성 300점이에요. 2022 교육과정은 국수영·과학·사회·한국사 공통·일반·진로 중 상위 20과목이에요. 2015 교육과정은 진로를 제외해요. 등급 기준점수와 경계 동점 처리 방법은 추가 확인이 필요해요.'),
    ('한국외국어', '[서울][본교]', [8,9,21], '650-3 650-4',
     dict(principal='소속 고교장의 추천을 받았나요?',
          cohort='지원 제한 대상에 해당하지 않는 국내 고교 2028년 1월 이후 졸업예정자인가요?',
          school_record='성적이 5학기 이상이고 해당 학기마다 과목별 학점과 석차등급이 기재됐나요?',
          subjects_met='국어·수학·영어·사회(역사·도덕 포함)·과학에 각각 한 과목 이상 성적이 있나요?'),
     '교과 700점과 서류 300점이에요. 3학년 1학기까지 다섯 교과의 등급 환산점수를 학점으로 가중해요. 등급별 점수표는 추가 확인이 필요해요.'),
    ('광운', '[서울][본교]', [10,17], '509-6',
     dict(principal='학교장 추천 명단에 등록됐나요?',
          cohort='지원 가능한 국내 고교 2026년 1월 이후 졸업(예정)자인가요?',
          school_record='국내 고교에서 5학기 이상 이수하고 석차등급을 산출할 수 있나요?'),
     '3학년 1학기까지 교과 90%와 출결 10%예요. 졸업자는 출결만 3학년 2학기까지 반영해요. 공통·일반은 석차, 진로는 성취도로 반영해요. 융합은 제외하며 교과·출결 점수표는 추가 확인이 필요해요.'),
    ('세종', '[서울][본교]', [8,11,17], '572-3',
     dict(principal='소속 학교의 추천 대상자로 등록됐나요?',
          school_record='지원 가능한 국내 정규 고교에서 3학년 1학기까지 5학기 이상 성적을 취득했나요?',
          subjects_met='계열별 반영 교과마다 한 과목 이상 이수하고 반영교과 석차등급이 있나요?',
          course='대학의 최소 이수과목 수를 충족하나요? 모집요강 발표 전에는 아직 모름을 선택하세요.'),
     '공통·일반 80%, 진로 20%예요. 진로 학점이 없으면 공통·일반만 반영해요. 최소 이수과목 수와 환산점수표는 수시 모집요강에 공지돼요.'),
    ('세종', '[서울][본교]', [8,11,17], '572-5',
     dict(school_record='지원 제한 대상이 아닌 국내 정규 고교 졸업(예정)자로 반영교과 석차등급 산출이 가능한가요?',
          cohort='첫 학기 등록과 수강이 가능하고 공군 임관 자격과 연령 기준을 충족하나요?',
          support='동의·보증보험 및 타군 지원금 관련 요건을 모두 충족하나요?'),
     '국어·수학·영어·과학을 반영해요. 1단계 교과 100%에 2단계 공군 합격 여부를 적용해요. 교과 환산점수표는 수시 모집요강에 공지돼요.'),
    ('한양', '[서울][본교]', [13,34], '657-3 657-4 658-5',
     dict(principal='소속 학교장의 추천을 받았나요?',
          cohort='지원 가능한 국내 정규 고교의 2028년 2월 이후 졸업예정자인가요?',
          school_record='국내 고교 성적이 5학기 이상 있고 학생부를 제출할 수 있나요?'),
     '서울캠퍼스는 교과 60%와 학생부종합평가 40%예요. 국수영·사회·과학·한국사 중 석차등급이 있는 과목만 반영해요. 등급별 환산점수표는 추가 확인이 필요해요.'),
    ('한양', '(ERICA)[경기][분교]', [18,32], '658-8 659-3',
     dict(principal='지원·추천 제한에 해당하지 않고 학교장 추천을 받았나요?',
          cohort='2028년 1월 이후 국내 정규 고교 졸업예정자로 국내 고교 성적이 3학기 이상 있나요?'),
     'ERICA는 교과 1,000점이에요. 국수영·사회·과학·한국사 중 사회·과학 융합선택은 성취도, 나머지는 석차등급을 학점으로 가중해요. 환산점수표는 수시 모집요강에 공지돼요.'),
]


def archive_members():
    members = {}
    wanted = {u+'대학교'+v[0] for u,v in PLANS.items()} | {
        '명지대학교[서울][제2캠퍼스]', '홍익대학교[세종][제2캠퍼스]'}
    wanted.add('서강대학교[서울][본교]')
    wanted.update(u+'대학교'+key for u,key,*_ in CHECKS_ONLY)
    for part,(file_id,sn,expected) in ARCHIVES.items():
        filename = PRIVATE / f'd5special/ad{part}.zip'
        if sha256(filename.read_bytes()).hexdigest() != expected:
            raise ValueError(f'2028 plan bundle {part}')
        with ZipFile(filename) as bundle:
            for member in bundle.namelist():
                key = member.split('_2028_')[0]
                if key not in wanted:
                    continue
                assert key not in members
                members[key] = dict(member=member, archive_sha256=expected,
                    sha256=sha256(bundle.read(member)).hexdigest(), published='2026-05-15', revised=None,
                    url=f'https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId={file_id:020d}&fileSn={sn}')
    assert wanted == set(members)
    assert members['경인교육대학교[인천][본교]']['sha256']=='73662d09584ebe11f0095fe14d58046489900f5396472002b9ec332cc9d847bf'
    assert members['명지대학교[서울][제2캠퍼스]']['sha256']==members['명지대학교[경기][본교]']['sha256']
    return members


def policy(name, r):
    track = r['track']
    key = r['supersedes']
    old = r['scale']==9
    checks = r['checks']
    if name=='한국공학':
        assert track=='학생부교과(교과우수자)' and not old
        choose(r,'공학계열','경영학부')
        checks['school_record']='지원 가능한 국내 고교에 2025년 3월 이후 입학해 3학기 이상 성적이 있는 2028년 2월 이전 졸업(예정)자이거나 검정고시 합격자인가요?'
        r.update(rank=[100,96,92,85,20])
        return ('졸업예정자의 국어·수학·영어와 탐구 각 상위 4과목 점수를 확인해요. 공학은 과학, 경영은 사회·과학 중 이수단위가 많은 교과에 한국사를 더해요. '
                '사회·과학 융합선택은 제외해요. 자유전공학부·단과대학 통합선발은 해당하지 않아요. 500점 합산 방식은 추가 확인이 필요해요.')
    if name=='경인교육':
        attendance(r)
        r.update(all_subjects=True, semesters=6 if old else 5,
                 rank=[8,7,6,5,4,3,2,1,0] if old else [8,7,6,5,4],
                 attendance_points=[100,99,98,97,96,95,94,92,90])
        checks['principal']='출신 또는 소속 고등학교장의 추천을 받았나요?'
        checks['cohort']=('국내 고교 2015 개정 교육과정 전 6학기를 이수한 2021년 이후 졸업자인가요? 2020년에 고3 전 과정을 이수하고 그해 졸업한 경우도 포함해요.'
            if old else '국내 고교 2022 개정 교육과정 전 5학기를 이수하는 졸업예정자인가요?')
        checks['school_record']='학생부를 제출하고 5학기 이상 반영 교과 점수를 산출할 수 있나요?'
        checks['eligible']='지원 불가 학교·과정 재학 이력과 학교폭력 조치사항(1~9호) 등 부적격 사유가 없나요?'
        return f'전 교과 {r["semesters"]}학기를 반영해요. 석차등급을 우선하고 없으면 성취도를 써요. 교과는 500점에 학점 가중평균의 50배를 더해요. 미인정 지각·조퇴·결과 합계 3회는 결석 1일이에요. 교과 900점과 출결 100점을 합산해요.'
    if name=='가천':
        if key=='p28-gc-ach':
            assert r['career']==[100,100,99.5,70,70] and r['subjects']==['사회','과학']
            r.update(formula='gc-ach',achievement_only=True)
            checks['cohort']='2028년 2월 국내 고교 졸업예정자인가요?'
            return '1단계는 사회·과학 성취도 상위 10과목의 학점 가중평균이에요. 2단계는 1단계 50%와 면접 50%이며 면접은 계산하지 않아요. 수능 최저는 없어요.'
        r['rank']=[100,99.4,99,98.3,98,97.2,85,60.1,30] if old else [100,99,98,80,30]
        if key in ('p28-463-3','p28-463-4'):
            r.update(formula='excluded_groups',complete=False)
            return '3학년 1학기까지 석차가 있는 국수영과 사회·과학에서 각각 5과목을 빼고 학점으로 가중해요. 어느 과목을 제외해도 값이 같은 경우에만 교과점수를 표시해요.'
        assert r['subjects']==['국어','수학','영어','과학']
        return '의예·한의예·약학은 국어·수학·영어·과학의 석차등급이 있는 전 과목을 3학년 1학기까지 학점으로 가중해요. 일반 모집단위의 각 5과목 제외 규정을 적용하지 않아요.'
    if name=='홍익':
        choose(r,'인문·예술학과·자율전공(인문·예능)' if key=='p28-660-6' else '인문·자율전공(인문·예능)',
               '자연·자율전공(자연·예능)')
        checks['cohort']='지원 가능한 국내 고교에서 3학기 이상 이수한 2028년 2월 이후 졸업예정자인가요?'
        if key=='p28-660-6':
            checks['principal']='소속 고등학교장의 추천을 받았나요?'
        r['achievement_table']=[10,9,7,4,0]
        return '국어·수학·영어에 인문은 사회, 자연은 과학을 더해요. 석차와 성취도가 모두 있는 과목 중 융합선택은 국수영만 반영해요. 성취도 10점표의 학점 가중평균만 보여 드려요. 교과 95%와 출결 5%의 합산 점수는 모집요강 확인이 필요해요.'
    if name=='숭실':
        choose(r,'인문','경상','자유전공학부(인문)','자연·자유전공학부(자연)')
        r.update(achievement_table=[1,1,2,2,3],
                 common_weights=[[35,15,35,15,0],[20,30,35,15,0],[30,20,30,20,0],[15,35,25,0,25]])
        checks['cohort']='2028년 2월 국내 고교 졸업예정자인가요?'
        return '공통·일반 80%와 진로 20%를 구분해요. 진로선택 성취도 A·B는 1등급, C·D는 2등급, E는 3등급이에요. 융합선택은 정성평가로 제외해요. 환산점수는 수시 모집요강 발표 후 확인할 수 있어요.'
    if name=='부산':
        r.update(rank=[100,98,95,90,0], precision=4)
        checks['school_record']='국내 정규고 2028년 졸업예정자로 해당 전형의 국내 성적 요건을 갖췄나요?'
        if '지역' in track:
            checks['regional']='고교 입학일부터 졸업일까지 부산·울산·경남 소재 정규고의 전 교육과정을 이수하나요?'
            if any(s in r['scope'] for s in ['약학부','간호학과','치의예과','의예과']):
                checks['residency']='2022학년도 이후 중학교 입학자라면 비수도권 중학교 전 과정과 중·고교 재학 중 해당 지역 거주 요건을 모두 충족하나요?'
            if '저소득' in track:
                checks['support']='수급권자·수급자·차상위계층 또는 지원 대상 한부모가족에 해당하나요?'
        return '2022 개정 교육과정 졸업예정자 기준이에요. 국수영사과 석차등급을 학점으로 가중하고 평균과 교과 점수를 각각 소수점 넷째 자리까지 버림 처리해요. 학업역량평가 20점은 제외해요.'
    if name=='삼육':
        r['rank']=[100,99,98,90,70]
        checks['school_record']='국내 고교 졸업예정자로 본교 지정교과 성적이 3학기 이상 있나요?'
        if '학교장추천' in track:
            checks['recommend']='학교장 추천과 학폭 관련 추천 자격 기준을 충족하나요?'
        else:
            checks['regional']='농어촌 중·고 6년(본인과 부모 거주) 또는 초·중·고 12년(본인 거주)의 연속 이수·거주 조건을 충족하나요?'
        return '2028년 졸업예정자의 국수영사과(한국사 포함) 전 과목을 학점으로 가중해요. 융합선택은 성취도로 반영하고 100점 기준 교과 점수를 일반학과 1,000점 만점으로 환산해요.'
    if name=='동덕여자':
        r.update(semesters=6 if old else 5, rank=[100,98,95,91,86,80,70,60,40] if old else [100,95,86,70,40])
        r['pharmacy']=key=='p28-543-4'
        checks['recommend']='국내 고교 전 과정을 이수한 2026년 2월 이후 졸업(예정)자로 학교장 추천을 받았나요?'
        fourth='과학' if r['pharmacy'] else '사회(역사·도덕 포함)와 과학 중 높은 교과'
        return f'국어·수학·영어와 {fourth}를 반영해요. 과목별 등급 점수를 교과별로 단순 평균한 뒤 네 교과를 같은 비율로 합산해요.'
    if name=='상명':
        attendance(r)
        r.update(semesters=6 if old else 5, all_subjects=True, precision=3,
            rank=[100,98,95,93,90,70,50,30,0] if old else [100,95,93,70,0])
        checks['school_record']='2026년 2월 이후 국내 고교 졸업(예정)자로 5학기(졸업예정자는 3학년 1학기 포함 4학기) 이상 이수했나요?'
        return '천안캠퍼스에서 석차등급으로 평가한 전 교과를 학점으로 가중해요. 교과 95%, 출결 5%이고 미인정 지각·조퇴·결과 3회가 결석 1일이에요.'
    if name=='서울과학기술':
        r['rank']=[1000,990,977,967,0]
        choose(r, '자연계열', '인문계열', 'ST자유전공·건축학')
        checks['recommend']='지원 가능한 국내 정규고 졸업예정자로 학교장 추천을 받고 3학기 이상 국내 고교 성적이 있나요?'
        return '2028년 졸업예정자 기준이에요. 국수영에 자연은 과학, 인문은 사회·한국사, ST자유전공·건축학은 모두 포함해요. 반영교과 석차등급 과목 80학점 이상이 필요해요.'
    if name=='인천':
        r.update(rank=[350,349,347,345,343,341,338,335,332,329,325,321,317,313,307,300,280,250,200],
            upper=[1.29,1.49,1.99,2.24,2.49,2.74,2.99,3.24,3.49,3.74,3.99,4.24,4.49,4.74,4.99,5.49,5.99,7.99,9]
            if old else [1.17,1.33,1.49,1.67,1.83,1.99,2.17,2.33,2.49,2.67,2.83,2.99,3.17,3.33,3.49,3.67,3.83,3.99,5])
        if key=='p28-605-8':
            choose(r,'인문·패션산업·디자인','자연(패션산업 제외)','자유전공학부(인문)','자유전공학부(자연)')
        checks['recommend']='지원 가능한 국내 고교 2026년 이후 졸업(예정)자로 3학기 이상 이수하고 학교장 추천을 받았나요?'
        return '3학년 1학기까지 교과별 가중 등급을 소수 둘째 자리로 반올림해요. 미이수 교과는 최저 등급이에요. 350점에 학점당 0.05점(자유전공 0.2점)을 가산해 만점을 넘을 수 있어요.'
    if name in ('고려','성균관'):
        r['all_subjects']=True
        checks['recommend']='해당 전형에 지원 가능한 국내 고교 2028년 졸업예정자로 5학기 성적과 학교장 추천이 있나요?'
        if name=='고려':
            checks['eligibility']='학교폭력 관련 추천 제외 대상이 아니며 원점수·평균이 기재된 과목의 5학기 성적이 있나요?'
            r['rank']=[100,95,83,67,55]
            return '공동·온라인 포함 전 교과 중 원점수와 평균이 있는 과목을 확인하세요. 석차등급이 없으면 성취도를 사용해요. 서류 20%는 제외해요.'
        r.update(rank=[1000,950,880,750,600], elective=[1000,970,900,800,650])
        return '원점수·평균·석차등급이 있는 전 교과를 확인하세요. 공통과 선택을 각각 학점으로 가중해 35%씩 반영해요. 정성평가 30%는 제외해요.'
    if name=='덕성여자':
        attendance(r)
        r['rank']=[100,98,95,85,0]
        if key=='p28-538-5':
            choose(r,'과학기술대학·가상현실융합·데이터사이언스·AI신약','자유전공학부')
        r['career_subject']='사회' if key=='p28-538-6' else '과학'
        checks['recommend']='국내 지원 가능 고교 2028년 졸업예정자로 5학기 성적과 학교장 추천이 있나요?'
        return '공통·일반·진로의 등급과 성취도 중 높은 점수를 써요. 교과 90%와 출결 10%에 지정 교과의 진로 이수학점 3%를 총점에 더해요.'
    if name=='명지':
        attendance(r)
        choose(r,'인문사회(공간디자인 포함)','자연공학(건축학부 포함)')
        r.update(rank=[100,98,96,94,89,68,60,30,0] if old else [100,96,89,68,0],precision=3)
        checks['recommend']='지원 가능한 국내 고교 2026년 2월 이후 졸업(예정)자로 3학기 이상 이수하고 학교장 추천을 받았나요?'
        checks['eligibility']='학교폭력 조치사항으로 지원이 제한되지 않나요?'
        return '반영교과 전 과목을 학점으로 가중해요. 학점당 0.05점 가산 후 소수 셋째 자리까지 버리고 9배 한 뒤 출결을 더해요. 등급·성취도 없는 가산 전용 과목은 지원하지 않아요.'
    raise ValueError(name)


def refine(rows):
    """Preserve R3 keys, courses, semesters, minimums and verified plan references."""
    notes={
        'career_four':'자유전공은 사회와 과학을 나눠 상위 4개를 확인해요. 같은 등급의 학점이 다르면 임의로 고르지 않아요.',
        'achievement_three':'석차등급 반영 과목이 10개 이하인 경우의 0점은 5학기 반영 성적을 모두 확인한 경우에만 계산해요.',
        'attendance_credit':'미인정 결석만으로도 감점이 출결 10점 이상인 경우 출결은 0점이에요.',
        'area_bonus':'과목마다 학점이 같은 교과는 국어·영어·수학·탐구의 반영비율을 적용해 가산 전 성적을 확인해요.',
        'area_five':'교과별 학점이 같고 상위 5과목씩 갖춘 경우에 국어·영어·수학·탐구의 반영비율을 적용해 가산 전 성적을 확인해요.',
    }
    updated=set()
    for r in rows:
        formula=r.get('formula')
        if r['mode']!='d6focus' or formula not in notes:
            continue
        assert not r['complete'] and r['year']==2028
        r.update(mode='d6school',note=r['note']+' '+notes[formula])
        if formula=='achievement_three':
            next(x for x in r['fields'] if x['key']=='confirmed')['label']=(
                '3학년 1학기까지 5학기 반영 과목을 모두 확인했나요? 빠진 석차등급이 있으면 0점으로 잘못 계산될 수 있어요.')
        if formula in ('area_bonus','area_five'):
            r['area_percent']=[[20,20,30,30],[20,30,30,20]]
            r['checks']['rank_count']='반영 교과별로 석차등급이 있는 과목이 각각 3개 이상인가요?'
            r['checks']['partial_record']='국내고 일부 이수자라면 교과별 이수 과목 수가 이수학기 수 이상인가요? 해당하지 않으면 예를 선택하세요.'
            if formula=='area_five':
                r['checks']['partial_record']=r['checks']['partial_record'].replace('일부 이수자라면','일부 이수자 또는 조기졸업자라면')
                r['checks']['graduated']='2005년 2월 이후 졸업했고 대학의 지원 제한 대상에 해당하지 않나요?'
            r['fields'] += [field(k,q,options=CHECK) for k,q in r['checks'].items()
                            if k not in {f['key'] for f in r['fields']}]
        updated.add(formula)
    assert updated==notes.keys()


def additions(base):
    members = archive_members()
    from d6_plans import pending_exam
    yield pending_exam(base,members)
    # CAU already has an official, revised campus plan. Preserve it and the
    # original minimum source instead of replacing them with the earlier bundle.
    for suffix in ('622-10','623-3','623-4'):
        r=deepcopy(base['p28-'+suffix])
        assert r['track']=='학생부교과(지역균형)' and r['mode']=='x28minimum' and r['scale']==5
        assert r['source']['sha256']=='35c125a6889ae50b1a9f87cef50b7e08b3618f2e7e4457fa41e2e58d934bc452'
        r.update(id=f'd6s-{suffix}-5',supersedes=r['id'],revision='d-20261224.6',mode='d6school',
                 school=True,formula='rank_units',unit_profile='all',semesters=5,complete=False,maximum=None,
                 note='지역균형은 교과 90%와 출결 10%예요. 3학년 1학기까지 전 교과의 석차등급별 이수단위를 확인해요. 교과·출결 점수표와 최소 이수과목 수는 모집요강에 공지돼요. '+r['note'])
        r['fields'].append(field('confirmed','5학기 동안 석차등급이 있는 모든 과목을 선택했나요?',options=['확인 전','확인했어요']))
        yield r
    for name,key,pages,suffixes,checks,note in CHECKS_ONLY:
        for suffix in suffixes.split():
            row=base['p28-'+suffix]
            assert row['university']==name+'대학교' and row['year']==2028 and row['mode']=='x28minimum'
            if name=='한양':
                assert row['campus']==('ERICA' if 'ERICA' in key else '서울')
            r=deepcopy(row)
            r.update(id='d6q-'+suffix,revision='d-20261224.6',supersedes=row['id'],note=note+' '+row['note'])
            source_plan(r,members,key,pages)
            assert not checks.keys() & {f['key'] for f in r['fields']}
            r['checks'].update(checks)
            r['fields'] += [field(k,q,options=CHECK) for k,q in checks.items()]
            if name in ('건국','한국외국어') or (name=='한양' and r['campus']=='서울'):
                assert r['scale']==5 and not r['school']
                profile={'건국':'top20','한국외국어':'five','한양':'six'}[name]
                r.update(mode='d6school',school=True,formula='rank_units',unit_profile=profile,
                         semesters=5,maximum=None)
                prompt='2028년 졸업예정자로 5학기 동안 반영 교과의 석차등급 과목을 모두 확인했나요?'
                if profile=='top20':
                    prompt='2022 개정 교육과정 졸업예정자로 공통·일반·진로의 석차등급 과목을 모두 확인했나요?'
                    r['note']='2028년 졸업예정자 기준으로 3학년 1학기까지 석차등급 상위 20개를 확인해요. '+r['note']
                r['fields'].append(field('confirmed',prompt,options=['확인 전','확인했어요']))
            elif name in ('광운','세종','한양'):
                assert not r['school'] and r['scale']==5 and '예체능계열' not in r['scope']
                assert '스포츠융합과학과' not in r['scope']
                profile={'광운':'career','세종':'split' if suffix=='572-3' else 'science',
                         '한양':'fusion'}[name]
                r.update(mode='d6school',school=True,formula='plan_units',unit_profile=profile,
                         semesters=5,maximum=None)
                if profile=='split':
                    r['fields'].append(field('department','모집단위의 반영 계열',
                        options=['선택해 주세요','인문','자연','자유전공학부']))
                    r['note']+=' 국어·수학·영어·탐구 순서로 인문은 35·15·35·15%, 자연은 15·35·25·25%, 자유전공은 20·30·30·20%예요.'
                r['fields'].append(field('confirmed','5등급제에서 3학년 1학기까지 반영 교과와 과목 구분을 모두 확인했나요?',
                                         options=['확인 전','확인했어요']))
            assert not r['complete'] and r['minimum']==row['minimum']
            yield r
    for name, (label,pages,formula,maximum,scales) in PLANS.items():
        for suffix in IDS[name].split():
            row=base['p28-'+suffix]
            assert row['university']==name+'대학교' and row['year']==2028
            assert row['mode']==('x28school' if name=='가천' and suffix not in ('463-3','463-4') else 'x28minimum')
            for scale in scales:
                if suffix=='gc-ach' and scale==9:
                    continue  # Graduates require raw scores, never use achievement ratings.
                r=deepcopy(row)
                r.update(id=f"d6s-{suffix}-{scale}",revision='d-20261224.6',mode='d6school',scale=scale,
                    formula=formula,school=True,semesters=5,precision=4,maximum=maximum,complete=maximum is not None,
                    supersedes=row['id'],scope=row['scope']+f' · {scale}등급제')
                key={'549-5':'[서울][제2캠퍼스]', '661-6':'[세종][제2캠퍼스]'}.get(suffix,label)
                source_plan(r,members,key,{'gc-ach':[7,10], '661-6':[36]}.get(suffix,pages))
                if name in HWP_LOCATOR:
                    r['source']['section']=HWP_LOCATOR[name]
                note=policy(name,r)
                if scale==9:
                    r.pop('supersedes')
                if r.get('attendance'):
                    r['checks']['attended']=r['attendance']
                prompt='학기·등급제와 해당 과목의 성적·학점을 모두 확인했나요?'
                if name in ('고려','성균관'):
                    prompt='5학기 중 원점수·평균이 있는 반영 대상 과목만 빠짐없이 선택했나요?'
                if name=='명지':
                    prompt='등급과 성취도가 모두 없는 가산 전용 과목이 없고 이수학점을 모두 확인했나요?'
                if r['formula']=='excluded_groups':
                    prompt='국어·수학·영어·사회·과학의 석차등급 과목을 제외하기 전 상태로 모두 선택했나요?'
                if r['formula']=='top_four':
                    prompt='2028년 졸업예정자로 한국사를 포함한 반영 교과와 융합선택 구분을 모두 확인했나요?'
                if not any(f['key']=='confirmed' for f in r['fields']):
                    r['fields'].append(field('confirmed',prompt,options=['확인 전','확인했어요']))
                existing={f['key'] for f in r['fields']}
                r['fields'] += [field(k,q,options=CHECK) for k,q in r['checks'].items() if k not in existing]
                phase_note=' 시행계획 기준이며 지원 자격은 별도예요. ' if name=='경인교육' else ' 학교폭력 감점 전 시행계획 기준이에요. '
                r['note']=note+phase_note+row['note'].split('시행계획')[0]
                yield r


def verified_tables(base):
    """Reuse D2 conversion tables within the exact cohort covered by the plan."""
    tech='796848a4d1eba2c6ee79f750a9d1c985476f9034c04a605f9f1d2493846fb5b5'
    aat='b3de91d77dc7dbfaf56a4e883177d2e96e60cbef17bdd6339d073f227aa28b6b'
    assert sha256((PRIVATE/'special/tech28.pdf').read_bytes()).hexdigest()==tech
    assert sha256((PRIVATE/'expand28/knu.pdf').read_bytes()).hexdigest()==aat
    seen=[]
    for key,row in base.items():
        if row['year']!=2028 or row['phase']!='수시':
            continue
        src=row['source']['sha256']
        if src==tech and row.get('formula')=='weighted':
            graduate=row.get('graduate',False)
            assert row['scale']==(9 if graduate else 5)
            assert row['rank']==([100,99,95,85,80,55,50,40,20] if graduate else [100,95,80,50,20])
            assert row['career']==([92,75,30] if graduate else [100,92,80,50,20])
            note=' 교과 100점 기준으로 이수단위를 반영해요. 학폭 감점 전이며 소수 둘째 자리 표시는 참고용이에요.'
            if graduate and row['achievement_only']:
                note+=' 졸업생 성취수준 D·E는 점수표가 없어 계산하지 않아요.'
        elif src==aat and row['track']=='논술(AAT전형)':
            assert row['formula']=='knu' and row['rank']==[150,140,130,100,0] and row['scale']==5
            assert not any(n in row['scope'] for n in ('생태환경대학','과학기술대학','자율미래인재학부'))
            note=' 교과 150점만 계산해요. 논술 350점은 별도이며 전형 총점은 500점이에요.'
        else:
            continue
        seen.append(src)
        yield dict(row,id='d6t-'+key,supersedes=key,revision='d-20261224.6',
                   complete=True,checked_terms=6 if row.get('graduate') else 5,note=row['note']+note)
    assert seen.count(tech)==12 and seen.count(aat)==8

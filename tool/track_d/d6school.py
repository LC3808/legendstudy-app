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
}

HWP_LOCATOR = {
    '성균관': '추천인재 전형 3. 나. 학생부 정량평가 평가 방법 · 공통·선택',
    '명지': '학교장추천전형 · 학생부 교과 반영방법 나~마 · 출결 반영방법',
    '인천': '학생부교과(교과성적우수자전형) · 학교생활기록부 교과성적 산출방법 및 환산점수표',
}


def archive_members():
    members = {}
    wanted = {u+'대학교'+v[0] for u,v in PLANS.items()} | {'명지대학교[서울][제2캠퍼스]'}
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
    assert members['명지대학교[서울][제2캠퍼스]']['sha256']==members['명지대학교[경기][본교]']['sha256']
    return members


def policy(name, r):
    track = r['track']
    key = r['supersedes']
    old = r['scale']==9
    checks = r['checks']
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


def additions(base):
    members = archive_members()
    for name, (label,pages,formula,maximum,scales) in PLANS.items():
        for suffix in IDS[name].split():
            row=base['p28-'+suffix]
            assert row['university']==name+'대학교' and row['year']==2028 and row['mode']=='x28minimum'
            for scale in scales:
                r=deepcopy(row)
                r.update(id=f"d6s-{suffix}-{scale}",revision='d-20261224.6',mode='d6school',scale=scale,
                    formula=formula,school=True,semesters=5,precision=4,maximum=maximum,complete=True,
                    supersedes=row['id'],scope=row['scope']+f' · {scale}등급제')
                key='[서울][제2캠퍼스]' if suffix=='549-5' else label
                source_plan(r,members,key,pages)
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
                r['fields'].append(field('confirmed',prompt,options=['확인 전','확인했어요']))
                existing={f['key'] for f in r['fields']}
                r['fields'] += [field(k,q,options=CHECK) for k,q in r['checks'].items() if k not in existing]
                r['note']=note+' 학교폭력 감점 전 시행계획 기준이에요. '+row['note'].split('시행계획')[0]
                yield r

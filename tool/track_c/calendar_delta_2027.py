"""Build the private Yonsei 2027 Seoul regular delta from two pinned PDFs.

Pass a Git-external directory containing guide.pdf, ksat.pdf and board. No
network, DB writes or reprocessing of previous PENDING files. Requires pypdfium2.
"""
import argparse
from datetime import datetime
from decimal import Decimal
from hashlib import sha256
import json
from pathlib import Path
import re
from uuid import UUID, uuid5

import pypdfium2 as pdf

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'data/track_c/calendar_delta_2027.json'
UID = '9076637b-d827-5bb6-8e4e-954bd2a05805'
BOARD = 'https://admission.yonsei.ac.kr/seoul/admission/html/counsel/dataView.asp?BBS_NO=3519&s_data='
BASE = 'https://www2.yonsei.ac.kr/entrance/2027/jungsi/docu/'
SOURCES = {
    'guide': ('2027_jungsi_plan(260901).pdf', '5bd1a598053e95648029499a887fbf385168fae412e670f57eaab9fde71303e0'),
    'ksat': ('2027ksat.pdf', 'c895eeacccea2553b6588419f383bc66f6a2270dca3c76230a0c3a61fa7dd9a3'),
}
BOARD_HASH = '482c40c8672b76a61566545bd1e35d439ecce12275cf5743416d47b9e3d8bee2'


def require(test, message):
    if not test:
        raise ValueError(message)


def build(folder, write=False):
    require(not folder.resolve().is_relative_to(ROOT), 'private folder only')
    board = (folder / 'board').read_bytes()
    require(sha256(board).hexdigest() == BOARD_HASH, 'board revision')
    pages = {}
    for key, (file, digest) in SOURCES.items():
        raw = (folder / (key + '.pdf')).read_bytes()
        require((BASE+file).encode() in board and sha256(raw).hexdigest() == digest, key)
        doc = pdf.PdfDocument(raw)
        for n in ([15,16,20,21,23,24,25,26,28,29,31,46,47] if key == 'guide' else [1,2,3,5,6]):
            pages[key,n] = doc[n-1].get_textpage().get_text_range()
    events = []

    def event(code, kind, scope, page, marker, **fields):
        text = pages['guide', page]
        require(marker in text, marker)
        row = dict(event_type=kind, scope=scope, pdf_pages=[page], locator=code,
                   event_key=str(uuid5(UUID(UID), '2027/서울/정시/'+code)))
        for field, val in fields.items():
            if field not in ('start','end','at','before','not_before','by','date'):
                row[field] = val
                continue
            day, _, hm = val.partition(' ')
            iso = '2027-' + day + ('T'+hm+':00+09:00' if hm else '')
            dt = datetime.fromisoformat(iso)
            token = f'{dt.month}.{dt.day}.({"월화수목금토일"[dt.weekday()]})'
            require(token in text and (not hm or hm in text), token)
            row[field] = iso
        if 'start' in row:
            require(row['start'] <= row['end'], code)
        events.append(row)

    event('apply','APPLICATION_PERIOD','정시 인터넷 접수',20,'인터넷 원서접수',start='01-04 10:00',end='01-06 17:00')
    event('consent','DOCUMENT_SUBMISSION','학생부·검정고시 합격증명서 온라인 제공 동의 해당자',16,'온라인 제공 동의',start='01-04 10:00',end='01-06 17:00')
    event('upload','DOCUMENT_SUBMISSION','해당자 PDF 업로드',20,'서류 업로드',start='01-04 10:00',end='01-07 17:00')
    event('sports','PRACTICAL','체능계열 실기 대상자',20,'체육교육학과',start='01-13',end='01-15')
    event('pe','INTERVIEW','체육교육학과',20,'체육교육학과',date='01-15')
    event('music','PRACTICAL','음악대학 전 모집단위',20,'음악대학',start='01-18',end='01-24')
    event('stage','STAGE_RESULT','의예과·국제계열 2단계 평가 대상자 발표',20,'2단계 평가대상자 발표',date='01-15',stage=1)
    for code, unit in [('medicine','의예과'),('international','국제계열')]:
        event(code,'INTERVIEW',unit+' 2단계 대상자',20,unit+' 면접시험',date='01-17')
    event('first','INITIAL_RESULT','최초합격 발표',20,'합격자 발표',at='02-05 14:00')
    reg = 'REGISTRATION_DEADLINE'
    event('register',reg,'최초합격자 등록',20,'합격자 등록',start='02-10',end='02-12 16:00')
    for i, day in enumerate(['02-15','02-16'],1):
        event(f'offer{i}','ADDITIONAL_RESULT',f'{i}차 충원 발표 · 08시 이전',20,'08:00 이전',before=day+' 08:00')
        event(f'register{i}',reg,f'{i}차 충원 등록',20,'09:30 ~ 14:00',start=day+' 09:30',end=day+' 14:00')
    event('phone','ADDITIONAL_RESULT','3차 이후 전화 충원',20,'15:00 이후',not_before='02-16 15:00',end='02-17 18:00')
    event('phone_window',reg,'3차 이후 등록 범위 · 차수별 개별 마감 우선',20,'차수별 등록마감 시간은 상이',start='02-17 09:30',end='02-18 16:00',individual_deadline=True)
    event('withdraw','OTHER','서울캠퍼스 등록 포기 신청기한',21,'등록 포기 신청기한',by='02-17 14:00')
    event('originals','DOCUMENT_SUBMISSION','최종합격자 업로드 서류 원본 제출',15,'서류의 원본',by='02-24')
    require(len({e['event_key'] for e in events}) == len(events)==19, 'duplicate event')

    # English and history appear to the right of the percentile table.
    lookup = {}
    for n,lo,hi in [(5,53,100),(6,0,52)]:
        for line in pages['ksat',n].splitlines():
            m=re.match(r'^(\d+) (\d+(?:\.\d+)?)(?: |$)',line)
            if m and lo<=int(m[1])<=hi:
                require(m[1] not in lookup, 'duplicate percentile')
                lookup[m[1]] = {'value':m[2], 'page':n}
    require(list(map(int,lookup))==list(range(100,-1,-1)), 'percentile coverage')
    values=[Decimal(v['value']) for v in lookup.values()]
    require(all(a>b for a,b in zip(values,values[1:])), 'conversion order')
    private=json.dumps(lookup,ensure_ascii=False,indent=2).encode()
    target = folder / 'percentiles.json'
    if write and not target.exists():
        target.touch(mode=0o600, exist_ok=False)
        target.write_bytes(private)
    require(target.read_bytes() == private, 'private percentile revision')

    rules=[]
    for scope, typ, scale, grade, interview, practical, stage, page, marker in [
        ('인문계열',1,950,50,0,0,None,23,'인문계열 모집단위'),
        ('자연계열(의예 제외)',2,950,50,0,0,None,23,'자연계열 모집단위'),
        ('상경대학·생활과학대학·간호대학',3,950,50,0,0,None,23,'상경대학, 생활과학대학, 간호대학'),
        ('의예과',2,900,50,50,0,2.5,25,'250% 900 50 - 950'),
        ('언더우드국제대학',3,900,50,50,0,3,25,'300% 900 50 - 950'),
        ('체육교육학과',3,850,0,50,100,None,28,'체육교육학과 850 100 - 50'),
        ('스포츠응용산업학과',3,900,0,0,100,None,28,'스포츠응용산업학과 900 - 100'),
    ]:
        text=pages['guide',page]
        require(marker in text and '자유선택 2과목' in text and '고등학교 졸업자' in text,scope)
        require(scale+grade+interview+practical==1000,scope)
        if page==23:
            require('950 50 1,000' in text,scope)
        if page==25:
            require('100% 900 50 50 1,000' in text,scope)
        rules.append(dict(scope=scope,guide_pages=[page,page+1],csat_type=typ,
                     first_stage_multiple=stage,final_points=dict(csat=scale,school=grade,interview=interview,practical=practical),
                     total=1000,track_link=None,qualification_verified=False))
    data=dict(year=2027,source_kind='정시 모집요강',checked_on='2026-12-23',public=False,
              verification_status='PENDING',comparison_allowed=False,prediction_allowed=False,
              operation='ADD',source_board=BOARD,board_sha256=BOARD_HASH,
              sources=[dict(university='연세대학교',university_id=UID,campus='서울',
              source_url=BASE+SOURCES['guide'][0],sha256=SOURCES['guide'][1],
              pdf_pages=[15,16,20,21],events=events)],
              admission_elements=dict(phase='정시',group='가',track='일반전형',rules=rules,
                eligibility='고교 졸업·2027년 2월 졸업예정 또는 법령상 동등 이상 학력 및 필수 수능 응시',
                required=['국어','수학','영어','한국사','사회·과학탐구 자유선택 2과목'],
                conditions={'언더우드학부(생명과학공학)':'수시 미충원 시 선발 (25쪽)',
                  '체육교육학과':'실기 면제 별도 심사 (31쪽)',
                  '의예과':'대면 및 현장 녹화 면접 (26쪽)','국제계열':'영어 제시문 현장 녹화 면접 (26쪽)'},
                school=dict(guide_pages=[46,47],scope='학생부 50점 적용 범위만',subjects='전 과목',grade_scale=9,
                  method='기본 40점과 두 과목군별 이수단위 가중평균, 미인정 출결 감점',
                  exceptions='과학탐구실험은 절대평가군, 이수 여부만 표시된 과목 제외. 비교평가 대상 별도 확인',semesters=None),
                not_verified=['학생부종합','수능최저','논술','모집단위별 UUID 연결']),
              csat=dict(source_url=BASE+SOURCES['ksat'][0],sha256=SOURCES['ksat'][1],enabled=False,
                scope='서울 가군 일반전형 위 7개 범위',input_basis='국어·수학 표준점수, 탐구 백분위 변환, 영어·한국사 등급',
                english_by_grade=[100,95,87.5,75,60,40,25,12.5,5],
                history_deduction_by_grade=[0,0,0,0,0.2,0.4,0.6,0.8,1],
                formula='영역별 점수 합 × 전형별 수능 배점 / 분모 이후 한국사 감점, 소수점 다섯째 자리 반올림',
                theoretical_points_only=True,
                types=[dict(type=1,pages=[1],korean=1.5,math=1,inquiry_sum=1,bonus='사회탐구 해당 과목 3%',denominator=800),
                       dict(type=2,pages=[2,3],korean=1,math=1.5,inquiry_sum=1.5,bonus='과학탐구 해당 과목 3%',denominator=900),
                       dict(type=3,pages=[3],korean=1,math=1,inquiry_sum=0.5,bonus='없음',denominator=600)],
                percentile_pages=[5,6],private_lookup_entries=len(lookup),private_lookup_sha256=sha256(private).hexdigest()))
    return json.dumps(data,ensure_ascii=False,indent=2)+'\n'


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('folder',type=Path)
    parser.add_argument('--write',action='store_true')
    args=parser.parse_args()
    result=build(args.folder, args.write)
    if args.write:
        OUT.write_text(result)
    else:
        require(result==OUT.read_text(),'candidate mismatch')
    print('Yonsei Seoul: 19 events, 7 admission scopes, 3 CSAT types, 101 private rows')

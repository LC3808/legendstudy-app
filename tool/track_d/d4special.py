"""Compile official plan evidence. No source document or personal records in Git."""
from hashlib import sha256
import json
from pathlib import Path

from rules import CHECK, field, source

DATA = Path('data/track_d')
PRIVATE = Path.home() / 'LegendStudy_Private/TrackD_20261224/d4special'
REV = 'd-20261224.4'
NAMES = {r['name']: r['id'] for r in json.loads((DATA / 'required.json').read_text())}
CJ = '청주교육대학교'
BN = '부산대학교'
DG = '대구경북과학기술원(DGIST)'
DN = '대구교육대학교'
SOURCES = {
    DN: dict(file=['dn2.png', 'dn3.png', 'dn4.png', 'dn5.png'],
             sha256='d0e9243b6bd0355c90f3d8c8591d68a05ae67f2839ab9b1cbccf8eab972bc6f6',
             hash_scope='official_webbook_rendered_spreads_dn2_dn3_dn4_dn5_concatenated',
             title='대구교육대학교 2028학년도 대학입학전형 시행계획',
             url='https://webbook.dnue.ac.kr/view/b2a9d8dd-5558-4eb8-813e-7f04c6e0a11e',
             notice='https://www.dnue.ac.kr/ipsi/CMS/Board/Board.do?mCode=MN026', published='2026-07-09'),
    CJ: dict(file='cj28.pdf', sha256='2c9c4102a3c4bf07630146c108cabd84484198119ed4683f4db6f7cd55870c12',
             title='청주교육대학교 2028학년도 대학입학전형 시행계획',
             url='https://www.cje.ac.kr/attach/cms/board/2026/04/3280594FDCE244B6A92286D7D757CE42.pdf',
             notice='https://www.cje.ac.kr/ipsi/web/board/brdDetail.do?menu_cd=000007&num=92340',
             published='2026-04-29'),
    BN: dict(file='bn28.pdf', sha256='7d876f0779d27f11f701f3499e6231eb2768a597e3e09c811639c59fce16694b',
             title='2028학년도 부산대학교 대학입학전형 기본계획 · 연제캠퍼스 통합 반영',
             url='https://enter.bnue.ac.kr/file/download?fileKey=20260907135339-d2890068af2b454fbe32da4a9ef35b5a',
             notice='https://enter.bnue.ac.kr/board/detail/helper01/44432?pageIndex=1&searchCategory=title',
             published='2026-04-29', revised='2026-08-31'),
    DG: dict(file='gn27.pdf', sha256='1614fc9da16f7f8a3879c78952fb827c05a7f28958d128af12268877d99750f0',
             title='경남교육청 2027학년도 대학입학전형계획 분석 · DGIST 시행계획안 기준',
             url='https://jinhak.gne.go.kr/fileupload/univ2027.pdf',
             notice='https://jinhak.gne.go.kr/univ_2027_view.do',
             pdf_created='2026-04-20', evidence='education_office_plan_analysis')
}


def plan(school, code, phase, track, scope, pages, note, checks,
         mode='information', fields=(), **params):
    meta = SOURCES[school]
    src = source(meta['title'], pages, meta['url'], meta['sha256'])
    src.update({k: v for k, v in meta.items() if k != 'file'})
    return dict(id='d4special-' + code, university=school, university_id=NAMES[school],
                year=2027 if school == DG else 2028,
                campus={DN: '본교', BN: '연제', CJ: '본교', DG: '대구'}[school],
                phase=phase, track=track, scope=scope, school=False, source=src,
                revision=REV, stage='plan', mode=mode, note=note, checks=checks,
                fields=[*fields, *[field(k, v, options=CHECK) for k, v in checks.items()]],
                complete=(mode == 'capped'), **params)


GRAD = '고교 졸업(예정) 또는 법령상 동등 이상의 학력이 있나요?'
REGULAR = '국내 정규 고교 3년 전 과정을 마치고 졸업했거나 졸업 예정이며 학교생활기록부가 있나요?'
SUPPORT = '해당 전형에서 인정하는 수급자·수급권자·차상위계층·한부모가족 지원 대상 중 하나에 해당하나요?'


def education(school):
    bn = school == BN
    prefix = 'bn28-' if bn else 'cj28-'
    scope = '교육대학 초등교육학부' if bn else '초등교육과'
    common = [
        ('rural', '농어촌학생', 12 if bn else 7,
         dict(regular=REGULAR, school_type='특수목적고 출신이 아닌가요?',
              rural='지정 농어촌·도서벽지 중고교 6년과 부모·본인 거주, 또는 초중고 12년과 본인 거주 중 한 유형을 모두 충족하나요?')
         if bn else
         dict(rural='읍·면 또는 도서·벽지 중고교 전 과정을 연속 이수하고 졸업했거나 졸업 예정인가요?',
              residence='중학교 입학부터 고교 졸업까지 본인과 부모 모두 해당 지역에 계속 거주했나요? 예외 사유는 대학에 확인하세요.',
              school_type='특수목적 중고교나 검정고시 출신에 해당하지 않나요?')),
        ('access', '장애인등대상자' if bn else '장애인학생', 12 if bn else 10,
         dict(graduate=GRAD, category='등록 장애인으로 특수교육법의 대상이거나 모집계획에 명시된 보훈 상이등급 등록자인가요?'
              if bn else '장애인복지법상 장애인 등록 또는 보훈 상이등급 등록 요건을 충족하나요?')),
        ('support', '저소득층학생' if bn else '기회균형선발제', 5 if bn else 8,
         dict(graduate=GRAD, category=SUPPORT)),
    ]
    early = [
        ('talent', '초등교직적성자' if bn else '배움나눔인재', 65 if bn else 42, dict(graduate=GRAD)),
        ('region', '지역인재', 125 if bn else 134,
         dict(region='부산·울산·경남의 정규 고교 3년 전 과정을 이수하고 졸업했거나 졸업 예정인가요?'
              if bn else '충북·세종·대전의 고교에서 입학부터 졸업(예정)까지 전 교육과정을 이수했나요?',
              record='해당 고교 재학 기간 전체의 학교생활기록부를 제출할 수 있나요?')),
        ('merit', '국가보훈대상자', 3, dict(graduate=REGULAR if bn else GRAD,
                                    category='보훈 관련 법령상 교육지원 대상이고 대학입학특별전형대상자증명서를 제출할 수 있나요?')),
        *([] if bn else [('family', '다문화가족자녀', 5, dict(graduate=GRAD,
                                                     category='다문화가족지원법 제2조에 해당하는 가족의 자녀인가요?'))]),
        *common,
    ]
    for key, label, seats, checks in early:
        if bn:
            method = '학생부 정성평가로 3배수를 뽑아요. 2단계는 1단계 60%와 면접 40%이며 실질 비율은 70%와 30%예요.'
        elif key == 'talent':
            method = '면접 없이 서류 정성평가 100%로 선발해요.'
        else:
            count = 2 if key == 'region' else 3
            method = f'서류 정성평가로 {count}배수를 뽑고 1단계 60%와 면접 40%를 반영해요.'
        conduct = '학교폭력 조치 1~7호는 감점, 8~9호는 결격이에요.' if not bn and key == 'talent' else '학교폭력 조치 1~9호는 결격이에요.'
        yield plan(school, prefix+key, '수시', '학생부종합('+label+'전형)', scope,
                   [3, 4, 5, 6] if bn else [2, 3, 4, 5],
                   f'{seats}명 계획이에요. 수능 최저는 없어요. {method} {conduct}',
                   checks, places=seats)
    for key, label, seats, conditions in [('general', '일반', 120 if bn else 68, dict(graduate=GRAD)), *common]:
        general = key == 'general'
        checks = dict(conditions)
        checks['exam'] = '2028학년도 수능 국어·수학·영어·통합사회·통합과학을 응시했나요?' if bn else (
            '2028학년도 국어·수학·영어·한국사·탐구 두 과목(통합사회·통합과학)을 응시했나요?')
        intro = f'{seats}명 계획이에요.' if general else '수시 정원외 미충원 인원이 있을 때만 선발해요.'
        if bn:
            details = ('국어·수학과 통합사회·통합과학 합에 각각 1.25를 곱해 각 200점까지 반영하고 영어를 더해요. '
                       '수능 800점과 면접 200점은 별도예요. 최저는 없고 학교폭력 조치 1~9호는 결격이에요.')
            extra = dict(mode='capped', maximum=800, precision=2, english=[200, 190, 176, 152, 118, 78, 44, 20, 0],
                         fields=[field('ko', '국어 표준점수', 0, 200), field('math', '수학 표준점수', 0, 200),
                                 field('inq1', '통합사회 표준점수', 0, 100), field('inq2', '통합과학 표준점수', 0, 100),
                                 field('english', '영어 등급')])
        else:
            details = ('면접 없이 수능 1,000점이에요. 학교폭력 조치 1~7호는 감점, 8~9호는 결격이에요.' if general else
                       '수능 800점과 면접 200점이에요. 학교폭력 조치 1~9호는 결격이에요.')
            details += (' 국어·수학·영어·탐구 각 25%예요. 한국사는 응시 필수, 최저는 없어요. '
                        '표준점수 최종 산식은 확정 요강에서 확인하고 지금은 영어 배점만 보여드려요.')
            extra = dict(mode='component', fields=[field('english', '영어 등급')], precision=2,
                         english=([250, 240, 223, 193, 150, 100, 58, 28, 0] if general else
                                  [200, 192, 178, 154, 120, 80, 46, 22, 0]))
        yield plan(school, prefix+'sat-'+key, '정시', '수능('+label+'전형)', '나군 '+scope,
                   [3, 7, 8] if bn else [2, 6, 7, 8], intro+' '+details, checks,
                   places=seats if general else None, **extra)


def dgist():
    # The university FAQ is useful for concurrent applications. It is not the
    # quantitative source. Keep both revisions and always label the plan draft.
    faq = {r['track']: r for r in json.loads((DATA / 'd3special.json').read_text())
           if r['university'] == DG}
    regular = '반도체공학과 정원외'
    base = '경남교육청의 시행계획안 분석 기준이에요. 최종 요강에서 인원·조건을 확인하세요. '
    restriction = ' 학교폭력 4~9호가 학생부에 기재된 경우 지원할 수 없어요.'
    for key, track, seats, scope in [
        ('general', '일반전형', 100, '기초학부'),
        ('general-chip', '일반전형', 15, regular),
        ('recommend', '학교장추천전형', 65, '기초학부'),
        ('recommend-chip', '학교장추천전형', 12, regular),
        ('equity', '고른기회전형', 20, '기초학부'),
        ('talent', '과학인재전형', 10, '기초학부'),
        ('sat', '수능우수자전형', 5, '기초학부'),
        ('sat-chip', '반도체공학전형', 3, regular),
    ]:
        exam = key.startswith('sat')
        before = faq['수능우수자전형' if exam else track]
        attrs = dict(basis=[before['source']], places_approximate=seats)
        if scope != regular:
            attrs['supersedes'] = before['id']
        note = base + f'{seats}명 내외예요. '
        checks = {'single': '기초학부와 반도체공학과 중 한 과정에만 지원하나요?'}
        if exam:
            checks.update(sat='국어·수학·영어·한국사와 과학탐구 두 과목을 응시했나요?',
                          subjects_ok='수학은 미적분이나 기하를 선택했나요?')
            note += ('군별 횟수 제한 밖이며 다른 대학 수시 합격·등록 후에도 지원할 수 있어요. '
                     '과탐 Ⅱ는 대학 변환점수에 5%를 더해요. 공식 변환표가 없어 총점은 보류해요.')
            fields = [field('ko', '국어 표준점수', 0, 200), field('math', '수학 표준점수', 0, 200),
                      field('english', '영어 등급'), field('history', '한국사 등급'),
                      field('absences', '미인정 결석 일수', 0, 1096)]
            attrs.update(mode='d4special', formula='standard', fields=fields,
                         weights=[1, 1], english=[100, 98, 93, 88, 83, 78, 73, 68, 63],
                         history=[5, 5, 4.5, 4, 3.5, 3, 2.5, 2, 1.5])
        else:
            checks['one_track'] = 'DGIST 수시에서는 한 전형만 선택했나요?'
            note += '수시 6회에 포함되지 않고 수능 성적은 반영하지 않아요. '
            if key == 'talent':
                note += ('수학·과학 성과를 보여 주는 증빙은 이 전형만 받아요. 서류 정성평가로 약 5배수를 뽑고 '
                         '1단계와 면접을 절반씩 반영해요. 탐구 활동과 진로 계획을 살펴봐요.')
            else:
                note += '학업·탐구와 사회적 역량을 서류 정성평가 100%로 종합해요.'
        yield plan(DG, 'dg27-'+key, '정시' if exam else '수시', track, scope,
                   [2, 184 if exam else 181], note+restriction, checks, **attrs)


def daegu():
    def region(name):
        return dict(region=f'{name} 소재 초·중등교육법 제2조의 고교에서 입학부터 졸업(예정)까지 모든 과정을 이수했나요? 같은 지역 내 전학도 인정해요.')

    for key, label, multiple, checks in [
        ('teacher', '참스승전형', 5, dict(graduate=GRAD)),
        ('daegu', '대구지역인재 특별전형', 2, region('대구광역시')),
        ('gb', '경북지역인재 특별전형', 2, region('경상북도')),
        ('family', '다문화가족 특별전형', 2, dict(graduate=GRAD,
            category='한국 국적 친부모 한 명과 혼인 전 외국 국적이던 다른 친부모 사이에서 태어난 한국 국적 자녀인가요? 외국 국적 부모의 한국 국적 포기 이력이 있으면 제외해요.')),
        ('merit', '국가보훈대상자 특별전형', 2, dict(graduate=GRAD,
            category='계획서의 보훈 교육지원 대상 7개 유형 중 하나로 대학입학특별전형대상자증명서를 제출할 수 있나요? 참전유공자는 제외해요.')),
        ('rural', '농어촌학생 특별전형', 3, dict(
            rural='지정 농어촌·도서벽지 중고교 6년과 부모·본인 거주, 또는 초중고 12년과 본인 거주를 충족했나요?',
            continuity='재학과 거주가 연속적이고 주민등록과 일치하며 특목고 졸업(예정)자가 아닌가요?')),
        ('access', '장애인 등 대상자 특별전형', 2, dict(graduate=GRAD,
            category='장애인복지법 제32조 등록 장애인이거나 보훈법상 상이·장애등급이 있나요?')),
        ('overseas', '재외국민 특별전형', 2, dict(
            graduate='고교 졸업(예정) 또는 동등 학력인가요? 검정고시·홈스쿨링·사이버학습은 제외해요.',
            employed='부모 중 한 명이 국외에서 1,095일 이상 근무·사업·영업했나요?',
            education='그 기간에 해당 국가에서 고교 1개 학년 이상을 포함해 중고교 3개 학년 이상을 수료했나요?',
            residence='학기 개시일 기준 각 1년마다 부모는 3분의 2 이상, 학생은 4분의 3 이상 체류했나요?')),
    ]:
        kind = '기타' if key == 'overseas' else '학생부종합'
        yield plan(DN, 'dn28-'+key, '수시', f'{kind}({label})', '초등교육과', [3, 4, 5],
                   f'서류 정성평가로 {multiple}배수를 뽑고 1단계 70%와 면접 30%를 반영해요. 수능 최저는 없어요.', checks)
    for key, label in [('general', '일반전형'), ('support', '사회배려자 특별전형')]:
        checks = dict(graduate=GRAD, exam='2028학년도 국어·수학·영어·탐구(사회·과학)에 모두 응시했나요?')
        extra = {}
        if key == 'general':
            extra['supersedes'] = 'd3edu-d28-general'
        else:
            checks['category'] = SUPPORT
        yield plan(DN, 'dn28-sat-'+key, '정시', f'수능위주({label})', '나군 초등교육과', [7, 8],
                   '수능 80%와 면접 20%로 선발해요. 최저는 없고 면접 미응시·부적합은 불합격이에요. '
                   '국어·수학·영어·탐구는 30·30·15·25%예요. 표준점수 최종 산식은 요강 확인이 필요해요. '
                   '미인정 결석 하루당 1점 감점하며 미인정 지각·조퇴·결과 3회는 하루로 봐요. '
                   '학교폭력 1호는 150점, 2호는 200점 감점하고 3~9호는 부적격이에요.',
                   checks, mode='d4special', english=[150, 147, 142, 134, 124, 110, 90, 65, 0],
                   fields=[field('english', '영어 등급'),
                           field('attendance', '국내 고교 전 과정 이수(예정)자이며 미인정 출결 확인이 가능한가요?',
                                 options=['아직 모름', '예', '아니요']),
                           field('absences', '미인정 결석 일수', 0, 1096),
                           field('late', '미인정 지각·조퇴·결과 합계', 0, 4000)], **extra)


def build():
    rows = [*education(CJ), *education(BN), *dgist(), *daegu()]
    assert len(rows) == len({r['id'] for r in rows}) == 39
    assert len({r['supersedes'] for r in rows if 'supersedes' in r}) == 6
    return rows


if __name__ == '__main__':
    for meta in SOURCES.values():
        files = meta['file'] if isinstance(meta['file'], list) else [meta['file']]
        assert sha256(b''.join((PRIVATE / f).read_bytes() for f in files)).hexdigest() == meta['sha256']
    (DATA / 'd4special.json').write_text(json.dumps(build(), ensure_ascii=False, indent=2)+'\n')

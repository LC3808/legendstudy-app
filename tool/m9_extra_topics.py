"""Additional explicit intent terms for the fourth M9 overlay. No item-number rules."""

import re

from . import m9_held_topics as topics, m9_kice as kice
from .m9_held_topics import clean, selected


def basic(domain, unit, concepts, skill, **other):
    return dict(
        domain=domain, unit=unit, concepts=concepts, item_type=skill, skills=[skill], **other
    )


def korean(phrase, context, grammar_only=False):
    t = clean(phrase)
    domain, units, other = context
    if domain in ("문학", "독서") and units:
        label = topics.korean(phrase, context)
        if label:
            return label
        kind = selected(
            {
                "표현상 특징": "대화의특징|시점|서술자",
                "작품 비교": "작품간",
                "작품 이해": "시적상황|서사적기능|주제의식",
            }
            if domain == "문학"
            else {
                "독서 전략": "독서의방법|읽기방법|읽기전략",
                "사례 적용": "다른상황에적용",
                "추론적 이해": "생략된전제",
                "비교·통합": "관점의차이",
            },
            t,
        )
        if kind:
            field = "genres" if domain == "문학" else "fields"
            unit = "복합 갈래" if domain == "문학" and len(units) > 1 else "·".join(units)
            return basic(
                domain, unit, kind, kind[0], unit_is_concept=True, **{field: units}, **other
            )
        return
    if grammar_only:
        default = topics.grammar(t)
        if default:
            return default
    grammar = {
        "국어사": "차자 표기|한글의 창제|한글 창제",
        "음운론": "겹받침의 발음",
        "형태론": "합성 부사|단어의 구조|구성 요소에 따라 단어 분류",
        "통사론": "관형사절|문장의 성분과 짜임|구조에 따른 문장의 종류|겹문장|문장의 서술어|부사어",
        "문법 요소": "문법 요소|의문문|문법 표현",
        "의미론": "단어의 의미 관계",
        "담화": "담화 표현|호칭어와 지칭어",
    }
    for unit, terms in grammar.items():
        concepts = [v for v in terms.split("|") if clean(v) in t]
        if concepts:
            return basic("문법", unit, concepts, "문법 탐구", subunits=[unit])
    if grammar_only:
        return
    # Do not infer a domain from e.g. a generic request to understand details.
    for area, patterns in [
        (
            "작문",
            {
                "자료 활용": "글쓰기자료|글쓰기.*매체활용",
                "내용 수정": "작성한글수정|글의내용을고쳐|고쳐쓰기|초고.*수정",
                "계획 반영": "글쓰기계획|초고에반영",
                "표현 전략": "글쓰기방식",
                "내용 생성": "제목작성|조건.*글쓰기|조건.*글을쓴다|조건.*내용작성|조건.*내용을생성|초고쓰기|조언에따른글쓰기",
                "내용 점검": "글쓰기의적절성|건의하는글의내용을점검",
            },
        ),
        (
            "화법",
            {
                "청중 반응": "청중의?반응",
                "말하기 방식": "말하기방식|발화의?양상",
                "진행자의 역할": "사회자의역할|진행자의역할",
                "발화의 기능": "발화의?의도|발화의기능|대화의기능",
                "듣기 전략": "듣기전략",
                "회의 내용 파악": "회의내용",
                "자료 활용": "발표에서자료",
            },
        ),
        (
            "매체",
            {
                "매체 특성": "매체의?유형",
                "매체 활용": "매체의?활용방식",
                "매체 소통": "매체의소통양상",
            },
        ),
    ]:
        skills = selected(patterns, t)
        if skills:
            return basic(area, area, skills, skills[0])
    if "독서" in context[0] and re.search("읽기방법|읽기전략|글을읽는방법", t):
        return basic("독서", "독서", ["독서 전략"], "독서 전략")
    if domain in ("작문", "화법") and units:
        skills = selected(
            {"자료 활용": "자료활용|자료를활용", "표현 전략": "표현", "내용 이해": "세부내용"}, t
        )
        if skills:
            return basic(domain, units[0], skills, skills[0])


def math(phrase, choice=None, kice_exam=False):
    t = clean(phrase)
    if kice_exam:
        for pattern, unit, term in [
            ("조건을만족시키는함수.의개수", "경우의 수", "함수의 개수"),
            ("평균값의정리", "미분", "평균값 정리"),
            ("극대,극소", "미분", "극대와 극소"),
            ("최댓값과최솟값", "미분", "함수의 최대와 최소"),
            ("함수가.*연속일조건", "함수의 극한과 연속", "함수의 연속"),
            ("수직선위.*속도.*위치의변화량", "적분", "속도와 위치의 변화량"),
            ("곡선과.축으로둘러싸인부분의넓이", "적분", "넓이의 계산"),
            ("합의기호|시그마의정의", "수열", "Σ의 성질" if "성질" in t else "Σ의 정의"),
            ("등비수열.*극한|무한히반복.*극한", "수열의 극한", "수열의 극한"),
            ("좌표평면.*속력", "미분법", "속도와 가속도"),
            ("미분법을이용", "미분", "미분법"),
        ]:
            if not re.search(pattern, t):
                continue
            courses = [c for c, v in kice.COURSES.items() if unit in v]
            if (
                choice
                and choice not in courses
                or not choice
                and not {"수학Ⅰ", "수학Ⅱ"}.intersection(courses)
            ):
                continue
            kind = (
                "계산"
                if re.search("값을구|개수를구|합을구|계산", t)
                else "개념 이해"
                if "이해" in t
                else "적용"
            )
            return basic(
                "수학",
                unit,
                [term],
                kind,
                units=[unit],
                subunits=[unit],
                courses=courses,
                primary_concepts=[term],
                secondary_concepts=[],
            )
        return
    for unit, term in [
        ("삼각함수", "부채꼴의 넓이"),
        ("삼각함수", "부채꼴의 중심각"),
        ("삼각함수", "부채꼴의 반지름"),
        ("방정식과 부등식", "여러 가지 방정식"),
        ("방정식과 부등식", "켤레복소수"),
        ("도형의 방정식", "삼각형의 무게중심"),
        ("도형의 방정식", "도형의 방정식"),
        ("확률", "배반사건"),
    ]:
        if clean(term) in t:
            units, terms = [unit], [term]
            break
    else:
        units, terms = topics.math_axes(t.replace("미지수", ""))
    if not terms:
        return
    kind = selected(
        {
            "문제 해결": "문제를해결|문제해결",
            "추론": "추론",
            "계산": "구한|계산",
            "개념 이해": "이해",
        },
        t,
    )
    if not kind:
        return
    return basic(
        "수학",
        units[0],
        terms,
        kind[0],
        units=units,
        subunits=topics.math_subunits(terms) or units,
        primary_concepts=terms[:1],
        secondary_concepts=terms[1:],
    )


def inquiry(subject, phrase):
    # Join only broken action endings, then reuse the approved heading grammar.
    phrase = re.sub(r"\s+", " ", phrase.strip().replace("–", "-").replace("\uf000", ""))
    phrase = re.sub(r"\[EU\]", "(EU)", phrase)
    phrase = re.sub(r"\s*에 대한 (?=탐구|결론|자료 분석|문제 인식)", " ", phrase)
    phrase = re.sub(r"([가-힣])\s+([가-힣])(?=\s*(?:하\s*기|한\s*다\.))", r"\1\2", phrase)
    phrase = re.sub(r"한\s+다\.", "한다.", phrase)
    phrase = phrase.split("한다.")[0] + "한다." if "한다." in phrase else phrase
    phrase = re.sub(r"(?<=[가-힣]) ([을를])(?= )", r"\1", phrase)
    if subject == "한국사":
        t = clean(phrase)
        named = {
            "고려": "삼국유사|신진 사대부",
            "조선": "인조 재위|홍경래의 난|삼정이정청|북학론",
            "개항기": "13도 창의군|을미의병|조선책략|대한매일신보|을사늑약",
            "일제강점기": "천도교 소년회|무단 통치|민족 말살 통치|북간도 지역의 독립군 활동",
            "현대": "유신 체제|박정희 정부",
        }
        for period, terms in named.items():
            concepts = [term for term in terms.split("|") if clean(term) in t]
            if concepts and topics.ACTION.search(phrase):
                themes = selected(
                    {
                        **topics.THEMES,
                        "문화": topics.THEMES["문화"] + "|삼국유사|조선책략|북학론|대한매일신보",
                        "독립운동": topics.THEMES["독립운동"] + "|의병|창의군|독립군",
                        "정치": topics.THEMES["정치"] + "|유신체제|재위",
                        "사회": topics.THEMES["사회"] + "|홍경래의난|삼정이정청",
                    },
                    t,
                )
                return basic(
                    subject,
                    period,
                    concepts,
                    "개념 이해" if "이해" in t else "파악",
                    periods=[period],
                    themes=themes,
                    unit_is_concept=True,
                )
    label = topics.classify(subject, phrase)
    # “노자” in “스피노자” is not a second philosopher.
    if subject == "윤리와사상" and "스피노자" in phrase and label:
        label.update(unit="서양 사상", subunits=["서양 사상"])

    if not label or not label.get("subunits") and not label.get("periods"):
        return
    if any(
        re.search(r"\s[가-힣]\s|[을를]$|[에의] 대한$|에서$|시기에 있었던 사실", s)
        for s in label["concepts"]
    ):
        return
    return label


def passage(group, pp, text):
    current = topics.passage(group, pp, text)
    if current[1] or current[0] not in ("", "독서", "화법", "작문"):
        return current
    lo, hi, page = group
    src = "\n".join(pp[page - 1 :])
    start = next(
        (m for m in topics.base.RANGE.finditer(src) if (int(m[1]), int(m[2])) == (lo, hi)), None
    )
    if not start:
        return current
    body = topics.base.RANGE.split(src[start.end() :], 1)[0]
    body = clean(re.split(r"(?<!\d)" + str(lo) + r"\.\s", body, maxsplit=1)[0])
    prompt = body[:55].split("물음에답하시오")[0]
    if prompt.startswith("다음은"):
        if "작문상황" in prompt and "초고" in prompt:
            return "작문", ["작문"], {}
        speech = selected({k: k for k in ("발표", "회의", "협상", "토의", "토론", "대화")}, prompt)
        if len(speech) == 1:
            return "화법", speech, {}
    if not body.startswith("다음글을읽고물음에답하시오"):
        return current
    # Require repeated, distinct subject terms in the shared passage alone.
    fields = {d: dict(terms) for d, terms in topics.SUBFIELDS.items()}
    fields["사회"]["법"] += "|공동소유|공유물|불법행위|행정행위|행정청"
    fields["과학"]["물리학"] += "|열에너지|열전도|열기관|열평형"
    fields["과학"]["지구과학"] += "|강수량|건조기후|응결"
    fields["인문"]["윤리"] += "|생명중심윤리|도덕적|도덕성"
    fields["기술"]["공학"] += "|가상환경|촉각정보|가상현실"
    candidates = []
    for domain, entries in fields.items():
        for detail, pattern in entries.items():
            hits = re.findall(pattern, body)
            if len(hits) >= 4 and len(set(hits)) >= 2:
                candidates.append((domain, detail))
    if len(candidates) == 1:
        domain, detail = candidates[0]
        return "독서", [domain], {"subfields": [detail]}
    return current

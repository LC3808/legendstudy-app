"""Compile scoped, undirected evidence into disjoint tiers. No answers, scores or users."""

from collections import defaultdict
from itertools import combinations, product
from integrated import annotate

# Narrow families only. Even an exact family match requires the same subject,
# course context, curriculum and unit. Labels absent in the evidence never expand.
FAMILIES = {
    "수학": [
        ("로그", "로그의 성질", "로그의 계산"),
        ("거듭제곱근", "지수", "지수법칙"),
        ("로그함수", "로그함수의 그래프"),
        ("지수함수", "지수함수의 그래프"),
        ("삼각함수", "삼각함수의 그래프"),
        ("사인법칙", "코사인법칙"),
        ("등차수열", "등차수열의 합"),
        ("등비수열", "등비수열의 합"),
        ("함수의 극한", "함수의 연속"),
        ("미분계수", "도함수", "미분계수의 정의"),
        ("정적분", "정적분의 활용", "정적분과 넓이"),
        ("조건부확률", "사건의 독립과 종속"),
        ("정규분포", "표준정규분포"),
        ("순열", "조합"),
        ("이차함수", "이차함수의 최대, 최소", "이차함수의 그래프와 직선의 위치 관계"),
        ("이차방정식의 판별식", "이차방정식의 근", "이차방정식의 근과 계수의 관계"),
        ("다항식의 나눗셈", "나머지정리", "인수정리"),
        ("대칭이동", "평행이동"),
        ("이차부등식", "연립이차부등식"),
        ("복소수", "복소수의 뜻과 연산", "복소수의 연산"),
    ],
    "국어": [
        ("피동 표현", "사동 표현"),
        ("조사", "어미"),
        ("문장 성분", "문장의 짜임"),
        ("맞춤법", "띄어쓰기"),
    ],
    "물리학Ⅰ": [
        ("운동량", "충격량", "운동량과 충격량의 관계"),
        ("뉴턴의 운동 법칙", "작용 반작용 법칙"),
    ],
    "통합과학": [
        ("중력", "자유 낙하 운동"),
        ("스펙트럼", "우주의 진화"),
        ("이온 결합", "공유 결합"),
    ],
    "통합사회": [
        ("기후와 인간 생활", "지형과 인간 생활"),
        ("자연재해", "자연재해의 특성과 안전권"),
    ],
    "한국사": [
        ("3·1 운동", "3·1 운동의 영향"),
        ("독립 협회", "독립 협회의 활동"),
        ("병자호란", "병자호란의 영향"),
    ],
}
LITERARY_SKILLS = [
    ("작품 이해", "내용 이해", "외적 준거 적용", "인물 분석"),
    ("표현상 특징", "화자와 서술자", "소재와 상징"),
    ("작품 비교", "작품 이해", "표현상 특징"),
    ("인물 분석", "화자와 서술자", "인물 심리", "사건과 갈등"),
]
READING = ("문학", "독서", "독서 이론")


def purpose(q, t):
    if t == "A":
        return "같은 유형 더 풀기"
    if q["subject"] == "국어" and q["domain"] in READING:
        if q["domain"] == "문학":
            return "같은 갈래 다른 관점" if t == "B" else "다른 갈래 같은 평가 요소"
        return "같은 분야 다른 유형" if t == "B" else "다른 분야 같은 유형"
    if q["subject"] == "영어":
        return "같은 독해 능력 연습" if t == "B" else "같은 분야 다른 독해 연습"
    return "같은 개념 더 연습하기" if t == "B" else "관련 단원 연습하기"


def tokens(q):
    if q.get("requires_audio") or q.get("playable") is False:
        return
    kind = q["item_type"]
    subject = q["subject"]
    domain = q["domain"]
    if subject == "영어" and ("듣기" in domain or q["number"] <= 17):
        return
    # Unspecified composition alone does not tell us the field or genre.
    if subject == "국어" and domain in READING:
        labels = q.get("genres" if domain == "문학" else "fields", [])
        if not labels or set(labels) & {"복합 갈래", "복합 분야"}:
            return
    if domain == "문법" and not q.get("grammar_periods"):
        return
    for token in q["affinity"]:
        if (
            subject == "수학"
            and token.split(" · ")[-1] == q["unit"]
            and q["source_revision"] in ("m9-20261223.3", "m9-20261223.4")
        ):
            continue
        yield "A", (kind,), token
    axes = q["axes"]
    if subject == "국어" and domain in READING:
        for label in axes.get("갈래" if domain == "문학" else "분야", []):
            yield "B", (domain,), label
        if axes.get("갈래" if domain == "문학" else "분야"):
            for skill in axes.get("평가 요소", [kind]):
                yield "C", (domain, kind), skill
        return
    if subject == "영어":
        if "어법" in kind:
            return
        for skill in axes.get("평가 요소", []):
            yield "B", (domain,), skill
        for field in axes.get("분야", []):
            yield "C", (domain,), field
        return
    for unit, term, family in annotate(q):
        yield "B", ("통합", unit), term
        yield "C", ("통합", unit), family
    scopes = [(domain, *axes.get("국어사", []))]
    if subject == "한국사":
        scopes = list(product(axes.get("시대", []), axes.get("주제", [])))
    if domain == "문법" and not axes.get("국어사"):
        return
    for scope in scopes:
        for concept in set(q["concepts"]) | set(axes.get("개념", [])):
            if subject == "수학" and concept == q["unit"]:
                continue
            if concept not in (kind, subject, domain, "현대 국어", "중세 국어"):
                yield "B", scope, concept
                for family in FAMILIES.get(subject, []):
                    if concept in family:
                        yield "C", (*scope, q["unit"]), family


def reason(a, b, t, token):
    same = a["item_type"] == b["item_type"]
    if t == "A":
        if a["subject"] == "영어" and "어법" in a["item_type"]:
            common = set(a.get("grammar_concepts", [])) & set(b.get("grammar_concepts", []))
            if not common and any(
                q["source_revision"] in ("m9-20261223.3", "m9-20261223.4") for q in (a, b)
            ):
                return
            return "어법 판단 · " + (min(common) if common else "같은 문제 유형")
        return a["item_type"] + " · " + token
    if t == "B":
        if same:
            return
        if a["domain"] == "문학" and not any(
            a["item_type"] in family and b["item_type"] in family for family in LITERARY_SKILLS
        ):
            return
        return token + " · " + a["item_type"] + " → " + b["item_type"]
    if isinstance(token, tuple):
        left, right = [
            set(token) & (set(q["concepts"]) | set(q["axes"].get("개념", []))) for q in (a, b)
        ]
        if left and right and not left & right:
            unit = next((u for u, _, family in annotate(a) if family == token), a["unit"])
            return unit + " · " + min(left) + " → " + min(right)
        return
    if a["subject"] == "영어":
        if same or set(a.get("skills", [])) & set(b.get("skills", [])):
            return
        return token + " 지문 · " + a["item_type"] + " → " + b["item_type"]
    key = "genres" if a["domain"] == "문학" else "fields"
    if set(a[key]) & set(b[key]):
        return
    return token + " · " + a[key][0] + " → " + b[key][0]


def edges(items, changed=None, existing=()):
    groups = defaultdict(set)
    for i, q in enumerate(items):
        for tier, context, token in tokens(q):
            groups[tier, q["subject"], q["curriculum"], context, token].add(i)
    used = set(existing)
    for (tier, subject, _, _, token), members in sorted(groups.items(), key=lambda x: str(x[0])):
        if changed is None:
            pairs = combinations(sorted(members), 2)
        else:
            delta = sorted(members & changed)
            if not delta:
                continue
            pairs = sorted({tuple(sorted((a, b))) for a in delta for b in members if a != b})
        for i, j in pairs:
            if (i, j) in used:
                continue
            a, b = items[i], items[j]
            if a["exam_id"] == b["exam_id"]:
                continue
            if subject == "수학" and tier == "B" and a["unit"] != b["unit"]:
                continue
            if (
                subject == "수학"
                and a.get("courses")
                and b.get("courses")
                and not set(a["courses"]) & set(b["courses"])
            ):
                continue
            ab = reason(a, b, tier, token)
            if ab:
                ba = reason(b, a, tier, token)
                assert ba
                used.add((i, j))
                yield i, j, tier, ab, ba

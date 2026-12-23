"""Private, offline. python3 -m tool.m9_special sha256_to_path.json > data/m9/special.json"""

import re
import json
import hashlib
import sys
from pathlib import Path
from collections import Counter, defaultdict
from .m9_kice import (
    CANDIDATES,
    rows,
    digest,
    key_rows,
    anchors,
    table,
    require,
    compact,
)
from .m9_expand import answer_set

VOCATIONAL = {
    "성공적인 직업 생활": "직업윤리 직업의식 근로계약 근로기준법 산업재해 직업기초능력 직업관 창업계획 기업가정신 직업가치관 직업흥미 직업정보 근로조건 노동조합",
    "공업 일반": "국제협약 신소재 산업재산권 산업단지 품질관리 생산관리 산업안전 한국표준산업분류 직업의식 생산방식 안전표지 산업재해 재고관리 지식재산권 공업입지",
    "농업 기초 기술": "토양 비료 농업기계 종자 번식 접목 병해충 농약 사료 재배 가축 작물 농업시설 농산물가공",
    "인간 발달": "태내기 신생아기 영아기 유아기 아동기 청소년기 성년기 중년기 노년기 애착 피아제 에릭슨 콜버그 프로이트",
    "상업 경제": "주식회사 무역계약 환율 마케팅 유통경로 전자상거래 주식거래 무역결제 기업형태 보험계약 매매계약 신용장 운송수단",
    "수산·해운 산업 기초": "해류 해양오염 해양환경 양식 어구 어법 선박안전 해상운송 해상보험 항해 어업자원 수산물가공",
}
LANGUAGE = {
    "표기와 발음": "가타카나 히라가나 한자읽기 발음 철자 표기 성조 강세 장음 음의길이",
    "어휘": "형용사 명사 동사 부사 반의어 유의어 동의어 어휘 낱말",
    "문법": "관사 전치사 접속사 대명사 어순 시제 동사활용 문법 어법",
    "의사소통": "인사 소개 감사 사과 부탁 요청 제안 권유 거절 허락 약속 안부 날씨 길묻기 위치 시간묻기 가격묻기 축하 전화",
    "문화": "문화 명절 축제 음식문화 전통문화",
}
HAN = {
    "한자": "한자의모양 한자의뜻 한자의음 총획 부수 한자의구성 한자의짜임",
    "한자 어휘": "단어의의미 단어의짜임 성어 학습용어 단어의음",
    "한문 독해": "문장의구조 문장의유형 문장의풀이 한시 운자 중심내용 글의내용",
}
SPACED = "한자 읽기|음의 길이|길 묻기|시간 묻기|가격 묻기|동사 활용|한자의 모양|한자의 뜻|한자의 음|한자의 구성|한자의 짜임|단어의 의미|단어의 짜임|학습 용어|단어의 음|문장의 구조|문장의 유형|문장의 풀이|중심 내용|글의 내용|직업 윤리|직업 의식|근로 계약|산업 재해|직업 기초 능력|창업 계획|기업가 정신|직업 가치관|직업 흥미|직업 정보|근로 조건|노동 조합|국제 협약|산업 재산권|산업 단지|품질 관리|생산 관리|산업 안전|생산 방식|안전 표지|재고 관리|지식 재산권|공업 입지|농업 기계|농업 시설|농산물 가공|무역 계약|유통 경로|주식 거래|무역 결제|기업 형태|보험 계약|매매 계약|운송 수단|해양 오염|해양 환경|선박 안전|해상 운송|해상 보험|어업 자원|수산물 가공".split(
    "|"
)
DISPLAY = {compact(s): s for s in SPACED}


def label(subject, phrase):
    text = compact(phrase)
    if subject in VOCATIONAL:
        rules = {subject: VOCATIONAL[subject]}
    elif subject == "한문Ⅰ":
        rules = HAN
    else:
        rules = LANGUAGE
    found = [
        (unit, c) for unit, terms in rules.items() for c in terms.split() if c in text
    ]
    found = [(u, c) for u, c in found if not any(c != t and c in t for _, t in found)]
    if len(found) != 1:
        return
    unit, concept = found[0]
    if concept in (
        "제안",
        "감사",
        "소개",
        "시간묻기",
        "인사",
        "전화",
        "사과",
        "약속",
        "위치",
        "안부",
        "허락",
        "축하",
        "요청",
        "권유",
        "거절",
        "부탁",
        "날씨",
    ) and not re.search("표현|대화|의사소통", text):
        return
    skill = next(
        (
            s
            for s in (
                "분석",
                "활용",
                "적용",
                "비교",
                "파악",
                "완성",
                "이해",
                "판단",
                "알기",
            )
            if s in text
        ),
        None,
    )
    if not skill:
        return
    kind = {
        "완성": "내용 완성",
        "알기": "개념 이해",
        "이해": "개념 이해",
        "파악": "내용 파악",
    }.get(skill, skill)
    return dict(
        unit=unit,
        domain="직업탐구" if subject in VOCATIONAL else subject,
        concepts=[DISPLAY.get(concept, concept)],
        item_type=kind,
        skills=[kind],
    )


def extract(k, qs, p, s, files):
    paper, solution = [Path(files[r["sha256"]]) for r in (p, s)]
    require(
        all(digest(f) == r["sha256"] for f, r in zip((paper, solution), (p, s))),
        "file drift",
    )
    intent = k["subject"] in VOCATIONAL or p["exam_type"] == "national_mock"
    sp, sn, _ = anchors(solution, intent)
    text = "\n".join(sp)
    if not (table(text, qs) or len(answer_set(text, qs)) == len(qs)):
        return
    pp, pn, groups = anchors(paper, False)
    grade, year = int(k["grade"]), int(k["year"])
    for q in qs:
        n = q["question_number"]
        if len(pn.get(n, [])) != 1:
            continue
        page, box, _ = pn[n][0]
        if intent:
            if len(sn.get(n, [])) != 1:
                continue
            sol, sbox, phrase = sn[n][0]
        else:
            headings = [
                (i, m[1])
                for i, t in enumerate(sp, 1)
                for m in re.finditer(
                    rf"(?m)^[ \t]*0?{n}\.[ \t]*([가-힣][^\n①②③④⑤]{{1,55}})$", t
                )
            ]
            if len(headings) != 1:
                continue
            sol, phrase = headings[0]
            sbox = None
            if not re.search(r"이해|활용|파악|완성|비교", phrase):
                continue
        item = label(k["subject"], phrase)
        if not item:
            continue
        item.update(
            question_id=q["question_id"],
            exam_id=p["post"],
            exam_subject_id=k["exam_subject_id"],
            answer_key_version_id=k["id"],
            number=n,
            subject=k["subject"],
            curriculum="2022" if year - grade >= 2024 else "2015",
            source=s["source_url"],
            method="official_intent_v4" if intent else "kice_explanation_heading_v2",
            verified=True,
            points=float(q["points"]),
            paper_id=p["id"],
            solution_id=s["id"],
            variant=k["paper_variant"],
            solution_page=sol,
            solution_sha256=s["sha256"],
            paper_sha256=p["sha256"],
            paper_page=page,
            year=year,
            grade=grade,
            month=int(p["exam_month"]),
            exam_type=p["exam_type"],
            answer_type=q["answer_type"],
            intent_sha256=hashlib.sha256(phrase.encode()).hexdigest(),
        )
        if box:
            item["paper_box"] = box
        if sbox:
            item["solution_box"] = sbox
        shared = [g for g in groups if g[0] <= n <= g[1] and g[2] <= page]
        if len(shared) == 1:
            lo, hi, start = shared[0]
            item.update(passage_group=f"{p['id']}/{lo}-{hi}", passage_page=start)
        yield item


def build(files):
    keys, questions = key_rows()
    sources = defaultdict(list)
    for r in rows(CANDIDATES / "pdf_rolling_20261223/verified.csv"):
        if r["sha256"] in files:
            sources[r["post"]].append(r)
    for key, k in keys.items():
        if k["subject"] not in VOCATIONAL and not k["subject"].endswith(("어Ⅰ", "문Ⅰ")):
            continue
        pair = [
            r
            for r in sources[k["content_item_id"]]
            if r["title"].startswith(k["subject"] + " ")
        ]
        if len(pair) != 2:
            continue
        p, s = sorted(pair, key=lambda r: r["resource_type"], reverse=True)
        require(
            p["resource_type"] == "question"
            and s["resource_type"] == "answer_explanation",
            "pair",
        )
        yield from extract(k, questions[key], p, s, files)


if __name__ == "__main__":
    items = list(build(json.loads(Path(sys.argv[1]).read_text())))
    print(Counter(t["subject"] for t in items), file=sys.stderr)
    print('{"revision":"m9-20261223.4","items":[')
    print(
        ",\n".join(
            json.dumps(t, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
            for t in items
        )
    )
    print("]}")

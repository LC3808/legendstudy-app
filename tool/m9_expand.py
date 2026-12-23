"""M9 offline extraction for the existing approved PDF registry. No network or DB.

python3 -B tool/m9_expand.py /path/to/materials [/other/private/path] >data/m9/expanded.json
Requires pypdfium2. Only references, topic labels and normalized anchors leave the parser.
"""

import argparse
from collections import Counter, defaultdict
import hashlib
import json
from multiprocessing import Pool
from pathlib import Path
import re
import sys

if __package__:
    from .m9_pilot import CANDIDATES, DATA, INTENT, digest, inventory, read, require, rows
else:
    from m9_pilot import CANDIDATES, DATA, INTENT, digest, inventory, read, require, rows

REV = "m9-20261223.2"
RANGE = re.compile(r"\[\s*(\d{1,2})\s*[~～∼]\s*(\d{1,2})\s*\]")
NUMBER = re.compile(r"(?<![\d.,])(\d{1,2})\.(?!\d)")
CHOICES = "①②③④⑤"
# HWP equation font. Check every resulting number against the approved key.
TABLE = re.compile(r"(?<!\d)(\d{1,2})\s*([①②③④⑤]|(?<=\s)[\d\ue034-\ue03d]{1,3}(?!\d))")
DIGITS = str.maketrans("".join(chr(0xE034 + i) for i in range(10)), "1234567890")


def key_rows(first_year=2024):
    """Read the audited key sources without changing them or copying answers into the overlay."""
    cat = inventory()[0]
    keys, questions = {}, defaultdict(list)
    for path in [
        DATA / "mock_expansion/task03b/load_data.json",
        *sorted(CANDIDATES.glob("app90_answers*/payload.json")),
    ]:
        raw = read(path)
        for k in raw.get("keys", raw.get("answer_key_versions")):
            c = cat.get(k["id"])
            if not c or int(c["year"]) < max(first_year, 2015):
                continue
            require(
                k["verification_status"] == "READY"
                and c["variant"] == k["paper_variant"]
                and int(c["answers"]) == k["question_count"],
                "unexpected key",
            )
            row = dict(k, **{f: c[f] for f in ("subject", "year", "grade", "exam")})
            require(keys.setdefault(k["id"], row) == row, "conflicting keys")
        for q in raw.get("questions", raw.get("exam_questions")):
            if q["answer_key_version_id"] in keys:
                qs = questions[q["answer_key_version_id"]]
                if q not in qs:
                    qs.append(q)
    for key, k in keys.items():
        qs = questions[key]
        qs.sort(key=lambda q: q["question_number"])
        require(
            [q["question_number"] for q in qs] == list(range(1, 1 + k["question_count"]))
            and len(set(q["question_id"] for q in qs)) == k["question_count"]
            and all(float(q["points"]) > 0 for q in qs)
            and abs(sum(float(q["points"]) for q in qs) - k["max_score"]) < 0.001,
            "question drift",
        )
    return keys, questions


def match_resource(k, r):
    if (k["content_item_id"], k["year"], k["grade"]) != (r["post"], r["year"], r["grade_level"]):
        return False
    title = re.sub(r"[ ._·]", "", r["title"]).replace("Ⅱ", "2").replace("Ⅰ", "1")
    s = re.sub("[ ·]", "", k["subject"]).replace("Ⅱ", "2").replace("Ⅰ", "1")
    if s in ["통합사회", "통합과학"]:
        return (k["grade"] == "1" and s[2:] in title) or s in title
    if s in ("물리학1", "화학1", "생명과학1", "지구과학1") and k["grade"] == "2":
        return s[:-1] in title and s[:-1] + "2" not in title
    if s not in title or ("중국어" in title and s == "국어"):
        return False
    if k["grade"] == "3" and s in ("국어", "수학"):
        names = {
            "언어와 매체": "언매",
            "화법과 작문": "화작",
            "확률과 통계": "확통",
            "미적분": "미적",
            "기하": "기하",
        }
        return names.get(k["paper_variant"].split(" · ")[0], "NONE") in title
    return True


def pair_rows(keys, local):
    src = defaultdict(list)
    for r in rows(CANDIDATES / "pdf_rolling_20261223/verified.csv"):
        if r["exam_type"] == "national_mock" and r["sha256"] in local:
            src[r["post"]].append(r)
    for key, k in sorted(keys.items(), key=lambda x: x[1]["exam"], reverse=True):
        rr = src[k["content_item_id"]]
        if not rr or (k["grade"] == "1" and rr[0]["exam_month"] == "3"):
            continue  # middle-school scope requires separate evidence
        pair = defaultdict(list)
        for r in rr:
            if match_resource(k, r):
                pair[r["resource_type"]].append(r)
        if len(pair["question"]) != 1 or len(pair["answer_explanation"]) != 1:
            continue
        p, s = pair["question"][0], pair["answer_explanation"][0]
        require(p["source_url"] == s["source_url"] and p["exam_month"] == s["exam_month"], "mixed papers")
        yield key, p, s


def anchors(path, solution):
    """An anchor is a printed number, never the extent of the problem. Keep the full document."""
    import pypdfium2 as pdf

    pages, nums, groups = [], defaultdict(list), []
    pattern = INTENT if solution else NUMBER
    with pdf.PdfDocument(path) as doc:
        for page_no, page in enumerate(doc, 1):
            t = page.get_textpage()
            text = t.get_text_range()

            def rect(start, end):
                # libpdfium indexes UTF-16 code units. Validate before locating the printed number.
                index = pdf.raw.FPDFText_GetCharIndexFromTextIndex(
                    t, len(text[:start].encode("utf-16le")) // 2
                )
                if (
                    index < 0
                    or t.get_text_range(index, end - start) != text[start:end]
                    or page.get_rotation() != 0
                ):
                    return None
                w, h = page.get_size()
                x, y, u, v = t.get_charbox(index)
                a, b, c, e = t.get_charbox(index + end - start - 1)
                box = [min(x, a) / w, 1 - max(v, e) / h, max(u, c) / w, 1 - min(y, b) / h]
                if 0 <= box[0] < box[2] <= 1 and 0 <= box[1] < box[3] <= 1:
                    return [round(v, 5) for v in box]

            for m in pattern.finditer(text):
                n = int(m[1])
                if not solution and (
                    n == 0 or n > 45 or (m.start() and not text[m.start() - 1].isspace())
                ):
                    continue
                nums[n].append((page_no, rect(*m.span(1)), m[2] if solution else ""))
            for m in RANGE.finditer(text):
                if int(m[1]) < int(m[2]) <= 45:
                    groups.append([int(m[1]), int(m[2]), page_no])
            pages.append(text.replace("\r", ""))
            t.close()
            page.close()
    return pages, dict(nums), groups


def answer_set(text, qs):
    # Only accept a contiguous key table starting at 1. Elective booklets may split it.
    seen = {}
    for start in re.finditer(r"(?<!\d)1\s*[①②③④⑤]", text):
        answers = {}
        pos = start.start()
        for q in qs:
            m = TABLE.match(text, pos)
            if not m or int(m[1]) != q["question_number"]:
                break
            token = m[2]
            if (token in CHOICES) != (q["answer_type"] == "multiple_choice"):
                break
            val = CHOICES.index(token) + 1 if token in CHOICES else int(token.translate(DIGITS))
            if q["accepted_answers"] != [val] or q["all_credit"]:
                break
            answers[q["question_number"]] = val
            pos = m.end()
            while pos < len(text) and text[pos].isspace():
                pos += 1
        if len(answers) == len(qs):
            seen.update(answers)
    return set(seen)


# Service topics. These do not assert official textbook chapter IDs.
MATH = {
    "다항식": "다항식 항등식 나머지정리 인수정리 인수분해",
    "방정식과 부등식": "복소수 이차방정식 삼차방정식 사차방정식 연립방정식 이차함수 이차부등식 연립이차부등식 연립일차부등식",
    "집합과 명제": "집합 명제 절대부등식",
    "도형의 방정식": "원의방정식 직선의방정식 도형의이동 평행이동 대칭이동 내분점 외분점 두점사이의거리",
    "함수와 그래프": "역함수 합성함수 유리함수 무리함수",
    "행렬": "행렬",
    "지수함수와 로그함수": "지수함수 로그함수 지수 로그 거듭제곱근 지수법칙",
    "삼각함수": "삼각함수 사인법칙 코사인법칙 일반각 호도법",
    "수열": "등차수열 등비수열 수열 수학적귀납법",
    "함수의 극한과 연속": "함수의극한 함수의연속",
    "미분": "미분계수 미분가능 도함수 미분법 접선의방정식 극대와극소",
    "적분": "부정적분 정적분 넓이의계산",
    "경우의 수": "순열 조합 경우의수 합의법칙 곱의법칙",
    "확률": "확률 조건부확률 사건의독립",
    "통계": "표본평균 정규분포 확률분포 이항분포 통계적추정",
}
KOREAN = {
    "내용 이해": "세부내용 세부정보 구체적내용 중심내용 핵심내용 내용일치 내용파악 내용이해",
    "추론적 이해": "추론 추리",
    "어휘 이해": "어휘 문맥상",
    "외적 준거 적용": "외적준거",
    "보기 적용": "<보기>를활용 <보기>를적용",
    "사례 적용": "사례 구체적상황",
    "구조적 이해": "전개방식 글의구조 문단의관계",
    "표현상 특징": "표현상 표현방식 표현의특징",
    "화자와 서술자": "화자의 서술자 서술상 서술방식",
    "인물 분석": "인물의 인물간",
    "작품 비교": "작품비교 공통점 차이점",
    "소재와 상징": "소재 상징",
    "작품 이해": "작품의내용 구절의의미 시어의",
    "자료 해석": "자료해석 자료의해석",
    "개념 이해": "개념",
}
ENGLISH = {
    "글의 중심 내용": (
        "중심 내용 파악",
        {
            "목적 파악": "글의목적",
            "주장 파악": "필자의주장",
            "요지 파악": "요지",
            "주제 파악": "주제",
            "제목 파악": "제목",
        },
    ),
    "글의 세부 정보": ("세부 정보 파악", {"세부 내용": "세부내용|내용일치|내용불일치"}),
    "자료 이해": ("자료 해석", {"도표 해석": "도표"}),
    "추론": ("논리적 추론", {"빈칸 추론": "빈칸", "함축 의미": "함축", "심경 변화": "심경"}),
    "글의 구조": (
        "글의 응집성 파악",
        {
            "글의 순서": "글의순서|글의적절한순서",
            "문장 삽입": "문장의위치|문장삽입|문장이들어갈",
            "무관한 문장": "글의흐름|무관한문장",
        },
    ),
    "어휘": ("어휘 이해", {"문맥상 어휘": "어휘"}),
    "어법": ("어법 이해", {"어법 판단": "어법"}),
    "요약": ("핵심 내용 통합", {"요약문 완성": "요약"}),
    "장문 독해": ("문맥 이해", {"지칭 대상": "지칭"}),
}
PERIODS = {
    "선사 시대": "신석기 구석기 청동기",
    "고조선": "고조선",
    "삼국 시대": "고구려 백제 가야",
    "남북국 시대": "발해 통일신라 신문왕",
    "고려": "고려 공민왕 무신정권 대몽 삼별초",
    "조선": "대동법 임진왜란 훈민정음 세종대왕 병자호란 조선시대 조선후기 조선전기 조선초기",
    "개항기": "갑오개혁 동학농민운동 독립협회 대한제국",
    "일제강점기": "일제강점기 3·1운동 신간회 대한민국임시정부",
    "현대": "6·25전쟁 4·19혁명 5·18민주화운동 6월민주항쟁",
}


def find_label(groups, text):
    return [label for label, tokens in groups.items() if any(t in text for t in tokens.split())]


def classify(subject, phrase, heading="", long_read=False):
    t = phrase.replace(" ", "")
    if subject == "영어":
        matches = [
            (unit, ability, kind)
            for unit, (ability, types) in ENGLISH.items()
            for kind, pattern in types.items()
            if re.search(pattern, t)
        ]
        if len(matches) != 1 or "," in t:
            return
        unit, ability, kind = matches[0]
        return dict(
            domain="읽기",
            unit="장문 독해" if long_read else unit,
            concepts=[kind],
            item_type=kind,
            skills=[ability],
        )
    if subject == "국어":
        head = heading.replace(" ", "")
        if "중세국어" in t or "중세국어" in head:
            return dict(
                domain="문법",
                unit="중세 국어",
                concepts=[
                    x
                    for x in ("음운", "표기", "형태소", "높임", "조사", "어미", "이어 적기")
                    if x.replace(" ", "") in t
                ]
                or ["중세 국어"],
                item_type="문법 탐구",
            )
        grammar = find_label(
            {
                "음운론": "음운변동 음운체계 음절",
                "형태론": "형태소 품사 단어형성",
                "문법 요소": "피동표현 높임 시제 사동표현",
                "국어 규범": "띄어쓰기 맞춤법 표준발음",
                "통사론": "문장성분 문장의짜임 안은문장",
            },
            t,
        )
        if grammar and "국어사" not in head and "국어사" not in t:
            # A confirmed subunit alone does not imply any particular fine concept.
            concepts = [
                x
                for x in (
                    "음운 변동",
                    "음운 체계",
                    "음절",
                    "형태소",
                    "품사",
                    "단어 형성",
                    "피동 표현",
                    "높임",
                    "시제",
                    "사동 표현",
                    "띄어쓰기",
                    "맞춤법",
                    "표준 발음",
                    "문장 성분",
                    "문장의 짜임",
                )
                if x.replace(" ", "") in t
            ]
            return dict(
                domain="문법",
                unit="현대 국어",
                concepts=concepts,
                item_type="문법 탐구",
                subunits=grammar,
            )
        if "발표" in t and "말하기" in t:
            return dict(domain="화법", unit="발표", concepts=["말하기 방식"], item_type="표현 방식 파악")
        fields = [f for f in ("과학", "기술", "인문", "사회", "예술", "독서이론") if f in head]
        genres = [
            f
            for f in ("현대시", "고전시가", "현대소설", "고전소설", "희곡", "시나리오", "수필")
            if f in head
        ]
        kinds = find_label(KOREAN, t)
        if len(kinds) != 1 or not head or (fields and genres):
            return
        kind = kinds[0]
        if fields:
            if len(fields) > 1:
                fields = ["·".join(fields)]
            return dict(
                domain="독서",
                unit=fields[0],
                concepts=[kind],
                item_type=kind,
                fields=fields,
                skills=[kind],
            )
        if genres:
            if len(genres) > 1 or "복합" in head:
                if kind != "작품 비교":
                    return
                genres = ["복합 갈래"]
            return dict(
                domain="문학",
                unit=genres[0],
                concepts=[kind],
                item_type=kind,
                genres=genres,
                skills=[kind],
            )
        return
    m = re.fullmatch(
        r"([가-힣0-9A-Za-z·,() ⅠⅡ-]{2,32}?)\s*(문제 해결|계산|이해|적용|파악|비교|분석|해석|추론|탐구|판단|구분|활용|설명)(?:하기|한다[.]?)?",
        phrase,
    )
    if not m:
        return
    name = re.sub(r"(을|를)?\s*(이용하여|활용하여)$", "", m[1]).strip()
    name = re.sub("을 일상생활에$|를 일상생활에$|[을를]$", "", name).strip()
    name = re.sub(r"m\s*o\s*l\s*\)", "mol)", name)
    if (
        len(name) < 2
        or not re.search("[가-힣]$", name)
        or name.endswith(
            (
                "에",
                " 관한",
                "및",
                "하여",
                "대한",
                "통해",
                "관련된",
                "주어진",
                " 및",
                " 따른",
                " 관한",
                " 에서",
                " 위한",
                " 와",
                " 과",
            )
        )
        or name.count("(") != name.count(")")
    ):
        return
    kind = {
        "이해": "개념 이해",
        "분석": "자료 분석" if re.search("자료|도표|그래프", name) else "분석",
    }.get(m[2], m[2])
    if subject == "수학":
        units = find_label(MATH, name.replace(" ", ""))
        if len(units) != 1:
            return
        unit = units[0]
        concepts = {"다항식": "다항식의 연산" if kind == "계산" else "다항식"}.get(name, name)
        return dict(domain="수학", unit=unit, concepts=[concepts], item_type=kind)
    if subject == "한국사":
        periods = find_label(PERIODS, t)
        if len(periods) != 1:
            return
        themes = find_label(
            {
                "정치": "정치 집권 통치 광종 공민왕 신문왕",
                "경제": "경제 수취 대동법 농업",
                "문화": "문화 불교 예술 훈민정음",
                "전쟁": "전쟁 대몽 왜란 호란",
                "사회": "사회",
                "외교": "외교 조약",
            },
            t,
        )
        return dict(
            domain="한국사",
            unit=periods[0],
            unit_is_concept=True,
            concepts=[name],
            periods=periods,
            themes=themes,
            item_type=kind,
        )
    # Use the explicitly named topic as a fallback when a larger unit cannot be confirmed.
    broader = {
        "경제": {
            "시장": "수요 공급 시장가격",
            "국민경제": "물가 실업 인플레이션 국내총생산",
            "국제경제": "환율 무역 국제수지",
            "금융": "금융 자산",
        },
        "사회·문화": {
            "사회 연구 방법": "연구방법 연구윤리 자료수집",
            "사회화": "사회화",
            "사회 불평등": "불평등 계층",
            "문화": "문화변동 하위문화 대중문화",
        },
        "정치와 법": {
            "민주주의": "민주",
            "헌법": "헌법 기본권",
            "정치 과정": "선거 정당",
            "민법": "민법 친족 상속 채무",
            "형법": "형법 범죄 형사",
        },
        "물리학": {
            "역학": "운동량 운동에너지 역학적에너지 뉴턴 가속도",
            "전자기": "자기장 전류 축전기 전기장",
            "파동": "파동 간섭 회절 굴절",
        },
        "생명과학": {
            "유전": "유전 염색체 가계도",
            "항상성": "항상성 호르몬 신경계",
            "생태계": "생태계 군집 개체군",
            "물질대사": "물질대사 세포호흡",
        },
        "지구과학": {
            "지권": "지층 판구조 지질 암석",
            "대기": "기상 기단 대기 전선",
            "해양": "해양 해수 해류",
            "천체": "항성 은하 우주 외계행성",
        },
        "화학": {
            "원자": "원자 전자배치",
            "화학 결합": "이온결합 공유결합",
            "산과 염기": "산염기 중화반응",
            "산화와 환원": "산화환원",
            "화학 평형": "평형",
            "반응 속도": "반응속도",
        },
    }
    units = find_label(broader.get(subject.rstrip("ⅠⅡ"), {}), name.replace(" ", ""))
    unit = units[0] if len(units) == 1 else name
    concepts = [name]
    # Only split complete coordinated concepts explicitly recognized as a pair.
    for pair in (
        "운동량과 충격량",
        "이온 결합과 공유 결합",
        "수요와 공급",
        "수요량과 공급량",
        "돌연변이와 유전병",
        "전기장과 자기장",
        "힘과 운동",
        "기본량과 유도량",
        "세포 호흡과 광합성",
        "기압과 바람",
        "동화 작용과 이화 작용",
    ):
        if name.replace(" ", "") == pair.replace(" ", ""):
            concepts = re.split("[와과] ", pair, maxsplit=1)
    return dict(
        domain=subject, unit=unit, unit_is_concept=unit == name, concepts=concepts, item_type=kind
    )


def passage_evidence(text, pages, group):
    """Use only a range shared by solution and paper, or an explicit section
    with complete question numbers. Cross-check work titles against the paper.
    """
    lo, hi, page = group
    marks = list(re.finditer(r"\*\*\s*([가-힣 ·]+?)\s*\*\*", text))
    for i, m in enumerate(marks):
        block = text[m.end() : marks[i + 1].start() if i + 1 < len(marks) else len(text)]
        if [int(n) for n, _ in INTENT.findall(block)] == list(range(lo, hi + 1)):
            name = m[1]
            break
    else:
        name = heading(text, lo, hi)
        block = next(
            (
                text[m.end() : m.end() + 160]
                for m in RANGE.finditer(text)
                if (int(m[1]), int(m[2])) == (lo, hi)
            ),
            "",
        )
    works = []
    if re.search("시|소설|수필|갈래|희곡", name):
        src = re.sub(r"\s+", "", "".join(pages[page - 1 :]))
        for author, title in re.findall(r"([가-힣]{2,4}|작자 미상),\s*｢([^｣]{1,34})｣", block[:150]):
            combined = author + "," + "｢" + title + "｣"
            if re.sub(r"\s+", "", combined) in src and "\n" not in title:
                works.append(dict(author=author, title=title.strip()))
    return name, works


def heading(text, lo, hi):
    ranges = [
        text[m.end() : m.end() + 48].strip()
        for m in RANGE.finditer(text)
        if (int(m[1]), int(m[2])) == (lo, hi)
    ]
    if len(ranges) != 1:
        return ""
    name = re.match(r"(?:독서|문학)?\s*[(]([^)]{1,22})[)]", ranges[0])
    return name[1] if name else ""


def association(groups, n, subject, pages):
    found = [x for x in groups if x[0] <= n <= x[1]]
    if len(found) != 1:
        return
    lo, hi, page = found[0]
    if subject == "영어":
        # Some ranges only share instructions ("choose a blank") and are not a passage.
        if not any(
            (int(m[1]), int(m[2])) == (lo, hi)
            and re.match(r"\s*다음\s*글을\s*읽고", pages[page - 1][m.end() :])
            for m in RANGE.finditer(pages[page - 1])
        ):
            return
    return lo, hi, page


def analyze(k, qs, p, s, paper, solution, pilot, audit=None):
    audit = Counter() if audit is None else audit
    subject = k["subject"]
    pp, pnums, ranges = paper
    sp, snums, _ = solution
    text = "\n".join(sp)
    valid = answer_set(text, qs)
    if subject == "영어" and not re.search("1번부터17번까지는듣고", re.sub(r"\s", "", pp[0])):
        audit["unknown_listening_scope"] += len(qs)
        return
    year, grade = int(k["year"]), int(k["grade"])
    curriculum = "2022" if year - grade >= 2024 else "2015"
    for q in qs:
        n = q["question_number"]
        key = q["question_id"]
        original = pilot.get(key)
        intents = snums.get(n, [])
        if not original and n not in valid:
            audit["table_unconfirmed"] += 1
            continue
        if subject == "영어" and n <= 17:
            audit["audio"] += 1
            continue
        if len(intents) != 1:
            audit["intent_conflict" if intents else "no_intent"] += 1
            continue
        page, box, intent = intents[0]
        group = association(ranges, n, subject, pp)
        title, works = passage_evidence(text, pp, group) if group and subject == "국어" else ("", [])
        phrase = re.sub(r"\s*[․ㆍ·]\s*", "·", " ".join(intent.split()))
        label = classify(subject, phrase, title, bool(group))
        if original:
            require(
                original["paper_sha256"] == p["sha256"] and original["solution_sha256"] == s["sha256"],
                "pilot resource drift",
            )
            label = dict(original)
        elif not label:
            audit["candidate_unclassified"] += 1
            continue
        else:
            label.update(
                question_id=key,
                exam_id=p["post"],
                exam_subject_id=k["exam_subject_id"],
                answer_key_version_id=k["id"],
                number=n,
                subject=subject,
                curriculum=curriculum,
                source=s["source_url"],
                method="official_intent_v2",
                verified=True,
                points=float(q["points"]),
                paper_id=p["id"],
                solution_id=s["id"],
                variant=k["paper_variant"],
                solution_page=page,
                solution_sha256=s["sha256"],
                paper_sha256=p["sha256"],
            )
        label.update(
            year=year,
            grade=grade,
            month=int(p["exam_month"]),
            exam_type=p["exam_type"],
            answer_type=q["answer_type"],
            intent_sha256=hashlib.sha256(phrase.encode()).hexdigest(),
        )
        if works:
            label["works"] = works
        if subject == "국어" and label["domain"] == "문법":
            label["grammar_periods"] = ["중세 국어" if "중세" in phrase else "현대 국어"]
        if not original and subject == "국어" and label["domain"] in ("독서", "문학"):
            label["unit_is_concept"] = True
        if box:
            label["solution_box"] = box
        positions = pnums.get(n, [])
        if len(positions) == 1:
            pos, rect, _ = positions[0]
            label["paper_page"] = pos
            if rect:
                label["paper_box"] = rect
        if group:
            lo, hi, start = group
            label.update(passage_group=f"{p['id']}/{lo}-{hi}", passage_page=start)
        audit["verified"] += 1
        yield label


def extract_pair(args):
    k, qs, p, s, paper_path, solution_path, pilot = args
    audit = Counter()
    batch = list(
        analyze(k, qs, p, s, anchors(paper_path, False), anchors(solution_path, True), pilot, audit)
    )
    require(sum(audit.values()) == len(qs), "missing audit result")
    return batch, audit


def emit(items, pilot):
    seen = {i["question_id"] for i in items}
    require(len(seen) == len(items) and seen.issuperset(pilot), "duplicate IDs or pilot regression")
    print(Counter(i["subject"] for i in items), file=sys.stderr)
    print(json.dumps({"revision": REV}, ensure_ascii=False)[:-1] + ',"items":[')
    print(
        ",\n".join(
            json.dumps(i, ensure_ascii=False, separators=(",", ":"), sort_keys=True) for i in items
        )
    )
    print("]}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", type=Path, nargs="+")
    paths = ap.parse_args().paths
    allowed = {r["sha256"] for r in rows(CANDIDATES / "pdf_rolling_20261223/verified.csv")}
    files = {}
    for root in paths:
        for path in root.rglob("*.pdf") if root.is_dir() else [root]:
            h = digest(path)
            if h in allowed:
                files[h] = path
    keys, questions = key_rows()
    pilot = {i["question_id"]: i for i in read(DATA / "m9/verified.json")["items"]}
    jobs = [
        (keys[k], questions[k], p, s, files[p["sha256"]], files[s["sha256"]], pilot)
        for k, p, s in pair_rows(keys, files)
    ]
    items, counts = [], Counter()
    with Pool(5) as pool:
        for batch, audit in pool.imap(extract_pair, jobs):
            items.extend(batch)
            counts.update(audit)
    print(len(jobs), "pairs", sum(counts.values()), "questions", counts, file=sys.stderr)
    emit(items, pilot)


if __name__ == "__main__":
    main()

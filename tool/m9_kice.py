"""Offline KICE paper + existing explanation + independently registered scoring-key join.

python3 -B -m tool.m9_kice <private_pdf_root> [...] >data/m9/kice.json
No network, database, answer export, or persistence of extracted PDF text.
"""

from collections import Counter, defaultdict
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import sys

from . import m9_held_topics as topics
from .m9_expand import (
    CANDIDATES,
    CHOICES,
    DIGITS,
    NUMBER,
    anchors,
    association,
    classify,
    digest,
    DATA,
    key_rows as recent_keys,
    require,
    rows,
)

REV = "m9-20261223.3"
SUBJECTS = set(
    "국어 수학 영어 한국사 세계사 동아시아사 생활과윤리 윤리와사상 한국지리 세계지리 사회·문화 경제 물리학Ⅰ 물리학Ⅱ 화학Ⅰ 화학Ⅱ 생명과학Ⅰ 생명과학Ⅱ 지구과학Ⅰ 지구과학Ⅱ".split()
) | {"정치와 법"}
ELECTIVES = {
    "화법과 작문": "화작",
    "언어와 매체": "언매",
    "확률과 통계": "확통",
    "미적분": "미적",
    "기하": "기하",
}
COMMON = {"국어": (34, "화법과 작문"), "수학": (22, "확률과 통계")}


def key_rows():
    """Include only the historical sitting with pinned PDF permission.
    The 2020 Korean and maths papers predate the elective contract.
    """
    from uuid import UUID

    keys, questions = recent_keys(2021)
    papers = {
        p["paper_id"]: p
        for p in rows(DATA / "historical/papers.csv")
        if p["ebsi_record"] == "202009163"
    }
    verified = {
        r["evidence_id"]: r
        for r in rows(DATA / "historical/verification.csv")
        if r["exam"] == "202009163"
    }
    for r in rows(DATA / "historical/coverage.csv"):
        if r["exam"] != "202009163" or r["subject"] not in SUBJECTS - COMMON.keys():
            continue
        k = r["key"]
        p = papers[r["paper_id"]]
        meta = verified[r["paper_id"]]
        require(
            meta["subject"] == r["subject"] and meta["scoring"] == "candidate", "historical scope"
        )
        values = p["answers"].split()
        points = p["points"].split()
        if (
            len(values) != int(r["answers"])
            or len(values) != len(points)
            or not all(x in "12345" and len(x) == 1 for x in values)
        ):
            continue
        require(sum(map(int, points)) == int(r["maximum"]), "historical points")
        keys[k] = dict(
            r,
            id=k,
            exam_subject_id=meta["registry_subject"],
            paper_variant=r["variant"],
            content_item_id="1c960a5f-63ef-533b-8821-d848e37033cd",
        )
        # Exact legacy identity from data/historical/install.sql. Never insert an answer key.
        for n, (answer, score) in enumerate(zip(values, points), 1):
            uid = UUID(hashlib.md5(f"{k}/{n}".encode(), usedforsecurity=False).hexdigest())
            questions[k].append(
                dict(
                    question_id=str(uid),
                    answer_key_version_id=k,
                    question_number=n,
                    points=score,
                    answer_type="multiple_choice",
                    accepted_answers=[int(answer)],
                    all_credit=False,
                )
            )
    return keys, questions


def resources():
    """Join the two existing verified resource lists by exact source post URL."""
    # Earlier approved PDFs use a separate registry. Pin execution year, month
    # and content item explicitly rather than inferring them from a filename.
    posts = {
        f"https://legendstudy.com/{post_id}": dict(
            source_url=f"https://legendstudy.com/{post_id}",
            post=exam,
            year=str(year),
            exam_month=str(month),
            grade_level="3",
            exam_type="csat" if month == 11 else "evaluation_mock",
        )
        for post_id, year, month, exam in (
            (1435, 2020, 9, "1c960a5f-63ef-533b-8821-d848e37033cd"),
            (1574, 2023, 11, "32513dd3-264e-54b7-9156-02b7743c2fa1"),
            (1509, 2022, 11, "c90d9fa1-ce5d-5383-a126-6e458e2e8f70"),
            (1487, 2021, 11, "5a70a5c1-1bc7-55b3-8240-02d0c7c4166f"),
            (1516, 2023, 6, "66d59401-acf9-59ce-b497-ccfb89a9adf2"),
            (1525, 2023, 9, "79113561-dbb5-52b7-a63b-65e761569ec5"),
            (1501, 2022, 6, "02e67848-cd05-5b3a-bb99-4de2e9198c2c"),
            (1507, 2022, 9, "689a5f19-a1f7-5c22-8a4d-9e5ff3a0fe84"),
            (1483, 2021, 6, "b0f42638-ee2d-5934-a7ed-d721c9dc6755"),
            (1485, 2021, 9, "eb59be72-aaf5-583e-871b-ab1211839ba4"),
        )
    }
    for row in rows(CANDIDATES / "pdf_rolling_20261223/verified.csv"):
        if row["exam_type"] not in ("csat", "evaluation_mock") or row["grade_level"] != "3":
            continue
        u = row["source_url"]
        require(posts.setdefault(u, row)["post"] == row["post"], "ambiguous source post")
        yield row
    sql = (CANDIDATES / "pdf_activation_20261113/apply.sql").read_text()
    for rid, title, h, url in re.findall(
        r"\('([^']+)','[^']+','([^']+)','([a-f0-9]{64})','([^']+)'\)", sql
    ):
        if url not in posts or not re.search("문제|정답", title):
            continue
        src = posts[url]
        yield {
            **{
                f: src[f]
                for f in ("source_url", "post", "year", "exam_type", "exam_month", "grade_level")
            },
            "id": rid,
            "title": title,
            "sha256": h,
            "resource_type": "answer_explanation" if "정답" in title else "question",
        }


def compact(s):
    return re.sub("[ ·_]", "", s).replace("Ⅰ", "1").replace("Ⅱ", "2")


def pairs(keys, files):
    index = defaultdict(list)
    for row in resources():
        if row["sha256"] in files:
            index[row["post"]].append(row)
    for k in sorted(keys.values(), key=lambda k: (k["exam"], k["id"])):
        subject = k["subject"]
        if subject not in SUBJECTS or "짝수" in k["paper_variant"]:
            continue
        matches = defaultdict(list)
        for row in index[k["content_item_id"]]:
            if (k["year"], k["grade"], k["exam"][4:6]) != (
                row["year"],
                "3",
                row["exam_month"].zfill(2),
            ):
                continue
            title = compact(row["title"])
            if subject in COMMON:
                choice = k["paper_variant"].split(" · ")[0]
                if choice not in ELECTIVES or "중국어" in title:
                    continue
                if not (
                    compact(choice) in title
                    or "(" + ELECTIVES[choice] + ")" in title
                    or (
                        subject in title
                        and "(" not in title
                        and (
                            row["exam_type"] == "evaluation_mock"
                            or (
                                row["year"] == "2021"
                                and row["resource_type"] == "answer_explanation"
                            )
                        )
                    )
                ):
                    continue
            elif compact(subject) not in title:
                continue
            matches[row["resource_type"]].append(row)
        if len(matches["question"]) == len(matches["answer_explanation"]) == 1:
            p, s = matches["question"][0], matches["answer_explanation"][0]
            require(p["source_url"] == s["source_url"] and p["id"] != s["id"], "resource mismatch")
            yield k, p, s


def table(text, qs):
    """Read the numbered sequence, including private-use HWP digits. Reject ambiguous tables."""
    text = text.translate(DIGITS).translate(str.maketrans("⓵⓶⓷⓸⓹➀➁➂➃➄", CHOICES * 2))
    cells = list(re.finditer(r"(?<!\d)(\d{1,2})\.\s*([①②③④⑤]|[0-9]{1,3}(?![0-9.]))", text))
    starts = [
        i for i, m in enumerate(cells) if int(m[1]) == qs[0]["question_number"] and m[2] in CHOICES
    ]
    if len(starts) != 1:
        return False
    start = starts[0]
    span = cells[start : start + len(qs)]
    if len(span) != len(qs):
        return False
    for i, (m, q) in enumerate(zip(span, qs)):
        if i and text[span[i - 1].end() : m.start()].strip():
            return False
        choice = m[2] in CHOICES
        value = CHOICES.index(m[2]) + 1 if choice else int(m[2])
        if (
            q["question_number"] != int(m[1])
            or choice != (q["answer_type"] == "multiple_choice")
            or q["accepted_answers"] != [value]
            or q["all_credit"]
        ):
            return False
    return True


def tables(text, k, qs):
    if k["subject"] not in COMMON:
        return table(text, qs)
    split = COMMON[k["subject"]][0]
    choice = k["paper_variant"].split(" · ")[0]
    sections = re.split(r"\[선택\s*[:：]\s*([^\]]{1,12})\]", text)
    matches = [
        body
        for name, body in zip(sections[1::2], sections[2::2])
        if compact(name) == compact(choice)
    ]
    return len(matches) == 1 and table(sections[0], qs[:split]) and table(matches[0], qs[split:])


def keep(k, n):
    if k["subject"] not in COMMON:
        return True
    cutoff, representative = COMMON[k["subject"]]
    return n > cutoff or k["paper_variant"].split(" · ")[0] == representative


def explanations(subject, pages, nums, choice=None):
    """Keep only unique numbered explanation headings. The answer table may appear mid-page."""
    found = defaultdict(list)
    pattern = {
        "수학": r"출제\s*의도\s*[:：]\s*([^?]{3,145}\?)",
        "영어": r"\[출제\s*의도\]\s*([^\n]{2,45})",
        "국어": r"([가-힣][가-힣 ·․,ㆍ.()–-]{1,36}?)\s*정답\s*해설",
    }.get(
        subject,
        r"([가-힣A-Za-z0-9][가-힣A-Za-z0-9 ·․,ㆍ.()ⅠⅡ-]{1,45}?)\s*(?:정답\s*해설|\[정답\s*맞히기\])",
    )
    if subject.rstrip("ⅠⅡ") in ("물리학", "화학", "생명과학", "지구과학"):
        pattern = r"([가-힣A-Za-z0-9][가-힣A-Za-z0-9 ·․,ㆍ.()ⅠⅡ-]{1,42}?) *(?:\n|\[정답\s*맞히기\])"
    sections = [
        (page, compact(m[1]))
        for page, text in enumerate(pages, 1)
        for m in re.finditer(r"\[선택\s*[:：]\s*([^\]]{1,12})\]", text)
    ]
    for page, text in enumerate(pages, 1):
        pos = Counter()
        for m in NUMBER.finditer(text):
            n = int(m[1])
            if n < 1 or n > 45 or (m.start() and not text[m.start() - 1].isspace()):
                continue
            boxes = [b for p, b, _ in nums.get(n, []) if p == page]
            box = boxes[pos[n]] if pos[n] < len(boxes) else None
            pos[n] += 1
            hit = re.match(r"\s*" + pattern, text[m.end() :])
            if hit:
                if subject in COMMON and n > COMMON[subject][0]:
                    active = [name for start, name in sections if start <= page]
                    if not active or active[-1] != compact(choice):
                        continue
                phrase = " ".join(hit[1].split())
                found[n].append((page, box, phrase))
    return {n: values[0] for n, values in found.items() if len(values) == 1}


# A bounded vocabulary for the actual EBS explanation headings. Longer phrases have priority.
MATH = {
    "지수함수와 로그함수": (
        "지수법칙",
        "지수함수",
        "로그함수",
        "로그의 성질",
        "거듭제곱근",
        "로그방정식",
        "지수방정식",
        "로그",
        "지수",
    ),
    "삼각함수": (
        "삼각함수의 그래프",
        "사인법칙",
        "코사인법칙",
        "사인함수",
        "코사인함수",
        "탄젠트함수",
        "삼각함수",
    ),
    "수열": ("등차수열", "등비수열", "귀납적으로 정의된 수열", "수열의 합", "수열"),
    "함수의 극한과 연속": (
        "함수의 극한",
        "좌극한",
        "우극한",
        "함수의 연속",
        "연속함수",
        "극한값",
        "연속성",
    ),
    "미분": (
        "미분계수",
        "곱의 미분법",
        "미분가능",
        "접선의 방정식",
        "도함수",
        "극대와 극소",
        "극댓값",
        "극솟값",
        "극값",
        "미분",
        "가속도",
    ),
    "적분": ("넓이의 계산", "부정적분", "정적분", "적분"),
    "경우의 수": (
        "같은 것이 있는 순열",
        "중복순열",
        "중복조합",
        "원순열",
        "이항정리",
        "순열",
        "조합",
        "경우의 수",
    ),
    "확률": (
        "조건부확률",
        "확률의 덧셈정리",
        "여사건의 확률",
        "사건의 독립",
        "수학적 확률",
        "확률",
    ),
    "통계": (
        "이산확률분포",
        "정규분포",
        "이항분포",
        "확률분포",
        "신뢰구간",
        "표본평균",
        "모평균",
        "표본비율",
    ),
    "수열의 극한": ("등비수열의 극한", "수열의 극한", "등비수열의 수렴", "등비급수", "급수"),
    "미분법": (
        "삼각함수의 극한",
        "삼각함수의 덧셈정리",
        "음함수의 미분법",
        "합성함수의 미분법",
        "역함수의 미분법",
        "매개변수",
        "이계도함수",
        "미분법",
        "로그함수의 극한",
        "지수함수의 극한",
    ),
    "적분법": ("치환적분법", "부분적분법", "입체도형의 부피", "적분법"),
    "이차곡선": ("포물선", "타원", "쌍곡선", "이차곡선"),
    "평면벡터": ("벡터의 연산", "벡터의 성분", "평면벡터", "벡터", "내적"),
    "공간도형과 공간좌표": (
        "삼수선의 정리",
        "공간도형",
        "공간좌표",
        "좌표공간",
        "정사영",
        "이면각",
        "구의 방정식",
    ),
}
COURSES = {
    "수학Ⅰ": list(MATH)[:3],
    "수학Ⅱ": list(MATH)[3:6],
    "확률과 통계": list(MATH)[6:9],
    "미적분": list(MATH)[9:12],
    "기하": list(MATH)[12:],
}


def math_label(phrase, choice):
    body = compact(phrase).replace("함수가연속", "함수의연속")
    if re.search("수직선위", body) and re.search("움직인거리|이동거리", body):
        body = "정적분" + body
    if "두곡선으로둘러싸인부분의넓이" in body:
        body = "넓이의계산" + body
    matches = []
    for unit, terms in MATH.items():
        for term in terms:
            if compact(term) in body:
                i = body.index(compact(term))
                matches.append((i, -len(compact(term)), unit, term))
    hits = []
    end = 0
    for start, neglen, unit, term in sorted(matches):
        if start < end:
            continue
        end = start - neglen
        if choice == "미적분":
            unit = {"미분": "미분법", "적분": "적분법"}.get(unit, unit)
        if choice == "기하" and unit == "미분":
            continue
        if choice and unit not in COURSES[choice]:
            continue
        if not choice and unit not in COURSES["수학Ⅰ"] + COURSES["수학Ⅱ"]:
            continue
        hits.append((unit, term))
    if not hits:
        return
    # Do not elevate generic nouns above a specifically named concept.
    detailed = [
        x
        for x in hits
        if x[1]
        not in {
            "지수",
            "로그",
            "확률",
            "수열",
            "미분",
            "적분",
            "벡터",
            "미분법",
            "적분법",
            "경우의 수",
        }
    ]
    hits = detailed or hits
    units = list(dict.fromkeys(u for u, t in hits))
    concepts = list(dict.fromkeys(t for u, t in hits))
    courses = [c for c, us in COURSES.items() if set(us) & set(units)]
    kind = (
        "문제 해결"
        if "문제를해결" in body
        else "계산"
        if any(w in body for w in ("계산", "값을구", "수를구"))
        else "적용"
    )
    return dict(
        domain="수학",
        unit=units[0],
        units=units,
        courses=courses,
        concepts=concepts,
        skills=[kind],
        subunits=units,
        primary_concepts=concepts[:1],
        secondary_concepts=concepts[1:],
        item_type=kind,
    )


def english(phrase):
    text = (
        phrase.replace("세부적 사실", "세부 내용")
        .replace("도표 내용 일치", "도표")
        .replace("목적 파악", "글의 목적 파악")
        .replace("문법성 판단", "어법")
        .replace("주어진 문장 넣기", "문장 삽입")
    )
    return classify("영어", text, long_read=phrase.startswith("장문("))


READING = {
    "독서 이론": "독서이론",
    "사회": "사회",
    "과학": "과학",
    "기술": "기술",
    "인문": "인문",
    "예술": "예술",
    "언어": "언어",
}
GENRES = ("고전시가", "고전소설", "현대소설", "현대시", "희곡", "시나리오", "수필")
SKILLS = {
    "사례 적용": "사례 적용",
    "추론": "추론|숨겨진 전제|인과관계",
    "어휘 이해": "단어",
    "비교·통합": "다른 견해",
    "비판적 이해": "비판|적절성 평가",
    "구조적 이해": "전개 방식",
    "사실적 이해": "세부 내용|중심 내용",
    "작품 비교": "작품 간|비교와 대조",
    "보기 적용": "외적 준거",
    "화자 및 서술자": "화자|서술상",
    "인물 심리": "인물의 심리",
    "인물 분석": "인물의 성격",
    "사건과 갈등": "사건의 전개",
    "배경 및 구성": "배경",
    "소재와 상징": "소재",
    "갈래 특성": "갈래",
    "표현상 특징": "표현상|대화의 특징",
    "작품 이해": "시어|구절|작품의|작가의",
}
GRAMMAR = {
    "형태론": "형태소 합성어 파생어 단어의구성 용언 품사",
    "음운론": "음운",
    "통사론": "문장 중의문",
    "담화": "담화",
    "문법 요소": "시제 인용표현 피동 사동 높임",
    "의미론": "의미관계",
    "국어사": "중세 변천",
}


def korean(phrase, n, group, pp, solution, choice):
    if n > 34:
        if choice == "언어와 매체" and n <= 39:
            subunits = [
                u
                for u, words in GRAMMAR.items()
                if any(x in compact(phrase) for x in words.split())
            ]
            if not subunits:
                return
            label = dict(
                domain="문법",
                unit=subunits[0],
                subunits=subunits,
                item_type="문법 탐구",
                concepts=[
                    t
                    for t in (
                        "음운 변동",
                        "형태소",
                        "합성어",
                        "파생어",
                        "시제",
                        "문장 성분",
                        "담화",
                        "인용 표현",
                        "의미 관계",
                        "표기법",
                    )
                    if compact(t) in compact(phrase)
                ]
                or [phrase],
            )
            if "중세" in phrase:
                label["grammar_periods"] = ["중세 국어"]
            elif "변천" not in phrase:
                label["grammar_periods"] = ["현대 국어"]
            return label
        domain = (
            "매체"
            if choice == "언어와 매체"
            else "작문"
            if "쓰기" in phrase
            else "화법"
            if re.search("대화|발표|토론|연설|면담|협상", phrase)
            else "화법과 작문"
        )
        return dict(domain=domain, unit=domain, item_type=phrase, concepts=[phrase])
    if not group:
        return
    lo, hi, page = group
    heads = re.findall(rf"\[{lo}\s*[~～∼-]\s*{hi}\]\s*([^\n]{{2,80}})", solution)
    if not heads:
        return
    head = compact(" ".join(heads)).replace("・", "")
    kind = next((k for k, v in SKILLS.items() if re.search(v, phrase)), None)
    if not kind:
        return
    label = dict(item_type=kind, skills=[kind], concepts=[kind], unit_is_concept=True)
    if "독서" in head or "주제통합" in head:
        fields = [
            f
            for f, term in READING.items()
            if re.search(r"(?:독서|^|주제통합)" + term, head) or head.startswith(term)
        ]
        if "과학기술" in head:
            fields = ["과학", "기술"]
        if "독서이론" in head:
            fields = ["독서 이론"]
        if not fields and "주제통합" in head:
            fields = ["복합 분야"]
        if not fields:
            return
        label.update(domain="독서", fields=fields, unit="·".join(fields))
        subtitle = {
            "영화": "영화",
            "법조문": "법",
            "법적책임": "법",
            "소비자": "경제",
            "블록체인": "정보기술",
            "가상메모리": "정보기술",
            "기계학습": "정보기술",
            "분자구조": "화학",
            "도덕문장": "윤리",
            "노비제": "역사",
            "불교": "사상",
            "명예훼손": "법",
        }
        detail = list(
            dict.fromkeys(v for key, v in subtitle.items() if key in head.split("지문해설")[0])
        )
        if detail:
            label["subfields"] = detail
    elif "문학" in head:
        genres = [g for g in GENRES if g in head.split("지문해설")[0]]
        description = re.search(
            rf"\[{lo}[~～∼-]{hi}\][^\[]{{1,150}}?지문해설(.{{1,1600}}?)(?:{lo}\.|$)",
            re.sub(r"\s+", "", solution),
        )
        if description:
            marked = [g for g in GENRES if g in description[1]]
            if "조선시대후기의가사" in description[1]:
                marked.append("고전시가")
            if marked:
                label["passage_genres"] = marked
        if "갈래복합" in head or ("현대시" in genres and "수필" in label.get("passage_genres", [])):
            genres = ["복합 갈래"]
        if not genres:
            return
        label.update(domain="문학", genres=genres, unit="·".join(genres))
        paper = compact("".join(pp[page - 1 : page + 2])).replace("\n", "")
        works = []
        for author, title in re.findall(
            r"([가-힣]{2,4}|작자 미상),\s*[‘｢「]([^’｣」\n]{1,34})[’｣」]",
            " ".join(heads).split("지문해설")[0],
        ):
            if compact(author) in paper and compact(title) in paper:
                works.append(dict(author=author, title=title))
        if works:
            label["works"] = works
    else:
        return
    return label


SCIENCE = {"물리학", "화학", "지구과학", "생명과학"}


def inquiry(subject, phrase, stem):
    # EBS science headings name topics. Only the question stem supplies the skill.
    if subject.rstrip("ⅠⅡ") in SCIENCE:
        if not re.fullmatch(r"[A-Za-z가-힣0-9· ,()ⅠⅡ-]{2,40}", phrase) or phrase.endswith(
            ("다", "은", "는", "에서", "의", "을", "를")
        ):
            return
        if not re.search("[가-힣]", phrase):
            return
        text = compact(stem)
        if "실험" in text:
            kind = "실험 분석"
        elif re.search("그래프|시간에따라", text):
            kind = "그래프 해석"
        elif re.search("자료|표는", text):
            kind = "자료 분석"
        elif re.search("옳은|옳지않은|해당하는", text):
            kind = "개념 이해"
        elif re.search("몇|값은|얼마", text):
            kind = "계산"
        else:
            return
        units = topics.selected(topics.UNITS[subject.rstrip("ⅠⅡ")], compact(phrase))
        unit = units[0] if len(units) == 1 else phrase
        return dict(
            domain=subject,
            unit=unit,
            unit_is_concept=unit == phrase,
            subunits=units,
            concepts=[phrase],
            item_type=kind,
            skills=[kind],
        )
    phrase = re.sub(r"(?<!주)의 (이해|비교|파악|분석)$", r" \1", phrase)
    return topics.classify(subject, phrase + "하기")


def classify_pair(k, qs, p, s, paper, solution, audit):
    subject = k["subject"]
    choice = k["paper_variant"].split(" · ")[0]
    pp, pn, groups = paper
    sp, sn, _ = solution
    text = "\n".join(sp)
    year = int(k["year"])
    month = int(p["exam_month"])
    expected = f"{year + 1}학년도대학수학능력시험"
    subject_header = re.sub("[ㆍ‧･・]", "", compact(sp[0][:110]))
    if compact(subject) not in subject_header or f"{year + 1}학년도" not in compact(pp[0]):
        audit["paper_or_solution_header"] += 1
        return
    if expected not in compact(sp[0]) or (
        month != 11 and f"{month}월모의평가" not in compact(sp[0])
    ):
        audit["header"] += 1
        return
    if not tables(text, k, qs):
        audit["table"] += 1
        return
    audit["confirmed_tables"] += 1
    extracted = explanations(subject, sp, sn, choice)
    for q in qs:
        n = q["question_number"]
        if not keep(k, n):
            continue
        if subject == "영어" and n <= 17:
            audit["audio"] += 1
            continue
        if n not in extracted:
            audit["missing_or_ambiguous_heading"] += 1
            continue
        sol_page, sol_box, phrase = extracted[n]
        elective = subject in COMMON and n > COMMON[subject][0]

        def applicable(page):
            return not elective or "(" + compact(choice) + ")" in compact(pp[page - 1])

        positions = [x for x in pn.get(n, []) if applicable(x[0])]
        if subject == "국어" and not elective and len(positions) > 1:
            passages = [g for g in groups if g[0] <= n <= g[1]]
            if len(passages) == 1:
                pos = passages[0][2]
                last = min((g[2] for g in groups if g[2] > pos), default=len(pp))
                positions = [x for x in positions if pos <= x[0] <= last]
        if len(positions) != 1:
            audit["paper_number"] += 1
            continue
        page, box, _ = positions[0]
        group = (
            association([g for g in groups if applicable(g[2])], n, subject, pp)
            if subject in ("국어", "영어")
            else None
        )
        if subject == "수학":
            label = math_label(phrase, choice if elective else None)
        elif subject == "영어":
            label = english(phrase)
        elif subject == "국어":
            label = korean(phrase, n, group, pp, text, choice)
        else:
            matches = re.split(rf"(?<!\S){n}\.(?!\d)", pp[page - 1])
            stem = re.split(r"(?<!\S)\d{1,2}\.(?!\d)|①", matches[1])[0] if len(matches) == 2 else ""
            label = inquiry(subject, phrase, stem)
        if not label:
            audit["classification"] += 1
            continue
        label.update(
            question_id=q["question_id"],
            exam_id=p["post"],
            exam_subject_id=k["exam_subject_id"],
            answer_key_version_id=k["id"],
            number=n,
            subject=subject,
            curriculum="2015",
            source=s["source_url"],
            method="kice_ebs_intent_v1"
            if subject in ("수학", "영어")
            else "kice_explanation_heading_v1",
            verified=True,
            points=float(q["points"]),
            paper_id=p["id"],
            solution_id=s["id"],
            variant=k["paper_variant"],
            solution_page=sol_page,
            solution_sha256=s["sha256"],
            paper_sha256=p["sha256"],
            paper_page=page,
            year=year,
            academic_year=year + 1,
            grade=3,
            month=month,
            exam_type=p["exam_type"],
            answer_type=q["answer_type"],
            intent_sha256=hashlib.sha256(phrase.encode()).hexdigest(),
        )
        if box:
            label["paper_box"] = box
        if sol_box:
            label["solution_box"] = sol_box
        if group:
            lo, hi, start = group
            label.update(passage_group=f"{p['id']}/{lo}-{hi}", passage_page=start)
        audit["verified"] += 1
        yield label


def build(files, extract):
    keys, questions = key_rows()
    audit = Counter()
    items = {}
    for key, p, s in pairs(keys, files):
        for item in classify_pair(key, questions[key["id"]], p, s, extract(p), extract(s), audit):
            require(item["question_id"] not in items, "duplicate question")
            items[item["question_id"]] = item
    print(dict(audit), file=sys.stderr)
    return list(items.values())


def emit(items):
    print('{"revision":"' + REV + '","items":[')
    print(
        ",\n".join(
            json.dumps(x, ensure_ascii=False, sort_keys=True, separators=(",", ":")) for x in items
        )
    )
    print("]}")


if __name__ == "__main__":
    files = {digest(path): path for root in sys.argv[1:] for path in Path(root).rglob("*.pdf")}

    @lru_cache(maxsize=12)
    def parse(h):
        return anchors(files[h], False)

    items = build(files, lambda row: parse(row["sha256"]))
    require(items, "no matching papers")
    emit(items)

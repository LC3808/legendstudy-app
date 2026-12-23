"""M9.4 English analysis delta. Run offline with existing SHA-256 -> PDF index JSON files.
python3 -B -m tool.m9_listen <private index> [...] > data/m9/listen.json
No audio, timecodes, answers, original passages or private paths are published here.
"""

import hashlib
import json
from collections import defaultdict
from pathlib import Path
import re
import sys

from .m9_held import compact, phrases, scope
from .m9_expand import DATA, anchors, digest, read, require
from .m9_kice import key_rows

REVISION = "m9-20261223.4"
SCOPED = (
    "exam_id",
    "exam_subject_id",
    "answer_key_version_id",
    "year",
    "grade",
    "month",
    "subject",
    "exam_type",
    "curriculum",
    "variant",
    "paper_id",
    "paper_sha256",
    "solution_id",
    "solution_sha256",
    "source",
)
LISTENING = [
    ("그림", "그림 내용 일치", "시각 자료 비교"),
    ("도표|표내용|표를보고", "표 내용 파악", "시각 자료 비교"),
    ("상황에", "상황에 맞는 말", "상황에 맞게 말하기"),
    ("응답", "적절한 응답", "상황에 맞게 말하기"),
    ("할일", "할 일 파악", "세부 정보 파악"),
    ("금액|수치|숫자", "숫자 정보 파악", "세부 정보 파악"),
    ("목적", "목적 파악", "중심 내용 파악"),
    ("주제", "주제 파악", "중심 내용 파악"),
    ("요지", "요지 파악", "중심 내용 파악"),
    ("의견", "의견 파악", "중심 내용 파악"),
    ("관계", "관계 파악", "대화 상황 추론"),
    ("이유", "이유 파악", "대화 상황 추론"),
    ("언급", "언급 여부", "세부 정보 파악"),
    ("세부내용|특정정보|일치|화자의선택", "세부 내용", "세부 정보 파악"),
]
READING = {
    "세부사실파악": ("세부 내용", "세부 정보 파악", "글의 세부 정보"),
    "어휘의적절성파악": ("문맥상 어휘", "어휘 이해", "어휘"),
    "문맥상적절하지않은어휘고르기": ("문맥상 어휘", "어휘 이해", "어휘"),
    "어법상틀린표현고르기": ("어법 판단", "어법 이해", "어법"),
    "글의흐름과무관한문장찾기": ("무관한 문장", "글의 응집성 파악", "글의 구조"),
}

# Unambiguous terms from bounded translation sections. Two distinct signals and
# repetition are required. Conflicting fields and ambiguous corrections stay blank.
TERMS = {
    "환경": "생태계 지구온난화 온실가스 대기오염 기후변화 생물다양성 이산화탄소 환경오염 탄소배출 생태학",
    "과학": "생물학 물리학 천문학 천체 항성 우주선 중력 분자 유전자 염색체 대립유전자 신경세포 신경과학 신경망 세포 생물체 생태계 물질대사 천문대",
    "기술": "인공지능 컴퓨터 소프트웨어 알고리즘 기계학습 데이터베이스 자동화 로봇 디지털기술 가상현실",
    "심리": "심리학 심리적 심리실험 인지적 정서적 불안감 자존감 무의식 편향 고정관념 두려움 감정이입",
    "언어": "언어학 언어적 언어를 외국어 모국어 음성학 어휘 방언 단어의 문법 발음",
    "예술": "음악가 작곡가 연주자 오케스트라 교향곡 예술가 미술관 전시회 조각가 화가의 화가가 그림을 예술작품 예술적",
    "경제": "자본주의 경제학 화폐 통화량 투자자 주식시장 소비자 구매자 판매자 금융 가격이 소비자의행동 시장경제 경제적 수요 공급 기업",
    "사회": "사회학 사회적규범 사회구조 사회집단 사회적지위 집단행동 사회적관계 사회적상호작용 사회구성원 사회현상",
    "교육": "교사 학생 교육 교실 수업 학습자 교육과정 학습과정 학교",
    "건강": "의학 환자 치료법 건강 질환 면역계 질병 감염병 약물 의사가 의료진 수술 백신",
    "문화": "문화권 전통적 문화적 문화의 전통문화 공동체의 관습 의례 문화가",
    "철학": "윤리적 윤리학 도덕적 인식론 철학자 철학적 철학의 형이상학",
    "인문": "역사가 역사적 문명 역사학 유적 고대사회 고고학 유물 인류학",
}


def reading_delta(block, grammar):
    text = compact(block)
    result = {}
    body = re.split(r"\[(?:풀이|해설|어휘|어구|정답)|[①②③④⑤]", text)[0]
    if 100 <= len(body) <= 1150 and not re.search(r"\d+\.\[|정답및해설", body):
        signals = set()
        for field, terms in TERMS.items():
            hits = {t for t in terms.split() if t in body}
            hits = {t for t in hits if not any(t != v and t in v for v in hits)}
            if len(hits) >= 2 and sum(body.count(t) for t in hits) >= 3:
                signals.add(field)
        if len(signals) == 1:
            result["fields"] = sorted(signals)
    if grammar:
        kinds = {
            "관계사": r"which→(?:into|through|in|for|by)which",
            "수일치": r"has→have|does→do|draw→draws",
            "분사": r"(?:producing→produced|using→used)",
            "문장 구조": r"주절이이어지는데.{1,36}술어동사가없으므로",
            "준동사": r"주어역할을할수없으므로.{0,20}동명사",
            "병렬 구조": r"both~and\.{3}」표현으로연결되는구조에서",
        }
        terms = [term for term, p in kinds.items() if re.search(p, text)]
        if terms:
            result["grammar_concepts"] = terms
    return result


def evidence(value):
    return hashlib.sha256(value.encode()).hexdigest()


def build(index):
    keys, answers = key_rows()
    old = read(DATA / "m9/english.json")
    by_key = defaultdict(dict)
    for name in ("expanded", "held", "kice"):
        for q in read(DATA / "m9" / (name + ".json"))["items"]:
            if q["subject"] == "영어":
                by_key[q["answer_key_version_id"]][q["number"]] = q
    items = []
    enrich = {}
    for key, prior in sorted(by_key.items()):
        # Use only keys previously validated with a full answer table and both PDFs.
        ref = next(iter(prior.values()))
        k = keys[key]
        ids = {f: ref[f] for f in SCOPED}
        require(all(ids.get(f) == q[f] for q in prior.values() for f in SCOPED), "mixed references")
        p, s = [Path(index[ref[part + "_sha256"]]) for part in ("paper", "solution")]
        require(
            digest(p) == ref["paper_sha256"] and digest(s) == ref["solution_sha256"], "PDF changed"
        )
        pp, pn, ranges = anchors(str(p), False)
        sp, sn, _ = anchors(str(s), True)
        if "1번부터17번까지는듣고" not in compact(pp[0]):
            continue
        sections = scope(k, answers[key], sp, s, True)
        intents = phrases(sp, sections)
        shared = [pg for start, end, pg in ranges if (start, end) == (16, 17)]
        require(len(shared) == 1 and len(sections) == 1, "ambiguous shared stimulus or solution")
        _, _, lo, hi = sections[0]
        # Parse HWP text where the 출제 의도 marker was printed after the intent.
        text = "\n".join(sp)
        for m in re.compile(
            r"(\d+)\.\s*\[\s*\]\s*([가-힣 ]{3,40}고르기|글의 흐름과 무관한 문장 찾기)\s+출제\s*의도"
        ).finditer(text, lo, hi):
            n = int(m[1])
            if not intents[n]:
                page = next(i for i in range(1, len(sp) + 1) if len("\n".join(sp[:i])) > m.start())
                intents[n] = [(page, m[2], (n, n))]
        for row in answers[key]:
            n = row["question_number"]
            if n in prior or len(intents[n]) != 1:
                continue
            page, phrase, interval = intents[n][0]
            title = compact(phrase).split("[")[0]
            if interval not in ((n, n), (16, 17)):
                continue
            if n <= 17:
                matches = [
                    (kind, skill) for pattern, kind, skill in LISTENING if re.search(pattern, title)
                ]
                if not matches:
                    continue
                kind, skill = matches[0]
                unit = skill
            elif title in READING:
                kind, skill, unit = READING[title]
            else:
                continue
            # Printed question numbers are at the column margin, unlike digits inside options.
            numbers = [
                x
                for x in pn.get(n, [])
                if x[1] and x[1][0] < 0.70 and (n > 17 or x[0] <= shared[0])
            ]
            if len(numbers) != 1:
                continue
            pg, box, _ = numbers[0]
            item = dict(
                ids,
                question_id=row["question_id"],
                number=n,
                points=float(row["points"]),
                answer_type=row["answer_type"],
                verified=True,
                method="english_solution_intent_v4",
                intent_sha256=evidence(title),
                domain="듣기" if n <= 17 else "읽기",
                unit=unit,
                item_type=kind,
                concepts=[kind],
                skills=[skill],
                paper_page=pg,
                paper_box=box,
                solution_page=page,
            )
            if n <= 17:
                item.update(requires_audio=True, playable=False)
            group = [
                (a, b, g) for a, b, g in ranges if a <= n <= b and (a, b) in ((16, 17), (41, 42))
            ]
            if len(group) == 1:
                a, b, g = group[0]
                item.update(passage_group=f"{ref['paper_id']}/{a}-{b}", passage_page=g)
                if a == 41:
                    item["unit"] = "장문 독해"
            boxes = [b for j, b, _ in sn.get(n, []) if j == page and b]
            if len(boxes) == 1 and interval == (n, n):
                item["solution_box"] = boxes[0]
            if ref.get("academic_year"):
                item["academic_year"] = ref["academic_year"]
            items.append(item)
        heads = list(
            re.compile(r"(?<![\d~～∼])(\d{1,2})\.\s*\[\s*(?:출제\s*의도)?\s*\]").finditer(
                text, lo, hi
            )
        )
        for a, b in zip(heads, heads[1:]):
            n = int(a[1])
            q = prior.get(n)
            if not q or not (18 <= n < 41) or int(b[1]) != n + 1 or len(intents[n]) != 1:
                continue
            block = text[a.end() : b.start()]
            id_ = q["question_id"]
            patch = {
                field: vals
                for field, vals in reading_delta(block, "어법" in q["item_type"]).items()
                if field not in old.get(id_, {}) and field not in q
            }
            if patch:
                enrich[id_] = dict(patch, enrichment_sha256=evidence(block))
    return dict(revision=REVISION, items=items, enrichments=enrich)


if __name__ == "__main__":
    index = {}
    for file in sys.argv[1:]:
        index.update(read(Path(file)))
    out = build(index)
    print('{"revision":"' + REVISION + '","items":[')
    print(
        ",\n".join(
            json.dumps(q, sort_keys=True, ensure_ascii=False, separators=(",", ":"))
            for q in out["items"]
        )
    )
    print(
        '],"enrichments":'
        + json.dumps(out["enrichments"], sort_keys=True, ensure_ascii=False, indent=2)
        + "}"
    )

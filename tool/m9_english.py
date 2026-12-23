"""Add English field and grammar evidence to classified IDs from private PDF indexes.
Run with pypdfium2 and one or more SHA-256 to local path JSON indexes. No downloads.
"""

import hashlib
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

from m9_expand import DATA, INTENT, anchors

# Require two distinct field-specific signals in a bounded passage/translation.
FIELDS = {
    "인문": "역사가 역사학 고고학 유적 고대 문명 사료 인문학",
    "철학": "윤리학 윤리적 도덕적 철학자 철학적 인식론 형이상학",
    "심리": "심리학 심리적 편향 불안감 자존감 정서적 인지적 뇌의 기억력",
    "교육": "교사 학생 수업 학습자 학습효과 교육 학교 교실 교수법",
    "사회": "사회학 사회적규범 사회구성원 집단행동 사회구조 사회계층 사회적지위",
    "경제": "경제 자본주의 소비자 생산자 수요 공급 기업 시장가격 금융 화폐 임금 노동자",
    "과학": "물리학 분자 원자 중력 입자 궤도 천문학 유전자 유전체 염색체 진화 세포 생물학 광합성 생물종",
    "기술": "인공지능 알고리즘 로봇 컴퓨터 프로그래밍 소프트웨어 데이터베이스 디지털기술",
    "환경": "생태계 생태학 환경오염 탄소배출 이산화탄소 기후변화 온실가스 지구온난화 생물다양성 재활용",
    "예술": "예술 예술가 미술 화가 그림을 조각가 음악가 작곡가 교향곡 회화 작품을",
    "문화": "문화적 전통적 전통문화 공동체의 관습 의례 문화권",
    "언어": "언어학 언어적 언어를 어휘 모국어 문법 외국어 발음 방언",
    "건강": "질병 질환 의학 환자 건강 치료 호르몬 면역계 영양학 유산소 산소를 운동수행",
}
GRAMMAR = {
    "수일치": r"수일치|수의일치|단수형|복수형|단수동사|복수동사|is→are|are→is|depend→depends",
    "관계사": r"관계(?:사|대명사|부사)|which→where|where→which",
    "분사": r"(현재|과거)?분사(?:구문|형|가|인|를|[a-z])",
    "준동사": r"부정사|동명사|make→tomake",
    "접속사": r"접속사|what뒤의문장이완전하므로that",
    "동사": r"술어동사가필요|문장의동사(?:가|로|자리)|동사원형",
    "태": r"수동의개념|수동태|능동태|수동형|beengiven이적절",
    "시제": r"시제|과거완료|현재완료",
    "병렬 구조": r"병렬(?:구조|관계|로)",
    "문장 구조": r"불완전한문장|완전한문장|문장의구조",
}


def labels(segment, grammar):
    text = re.sub(r"\s+", "", segment)
    body = re.split(r"\[(?:어구|어휘|풀이|해설|해답|정답)", text)[0]
    matched = {}
    if 90 <= len(body) <= 1400 and not re.search(r"\d+\.\[|\[\d+~", body):
        for field, words in FIELDS.items():
            hits = {word for word in words.split() if word in body}
            # e.g. '예술가' alone does not supply both signals.
            hits = {h for h in hits if not any(h != v and h in v for v in hits)}
            if len(hits) >= 2 and sum(body.count(h) for h in hits) >= 3:
                matched[field] = sorted(hits)
    result = {}
    if len(matched) == 1:
        result["fields"] = list(matched)
    if grammar:
        key = re.search(r"\[(?:해설|풀이|정답해설|정답풀이)\]([^\[]+)", text)
        if key:
            focus = re.split(r"[①②③④⑤]", key[1].lstrip("①②③④⑤"))[0]
            if len(focus) > 360:
                return {}
            terms = [term for term, rule in GRAMMAR.items() if re.search(rule, focus)]
            if terms:
                result["grammar_concepts"] = terms
    if result:
        result["english_evidence_sha256"] = hashlib.sha256(text.encode()).hexdigest()
    return result


def extract(index, items):
    grouped = defaultdict(list)
    for q in items:
        if q["subject"] == "영어" and q["number"] > 17:
            grouped[q["solution_sha256"]].append(q)
    for sha, questions in sorted(grouped.items()):
        if sha not in index:
            continue
        path = Path(index[sha])
        if hashlib.sha256(path.read_bytes()).hexdigest() != sha:
            raise ValueError("solution changed")
        pages = anchors(str(path), True)[0]
        text = "\n".join(pages)
        heads = list(INTENT.finditer(text))
        for q in questions:
            n = q["number"]
            found = [i for i, m in enumerate(heads) if int(m[1]) == n]
            if len(found) != 1 or found[0] + 1 >= len(heads):
                continue
            a, b = heads[found[0] : found[0] + 2]
            if int(b[1]) != n + 1 or n >= 41:
                continue
            out = labels(text[a.end() : b.start()], "어법" in q["item_type"])
            if out:
                yield q["question_id"], out


if __name__ == "__main__":
    index = {}
    for source in sys.argv[1:]:
        index.update(json.loads(Path(source).read_text()))
    items = [
        q
        for name in ("expanded", "held", "kice")
        for q in json.loads((DATA / "m9" / (name + ".json")).read_text())["items"]
    ]
    print(json.dumps(dict(extract(index, items)), ensure_ascii=False, sort_keys=True, indent=2))

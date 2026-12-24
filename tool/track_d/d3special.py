"""D3 supplements. D2 originals stay addressable at their original revision."""
import copy
from hashlib import sha256
import json
from pathlib import Path

from rules import CHECK, field, source

DATA = Path("data/track_d")
PRIVATE = Path.home() / "LegendStudy_Private/TrackD_20261224/d3special"
REV = "d-20261224.3"
FAQ_HASH = "4809a6bfbf79fd4dc4d7e15c1c1872e057202d8ac361f158a16a7f66b0b344e2"
POLICY = source("KAIST 2027 면접 범위와 교과 이수 평가 정책", [1],
                "https://admission.kaist.ac.kr/wz/api/board/52/2144/download/0",
                "1d9f0f50b1b01c84f88889c7a495765d9abaec313c27ebb07f34b15d8ce86001")
POLICY["published"] = "2025-09-04"
BOOK = source("KAIST 2027학년도 학사과정 모집요강 · 책자 PDF", [],
              "https://admission.kaist.ac.kr/wz/api/board/52/2223/download/0",
              "649b5a9b2cfd2a3740a79687cabcb85fef0a38226d2baa526eac30d7746b557d")
BOOK["published"] = "2026-04-30"


def dgist():
    # Web text evidence is a normalized extract, never a hash of the restricted PDF.
    pending, _ = json.loads((DATA / "special_pending.json").read_text())
    for track in pending["tracks"]:
        name = track["track"]
        exam = name == "수능우수자전형"
        src = source("DGIST 입학처 FAQ · 복수 지원과 제출 자료", [],
                     "https://www.dgist.ac.kr/bbs/BBSMSTR_000000000060/list.do", FAQ_HASH)
        src.update(hash_scope="official_html_text_extract", as_of="2026-12-24",
                   track_url=track["url"], index_url=pending["index"])
        if exam:
            note = "정시 군별 지원 제한에 포함되지 않아요. 다른 대학 수시 합격·등록 후에도 지원할 수 있어요."
        else:
            note = "수시 6회에 포함되지 않지만 DGIST 수시는 한 전형만 지원해요. 수능 성적은 반영하지 않아요."
            if name == "과학인재전형":
                note += " 이 전형에서만 수학·과학 성과를 보여 주는 포트폴리오 등 증빙을 받아요."
        yield dict(id="d3special-dgist27-" + track["url"].split("_")[-1].split(".")[0],
                   university=pending["university"], university_id=pending["university_id"],
                   campus=pending["campus"], year=2027, phase="정시" if exam else "수시",
                   track=name, scope="복수 지원 안내", mode="information", stage="faq",
                   revision=REV, complete=False, school=False, checks={}, fields=[], source=src,
                   note=note + " 입학처 공통 FAQ 기준이에요. 올해 자격과 모집인원은 모집요강을 확인하세요.")


def build():
    old = {r["id"]: r for r in json.loads((DATA / "special.json").read_text())}
    rows = list(dgist())

    def upgrade(key):
        item = copy.deepcopy(old["sp-" + key])
        item.update(supersedes=item["id"], id="d3special-" + key, revision=REV)
        rows.append(item)
        return item

    for key, pages in (("general", [21]), ("principal", [20]), ("creative", [19]),
                       ("equity", [23, 24]), ("semi", [27]), ("talent", [25, 26])):
        item = upgrade("kaist27-" + key)
        item["source"] = dict(BOOK, pages=pages + [34], course_policy=POLICY)
        item["note"] += " 수시 6회에는 포함되지 않아요. 특정 이수 과목에 점수를 따로 주지 않고 과목 선택과 학습 결과를 종합 평가해요."
        if key in ("equity", "semi", "talent"):
            ratio = "2.5" if key == "semi" else "2"
            method = ("특기 발표 5분과 영어 역량·적합성을 확인해요." if key == "talent" else
                      "면접에서 수학·과학·영어 역량과 적합성을 확인해요.")
            item["note"] = item["note"].replace("서류와 면접을 거쳐 선발해요.",
                    f"서류로 약 {ratio}배수를 뽑고 서류 40%·면접 60%를 반영해요. " + method)
        if key == "equity":
            item["note"] += " 농어촌 유형은 특목고 출신을 제외해요. 세부 유형별 기준과 증빙은 모집요강을 확인하세요."
        if key == "principal":
            item["note"] += " 학교 유형이 바뀌었다면 입학 당시 기준이에요. 학교장 추천 대상 입력은 9.14~18 18시까지예요."
        if key == "general":
            item["note"] += " 서류로 약 2.5배수를 선발해요. 수학·과학 면접은 2015 교육과정 고3 범위예요."

    for key, pages, ratio in (("general", [36], 6), ("principal", [38, 39], 5), ("equity", [40, 41], 5)):
        item = upgrade("gist27-" + key)
        item["source"]["pages"] += [35, *pages]
        item["note"] += (f" 수시 6회에는 포함되지 않아요. 학업·탐구 경험과 성장 가능성 등을 서류로 평가해 "
                         f"약 {ratio}배수를 선발해요. 면접에서 수학·과학적 사고와 소통·진학 의지를 확인해요.")
        if key == "principal":
            item["checks"]["principal"] = "접수일 기준 교당 2명 이내로 학교장 추천을 받았나요?"
            item["note"] += " 학교 유형은 입학 당시 기준이에요. 학교 담당 교사가 추천을 온라인으로 확인해요."
        if key == "equity":
            item["checks"]["category"] = "저소득·국가보훈 교육지원·군인 자녀·농어촌 중 하나의 요건과 증빙을 갖췄나요?"
            item["note"] += (" 군인 자녀는 접수 마감일 기준 의무복무 포함 20년 이상 복무가 필요해요."
                             " 농어촌은 중·고교 6년과 부모·본인 거주 또는 초·중·고 12년과 본인 거주를 연속해서 충족해야 해요."
                             " 인정 학교와 가족 예외는 40~41쪽을 확인하세요.")
        item["fields"] = [field(k, v, options=CHECK) for k, v in item["checks"].items()]

    for school in ("kaist", "gist", "unist"):
        item = upgrade(school + "27-sat")
        if school == "kaist":
            item["source"] = dict(BOOK, pages=[28, 34])
            item["note"] += " 정시 군 제한은 없지만 KAIST에 등록하려면 다른 대학 등록을 포기해야 해요."
        item.update(mode="d3special", science_weight=1.5 if school == "gist" else 1,
                    science_bonus=0.10 if school == "gist" else 0.05)
        item["fields"].append(field("table_ok", f"{school.upper()} 2027 공식 과탐 변환표에서 점수를 확인했나요?",
                                     options=["확인 전", "확인했어요"]))
        for i in (1, 2):
            if school != "gist":
                item["fields"].append(field(f"type{i}", f"과탐 {i} 수준", options=["Ⅰ", "Ⅱ"]))
            item["fields"].append(dict(field(f"converted{i}", f"과탐 {i} 대학 변환점수(가산 전)", 0, 200),
                                       step=0.0001))
        item["note"] += " 과탐은 해당 대학 공식 변환점수를 확인한 경우만 입력해요. 백분위나 수능 표준점수는 넣지 마세요."
    return rows


if __name__ == "__main__":
    for f, expected in (("dgist.json", FAQ_HASH), ("kaist2144.pdf", POLICY["sha256"]),
                        ("kaist2223.pdf", BOOK["sha256"])):
        assert sha256((PRIVATE / f).read_bytes()).hexdigest() == expected
    rules = build()
    assert len(rules) == len({r["id"] for r in rules})
    for rule in rules:
        assert len(rule["fields"]) == len({f["key"] for f in rule["fields"]})
    (DATA / "d3special.json").write_text(json.dumps(rules, ensure_ascii=False, indent=2) + "\n")

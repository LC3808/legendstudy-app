"""Build the private, pinned M9 projection. No source PDF or answer data is exported."""

from collections import Counter, defaultdict
from itertools import product
from pathlib import Path
from uuid import UUID
import csv
import json
import re

HERE = Path(__file__).resolve().parent
DATA = HERE.parents[2] / "data"
TAX = json.loads((DATA / "m9/taxonomy.json").read_text())
REV = TAX["revision"]
# Read-only registry check, 2026-12-23. A paper or solution is linked to a
# different exam_subject_id. Keep these out of the seed pending correction.
HELD = frozenset(
    [
        "aed34e78-3e99-5564-98a2-c6e2327b9657",
        "35fba480-f0dd-5f7a-aa9d-6d2dfddb08fb",
        "a1898707-a158-58a3-aadd-e1040170ddb2",
        "7dd4c869-b887-53e8-b883-1e1ff5f5c429",
    ]
)


def require(value, reason):
    if not value:
        raise ValueError(reason)


def school_cycle(year, grade):
    cohort = year - grade + 1
    return "2022" if cohort >= 2025 else "2015" if cohort >= 2018 else "이전"


def target():
    with (DATA / "historical/coverage.csv").open(encoding="utf-8-sig") as f:
        return {r["key"]: r for r in csv.DictReader(f)}


def classify_axes(q):
    axes = defaultdict(set)
    for key, axis in TAX["axes"].items():
        if key == "unit" and q.get("unit_is_concept"):
            continue
        values = q.get(key) or []
        for value in [values] if isinstance(values, str) else values:
            require(isinstance(value, str) and value.strip() == value and value, key)
            if axis == "개념" and (
                value == q["item_type"] or value in q.get("grammar_periods", [])
            ):
                continue
            axes[axis].add(value)
    # A passage-wide label is never inherited by all of its individual questions.
    for axis in ("분야", "갈래", "단원", "개념", "국어사"):
        for text in axes.get(axis, []):
            if text != q["item_type"]:
                axes["교차"].add(text + " × " + q["item_type"])
    for era, theme in product(axes.get("시대", []), axes.get("주제", [])):
        axes["교차"].add(era + " × " + theme)
    return {k: sorted(v) for k, v in axes.items() if v}


def affinity(q):
    """Equality tokens within one subject, curriculum, item type and revision."""
    a = q["axes"]
    subject = q["subject"]
    if (
        q.get("requires_audio")
        or q.get("playable") is False
        or (subject == "영어" and "듣기" in q["domain"])
    ):
        return []
    if q["domain"] == "문법" and not a.get("개념"):
        return []
    if subject == "한국사":
        return [
            [era, theme, c]
            for era, theme, c in product(a.get("시대", []), a.get("주제", []), q["concepts"])
        ]
    if subject == "국어" and q["domain"] in ("독서", "문학", "독서 이론"):
        axis = "갈래" if q["domain"] == "문학" else "분야"
        return [
            [q["domain"], label, skill]
            for label, skill in product(a.get(axis, []), a.get("평가 요소", [q["item_type"]]))
        ]
    if subject == "영어":
        return [[q["domain"], skill] for skill in a.get("평가 요소", q["concepts"])]
    # Unknown grammar period never matches explicit Middle Korean.
    return [[q["domain"], *a.get("국어사", []), q["unit"], c] for c in q["concepts"]]


def prepare(q, row):
    for key in (
        "question_id",
        "paper_id",
        "solution_id",
        "answer_key_version_id",
        "exam_id",
        "exam_subject_id",
    ):
        require(str(UUID(q[key])) == q[key], key)
    for part in ("paper", "solution"):
        require(re.fullmatch("[a-f0-9]{64}", q[part + "_sha256"]), part)
        require(q.get(part + "_page", 1) >= 1, "page")
    require(1 <= q["number"] <= int(row["answers"]) and q["points"] > 0, "points or number")
    year, grade = int(row["year"]), int(row["grade"])
    require(
        q.get("year", year) == year
        and q.get("grade", grade) == grade
        and q["curriculum"] == school_cycle(year, grade),
        "cohort",
    )
    require(
        q["verified"] is True
        and q["source"]
        and q["method"]
        and q["domain"]
        and q["item_type"]
        and q["unit"]
        and "짝수" not in q["variant"],
        "incomplete evidence",
    )
    require(
        not {"answer", "accepted_answers", "correct_answer", "answer_key"} & q.keys(), "answer leak"
    )
    if "paper_box" in q:
        left, top, right, bottom = q["paper_box"]
        require(
            q.get("paper_page") and 0 <= left < right <= 1 and 0 <= top < bottom <= 1,
            "invalid anchor",
        )
    q.update(year=year, grade=grade)
    q.setdefault("concepts", [])
    q["axes"] = classify_axes(q)
    q["affinity"] = sorted(set(" · ".join(x) for x in affinity(q)))
    return q


def catalog():
    rows = target()
    pilot, expanded = [
        json.loads((DATA / "m9" / name).read_text()) for name in ("verified.json", "expanded.json")
    ]
    require(expanded["revision"] == REV, "wrong revision")
    base = {q["question_id"]: dict(q, source_revision=pilot["revision"]) for q in pilot["items"]}
    seen = set()
    for q in expanded["items"]:
        i = q["question_id"]
        require(i not in seen, "duplicate classification")
        seen.add(i)
        if i in base:
            for k in (
                "exam_id",
                "exam_subject_id",
                "answer_key_version_id",
                "number",
                "points",
                "paper_sha256",
                "solution_sha256",
                "subject",
                "curriculum",
            ):
                require(base[i][k] == q[k], "conflict with pilot " + k)
        base[i] = dict(q, source_revision=expanded["revision"])
    result = [prepare(q, rows[q["answer_key_version_id"]]) for q in base.values()]
    return result


def eligible():
    return [q for q in catalog() if q["answer_key_version_id"] not in HELD]


def report(items):
    rows = target()
    total = defaultdict(Counter)
    used = defaultdict(Counter)
    for r in rows.values():
        for key in ("year", "grade", "subject"):
            total[key][r[key]] += int(r["answers"])
        total["cohort"][school_cycle(int(r["year"]), int(r["grade"]))] += int(r["answers"])
    groups = defaultdict(set)
    labels = defaultdict(set)
    counts = Counter()
    unique = set()
    for q in items:
        i = q["question_id"]
        require(i not in unique, "duplicate ID")
        unique.add(i)
        for key in ("year", "grade", "subject"):
            used[key][rows[q["answer_key_version_id"]][key]] += 1
        used["cohort"][q["curriculum"]] += 1
        for a, values in q["axes"].items():
            counts[a] += 1
            labels[a].update((q["subject"], q["curriculum"], v) for v in values)
        for token in q["affinity"]:
            groups[q["subject"], q["curriculum"], q["item_type"], token].add((i, q["exam_id"]))
    neighbours = defaultdict(set)
    for bucket in groups.values():
        for i, key in bucket:
            neighbours[i].update(j for j, other in bucket if key != other)
    per_subject = defaultdict(Counter)
    for q in items:
        s = per_subject[q["subject"]]
        s["questions"] += 1
        n = len(neighbours[q["question_id"]])
        s["endpoints"] += n
        for size in (1, 3, 5):
            s["eligible_" + str(size)] += int(n >= size)
    for values in per_subject.values():
        values["pairs"] = values.pop("endpoints") // 2
    count = sum(total["year"].values())
    require(count == 98030 and len(rows) == 3952, "target changed")
    return dict(
        revision=REV,
        target=count,
        included=len(items),
        outside_scope=count - len(items),
        by_subject=dict(sorted(per_subject.items())),
        by_dimension={k: {v: [n, used[k][v]] for v, n in c.items()} for k, c in total.items()},
        axes={k: [len(labels[k]), v] for k, v in counts.items()},
        groups=len({q["passage_group"] for q in items if q.get("passage_group")}),
        works=sum(bool(q.get("works")) for q in items),
        multiworks=sum(len(q.get("works", [])) > 1 for q in items),
        numeric=sum(q["answer_type"] == "numeric" for q in items),
        multi=sum(len(q["concepts"]) > 1 for q in items),
        positions={
            k: sum(bool(q.get(k)) for q in items)
            for k in (
                "paper_box",
                "paper_page",
                "solution_page",
                "passage_group",
                "passage_page",
                "fields",
                "genres",
            )
        },
        pairs=sum(map(len, neighbours.values())) // 2,
        eligible={k: sum(len(v) >= k for v in neighbours.values()) for k in (1, 3, 5)},
    )


if __name__ == "__main__":
    print(
        json.dumps(
            {"classified": report(catalog()), "candidate": report(eligible())},
            ensure_ascii=False,
            indent=2,
        )
    )

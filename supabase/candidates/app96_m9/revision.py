"""M9.3 private projection and reproducible reach counts. Size thresholds never mix tiers."""

from collections import Counter, defaultdict
from hashlib import sha256
import json
import re
from catalog import DATA, HELD, prepare, catalog, school_cycle, target, require
from integrated import annotate
from relations import edges, purpose

REV = "m9-20261223.3"
DIR = DATA / "m9"
FILES = ("verified", "expanded", "taxonomy", "links", "held", "kice", "english")


def read(name):
    return json.loads((DIR / (name + ".json")).read_text())


def pins():
    return {n: sha256((DIR / (n + ".json")).read_bytes()).hexdigest() for n in FILES}


def exam(row):
    if re.search("수능|대학수학능력", row["title"]):
        return "수능"
    if re.search("모의평가|모평", row["title"]):
        return "평가원 " + str(int(row["exam"][4:6])) + "월"
    require(re.search("학평|학력평가", row["title"]), "unknown exam")
    return "고" + row["grade"] + " 학평"


def items_v3():
    rows = target()
    base = catalog()
    known = {q["question_id"]: q for q in base}
    for name in ("held", "kice"):
        data = read(name)
        require(data["revision"] == REV, "revision mismatch")
        for q in data["items"]:
            k = q["answer_key_version_id"]
            r = rows[k]
            require(
                q["question_id"] not in known
                and q["subject"] == r["subject"]
                and q["variant"] == r["variant"],
                "duplicate or key mismatch",
            )
            require(
                int(r["year"]) >= 2015 and (name == "held") == ("학평" in exam(r)),
                "exam",
            )
            require(
                not q.get("requires_audio") and (q["subject"] != "영어" or q["number"] > 17),
                "audio",
            )
            q["source_revision"] = REV
            known[q["question_id"]] = prepare(q, r)
    for add in (read("held").get("enrichments", {}), read("english")):
        for key, patch in add.items():
            q = known[key]
            require(
                not (q.keys() & patch.keys())
                or all(
                    q[k] == patch[k] or isinstance(q[k], list) and set(q[k]) <= set(patch[k])
                    for k in q.keys() & patch.keys()
                ),
                "destructive enrichment",
            )
            old = q["affinity"]
            q.update(patch)
            prepare(q, rows[q["answer_key_version_id"]])
            q["affinity"] = sorted(set(old + q["affinity"]))
    links = read("links")
    require(HELD <= links.keys(), "missing repair")
    for q in known.values():
        k = q["answer_key_version_id"]
        if k in links:
            for key, val in links[k].items():
                if key in ("paper_subject_id", "solution_subject_id"):
                    q[key] = val
                else:
                    require(q[key] == val, "resource scope drift")
            q["link_revision"] = REV
        if codes := annotate(q):
            q["verified_units"] = sorted({u for u, _, _ in codes})
            q["verified_topics"] = sorted({t for _, t, _ in codes})
        for field, axis in [
            ("subfields", "세부 분야"),
            ("grammar_concepts", "개념"),
            ("verified_units", "단원"),
            ("verified_topics", "개념"),
        ]:
            if q.get(field):
                a = q["axes"]
                a[axis] = sorted(set(a.get(axis, []) + q[field]))
                a["교차"] = sorted(
                    set(a.get("교차", []) + [v + " × " + q["item_type"] for v in q[field]])
                )
        if not exam(rows[k]).endswith("학평"):
            q["academic_year"] = q["year"] + 1
        q["purposes"] = {t: purpose(q, t) for t in "ABC"}
    return list(known.values())


def report(items, links, revision=REV, legacy=None):
    rows = target()
    coverage = defaultdict(lambda: defaultdict(lambda: [0, 0]))

    def count(row, n, index):
        for axis, key in (
            ("시행 연도", row["year"]),
            ("시험", exam(row)),
            ("과목", row["subject"]),
            ("교육과정", school_cycle(int(row["year"]), int(row["grade"]))),
        ):
            coverage[axis][key][index] += n

    for r in rows.values():
        count(r, int(r["answers"]), 1)
    axes = defaultdict(lambda: defaultdict(Counter))
    incidence = defaultdict(Counter)
    exam_counts = defaultdict(Counter)
    for q in items:
        row = rows[q["answer_key_version_id"]]
        count(row, 1, 0)
        exam_counts[exam(row)][row["year"]] += 1
        for k, values in q["axes"].items():
            if k != "교차":
                axes[q["subject"]][k].update(values)
        for label in (q["subject"], "전체"):
            c = incidence[label]
            c["items"] += 1
            c["new"] += q["source_revision"] == revision
            c["repaired"] += q["answer_key_version_id"] in HELD and q["source_revision"] < REV
            c["mapped"] += bool(q.get("link_revision"))
            for k in (
                "paper_box",
                "paper_page",
                "solution_box",
                "solution_page",
                "passage_group",
                "passage_page",
                "fields",
                "subfields",
                "genres",
                "grammar_concepts",
                "works",
            ):
                c[k] += bool(q.get(k))
            c["multi_concept"] += len(q["concepts"]) > 1
            c["multi_work"] += len(q.get("works", [])) > 1
    degrees = defaultdict(Counter)
    earlier = Counter()
    for i, j, t, _, _ in links:
        for key in (i, j):
            degrees[key][t] += 1
        if (
            t == "A"
            and (legacy is None or (i, j) in legacy)
            and all(
                items[x]["source_revision"] < REV and items[x]["answer_key_version_id"] not in HELD
                for x in (i, j)
            )
        ):
            earlier.update([i, j])
    reach = defaultdict(lambda: defaultdict(Counter))
    for i, q in enumerate(items):
        for label in (q["subject"], "전체"):
            for t in ("A", "B", "C", "any"):
                c = reach[label][t]
                n = degrees[i][t] if t != "any" else max(degrees[i].values(), default=0)
                for threshold in (1, 3, 5):
                    c[str(threshold)] += n >= threshold
                c["pairs"] += n if t != "any" else sum(degrees[i].values())
    for groups in reach.values():
        for c in groups.values():
            require(c["pairs"] % 2 == 0, "asymmetry")
            c["pairs"] //= 2
    for g in coverage.values():
        for pair in g.values():
            pair.append(round(100 * pair[0] / pair[1], 2))
    require(
        sum(earlier.values()) == 21810
        and [sum(n >= v for n in earlier.values()) for v in (1, 3, 5)] == [2878, 1513, 957],
        "legacy reach drift",
    )
    return dict(
        revision=revision,
        sha256=pins(),
        classified=len(items),
        candidate=len(items),
        coverage_format=["분류", "등록 채점 문항", "%"],
        coverage=coverage,
        exam_by_year=exam_counts,
        incidence=incidence,
        reach=reach,
        legacy_A_pairs=sum(earlier.values()) // 2,
        legacy_A_starts=[sum(n >= v for n in earlier.values()) for v in (1, 3, 5)],
        passage_groups=len({q["passage_group"] for q in items if q.get("passage_group")}),
        labels=axes,
    )


if __name__ == "__main__":
    items = items_v3()
    print(json.dumps(report(items, edges(items)), ensure_ascii=False, sort_keys=True, indent=2))

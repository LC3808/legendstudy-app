"""Offline delta, only previously unresolved items on explicitly linked papers.

python3 -B -m tool.m9_extra <private-sha-path-index.json> [...] > data/m9/extra.json
The indexes locate existing authorized PDFs, never establish their identity.
"""

from collections import Counter
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import sys

from . import m9_held as held, m9_extra_topics as extra, m9_kice as kice
from .m9_held import base, topics


def record(k, q, p, s, label, sol_page, sol_box, phrase, positions, group, national):
    year, grade = int(k["year"]), int(k["grade"])
    label.update(
        question_id=q["question_id"],
        exam_id=p["post"],
        exam_subject_id=k["exam_subject_id"],
        answer_key_version_id=k["id"],
        number=q["question_number"],
        subject=k["subject"],
        curriculum="2022" if year - grade >= 2024 else "2015",
        source=s["source_url"],
        method="official_intent_v4"
        if national
        else "kice_ebs_intent_v2"
        if k["subject"] == "수학"
        else "kice_explanation_heading_v2",
        verified=True,
        points=float(q["points"]),
        paper_id=p["id"],
        solution_id=s["id"],
        variant=k["paper_variant"],
        solution_page=sol_page,
        solution_sha256=s["sha256"],
        paper_sha256=p["sha256"],
        year=year,
        grade=grade,
        month=int(p["exam_month"]),
        exam_type=p["exam_type"],
        answer_type=q["answer_type"],
        intent_sha256=hashlib.sha256(phrase.encode()).hexdigest(),
    )
    if not national:
        label["academic_year"] = year + 1
    if sol_box:
        label["solution_box"] = sol_box
    if len(positions) == 1:
        page, box, _ = positions[0]
        label["paper_page"] = page
        if box:
            label["paper_box"] = box
    if group:
        lo, hi, start = group
        label.update(passage_group=f"{p['id']}/{lo}-{hi}", passage_page=start)
    return label


def kice_context(group, text):
    if not group:
        return "", [], {}
    lo, hi, _ = group
    # The area and genre are frequently split across a line break.
    heads = re.findall(rf"\[{lo}\s*[~～∼-]\s*{hi}\]\s*([^\[]{{1,100}})", text)
    head = "".join(topics.clean(h.split("지문해설")[0]).split("‘")[0] for h in heads)
    if "문학" in head or "갈래복합" in head:
        genres = [name for name in kice.GENRES if name in head]
        if "갈래복합" in head:
            genres = ["복합 갈래"]
        if not genres and "고전산문" in head:
            desc = re.search(
                rf"\[{lo}[~～∼-]{hi}\]고전산문[^\[]{{1,100}}?지문해설([^\[]{{1,250}})",
                topics.clean(text),
            )
            if desc and "소설" in desc[1] and "판소리" not in desc[1]:
                genres = ["고전소설"]
        return "문학", genres, {}
    if "독서" in head or "주제통합" in head:
        fields = [name for name in topics.SUBFIELDS if name in head]
        if "독서이론" in head:
            fields = ["독서 이론"]
        elif not fields and "주제통합" in head:
            fields = ["복합 분야"]
        return "독서", fields, {}
    return "", [], {}


def evaluation(files, prior, pdf):
    keys, qs = kice.key_rows()
    approved = {
        (r["answer_key_version_id"], r["paper_sha256"], r["solution_sha256"])
        for r in prior.values()
    }
    for k, p, s in kice.pairs(keys, files):
        sub = k["subject"]
        if sub not in kice.COMMON or (k["id"], p["sha256"], s["sha256"]) not in approved:
            continue
        pending = [
            q
            for q in qs[k["id"]]
            if q["question_id"] not in prior and kice.keep(k, q["question_number"])
        ]
        if not pending:
            continue
        pp, pn, ranges = pdf(p["sha256"])
        sp, sn, _ = pdf(s["sha256"])
        text = "\n".join(sp)
        choice = k["paper_variant"].split(" · ")[0]
        intent = kice.explanations(sub, sp, sn, choice)
        for q in pending:
            n = q["question_number"]
            if n not in intent:
                continue
            elective = n > kice.COMMON[sub][0]

            def applicable(page):
                return not elective or "(" + kice.compact(choice) + ")" in kice.compact(
                    pp[page - 1]
                )

            positions = [x for x in pn.get(n, []) if applicable(x[0])]
            if len(positions) != 1:
                continue
            page, box, phrase = intent[n]
            group = None
            if sub == "국어":
                group = base.association([g for g in ranges if applicable(g[2])], n, sub, pp)
                if elective:
                    if choice != "언어와 매체" or n > 39:
                        continue
                    label = extra.korean(phrase, ("", [], {}), grammar_only=True)
                else:
                    context = kice_context(group, text)
                    if not context[1]:
                        continue
                    label = extra.korean(phrase, context)
            else:
                label = extra.math(phrase, choice if elective else None, kice_exam=True)
            if label:
                yield record(k, q, p, s, label, page, box, phrase, positions, group, False)


def national(files, prior, pdf, audit):
    for k, qs, p, s, _, path, old in held.jobs(files):
        sub = k["subject"]
        if sub == "영어":
            continue
        pending = [q for q in qs if q["question_id"] not in prior]
        if not pending:
            continue
        if old:
            base.require(
                all(
                    (r["paper_sha256"], r["solution_sha256"]) == (p["sha256"], s["sha256"])
                    for r in old.values()
                ),
                "approved pairing drift",
            )
        sp, sn, _ = pdf(s["sha256"], True)
        sections = held.scope(k, qs, sp, path, bool(old))
        if not sections:
            audit["key", "held"] += len(pending)
            continue
        pp, pn, ranges = pdf(p["sha256"])
        text = "\n".join(sp)
        intents = held.phrases(sp, sections)
        for q in pending:
            n = q["question_number"]
            # Hold ambiguous paper numbers and mirrored national common sections.
            if len(intents[n]) != 1 or intents[n][0][2] != (n, n):
                audit["none", "held"] += 1
                continue
            if len(pn.get(n, [])) != 1 or (str(k["grade"]) == "3" and not kice.keep(k, n)):
                audit["rule", "held"] += 1
                continue
            page, phrase, _ = intents[n][0]
            group = base.association(ranges, n, sub, pp)
            if sub == "국어":
                context = extra.passage(group, pp, text) if group else ("", [], {})
                label = extra.korean(phrase, context)
            elif sub == "수학":
                label = extra.math(phrase)
            else:
                label = extra.inquiry(sub, phrase)
            if not label:
                audit["rule", "held"] += 1
                continue
            boxes = [box for j, box, _ in sn.get(n, []) if j == page and box]
            audit["rule", "added"] += 1
            yield record(
                k,
                q,
                p,
                s,
                label,
                page,
                boxes[0] if len(boxes) == 1 else None,
                phrase,
                pn.get(n, []),
                group,
                True,
            )


def build(files):
    @lru_cache(maxsize=8)
    def pdf(sha, mark=False):
        path = Path(files[sha])
        base.require(base.digest(path) == sha, "PDF changed")
        return base.anchors(str(path), mark)

    prior = {
        r["question_id"]: r
        for name in ("expanded", "held", "kice")
        for r in base.read(base.DATA / f"m9/{name}.json")["items"]
    }
    audit = Counter()
    items = [*national(files, prior, pdf, audit), *evaluation(files, prior, pdf)]
    ids = {q["question_id"] for q in items}
    base.require(
        items and len(ids) == len(items) and not ids.intersection(prior),
        "missing or duplicate delta",
    )
    print(audit, Counter((x["exam_type"], x["year"], x["subject"]) for x in items), file=sys.stderr)
    return items


if __name__ == "__main__":
    files = {}
    for arg in sys.argv[1:]:
        files.update(base.read(Path(arg)))
    rows = build(files)
    print('{"revision":"m9-20261223.4","items":[')
    print(
        ",\n".join(
            json.dumps(row, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
            for row in rows
        )
    )
    print('],"enrichments":{}}')

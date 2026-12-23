"""Extend only missing inquiry items on previously verified KICE papers.
Run python3 -m tool.m9_inquiry <private-sha-path-index.json> >data/m9/inquiry.json
"""

import json
from pathlib import Path
import re
import sys
from . import m9_kice as base, m9_extra as delta


def build(files):
    keys, questions = base.key_rows()
    verified = json.loads((base.DATA / "m9/kice.json").read_text())["items"]
    prior = {q["question_id"] for q in verified}
    pairs = {
        (q["answer_key_version_id"], q["paper_sha256"], q["solution_sha256"])
        for q in verified
    }
    for k, p, s in base.pairs(keys, files):
        subject = k["subject"]
        if (
            subject in ("영어", "국어", "수학")
            or (k["id"], p["sha256"], s["sha256"]) not in pairs
        ):
            continue
        pending = [q for q in questions[k["id"]] if q["question_id"] not in prior]
        if not pending:
            continue
        for r in (p, s):
            base.require(
                base.digest(Path(files[r["sha256"]])) == r["sha256"], "PDF drift"
            )
        pp, pn, _ = base.anchors(files[p["sha256"]], False)
        sp, sn, _ = base.anchors(files[s["sha256"]], False)
        headings = base.explanations(subject, sp, sn)
        for q in pending:
            n = q["question_number"]
            if n not in headings or len(pn.get(n, [])) != 1:
                continue
            page, box, phrase = headings[n]
            if not box:
                continue
            fragments = re.split(rf"(?<!\S){n}\.(?!\d)", pp[pn[n][0][0] - 1])
            if len(fragments) != 2:
                continue
            stem = base.compact(re.split(r"(?<!\S)\d{1,2}\.(?!\d)|①", fragments[1])[0])
            kind = next(
                (
                    label
                    for pattern, label in (
                        ("실험", "실험 분석"),
                        ("그래프", "그래프 해석"),
                        ("사례", "사례 적용"),
                        ("자료|표는|그림은", "자료 분석"),
                    )
                    if re.search(pattern, stem)
                ),
                None,
            )
            if not kind:
                continue
            if subject.rstrip("ⅠⅡ") in base.SCIENCE:
                label = base.inquiry(subject, phrase, stem.replace("그림은", "자료는"))
            else:
                term = re.sub(r"(?:의 )?(?:이해|분석|비교|파악)$", "", phrase).strip()
                label = delta.extra.inquiry(subject, term + " 이해하기")
            if not label:
                continue
            label.update(item_type=kind, skills=[kind])
            yield delta.record(k, q, p, s, label, page, box, phrase, pn[n], None, False)


if __name__ == "__main__":
    items = build(json.loads(Path(sys.argv[1]).read_text()))
    print('{"revision":"m9-20261223.4","items":[')
    print(
        ",\n".join(
            json.dumps(t, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
            for t in items
        )
    )
    print("]}")

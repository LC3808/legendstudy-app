"""Reuse the pinned M9.3 seed as data only. Never execute the previous installer."""

from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import sys
from catalog import prepare, require, target
from integrated import annotate
from relations import edges, purpose
from revision import DIR, read, report, exam

REV = "m9-20261223.4"
BASE = "50408a38a948592ad2a5d65efe944133d2acf94855558c1522c720b76204e9e7"
INPUTS = ("listen", "extra", "special", "inquiry")


def pinned(path):
    raw = Path(path).read_bytes()
    require(sha256(raw).hexdigest() == BASE, "expected original M9.3 package")
    items, links, ids = [], [], {}
    for line in raw.splitlines():
        if not line.startswith(b"select 'm9-20261223.3',(q->>"):
            continue
        data = json.loads(
            line.split(b"jsonb_array_elements('", 1)[1]
            .rsplit(b"'::jsonb)", 1)[0]
            .replace(b"''", b"'")
        )
        if isinstance(data[0], dict):
            for q in data:
                ids[q["question_id"]] = len(items)
                items.append(q)
        else:
            for a, b in zip(data[::2], data[1::2]):
                require(a[:3] == [b[1], b[0], b[2]], "link order")
                links.append((ids[a[0]], ids[a[1]], a[2], a[3], b[3]))
    require(len(items) == 15139 and len(links) == 191384, "base scope")
    return items, links, ids


def enrich(q, row, mapping):
    key = q["answer_key_version_id"]
    if key in mapping:
        for k, v in mapping[key].items():
            if k in ("paper_subject_id", "solution_subject_id"):
                q[k] = v
            else:
                require(q[k] == v, "mapping drift")
        q.setdefault("link_revision", REV)
    if not exam(row).endswith("학평"):
        q["academic_year"] = q["year"] + 1
    old = q.get("affinity", [])
    prepare(q, row)
    q["affinity"] = sorted(set(old + q["affinity"]))
    if codes := annotate(q):
        q["verified_units"] = sorted({u for u, _, _ in codes})
        q["verified_topics"] = sorted({t for _, t, _ in codes})
    axes = q["axes"]
    for field, axis in (
        ("subfields", "세부 분야"),
        ("grammar_concepts", "개념"),
        ("verified_units", "단원"),
        ("verified_topics", "개념"),
    ):
        if q.get(field):
            axes[axis] = sorted(set(axes.get(axis, []) + q[field]))
            axes["교차"] = sorted(
                set(
                    axes.get("교차", [])
                    + [v + " × " + q["item_type"] for v in q[field]]
                )
            )
    q["purposes"] = {t: purpose(q, t) for t in "ABC"}


def compile_delta(path):
    items, links, ids = pinned(path)
    existing = {(i, j) for i, j, *_ in links}
    rows = target()
    mapping = read("links")
    changed = set()
    for name in INPUTS:
        data = read(name)
        require(data["revision"] == REV, "input revision")
        for q in data["items"]:
            row = rows[q["answer_key_version_id"]]
            uid = q["question_id"]
            require(
                uid not in ids
                and q["subject"] == row["subject"]
                and q["variant"] == row["variant"],
                "identity",
            )
            audio = q["subject"] == "영어" and q["number"] <= 17
            require(
                audio == q.get("requires_audio", False)
                and audio != q.get("playable", True),
                "audio contract",
            )
            q["source_revision"] = REV
            ids[uid] = len(items)
            changed.add(len(items))
            items.append(q)
        for uid, patch in data.get("enrichments", {}).items():
            q = items[ids[uid]]
            require(
                set(patch)
                <= {"enrichment_sha256", "fields", "subfields", "grammar_concepts"},
                "patch scope",
            )
            for field, v in patch.items():
                if field == "enrichment_sha256":
                    q["v4_evidence"] = v
                else:
                    q[field] = sorted(set(q.get(field, []) + v))
            changed.add(ids[uid])
    for i in sorted(changed):
        q = items[i]
        enrich(q, rows[q["answer_key_version_id"]], mapping)
    for q in items:
        if q["subject"] == "영어":
            q["purposes"]["C"] = "같은 분야의 다른 유형 연습"
    delta = list(edges(items, changed, existing))
    links.extend(delta)
    manifest = report(items, links, REV, existing)
    manifest.update(
        base_package=BASE,
        added_pairs=Counter(t for _, _, t, _, _ in delta),
        enriched=len(changed) - (len(items) - 15139),
        analysis_only=sum(q.get("playable") is False for q in items),
        keys=len({q["answer_key_version_id"] for q in items}),
        pdfs=len({q[k] for q in items for k in ("paper_id", "solution_id")}),
    )
    manifest["sha256"].update(
        {n: sha256((DIR / (n + ".json")).read_bytes()).hexdigest() for n in INPUTS}
    )
    return items, links, manifest


if __name__ == "__main__":
    print(
        json.dumps(
            compile_delta(sys.argv[1])[2], ensure_ascii=False, sort_keys=True, indent=2
        )
    )

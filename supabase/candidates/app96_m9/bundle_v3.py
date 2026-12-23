"""Fresh M9.3 QA installation after APP96. Prints SQL only. Never combine with bundle.py."""

import json
import sys
from decimal import Decimal
from hashlib import sha256

from catalog import HERE, require
from revision import REV, items_v3, read, pins, edges

sys.path.insert(0, str(HERE.parents[2]))
from tool.m9_kice import key_rows  # noqa: E402


def answer_digest(items, rows):
    ids = {q["question_id"] for q in items}
    lines = []
    for qs in rows.values():
        for q in qs:
            if q["question_id"] in ids:
                require(not q["all_credit"] and len(q["accepted_answers"]) == 1, "ungradable")
                lines.append(
                    "|".join(
                        (
                            q["question_id"],
                            q["answer_type"],
                            str(q["accepted_answers"][0]),
                            str(int(Decimal(q["points"]) * 100)),
                        )
                    )
                )
    require(len(lines) == len(ids), "answer scope")
    return sha256("\n".join(sorted(lines)).encode()).hexdigest()


def chunks(items, size):
    for i in range(0, len(items), size):
        yield json.dumps(items[i : i + size], ensure_ascii=False, separators=(",", ":")).replace(
            "'", "''"
        )


def build():
    manifest = read("coverage_v3")
    require(pins() == manifest["sha256"] and manifest["revision"] == REV, "revision drift")
    items = items_v3()
    require(len(items) == manifest["candidate"], "scope")
    links = []
    for i, j, t, ab, ba in edges(items):
        a, b = items[i]["question_id"], items[j]["question_id"]
        links.extend([[a, b, t, ab], [b, a, t, ba]])
    require(len(links) == 2 * manifest["reach"]["전체"]["any"]["pairs"], "link scope")
    base = (HERE / "candidate.sql").read_text()
    require(base.count("begin;") == 1 and base.rstrip().endswith("commit;"), "transaction changed")
    yield "begin;"
    yield (HERE / "preflight.sql").read_text()
    yield (HERE / "v3/preflight.sql").read_text()
    yield base.split("begin;", 1)[1].rsplit("commit;", 1)[0]
    yield (HERE / "v3/plus.sql").read_text()
    for raw in chunks(items, 100):
        yield f"""insert into app96_private.m9_tags(revision,question_id,tag,active)
select '{REV}',(q->>'question_id')::uuid,q,true from jsonb_array_elements('{raw}'::jsonb) q;"""
    for raw in chunks(links, 1000):
        yield f"""insert into app96_private.m9_links
select '{REV}',(q->>0)::uuid,(q->>1)::uuid,q->>2,q->>3 from jsonb_array_elements('{raw}'::jsonb) q;"""
    yield "analyze app96_private.m9_tags; analyze app96_private.m9_links;"
    yield (
        (HERE / "v3/postflight.sql")
        .read_text()
        .replace("@COUNT@", str(len(items)))
        .replace("@LINKS@", str(len(links)))
        .replace("@DIGEST@", answer_digest(items, key_rows()[1]))
    )
    yield "commit;"


if __name__ == "__main__":
    print("\n".join(build()))

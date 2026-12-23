"""Fresh QA only. python3 bundle_v4.py /private/path/to/pinned_v3.sql > install.sql"""

import sys
from catalog import HERE, require
from bundle_v3 import answer_digest, chunks, key_rows
from revision import read
from revision_v4 import REV, compile_delta


def build(compiled):
    items, pairs, manifest = compiled
    require(manifest == read("coverage_v4"), "manifest drift")
    links = []
    for i, j, t, ab, ba in pairs:
        a, b = items[i]["question_id"], items[j]["question_id"]
        links.extend([[a, b, t, ab], [b, a, t, ba]])
    require(len(links) == 2 * manifest["reach"]["전체"]["any"]["pairs"], "link scope")
    base = (HERE / "candidate.sql").read_text()
    require(
        base.count("begin;") == 1 and base.rstrip().endswith("commit;"),
        "transaction changed",
    )
    yield "begin;"
    yield (HERE / "preflight.sql").read_text()
    yield (HERE / "v3/preflight.sql").read_text().replace("M9.3", "M9.4")
    yield base.split("begin;", 1)[1].rsplit("commit;", 1)[0]
    yield (HERE / "v4/plus.sql").read_text()
    for raw in chunks(items, 100):
        yield f"""insert into app96_private.m9_tags(revision,question_id,tag,active)
select '{REV}',(q->>'question_id')::uuid,q,true from jsonb_array_elements('{raw}'::jsonb) q;"""
    for raw in chunks(links, 1000):
        yield f"""insert into app96_private.m9_links
select '{REV}',(q->>0)::uuid,(q->>1)::uuid,q->>2,q->>3 from jsonb_array_elements('{raw}'::jsonb) q;"""
    yield "analyze app96_private.m9_tags; analyze app96_private.m9_links;"
    yield (
        (HERE / "v4/postflight.sql")
        .read_text()
        .replace("@COUNT@", str(len(items)))
        .replace("@LINKS@", str(len(links)))
        .replace("@DIGEST@", answer_digest(items, key_rows()[1]))
    )
    yield "commit;"


if __name__ == "__main__":
    print("\n".join(build(compile_delta(sys.argv[1]))))

"""Print the fresh, atomic QA candidate after app96. Does not connect to a DB."""

import json
from hashlib import sha256

from catalog import DATA, HERE, REV, eligible, require
from seed import DIGEST

EXPANSION = "943bf17e46bd764ec5f528bf82a10c46ac42e28e025132e4026c335efcd2f49c"


def build():
    for name, pin in [
        ("verified", DIGEST),
        ("expanded", EXPANSION),
        ("taxonomy", "f7e18da8a1c96d46da1560f234f9593b029fb18384db24fc932fd26b55f67e8e"),
    ]:
        require(
            sha256((DATA / "m9" / (name + ".json")).read_bytes()).hexdigest() == pin,
            "revision drift",
        )
    items = eligible()
    require(len(items) == 4788, "wrong active count")
    base = (HERE / "candidate.sql").read_text()
    require(base.count("begin;") == 1 and base.rstrip().endswith("commit;"), "transaction changed")
    yield "begin;"
    yield (HERE / "preflight.sql").read_text()
    yield base.split("begin;", 1)[1].rsplit("commit;", 1)[0]
    yield (HERE / "plus.sql").read_text()
    for start in range(0, len(items), 100):
        raw = json.dumps(
            items[start : start + 100], ensure_ascii=False, separators=(",", ":")
        ).replace("'", "''")
        yield f"""insert into app96_private.m9_tags(revision,question_id,tag,active)
select '{REV}',(q->>'question_id')::uuid,q,true from jsonb_array_elements('{raw}'::jsonb) q;"""
    yield "analyze app96_private.m9_tags;"
    yield (HERE / "postflight.sql").read_text()
    yield "commit;"


if __name__ == "__main__":
    print("\n".join(build()))

"""Emit focused transaction-only D3 checks for an isolated D2 database."""
import json
from d3special import build, DATA

rules = build()
assert rules == json.loads((DATA / "d3special.json").read_text())
rows = {r["id"].removeprefix("d3special-"): r for r in rules}


def literal(value):
    return "'" + json.dumps(value, ensure_ascii=False).replace("'", "''") + "'::jsonb"


def check(name, values, expected, function="d3special", omit=None):
    rule = rows[name]
    assert set(values) <= {f["key"] for f in rule["fields"]}
    extra = "" if not omit else " or (actual->'parts') ? '" + omit + "'"
    print(f"""do $$ declare actual jsonb;
    begin actual:=app96_private.{function}({literal(rule)},{literal(values)});
    if (actual @> {literal(expected)}) is not true{extra} then
      raise exception 'D3 special {name} failed %',actual;
    end if; end $$;""")


print("begin;")
for name, rule in rows.items():
    if rule["stage"] == "faq":
        assert not rule["checks"] and not rule["fields"] and not rule["complete"]
        check(name, {}, dict(status="university"), "d2_check")
    else:
        check(name, {}, dict(status="unknown"), "d2_check")
        check(name, {next(iter(rule["checks"])): 2}, dict(status="unmet"), "d2_check")
        check(name, dict.fromkeys(rule["checks"], 1), dict(status="met"), "d2_check")

# Synthetic converted marks for isolated arithmetic only, never a lookup fixture.
base = dict(table_ok=1, subjects_ok=1, sat=1, converted1=60, type1=1, converted2=70, type2=0)
a = "과탐 1 가산점(가중 전)"
w = "과탐 1 가중점수(가산 포함)"
w2 = "과탐 2 가중점수(가산 포함)"
for key in ("kaist27-sat", "unist27-sat", "gist27-sat"):
    for guard in ("table_ok", "sat", "subjects_ok"):
        check(key, dict(base, **{guard: 0}), dict(score=None), omit=w)
    check(key, dict(table_ok=1, subjects_ok=1, sat=1, converted1=60), dict(score=None), omit=w)
    if key == "gist27-sat":
        check(key, dict(base, g_inq1=3, g_inq2=3, g_math=4, math=130),
              dict(score=None, parts={a: 6, w: 99, w2: 105, "과탐 1 감점": 0, "과탐 2 감점": -4,
                                     "수학 감점": -5, "수학": 195}))
        check(key, dict(base, g_inq1=4, g_inq2=2), dict(score=None, parts={"과탐 1 감점": -5, "과탐 2 감점": 0}))
    else:
        check(key, base, dict(score=None, parts={a: 3, w: 63, w2: 70}))
        check(key, dict(base, converted1=60.1234, converted2=0), dict(score=None, parts={w: 63.12957, w2: 0}))
print("rollback;")

"""Emit isolated PostgreSQL checks using synthetic inputs and independent expected values."""
import json
import os
from hashlib import sha256
from pathlib import Path

rules = json.loads(Path("data/track_d/d3edu.json").read_text())
by_id = {r["id"][6:]: r for r in rules}
assert len(rules) == len(by_id)
assert len({r["university_id"] for r in rules}) == 5


# Optional offline provenance check. The two ratios-only rows reuse the frozen
# Track C portal record. University originals are never bundled with tests.
if os.environ.get("D3EDU_ORIGINALS"):
    archive = Path(os.environ["D3EDU_ORIGINALS"])
    hashes = {sha256(p.read_bytes()).hexdigest() for p in archive.iterdir()
              if p.suffix.lower() in {".pdf", ".hwp"}}
    for rule in rules:
        src = rule["source"]
        if src["url"].startswith("https://m.adiga.kr/"):
            assert src["sha256"] == "1652f182636ba39a9ab2ccb39da16ba383486fcfca68ea14298e27f5b1536a19"
        else:
            assert src["sha256"] in hashes, rule["id"]


def literal(data):
    return "'" + json.dumps(data, ensure_ascii=False).replace("'", "''") + "'::jsonb"


def case(name, values, expected, function="d3edu"):
    rule = by_id[name]
    assert values.keys() <= {f["key"] for f in rule["fields"]}
    print(f"""do $$ declare got jsonb;
begin
 got := app96_private.{function}({literal(rule)}, {literal(values)});
 if (got @> {literal(expected)}) is not true then
  raise exception 'D3 edu {name} %', got;
 end if;
end $$;""")


print("begin;")
for name, rule in by_id.items():
    assert rule["stage"] == ("guide" if rule["year"] == 2027 else "plan")
    assert len(rule["source"]["sha256"]) == 64 and rule["source"]["pages"]
    if rule["checks"]:
        case(name, {}, dict(status="unknown"), "d2_check")
        case(name, dict.fromkeys(rule["checks"], 1), dict(status="met"), "d2_check")
        for key in rule["checks"]:
            case(name, {key: 2}, dict(status="unmet"), "d2_check")
    if rule["mode"] == "d3edu":
        case(name, {}, dict(score=None, parts={}))

# One odd inquiry sum tests averaging and rounding at .005.
p = dict(ko=90, math=80, inq1=81, inq2=84, english=2)
for y in (27, 28):
    case(f"c{y}-general", p, dict(score=699))
    case(f"j{y}-general", p, dict(score=770.63 if y == 27 else 770.625))
    case(f"j{y}-general", dict(p, english=9, ko=0, math=0, inq1=0, inq2=0), dict(score=0))
    case(f"c{y}-general", {k: v for k, v in p.items() if k != "inq2"}, dict(score=None))
for grade, bonus in enumerate((2, 2, 1.75, 1.75, 1.5, 1.5, 1, 1, 0), 1):
    case("g27-general", dict(p, history=grade), dict(score=328.13 + bonus))
    case("g28-general", dict(english=2, history=grade),
         dict(score=None, parts={"영어 환산점수": 190, "한국사 가산점": bonus}))
case("x27-general", dict(p, history=3), dict(score=872.75))
case("x27-general", dict(ko=100, math=100, inq1=100, inq2=100, english=1, history=1),
     dict(score=1002))
d = dict(p, ko_max=150, math_max=160, inq1_max=90, inq2_max=96)
case("d27-general", d, dict(score=None))
case("d27-general", dict(d, attendance=2), dict(score=702.5))
case("d27-general", dict(d, attendance=2, math_max=79), dict(score=None))
case("d27-general", dict(d, attendance=1, late=3), dict(score=None))
for late, expected in [(2, 700.5), (3, 699.5), (6, 698.5)]:
    case("d27-general", dict(d, attendance=1, absences=2, late=late), dict(score=expected))
# Maximum base score and bonus are independent. No normalization to 100%.
pmax = dict(ko=100, math=100, inq1=100, inq2=100, english=1)
for y in (27, 28):
    case(f"c{y}-general", pmax, dict(score=800))
    case(f"j{y}-general", pmax, dict(score=900))
case("g27-general", dict(pmax, ko=200, math=200, history=1), dict(score=502))
case("d27-general", dict(pmax, ko_max=100, math_max=100, inq1_max=100,
                         inq2_max=100, attendance=2), dict(score=1000))
print("rollback;")

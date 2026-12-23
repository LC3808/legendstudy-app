"""Offline QA only. Add single-year observations to existing unit history responses."""
import json
import os
import sys
from collections import Counter
from copy import deepcopy
from pathlib import Path

from import96 import long_history
from metrics96 import expand
from series96 import DATA, digest, require


def attach(histories, rows, rules, source):
    """Use the same official 2026 statistics revision and exact unique unit names.

    The university's campus map identifies units only. Never infer a common
    admission route, eligibility, annual comparison or personal score contract.
    """
    camps = [(unit, c) for c, units in rules["campus"].items() for unit in units]
    campus = dict(camps)
    require(len(camps) == len(campus), "ambiguous campus")
    regular = [r for r in rows if r["phase"] == "정시"]
    names = Counter(r["unit"] for r in regular)
    candidates = {r["unit"]: r for r in regular if names[r["unit"]] == 1}
    result = []
    seen = set()
    for history in histories:
        dto = deepcopy(history)
        current, = [r for r in dto["routes"] if r["admission_year"] == 2026]
        unit = current["unit"]
        if unit not in candidates or unit not in campus:
            continue
        item = candidates[unit]
        require(dto["schema_version"] == 3 and current["phase"] == "수시"
                and unit not in seen and current["campus"] == campus[unit]
                and current["university_id"] == item["university_id"] == source["university_id"]
                and item["year"] == 2026 and item["scope"] == "모집단위"
                and item["track"] in {"가군 수능위주", "나군 수능위주"}
                and item["revision"] == source["sha256"]
                and all(item[k] is False for k in ("public", "comparison_allowed", "prediction_allowed")),
                "unverified regular route")
        seen.add(unit)
        single = expand(item, None)
        src, = [i for i, s in enumerate(dto["sources"]) if s == single["sources"][0]]
        route, = single["routes"]
        require(all(r["id"] != route["id"] for r in dto["routes"]), "duplicate route")
        route["campus"] = campus[unit]
        for row in single["metric_rows"]:
            key = row[1]
            measure = single["metric_units"][key]
            contract = single["comparison_contracts"][row[9]]
            require(dto["metric_units"].setdefault(key, measure) == measure
                    and contract["official_series_id"] is None and not contract["comparison_allowed"]
                    and contract["population"]["kind"] and row[10] in source["pdf_pages"]
                    and (row[3] == "reported") == (row[2] is not None), "invalid cell")
            row[0], row[4], row[9] = len(dto["routes"]), src, len(dto["comparison_contracts"])
            dto["comparison_contracts"].append(contract)
            dto["metric_rows"].append(row)
        dto["routes"].append(route)
        result.append(dto)
    return result


def main(root, output):
    for path in (root, output):
        require(not any((p / ".git").exists() for p in (path, *path.parents)), "outside Git only")
    spec = json.loads((DATA / "official26_khu.json").read_text())
    raw = root / "official26/rows.json"
    history = root / "series96/long_history.json"
    require(digest(raw) == spec["rows_sha256"], "source changed")
    result = attach(long_history(history), json.loads(raw.read_text()),
                    json.loads((DATA / "series96.json").read_text()), spec["source"])
    cells = Counter(m[3] for dto in result for m in dto["metric_rows"]
                    if dto["routes"][m[0]]["phase"] == "정시")
    require(len(result) == 53 and cells == {"reported": 1036, "dash_unspecified": 24}, "scope changed")
    with output.open("x") as stream:
        json.dump(result, stream, ensure_ascii=False, sort_keys=True)
    print(len(result), cells, digest(output))


if __name__ == "__main__":
    os.umask(0o077)
    main(Path(sys.argv[1]).resolve(strict=True), Path(sys.argv[2]).resolve())

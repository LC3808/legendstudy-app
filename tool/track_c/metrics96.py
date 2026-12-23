"""Extend approved private series without touching source facts or existing route IDs."""
from pathlib import Path
import json
import os
import sys
import uuid
from series96 import DATA, digest, require

# Keys describe the measured population, especially where a mean and cut differ.
FIELDS = {
    "모집인원": ("recruitment_places", "명"),
    "지원인원": ("applicant_count", "명"),
    "경쟁률": ("competition_ratio", "대1"),
    "실질경쟁률": ("effective_competition_ratio", "대1"),
    "충원예비번호": ("reserve_number", "번"),
    "충원비율": ("supplementary_ratio", "%"),
    "수능최저충족인원": ("minimum_met_count", "명"),
    "수능최저충족률": ("minimum_met_rate", "%"),
    "환산점수50%컷": ("converted_score_cut_50", "점"),
    "환산점수70%컷": ("converted_score_cut_70", "점"),
    "환산만점": ("conversion_maximum", "점"),
    "학생부등급50%컷": ("school_grade_cut_50", "등급"),
    "학생부등급70%컷": ("school_grade_cut_70", "등급"),
    "학생부등급평균": ("accepted_grade_mean", "등급"),
    "국수탐평균백분위70%컷": ("csat_percentile_cut_70", "백분위"),
    "영어등급평균": ("english_grade_mean", "등급"),
}
for subject, code in zip(("국어", "수학", "탐구", "국수탐"), ("korean", "math", "inquiry", "combined")):
    FIELDS[subject+"백분위평균"] = (code+"_percentile_mean", "백분위")
for subject, code in zip(("확률과통계", "미적분", "기하", "사탐", "과탐", "사탐과탐혼합"),
                         ("statistics", "calculus", "geometry", "social", "science", "mixed")):
    FIELDS[subject+"응시비율"] = (code+"_share", "%")

BASIS = {"경쟁률": "지원인원 ÷ 모집인원", "실질경쟁률": "수능최저 충족인원 ÷ 모집인원",
         "수능최저충족률": "지원인원 중 수능최저 충족 비율", "충원비율": "충원예비번호 ÷ 모집인원 × 100"}


def expand(item, paired):
    route_id = str(uuid.uuid5(uuid.UUID(item["university_id"]), item["group_id"]))
    source = item["source"]
    if paired:
        dto = paired
        require(dto["routes"][1]["id"] == route_id, "route changed")
    else:
        route = dict(id=route_id, university_id=item["university_id"], university_name=source["name"],
                     admission_year=2026, campus=None, track=item["track"], phase=item["phase"],
                     unit=item["unit"], selection_type="수능" if item["phase"] == "정시" else "학생부교과",
                     applicant_scope="전체 지원자")
        dto = dict(schema_version=3, routes=[route], metric_rows=[], metric_units={},
                   sources=[dict(id="khu-2026", url=source["url"], source_sha256=item["revision"],
                                 institution=source["name"])], comparison_contracts=[])
    index = len(dto["routes"]) - 1
    contracts = dto["comparison_contracts"]
    existing = {r[1]: r for r in dto["metric_rows"] if r[0] == index}
    for metric in item["metrics"]:
        label = metric["metric"]
        key, unit = FIELDS[label]
        if key in existing:
            row = existing[key]
            require(row[2] == metric["value"], "conflicting value")
            contract = contracts[row[9]]
        else:
            contract = dict(official_series_id=None, comparison_allowed=False, rule_revision_id=None,
                            grade_regime="unconfirmed", population=dict(kind=metric["population"]))
            dto["metric_units"][key] = unit
            dto["metric_rows"].append([index, key, metric["value"], metric["status"], index,
                                       item["phase"], metric["table"], metric["row"], metric["column"],
                                       len(contracts), metric["pdf_page"]])
            contracts.append(contract)
        contract.update(metric_label=label, basis=BASIS.get(label, metric["population"]))
    require(len({(r[0], r[1]) for r in dto["metric_rows"]}) == len(dto["metric_rows"]), "duplicate")
    return dto


def main(folder):
    require(not any((p/".git").exists() for p in [folder, *folder.parents]), "private input only")
    rows = folder.parent/"official26/rows.json"
    require(digest(rows) == json.loads((DATA/"official26_khu.json").read_text())["rows_sha256"], "revision")
    history = json.loads((folder/"history.json").read_text())
    linked = {d["comparison_contracts"][0]["official_series_id"]: d for d in history}
    pending = []
    for item in json.loads(rows.read_text()):
        pair = linked.get(item["group_id"])
        dto = expand(item, pair)
        if not pair:
            pending.append(dto)
    require(len(history) == len(linked) == 53 and len(pending) == 107, "scope mismatch")
    require(sum(len(d["metric_rows"]) for d in history+pending) == 2726+106, "missing cells")
    for name, dtos in [("full_history", history), ("pending_history", pending)]:
        path = folder/(name+".json")
        path.write_text(json.dumps(dtos, ensure_ascii=False, sort_keys=True))
        print(name, len(dtos), digest(path))


if __name__ == "__main__":
    os.umask(0o077)
    main(Path(sys.argv[1]).resolve(strict=True))

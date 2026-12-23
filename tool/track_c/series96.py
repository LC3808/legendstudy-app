"""Local-only v3 history overlays from the pinned KHU guide and statistics revisions."""
import hashlib
import json
import os
import sys
import uuid
from decimal import Decimal
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "data/track_c"
TRACK = "학생부교과(지역균형전형)"
POP = "applicants_per_recruitment_place"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(ok, message):
    if not ok:
        raise ValueError(message)


def build(folder):
    import pypdfium2 as pdf
    rules = json.loads((DATA / "series96.json").read_text())
    pages = []
    for guide in rules["guides"]:
        path = folder / f"guide{guide['year']}.pdf"
        require(digest(path) == guide['sha256'], "guide revision")
        with pdf.PdfDocument(str(path)) as doc:
            pages.append(doc[27].get_textpage().get_text_range().splitlines())
    path = folder.parent / "official26/rows.json"
    manifest = json.loads((DATA / "official26_khu.json").read_text())
    require(digest(path) == manifest["rows_sha256"], "unverified source batch")
    incoming = json.loads(path.read_text())
    old = json.loads((DATA / "outcomes_pending.json").read_text())
    src = next(s for s in old["sources"] if s["id"] == "adiga-0000066-2026")
    prior = [(k, r) for k, r in old["routes"].items()
             if r["source"] == src["id"] and r["route"]["track"] == TRACK
             and r["route"]["admission_year"] == 2025]
    campus = {u: c for c, units in rules["campus"].items() for u in units}
    dtos = []
    for item in incoming:
        uid, unit = item["university_id"], item["unit"]
        rid = str(uuid.uuid5(uuid.UUID(uid), item["group_id"]))
        require(rid not in old["routes"], "existing ID")
        item["route_id"] = rid
        if (item["phase"] != "수시" or item["track"] != "학생부교과[지역균형전형]"
                or unit not in campus or item["scope"] != "모집단위"):
            continue
        matches = [(k, r) for k, r in prior if r["route"]["unit"] == unit]
        if len(matches) != 1:
            continue
        key, record = matches[0]
        require(record["route"]["university_id"] == uid, "wrong school")
        metrics = {old["definitions"][m[0]][0]: m for m in record["metrics"]}
        n, value, status, *loc = metrics["competition_ratio"]
        require(old["definitions"][n][1:3] == ["대1", POP], "definition")
        ref, = (m for m in item["reference"] if m["metric"] == "경쟁률")
        now, = (m for m in item["metrics"] if m["metric"] == "경쟁률")
        place, = (m for m in item["metrics"] if m["metric"] == "모집인원")
        places = place["value"]
        idx, count, state, *where = metrics["recruitment_places"]
        require(old["definitions"][idx][1:3] == ["명", "announced_recruitment"]
                and state == place["status"] == "reported" and place["population"] == "모집인원",
                "recruitment definition")
        if not all(any(line.split()[-2:] == [unit, v] for line in page)
                   for page, v in zip(pages, [count, places])):
            continue
        if (status != "reported" or ref["status"] != status or now["status"] != status
                or Decimal(value) != Decimal(ref["value"]) or ref["year"] != 2025
                or now["population"] != ref["population"] or now["population"] != "지원인원/모집인원"
                or any(now[k] != ref[k] for k in ("pdf_page", "row", "table"))):
            continue
        common = dict(university_id=uid, university_name="경희대학교", unit=unit,
                      campus=campus[unit], track=TRACK, phase="수시",
                      selection_type="학생부교과", applicant_scope="전체 지원자")
        contract = dict(official_series_id=item["group_id"], series_note=rules["note"],
                        comparison_allowed=False, rule_revision_id=None, grade_regime="not_applicable",
                        population=dict(kind=POP), denominator="모집인원")
        recruitment = dict(contract, official_series_id=item["group_id"] + ":places",
                           population=dict(kind="announced_recruitment"), denominator=None,
                           series_note=rules["note"].split(". ")[0] + ".")
        dtos.append(dict(schema_version=3, routes=[dict(common, id=key, admission_year=2025),
                         dict(common, id=rid, admission_year=2026)],
                         sources=[src, dict(id="khu-2026", url=item["source"]["url"],
                                            source_sha256=item["revision"], institution="경희대학교")],
                         metric_units=dict(competition_ratio="대1", recruitment_places="명"),
                         comparison_contracts=[contract, recruitment],
                         metric_rows=[[0,"competition_ratio",value,status,0,*loc,0,None],
                                      [1,"competition_ratio",now["value"],status,1,"수시",now["table"],
                                       now["row"],now["column"],0,now["pdf_page"]],
                                      [0,"recruitment_places",count,state,0,*where,1,None],
                                      [1,"recruitment_places",places,state,1,"수시",place["table"],
                                       place["row"],place["column"],1,place["pdf_page"]]]))
    require(dtos and len({d["routes"][0]["id"] for d in dtos}) == len(dtos), "ambiguous series")
    return incoming, dtos


def write(folder):
    require(not any((p/".git").exists() for p in [folder,*folder.parents]), "outside Git only")
    rows, dtos = build(folder)
    payload = json.dumps(rows, ensure_ascii=False, sort_keys=True)
    require("$batch$" not in payload, "delimiter")
    (folder/"history.json").write_text(json.dumps(dtos, ensure_ascii=False))
    (folder/"review.sql").write_text(f"""begin;
create temporary table delta96 (
 group_id text primary key, route_id uuid unique not null,
 university_id uuid not null, payload jsonb not null,
 check (payload @> '{{"year":2026,"comparison_allowed":false,"prediction_allowed":false,"public":false}}')
) on commit drop;
insert into delta96
select x->>'group_id',(x->>'route_id')::uuid,(x->>'university_id')::uuid,x
from jsonb_array_elements($batch${payload}$batch$::jsonb) x;
do $guard$
begin
 if exists(select from delta96 join admissions_private.track_c_regular_2026_review using(group_id))
 or exists(select from delta96 d left join public.universities u on d.university_id=u.id
           where u.is_active is not true)
 or exists(select from delta96 d,jsonb_array_elements(d.payload->'metrics') m
           group by d.group_id,m->>'metric',m->>'population' having count(*)>1)
 then raise exception 'INVALID_DELTA96'; end if;
end $guard$;
select payload->>'phase', count(*) scopes,sum(jsonb_array_length(payload->'metrics')) cells
from delta96 group by 1;
rollback;
""")
    print(len(dtos), digest(folder/"history.json"), digest(folder/"review.sql"))


if __name__ == "__main__":
    os.umask(0o077)
    write(Path(sys.argv[1]).resolve(strict=True))

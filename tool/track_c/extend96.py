"""New source bridges only. Generate separate long_history.json from full_history.json."""
from decimal import Decimal, ROUND_HALF_UP
import os
import json
import sys
from pathlib import Path
import pypdfium2 as pdf
from series96 import DATA, TRACK, digest, require

URLS = ["https://iphak.khu.ac.kr/file/download.do?ofn=2023%ED%95%99%EB%85%84%EB%8F%84+%EA%B2%BD%ED%9D%AC%EB%8C%80%ED%95%99%EA%B5%90+%EC%88%98%EC%8B%9C+%EC%8B%A0%EC%9E%85%EC%83%9D+%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95%28%EC%9B%B9%EC%9A%A9%29.pdf&sfn=20220513112202121_2023%ED%95%99%EB%85%84%EB%8F%84+%EA%B2%BD%ED%9D%AC%EB%8C%80%ED%95%99%EA%B5%90+%EC%88%98%EC%8B%9C+%EC%8B%A0%EC%9E%85%EC%83%9D+%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95%28%EC%9B%B9%EC%9A%A9%29.pdf","https://iphak.khu.ac.kr/file/download.do?ofn=2023%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%ED%86%B5%EA%B3%84%EC%9E%90%EB%A3%8C_%EC%B5%9C%EC%A2%85.pdf&sfn=20230502051445369_2023%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%ED%86%B5%EA%B3%84%EC%9E%90%EB%A3%8C_%EC%B5%9C%EC%A2%85.pdf","https://iphak.khu.ac.kr/file/download.do?ofn=2024+susi+0605.pdf&sfn=20230627040435978_2024+susi+0605.pdf","https://iphak.khu.ac.kr/file/download.do?ofn=2025%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%ED%86%B5%EA%B3%84%EC%9E%90%EB%A3%8C_%ED%99%88%ED%8E%98%EC%9D%B4%EC%A7%80%EA%B3%B5%EC%A7%80%EC%9A%A9.pdf&sfn=20250502100424511_2025%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%ED%86%B5%EA%B3%84%EC%9E%90%EB%A3%8C_%ED%99%88%ED%8E%98%EC%9D%B4%EC%A7%80%EA%B3%B5%EC%A7%80%EC%9A%A9.pdf"]
PINS = {
    "guide2023": "80339026f988dc97d6a6bb41b7a1d15b9f5bfef3cd338d6d603434a337108771",
    "stats2023": "5734b4b74affada008528b5e4cdfe3ff1b357f43a3c085956d3a0cb295126483",
    "guide2024": "4587d233de14e6d60fa80198a68d33f84d9bff3bc1ac6929b7a0fd303f309506",
    "stats2025": "230471d05c236ac0ef6ae9ef8a2b8a272d8fa3f8828bbbed87cd0c7850f3a9fd",
}
# 2024 PDF p28 rendered table, broken font encoding. Exclude renamed and split units.
SEATS = {
    "서울": dict(국어국문학과=7, 영어영문학과=4, 응용영어통번역학과=4, 사학과=6, 철학과=4,
               정치외교학과=6, 행정학과=12, 사회학과=8, 경제학과=13, 무역학과=13, 미디어학과=13,
               아동가족학과=6, 주거환경학과=4, 의상학과=4, 식품영양학과=4, 수학과=7, 물리학과=4,
               화학과=11, 생물학과=11, 약학과=6, 한약학과=5, 약과학과=7),
    "국제": dict(프랑스어학과=4, 스페인어학과=4, 러시아어학과=4, 중국어학과=6, 일본어학과=5,
               한국어학과=3, 국제학과=13, 산업경영공학과=8, 원자력공학과=5, 화학공학과=9,
               사회기반시스템공학과=8, 건축공학과=8, 환경학및환경공학과=5, 생체의공학과=5,
               소프트웨어융합학과=9, 응용수학과=5, 응용물리학과=5, 응용화학과=7, 우주과학과=6,
               유전생명공학과=8, 식품생명공학과=5, 스마트팜과학과=5, 산업디자인학과=2,
               시각디자인학과=4, 환경조경디자인학과=4, 의류디자인학과=2, 디지털콘텐츠학과=4, 도예학과=4),
}


def stats(folder, year):
    result = {}
    with pdf.PdfDocument(str(folder/f"stats{year}.pdf")) as doc:
        for page in (4, 5, 6):
            lines = doc[page-1].get_textpage().get_text_range().splitlines()
            require(any("지역균형" in l for l in lines), "track")
            for line_no, line in enumerate(lines, 1):
                cells = line.replace(",", "").split()
                if len(cells) == 12 and cells[1].isdigit() and cells[2].isdigit() and cells[-2].endswith("%"):
                    require(cells[0] not in result, "ambiguous row")
                    result[cells[0]] = page, line_no, cells
    return result


def rounded(n, d):
    return (Decimal(n)/Decimal(d)).quantize(Decimal(".1"), rounding=ROUND_HALF_UP)


def generate(folder):
    require(not any((p/".git").exists() for p in [folder,*folder.parents]), "private only")
    for key, sha in PINS.items():
        require(digest(folder/(key+".pdf")) == sha, key)
    d = json.loads((DATA/"outcomes_pending.json").read_text())
    dtos = json.loads((folder/"full_history.json").read_text())
    older, bridge = stats(folder, 2023), stats(folder, 2025)
    with pdf.PdfDocument(str(folder/"guide2023.pdf")) as doc:
        guide = [s.split() for s in doc[27].get_textpage().get_text_range().splitlines()]
    added = {2023: 0, 2024: 0, 2025: 0}
    for dto in dtos:
        route = dto["routes"][0]
        unit = route["unit"]
        if unit not in bridge:
            continue
        page, line, cells = bridge[unit]
        data = {r[1]: r[2] for r in dto["metric_rows"] if r[0] == 0}
        if cells[1] != data["recruitment_places"] or Decimal(cells[3]) != Decimal(data["competition_ratio"]):
            continue
        if "-" in cells[9:] or rounded(cells[2], cells[1]) != Decimal(cells[3]):
            continue
        rate, effective = cells[10].rstrip("%"), cells[11]
        require(rounded(int(cells[9])*100, cells[2]) == Decimal(rate)
                and rounded(cells[9], cells[1]) == Decimal(effective), unit)
        dto["sources"].append(dict(id="khu-2025", institution="경희대학교",
                                   source_sha256=PINS["stats2025"], url=URLS[3]))
        for key, value, column in [("minimum_met_rate", rate, 10), ("effective_competition_ratio", effective, 11)]:
            idx, = (r[9] for r in dto["metric_rows"] if r[1] == key)
            contract = dto["comparison_contracts"][idx]
            contract.update(official_series_id=dto["comparison_contracts"][0]["official_series_id"]+":"+key,
                            series_note="지원자격과 반영 교과가 변경됐고 예체능의 한국사 최저 기준이 완화됐습니다. 학년도별 발표값입니다.")
            dto["metric_rows"].append([0,key,value,"reported",2,"PDF text line",1,line,column,idx,page])
        added[2025] += 1
        seats = SEATS[route["campus"]].get(unit)
        if not seats or cells[4] == "-":
            continue
        for year in (2024, 2023):
            sid = f"adiga-0000066-{year+1}"
            matches = [(k,r) for k,r in d["routes"].items() if r["source"] == sid
                       and r["route"]["track"] == TRACK and r["route"]["unit"] == unit
                       and r["route"]["admission_year"] == year
                       and r["route"]["university_id"] == route["university_id"]]
            if len(matches) != 1:
                break
            rid, old = matches[0]
            metrics = {d["definitions"][r[0]][0]: r for r in old["metrics"]}
            if year == 2023:
                if unit not in older:
                    break
                _, _, a = older[unit]
                if not any(row[-2:] == [unit,a[1]] for row in guide) or rounded(a[2],a[1]) != Decimal(a[3]):
                    break
                seats, ratio = int(a[1]), a[3]
            else:
                ratio = cells[4]
            keys = ["competition_ratio", "recruitment_places"]
            if any(k not in metrics or metrics[k][2] != "reported" or
                   d["definitions"][metrics[k][0]][1:3] != [dto["metric_units"][k],
                   dto["comparison_contracts"][i]["population"]["kind"]] for i,k in enumerate(keys)):
                break
            if int(metrics[keys[1]][1]) != seats or Decimal(metrics[keys[0]][1]) != Decimal(ratio):
                break
            ri, si = len(dto["routes"]), len(dto["sources"])
            dto["routes"].append(dict(route, id=rid, admission_year=year))
            dto["sources"].append(next(s for s in d["sources"] if s["id"] == sid))
            for i,k in enumerate(keys):
                _, value, status, *loc = metrics[k]
                dto["metric_rows"].append([ri,k,value,status,si,*loc,i,None])
            added[year] += 1
    require(all(added.values()), "missing years")
    target = folder/"long_history.json"
    target.write_text(json.dumps(dtos, ensure_ascii=False, sort_keys=True))
    print(added, digest(target))


if __name__ == "__main__":
    os.umask(0o077)
    generate(Path(sys.argv[1]).resolve(strict=True))

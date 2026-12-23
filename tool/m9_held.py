"""Recover national mock holds from private PDFs. No network, DB, or answer export.
python3 -B tool/m9_held.py /private/pdf-root [...] > data/m9/held.json
"""

import argparse
import hashlib
import json
from collections import Counter, defaultdict
from pathlib import Path
import re
import sys
from multiprocessing import Pool

if __package__:
    from . import m9_expand as base, m9_held_topics as topics
else:
    import m9_expand as base
    import m9_held_topics as topics

REV = "m9-20261223.3"
MARK = re.compile(
    r"(?<![\d~～∼])(\d{1,2})(?:\s*[~～∼]\s*(\d{1,2}))?\.\s*(?:\[\s*출제\s*의도\s*\]|\[\s*\]\s*출제\s*의도)\s*"
)
START = re.compile(r"(?<!\d)(1|23|35)\s+[①②③④⑤]\s+(?:2|24|36)\s+[①②③④⑤]")
CELL = re.compile(r"[①②③④⑤]|\d+|[\ue034-\ue03d]+")


def compact(t):
    return re.sub(r"\s+", "", t).replace("ㆍ", "·").replace("․", "·")


def reordered(path, page):
    """PDF text extraction can emit row 6-10 before choices, followed by column-major cells.
    Reconstruct each numbered cell from its glyph coordinates, never from expected answers.
    """
    import pypdfium2 as pdf

    with pdf.PdfDocument(path) as doc:
        pg = doc[page]
        t = pg.get_textpage()
        text = t.get_text_range()
        cells = []
        start = START.search(text)
        if start:
            for m in CELL.finditer(text, start.start()):
                ix = pdf.raw.FPDFText_GetCharIndexFromTextIndex(
                    t, len(text[: m.start()].encode("utf-16le")) // 2
                )
                if ix < 0 or t.get_text_range(ix, len(m[0])) != m[0]:
                    break
                x, y, _, z = t.get_charbox(ix)
                cells.append(((y + z) / 2, x, m[0]))
                if len(cells) == 130:
                    break
        t.close()
        pg.close()
    rows = []
    for y, x, c in sorted(cells, reverse=True):
        if not rows or abs(y - rows[-1][0]) > 3:
            rows.append((y, []))
        rows[-1][1].append((x, c))
    result = []
    for _, row in rows:
        last = None
        for x, c in sorted(row):
            if last is not None and x - last < 7 and c.isdigit() and result[-1].isdigit():
                result[-1] += c
            else:
                result.append(c)
            last = x
    return " ".join(result)


def matches(text, qs):
    pos = 0
    for q in qs:
        m = base.TABLE.match(text, pos)
        if not m or int(m[1]) != q["question_number"]:
            return False
        token = m[2]
        if (token in base.CHOICES) != (q["answer_type"] == "multiple_choice"):
            return False
        ans = base.CHOICES.index(token) + 1 if token in base.CHOICES else int(token.translate(base.DIGITS))
        if q["all_credit"] or q["accepted_answers"] != [ans]:
            return False
        pos = m.end()
        while pos < len(text) and text[pos].isspace():
            pos += 1
    return bool(qs)


def scope(k, qs, pages, path, validated):
    """Resolve a complete key before assigning any of its intent sections.
    Cross-subject booklets contain repeated question numbers with distinct keys."""
    text = "\n".join(pages)
    subject = k["subject"]
    multi = subject in ("수학", "국어") and str(k["grade"]) == "3"
    split = (22 if subject == "수학" else 34) if multi else len(qs)
    starts = [m for m in START.finditer(text) if m[1] == "1"]
    if validated and len(starts) <= 1 and len(MARK.findall(text)) <= len(qs):
        return [(1, len(qs), 0, len(text))]
    found = []
    for j, m in enumerate(starts):
        floor = starts[j - 1].end() if j else 0
        header = compact(text[max(floor, m.start() - 50) : m.start()])
        if len(starts) > 1 and compact(subject) not in header:
            continue
        page = text.count("\n", 0, m.start())
        end = starts[j + 1].start() if j + 1 < len(starts) else len(text)
        if not matches(text[m.start() : end], qs[:split]):
            pageno = 0
            while page > pages[pageno].count("\n"):
                page -= pages[pageno].count("\n") + 1
                pageno += 1
            if len(starts) != 1 or not matches(reordered(path, pageno), qs[:split]):
                continue
        found.append(
            (
                1,
                split,
                m.start()
                if len(starts) > 1
                or (not multi and compact(subject) in header and len(MARK.findall(text)) > len(qs))
                else 0,
                end,
            )
        )
    if len(found) != 1:
        return []
    if multi:
        variant = compact(k["paper_variant"].split(" · ")[0])
        opts = [m for m in START.finditer(text) if int(m[1]) == split + 1]
        for j, m in enumerate(opts):
            if variant not in compact(text[max(0, m.start() - 45) : m.start()]):
                continue
            end = opts[j + 1].start() if j + 1 < len(opts) else len(text)
            if matches(text[m.start() : end], qs[split:]):
                found.append((split + 1, len(qs), m.start(), end))
        if len(found) != 2:
            return []
    return found


def phrases(pages, sections):
    text = "\n".join(pages)
    result = defaultdict(list)
    offsets = [0]
    for page in pages:
        offsets.append(offsets[-1] + len(page) + 1)
    # Some HWP exports put the label *after* the English task.
    text = re.sub(r"(\d+\.\s*\[\s*\]\s*)([^\n]{2,35}?하기) (출제의도)", r"\1\3 \2", text)
    for a, b, start, end in sections:
        marks = list(MARK.finditer(text, start, end))
        for j, m in enumerate(marks):
            lo = int(m[1])
            hi = int(m[2] or lo)
            if not a <= lo <= hi <= b:
                continue
            block = text[m.end() : marks[j + 1].start() if j + 1 < len(marks) else end]
            page = next(i for i, x in enumerate(offsets) if x > m.start())
            first = block.splitlines()[0].strip() if block else ""
            value = " ".join(block.splitlines()[:3])
            stop = re.search(r"(?<!말)하기(?=\s|$)|[가-힣]다\.", value)
            if stop and stop.end() <= len(first) + 30:
                value = value[: stop.end()]
            else:
                value = first
            value = re.sub(r"\s*[․ㆍ·]\s*", "·", " ".join(value.split()))
            if hi > lo:
                # Ranged English intents must have the same cardinality and order as the paper.
                seq = re.split("(?:하기|한다\\.)\\s*,\\s*", " ".join(block.splitlines()[:3]))
                if len(seq) != hi - lo + 1:
                    continue
                parts = seq[: hi - lo] + [re.split(r"하기|한다\.", seq[hi - lo])[0]]
                if any(len(x) > 32 or "[" in x for x in parts):
                    continue
            else:
                parts = [value]
            for n, t in enumerate(parts, lo):
                result[n].append((page, t.strip(), (lo, hi)))
    return result


def recover(job):
    k, qs, p, s, paper, solution, old = job
    subject = k["subject"]
    pending = [q for q in qs if q["question_id"] not in old]
    audit = Counter()
    batch = []
    extra = {}
    if subject == "수학":
        for key, row in old.items():
            units = topics.math_subunits(row["concepts"])
            if units and "subunits" not in row and units != [row["unit"]]:
                extra[key] = dict(subunits=units)
    if not pending and subject != "국어":
        return batch, audit, extra
    pp, pnums, ranges = base.anchors(paper, False)
    sp, snums, _ = base.anchors(solution, True)
    text = "\n".join(sp)
    contexts = {}
    if subject == "국어":
        for g in ranges:
            contexts[tuple(g)] = topics.passage(g, pp, text)
        for key, row in old.items():
            if row["domain"] != "독서" or not row.get("passage_group"):
                continue
            group = base.association(ranges, row["number"], subject, pp)
            if not group:
                continue
            domain, fields, evidence = contexts[group]
            if domain == "독서" and evidence.get("subfields") and "subfields" not in row:
                extra[key] = dict(subfields=evidence["subfields"])
                if set(fields) > set(row.get("fields", [])):
                    extra[key]["fields"] = fields
    if not pending:
        return batch, audit, extra
    # Trust the original complete key check for partially classified papers.
    known = bool(old)
    checked = known or bool(base.answer_set(text, qs))
    sections = scope(k, qs, sp, solution, known)
    intents = phrases(sp, sections)
    year, grade = int(k["year"]), int(k["grade"])
    if subject == "영어":
        base.require("1번부터17번까지는듣고" in compact(pp[0]), "listening scope changed")
    for q in pending:
        n = q["question_number"]
        key = q["question_id"]
        before = (
            "key"
            if not checked
            else "audio"
            if subject == "영어" and n <= 17
            else "none"
            if not snums.get(n)
            else "multi"
            if len(snums[n]) != 1
            else "rule"
        )

        def hold(reason):
            audit[before, reason] += 1

        if not sections:
            hold("key")
            continue
        if subject == "영어" and n <= 17:
            hold("audio")
            continue
        if len(intents[n]) != 1:
            hold("multi" if intents[n] else "none")
            continue
        page, phrase, interval = intents[n][0]
        group = base.association(ranges, n, subject, pp)
        if interval[0] != interval[1] and (not group or group[:2] != interval or subject != "영어"):
            hold("none")
            continue
        if subject == "국어":
            label = topics.korean(phrase, contexts.get(group, ("", [], {})))
        else:
            label = topics.classify(subject, phrase, bool(group))
        if not label:
            hold("rule")
            continue
        label.update(
            question_id=key,
            exam_id=p["post"],
            exam_subject_id=k["exam_subject_id"],
            answer_key_version_id=k["id"],
            number=n,
            subject=subject,
            curriculum="2022" if year - grade >= 2024 else "2015",
            source=s["source_url"],
            method="official_intent_v3",
            verified=True,
            points=float(q["points"]),
            paper_id=p["id"],
            solution_id=s["id"],
            variant=k["paper_variant"],
            solution_page=page,
            solution_sha256=s["sha256"],
            paper_sha256=p["sha256"],
            year=year,
            grade=grade,
            month=int(p["exam_month"]),
            exam_type=p["exam_type"],
            answer_type=q["answer_type"],
            intent_sha256=hashlib.sha256(phrase.encode()).hexdigest(),
        )
        if group:
            lo, hi, start = group
            label.update(passage_group=f"{p['id']}/{lo}-{hi}", passage_page=start)
        boxes = [b for j, b, _ in snums.get(n, []) if j == page and b]
        if len(boxes) == 1 and interval == (n, n):
            label["solution_box"] = boxes[0]
        positions = pnums.get(n, [])
        if len(positions) == 1:
            pos, box, _ = positions[0]
            label["paper_page"] = pos
            if box:
                label["paper_box"] = box
        batch.append(label)
        audit[before, "verified"] += 1
    return batch, audit, extra


def jobs(local):
    keys, questions = base.key_rows()
    old = defaultdict(dict)
    for row in base.read(base.DATA / "m9/expanded.json")["items"]:
        old[row["answer_key_version_id"]][row["question_id"]] = row
    for key, p, s in base.pair_rows(keys, local):
        yield keys[key], questions[key], p, s, local[p["sha256"]], local[s["sha256"]], old[key]


def emit(work):
    items = []
    stats = Counter()
    extra = {}
    for batch, audit, more in work:
        items.extend(batch)
        stats.update(audit)
        extra.update(more)
    before = Counter()
    after = Counter()
    for (a, b), count in stats.items():
        before[a] += count
        after[b] += count
    base.require(
        before == dict(rule=2603, key=1630, audio=442, multi=362, none=263), "incomplete hold cohort"
    )
    ids = {i["question_id"] for i in items}
    prior = {i["question_id"] for i in base.read(base.DATA / "m9/expanded.json")["items"]}
    base.require(
        len(ids) == len(items) == after["verified"] and not ids & prior and set(extra) <= prior, "ID drift"
    )
    print(stats, before, after, len(extra), Counter(i["subject"] for i in items), file=sys.stderr)

    def dump(x):
        return json.dumps(x, ensure_ascii=False, separators=(",", ":"), sort_keys=True)

    print('{"revision":' + dump(REV) + ',"items":[')
    print(",\n".join(map(dump, items)))
    print('],"enrichments":{')
    print(",\n".join(dump(key) + ":" + dump(val) for key, val in sorted(extra.items())))
    print("}}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", type=Path, nargs="+")
    local = {}
    for path in ap.parse_args().paths:
        for f in path.rglob("*.pdf") if path.is_dir() else [path]:
            local[base.digest(f)] = f
    with Pool(5) as pool:
        emit(pool.imap(recover, jobs(local)))


if __name__ == "__main__":
    main()

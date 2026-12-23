"""Generate a *private QA* M9 metadata overlay from two existing, hash-pinned PDFs.

PYTHONPATH=<pypdfium2 location> python3 tool/m9_pilot.py <local PDF root> > /tmp/pilot.json
python3 tool/m9_pilot.py --audit-inventory  (needs the existing six-year Git object)
No network, answer publication, inferred solutions, images or database writes.
Only 2024 high school grade 1 June, September and October national mock exams.
"""
from collections import Counter, defaultdict
import csv
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import unicodedata
from uuid import UUID

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'data'
CANDIDATES = ROOT / 'supabase/candidates'
RULES = DATA / 'm9/rules.json'
INTENT = re.compile(r'(?<!\d)(\d{1,2})\.\s*\[\s*출제\s*의도\s*\]\s*([^\n\r]+)')
CHOICE = re.compile(r'(?<!\d)(\d{1,2})\s*([①②③④⑤])')
MONTHS = {'6', '9', '10'}


def require(value, description):
    if not value:
        raise ValueError(description)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read(path):
    return json.loads(path.read_text(encoding='utf-8'))


def rows(path):
    with path.open(encoding='utf-8-sig', newline='') as source:
        return list(csv.DictReader(source))


def inventory():
    catalog = rows(DATA/'historical/coverage.csv')
    even = read(DATA/'mock_expansion/task03b/load_data.json')
    keys = {k['id']: k for k in even['answer_key_versions'] if '짝수형' in k['paper_variant']}
    questions = [q for q in even['exam_questions'] if q['answer_key_version_id'] in keys]
    counts = Counter(q['answer_key_version_id'] for q in questions)
    require(len({q['question_id'] for q in questions}) == len(questions)
            and all(float(q['points']) > 0 for q in questions)
            and all(counts[k] == x['question_count'] for k, x in keys.items()), 'even paper metadata')
    known = {r['key']: r for r in catalog}
    require(len(known) == len(catalog) and not keys.keys() & known.keys(), 'duplicate keys')
    require(all('짝수' not in r['variant'] and int(r['year']) >= 2015
                and int(r['answers']) == int(r['points']) > 0 for r in catalog), 'catalog scope')
    return known, len(keys), len(questions)


def audit_inventory():
    """Check identities and point counts only. Never create tags or SQL for the corpus."""
    # Keep the historical verifier read-only. Reuse its exact approved key set.
    sys.path.insert(0, str(ROOT))
    from data.historical.verify import build

    catalog, even_count, even_size = inventory()
    lookup = {}
    for path in [DATA/'mock_expansion/task03b/load_data.json',
                 *CANDIDATES.glob('app90_answers*/payload.json')]:
        batch = read(path)
        for r in batch.get('questions', batch.get('exam_questions', [])):
            key = r['answer_key_version_id'], r['question_number']
            require(not any(r.get(f) for f in ('domain', 'unit', 'item_type')), 'existing tag')
            value = r['question_id'], float(r['points'])
            require(lookup.setdefault(key, value) == value, 'conflicting ID or points')
    # data/six_year lives on the earlier evidence branch. Read only that immutable
    # prepared payload, not its code. Missing history fails the audit explicitly.
    six = json.loads(subprocess.check_output([
        'git', '-C', str(ROOT), 'cat-file', 'blob', '5cce67718c2ea67a281aa36fcf4930320e408d6e'
    ]))
    newer = [(r['new_key'], r['qs']) for r in six if r.get('new_key')]
    older = [(r['k'], r['qs']) for r in build()[0]]
    for key, questions in newer + older:
        require(key in catalog, 'unexpected historical key')
        for n, q in enumerate(questions, 1):
            require((key, n) not in lookup, 'duplicate key and number')
            # Exact existing installation formula from both install.sql files.
            identity = UUID(hashlib.md5(f'{key}/{n}'.encode(), usedforsecurity=False).hexdigest())
            lookup[key, n] = str(identity), float(q[0])
    counts = Counter(k for k, n in lookup)
    require(all(counts[k] == int(r['points']) for k, r in catalog.items()), 'count mismatch')
    require(len(counts) == len(catalog) + even_count
            and len(lookup) == sum(int(r['answers']) for r in catalog.values()) + even_size
            and len({q for q, points in lookup.values()}) == len(lookup)
            and all(points > 0 for q, points in lookup.values()), 'identity or point mismatch')
    return dict(keys=len(counts), unique_questions=len(lookup), positive_points=len(lookup),
                automatic_keys=len(catalog), automatic_questions=len(lookup) - even_size)


def pilot_data():
    catalog, _, _ = inventory()
    lookup, questions = {}, defaultdict(dict)
    for batch in ('items', 'final', 'ebs'):
        source = read(CANDIDATES/f'app90_answers_{batch}_20261206/payload.json')
        for k in source['keys']:
            r = catalog.get(k['id'])
            if not r or (r['year'], r['grade'], r['variant']) != ('2024', '1', '공통'):
                continue
            require(k['verification_status'] == 'READY' and k['paper_variant'] == r['variant']
                    and k['question_count'] == int(r['answers']), 'key mismatch')
            key = (k['content_item_id'], r['subject'])
            require(key not in lookup, 'ambiguous key')
            lookup[key] = k
        for q in source['questions']:
            batch_questions = questions[q['answer_key_version_id']]
            require(q['question_number'] not in batch_questions, 'ambiguous question')
            batch_questions[q['question_number']] = q
    return lookup, questions


def document_pairs():
    pairs = defaultdict(dict)
    for r in rows(CANDIDATES/'pdf_rolling_20261223/verified.csv'):
        if (r['year'], r['grade_level'], r['exam_type']) != ('2024', '1', 'national_mock'):
            continue
        kind = r['resource_type']
        if r['exam_month'] not in MONTHS or kind not in {'question', 'answer_explanation'}:
            continue
        subject, = re.findall('국어|영어|수학|한국사|사회|과학', r['title'])
        if subject in {'사회', '과학'}:
            subject = '통합' + subject
        pair = pairs[r['post'], subject]
        require(kind not in pair, 'ambiguous resource')
        pair[kind] = r
    return pairs


def classify(rules, subject, intent):
    # App taxonomy from explicit exam-author intentions. No question index,
    # score, local path or test-result dependency, no split-line guesses.
    matches = [rule for rule in rules['subjects'].get(subject, [])
               if re.fullmatch(rule[4], ' '.join(intent.split()))]
    if len(matches) != 1:
        return None
    domain, unit, concepts, item_type, _ = matches[0]
    return dict(domain=domain, unit=unit, concepts=concepts.split('|'), item_type=item_type)


def analyze_pages(pages, rules, subject, questions):
    candidates = defaultdict(list)
    for page, text in enumerate(pages, start=1):
        for match in INTENT.finditer(text):
            candidates[int(match[1])].append((page, match[2]))
    # Source cross-check for the pilot. Numeric and multi-credit entries are
    # deliberately held (legacy mathematical fonts and exceptional policies).
    answer_table = INTENT.split(pages[0], 1)[0]
    answers = defaultdict(list)
    for number, marker in CHOICE.findall(answer_table):
        answers[int(number)].append(ord(marker) - ord('①') + 1)
    for number, q in sorted(questions.items()):
        if (q['all_credit'] or q['answer_type'] != 'multiple_choice'
                or len(q['accepted_answers']) != 1 or answers[number] != q['accepted_answers']
                or len(candidates[number]) != 1):
            continue
        page, phrase = candidates[number][0]
        tag = classify(rules, subject, phrase)
        if tag:
            yield q, page, tag


def paper_pages(pages, count):
    # Navigation only. Always present the complete paper so shared passages,
    # figures and choices before/after this printed number remain available.
    anchors = [(int(n), p) for p, text in enumerate(pages, start=1)
               for n in re.findall(r'(?m)^[ \t]*(\d{1,2})\.(?!\d)', text)]
    if [n for n, _ in anchors] != list(range(1, count + 1)):
        return {}
    return dict(anchors)


def extract(path):
    import pypdfium2 as pdf
    with pdf.PdfDocument(path) as doc:
        pages = []
        for page in doc:
            text = page.get_textpage()
            pages.append(text.get_text_range().replace('\r', ''))
            text.close()
            page.close()
        return pages


def generate(root):
    rules = read(RULES)
    require(rules['curriculum'] == '2015', 'unexpected curriculum')
    keys, questions = pilot_data()
    files = {digest(p): p for p in root.rglob('*.pdf')
             if '2024' in p.name and '1학년' in unicodedata.normalize('NFC', str(p.parent))}
    result = []
    stats = Counter()
    for (exam, subject), pair in sorted(document_pairs().items()):
        paper, solution = pair['question'], pair['answer_explanation']
        key = keys[exam, subject]
        batch = questions[key['id']]
        require(len(batch) == key['question_count'] and paper['source_url'] == solution['source_url']
                and solution['exam_month'] == paper['exam_month'], 'reference drift')
        stats['sample'] += len(batch)
        if paper['sha256'] not in files or solution['sha256'] not in files:
            stats['missing_pdf'] += len(batch)
            continue
        pages = extract(files[solution['sha256']])
        positions = paper_pages(extract(files[paper['sha256']]), len(batch))
        stats['pdf_pair'] += len(batch)
        for q, page, tag in analyze_pages(pages, rules, subject, batch):
            require(str(UUID(q['question_id'])) == q['question_id'], 'invalid question ID')
            result.append(dict(question_id=q['question_id'], exam_id=exam,
                               exam_subject_id=key['exam_subject_id'], answer_key_version_id=key['id'],
                               number=q['question_number'], subject=subject, curriculum=rules['curriculum'],
                               **tag, source=solution['source_url'], method='official_intent_exact_v1',
                               verified=True, points=int(q['points']), paper_id=paper['id'],
                               solution_id=solution['id'], variant=key['paper_variant'],
                               solution_page=page, solution_sha256=solution['sha256'],
                               paper_sha256=paper['sha256']))
            if positions:
                result[-1]['paper_page'] = positions[q['question_number']]
                stats['paper_position'] += 1
            stats[subject] += 1
    require(len(result) == len({q['question_id'] for q in result}), 'duplicate identity')
    print(dict(stats), 'verified', len(result), file=sys.stderr)
    return dict(revision=rules['revision'], items=result)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('Expected PDF root or --audit-inventory')
    if sys.argv[1] == '--audit-inventory':
        print(json.dumps(audit_inventory()))
    else:
        print(json.dumps(generate(Path(sys.argv[1]).resolve(strict=True)), ensure_ascii=False, indent=2))

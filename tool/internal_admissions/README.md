# Admissions Phase 1 — offline foundation

Canonical feature status belongs in `wiki/internal-lab-phase0-20261212.md` and its Phase 1 continuation. This README only describes this code package.

- `calculator.py`: Decimal-only bounded allowlist expression interpreter (literal/field/sum/multiply/subtract/divide/explicit rounding/lookup/linear interpolation); per-course selection, credit-weighted calculation, grade-scale/cohort protection, missing-data fail closed, revision/input hashes, CSAT minimum with simulation labeling. No probability output and no executable expression strings.
- `acquire.py`: bounded read-only acquisition of catalog URLs to a separate archive, SHA256/byte count/content-kind provenance. This is an operator tool, not an untrusted-user URL-fetch API. Only use reviewed official source URLs; no automated recursive crawling.
- `sources.json`: 8 universities × 2027/2028 records, document stages/campuses/revision/fetch states and ten requested formula fields. NULL means not verified. A notice HTML hash does not authenticate its PDF contents. All correction scans remain incomplete. No rules are public-ready.
- `korea_2027_example.json`: official p13 literature small-class adjustment example evaluated through the generic expression engine. This checks only `grade − adjustment`; it does not certify grade conversion, enrollment adjustment table, eligibility, rounding or full university score.

Run `python3 -m unittest discover -s tool/internal_admissions -v` (22 tests). Sixteen synthetic engine tests, five acquisition safety tests and one narrow official example check. No production operations, paid API, migration, source code from Celty, or APP90 modifications.

## Preservation review before implementation

1. Source publication, observation, correction and student input revision are distinct facts. 2. Acquisition SHA256 and original URL/archived bytes preserve the observed source. 3. Rules and calculations carry versions, never overwrite student facts. 4. This offline calculator has no alternate student identity; integration must use existing auth.users owner scope. 5. A hypothetical calculation is Decision, not admission Outcome. 6. No personal student records acquired; sources are public official publications, future private inputs remain owner-scoped and deletable. 7. Derived result includes input/rule versions and is never a raw score or admission probability.

## Source results and remaining work

2026-12-12 official notices/documents found for all 8 universities. 2027 Dankook final PDF is a joint Jukjeon/Cheonan booklet, verified from its contents; university-wide school-record rules are extracted, separate track eligibility/weights remain unverified. 2027 Konkuk acquired locator is a plan, not latest final guide. 2028 CAU file is an official explanatory booklet, not substitution for final guide. Korea 2028 currently records official index notice only; attachment not extracted. Kyunghee 2028 notice explicitly contains May 7 correction and June 1 addition, recorded as corrected-plan rather than final guide. Source archive `/private/tmp/legendstudy-admissions-phase1-sources` is noncanonical and not committed; catalog retains hashes and source URLs.

Fetch failures must remain visible. Successful downloads do not equal reviewed admissions rules. Full per-university subject/category/year/credit/achievement/rounding/CSAT/eligibility structures and official complete score examples remain NOT_TESTED. Seoul region-balanced admission must not automatically be treated as quantitative student-grade admission; classification awaits full official guide review. No unsupported 5↔9 conversion and no classification inferred from similar track names.

## Wiki-ready evidence

Track C PARTIAL: sixteen year-specific records, official-source acquisition receipts, offline deterministic DSL implemented, 22 tests PASS (16 synthetic engine, five acquisition, one official p13 subtraction example). Public calculation OFF. Original official guide coverage and field extraction incomplete; eight full university calculators are not implemented. Need original PDFs/updated corrections and full official goldens; no Owner policy approval needed for continued read-only source work. Neither a notice URL nor the narrow example closes admissions release gates.

Acquisition result: 9 PDF files acquired with SHA256 (Korea2027, CAU2027/explanatory2028, Yonsei2028, Kyunghee2027/2028, Dankook2027 and two2028 attachments), seven official notice/index HTML archives, two unclassified HWP-format binary attachments, seven failed requests. These counts include parent notices and attachments and must not be called 9 verified university rules. Seoul PDF download returned errors; notice retained. No failed source is silently treated as acquired.

## Structured official rule evidence (2026-12-12)

34 of the 160 requested field slots now contain typed values with source SHA256, source ID, PDF page, printed page and verification method: Korea2027 school recommendation 9; CAU2027 regional balance 10; Yonsei2028 Seoul recommendation plan 7; Dankook2027 shared school-record method 8. The other 126 slots remain NULL. PDF tables were checked visually at Korea p13, CAU p87, Yonsei PDF p15/printed p11, Dankook PDF p82/printed p80; supporting text pages are recorded per field. All 34 field provenance/hash assertions pass. Source-checked field values are not an independently reviewed executable full rule.

Korea includes nine-grade points/interpolation, units weighting, A/B/C conversion expressions and printed percentage bands, explicit nonempty small-class adjustment table cells, CSAT thresholds and recommendation eligibility. Blank adjustment cells, precision between printed percentage bands and rounding remain unresolved. CAU includes nine-grade/achievement lookup tables, separate weighted and unweighted means, four-stage round-to-4-decimals rules, selection components and campus-specific CSAT conditions; full eligibility exclusion adjudication and a complete official worked example remain unresolved. Yonsei is a 2028 **plan**, with five-grade and achievement point tables plus staged selection and maximum 10-point group-B deduction; per-unit deduction and final-guide detail are not inferred. Dankook shared rules include subject groups, semesters, nine-grade points, A/B/C conversion and rounding; track-specific weights/eligibility/CSAT are intentionally NULL.

Release gates remain closed: no complete official university calculator golden; no independently reviewed complete rule; no completed correction search; 2028 final guides unverified; source acquisition gaps at SNU, Konkuk, Gachon and Yonsei2027. All publication_allowed flags remain false. Student input integration and admission probability models are absent.

## Executable Rule Engine v2 foundation

`rule_v2.py` now compiles and executes the canonical v2 schema's **27 unique operations**. The duplicate `not` variant in the schema was removed (the retained variant bounds its source locator to 500 characters); this was a schema defect, not a new operation. v1 behavior remains unchanged. Run:

```sh
python3 -B -m unittest discover -s tool/internal_admissions -v
python3 -B tool/internal_admissions/demo_v2.py
```

The first command passes **61 tests** (39 v2, 22 existing). The second executes the existing U1 synthetic fixture through actual map/lookup/add/weighted-mean nodes: grade-A component `86.5`, total `null`, status `partial`, official `false`. This is synthetic arithmetic validation using a documented partial formula, not an official complete worked example or a released university calculator.

`compile_rule(document, Binding(...))` validates schema shape, all node references/cycles/depth/types including unreachable nodes, dataset/row scope, and availability of derived `calc_*` columns before their use. `evaluate(inputs, application=..., input_revision=...)` requires exact year/curriculum/university/campus/track/unit/applicant scope and source/scheme binding. Accepted rank5/rank9 profiles cannot mix; additional achievement/pass/ungraded profiles are explicit. The same rank5 binding still accepts CSAT grades up to9 in its separate row domain. Supplied facts are not document authentication; mock/scenario CSAT outputs are marked simulation.

Decimal strings/integers and JSON decoded with `load_json` are exact; Python floats are rejected. Exact rational intermediates preserve repeating division until an explicit half-up/truncate `round` node. An unrounded nonterminating output is unknown instead of silently approximated. Missing values, zero denominators, empty aggregates/predicate sets, absent lookup keys and unknown filter membership retain reasons. Three-valued AND/OR/NOT and lazy IF preserve unknown. Missing exclusions carry counts/reasons in trace. Map rows copy input and never overwrite original facts. Node/source/input/binding hashes and revisions accompany results; no original payload is logged or persisted.

Limits: 10,000 nodes, dependency depth32, 500 rows per domain, 200,000 evaluation steps, bounded document depth/size, lookup500, numeric magnitude/bit budgets. Unknown top-N cutoff ties remain `TIE_POLICY_UNRESOLVED`; `include_all` is supported, but the design does not specify directions for `official_tiebreak` fields, so a cutoff tie remains unknown under that policy. Dataset/row schemas are intentionally finite and flattened adapters are required for full CourseFacts and CSAT snapshots. In particular the current DSL cannot select CSAT rows by `area` because that field is not in its predicate allowlist; no area-specific university minimum is claimed.

`Binding` must come from a trusted server catalog. The evaluator does not fetch sources, prove their hashes, determine supersession/effective dates, authenticate users or check current database permissions. Those selection/access/revocation checks remain caller responsibilities. It enforces the supplied active/stage/applicability flags and keeps publication off unless explicit source/review/example gates pass. A complete total requires an explicit catalog completeness declaration; U1 still has no B-group coefficient/full qualitative stage and therefore has no total. No full official calculator golden, probability model, outcome comparison, HTTP service, persistent result store, real-student execution or production deployment was added.

# Historical grade estimation — reproducible offline candidate

Owner 2026-12-06 revised policy permits D after A/B/C are ruled out. This candidate
reuses reviewed TASK19 / TASK03-B rows through the existing same-exam reference
snapshot. It does not write DB, invoke Provider, regrade a stored result, or publish
new grading data. Source files and SHA256 hashes are pinned in every output.

## Reproduce

```sh
python3 tool/grade_estimation.py
PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tool -p test_grade_estimation.py -v
```

`model_results.json` includes all predictions, exclusions, selected and comparison
models, per-boundary errors, training IDs, inner folds, outer folds and source URLs.
`qualified_candidates.json` contains the three limited-confidence D candidates only.
`policy.json` records both prespecified protocols; the first protocol is preserved.

## Input and precedence contract

`estimate` / `estimate_pooled(target, rows, higher_priority_status)` require
`{A: not_applicable, B: absent, C: absent}` exactly. A/B/C unknown, failed, present or
unresolved blocks D. A resolver must recheck current policy and the same target's
newer direct source before consuming the candidate. This model must not replace an
available official absolute rule, official raw cutoff or external same-exam curve.

The target and sources carry school grade, curriculum, exam type, administration
year/month, subject, elective, maximum, grade system, assessment method and exam ID.
Every prediction input must match all fields except year and have a **strictly older
year**. Same-target, same-year, future, conflicting duplicate/revision, unknown
curriculum, non-9-grade, absolute and unsupported/missing grade3 Korean/math elective
contexts are blocked. No standard-score inversion, normal distribution assumption,
population proxy, interpolated score distribution or borrowed other-month cut is used.

The current adapter covers the existing KICE academic2022–2027 common/elective source
cohort only, preserving the already documented curriculum boundary. It makes no
claim to validate all 655 registered subjects or high1/high2 revised curricula.

## Prespecified protocols and actual results

1. **Strict v1**: minimum2 prior years to fit; earlier inner folds choose median vs
   latest-prior, latest historical year is separate outer validation. Requires4 prior
   years per target. 66 masked cohorts, 51 with enough history, 31 passing and20 failing;
   15 insufficient. **0 currently missing target keys** qualify under this protocol.
2. **Month-calibration v2**: target input remains exactly the same month. Algorithm
   calibration alone may use another month within the identical grade/curriculum/
   subject/elective/type/maximum/system. Last pre-target historical year is outer;
   older inner folds select the model. Minimum2 inner folds, minimum2 years in each
   outer prediction, minimum2 same-month years for target. Every outer month must
   pass, so a failing month cannot be hidden by averaging. The gate was specified
   before evaluating v2 and retains v1 error limits.

Fixed gates: cutoff endpoint MAE <=4% of maximum; max error <=12%; equal-score-grid
interval exact agreement >=60%; interval endpoint distance <=1 for >=95% of grid.
The grid is0,0.5,...,maximum, equally weighted. It is **not real student accuracy**.

206 recent-three-year answer-key targets (not subjects):186 already have higher
priority or require their official absolute policy;20 were D evaluation targets.
V2 qualifies3, blocks15 for insufficient inner folds and2 for outer error gates.

| 2026 June grade3 elective | Outer MAE / max points | Uniform grid interval exact | Within1 |
|---|---:|---:|---:|
| Math geometry | 2.96875 /5.5 |61.6915%|100%|
| Math calculus |2.6875 /4.0|64.6766%|100%|
| Math probability/statistics |3.375 /5.5|63.1841%|100%|
| Korean language/media (blocked) |3.53125 /5.5|59.7015%|100%|
| Korean speech/writing (blocked) |4.9375 /7.0|45.2736%|99.5025%|

For these5 evaluations: inner2024 June/September, outer2025 June, actual target2026
June. Source inputs for the final3 predictions are2023/2024/2025 **June only**.
Inner single-prior predictions tie across models, so median is the fixed tie-break;
this is **not evidence that median outperforms latest-prior**. Full-v1 comparison
contains nontrivial model comparisons where the longer history exists.

`bands` are8 low/high raw-cut boundaries. Historical median retains the input's
raw-reference intervals; they are **not calibrated statistical prediction intervals**.
`grade_interval` returns the range of grades consistent with those bounds. Consumers
must preserve this range and label it **추정**, never collapse to a fabricated exact
official grade. `confidence=LIMITED_FAMILY_CALIBRATION` is an evidence label, not a
probability. No probability or actual-student precision claim is supported.

## Validation limits

- External historical raw-cut references are the comparison labels; many original
  sources do not claim final official raw conversion. Backtest measures reproduction
  of those references, not official issued grades.
- No target score distribution, student frequencies, reliable actual student grade
  labels or target difficulty information are available here.
- `empirical_student_grade_agreement=NOT_TESTED`.
- Exam-event chronology is strictly guarded. Original historical publication/revision
  availability cannot be proved from current retrieval timestamps, so an as-of-live
  historical forecast is **NOT_TESTED**. The experiment is retrospective masked
  replay using a pinned present-day archive. This remaining vintage limitation is
  retained, not silently treated as leakage-proof live predictive validation.
- Only one outer exam per candidate is available. Small-sample uncertainty and
  changing difficulty limit generalization; no broad readiness or production claim.
-25 automated tests PASS: precedence, disjoint selection/outer, future/same-target
  exclusion, strict cohorts, unsupported schemes/electives, interval/decimal boundary,
  fixed gating, every-month gating, inner ties, immutable inputs and source revisions.

## Preservation review

1. No new student historical fact; estimation time/model provenance is separate.
2. Immutable input file hashes, curve revisions, URLs and IDs reproduce outputs.
3. No UPDATE/delete of score, attempt or source data; candidate versions are separate.
4. No student identity queried or modified; caller's account isolation remains intact.
5. A derived practice estimate is neither an issued result nor admissions outcome.
6. No personal data collection/transmission, access or retention changes.
7. Raw score, actual grade and prior estimates remain distinct; model version and
   uncertainty travel with any future derived snapshot.

Parent task owns DB/Flutter integration, official Wiki publication and release
approval. This directory is evidence/source code, not a second handoff Wiki.

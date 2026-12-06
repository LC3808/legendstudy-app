# Official exam policy and exact-point candidates — 2026-12-06

CANDIDATE ONLY. No production DB writes, activation, Provider calls or changes to existing answer keys/results. Existing answer-key READY status is not expanded by this package.

## Exact scope

- Official exam inventory: 45 exams executed in 2024–2026; production Registry snapshot: 41 exams / 655 subjects. Four unregistered exams remain outside the 655-subject denominator.
- `official_statistics.json`: the actual Seoul Education Office statistics for all 36 national exams (12 per execution year), including 2026 October G1/G2/G3. Source URL, original archive entry, SHA-256, worksheet and original score-basis declarations are preserved.
- `policies.json`: exact exam UUID + exam-subject UUID + subject UUID + paper variant + source version. National English/history and integrated inquiry: 93 mapped policies (75 absolute / 18 relative). Additional KICE records are reported in `test_results.json` and the final coverage summary.
- Missing Registry subject: 2025-09 G1 history. Do not invent its UUID. The other unregistered policies belong to 2026 October exams. Existing subject identifiers are unchanged.
- A raw-grade rule is enabled only by exact-exam official raw thresholds. Official relative standard-score boundaries remain separate and **must not be used as raw-score cutoffs**. No official B relative raw thresholds were found in these source sheets. Percentile inverse/model output is not relabeled B.
- 2024 G1 inquiry and 2025-03 G1 inquiry: absolute nine grades. 2025 G1 June/September/October and 2026 G1/G2 inquiry: relative nine grades. Internal school five-grade assessment is not substituted for national-exam grading.
- Curriculum edition and execution day remain null where the actual source does not establish them. A 2026 school guide corroborates inquiry assessment scope but is a plan, not proof of an actual day. Six KICE result releases and 2026 June HWPX state actual execution days. 2025-06 G1 guide explicitly states 2025-06-04. No other dates are inferred from EBS opaque IDs or publication dates.

## Additional scoring candidates

`fractional_packages.json`: 13 papers / 325 questions, each explicitly printed decimal point read by PyMuPDF and pdfplumber, exact Decimal total 50. No float rounding or integer conversion. Remaining five: three answer-table extraction failures, two duplicate question-number ambiguities. All 18 original fractional-paper records remain tracked; engine capability and source readiness are distinct.

`unique_points_packages.json`: 2025-06 G1 Korean, English, history (3 papers / 110 questions). The **same-exam official guide page 3** supplies allowed point set {2,3}, question count 45/45/20 and total 100/100/50. Explicit printed marks and two-reader answer tables are preserved. Residual equals number of unknown questions × official minimum 2; therefore every unknown must equal 2. Any higher value would exceed the official total. This proof is not an assumed default and cannot be transferred to other exams. The guide page was actually rendered and visually checked. Individual question-page visual and final-correction review are still pending.

Disjoint registered-subject partition: 186 existing READY + 22 earlier integer-math candidates + 13 decimal candidates + 3 unique-point candidates + 431 unresolved = 655. The 38 new candidates are **not published/READY**: the 22 have previous visual checks but need final correction clearance; the 16 newly extracted need visual/final correction clearance. The legacy operational SQL remains blocked by its `FINAL_CORRECTION_REVIEW_PENDING` guard.

## Reproducibility and checks

1. Preserve original downloads in `/private/tmp/mock-grade-policy` and `/private/tmp/legendstudy-mock-evidence`; source URLs/hashes are durable in the JSON. No source PDF is modified or moved.
2. Run `build_official_policies.py` with python-calamine against original XLS/XLSX; actual-exam identity comes from archive-entry titles, not third-party summaries.
3. Run `append_kice_policies.py` for actual KICE result-release PDFs and original Ministry HWPX. PDF table cells and independent clipped text agree; HWPX table cells and linear text agree.
4. Run repository `tool/extract_three_year_mock_sources.py --cache /private/tmp/legendstudy-mock-evidence --fractional-only`.
5. Run `build_unique_points.py`, then `test_policy_data.py`. The test verifies exact UUID scopes, unique variants, all nine threshold boundaries including fractional boundary neighbors, decimal totals, no overlap and fail-closed production flags.

The existing DB engine agent owns operational SQL and isolated grading contract tests. This directory contains data candidates only. Login/UI/device testing and AI grading are not claimed by this artifact.

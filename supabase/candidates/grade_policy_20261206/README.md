# Grade policy and exact decimal scoring — CANDIDATE ONLY

No production migration, publication, score rewrite, batch recalculation, Provider call, or app activation occurred. Apply only after separate Owner approval. Existing result-snapshot installation is a prerequisite; its SQL is not to be rerun after this extension.

## Preservation review

1. Source facts remain `mock_exam_attempts` and `mock_exam_answers`; their UUIDs, raw scores and original grading result are never overwritten by recalculation.
2. The prior result snapshot remains immutable. New policy derivations are append-only, separately timestamped and versioned. Explicit source-attempt deletion still cascades its derived records.
3. Actual report grade remains independent of estimated/derived grades. No new manual-grade entry channel is introduced. Existing device manual-score records are separate and untouched.
4. Every policy anchors exact existing key UUID/version and exam/subject/elective/year/grade/max-score scope. Unknown runtime exam-date/curriculum stays NULL; verified source context is preserved in source.assessment_context rather than invented into Registry.
5. RLS and private execution prevent another account reading or recalculating a student's results. Existing original RPC ACLs and account lifecycle checks remain.
6. Aggregate dry-run stores no student identities. No QA/student exclusion is inferred. Historical source rows and their original acquisition timestamps are preserved.
7. Future model/policy updates append a new version and derivation. Withdrawal/activation events are append-only audited. No page-load recalculation or full-history query is added.

## Contract

Precedence: A official absolute; B official same-exam raw boundary; C same-exam external estimate; D calibrated internal estimate; E unavailable. Official **standard-score** boundaries are not raw-score thresholds. Grade counts remain explicit (2–9; 5 is not silently converted to 9). Policies with only standard-score data stay excluded.

`grade_kind` remains confirmed/estimated/unavailable. `grade_basis.method` differentiates official_absolute / official_raw / external_estimate / internal_estimate. Internal-model uncertainty bands preserve the source historical ranges; they are not probability intervals. Compact model evidence points to versioned local files and SHA256, with assessment context, source curve IDs and limitations. The canonical complete model/backtest evidence remains under data/mock_expansion/grade_estimation_20261206.

`list_own_mock_results` keeps its parameters and user filtering. Its latest projection adds grade_count, grade_calculated_at and grade_derivation_version. Existing raw result and actual_grade fields remain untouched. Existing `fetch_own_mock_attempt` is byte-identical and returns original scoring output, not a rewritten grade.

`policy_payload.json` is the shared Flutter/SQL input. `tool/build_grade_policy_candidate.py` deterministically builds payload and SQL from official policies plus validated D candidates using `runtime_key_scope.json` (read-only public Registry metadata). C uses the existing 357-key exact-exam binding package. No cross-exam fallback is introduced.

## Decimal compatibility

Engine `mixed-v3-decimal` reuses v2 answer validation, normalizing only validation weights, then computes weighted sums using PostgreSQL exact numeric. Points allow up to three fractional digits. Existing exam maximum remains integer (real examined fractional papers total 50). Mixed-v1/v2 remain integer-only. The old availability view excludes v3; the opt-in `_v3` view includes it. Original submit/fetch signatures are unchanged, while the submit version gate admits v3 only when enabled.

The generated `awarded_points` column is recreated as numeric with the same expression and authenticated SELECT grant. Existing source row JSON hashes must match before/after. No downcast rollback is allowed after fractional data exist. New decimal submissions are blocked while disabled; existing UUID retries and saved detail remain readable.

## Exact application sequence (Owner, after approval)

0. Apply and validate the separately reviewed mock_results_20261206 base package once. Preserve its receipts. No retrospective backfill without its separate approval.
1. Run `00_preflight.sql`: stop on drift/missing prerequisite/existing extension. Save original row hashes, privileges and counts.
2. Run `01_grade_policy.sql`: creates private policy/history/control tables and latest-result projection. Policy and decimal flags are initially OFF; no existing record is recalculated.
3. Run `02_decimal_scoring.sql`: exact numeric compatibility, v3 engine and opt-in view. New decimal submissions remain OFF.
4. Run `03_policy_seed.sql`: reviewed exact-key policy candidates; does not publish answer keys or change Registry, nor recalculate existing attempts. Stop on collision or scope mismatch; do not force overwrite.
5. Run `04_validate.sql`: compare original source hashes/counts to step 1, confirm RLS/private execution/unchanged detail RPC/legacy v3 exclusion. Original submit hash intentionally changes only for the v3 gate; v1/v2 behavioral compatibility is independently tested.
6. Obtain separate activation approval, then `06_enable_after_approval.sql`. This is not a historical regrading command.
7. Run `07_dry_run.sql` for a read-only preview over installed snapshots. Unsnapshotted attempts are reported separately, not silently omitted. The existing30-record offline dry-run is identity-free and does not populate production tables.
8. Any future approved historical recalculation must name a bounded set of attempt UUIDs, run preview first, then `recalculate_mock_grade(uuid,'backfill')` as privileged SQL. Repeated identical policy/input calls are no-ops. No blanket operational batch is supplied or executed here.

## Independent containment / resume

`05_disable.sql` atomically disables policy projection/capture and new decimal submissions; revokes opt-in view reads. Existing integer scoring, saved source results, original snapshots, policy/event/derivation histories and fractional details are retained. It does not re-run original migrations, drop tables, cast numeric data back to integers, alter original score values or revert to an incompatible function implementation. Reapply using `06_enable_after_approval.sql` after validation, never by rerunning CREATE/ALTER install files. Previously derived rows are reused; no recalculation is triggered by resume.

If a schema-install transaction fails, its own BEGIN/COMMIT unit rolls back. If policy install succeeds but decimal install fails, leave control flags OFF; use the containment package after reviewing which objects exist. No app rollout depends on partially installed v3.

## Evidence and limits

Run `python3 tool/test_grade_policy_sql.py` for the existing51 checks plus policy/decimal extension. `isolated_test_results.json` records the latest completed run. `decimal_flutter_fixture.json` is an actual synthetic submit/list/fetch result. `flutter_parity_fixture.json` is actual isolated preview output at every shared policy boundary±0.001; its scores deliberately exercise numeric calculation, not claims that a student submitted those fractional totals.

Real extracted fractional paper weights are independently exercised through the engine; source visual/final-correction status remains controlled by the source package and is not promoted to publication approval. Real device, production new-schema execution, approved historical recalculation and actual official score-report entry remain NOT TESTED.

## Final disjoint scope and read-only dry-run

The prior 254-key report was an aggregation error, not an operational change. The read-only current Registry is 41 exams / 655 exam-subject occurrences / **206 current published keys** for execution years 2024–2026.

- Published keys206: A19 / B0 / C166 / D3 / E18 (mutually exclusive strongest evidence).
- Subjects with published keys186: A15 / B0 / C155 / D3 / E13.
- Registered subjects without keys469: official raw/absolute policy evidence exists for75, but this does not create an answer key or make automatic scoring available;394 have no applicable raw-grade evidence. Official standard-score tables alone are not applicable raw cutoffs.
- Shared new policy payload: A18 exact current keys plus D3 validated model candidates. Existing C bindings and the remaining preexisting A evidence are reused, not duplicated. All new policies remain undeployed.
- Existing30 production attempts (identity-free, read-only grouped scan): A1 / B0 / C19 / D0 / E10 after candidate policy resolution. Source grades remain NULL for all30; no stored result was updated.

The10 E records are specifically: 2022 high3 mathematics/calculus5 records (outside the current2024–2026 estimation target scope; no same-exam verified raw threshold), 2025 CSAT Korean-language/writing1, Korean-language/media1 and mathematics/geometry1 (same-exam raw boundaries unavailable; model inner-fold evidence insufficient), 2026 June high3 Korean language/writing1 and language/media1 (same-exam raw boundaries unavailable; candidate model failed held-out quality gate). Full UUID metadata and reasons are in production_grade_dry_run.json. The former E2026 June English record is resolved in the dry-run by newly verified exact-exam official absolute rules, not by subject-only inference.

Real fractional13 papers/325 questions were exercised in the isolated numeric engine (all/wrong/partial). Three unique integer-point papers/110 questions are **EXTRACTED_ONLY** in the source package; this DB extension does not seed or publish those keys. Source correction/visual gates and publication approvals remain separate.

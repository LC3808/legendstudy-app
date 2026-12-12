# Mock result snapshot candidate — 2026-12-06

**A DEPLOYED on 2026-12-06 19:45:42 KST with explicit Owner approval** as `20261206104542_app90_mock_result_snapshot_a`. Files00/01/02/03 were executed in one transaction with bounded locks/timeouts; capture is enabled,357 existing reference bindings installed, historical backfill0. Do not re-run installation. Runtime rollback test passed; iPhone same-account end-to-end confirmation is pending. See `data/mock_expansion/app90_release_20261206/score_a_production/verification.json`. B/C/D and other operational packages remain undeployed. Existing APP88/APP89 `submit_mock_attempt` and
`fetch_own_mock_attempt` signatures, bodies, permissions, immutable attempts/answers are preserved.

1. `00_preflight.sql`: read-only hashes, RLS, source row counts/digests. Stop on drift.
2. `01_install.sql`: two additive RLS tables; internal guarded capture installed OFF; two owner-only read RPCs.
3. `02_bind_reviewed_cutoffs.sql`: 357 existing keys / eight pinned same-exam raw references each;
   79 cross-exam inferred-key mappings and 7 unconfirmed absolute-rule mappings deliberately excluded. No new cutoff values. Enables capture only after the entire seed succeeds.
4. `03_validate.sql`: existing function hashes/ACL, original source row digests, new contract.
5. `06_backfill_dry_run.sql`: aggregate historic source coverage; no historical writes.
6. `07_backfill_after_approval.sql`: **separate approval**. Active canonical accounts only;
   short write lock, ordered/idempotent derivation, 5,000-row safety bound. Existing direct-entry
   records are not read as automatic source and are never updated.
7. `04_rollback.sql`: disable new capture and revoke new API execution; retain all derived records.
   `05_resume.sql`: restore the exact preserved installation after inspection. Do not rerun CREATE TABLE.

01 leaves capture OFF; 02 binds reviewed evidence and enables capture atomically.
Submissions between 01 and 02 retain their original score and are listed by the explicit
backfill dry-run. Do not infer publication from this package. Old APP requests do not need
new arguments. Owner should inspect 03 before releasing the new app. No production source data,
existing privileges, Credit, payment, notifications or badge policies are changed.

## Contract

`list_own_mock_results(p_limit=20,p_before_at=NULL,p_before_id=NULL,p_year=NULL,
p_grade_level=NULL,p_subject_id=NULL,p_attempt_id=NULL)` -> JSON array, max 50.
Stable `(submitted_at DESC, attempt_id DESC)` cursor; all filters run before pagination.
`own_mock_result_filters()` -> `{years, grade_levels, subjects:[{id,label}]}` from all of the
current user's snapshots, canonical `subjects.name` and one entry per UUID. Both RPCs check
`auth.uid()` and the existing account lifecycle guard. Public/anon/service-role execution denied.

The returned `attempt_id` opens the unchanged result-detail RPC. Server capture stores
exam/subject metadata, raw totals, applicable grade/source/version and capture time. All original
raw/answer facts remain untouched. `actual_grade` is NULL: even an exact official absolute-rule
calculation is not an issued score report. `grade_kind=confirmed` means applicable absolute rule;
relative estimates remain `estimated`, no compatible evidence means `unavailable`.

A snapshot is created atomically with a new attempt; identical retry reuses it. A failure rolls
back that new attempt transaction, so the existing app keeps its local submitted answers and
retries the same UUID. No false DB-saved state. Historical capture is separate, uses current
Registry metadata explicitly marked `backfill_current_registry`, retains original submitted time,
and cannot claim historical title/grade capture that never occurred.

`attempt_number` reserves original-source attempts even before backfill; new captures also
serialize with an advisory lock. It is an immutable per-user/exam-subject/variant sequence,
not a replacement for chronological `submitted_at`/UUID or a recalculated rank after deletion.
Historical backfill must use the supplied ordered, short-lock procedure. Removed historical
source records cannot be recreated.

## Preservation review

1. `submitted_at` vs `captured_at` and `metadata_origin` are distinct.
2. Existing immutable answer/key/cutoff versions remain the source; evidence copied into grade snapshot.
3. No existing result UPDATE; no retroactive grade overwrite; explicit source deletion cascades only its derivative.
4. Same `auth.users` identity, no secondary student ID.
5. Automatic practice scores belong to Learning History; no admissions decision/outcome inferred.
6. Owner-only RLS/read RPC; no new analytics/export/reidentification surface. Account deletion cascades retained.
7. Expected/range grades are derived estimates, separate from the raw score and official issued grade.

## Binding extension

Use existing published key ID and exactly eight existing published reference IDs in grade order.
One same exam, same normalized subject (or identical occurrence), same elective, one source name,
URL, revision and assessment method; ordered raw boundaries within max score. A selected paper
cannot bind a different elective or empty elective. Amendments create a new binding version;
only `is_current` may change. Existing snapshot source remains immutable. Official/relative
classification must be reviewed from the original source, not inferred from the subject name.

## Runtime limits

No Provider calls. No new polling or paid infrastructure. Two indexed owner reads on LAB entry;
keyset pages, not full user history on every card. Real device/login/operational migration tests
remain NOT TESTED until performed after approval.

## New three-year paper integration boundary

The integrated test loads the 22-paper candidate only in disposable PostgreSQL. Its operational
SQL intentionally raises `FINAL_CORRECTION_REVIEW_PENDING`. The test first verifies this guard
and zero inserted keys, then removes exactly that guard in memory to exercise downstream
submit/list/detail contracts. This is not final-answer authority verification or publication
approval. The source package remains guarded on disk.

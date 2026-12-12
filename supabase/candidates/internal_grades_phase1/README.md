# Internal grades Phase 1 — isolated candidate

No production execution authorized. `candidate.sql` is deliberately outside migrations. All verification uses synthetic data and local PostgreSQL 17 only.

## Preservation review

1. Semester/context/entry cohort and recorded_at are independent historical facts.
2. Each course revision retains context and entered values as an immutable snapshot.
3. Corrections append a revision; current head only is updated. Explicit deletion erases all grade snapshots and retains minimal replay suppression.
4. auth.users identity remains stable; changing current profile cannot alter earlier NEIS pair snapshots.
5. Grade records are Learning; scenario assumptions are Decision and kept separately. Neither is admissions Outcome.
6. Own RLS + auth.uid + account_service_allowed; owner checks in RPC; account cascade. Deletion-pending reads/writes fail closed. Hosted lifecycle/JWT NOT_TESTED.
7. Metrics are a derived versioned RPC projection, not duplicate truth. No metric_snapshot table needed until measured caching is justified.

## Physical model / API

A course record is an editable row with an immutable series of transcript/course/context snapshots in internal_grade_revisions. It avoids six duplicative tables for manually entered single-course revisions. A full document can later link multiple rows using the transcript recognition draft contract. internal_grade_scenarios is segregated and client writes are forbidden; target simulation is not activated.

Supported first input contract: 2015 / pre-2025 entry cohort and 2022 / 2025+ entry cohort, rank9 / rank5 respectively; achievement-only without invented rank. 2015 career category requires achievement-only. Transfers retain source school pair; exceptional entry/curriculum mismatches require explicit policy review rather than guessing. This candidate does not claim all curriculum exception rules are implemented. Subject taxonomy HOLD unchanged; raw subject names/groups are accepted and never seeded as catalog entries.

RPCs: internal_grade_save(id,expected_revision,request_id,context,values); internal_grade_remove(id,expected_revision,request_id); internal_grade_list(); internal_grade_metrics(). Named RPC arguments are p_id/p_expected/p_request/p_context/p_values. Minimum precision is hundredths, positive credits OR units, optional numeric values are NULL. Rank mean is sum(rank*weight)/sum(weight), missing rank/weight excluded, half-up numeric round to two decimal places, groups never combine rank5/rank9/achievement. Production Flutter renders server results; local preview calculation is test-only.

Correction CAS + per-owner advisory lock + request payload hash protect concurrent edits and retries. Requests with different payload under an old request ID fail. Delete purges revisions and makes old requests fail RECORD_DELETED. The minimal tombstone prevents recreation of the same id. No direct client writes, no new operator role.

## Reproduction

Use a NEW local PostgreSQL database, with auth fixture only: apply fixture.sql, candidate.sql, run test_runtime.py (explicit localhost:55479). The script deletes its synthetic user in final cascade verification and is not rerunnable in the same fixture without resetting it. It never accepts a remote URL. Tested 37 scenarios; test-result.json contains the exact list. PostgreSQL fixture emulates auth.uid/account_service_allowed and does not prove Hosted JWT/Storage/full account-deletion worker integration.

Preflight for a future Owner-approved migration: inspect latest deployed lifecycle function/RLS roles and schema collision; reproduce in isolated clone; verify no existing contract is replaced. Rollback before user adoption: remove only these candidate functions/tables in dependency order in the isolated fixture. After actual user adoption, stop new writes via feature policy and preserve data; destructive DROP is not an authorized production rollback.

OCR contract transcript_draft.dart carries page/region/column/engine/source revision and owner. Existing device OCR can implement its adapter, but full table/multipage/PDF recognition is NOT_IMPLEMENTED; no paid call or automatic confirmed save.

Verification: 37 isolated SQL checks PASS; six Flutter domain/OCR tests PASS; focused Dart analyze no issues. Exact tie rounding 1.125→1.13 passes in SQL and Dart. Immutable assessment scheme revision1 is recorded; catalog status PILOT_REVIEW_REQUIRED explicitly gates official field/source finalization. 2022 and achievement-only omit standard deviation; exceptional cohort mapping and full national course registry remain unsupported/review-required. No production effects.

Independent review correction: distribution members must be JSON numbers, never NULL, numeric strings, text, boolean, arrays, or scalars. Empty and partial-NULL distributions fail. Numeric decimal distribution summing exactly100 passes. Nine new SQL regression checks added; 37 total PASS. Whole optional distribution=NULL remains an absent field, not a distribution member.

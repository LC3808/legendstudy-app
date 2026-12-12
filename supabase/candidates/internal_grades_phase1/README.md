# Internal grades Phase 1 — isolated executable candidate

Updated 2026-12-12 under the Owner's implementation authorization. This is outside `migrations/`; no hosted database change, real student data, or release is included. Official product/status authority remains `origin/main:wiki/`.

## Preservation review before storage changes

1. Academic year/semester/cohort are occurrence context; `recorded_at` is server recording time. Catalog effective academic years do not use today's date to reinterpret a past term.
2. Every correction retains the previous context and values, including the recorded assessment revision. Revision 1 catalog rows remain historical; new saves use revision 2.
3. Corrections append snapshots and update only the head. Academic year/grade/semester are identity: a different term needs a new record ID. School corrections append without overwriting earlier school snapshots. Explicit erasure removes all revisions; minimal request hashes/tombstones prevent replay resurrection.
4. Existing `auth.users` is the student identity; a current profile change cannot rewrite a term's NEIS pair. Research identity/data are not introduced.
5. Grades are Learning facts. Inactive scenarios remain separate Decision assumptions; no admissions Outcome or prediction is synthesized.
6. Owner RLS, `auth.uid()`, `account_service_allowed()`, client direct-write revocation, and account-delete cascades apply. Pending accounts cannot read or mutate these facts. Hosted JWT/lifecycle-worker integration remains NOT_TESTED.
7. Rank metrics remain derived, versioned projections with exact PostgreSQL numeric arithmetic. No duplicate metric store or warehouse is added.

## Existing storage and RPC contract retained

`internal_grade_records/revisions/requests` retain the existing course-level immutable snapshots; this iteration does not implement the full document/transcript batch API or the 50-table design. `internal_grade_scenarios` is inactive and client writes remain forbidden. No parallel grade database or new operator role is created.

Existing RPC arguments remain `internal_grade_save(p_id,p_expected,p_request,p_context,p_values)`, `internal_grade_remove(p_id,p_expected,p_request)`, `internal_grade_list()`, `internal_grade_metrics()`. Save/list DTOs remain `{id,revision,context,values}`. The request signature uses the submitted payload before server normalization, so retries return the exact historical revision even after a later correction. Payload changes require a new request ID.

Optional additive `values` fields:

| Field | Contract |
|---|---|
| `course_profile` | `standard`, `achievement_ae`, `achievement_ac`, `liberal_arts`, `outside_school` |
| `completion_status` | `unknown` (default), `completed`, `not_taken`, `not_completed`, `retaken`, `substituted` |
| `completion_mark` | `P` only for `pass`/`liberal_arts`; never achievement or rank |
| `earned_credits` | Exact nonnegative decimal, including 0; distinct from positive planned `credits`/`units`; cannot exceed known credits |
| `recording_context` | `document_kind=internal_report/student_record`, `delivery=regular/joint/online/outside`, `record_academic_year`, optional `exception_evidence`/`notes` |
| `replaces_course_key` | Prior record UUID for retaken/substituted; same owner and curriculum, no self/cycle/fork |

Missing/null recording-context fields normalize to `internal_report`, `regular`, and the term academic year. Scheme defaults the profile: rank5/rank9→standard; achievement→achievement_ae; pass→liberal_arts; ungraded→outside_school. Outside-school explicitly requires delivery=outside. Server-owned output fields are `assessment_scheme_revision=2` and `distribution_validation=absent/incomplete/rounded_complete/exact_total`; clients cannot override their computed values.

## Supported validation

- rank5/2022 and rank9/2015 stay separate. `achievement`, `pass`, and `ungraded` cannot carry rank. P is accepted only in the completion field. Achievement AC allows A–C and forbids numeric grade fields/distributions; AE allows A–E. 2022 omits standard deviation.
- Effective recorded year begins 2025 for 2022 and 2018 for 2015. No invented end year is applied. 2027 under the existing 2022 curriculum is tested. Unknown curricula remain unsupported. Entry-year mismatch requires an explicit original exception note rather than automatic cohort reassignment. A term before entry year is rejected.
- 2022 AE-only, joint/online delivery, and a rank5 enrollment≤5 row omitting rank require an original exception note. Joint/online rank is rejected. This records the supplied evidence; it does not verify a national subject registry or certify arbitrary free-text evidence.
- All present numeric facts must be JSON numbers; numeric strings/booleans/NaN-like strings are rejected. Numeric values have at most two decimals. Weight is positive credits OR units, never both. Unknown fields are not promoted into a national taxonomy.
- `not_taken` has no grade/credit facts. A student-record `not_completed` row also has no numeric/achievement/mark facts. Internal-report scores may be retained separately in a not-completed snapshot but are excluded from rank metrics. Completion is never inferred from a low score or attendance unknown to this service.
- 2022 distribution values have at most one decimal. A complete A–E distribution permits `abs(sum−100)≤0.25`; 99.9/100.1 are preserved. Partial distributions are retained with `incomplete`, never claimed to have passed the complete-sum check. NULL members/strings/nonobjects/empty objects fail. Legacy 2015 still uses the prior exact-total rule; broader 2015 profile-specific rounding needs separate source review.
- Replacements preserve old snapshots and suppress the replaced row from current metrics. The list retains current facts for review. Explicit deletion of a replacing row removes that relationship from the current projection; historical snapshots are not mutated.

Rank metrics use `Σrank×weight/Σweight`, excluding missing rank/weight and not-taken/not-completed/replaced rows, with one final half-up rounding to two decimals. Scheme groups stay separate; pass/achievement/ungraded averages remain NULL. Planned credits are not earned-credit totals or graduation eligibility. Profile source catalog status remains `PILOT_REVIEW_REQUIRED`; installing SQL is not source validation.

## Actual verification and reproduction

`python3 supabase/candidates/internal_grades_phase1/run_local_tests.py` creates a new PostgreSQL 17 cluster using Homebrew binaries, refuses an occupied localhost port 55479, installs the synthetic auth fixture and candidate, runs the assertions, stops the cluster, and removes its files. It does not accept remote URLs or reset any existing database. `test_runtime.py` is the inner fixture runner, not a production validation script.

**117 checks PASS**, exact names in `test-result.json`: numeric/profile/record-year/rounded-distribution cases, historical retry, payload binding, stale CAS, concurrent correction (one winner), concurrent identical request (one result), concurrent delete versus correction (one winner), immutable term, school revision preservation, owner and guest isolation, all direct updates/deletes forbidden, pending account read/write/delete denial, replacement ownership/curriculum/self/cycle/fork, weighted rounding 1.125→1.13, erasure/replay suppression, and account cascade including a nonempty inactive scenario fixture.

Limits: synthetic `auth.uid`/account gate is not Hosted JWT or the real deletion worker; no file storage/provider is involved. No full transcript batch transaction, source-document persistence, national subject/profile registry verification, credit-completion inference, six-semester coverage claim, or university conversion is implemented by this candidate. The remaining full-system/API design is not marked complete by these tests.

Before a separately authorized deployment: compare actual hosted schema and current lifecycle functions/ACLs, test in an isolated clone, inspect name collisions and data migration, then obtain production execution authorization. Local rollback is removing this disposable cluster. Destructive production DROP is not a rollback policy for adopted student data.

## Independent Codex implementation review

This was a Codex correctness pass, not a Claude review or an extra approval gate. Confirmed defects fixed: a NULL lifecycle gate now denies both mutations (`IS NOT TRUE`); replacement UUIDs require a hyphenated UUID string and normalize case after request hashing, preventing fork/projection mismatches; corrections cannot change a replacement target to another curriculum while an incoming current relationship exists. Four indexes now cover records(user_id,deleted,id), revisions(user_id,id,revision), requests(record_id), and scenarios(user_id). The request primary key already begins with user_id. Positive revisions and object snapshots also have table checks.

Added malformed JSON/boolean/null/negative cases, uppercase replacement suppression/fork cases, incoming-scope correction, NULL lifecycle denial, and index-presence assertions. Small synthetic fixtures verify behavior and installed indexes; they are not a production workload benchmark or evidence of latency/selectivity at scale. Hosted query plans, actual data volume, and deletion-worker behavior still require isolated-clone validation before deployment.

## Atomic batch and server draft milestone — 2026-12-12

The final Owner implementation instruction authorizes this isolated continuation. Two narrowly scoped tables were added, not the full planned schema: `internal_grade_command_requests` contains operation/hash/result references; `internal_grade_drafts` contains one current unconfirmed working payload per owner. Both use owner RLS, revoke client writes, and cascade from `auth.users`. Their owner primary keys also cover account-erasure access paths. Draft overwrite is explicitly a transient editor-state operation, not an overwrite of confirmed academic history. No prior draft bodies are archived in receipts.

`internal_grade_save_batch(p_request uuid,p_items jsonb)` accepts 1–100 items, each exactly `{id,expected_revision,context,values}`, with a 1 MiB JSONB-text byte cap. Items require unique UUIDs (case-insensitive), nonnegative integer revisions and the existing grade validator. The owner transaction lock covers preflight, every existing save call, and a batch receipt. Any invalid item, foreign owner, stale CAS or duplicate source aborts the entire transaction, including child receipts. The return is `GradeCourse[]` in input order. A new replacement target within the same batch must precede its dependent item. This version does not silently reorder user input or create undeclared target records.

Request UUIDs share a collision boundary with legacy single saves/removes and draft operations. A successful batch receipt stores only exact record IDs/revisions. Retries return those historical revisions after later corrections; erasing any returned record makes a batch replay fail `RECORD_DELETED` rather than recreate it. Failed transactions leave no successful receipt; the same unchanged request can be retried after resolving its external conflict.

### Typed temporary drafts

- `internal_grade_draft_get()` returns `{revision,payload,updated_at}`; an absent or unreadable owner draft returns `{revision:0,payload:null,updated_at:null}`.
- `internal_grade_draft_save(p_request,p_expected,p_payload)` saves `{version:1,context:{...partial academic fields},rows:[{id,expected_revision,values:{...partial grade fields}}]}`. Empty rows and incomplete typed fields are allowed; maximum 100 rows and 128 KiB JSONB-text bytes. Present numbers must be numeric JSON, nonnegative and at most hundredths. Draft facts need not yet satisfy the confirmed grade profile.
- `internal_grade_draft_remove(p_request,p_expected)` erases the current payload and advances a generation tombstone. Next save uses the returned revision; revision 0 does not reset after deletion.
- Same save request replays while its revision is current. After a newer save it returns `DRAFT_CHANGED`; after deletion it returns `RECORD_DELETED`. A repeated delete returns its original null-payload DTO and cannot erase a subsequently created draft.

The exact field allowlist is in the validator and [executable OpenAPI](openapi.json). Top-level or nested photo/image/base64/raw-OCR/student-name/email/extra metadata keys are rejected. Explicitly reviewed OCR provenance contains only `source_sha256`, `source_row`, `engine_version`, and `user_confirmed=true`. Typed subject/evidence/notes remain private user input; this structural validator is not a semantic PII-redaction service. No source image, source PDF, raw OCR transcript, public sharing, research import, or paid AI is added. Draft expiration/production retention policy is not invented by this isolated candidate; explicit removal and account erasure are implemented.

### OCR duplicate boundary

Confirmed single-course writes reject a second active record for the same owner/source hash/source-row key. Hash case and surrounding row-key spaces normalize before comparison; original submitted payload still binds the request receipt. Batch preflight additionally rejects a **new ID** when that owner's pre-mutation active records already contain the source-file hash, even if a new parse changes row labels or the supplied semester. Checking before any mutation permits a first-time multi-row file in one atomic batch. Existing IDs can be corrected; their academic term remains immutable. After all active rows of that source are explicitly erased, a new import can be saved. Missing courses from an already imported file are added through manual entry, not by inventing another source hash. Drafts remain unconfirmed and do not trigger the source uniqueness rule.

The full-file reimport guard is on the batch registration path; the legacy single-course path has the exact hash+row guard. OCR registration must use the batch path. Different photographed bytes produce a different hash; semantic duplication across recaptures is not guaranteed. Original-file hash and stable original page/row ordinal are supplied by the OCR adapter; the backend does not pretend to verify absent source bytes.

### Metric comparison and client parity

Overall metrics add `latest_term`/`prior_term` metadata and `change=latest average−prior average`, with the label **입력한 최근 두 학기 평균 차이**. They use the two latest entered terms ordered by academic year, semester, then grade, within rank5 or rank9 separately. This is separate from the cumulative overall average. Missing rank/weight in either term suppresses `change`; achievement/pass/ungraded comparisons are null. Gaps in entered terms are not filled, and the entered rows do not prove a complete transcript.

The independent Dart review fixed exponent/sub-cent decimal acceptance, JSONB-byte sizing, term ordering, nonrank comparison metadata, decimal credit sums, numeric-integer context normalization, UUID case, disposed preview access, and redirect-following in the loopback review client. Supabase request parameters are snapshotted before awaiting the RPC. Existing grade RPC signatures remain compatible.

### Actual execution evidence

- `run_local_tests.py`: original **117 PASS**, new batch/draft/OCR/metric tests **98 PASS**. Exact lists: [test-result.json](test-result.json), [batch-test-result.json](batch-test-result.json). Includes 100-row acceptance, late-item rollback, concurrent CAS/retry, cross-command request collisions, pending/foreign access, raw-field rejection, erase generation/replay, source duplicate races, two-term comparisons, numeric JSON `2026.0`/revision `1.0`, JSONB byte boundary, and account cascade.
- Local HTTP→PostgreSQL: **10 tests PASS** in `tool/internal_lab_review/test_server.py`. Eight RPCs are allowlisted; no fake success responses.
- Focused Dart: **28 tests PASS**, including 9 new parity/transport regressions in `test/internal_grade_parity_review_test.dart`. Focused analyzer: no issues.
- [openapi.json](openapi.json): full OpenAPI 3.1 specification validation PASS using the existing `/private/tmp/ls-lab-spec-venv` environment. `check_contract.py`: 8 executable RPC routes/arguments and 39 internal references PASS. The full-system Wiki API is still the design authority; this artifact describes the implemented candidate subset.

All database tests create disposable synthetic local PostgreSQL clusters. These results are not Hosted Supabase/JWT/deletion-worker validation, a performance benchmark, production deployment, or an App Store release. Product-wide browser/build/device evidence is handled by the integration owner in the official Wiki.

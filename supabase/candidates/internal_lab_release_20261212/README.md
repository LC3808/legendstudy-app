# Internal LAB release candidate — 2026-12-12

**IMPLEMENTED / isolated SQL TESTED; production DEPLOYMENT_PENDING; public launch BLOCKED.** This is an executable installation candidate, not a deployment record or a second canonical Wiki. The authoritative project handoff is `origin/main:wiki/`. No hosted DDL, student row query, account operation, Storage object operation, or production deployment was performed in preparing this package. Celty/AWS recovery, peer comparison, paid AI and new common queues remain outside this package.

## APP93 production subset, 2026-12-16

The original full candidate above remains undeployed. Only the output of
`python3 free_install.py` was installed. The production transaction omitted
school exam tables, buckets and policies. The ordinary authenticated role uses
the existing grants and owner checks. See app93_enable.sql for activation with
rollback-only grade and target probes. The two placeholders are local subject
IDs, never committed. The 14-day deletion check is follow-up evidence.
app93_results.sql records historical evidence only. Do not run these files as a
migration chain. To suspend both features without losing rows, call
`select internal_lab_release.set_feature('grades',false);` as operator.
The official APP main Wiki tracks availability and deployment evidence.

## Read-only production observation

`metadata-observation.json` records LegendStudy project `stlhijzpjfgwwdgunlsd` catalog-only observation at **2026-12-12 20:50 KST** and a later same-session default-ACL check. No new grade/admissions/school domain relations or capability RPC were installed. Existing `study_sessions`, `mock_exam_result_snapshots`, `student_target_universities`, `account_service_allowed`, own mock/wrong-note readers, lifecycle functions and four private Storage buckets were present. Existing learning event stores are reused; this package creates no second study/mock/wrong-note event store.

The observed lifecycle functions are saved in `observed-lifecycle.sql` **as test evidence only**. They are never installed or overwritten by `install.sql`. Their definition hashes are prerequisites: changes stop installation for review. The existing `account_private.lock_subject(uuid)` uses advisory seed `84612`; old grade mutators used a different owner lock. The generated package injects the existing lifecycle lock at the entry of 12 new mutators before validation and record locks. New personal INSERTs also use the existing `personal_write_gate`. Generic UPDATE hooks are deliberately absent: those would block the trusted pending-account target deletion → goal retirement trigger. Both the write race and that erasure path are exercised locally.

Hosted default ACLs automatically grant new public functions/tables to `anon`, `authenticated` and `service_role`. The package explicitly removes these defaults on new domain objects and restores only allowlisted public RPC roles and authenticated SELECT when a feature is verified and enabled. Hidden helpers, anon mutators and new-domain service-role access are not restored. Existing target/study/mock/account/other-bucket ACLs are unchanged.

## Exact files and order

1. From the reviewed source checkout run `python3 supabase/candidates/internal_lab_release_20261212/verify_manifest.py`. This verifies source, operational input, generated package and isolated test hashes without rebuilding or connecting to a database. A mismatch requires review, regeneration and another isolated run.
2. Owner reviews and explicitly authorizes the hosted installation separately. `preflight.sql` is read-only: new-name collisions, existing Auth/target/Storage dependencies and RLS, lifecycle definition hashes, and **public university IDs only**. It reads no student/auth rows. Save its results. A failure is a stop, not permission to edit existing resources.
3. Apply **only `install.sql`**, once, with stop-on-error (`psql -X -v ON_ERROR_STOP=1 -f .../install.sql` on the Owner's selected connection, or the complete file in SQL Editor). No connection credentials are in this repository. The one transaction includes: grade candidate → admissions candidate → seven verified public catalog seeds → scenario extension → school candidate → lifecycle/ACL/OFF controls → postflight. It replaces the school's isolated-only guard only inside this explicit reviewed package. Never install `fixture.sql`, `observed-lifecycle.sql`, test code, or test attestations on production. Do not run the source candidates individually: their intermediate grants would be visible before the release controls.
4. Run `20-postflight.sql` and save the result. Every feature must be false; new domain tables must have RLS and no external client table access; new RPCs must be inaccessible except the public capability reader and the Storage predicate. Both school buckets are private. The Storage predicate returns false while OFF, so it does not throw permission errors on unrelated bucket queries. An additional restrictive policy protects these two buckets from permissive-policy OR bypass.
5. Perform the **real** checks below using separately authorized test identities, verified JWTs and actual application/storage/worker paths. Set only that feature's corresponding evidence to `PASS_REAL` with an exact evidence URI and timestamp after observing success. `PASS_ISOLATED`, absent timestamps, missing references and missing checks cannot enable a feature. No passing production evidence is supplied by this package.
6. Use `40-guarded-enable.sql` only for the separately authorized feature. It intentionally fails in a fresh installation. Each evidence name is feature-scoped (`grades.auth_jwt`, `targets.owner_isolation`, etc.); one feature's success cannot attest another route. Grade activation does not require school uploads, full-university coverage or paid AI. Targets/personal insights require grades; analysis requires grades and targets. School is independently gated.
7. Refresh PostgREST schema cache through the normal authorized project process if required, then confirm actual APP/WEB behavior and flags. Installation, endpoint reachability, build and public release are separate statuses; none is inferred from these files.

`install.sql` excludes the peer-aggregation migration, fixtures, new AI infrastructure and external conversion HTTP deployment. Seven public source catalog entries remain limited verified components/CSAT-only; no universal total score or admission-probability promise is introduced. The upstream candidate files are unchanged. `manifest.json` pins all six domain/control inputs and the generated install digest. The 2026-12-12 follow-up expands the source catalog to seven bindings across five universities; the rebuilt manifest and isolated run cover that exact catalog.

## Capability contract and OFF/recovery

`public.internal_lab_capabilities()` takes no arguments, returns JSON, and is executable by anon/authenticated. It exposes no owner IDs or evidence:

```json
{"revision":"20261212.1","grades":false,"targets":false,"school_exams":false,"personal_insights":false,"admissions_analysis":false,"peer_comparison":false,"ai_generation":false}
```

Peer comparison and AI generation are constant false, not operator-enableable features here. A consumer must fail closed on a missing RPC, network error, missing key, or a value other than JSON boolean `true`. The production admissions gateway is responsible for enforcing `admissions_analysis` before dispatch (parent-owned gateway implementation/tests). Its disabled response is HTTP 503 `FEATURE_DISABLED`. A capability flag alone is not authorization; existing owner checks/RLS still apply.

Run `30-off.sql` to disable all five features. Disabling grades cascades to targets, personal insights and analysis. `50-recovery.sql` also starts by disabling features and preserves all personal facts, immutable revisions, idempotency receipts, drafts, catalog snapshots and school erasure jobs. Then fix through a separately reviewed additive patch, invalidate affected evidence and repeat real verification before guarded re-enable. Never DROP or overwrite student history to “roll back” a UI release. Reinstalling `install.sql` over existing tables is intentionally rejected.

OFF revokes new API access and denies new school Storage policy authorizations. It does **not** forcibly cancel already executing requests or revoke a previously issued signed URL. Real Storage signed-URL expiry/revocation and physical object purge must be verified before school activation. The current outbox is not a purge worker. Existing account/service operator privileges remain trusted, not a public API permission boundary.

## Concrete activation blockers

| Feature | Required real evidence / remaining work |
| --- | --- |
| Grades (manual/OCR reviewed values, batch, drafts, terms, metrics) | Real Supabase Auth JWT/PostgREST owner/other/anon/expired-token cases; production lifecycle pending/erasing/final-auth removal through the actual worker; APP/WEB account switch and no-cache leak; supported assessment profiles and source/recording-context verification. Photo/PDF originals are not persisted in grade drafts. |
| Targets / saved scenarios | The same checks scoped to target APIs; existing target-university FK/deletion interoperability; seven verified catalog entries and unsupported-result behavior. Complete university coverage is not a prerequisite for grade activation. |
| School materials | All corresponding Auth/APP/WEB checks, real private bucket read/write and signed URL behavior, trusted byte-validation adapter, audited reviewer/rights process, and **actual purge consumer + receipt/retry integration with account deletion**. These integrations are absent/NOT_TESTED. A synthetic SQL approval is not a release procedure. |
| Personal insights | Existing study/mock/wrong-note providers with real JWT, owner isolation and account switch; accurate null/unrecorded data, goal settings and APP/WEB summaries. No peer data enabled. Existing source store presence alone is not this validation. |
| Admissions analysis | Feature-scoped JWT/ownership/APP-WEB checks, deployed TLS/origin/bearer/capability gateway, and verified supported rule outputs. This SQL package does not deploy the Python HTTP service. |

`grades.account_erasure` means the actual grades worker path, not only `DELETE auth.users` in a fixture. The existing live personal-erasure stage explicitly enumerates older app tables, while new grade/goal/draft facts rely on `auth.users ON DELETE CASCADE`. That SQL path passes locally; actual lifecycle end-to-end timing, postconditions and restore restrictions remain **NOT_TESTED**. School's pending physical-object cleanup separately blocks school activation.

Docker 20.10.17 and Supabase CLI 2.114.0 are installed locally, but Docker daemon access returned “Cannot connect to the Docker daemon”. No local Supabase Auth runtime or real verification account was available. **Actual Auth/JWT/Storage API verification is NOT_TESTED.** The PostgreSQL runner's `auth.uid()` GUC is explicitly synthetic and must not be cited as JWT validation.

## Isolated verification

Run `python3 supabase/candidates/internal_lab_release_20261212/test_isolated.py`. It accepts **no DSN/host arguments**, creates a fresh PostgreSQL 17 cluster on random loopback port, uses synthetic identities and Storage metadata, and destroys the cluster in `finally`. It reproduces the observed lifecycle definitions and broad hosted default ACLs. Result details/count/hash are in `test-result.json`.

Coverage includes atomic late installation rollback; default OFF; missing/isolated evidence denial; no client enable; least privilege under hosted defaults; other-bucket preservation; owner isolation; CAS concurrency; batch rollback; idempotency; draft raw-photo rejection; saved scenario separation; school private/derived policy paths; restrictive-policy bypass rejection; lifecycle lock wait → pending denial; target cleanup while pending; data-preserving OFF/re-enable; auth FK cascades; school outbox preservation. The test asserts that raw Storage metadata rows still exist after auth deletion, explicitly preventing a false physical-purge claim. These small synthetic tests do not benchmark production capacity.

## Seven preservation checks applied

1. Original grades and recording context remain facts; corrections keep their revision sequence and timestamps.
2. Imported provenance and source hashes remain in the established domain contracts; original OCR images/text are not added to drafts.
3. OFF/recovery changes availability and privileges, not revision history or destructive UPDATE semantics.
4. Existing `auth.users` identities and target-university relations are reused; there is no new person registry.
5. Actual learning facts, goal/scenario decisions and future outcomes remain separate; no predicted result becomes an observed outcome.
6. Owner RLS, existing lifecycle locks, private storage and exact erasure limitations are checked and documented independently of public availability.
7. Insights remain recomputable from existing event stores; peer/AI activation is absent and no synthetic record enters product installation.

## Follow-up verification — 2026-12-12

The release bundle was regenerated after the verified public catalog expanded to seven bindings/five universities. The actual isolated PostgreSQL 62 checks and manifest verification passed again; the exact new install hash is in `manifest.json` and `test-result.json`. The optional interest-calendar candidate remains a **separate default-OFF package**, not part of this installation.

`test_http_negative.py` made two read-only requests to the live Auth user endpoint using only the project publishable/anon key: missing bearer returned **401**, malformed bearer returned **403**. No valid account token, user creation, student row query or mutation was used. `http-negative-result.json` records **LIVE_AUTH_NEGATIVE_ONLY**. Positive JWT/session, owner isolation over PostgREST, physical Storage access/purge, actual erasure worker, and APP/WEB signed-in flows remain **NOT_TESTED**; these two rejection checks do not mark any feature evidence `PASS_REAL`. Docker daemon remains unavailable on recheck.

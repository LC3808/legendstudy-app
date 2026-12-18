# School exams Phase 1 — isolated candidate

No production migration/deployment. Requires explicit `SET legendstudy.isolated='yes'` in a disposable database. New tables/RPCs are independent from CSAT answer_key_version and wrong-note rollout.

## Preservation review (before storage)

1. Upload/exam/withdraw times distinct; immutable source hash and request payload.
2. Source assets + ordered pages + metadata snapshot; generated content remains separate.
3. Corrections create superseding upload revision; withdrawal is explicit and queues erasure.
4. auth.users identity and captured NEIS pair; profile changes cannot rewrite history.
5. Upload/contribution is content history, not academic score/admissions outcome.
6. Own-only raw files; technical, privacy, rights/public approval are separate. Erasure outbox uses only required storage keys until cleanup.
7. OCR/region extraction will be derived data tied to source revision; no extracted accuracy claims or synthetic real-school claims.

## Implemented

- Three normalized content tables (upload revision, assets, contribution events), plus server-only file erasure queue.
- Source hashes, role question/answer/explanation, NEIS identity/context, revision lineage, idempotent begin/finish, CAS withdrawal.
- 40-page/80MB batch and 20MB/file bounds; exact duplicate within submission rejected.
- Private Storage policies; public derivative bucket remains private and every download checks current publication gates.
- User cannot self-approve technical/rights/public state. Upload completes into quarantine. Trusted byte validator is `validate_source.py`; it cannot publish or call AI.
- Flutter camera/multiple-image/PDF selection, actual content/decode checks, file-group order/delete, original preview, metadata with existing NEIS picker, confirmation, retry status, own status/withdraw, public search, PDF download with fresh authorization.
- `file_selector` 1.1.0 provides native file picking; existing image_picker/pdfrx reused. Supabase default disabled at outer Phase1 rollout gate; synthetic repository explicitly injected only into QA.
- Synthetic read fixture provides separate valid question and answer/explanation PDFs marked SYNTHETIC QA ONLY / NOT A REAL SCHOOL EXAM. Actual PDFium parse, text and nonblank raster checks exercise both files. No actual school exam claimed.

## Verification

`python3 supabase/candidates/school_exams_phase1/test_isolated.py`: own PostgreSQL17 temp cluster, 25 checks PASS, fixture auth/storage tables. `flutter test test/school_exams_test.dart`: 8 tests PASS: model/ownership-state validation, 320px/200% widget flow and actual synthetic search/read, private reader signout and private preview account-switch isolation. UI_RENDER PASS creates 3 Light Refined PNGs. Local DB evidence is not hosted Storage/Auth/JWT evidence.

## Deployment-preflight and remaining boundaries

No installation now. Before eventual Owner-run package: real schema/ACL/lifecycle precheck, Storage policy overlap audit, bucket name absence, byte validator authenticated job adapter, trusted review operation/audit, and real source Pilot required. No new operator grants included. After install (separately approved) run same ownership/revocation tests through hosted JWT/Storage, then enable only isolated clients initially.

Storage object erasure is durably queued on withdrawal and auth cascade and access immediately denied. Existing deletion worker integration/actual Storage deletion/receipt retry still NOT_TESTED and must complete before production; no false claim physical deletion succeeded. Full rollback while no user data: stop feature, drain own erasure jobs, remove specifically named policies/functions/tables/buckets only after asserting empty. Never DROP production originals to rollback.

PDF pages are previewable; ordering/deletion works between uploaded files (each selected photo one page, multipage PDF one ordered group). Editing individual pages inside a PDF is not yet implemented. No automatic redaction: suspicious originals remain quarantined until privacy review. Native camera/gallery/file picker device QA, hosted upload interruption/cleanup, real Jinjeop/other-school originals and extraction accuracy remain NOT_TESTED. Cross-user/cross-upload duplicate fingerprints are review candidates, not automatic merge; within-batch duplicates and request replay are prevented. Source material fixture classification must never set real public content without separate approval. No points/credit/entitlement activation.

## Track B delivery increment — 2026-12-12

- Existing NEIS selection resolves asynchronously into exact office/school identity. A manually changed school-name query clears the old identity; all school/year/grade/semester/subject/exam-type filters remain optional. No profile writes from search.
- Native export reuses the existing Android SAF / iOS document picker channel. Returned cancellation is not success. Desktop uses file_selector save location, WEB uses the existing cross_file browser download. WEB reports a request handed to the browser, not a verified disk save. Native bridge tests are mocked; physical picker/export E2E is NOT_TESTED.
- Preview and download re-read authorization and compare the current artifact digest before using bytes. Public derivatives now require their own hash/MIME/page-count receipt, separate from raw-source metadata. Missing receipts stay hidden. Owner-only search exposes a can_withdraw flag so approved own uploads can also be withdrawn. The public result never grants this action.
- Accumulated reads are bounded to 40 pages/80MB; original per-file20MB/content checks remain. Upload source photos/PDF and private quarantine remain unchanged; no automatic privacy/rights approval or source publication was added.
- `school_exam_generation.dart` defines a separate school_exam domain result with two PDF roles (question and answer_explanation), artifact hashes, matched item/page references, source occurrence+revision+hash+page and engine version. Manifests remain review_status=pending. This is a typed structural result contract and fixture, not an AI generation service or an automatic quality/publication decision.
- Own disposable PostgreSQL: **37 checks PASS** (`test-result.json`). Flutter focused suite **19 tests PASS** across model/privacy/search, actual PDF parse/raster, native bridge result mocks, download revocation/concurrency, typed generation contract, exact school default, reader UI, and visual flows. Separate font-loaded visual rendering: **2 PASS**; new `school-trackb-*` screenshots preserve prior Phase1 evidence.
- No production migration, storage upload, real content publication, paid AI, entitlement activation, or shared exam identity change. Hosted JWT/Storage review workflow, real school-content rights review, native picking/export on physical devices and WEB browser download E2E remain unverified here.

2026-12-12 integrated WEB follow-up: actual Flutter browser PDF rendering showed the synthetic question text; the free-download action returned a 752-byte PDF (`sha256 918591af6d0cf0a3125cb0fe896f582d4b05d3dd2b2538e5f674c05fe211fdfb`). This supersedes the earlier WEB download NOT_TESTED entry only. Physical native file-picker/save remains NOT_TESTED.

## APP94 isolated extension

Run from repository root on macOS with PostgreSQL 17 and Vision. Install requirements-scan.txt and tool/essay_lab/requirements_school_pdf.txt in a disposable venv. Supply SCHOOL_PDF_FONT as in school_pdf_v2.py. Run PYTHONPATH=. python3 supabase/candidates/school_exams_phase1/test_isolated.py --journey. No live credentials or paid provider. Storage objects are emulated. Only the authored synthetic digest resolves to test questions. The test stamps synthetic permissions and ready results explicitly.

worker.prepare expects a trusted psycopg connection and private Supabase storage adapter. A successful scan only moves to review_pending. Verify reviewed metadata, privacy and publication rights before approval. The OCR strip mask is heuristic and can miss handwriting or mask printed content. Keep originals private. New versions append, contributions stay pending or test. AI rights are separate. Jobs stay on hold until entitlement and dispatch integration. No hosted installation. Discard the isolated database and temporary files to roll back.

## APP94 private connection package

The isolated script retains its guard. Only after explicit production approval, render private_pilot.py with two verified QA account UUIDs in PILOT_A and PILOT_B into a restricted temporary file (umask 077). Never commit rendered SQL. Check the target project and existing Storage policies. The transaction requires unused bucket names, RLS and both existing accounts. It creates only private buckets, marks every upload synthetic, limits RPC and Storage access to the pair using the account gate, and disallows live entitlements. Do not enable the general APP93 capability flags. Verify all three buckets have public=false and check denied access as anonymous and as a third user. This package is for a private pilot only.

From the repository root use PYTHONPATH=. python3 supabase/candidates/school_exams_phase1/process_scan.py UPLOAD_UUID on the trusted macOS worker with DATABASE_URL and SUPABASE_SERVICE_ROLE_KEY injected server-side. Only scan a quarantined upload. After checking metadata and every cleaned PDF, call process_scan.publish_reviewed with the exact version, ordered SHA256 list and separate rights and privacy attestations. AI use requires separate authorization. For personal materials only allow_private_analysis is applicable. Worker delivery requires a queued job, approved execution permit and matching source digests. Tests use a synthetic transport. No unattended dispatch, billing or real grants.

To suspend the pilot set school_exam_pilot() to return false in the same restricted schema context. Stop the worker, inventory pilot rows and delete only pilot objects via the Storage API, then remove empty pilot buckets and pilot policies/functions/tables in dependency order without CASCADE. Before commit use ROLLBACK. Never delete existing member accounts or APP93 records.

## APP94 member deployment 2026-12-16

The deployed migration app94_school_exam_members used the exact output of python3 member_release.py in one Supabase migration transaction. Do not reapply. The old private_pilot.py was not deployed. The member migration relies on auth.uid() and account_service_allowed(), blocks synthetic publication, and leaves the feature flags unchanged. Owner-only originals and lessons remain private. Reviewed, authorized public derivatives require an active member. Verify pg_tables.rowsecurity for the seven school_exam_ tables, three private school-exam- buckets and denied anonymous search. To suspend, keep school_exams off, revoke authenticated execute on member entry RPCs and stop processing. Retain records, keep the erasure path available, and never drop buckets with member data.

Run PYTHONPATH=. python3 supabase/candidates/school_exams_phase1/process_scan.py --check from the repository root. Booleans report local bindings only. In the trusted runtime inject DATABASE_URL, SUPABASE_SERVICE_ROLE_KEY and INTERNAL_LAB_OPENAI_API_KEY from the authorized secret provider. No client secrets or shared essay keys. The CLI only scans. Server callers can use generate(job, permit=..., audit=...) for a queued entitled job after source, cost and time approval. Do not promote held requests or enable payment for testing. Verify scan output and redact before publication. Never publish fixtures.

## Private photo review and rollback

For confirmed monochrome, upright two-column photos only, run python3 paper_batch.py NEW_PRIVATE_DIR JPEG... on a trusted local Mac. Photo order is derived from printed footers. A conflicting set needs manual review. The tool does not upload. Its drafts are unredacted. Keep them outside source control. Never publish automatic whitespace masks. Coloured originals, formulas and complex overlaps require comparison against the original.

The ordinary worker keeps a private scanned PDF with the original and a review candidate. The remove_ink boolean defaults on for exams and is ignored for private lessons. Apply scan_upgrade.sql only after approval and before rolling out this worker to an existing member deployment. Verify school_scan_cleanup on school_exam_versions and the private erasure outbox after withdrawal. The isolated bootstrap includes the trigger already. To roll back the worker, stop dispatch and retain the erasure trigger until all backups expire. Use worker.restore_scanned(conn,storage,upload,version) before privacy signoff to replace a pending candidate using a verified private scan. Recheck the new PDF digest and privacy before approval.

### Private printed-paper review v3

Offline only. Keep the existing upload handler unchanged. Add the repository tool directory and this directory to PYTHONPATH. The review harness used typst 0.15.2, SCHOOL_PDF_FONT pointing to Noto Sans KR and the existing segmentation environment. Keep scans, model cache and output in private per-source directories outside Git.

1. Feed sorted paper_batch pages, their perspective matrices and 3024 × 4032 BGR scan images to worker.private_review_items. Supply a cache-only reader and per-item OCR text function by default. A missing or ambiguous crop requires review.
2. exam_read.read_once requires a separately authorized caller, a unique locked budget directory shared across retries for that source and an in-memory dedicated key. Never send student details. Do not enable on other inputs under pilot approval. Unknown calls retain their reservation. Reconcile billing before any retry.
3. Use exam_structure.structure for selected retries. Keep history and uncertainty. Validate against independent evidence before rendering. exam_refine.refine consumes the existing segmentation raster, audit boxes and marker references. Use only verified diagram crops. Reject unsupported subjects, layouts, tables or notation at the review stage without restricting registration.
4. exam_typeset.render consumes private structured questions and assets/plotN.png. Two-column mode additionally expects separately reviewed head.png, guide.png and notice.png in assets. Use a fresh sandbox directory. Check page count, printed coordinates and visual fidelity. worker.private_review_manifest binds ordered photo digests to a single source and optional Registry ID. This does not upload derivatives or authorize publication.

### Isolated digital processing v4

The private follow-up worker.digital_review_upload is explicitly invoked after a committed review_pending question upload. It downloads validated private bytes, checks hashes and never sets technical approval, publication, points or AI eligibility. Do not run from inside prepare. The caller supplies a scoped work directory, existing Vision callable, provider and detail callbacks, and a private staging transaction. An isolated adapter can supply the school_exam_versions and school_exam_assets read contract. The staging callback must check the active registry and version again and atomically store versioned artifacts and question records. Never overwrite the pages or analysis fields. There is no production queue consumer or production staging adapter in this change.

Only use exam_read.scoped_readers with explicit authorization for that source, a dedicated budget cache, an approved limit and a dedicated key. No approval is built into the executable. Use the same cache for all threads, retries and jobs for that scope. Unknown requests keep reservations. Work files include sensitive OCR and photographs and require private storage, deletion and access controls before deployment.

exam_auto.process_upload combines automatic JPEG ordering, scan, OCR, 5-option crop detection, focused second reads and private PDF assembly. Version 4 supports the tested portrait math layout. Diagram proposals and shared passage ranges are tentative. Unsupported layouts require review. PDF text-first inspection preserves the source vector document and does not create verified questions. Use exam_print.render_set with selected question numbers for standalone exports. The same typst, font and import prerequisites as v3 apply. No model weights are needed for this path. Run python3 verify_offline.py PRIVATE_RUN_DIRECTORY against an existing manifest to check replay, image provenance and embedded choices without network access.

### v5 owner-only digital follow-up

Use candidate.sql then digital_review.sql on a disposable cluster with legendstudy.isolated set to yes. No production migration. The trusted service injects a dedicated autocommit psycopg connection factory, existing Storage client, private work directory, Vision OCR callback, authorization callback, stop event and redacted report sink into digital_queue.serve. Supervise externally. No client key or default AI provider. Authorization must enforce active consent, source hashes, supported format and subject, privacy, purpose, and a durable budget. Return None for every unapproved upload. Do not pass arbitrary uploads to the math reader. Use one secure persistent response cache per approved scope. Unknown reservations need reconciliation. Retire worker files and orphan objects on withdrawal or expiry before rollout.

The queue reads existing quarantined and review_pending uploads. Advisory locking is per upload. Retry delays are local. A committed private document prevents a second read. Unavailable digitalization must leave the scan accessible. A single vector PDF still uses the existing inspection path. No daemon is deployed.

For private offline regression run verify_private_transport.py from a restricted scratch directory with begin.json, finish.json and uploadN.jpg from the Flutter PRIVATE_STAGE upload test, reference.json from the matching v4 export and replay/ containing authorized cached responses. Set VISION_CLI and SCHOOL_PDF_FONT, use existing scan dependencies with psycopg, PostgreSQL 17, project root and tool on PYTHONPATH. Cache misses fail closed. The read stage consumes preview/files.json and PDFs from this test. Never commit scratch data. verify_selection.py takes a private document path, number, subject group and scope for a local input-only check. It grants no model or publication permission.

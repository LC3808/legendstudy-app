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
- Synthetic read fixture is rendered image with prominent QA/NOT A SCHOOL EXAM label. No actual school exam claimed.

## Verification

`python3 supabase/candidates/school_exams_phase1/test_isolated.py`: own PostgreSQL17 temp cluster, 25 checks PASS, fixture auth/storage tables. `flutter test test/school_exams_test.dart`: 8 tests PASS: model/ownership-state validation, 320px/200% widget flow and actual synthetic search/read, private reader signout and private preview account-switch isolation. UI_RENDER PASS creates 3 Light Refined PNGs. Local DB evidence is not hosted Storage/Auth/JWT evidence.

## Deployment-preflight and remaining boundaries

No installation now. Before eventual Owner-run package: real schema/ACL/lifecycle precheck, Storage policy overlap audit, bucket name absence, byte validator authenticated job adapter, trusted review operation/audit, and real source Pilot required. No new operator grants included. After install (separately approved) run same ownership/revocation tests through hosted JWT/Storage, then enable only isolated clients initially.

Storage object erasure is durably queued on withdrawal and auth cascade and access immediately denied. Existing deletion worker integration/actual Storage deletion/receipt retry still NOT_TESTED and must complete before production; no false claim physical deletion succeeded. Full rollback while no user data: stop feature, drain own erasure jobs, remove specifically named policies/functions/tables/buckets only after asserting empty. Never DROP production originals to rollback.

PDF pages are previewable; ordering/deletion works between uploaded files (each selected photo one page, multipage PDF one ordered group). Editing individual pages inside a PDF is not yet implemented. No automatic redaction: suspicious originals remain quarantined until privacy review. Native camera/gallery/file picker device QA, hosted upload interruption/cleanup, real Jinjeop/other-school originals and extraction accuracy remain NOT_TESTED. Cross-user/cross-upload duplicate fingerprints are review candidates, not automatic merge; within-batch duplicates and request replay are prevented. Source material fixture classification must never set real public content without separate approval. No points/credit/entitlement activation.

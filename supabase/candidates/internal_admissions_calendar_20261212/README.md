# Existing D-Day import / interest connection candidate

**IMPLEMENTED / isolated SQL TESTED; NOT_DEPLOYED; interest gate OFF.** This package is separate from the free LAB release bundle. It creates **no tables and no public RPCs**, does not change actual applications or create outcomes, and does not enable notifications. Canonical product status remains `origin/main:wiki/`.

## Authority and observed contract

Official main AGENTS/index/current-status/decisions/product-scope and the existing D-Day/longitudinal documents were read after refresh. The backend branch was fetched to `64460758af9a70be5c84e93006113aef6ea29345`; no newer calendar-named branch or competing calendar implementation was found. The main task branch retains its existing UI. The actual hosted four public calendar RPC signatures/definition hashes and private sync/metadata hashes were checked read-only on 2026-12-12. The test reconstructs the pinned implementation and proves all four public definitions match the observed live MD5s before applying this isolated candidate.

Existing contract: `admission_schedule_events` is current source projection, `admission_schedule_revisions` immutable evidence, `student_schedule_preferences` stores ACTIVE/DISMISSED/CANCELLED, `student_schedule_actions` stores actions, and `day_targets` is the existing Home projection. Explicit application matches remain university UUID + admission year + exact track/unit aliases. A dismissal survives source corrections and removing/re-adding its association; explicit restore uses the latest official date. No new calendar identity, student registry, queue, or mutable copy of actual applications is introduced.

## Actual public facts acquired

`reviewed-events.json` contains **6 official university events**, not synthetic samples:

| University / verified scope | Milestone | KST |
| --- | --- | --- |
| Yonsei Seoul, 2027 추천형 / 국어국문학과 | Initial result | 2026-12-18 18:00 |
| Same | Initial online document registration opens | 2026-12-21 10:00 |
| Same | Initial online document registration closes | 2026-12-23 14:00 |
| Dankook Jukjeon, 2027 지역균형선발 / 국어국문학과 | Initial result | 2026-12-18 18:00 |
| Same | Initial online document registration opens | 2026-12-21 10:00 |
| Same | Initial online document registration closes | 2026-12-23 17:00 |

Yonsei: [official 2027 guide](https://admission.yonsei.ac.kr/seoul/upload/guide/20260529204109T8NZNJ.PDF), PDF20/printed14 schedule and PDF25/printed19 scope, cross-checked against the [official 2026 calendar](https://admission.yonsei.ac.kr/seoul/admission/html/counsel/calendar.asp?s_cate=TYPE1&s_year=2026). Some other Yonsei tracks were announced earlier; the common December date is **not** substituted for those tracks. Dankook: [official 2027 guide](https://ipsi.dankook.ac.kr/bbs/filedown.php?bbsid=juk_paper&file_seq=6869), PDF26/printed24 schedule and PDF44/printed42 scope, current guide link confirmed by the source agent. All four archived source byte hashes (Yonsei two calendar pages/guide plus Dankook guide) were independently checked against candidate metadata. Raw files remain in the existing local source archive paths recorded in JSON; this package does not claim durable hosted archival or source-document redistribution permission.

These are current published schedules as checked 2026-12-12, subject to subsequent official correction. They are not proof that a student applied, passed, registered or paid. Coverage is two precise university/campus/track/unit scopes, not the entire university system. National common schedules are not projected as individual university facts. No source rows were imported on production.

## Adapter and correction semantics

`tool/internal_admissions/calendar_import.py` reuses `admin_admission_schedules` output and `admin_admission_schedule_save` through a caller-provided authorized backend. There is no credentialed HTTP runner or automatic publication CLI. The CLI only writes a reviewed local plan:

```sh
python3 tool/internal_admissions/calendar_import.py \
  --records supabase/candidates/internal_admissions_calendar_20261212/reviewed-events.json \
  --catalog /path/to/current-admin-catalog.json \
  --request-namespace <new-UUID> --output /path/to/reviewed-plan.json
```

The catalog snapshot is required: never fabricate an empty production catalog to bypass existing IDs. `apply_plan(plan, backend)` invokes only the existing admin save RPC. It is **per-item atomic, not batch atomic**. Persist and retry the exact plan after partial failure; deterministic request UUIDs replay existing immutable receipts, and changed payloads/stale revisions are rejected by existing server contracts. A new file plan must not be created merely to bypass a failed receipt.

Every source item has a stable `key`, source revision, URL, byte hash, page/check date, certainty and explicit reviewed/publish booleans. Planned/unresolved/conflicting records remain PENDING and nonpublic; confirmed+reviewed is required for publication. The existing D-Day contract does not display never-activated PENDING records to students. Regular-admission input is explicitly unsupported by the current 수시-only calendar; it is not silently converted. Source certainty is preserved in the existing revision snapshot/source note. The importer annotation is removed from the student DTO by this candidate while the administrator/current source/history preserve it.

Corrections require the existing **event_id**; a title/date/source correction cannot silently create a new UUID. Existing imported key, university, year, campus, type and exact scope are checked. The request key is stable inside the persisted plan. Overlap, campus ambiguity and widening a legacy scope are refused for explicit mapping. Application opening/deadline, document deadline, registration opening and additional-result deadline use existing `OTHER` + stable key/title. Multi-stage result phases after stage 1 use OTHER so they do not collide with the legacy single STAGE_RESULT identity. Even an OTHER title change requires the existing event ID and keeps dismissed preferences. Existing `REGISTRATION_DEADLINE` represents the initial-registration deadline here; later tuition/extra rounds need distinct OTHER milestone keys, not a second conflicting registration event.

## Interest bridge and DTO

`interest-install.sql` is an **optional, separately approved** additive patch with a private `interest_calendar_enabled()` default false. No seed or backfill occurs on install. It extends the existing sync/metadata/publisher functions after exact preimage-hash checks and adds a target-change trigger. With the gate OFF, existing application date behavior remains. The private helper/functions are revoked from all client/service roles.

For a normal interested/considering/planned target, `admission_year` must be explicit. If a division was supplied, it must match exactly; no year is inferred from age, grade or today's date. Campus/track shown on an interest card describe the **official event's scope**, not a claimed application choice. An explicitly regular-admission target is excluded. Optional existing LAB goals may supply their explicitly selected official catalog year/campus/track/unit when the older target header is undated. Missing/null campus is not inferred. `interest-connect-lab.sql` adds the existing-goal trigger only after the separate LAB installation exists; it can be rerun safely.

Interest and application matches share the same owner/event preference and one `day_targets` card. Removing the target preserves DISMISSED; re-adding it does not reset dismissal. Explicit restore uses the existing action RPC. Account deletion retains public source history while private preferences/actions/targets are cascaded. No acceptance or application event is inferred from interest.

The existing `my_admission_day_events()` response gains optional fields per row:

```json
{"association_kind":"interest","academic_year":2027,"campus":"서울","admission_names":["학생부교과전형[추천형]","추천형"],"division_names":["국어국문학과"]}
```

`association_kind` is `interest`, `application`, `both`, or `unlinked` for a historical hidden/cancelled row with no current association. Missing fields mean the old deployed application-only DTO. Existing IDs/status/revision/can_restore/date/source contracts are preserved. Parent-owned Flutter changes consume these additive fields; this package does not enable the UI or redesign the calendar.

Target/goal row triggers call owner sync without taking a late catalog lock, avoiding lock-order reversal with existing account-erasure/goal transactions. A simultaneously uncommitted new interest and new publication can require the existing **screen-entry sync** to reconcile; this is explicitly eventual for interests. Existing actual-application catalog locking is unchanged. The local concurrent publication/interest test verifies reconciliation produces exactly one card. No background queue or notification guarantee is claimed.

## Installation, OFF and recovery

After separate Owner approval: verify `interest-manifest.json` bytes and actual preimages → run `interest-preflight.sql` → apply the complete `interest-install.sql` transaction → verify `interest_calendar_enabled()` is false and existing actual-application flows remain. Import the reviewed official source records through the existing admin RPC only after refreshing its current catalog. This imports official facts; it is separate from enabling interest projection.

Actual valid-identity Auth/APP-WEB/lifecycle checks remain required before interest activation. `interest-enable.sql` intentionally rejects absent `legendstudy.calendar_interest_verified='yes'`; that acknowledgement is **not** evidence supplied by these files. Only after real checks and separate activation authorization may the operator set it transaction-locally before applying the enable script. This turns on the private gate and reconciles existing targets/preferences; it is a personal-data mutation and has **not** run on production.

`interest-off.sql` disables the private gate and reconciles projections: actual-application cards and all manual D-Days remain, interest-only active projections are removed, dismissal/source/action history remains. Recovery starts with this OFF script, then a reviewed additive fix and actual checks before re-enable. Do not DROP preference/revision/action tables, delete hidden-state history or fabricate application links. Do not rerun install over installed functions. Original deployed source is pinned in the manifest for a separately reviewed source rollback if necessary; safe OFF is the supplied reversible operational path.

## Tests and remaining boundaries

`python3 tool/internal_admissions/calendar_test.py` creates a disposable random-loopback PostgreSQL17 cluster, installs pinned existing calendar/application code as NOSUPERUSER postgres, uses synthetic users and the six real public event facts, then applies the OFF candidate. It accepts no DSN and destroys the cluster afterward. The Git object for pinned source commit must be available; fetch the documented backend branch if absent. Test result/source/SQL/adapter hashes are recorded in `test-result.json` and `interest-manifest.json`.

Coverage: strict source/date/scope typing; planned/unresolved publication guard; national/regular separation; exact IDs/CAS; unchanged skip/idempotent retry; OTHER title correction; duplicate/ambiguous scopes; actual four live public-function hashes; source import and correction; dismiss→source revision→explicit restore; admin rejection; immutable history; OFF→interest ON; target deletion/re-add; undated-target exclusion; optional typed LAB goal context; mixed interest+application dedupe; concurrent publication/read repair; OFF preserves applications/manual rows; pending lifecycle denial and auth-deletion private cascades.

**NOT_TESTED:** genuine positive JWT/session, signed-in APP/WEB behavior, actual hosted account deletion worker, physical Storage, production import/activation. Only the separate free-LAB package's live missing/malformed Auth rejection checks passed (401/403), which does not change these statuses. Docker daemon was unavailable; no fake Auth runtime is represented as real verification. This candidate has no Storage or paid AI operation.

Seven preservation answers remain: event/source/review/action times separate; URL/hash/page/revision context retained; source corrections append revisions; existing Auth identity unchanged; interest/actual application/observed outcome distinct; owner lifecycle and public-vs-private history maintained; cards/matches/D-n remain derived and recomputable.

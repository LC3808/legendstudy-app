# Personalization Foundation & First-Login Onboarding

2026-11-12 후속 후보: [첫 홈 메뉴 가이드](app82-post-rc-ux-20261112.md#가이드-신규-사용자-판별)는 기존 브랜드3페이지·계정 온보딩을 유지하는 별도 설치-local 안내다. 기존 계정은 자동 노출에서 제외하며 프로필/완료 marker를 수정하지 않는다. 운영/릴리스 미적용.

2026-11-12 최신: [P0 UX·단계skip](onboarding-p0-ux-20261112.md). 아래 과거 skip==전체완료 계약은 폐기. 현재 단계만 이동, 최종 완료에서만 marker기록. 선택 입력/기존 값·복원 유지.

2026-11-11 최신 UX: [온보딩 내부 실제 지원 UI](onboarding-inline-applications-20261111.md). N수/기타 학교 단계 자동 생략, N수6·기타5·재학생6단계. N수 지원은 별도 MY 이동 대신 inline 공통 폼·카드·수정/삭제. 아래7단계 기록은 APP78 당시 이력이다.

2026-11-11 후속: N수생은 관심 대학 다음 실제 지원 대학 선택 단계 추가(총7단계). 기존 MY 등록 화면 재사용; 일반6단계 유지. 계정별 기기 로컬 진행 단계 복원 추가. [상세 검수](onboarding-auth-routing-fix-20261111.md).

2026-11-11 P0: [인증 후 온보딩 수정](onboarding-auth-routing-fix-20261111.md). Owner 최신 지시에 따라 profile 존재만으로 완료 처리하던 gate를 완료/skip marker 기준으로 수정했다. 아래 Oct19의 기존 shared profile 무조건 제외 정책을 대체한다. 운영 데이터 backfill/초기화 없음.

2026-11-11 개발 후속: APP75 닉네임5단계 뒤 [홈 카드 선택6단계](task04-home-university-news-20261111.md)를 추가했다. 기존 회원 재온보딩 없음, skip은 설정 생성0. 계정 홈 저장 후보 DB는 운영 미적용.

## 2026-11-03 — V2 superseding implementation

[현재 4단계 저장·학교 검색 V2](onboarding-school-search-v2-20261103.md): 상태/학년 수정분은 단계 이동과 건너뛰기 전에 저장한다. 학교는 검색 결과의 임시 선택 후 명시적 확인으로만 저장한다. 아래 마지막 완료에만 저장/학교 즉시 저장/2단계 설명은 과거 기록이다. 운영 배포는 별도이며 APP41 보존.

[최종 리뷰 보완](onboarding-school-search-v2-20261103.md#final-review-fix): 건너뛰기는 상태·학년 저장 실패에도 완료 기록을 별도 시도한다. 완료 성공/필드 실패는 미저장 안내와 재시도·계속을 제공한다. 완료 실패는 이동하지 않는다. MY 학교 미설정 확인 및 학교명 확인 CTA 복원.

Status: **COMPLETE — Production migration APPLIED, Owner validation PASS.**
Date: 2026-09-27. Scope: Phase 1 only. Canonical design/implementation doc.

## Production migration (applied)

`supabase/migrations/20260927000100_profile_personalization.sql` — **applied to
Production by Owner (2026-09-27).**

`PERSONALIZATION_DB_MIGRATION: PASS`. Owner validation:

- `should_be_zero = 0` — no already-personalized user left unmarked by the
  guarded backfill.
- `invalid_status_zero = 0` — no row holds an out-of-domain `academic_status`.

The migration file below is the exact SQL applied; the file and Production schema
match (the validation queries reference both new columns and returned 0/0).

## Goal

Give every signed-in user one **canonical user profile** and a short, skippable
first-login flow to seed it, so Home / MY / LAB / Admissions all reuse the same
data instead of each inventing its own. No admissions engine, no
interested/application universities, no school-weighting or prediction model, no
rule engine, no fake persistence.

## Canonical model

`public.profiles` remains the single source of truth. Phase 1 adds two nullable
columns:

- `academic_status text check in ('student','retaker','other')` — the admissions
  lifecycle bucket. `student` uses `grade_level` 1/2/3; `retaker` (N수·검정고시
  등) and `other` carry no grade.
- `onboarding_completed_at timestamptz` — set **once**, on finish OR skip, so the
  first-login flow never re-prompts. Skip counts as complete.

School identity stays NEIS (`neis_office_code`, `neis_school_code`) — reused
as-is, the future admissions join key. No new school table, no weighting.

## First-login routing

- Route `/onboarding` (`OnboardingPage`).
- A GoRouter top-level `redirect` uses the pure `onboardingRedirect(...)` gate:
  authenticated + (no profile row OR `onboarding_completed_at == null`) →
  `/onboarding`. Guests are never redirected; `/auth/*` and `/onboarding` are
  never intercepted; while the profile is loading or errored the gate waits.
- The router refreshes **only** on `currentProfileProvider` (which itself watches
  auth). Listening to auth directly caused a race where the redirect read the
  previous user's stale profile and wrongly sent an onboarded returning user to
  onboarding; refreshing on the profile alone keeps the gate's read consistent
  with the current user. See `lib/app/router.dart` (`_RouterRefresh`).
- New users have **no** `profiles` row until first write (no signup trigger
  exists), so a null profile for an authenticated user legitimately means
  "not yet onboarded".

## Onboarding UX

Two short steps, value-first, skippable at any point (`OnboardingPage`):

1. **Status** — student / retaker / other, each with a one-line benefit.
2. **Details** — students get optional grade chips + reused NEIS school search
   (`schoolSearchProvider` / `schoolSelectionProvider`, which persist to the same
   canonical fields); retaker/other get a short confirmation. No university
   input in Phase 1 (that DB is not ready — no fake UI).

Finish persists status (+grade) and stamps completion; skip only stamps
completion. Both then invalidate the profile/selection providers and go `/home`.

## Multi-UI-entry / single canonical source

The same `profiles` fields are written from onboarding **and** MY. MY's
`학교·학년 설정` page now hosts `AcademicStatusField`, a second entry point that
reads/writes `academic_status` through the same `ProfileRepository`. Grade and
school editing there are unchanged.

## Files

- `supabase/migrations/20260927000100_profile_personalization.sql` — 2 columns,
  grants, guarded idempotent backfill. **Applied to Production; validation PASS.**
- `lib/features/personal/domain/personal_models.dart` — `academicStatus`,
  `onboardingCompletedAt`, `hasCompletedOnboarding`, decode.
- `lib/features/personal/domain/personal_repositories.dart` — extended
  `upsertCurrentProfile` (+ `academicStatus`/`clearAcademicStatus`),
  `markOnboardingComplete()`.
- `lib/features/personal/data/supabase_personal_repositories.dart` — projection +
  upsert + `markOnboardingComplete`, `academic_status` validation.
- `lib/features/onboarding/onboarding_gate.dart` — pure redirect decision +
  `onboardingRoute`.
- `lib/features/onboarding/presentation/onboarding_page.dart` — the flow.
- `lib/features/profile/presentation/academic_status_field.dart` — MY editor.
- `lib/app/router.dart` — `/onboarding` route, redirect, profile-only refresh.

## Backfill (guarded, idempotent)

```
update public.profiles set onboarding_completed_at = now()
  where onboarding_completed_at is null
    and (grade_level is not null or neis_school_code is not null);
```

Existing users who already carry a grade or school are treated as onboarded so
they are never re-prompted. Users with no such signal keep a null marker and see
the flow on next launch.

## Validation

- `flutter analyze lib test`: PASS (no issues).
- New `test/personalization_onboarding_test.dart`: gate branches, model decode,
  repository transport (academic_status upsert/clear, invalid rejected,
  `markOnboardingComplete`, finish-path preserve + fetch decode).
- Full Flutter suite: 835 pass, 1 skipped, **3 pre-existing failures unrelated to
  this task** (verified on a clean tree): `day5_shell_test` content-badge label
  and `materials_delivery_journey_test` ×2 guest-state — all Materials/ContentCard
  rendering, no profile/gate/auth involvement.
- Affected existing tests were updated to represent onboarded returning users via
  the shared `test/support/onboarding_override.dart` helper (auth-scoped, guests
  stay null); fakes implementing `ProfileRepository` gained the new members.

## Cross-verification (2026-09-27 closeout)

- `profiles.academic_status`, `profiles.onboarding_completed_at`: applied,
  validation PASS.
- First-login gate, skip == complete, returning-user not re-prompted (race fixed
  by profile-only router refresh), guests never redirected: covered by
  `test/personalization_onboarding_test.dart` gate branches + full-suite app
  tests.
- student → grade + NEIS school; retaker/other minimal flow; MY academic-status
  edit; onboarding and MY writing the same `profiles` fields via one
  `ProfileRepository`: implemented and analyzer/test clean.
- Account/profile regression: none introduced. Existing app tests that sign in a
  user were adjusted to represent onboarded returning users
  (`test/support/onboarding_override.dart`).

## Phase 1.1 — Onboarding Visual UX (2026-09-27)

Owner device review found the flow functional but visually flat ("설정 화면처럼
보인다"). Phase 1.1 is a **visual-only** pass on `onboarding_page.dart` — no
change to logic, gate, router, DB, providers, or NEIS search.

- **Typography / hierarchy**: main question raised to 26/w800 in a near-black
  navy (`_ink` 0xFF0D1730) for high emphasis; description stays secondary; a
  2-segment progress bar (fresh blue) plus `1 / 2` caption replaces the bare
  step text.
- **Selection cards** (`_StatusTile`): elevated white surface, 1.5px border,
  `radiusLg`, soft shadow, a tinted leading-icon chip per option (blue/orange/
  mint — decorative, not body text), a ring→filled-check selection dot, and ink
  press feedback. Selected = orange accent border + soft tint + stronger shadow.
- **Onboarding palette**: keeps navy/orange identity but adds a fresher, livelier
  feel — a subtle top gradient backdrop, fresh blue for progress, a warm orange
  accent for selection/CTA. Accents mark selection/progress only.
- **Grade chips** (`_SelectChip`): custom pill with a strong selected state
  (accent fill + white bold), clearer than the default ChoiceChip.
- **School search**: labelled field; the selected school rises into an elevated
  accent confirmation card (`_SelectedSchoolCard`) — the seed of the Phase 1.2
  foreground metaphor.
- **CTA**: full-width 52px accent primary button (다음/완료) with skip/이전 as
  quiet secondary actions.
- **Accessibility**: transitions collapse to `Duration.zero` under Reduce Motion;
  the decorative backdrop is `ExcludeSemantics`; touch targets ≥ 44–52px.
- **Phase 1.2 readiness**: the body is a `Stack` whose first child is a reusable
  `_OnboardingBackdrop` slot, so the moving identity field drops in without
  restructuring the foreground.

Verified: `flutter analyze` clean; new `test/onboarding_page_test.dart`
(guest / student→grade→finish / retaker clear-grade / skip / small-phone
no-overflow); full suite 848 pass, 1 skipped, 3 pre-existing failures unrelated
to this task; **0 new regressions**.

## Phase 1.1 hotfix — School search action separation (Owner device QA)

Owner device QA: on the school step the field had no explicit search control, so
users typed a school name and then pressed the strongest CTA, 완료, expecting it
to search — which instead finished onboarding and jumped to Home. Fix (visual /
UX only, no logic/gate/router/DB/NEIS change):

- Added an explicit on-screen **검색** button (`_SchoolSearchButton`) under the
  field: disabled while the query is empty, shows a spinner while a search is in
  flight, and prevents duplicate submission.
- One shared search action (`_runSearch`) is called by BOTH the button and the
  keyboard search key (`onSubmitted`) — no second search path; still reuses
  `schoolSearchProvider` / `schoolSelectionProvider`.
- Renamed the final step CTA 완료 → **설정 완료** to separate it from searching.
  Searching only sets the query; it never finishes onboarding or navigates.
- Selected-school confirmation card, skip semantics, finish persistence, and the
  optional-school policy are unchanged.
- Search/select UI and the onboarding finish action stay decoupled, so a future
  canonical step (관심 대학 등) can replace this step's CTA with 다음 without
  re-coupling. No DB/schema change; no university/major UI.

Covered by `test/onboarding_page_test.dart` (검색 button enable/disable, shared
action for button + keyboard, selection confirmation, and that 검색 never
finishes onboarding), plus the finish/skip/returning-user tests.

## Phase 1.2 — Motion personalization (design only)

The "living personalization" motion concept (ambient background identity field,
selection-rises-to-foreground metaphor, school then interested-university
screens, visual-pool ≠ supported-university universe, ~30–50 representative
visuals, multi-selection layout, reusable motion architecture, performance and
Reduce-Motion rules, logo asset strategy) is specified in
[personalization-motion-ux.md](personalization-motion-ux.md). Phase 1.2 is scheduled for the 내신 LAB integration after APP92 ships. Implementation is pending.

## Constraints honored

Materials Wave1 code/DB/ingestion untouched; the 3 locally-modified wiki files
(Codex Materials Wave1) untouched; no `git add .`; Owner modified/untracked files
preserved; no Home redesign; no rule engine; no school weighting; no cohort
reconstruction; no fake persistence. **Production migration prepared but NOT
applied — Owner applies via SQL Editor.**

## Next (not in Phase 1)

Interested/application universities and any admissions computation require their
own DB and are explicitly out of scope. When ready, onboarding step 3 can host
that input against a real table.

## Device-once introduction — Owner superseding decision 2026-10-10

App introduction is install-local and independent of login. Both Skip and Start
persist completion then open the existing login choice. Guest entry goes Home
without anonymous Auth creation. Android info channel uses SharedPreferences;
iOS uses an atomic Application Support marker. Existing study-state footprint or
restored Auth session identifies an earlier install; local read failure never
means new installation. Completion is not cleared on logout/provider switch.
Profile onboarding starts directly at personalization for confirmed missing
profiles. Existing shared profiles are reused; loading/error is not absence.
[Validation and pending device gates](essay-runtime-activation-2026-10-09.md#google-auth--essay-production-user-flow--2026-10-10).

## Oct19 service introduction — Owner QA acceptance

Owner preserves the existing three-slide copy and composition:
1. 레전드스터디+ — 내신 관리부터 수능, 논술 준비까지
2. 나의 학습을 기록하고 관리하세요
3. 내신·수능·논술을 하나로

The previously reported copy-alignment question is resolved by this explicit acceptance;
no copy/product change is required. Service introduction is NOT a release BLOCKER.
Owner accepts isolated fresh iOS simulator QA: three slides, transitions, Start, Skip,
real Auth choice widget/guest destination navigation, and native completion persistence.
QA used no Supabase initialization; guest destination was an isolated test route, not
a fresh server-backed Home E2E. Existing seven intro/splash tests also passed.
Existing-install study-state-v1.json/completion marker continues to suppress repeats,
including after logout. Existing physical iPhone/data/session were not modified.
Fresh-install physical iPhone acceptance is deferred to Store internal testing, not
reported as completed. Question onboarding remains accepted and unchanged.
Temporary QA harness/logs are under /private/tmp, outside the release sources.

Return to Android/iOS distribution preparation: Android AAB18 remains prepared, not
uploaded; Play registration gaps remain in final-store-rc-1. Read-only signing check
on Oct19 still finds one Apple Development identity and no Apple Distribution identity.
Signed iOS Distribution Archive/IPA remains pending. No purchases, DB changes, Store
upload/submission or public release; general HOLD.


## 2026-11-03 — 선택형 닉네임 마지막 단계

기존 상태→학교/학년→관심 대학→희망 전공 뒤 5번째 선택형 닉네임을 추가한다. 기존 `profiles.display_name` 저장/검증과 MY 편집을 재사용한다. 현재 닉네임 복원, 빈값/나중에 설정하기/미변경은 닉네임 쓰기 없음, 입력 변경분 저장 성공 후 완료, 실패 시 입력 유지·재시도. 학교·학년·대학·전공 저장 계약은 유지한다. 기존 회원 강제 온보딩·닉네임 필수화/유일성/공개 커뮤니티는 추가하지 않는다. [Owner 결정·보존 검토·실행 결과](app-release-integration-20261103.md#마지막-선택형-닉네임-승인구현--2026-11-03).

A48 iPhone12ProMax 실제 온보딩→닉네임 저장→홈/MY→앱 완전 종료·재실행 유지가 Owner 관찰 PASS(2026-11-03). 선택형 빈값/skip/기존 이름 보존·저장 실패 재시도는 기존 fake repository 검사로 구분한다. [실기기 범위 및 남은 릴리스 검수](app-release-integration-20261103.md#a48-온보딩닉네임-실기기-owner-pass--2026-11-03).

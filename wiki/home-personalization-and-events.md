# Home Personalization and Event Collection — Architecture Audit

2026-11-11 후속: [작업04 홈 설정·공식 대학 소식](task04-home-university-news-20261111.md)에서 동일 기본 홈/표시·드래그/온보딩 선택을 구현했다. 아래 역할별 preset·드래그 후순위는 과거 설계이며 최신 Owner 정책이 우선한다. 홈 A는 [04-C 운영 영수증](task04c-home-production-20261111.md)에 따라 적용 완료, C/D는 HOLD. [실계정 검수](task04c-device-verification-20261111.md) 참조.

2026-11-11 알림 상태 정정: APP 개인 알림 소비 화면은 구현돼 있으나 운영 전용 table/RPC는 없다. [로딩 수정·실제 API 확인](notification-loading-fix-20261111.md). 아래 planned 표현은 9/25 당시 감사다.

Status: **PLANNED / FOUNDATION DESIGN ONLY — 2026-09-25**

This document records the audited foundation for two future product tracks:

- Multi D-Day as an event collection that can later power Home, List and Calendar.
- Role-based Home customization as a presentation preset, never an authorization
  or product-permission model.

No Flutter feature, schema migration, Supabase mutation, notification, Calendar,
Admissions engine or analytics implementation is authorized by this document.

## Current implementation audit

### D-Day

The current model is `DayTarget` in
`lib/features/home/domain/day_target.dart`:

- `date` is normalized to a calendar date and displayed with Korean calendar-day
  arithmetic through `koreanCalendarDay()`.
- `label` is trimmed, non-empty and limited to 80 Unicode code points.
- `description()` distinguishes future `D-n`, today `D-DAY` and `지난 일정`.
- There is no id, event type, pin, ordering, creation time or update time.

`DayTargetRepository` has exactly one fetch/save/clear target contract. The
Supabase implementation in `lib/features/home/data/supabase_day_target_repository.dart`
stores only `profiles.target_date` and `profiles.target_label`, scoped to the
authenticated user. It verifies the returned row and preserves unrelated
profile/school fields. The applied storage contract is documented in
`wiki/day-7-dday-storage-proposal.md`.

`DayTargetController` returns null for a Guest because there is no owner. A Guest
can edit the in-memory provider value during the session, but it is not account,
device or cross-device persistence. Authenticated users have account persistence.

`DayTargetCard` is rendered directly by `HomePage` and opens `_TargetDialog` for
one target. The current date picker prevents creating a new past date, while an
existing target remains visible as `지난 일정`; stored data is not automatically
deleted. Coverage exists in `test/day_target_test.dart` and
`test/day_target_persistence_test.dart` for validation, KST day calculation,
Guest/session behavior, save/clear, account isolation and profile-field
preservation.

### Current Home modules

`lib/features/home/presentation/home_page.dart` currently constructs these
sections in order:

| Module | Current evidence | Future classification |
|---|---|---|
| Greeting / identity | `HomeGreeting`, profile nickname when authenticated | FIXED shell/header |
| D-Day | `DayTargetCard` | CUSTOMIZABLE |
| Study summary | `_HomeStudyCard`, `studyControllerProvider` | CUSTOMIZABLE |
| Meals | `HomeMealCard`, school/meal providers | CONDITIONAL + CUSTOMIZABLE |
| Materials search / quick filters | `_HomeSearch` and content-type chips | FIXED discovery |
| Recent materials | `PersonalMaterialList(recentViews, homeMode: true)` | CUSTOMIZABLE, auth-scoped data |
| Recent updates | `HomeRecentUpdates`, bounded content provider | CUSTOMIZABLE |
| Notification slot | non-interactive planned icon only | FUTURE / not implemented |
| Five-tab navigation | `NavigationShell` | FIXED; never customizable |

This is an audit of actual composition, not a claim that future scores, insights,
achievements or notifications exist. Today the child providers are mounted by
the Home tree; future customization must compose only enabled modules so hidden
meal/material/analytics providers do not issue unnecessary work.

## Multi D-Day architecture

### Canonical event model

The long-term source record should be one owner-scoped event collection, not
`dday1`, `dday2` columns and not a second Calendar table.

Conceptual minimum:

| Field | Policy |
|---|---|
| `id` | Stable event identity, preferably UUID |
| `owner_id` | Canonical `auth.users.id`; never client supplied |
| `title` | User text, bounded and sanitized; not a default analytics dimension |
| `event_date` | Calendar date in the product's KST date contract |
| `event_type` | Small structured category, with `other`; not an authorization role |
| `is_pinned` | MVP boolean; at most one active pin per owner |
| `display_order` | Optional future user order; do not require drag reorder in MVP |
| `created_at` / `updated_at` | Operational timestamps, not event occurrence time |

`event_date` is the occurrence date. `created_at` and `updated_at` must not be
used to calculate D-n or replace the user's event date. If an event is later
linked to an admission/application record, the event remains a presentation
record with provenance rather than becoming authoritative application state.

### Event type policy

`event_type` is useful for display, filtering, future notifications and aggregate
analytics, but it must not become a large rigid admissions enum in the first
schema. MVP should use a versioned, small taxonomy such as:

`exam`, `school`, `admissions`, `personal`, `other`.

The UI may offer labels such as 중간고사, 수행평가, 모의고사, 수능, 논술,
면접 and 합격 발표. These can map to the small category or a later taxonomy
version. Admissions-specific lifecycle/status belongs to the future Admissions
domain, not to D-Day MVP.

### Home representative policy

Home must not render the full collection. Recommended deterministic order:

1. The owner's pinned event, if one exists.
2. Otherwise the nearest event with `event_date >= today`.
3. If no current/future event exists, use a future-reviewed UX choice: compare
   continuing to emphasize the most recent past event as a history state with
   prompting “다음 일정을 추가해보세요”. This audit does not force either
   behavior.

The card shows one representative event and a compact `외 N개 일정` affordance
to the event list. A pinned past event remains stored and visibly marked as past;
pinning is an explicit user override, not automatic deletion or silent replacement.
The list can separate upcoming/today from recent past while older events remain
recoverable.

MVP permits one pin. A future invalid multi-pin state must resolve
deterministically (pinned, then earliest date, then stable id) and should be
repaired only through an explicit reviewed write, not silently during rendering.

### Management UX

```text
Home D-Day card
  ├─ 대표 일정: 수능 · D-120
  └─ 외 3개 일정 → 나의 일정

나의 일정
  ├─ [+ 일정 추가]
  ├─ 수능       대표 · 2027.11.18       [수정]
  ├─ 수행평가   2027.05.12              [수정]
  └─ 면접       2027.12.02              [수정]

일정 추가/수정
  ├─ 이름
  ├─ 날짜
  ├─ 종류(선택)
  ├─ [대표 일정으로 설정]
  └─ [저장] [삭제]
```

Calendar is not implemented here. It should read the same event collection and
apply a calendar projection; it must not introduce a parallel date/event model.

### Persistence recommendation

- Authenticated users: account-owned collection with RLS and cross-device sync.
- Guest users: local/session collection only, with no forced login for basic use.
- Guest → login: MVP may show an explicit one-time choice such as “기존에 만든
  일정 N개를 계정에 저장할까요?” and then migrate only with confirmation; do not
  silently merge, overwrite or duplicate records.
- Logout/account switch: clear the active account view and never expose another
  account's events. Deletion/retention must follow existing personal-data policy.

The existing `profiles.target_date/target_label` should not be expanded into
multiple columns. A future migration should introduce one event collection and
define a one-time compatibility path for the current single target; no migration
is created in this audit.

## Role-based Home customization

### Role contract

MVP recommends one editable **primary presentation role**, optional and skippable:

`student`, `repeat_student`, `parent`, `teacher`, `academy_instructor`, `other`.

The role selects an initial Home preset only. It is not an auth role, Supabase
RLS claim, organization membership, teacher permission, or access gate. Multiple
roles may be considered later through a separate profile-preference relation;
MVP should not add an array or permission table solely for Home presets.

Progressive profiling should ask after the user can understand the value, for
example “어떤 목적으로 LegendStudy를 사용하시나요?”, with Skip and later change
available. This follows the longitudinal strategy's rule that inputs must connect
to immediate value and must not be forced or presented as guaranteed insight.

### Recommended presets

Presets are initial defaults. Explicit user visibility choices always override a
preset, including after the user changes role.

| Role | Initial emphasis |
|---|---|
| 학생 | D-Day, 공부시간, 급식 when configured, 자료 |
| N수생 | D-Day, 공부시간, 모의고사/자료; no role-forced meal hiding |
| 학부모 | 자료, 입시정보, optional D-Day |
| 교사 | 자료, 입시정보, optional D-Day |
| 학원 강사 | 자료, 모의고사, 입시정보 |

These are presentation suggestions only. No current role or preset is implemented.

### Visibility and ordering

MVP should support module ON/OFF in a separate Settings entry such as
`홈 화면 설정`. Role selection/preset explanation should be separate from the
module toggle list so the user understands the difference between “추천 초기값”
and “내가 지금 보이는 항목”.

Drag reorder is deferred. Store a future-compatible ordered module-key list if
needed, but initially use deterministic product order and persist only explicit
visibility overrides. The five bottom tabs and core Materials search remain
fixed for navigation/accessibility.

Conditional modules must be data-aware rather than role-forced:

- Meals: school configured → show data; not configured → setup prompt or hidden
  according to user choice; no role automatically removes it.
- Study: show summary/empty state according to available study data and choice.
- Recent materials: account-scoped for signed-in users; honest empty/limited state
  for Guests.
- Scores, Insights, Achievement and Notifications: future modules, not current
  implementation or preset promises.

Home composition should check enabled modules before watching their providers.
This is especially important for meal/network providers and future Analytics;
hidden modules must not continue background queries merely because their widgets
are invisible.

## Privacy, analytics and future integrations

Event titles are free text and may contain personal or sensitive information.
Raw titles and personal event content must not be default Analytics/Cohort
dimensions or operator browsing surfaces. Prefer aggregate `role`, `event_type`,
date distance, feature usage and visibility/use patterns only after a
separate privacy and consent review. Preserve deletion and export semantics.

Future Notifications may reference an event and schedule D-7/D-1/today reminders,
but Notification Center remains planned. Achievement must not be triggered merely
because a user created a D-Day. Admissions integration may link an event to a
reviewed application/essay/interview/result record later; D-Day MVP must remain
useful without that engine.

## MVP boundary and implementation order

### Multi D-Day MVP — IMPLEMENTED / Production applied (2026-09-26)

Implemented exactly as scoped below; migration `20260926000100_day_targets.sql`
applied to Production (RLS, single-primary index, legacy backfill). Owner device
acceptance PASS (final Wave1 handoff). Calendar/notifications/admissions linking remain deferred.

1. Event collection with account (RLS) / Guest-session persistence boundary. ✓
2. Create/edit/delete + a single user-chosen representative (radio). ✓
3. Home single-target card replaced by the representative card + compact list
   (collapsed 2, "일정 N개 더보기"/접기), date `YYYY.MM.DD.(요일)`. ✓
4. Existing KST date calculation and explicit past-event policy preserved. ✓
5. Existing single profile target backfilled as a primary event; profile columns
   kept. ✓

### Home customization MVP

1. Add optional primary role/preset preference, separate from permissions.
2. Add Home module visibility preferences and Settings entry.
3. Compose Home conditionally before provider watches.
4. Keep fixed navigation/search and accessible empty/setup states.
5. Defer reorder, Calendar, notifications, imported/admissions events and
   analytics collection.

## Audit gaps / implementation risks

- A DB migration and RLS design are required for durable multi-event sync, but are
  intentionally not specified as executable SQL here.
- Guest-local persistence needs a deliberate storage choice and explicit login
  migration UX; current D-Day is session-memory only.
- Current profile schema has no role or module preferences; do not overload
  `grade_level` or add permission semantics to profiles.
- Future Home provider composition must avoid hidden network work.
- Admissions event linking, notifications and analytics require separate privacy,
  provenance and deletion review.


## Personalization package after Wave1 — Owner direction 2026-09-27

Next major product track after Wave1: first-login information onboarding with
Skip, user type, school/grade/profile, Home presets and module ON/OFF. Planning
only; implement no onboarding/profile/schema changes during Materials Wave1.
This refines the existing role/visibility plan and
[progressive profiling strategy](longitudinal-learning-admissions-data-strategy.md#progressive-profiling-and-onboarding).

One canonical data model serves Onboarding (initial acquisition), LAB (contextual
value/acquisition) and MY (view/edit/manage). Ask when the user has a reason to
enter data, can provide accurate values and receives immediate value; no screen
owns a competing profile DB. Interested universities/departments, actual
applications/university/department/admission track, and results have distinct
semantics.

School is also a potential explanatory feature for future Admissions analysis,
not merely meals/convenience data. Owner reports prior Selty service used school
as an analysis input. Preserve remaining Selty data as a future legacy
research/import asset for audit. Distinguish official university assessment
criteria from empirically/statistically estimated school effects; never present
an unvalidated school effect as an official university weighting. Existing
Admissions evidence/privacy/model gates still apply.


## Monthly integrated calendar — 2026-12-12

**PARTIAL — UI IMPLEMENTED/TESTED, 동기화 DB APPLIED·앱 DEPLOYMENT_PENDING·실계정 NOT_TESTED.** 최신 후보 `b99a5c6b`(계정 동기화; UI `7f612dec`, 검수 표시 `163cc08f`); 초기 검증 제품 `c542d464`/`fa86f2b0` 보존, [draft PR12](https://github.com/LC3808/legendstudy-app/pull/12). APP91/내신 LAB/Muselry 운영 변경0. 과거 월별 전체 타임라인 제안은 아래 Owner 확정 정책으로 대체한다.

### 확정 표시 정책

| 일정 | 달력 | 나의 주요 일정 |
|---|---|---|
| 개인 D-Day | 방점 | 기존 개인 일정, 대표 지정 보존 |
| 학교 NEIS | 방점·날짜 터치 후 당일 일정만 | 사용자가 고정한 일정만 |
| 관심·실제 지원 대학 | 공식 일정 자동 방점 | 자동 표시·숨김/복원, 동일 owner/event 중복 방지 |
| 수능 | 명시된 대입 학년도 공식 날짜 | 기본 표시·숨김/복원 |
| 전국연합·6/9월 평가원 모의평가 | 명시된 학년/학생·N수생 구분으로 방점 | 고정한 일정만 |

월요일 시작 **7열 탁상달력**. 방점은 날짜 숫자 위 별도 공간, 오늘 원형/선택 연한 배경, 토요일 파랑·일요일 빨강. 전체 학사일정 목록 기본 노출 없음. 개인 D-Day 미설정이어도 펼침/월 이동/학교 설정 가능. 날짜 선택→당일 일정→고정, 고정 해제/숨김/복원 제공. 기존 학교 검색 Bottom Sheet·개인 D-Day 관리/입력 검증·브랜드 토큰 재사용. 주요 일정에 반복 ‘지난 일정’ 설명 없음.

관심은 실제 지원으로 취급하지 않는다. 명시 학년·수험생 구분 없이 모의고사를 추정하지 않는다. 현재 프로필에 대입 학년도 열이 없어 기존 관심/지원의 명시 학년도를 재사용하며, 누락·복수 학년도 충돌이면 수능을 임의 선택하지 않는다. 현재 학년을 다른 연도 시험의 학년으로 환산하지 않는다. 공식 발표·검수된 일정부터 증분 연결하고 전체 대학 확보를 기다리지 않는다. 예정/미확인 대학 일정은 기존 PENDING 정책으로 공개하지 않고 확정과 구분한다.

### 실제 데이터·재사용·저장 범위

- 가락고 `B10/7010057`, 2026년12월 **NEIS 실제19행**. 키 없는 공개 API의5행 제한을 날짜 범위 분할7회로 대조·원본 fixture 보존. 프록시는 `SchoolSchedule`, `AA_FROM_YMD/AA_TO_YMD`, 날짜/행사/내용/학년별Y/N/*/휴업 구분을 allowlist로 반환한다. 불완전 응답은 정상 빈 목록으로 위장하지 않는다. 동일 학교·월 요청 캐시, 학교 변경 별도 키, 오류 재시도 제공. 현재 운영 neis **v41은 schedule 미지원**임을 read-only 확인했다.
- 대학 연결은 LAB `e782a722`의 [기존 후보](https://github.com/LC3808/legendstudy-app/tree/c542d464/supabase/candidates/internal_admissions_calendar_20261212)·adapter·테스트를 재사용. 연세 서울 추천형/단국 죽전 지역균형 국어국문학과 **공식6건**의 범위·URL·페이지·SHA·revision 보존. 기존 `my_admission_day_events`/개인 숨김·복원/RLS를 그대로 사용하며 관심/지원/both를 구분한다. 구 DTO도 호환. 운영 관심 gate는 OFF, 수시 지원 범위만 지원한다. 정시/전 대학 확보 완료로 주장하지 않는다.
- 수능 2027학년도(2026-11-19)·2028학년도(2027-11-18), 2026 학년별 전국연합 및6/9월 모의평가의 공식 날짜를 검증했다. [인천교육청 일정](https://www.ice.go.kr/upload/ice/na/bbs_570/2026/04/16f9bd0249ccf5ec99fdaa3e12a5df18.pdf), [평가원 기본계획·부산교육청 제공](https://www.pen.go.kr/upload/main/na/bbs_2282/ntt_1167268/doc_624bv60cf=bbvfe=42vae=8cvb6=7283vadfav8fd5_v8178.pdf), [교육부 2028 수능 발표](https://www.korea.kr/news/policyNewsView.do?newsId=148943916). 2027년 모의고사 상세 원문은 이번 확보·검증 범위 밖이며 날짜를 생성하지 않았다. 이후 공식 정정/신규 발표 반영 필요.
- 개인 D-Day는 기존 owner `day_targets`; 대학 숨김/복원은 기존 서버 preference. 초기 c542d464의 학교 고정→개인 D-Day 생성은 아래 잔여 수정에서 제거했다. 학교 원본 연결 및 개인 숨김·수능/모의고사 표시 선택은 기존 SharedPreferences의 **기기 내 계정별 표시 설정**이다. 이 당시 기기 간 동기화는 미구현이었다. 12/13 아래 계정 동기화 SQL을 운영에 적용했다. 대학 서버 숨김 계약은 별도로 보존한다. Guest는 세션만, 계정 변경 중 늦은 저장을 다른 계정에 적용하지 않는다.
- 보존 검토7: 행사일/NEIS수정일/검수일 분리; 원본19행·공식URL/revision 보존; 개인 원본/대표를 덮어쓰지 않음; 기존 Auth identity; 일정 표시를 지원/응시/합격 사실로 만들지 않음; 새 개인정보 수집 없음·공개 원문과 owner 표시 설정 분리; 방점/D-n/학년 필터는 파생 UI. Backend 전면 재설계·운영 mutation 없음.

### 검증과 실제 화면

Flutter **73 PASS**(달력14 + 기존 D-Day/입시/홈/저장 회귀59), NEIS Deno **13 PASS**, 재사용 입시 adapter/격리 PostgreSQL **20 PASS**, 변경12 Dart 파일 Analyze **No issues**. 360/390dp 실제 Flutter 렌더, 360/428dp 2배 글자 검증. 윤년·월요일 배열·방점 위치·학교설정→즉시조회·API 빈값/실패·고정/해제·숨김/복원·기존 대표 보존·학년도 추정 금지·관심/지원/both·계정격리 확인. 기존 급식 SQL181/Flutter80/OFF41은 이전 근거를 보존하며 이번에 재실행한 결과로 합산하지 않는다.

공개 일정은 실제 자료, 계정·관심/지원 연결은 합성 검수용이다. 스크린샷은 Flutter widget rendering이며 운영 Auth/실기기 PASS를 뜻하지 않는다. Owner의 7열 샘플과 날짜 위 방점/당일 선택/하단 고정 방식 대조 완료.

| 화면 | 실제 Flutter 렌더 |
|---|---|
| 기본 월간·방점·개인 미설정 360dp | [화면](assets/dday-calendar-20261212/schedule-360-no-dday-expanded.png) |
| 날짜 선택·당일 일정 | [화면](assets/dday-calendar-20261212/calendar-selected-day.png) |
| 학교 고정 후 주요 일정 | [화면](assets/dday-calendar-20261212/calendar-360-one-tap-pinned.png) |
| 학교 미설정·달력 유지 | [화면](assets/dday-calendar-20261212/schedule-360-no-school.png) |
| 관심·지원 대학 자동 연동 | [화면](assets/dday-calendar-20261212/calendar-college-both.png) |
| 수능·고정 모의평가 | [화면](assets/dday-calendar-20261212/calendar-exams-pinned.png) |

### 운영 적용 순서와 잔여

새 학교 일정 DB migration 없음. 기존 급식 운영 패키지·APP91은 보존. `build/calendar-release/LegendStudy_calendar_c542d464.zip`에 candidate neis/관심 SQL, read-only 확인한 neis v41 원복 소스 및 manifest 제공. ZIP SHA256 `d74f8acfb5f50716d0ef3acb127dc1f431c531868e54bb4b5657430e952cb801`. 운영 적용·main 제품 merge·스토어는 Owner 절차, 이번 실행0.

1. 승인된 통합 source와 manifest 대조. 현재 neis readback/키 존재/기존 학교검색·급식 기준 결과 확인. 승인 후 candidate 작업 폴더에서 `supabase functions deploy neis --project-ref stlhijzpjfgwwdgunlsd --no-verify-jwt`. 기존 서버 NEIS 키 재사용, 키 복사/신규 공개 없음. 실제 schedule19행·빈월·실패·검색·급식을 확인한다. 실패 시 패키지 rollback의 v41 소스에서 같은 명령으로 원복하고 기존 조회를 확인한다.
2. 관심 연동은 [기존 README 실행 순서](https://github.com/LC3808/legendstudy-app/blob/c542d464/supabase/candidates/internal_admissions_calendar_20261212/README.md#installation-off-and-recovery): `interest-preflight.sql` → preimage 일치 확인 → `interest-install.sql`(OFF) → 현재 관리자 catalog로 공식 자료 import plan → 실제 Auth/APP·WEB/탈퇴 검증 → 별도 활성화 승인 후 `interest-enable.sql`. LAB 연결은 기존 LAB 설치가 있을 때만 `interest-connect-lab.sql`. 복구는 `interest-off.sql`, 원본/숨김 이력 삭제 금지. 검증 acknowledgment를 사실 없이 설정하지 않는다.
3. 실제 로그인 계정의 학교 설정/NEIS/관심·지원 동기화 및 기기 검수 후 앱 통합·릴리스. **실제 Auth/기기·NEIS 배포·관심 gate 활성화·Store는 미완료**. 학교/시험 표시 설정 동기화는 실계정 검수가 잔여이며, 미확보 대학/미검증 미래 모의고사 자료는 별도 잔여다.


### 잔여 마무리 — 2026-12-12 Owner 최종 지시

대기 중29항목 지시서는 이번 최종 지시로 대체한다. 기존7열/NEIS/입시연동/공식 revision·숨김/복원·관심OFF 후보를 재개발하지 않았다. 제품 `7f612dec`, 검수 fixture 표기 `163cc08f`.

- 학교 고정은 기존 계정별 표시 설정에 원본 참조만 저장하며 `day_targets` INSERT/DELETE를 호출하지 않는다. 긴 제목도 편집창·확인창 없이1회 고정. 개인/대표 D-Day 불변. 고정 해제는 하단 표시만 제거, 방점 유지. 초기 후보가 이미 만든 개인 행도 임의 삭제하지 않는다.
- 주요 일정은 가까운 날짜순, 지난 일정은 뒤로 정렬. 기본4개와 필요한 경우에만 더보기. 긴 제목2줄, 다른 연도는 연도 표시. 조회 중 이전 계정 표시 설정을 노출하지 않는다.
- 변경분 **6 PASS**, 영향받는 개인 D-Day UI 회귀 **7 PASS**, 변경5 Dart Analyze PASS. 학교 상세/한번고정/긴제목/실패재시도/개인복제0/주요일정정렬·더보기/시험숨김복원, 360·428dp/2배글자 검증. 기존73/NEIS13/입시20 근거는 재사용하며 이번 재실행으로 합산하지 않는다.
- 새로운 실제 Flutter 화면만 추가: [개인 복제 없는 학교 고정](assets/dday-calendar-20261212/calendar-final-school-pin.png), [많은 일정](assets/dday-calendar-20261212/calendar-final-many-collapsed.png), [긴 제목](assets/dday-calendar-20261212/calendar-final-long-pin.png). 학교 고정은 기존 공개 fixture, 긴 제목·다수 개인 일정·계정은 합성 검수용으로 화면에 표시.
- Backend/SQL/공식 데이터 변경0. 11/20 운영 입시 DB 재설치0·운영 mutation0. 기존 적용 패키지는 그대로 유효하며 앱 source만 최신 후보 사용. NEIS 배포/관심 gate 활성화/실계정·기기/Store 승인대기 및 표시 설정의 기기 간 동기화 제한은 유지. 공식 대학 자료 확보는 내신 LAB 담당, 달력 중복 수집0. APP91·급식·내신·Muselry 운영 보존.


### 계정 간 달력 표시 설정 동기화 — 2026-12-12

**PARTIAL · 운영 DB APPLIED · 앱 DEPLOYMENT_PENDING.** 제품 `b99a5c6b`, 기능 브랜치 `3454662b`. Owner 추가 지시대로 학교·시험 고정/해제 및 숨김/복원을 계정 기준 저장으로 연결했다. 기존 개인 D-Day 및 대학 입시 숨김/복원 계약은 변경하지 않았다. 새 화면 변경은 없어 기존 Flutter 렌더를 재사용한다.

- 기존 `home_configuration_revisions`에 nullable `calendar_preferences`만 추가하고 `my_home_configuration` / `save_my_home_configuration` 두 RPC를 확장한다. 새 테이블·공개 RPC 없음. 기존 Home 카드 저장도 최신 달력 설정을 보존한다. 달력 저장 뒤 Home 설정 provider를 갱신한다.
- 변경 한 건을 서버 최신 revision에 적용하며 CAS 충돌은 재조회 후 최대 3회 시도한다. 다른 기기의 홈 배치를 덮어쓰지 않는다. 로그인/달력 재진입/앱 복귀 시 다시 읽는다. 실시간 구독은 사용하지 않는다.
- 기존 로컬 설정은 서버 값이 없는 최초 한 번만 이관한다. 먼저 저장된 서버 스냅샷이 우선하며 다른 기기의 오래된 캐시로 해제한 선택을 복원하지 않는다. 이후 로컬은 캐시다. Guest는 세션만 유지하고 계정에 합치지 않는다. 계정 변경 중 늦은 응답은 적용하지 않는다.
- 서버 미적용·오프라인·저장 실패는 동기화 성공으로 처리하지 않는다. 서버 저장 성공 후 캐시 실패는 저장 성공을 취소하지 않는다. 학교 고정은 원본 NEIS 스냅샷을 보존하며 개인 `day_targets`를 생성하지 않는다.
- 보존 검토 7항목: 행사 날짜와 저장 시각 분리 / 원본 학교 일정·이전 revision 보존 / append-only 저장 / 기존 Auth 주체 사용 / 표시 선택을 지원·합격 사실로 취급하지 않음 / 기존 계정 권한·삭제 cascade 유지 / 방점·주요 일정은 원본에서 파생하는 표시 상태로 유지. 운영 DB·APP91·Muselry·내신 LAB 변경0.

**변경분 검증:** Flutter **27 PASS**(동기화10 + 기존 Home14 + 학교 고정3), 변경4파일 Analyze PASS. 마지막 연결 후 동기화/Home24 재확인 및 변경파일 직접 Dart Analyze PASS. Flutter 분석 서버의 JSON 전송 오류 1회는 직접 분석으로 우회했다. 격리 PostgreSQL17 **delta 시나리오1 PASS**: 계정 격리·두 클라이언트 선택 교환·CAS/재시도·구 Home 저장 보존·잘못된 입력/직접 테이블 접근 거부·탈퇴 cascade·원본 RPC 복구. 입시 RPC3개 hash 불변, 개인 D-Day 생성0. 테스트는 합성 계정이며 실제 운영 Auth/물리 두 기기 검수는 **NOT_TESTED**다.

#### 2026-12-13 운영 DB 적용 확인

Owner preflight PASS 후 설치 성공 보고. 운영 메타데이터 읽기 전용 postflight PASS. calendar_preferences는 nullable jsonb, RLS 활성, anon·authenticated 직접 SELECT/INSERT/UPDATE/DELETE 불가. 두 RPC 모두 SECURITY DEFINER, 빈 search_path, anon 실행 불가, authenticated 실행 가능. 조회·저장 함수 본문 MD5가 각각 `0ed543a380bab15a6fc1012d411617ae`, `dad697270751be9a66f87f2e5e87f61e`로 b99a5c6b 설치본과 일치했다. 설치 재실행 금지. 다음은 아래 4번 실계정 검수다.

#### Owner 운영 적용 순서

기존 2026-11-20 입시 DB와 Home 최초 설치 migration은 **재실행하지 않는다**. 아래 후보만 기존 승인 절차로 적용한다. 앱 배포/활성화 승인은 별도다.

1. [preflight SQL](https://github.com/LC3808/legendstudy-app/blob/b99a5c6b/supabase/candidates/internal_admissions_calendar_20261212/calendar-sync-preflight.sql): 읽기 RPC MD5 `dd86b20e7ef547a061a67459f6252083`, 저장 RPC `12d3286751b7bc9f11bdc1c9f2e0ff9e`, 신규 열 없음 확인. 12/12 운영 읽기 조회로 이 preimage를 확인했다. 다르면 중단한다.
2. [install SQL](https://github.com/LC3808/legendstudy-app/blob/b99a5c6b/supabase/candidates/internal_admissions_calendar_20261212/calendar-sync-install.sql): 단일 트랜잭션, 원본 함수 hash guard, 기존 이력 UPDATE 없음. 이미 설치된 경우 재실행하지 않는다.
3. [postflight SQL](https://github.com/LC3808/legendstudy-app/blob/b99a5c6b/supabase/candidates/internal_admissions_calendar_20261212/calendar-sync-postflight.sql): nullable jsonb 열, RLS true, anon/authenticated 직접 테이블 읽기·쓰기 false, authenticated RPC 실행 true 및 anon 실행 false 확인.
4. 실제 동일 계정 A/B에서 학교·시험 고정→재진입/복귀→상대 기기 반영, 해제/숨김/복원, 다른 계정 격리, 기존 Home 저장·개인 D-Day·대학 입시 숨김 유지, 탈퇴 정리를 확인한다. 그 결과로 운영 TESTED 여부를 갱신한다.
5. 필요 시 [rollback SQL](https://github.com/LC3808/legendstudy-app/blob/b99a5c6b/supabase/candidates/internal_admissions_calendar_20261212/calendar-sync-rollback.sql)로 두 Home RPC만 원본 복구한다. 다른 후속 변경이 없는지 먼저 비교한다. 추가 열과 이력은 삭제하지 않는다. 신규 앱 동기화는 중단된다. 복구 후 구 Home 저장은 최신 행에 calendar null을 만들 수 있으므로, 재활성화 전 마지막 유효 스냅샷 보존/복구를 검토해야 한다. install 단순 재실행은 지원하지 않는다.

[격리 SQL 결과·파일 해시](https://github.com/LC3808/legendstudy-app/blob/b99a5c6b/supabase/candidates/internal_admissions_calendar_20261212/calendar-sync-test-result.json). 실계정 두 기기 확인과 앱 배포가 남았다.

### APP92 20261215

[통합 결과](roadmap-monetization-and-in-app-learning.md#app92-20261215). 12/13 동기화 DB APPLIED 유지. 운영 Home RPC 두 해시가 postflight와 동일하다. 개인·지원 대학 RPC 보존. 재설치·원복 없음. 운영 NEIS v41에 없던 SchoolSchedule을 12/15 Owner 승인 후 v42로 배포했다. ACTIVE, verify_jwt=false 유지, index.ts와 handler.ts가 55d04e00과 바이트 일치. 복구 기준은 기존 v41과 일치한 43aac239의 두 파일. 가락고 B10/7010057 검색·상세 각 1건, 202612 일정 19건 모두 학교·월 일치, 급식 12/15 빈 결과와 12/08·12/01·09/01 각 1건 HTTP 200 확인. 관심 대학 gate 함수와 internal_admissions_goals 테이블 미설치로 자동 연동 OFF. 내신 검수 일정 6건을 운영 노출로 간주하지 않는다. 승인 후 전용 계정 A에서 고정 → B 재진입 후 확인 → B 해제/숨김 → A 복귀 후 확인. 방점 유지·복원·개인 일정 중복 없음·다른 계정과 학교 전환 확인은 NOT_TESTED.

### APP92 일정 강조와 급식 헤더

직접 등록한 D-Day와 고정한 학교·시험 일정은 접힌 배너와 펼친 주요 일정에서 큰 파란 글씨로 구분한다. 대표 일정, 표시 순서, 원본 및 동기화는 유지한다. 급식 제목 옆에 초록색 급식 자랑 링크를 두고 학교명은 공간이 허용되면 같은 줄 오른쪽에 표시한다. 홈·피드에서 작성 동작은 급식 자랑하기로 통일한다. [검수 결과](app-release-89-preparation-20261125.md#app92-급식-최종-20261215)

나의 공부 시간 배너는 전체 기간 조회를 유지하면서 기간 문구를 생략한다. 학습 화면은 기간 선택을 유지한다. 홈의 최근 획득 배지는 40dp로 줄이고 배지명과 배지 보기만 남긴다. 미획득 상태는 다음 목표임을 표시한다.

## APP93 calendar toggle

2026-12-16 [887285f9](https://github.com/LC3808/legendstudy-app/commit/887285f973b2ae43e23fc6f4fe8e67b041117315) 홈 달력 아이콘과 ‘D-Day · 학교 일정’ 제목에도 오른쪽 화살표와 같은 펼치기·접기를 연결했다. 펼칠 때 설정 갱신과 기존 분석 이벤트를 공유한다. 일정 추가·관리는 별도 동작이며 저장과 동기화는 그대로다. school_schedule_test 및 day_target_test 26 PASS(360dp 세 영역 토글과 일정 추가 독립 동작 포함), 변경 파일 분석 이상 없음. APP93 통합·실기기 확인·배포 대기.

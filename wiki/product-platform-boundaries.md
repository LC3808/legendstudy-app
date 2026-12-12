# Product Platform Boundaries

Recorded: 2026-09-20. **CANONICAL DIRECTION / DOCUMENTATION ONLY.**
Product family and B2B/security requirements: [product architecture](product-architecture.md).
Actual implementation: [current status](current-status.md).

## App and Web allocation

**APP = Quick / Action / Habit / Notification.**
**WEB = Deep / Analysis / Creation / Management.**

| Journey | LegendStudy+ App | LegendStudy LAB Web |
|---|---|---|
| Materials / daily study | Search, save/revisit, permitted resource access, timer, exam/OMR, quick results | Deep workspace where a module needs it; existing public archive remains legendstudy.com |
| Academic analysis | Recent results, key changes, simple graphs, weak subjects, immediate learning actions | Full periods, exam/subject comparisons, detailed charts and domain analysis, study-time × scores, long-term trends, detailed strategy |
| Essay module | Completion alerts, recent results, key feedback, rewrite reminders | Passages, answer authoring, full feedback, original comparison, detailed evaluation and history comparison |
| Activity Portfolio | Quick evidence/activity capture and reminders | Organize/review evidence, detailed portfolio creation and analysis |
| Teacher / School (future) | Appropriate quick follow-up only, after separate scope approval | Evidence-based creation, batch/cohort analytics, role-scoped management and export |

Do not duplicate every function identically across App/Web. Both are views over
the same canonical data, not separate personal record silos. Notifications and
cross-platform links must respect authentication/authorization and unavailable
states; no automatic SSO, token-in-URL or shared-cookie contract is implied.
This table is a target allocation, not proof that features currently exist.
The native App must not become a WebView wrapper.

## Current implementation boundary

App Home/MY open the public LAB root externally. App and LAB target the same
canonical Supabase identity; Owner reports LAB Web Auth PASS (2026-09-21), while
App Email login and session restore also passed Owner iPhone Profile E2E. Actual
App↔LAB `auth.users.id` equality remains unverified and is tracked in
[Owner acceptance](auth-native-owner-acceptance.md).
Session handoff, record sync and payment are not implemented or implied. LAB is a separate repository.
The current app entry still uses essay-oriented introductory copy; this is a
known future copy/IA alignment item, not the canonical definition of LAB.
No app/Web code or deployed copy changes are made in this documentation task.

## Public information architecture — TARGET

The LAB/Web public site should provide: service introduction, how to use,
module-specific guides, institution/school use, partnership inquiries, support,
privacy policy, terms, account deletion guidance, security/data protection.
Institution pages may explain school scenarios, onboarding, upload methods,
analysis examples, security/privacy and inquiry/demo requests. Use synthetic or
properly authorized examples; do not expose student records publicly.
These pages are requirements, not claims of existing deployed pages. Policy and
security wording must match actual verified services and responsible review.

## Domain strategy

Current canonical LAB URL: **https://lab.legendstudy.com/**, as already recorded
by the Owner and existing app-entry evidence; no fresh network/deployment check
was performed in this documentation task. legendstudy.com remains the original
public source and archive, not a synonym for LAB.

Long-term candidates only: school.legendstudy.com, teacher.legendstudy.com,
record.legendstudy.com; optional marketing domain ls-school.com. Ownership,
availability, purchase and deployment are not verified or decided. Korean/mixed
names require evaluation of typing, email, sharing and international compatibility.
If a separate domain is purchased, prefer evaluating redirects to the canonical
product URL before creating duplicate sites/identities. No Cloudflare/DNS change,
domain purchase or new live endpoint is authorized by this document.

Module launches, authenticated IA and linking behavior need separate product and
security acceptance. The priority order is maintained only in
[product architecture](product-architecture.md#delivery-priority-and-remaining-decisions).

## 2026-09-23 App IA boundary

Learning owns timer/exam execution, answers/scoring/basic result. LAB tab is a native
service hub for existing external Web entry; advanced analysis remains LAB scope.
Future Community reuses auth-owned LegendStudy nickname/avatar; school/grade are
private personalization until explicit policy. No social profile import, shared
session transport, new public profile SELECT, or Community implementation here.
LAB Web Account/logout-confirmation/mobile cleanup is a separate repository task.

## 2026-09-23 dashboard refinements and future Community

MY summarizes; App LAB offers score/essay overview; Web LAB holds future detailed
analysis/reports. Basic deterministic Study Trends belong to App personal learning,
not an AI/admission model. Existing Auth/shared account and independent sessions stay.

Future MY Community query contract: owner-scoped own posts count/list, distinct
commented posts count/list, liked posts count/list with pagination and deleted/
blocked-content handling. No backend, counters or inactive menus are created now.
Author identity is own LegendStudy nickname + avatar. Current avatar is private;
a future public image projection/delivery and public nickname API require separate
privacy/RLS design, never public SELECT of all profiles. Email/provider stay private;
school/grade disclosure is undecided. Boards/comments/likes/report/block/moderation
remain FUTURE. LAB Web UI logout/account simplification remains a separate repo task.


## Community safety release gate — future, not implemented

Community must ship user block, post report, comment report, filtering/moderation,
operator response workflow, developer/support contact and Community terms/policy
together. Block must exclude the blocked author's posts and comments from the
blocker's feed/query; a block-list screen alone does not pass acceptance.
Future user_blocks contract: blocker_user_id, blocked_user_id, created_at;
unique pair, no self-block, owner-only read/create/remove RLS. No table created now.
Future MY activities: authored/commented/liked posts and blocked-user management;
remain hidden until backend exists. Nickname/avatar only for public identity;
email/provider private, school/grade publication remains undecided. These are
product release requirements, not a claim of App Store approval.

## Current three-layer refinement — 2026-09-24

[Owner three-layer allocation](product-architecture.md#academic-analytics-three-layer-allocation--2026-09-24)
supersedes treating all analysis as Web-only. MY snapshots lead to existing Mobile
LAB internal-grade/mock detail; Web remains deep work. Native App LAB has independent
3entries; MY no longer opens the public LAB root. Essay uses the safe external root.
MY uses push navigation so Back returns MY; LAB caller returns LAB; direct nested
links retain canonical LAB parent. No arbitrary return URL or session transport.
Earlier blanket shared-identity-unverified statements are historical: Apple/Google
Owner PASS, Kakao equality NOT VERIFIED; current Auth acceptance remains authoritative.

## Longitudinal data allocation — 2026-09-24

[Canonical longitudinal strategy](longitudinal-learning-admissions-data-strategy.md#comparison-ux-and-three-layer-allocation)
provides the future data basis for MY Snapshot/position, Mobile LAB actionable
cohort comparisons/bounded simulation, and Web LAB deep multi-cohort/provenance/
reports. Keep the three layers over shared canonical data, not duplicate records.
[External/B2B boundary](longitudinal-learning-admissions-data-strategy.md#external-sharing-and-b2b-boundary)
requires separate Privacy/Legal/Governance review; neither a school membership nor
this strategy grants access to raw student records. No feature implementation.

## 2026-12-12 Meal community implementation boundary

[급식 자랑 구현 승인과 검증](roadmap-monetization-and-in-app-learning.md#meal-community-20261212)이 위 future/not-implemented 설명의 급식 범위를 대체한다. 공개 identity는 기존 닉네임과 작성 당시 NEIS 학교 스냅샷만 표시하며 실명/학번/이메일/학년·private avatar는 공개하지 않는다. 자기 등록 학교를 재학 인증으로 표시하지 않는다. 공개 profiles SELECT 없이 DTO/RPC, 신고/차단/관리자 처리와 탈퇴 정리를 함께 구현했다. 운영 미적용·default OFF, 내신/APP91보존. 다른 커뮤니티/개인메시지/추가 공개 프로필은 승인 범위 밖이다.

## 2026-12-12 Approved source reuse boundary

[Owner 독립이식](roadmap-monetization-and-in-app-learning.md#muselry-reuse--20261212): Muselry 소스·검증 패턴만 읽기 참조/독립 수정 가능, 운영데이터·인증·DB·Storage·설정 공유 금지. 양방향 차단은 인증 관계 제한이며 익명 공개조회/이미 다운로드한 정보 회수와 구분. 관리자 명시적 검토읽기는 별도 권한 검사. 급식 알림·사용자검색은 미출시라 차단검증 PASS로 기록하지 않는다.

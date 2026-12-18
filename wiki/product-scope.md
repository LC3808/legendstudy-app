# Product Scope


## 최신 Owner 범위 — 2026-12-12

[사용자 확보 우선·무료 단계 출시·통합 프리미엄](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)이 과거 일정/tier 제안보다 우선한다. [APP91 무료 오답노트 출시 완료](app-release-89-preparation-20261125.md#2026-12-12-app91-정식-출시-완료). 신규 개발 최우선은 내신 LAB이며 수능·논술 안정 운영과 수능 문항 구축은 독립 유지한다. 내신 성적 관리·기본 분석·학교 기출은 개별 완성 순서대로 출시할 수 있도록 설계한다. 기존 무료 기능 임의 유료화 금지. 프리미엄 단독 출시·실제 상품 등록·신규 구독 활성화 HOLD, 기존 논술 유료 첨삭과 광고는 유지한다. 내신은 2028학년도/5등급제 상세 구조 우선·대량 데이터 구축 후속이며 승인된 현재 작업은 계속한다. Owner가 설계 종료·격리 구현을 승인했으며 문서 교차검증 대기를 전체 구현 gate로 사용하지 않는다. 관련 구현/운영 상태는 current-status 및 기능 Wiki를 따른다.

현재 내신 LAB은 2028·5등급 중심/9등급 지속지원의 [첫 실행 마일스톤](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12)을 구현·격리 검증했다. SQL/RPC/Native UI 실제 코드 중심 협업으로 진행한다. 별도 중간 승인 없이 격리 개발·합성 테스트를 계속하며 중대한 제품정책/운영영향/운영 Migration·배포만 Owner 요청 대상이다. 진접고OCR/실학생연구반입/셀티/실상품등록·결제 HOLD는 유지한다.

Current Owner clarification2026-09-30: [post-audit Product boundaries](product-architecture.md#post-audit-owner-alignment--2026-09-30) and [Essay first → post-CSAT admissions → January expansion](roadmap-academic-analytics.md#phased-and-source-gated--owner-clarification-2026-09-30) take precedence over earlier broad defer/order wording. Future Academic/Admission remains phased and source-gated, not cancelled. No new foundation implementation is authorized.

**Current Owner target2026-09-29:** [2026–2027 canonical roadmap](roadmap-monetization-and-in-app-learning.md#20262027-roadmap-and-monetization--owner-decision-2026-09-29) 우선.
10월 중순 App+Essay Store 출시·10월 말 안정화 후 Mock/CSAT BETA, 2027 내신/Admissions.
아래 과거 순서는 이 목표로 대체되며 미구현 기능의 자동 승인/완료를 뜻하지 않는다.

**Historical Owner priority2026-09-27:** Materials final device QA → Essay LAB canonical
model (separate instruction) → internal-grade → mock-score → admissions.
[Source policy, corpus target and handoff](materials-closeout-essay-lab-handoff.md).
No Essay LAB/payment/admissions implementation is included in Materials closeout.

## Current delivery priority — 2026-09-20

Current cross-product priority is Auth Production completion → App/Web boundary
→ LAB authenticated IA/UX → Core release readiness → Academic Record/Analytics
→ Essay service → Teacher/School B2B. Canonical direction and scope limits live in
[product architecture](product-architecture.md) and [platform boundaries](product-platform-boundaries.md).
Materials remains independent and free; Guest access and existing Core quality
must be preserved. Daily Sync stays a backlog contract, not newly authorized work.
Older targets below are historical, not implementation claims or an override of
this order. Email/password exists; social-only is superseded, provider flags and
Production acceptance remain gates. Viewer, payments, Achievement, Community
and B2B implementation are not authorized by this documentation update.

## v1.0 target

### Core content experience
- Home with recent public content across exam materials, study collections, education/admissions columns and university essays, plus the planned major exam countdown
- Browse by content type; exam-specific grade/year/session/type/subject filters where data supports them
- Unified content search and native content detail; optional resources/type-specific metadata
- Resource detail page
- PDF viewing
- Answer/explanation access
- English listening/audio access where available
- Recent items across all content types
- Saved/bookmarked items across all content types

### Account/personalization
- Google login
- Apple login
- Kakao login
- Naver login
- Social-login-only; no Facebook, X or email/password signup in v1
- My page
- School and grade settings (persistence requires login)
- NEIS school meals
- Study timer: guest temporary execution allowed, durable history requires login
- Study-time history and accumulated time for authenticated users
- Cross-device sync for personalized data when logged in

### Notifications
- New material notifications
- Major exam schedule notifications

### Monetization foundation
- Free app with ads; no interstitial ads in v1
- ₩4,900 one-time “커피 한 잔 후원” permanently removes ads
- Not a subscription and not a core-feature unlock
- No ads in PDF viewing, timer execution, login, school setup or between important CTAs

## Explicitly not required for initial v1.0

- Community / free-talk board
- Meal-photo/community
- Advanced badge/achievement system
- Friends/ranking
- AI/personalized recommendation engine
- Early-admission acceptance prediction service

These may be promoted into v1.0 only by an explicit product decision recorded in `decisions.md`.
The long-term shape of the achievement system and the admission-prediction
service is recorded in [roadmap-academic-analytics.md](roadmap-academic-analytics.md);
that roadmap does not promote either into v1.0.
The long-term shape of Community, the in-app viewer and paid tiers is recorded in
[roadmap-monetization-and-in-app-learning.md](roadmap-monetization-and-in-app-learning.md);
that roadmap does not promote Community into v1.0 either.

## UX principle

Study material access should not require login unless the operation is inherently personal (save/sync/profile/etc.).

## Day 3 schema boundary

Push notifications remain in v1.0 product scope: new material and major exam
schedule notifications. Data Model v0.1 covers content + basic personalization
only. Device push tokens, notification preferences and delivery backend are
intentionally deferred to a later **v1.0 implementation milestone**, not v1.1/v2.
No profiles.interest_subjects array is added; any future subject preference uses
an explicitly designed normalized relation.

## Unified content boundary

General study PDFs, education/admissions columns, university essay materials and
other reviewed educational content do not require an exam record. Original-post
opening is permitted from native cards/details; a full native article body is not
required in this schema milestone. The app does not scrape HTML during normal use
or become a WebView clone. Home “recent updates” means known source publication/
modification time, not app ingestion time. No recommendation engine, university
master or additional social functionality is introduced by this clarification.

## Day 5 scope update

The owner explicitly promoted school settings, NEIS meals, timer/history, social
Auth and the ad-removal support purchase into v1. See ui-ux-v1.md for the approved
policy and guest/auth boundary. This does not authorize backend implementation in
Day 5: only Home/Materials/Study/MY navigation and UI skeletons, with existing
ContentRepository reads retained. Saved is under MY, not a bottom tab.

## Integrated In-App Exam V1 boundary

[Canonical In-App Exam architecture](architecture-in-app-exam.md) refines the
previous viewer → attempt ordering. Primary mobile is paper-first/answer-first:
exam selection → Attempt → OMR/answers → unanswered review → submit → server
score → raw score/basic grade/cutoff → Academic Record → history/basic comparison.
Viewer is optional and failures cannot block this engine. Optional Tablet viewing
remains a separate route. This feature-V1 contract does not promote all roadmaps
into the initial app release. Deep Analytics/AI strategy remains V2+; original
rights/storage restrictions stand and integrated engine readiness is CONDITIONAL.

## Owner MY Achievement surface amendment — 2026-09-23

MY collection access and a compact earned-achievement visual are accepted product
directions. FOUNDATION only in this release: data/UX contract in
[Achievement Engine](roadmap-academic-analytics.md#9-achievement--badge-engine).
No catalogue, award persistence, collection UI or Level system is implemented.
Advanced badge/achievement engine remains outside the initial required release;
roadmap examples are not approved production awards. No migration is required by
this documentation foundation.

## Analytics layer and research scope — 2026-09-24

[Three-layer allocation](product-architecture.md#academic-analytics-three-layer-allocation--2026-09-24)
is approved direction: MY snapshot / Mobile LAB actionable analysis / Web LAB deep
work. Candidate checkers, simulations, advanced analytics, admissions judgments and
notification delivery are not newly implemented or approved by this UI task.
[Research registry](research-registry.md) records Daily Sync research complete per
Owner, implementation pending; original report evidence remains unavailable here.
Admission probability/bands/automatic eligibility/AI judgment are research-gated,
not permanently removed. Compliance P0 evidence audit remains pending.

## Longitudinal strategy scope — 2026-09-24

[Longitudinal Learning and Admissions Data Strategy](longitudinal-learning-admissions-data-strategy.md)
is an Owner-adopted HIGH / CANONICAL PRODUCT STRATEGY, not a v1 feature promotion.
Data preservation/context/provenance must inform future designs now; full personal
history, Application/Outcome, cohort, consulting and predictive models advance by
their separate scope/data/privacy/statistical/evidence gates. Existing excluded
features and meaningful Guest/free access remain. This update implements nothing.


## 2026-11-30 Owner 우선순위

[최신결정](decisions.md#2026-11-30--고1고2-학습-강화-및-매출-전-운영비-억제): 고1·고2 학습서비스 강화/장기유료전환, 매출전운영비억제, PITR보류. 현 단계는 P0운영안정성 확인과기존APP89 QA준비이며 신규제품·운영변경승인은아니다. 가입추세와매출보고는실제계측과구분한다.

## 2026-12-12 내신 LAB Phase 0

기존 내신/Admissions 로드맵의 조사·설계를 [내신 LAB Phase 0](internal-lab-phase0-20261212.md)로 구체화했다. 이번은 A–O 명세·공식 Wiki만 승인, 실제 구현/배포/결제는 별도다. 무료 학교 기출·프리미엄 AI 응용·과목별1회 체험·개인 자료 비공개 원칙을 적용한다.

## 2026-12-12 내신 Phase 1 격리 구현

[Phase1 구현·검증·미완료](internal-lab-phase0-20261212.md#phase-1-implementation--2026-12-12). Owner 승인으로 성적 관리·학교 기출·공식 환산 기반·Native UI 격리 개발에 착수했다. 운영 DB/배포/공개/유료AI/포인트/구독 활성화는 승인 범위 밖이며 이번 실행0.

## 2026-12-12 Meal community parallel delivery

Owner는 급식 자랑을 무료 사용자 참여 기능으로 승격해 내신 LAB 개선과 병행 구현하도록 지시했다. [현재 구현·검수·운영 경계](roadmap-monetization-and-in-app-learning.md#meal-community-20261212)와 [결정](decisions.md#2026-12-12--급식-자랑-무료-커뮤니티-격리-구현-승인)을 따른다. 사진 피드·작성·댓글·좋아요·소유자 관리·신고/차단/관리자까지 초기 범위이며 하단 탭/새 상품/대댓글/개인메시지는 추가하지 않는다. 운영 Migration/배포·스토어는 별도 절차, APP91과 내신 진행은 보존한다.

## 학교 기출 지원 범위 20261218

[모든 교과의 학교 기출은 무료](decisions.md#app94-전-과목-기출-20261218). 교과별 단계 제한은 AI 응용 문제에만 적용한다. [검증 범위](internal-lab-phase0-20261212.md#app94-전-과목-20261218).

# LegendStudy Product Family Architecture

**최신 내신 단계:** [설계 종료·실제 구현 승인 및 첫 마일스톤](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12). 문서 교차검증 대기를 구현 차단 조건으로 사용하지 않고 실제 코드·SQL·UI 연결을 검토한다.

## 2026-12-12 사용자 확보 우선

[최신 제품·수익화 결정](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)을 우선한다. 신규 회원/활성/재방문·학습/성적 기록·학교 콘텐츠·신뢰도 확보가 현 단계 목표다. 무료 오답노트는 APP91 1.0.9(91)로 출시 완료(12/12 Owner확인). 신규 개발 최우선은 내신 LAB 상세 설계이며 수능·논술 안정 운영과 수능 문항 구축은 독립 유지한다. 완성된 무료 기능은 순차 출시한다. 수능·내신 프리미엄은 통합 서비스 완성 후 함께 출시, 단독 출시 및 신규 상품 등록/결제 활성화 HOLD. APP/WEB 공통 서버 entitlement와 동일 identity를 사용하고 기존 논술 첨삭권 원장은 분리한다. 진행 중인 개발·설계 결과와 APP90/91 산출물은 보존한다. 아래 과거 우선순위와 충돌하는 부분은 이번 결정으로 대체한다.

## Post-audit Owner alignment — 2026-09-30

Cross Review A/B와 Owner 교차검토의 **HEALTHY_WITH_DEBT** 판정을 유지한다.
대규모 refactor/consolidation은 필요하지 않으며 [Cross Review A](platform-architecture-health-review-a.md)는 당시 사실 그대로 보존한다. Claude의 별도 Architecture Baseline은 이 문서와 병행 조율하되, 실제 구현과 명시적 Owner 결정이 우선한다. 이번 정합화는 새 foundation/기능 구현 승인이 아니다.

**ONE IDENTITY · ONE STUDENT PROFILE EXPERIENCE ≠ ONE PROFILES TABLE.**
온보딩에서 학교·학년·희망 대학·희망 학과/모집단위 및 필요한 학업/진학 context를 단계적으로 입력하고 MY에서 통합 확인/수정한다. 대학 입시 뉴스·일정·모집요강·입결·논술 자료·성적 분석·대학/학과 비교·진학 분석·합격예측의 개인화에 쓰되, 각 사실은 자기 canonical domain이 소유한다. profiles에 Membership/Transcript/Application/Entitlement/Human Review를 몰아넣지 않는다.

학교 preference ≠ 검증된 Organization Membership; mock self-score ≠ 공식 transcript;
공식 admission formula ≠ LegendStudy analysis model; domain fact ≠ analytics event;
model evaluation ≠ human quality judgment. 미래 B2B 소속은 현재 학교 선택으로 권한을 얻지 않는다.
[상업 모델](roadmap-monetization-and-in-app-learning.md#post-audit-commercial-boundary--2026-09-30),
[학업·진학 단계](roadmap-academic-analytics.md#phased-and-source-gated--owner-clarification-2026-09-30),
[분석 context](longitudinal-learning-admissions-data-strategy.md#deep-analytics-and-student-context--owner-clarification-2026-09-30),
[Quality 경계](essay-lab-worker-provider-l2.md#quality-console-boundary--owner-clarification-2026-09-30)가 상세 의미를 소유한다.

Recorded: 2026-09-20. **OWNER PRODUCT DIRECTION / DOCUMENTATION ONLY.**
This is the canonical long-term product family, shared-engine and B2B boundary.

> **Personal identity vs organization membership / B2B entitlement boundary**
> (school selection ≠ B2B eligibility; a school never auto-reads student essays)
> is designed in
> [School History & Coupon/Voucher design — Part 3](school-history-and-coupon-design-v1.md#part-3--b2b-organization-boundary-p1).
It does not authorize implementation, deployment, data collection or payment.
Implementation evidence stays in [current status](current-status.md); platform
allocation stays in [platform boundaries](product-platform-boundaries.md).

## Product family

| Product | Audience and role | Long-term capabilities (not a shipped-feature list) |
|---|---|---|
| LegendStudy+ App | Student daily learning execution; Quick / Action / Habit / Notification | Materials search, saved/recent materials, Study Timer, exam/OMR, score records, quick results, notifications, simple learning actions/strategy, activity capture |
| LegendStudy LAB Web | Students and individuals; Deep Analysis / Creation / Intelligence | Academic Analytics, Essay/논술 LAB, AI feedback, admissions and learning analysis, Target University / Gap Analysis, activity Portfolio, other high-value AI modules |
| LegendStudy for Teachers | Teacher work support | Student activities/Portfolio, counseling preparation, creative-experience and subject-specific student-record drafting, evidence search, teacher-configured drafts |
| LegendStudy for Schools | Schools/institutions; B2B management and analysis | Validated batch imports, individual/class/grade analysis, counseling, dashboards and controlled export |

**LegendStudy LAB = LegendStudy's Web Intelligence / Deep Work Platform.**
Essay is one Service Module, not LAB's entire identity. The existing
[Essay roadmap](roadmap-essay-lab.md) owns essay-specific research, rights,
provenance and evaluation gates; it does not define the whole platform.
Materials remains an independent free core product, with Guest access where
appropriate. Existing legendstudy.com remains the public content source.
LegendStudy remains separate from Muselry in all systems and identities.

## Single source of truth and shared engine

Canonical account identity is **auth.users.id** in the dedicated LegendStudy
Supabase project. App and LAB must use the same canonical identity and data,
not independent product-specific user databases or authoritative copies.
Shared long-term domains: profile, academic record, study sessions, mock exam
attempts, scores, answers, essay submissions/evaluations, activity portfolio,
target university and entitlements. This list does not claim these all exist.
Platform-specific views or derived analytics are not independent source records;
future caches/derived results must retain provenance and invalidation rules.

Same identity does not mean shared browser cookies, automatic SSO or unrestricted
access. [Auth](auth-recovery.md) records current code/config/E2E limits; LAB's
Web Auth E2E is now Owner-reported PASS (2026-09-21); App↔LAB identity equality
still needs verification. No session/token handoff is authorized.

Student Analytics: 1 user → Academic Analytics Engine.
School Analytics: N students → **same engine and canonical academic model** →
Batch Processing → Cohort Analytics. Do not build separate B2C/B2B scoring logic.
Batch orchestration and cohort aggregation add scope, not new score semantics.
Import validation must preserve source/provenance, missingness, exam context and
score comparability; do not sum essay evaluations and exam scores onto one scale.
Study-time correlation does not establish causation or admission probability.
Detailed academic dependencies remain in [Analytics roadmap](roadmap-academic-analytics.md).

## Teacher roadmap — PLANNED / NOT IMPLEMENTED

Students may eventually record inquiry, presentations, reading, projects, career,
club, performance and other school/learning activities in App/Web Portfolio.
Activity sources and teacher-confirmed evidence remain distinguishable.
A school/teacher contract and appropriate scoped permissions are required before
teacher use. School profile selection or a school email alone grants no access.

Teacher workflow:
student → subject/area → retrieve actual activity evidence → teacher settings →
length/viewpoint/emphasis → AI draft → evidence review → teacher edits → final use.

**AI must not invent student activities.** Missing evidence produces an explicit
gap/request for evidence, not fabricated achievement. Retrieval must be scoped to
permitted actual student activities/teacher-confirmed data. Preserve traceability
from a draft to its evidence. AI output is never automatically official student
record text and is never entered without teacher review. Final judgment and
record responsibility remain with the teacher. Counseling, creative-experience
records and subject-specific comments are candidates, not deployed services.

## School roadmap — PLANNED / NOT IMPLEMENTED

Example: a school provides Excel/CSV grades for approximately 300 students in a
grade → validate → standardize → batch analysis → individual analysis → class
analysis → grade-wide cohort analysis → counseling → dashboard → result export.
300 is a planning example, not a tested capacity or SLA.

Candidate outputs: per-exam/per-subject distributions, grade-band counts,
improving/declining students, groups needing support, class comparisons,
longitudinal student trends, counseling filters, target-university gaps,
individual counseling reports and Excel/PDF exports. Labels need teacher context;
these are not admissions guarantees or automated consequential decisions.

Before a pilot, separately approve import identity matching (no blind account
creation/email-based merging), correction/duplicate handling, validation feedback,
analysis comparability, tenant access and export/deletion acceptance. No imports,
scheduler, batch code or dataset were created by this documentation.

## Organization and access model — FUTURE DESIGN BOUNDARY

Conceptual scope: Organization → School → Academic Year → Grade → Class, with
Teacher and Student memberships/relationships. This is not a decided SQL tree;
multiple roles/classes and year transitions need explicit future design.

Required: multi-tenant isolation, RBAC (teacher, school administrator, student),
least-privilege scoped access, audit logs, export permission, retention/deletion,
and institutional consent/processing basis. Authentication identifies a person;
organization membership and authorization decide which student data is accessible.
Do not bolt `school_admin` booleans onto B2C profiles as a B2B permission system.
Role assignment/revocation, cross-school transitions and tenant boundaries require
reviewed contracts and tests before implementation. Personal and institutional
retention responsibilities must be resolved without silently granting a school
ownership of all a student's personal history.

## Security and privacy — REQUIREMENTS / TARGETS, NOT VERIFIED CLAIMS

- Encryption in transit and at rest; key/access management verification.
- Tenant isolation, least privilege, RBAC and scoped evidence retrieval.
- Audit logging without unnecessary sensitive payloads; controlled log access.
- Retention and deletion policies, including backups and derived AI artifacts.
- Backup security, export authorization/control and incident response.
- AI processing boundary: permitted fields, processors, retention/training use,
  region/access and output handling must be agreed and verified before use.
- Minimize sensitive student data; establish institutional processing basis and
  necessary consent before a pilot, with responsible review.

These are product requirements, not a legal compliance certification or an audit
of current infrastructure. Do not publish absolute claims such as “all data is
securely encrypted” without implementation-specific evidence. Public security
copy must state only implemented and verified facts.

## Current delivery priority — 2026-09-29

[2026–2027 canonical roadmap](roadmap-monetization-and-in-app-learning.md#20262027-roadmap-and-monetization--owner-decision-2026-09-29)가 최신 제품 순서를 소유한다.
Essay 출시·안정화 → 모의고사/수능 BETA → 2027 내신/Admissions 고도화.
FREE CORE + Subscription Analytics + Essay Credits는 장기 기본 가설이며
Essay 가격 외 구독 구성은 미확정. 기존 공유 identity/engine·플랫폼·권한 경계는 유지한다.

## Delivery priority and remaining decisions

Historical 2026-09-27 ordering; the current delivery priority above supersedes it.

Owner decision2026-09-27 supersedes the earlier analytics-first ordering:
Materials final Owner QA → **P0 Essay LAB** → P1 internal-grade analysis →
P2 mock-score analysis → P3 admissions strategy/prediction. Essay Phase0 starts
with the canonical model after separate Owner instruction, not immediate coding.
See [closeout and handoff](materials-closeout-essay-lab-handoff.md).
Existing Auth/deletion/privacy/release gates remain open. No payment/B2B or
admissions DB implementation is authorized by this handoff.

Owner decisions later: first modules and release acceptance; LAB account linking
and authenticated IA; first Teacher/School pilot and responsible data controller/
processor roles; permissions/retention/consent and export policy; evidence and AI
quality gates; budget, packaging and capacity; optional domains. No pricing,
launch date, institutional contract or domain purchase is approved here.

## Academic Analytics three-layer allocation — 2026-09-24

Owner-approved product boundary, not approval to implement all candidates:

| Layer | Role | Scope / candidates |
|---|---|---|
| MY Snapshot | 상태를 본다 — quick current state | Recent recorded score, short deterministic comment, missing input guidance, Mobile LAB detail CTA. No complex simulations, large graphs or acceptance probability |
| Mobile LAB | 무엇을 해야 할지 판단한다 — Actionable Analysis / Strategy | Internal grades, mock scores/trends/strengths, target university/major, official admissions discovery, 수능최저/교과 formula checkers, special-admission official requirements, selection finder, mobile simulation, essay preparation |
| Web LAB | 깊게 분석하고 작업한다 — Deep Analysis / Workbench | Multi-year scores/complex graphs, university/department and scenario comparisons, converted scores, detailed admissions with provenance, reports, long-form essay writing/AI evaluation/history |

This refines earlier “App quick / LAB Web deep” allocation: Mobile LAB is an
analysis/action layer, not merely a Web link hub. Existing native mock detail and
Essay external entry remain; unsupported candidates stay hidden/unavailable.
Same canonical account/data, independent sessions, no token handoff or WebView.
Admissions claims remain [research-gated](research-registry.md); the future4–5band
Owner concept is retained, not approved for this implementation.

## Mock provenance boundary — Owner follow-up 3

[Official vs Free practice](day-8-d2-answer-scoring.md#owner-follow-up-3--dual-practice-modes)
refines execution only. Published-key official results remain eligible for existing
MY snapshot/Mobile LAB history. Local user-entered practice scores are separate
personal records, not confirmed academic data or automatic admissions input.
Three-layer allocation above and future research gates remain unchanged. Daily
Sync implementation, analytics/essay/notification expansion are not part of this task.

## Longitudinal strategy reference — 2026-09-24

[Longitudinal Learning and Admissions Data Strategy](longitudinal-learning-admissions-data-strategy.md)
is HIGH / CANONICAL PRODUCT STRATEGY over future Product/Database/Study/Score/
Mock/LAB/Admissions/Essay/Marketing/B2B design. It connects learning, performance,
planning, applications and outcomes while preserving this product family, shared
identity, three-layer allocation and access boundaries. Follow its event/time/
context/provenance review before new schemas; no engine, data collection or B2B
implementation is authorized. Owner-approved direction, PLANNED architecture.
The [2026-09-29 history clarification](longitudinal-learning-admissions-data-strategy.md#learning-decision-and-outcome-history--owner-clarification-2026-09-29)
separates Learning / Decision / Outcome, target from actual application, and timestamped result
history from current status. B2C/B2B share that model and identity; organization membership adds
scoped access, never replaces personal history. Consult the seven preservation questions first.


## Analytics platform direction — 2026-09-25

`analytics.legendstudy.com` is a **HIGH / CANONICAL PLATFORM STRATEGY — PLANNED**
direction for internal operational dashboards, learning/score analytics,
application/outcome analysis, cohort building, data quality, metric/cohort
registries, privacy/RBAC/audit and internal research. It supports future B2C
personalization, LAB, consulting, research/reporting and aggregate B2B analytics.
Aggregate/cohort analysis is the default; browsing individual students' raw data
is not the default UX. This direction does not create a domain, schema, pipeline,
admin access, collection, or implementation authorization.

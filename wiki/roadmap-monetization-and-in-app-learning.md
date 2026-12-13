# Monetization & In-App Learning Strategy

## 2026-12-12 사용자 확보 우선과 통합 프리미엄

**최신 Owner 결정 / 현재 제품·사업 전략.** 신규 회원·활성 사용자·재방문·학습 및 성적 기록·학교별 콘텐츠 자산·서비스 신뢰도를 단기 매출 확대보다 우선한다. 기존 논술 LAB 유료 첨삭과 광고 수익모델은 유지한다. 이 절은 아래 과거 일정·tier·무료 체험 예시와 충돌할 때 우선하며, 과거 결정과 실행 근거는 삭제하지 않는다.

### 무료 출시와 유료 출시의 경계

| 대상 | 최신 출시 원칙 |
| --- | --- |
| 무료 오답노트 | APP91 1.0.9(91) 정식 출시 완료(12/12 Owner확인). 잔여 검증은 별도 운영. 신규 개발 최우선은 내신 LAB이며 수능 문항 구축은 독립 진행 |
| 내신 무료 기능 | 내신 성적 관리·기본 성적 분석·학교별 기출문제를 완성된 기능부터 단계적으로 출시할 수 있도록 설계한다. 서비스 전체 완성은 선행 조건이 아니다 |
| 통합 프리미엄 | 수능 LAB/내신 LAB 개별 유료 출시 금지. 통합 상품으로 정한 전체 프리미엄 서비스 완성 후 함께 출시한다. 현재 단독 출시 HOLD |
| 기존 무료 기능 | 임의 유료화 금지. 기존 무료 기출자료·기본 학습/채점/기록·승인된 무료 오답 관리 접근을 보존한다 |
| 기존 수익모델 | 논술 첨삭권 별도 원장 및 현재 광고 모델 유지. 이번 결정은 기존 논술 유료 서비스를 중단하거나 구독으로 전환하는 지시가 아니다 |

통합 프리미엄 **후보**는 ①오답 문항·해설 통합 학습 ②오답 다시 풀기 ③취약 유형 정밀 분석 ④학교 기출 응용 문제 ⑤개인 맞춤형 문제 ⑥교과서·수업 자료 기반 학습 ⑦대학별 심층 입시 분석 ⑧합격 가능성 예측 ⑨AI 개인 맞춤 학습 전략이다. 최종 무료/유료 경계·상품에 포함할 범위·완성 기준은 통합 상품 설계에서 확정한다. 후보 나열은 모든 기능 구현/공개 완료나 예측 정확성 인증이 아니다. 기존 출처·이용권한·예측 근거 검증 경계는 유지한다.

학교 기출은 무료, 기출 응용 문제는 **과목별 1회 무료 체험**, 유효한 시험지 기여에 대한 포인트 보상 및 포인트를 통한 프리미엄 이용 원칙을 유지한다. 체험 문항 수·유효 기여 세부 판정·포인트 지급/차감/환산 수치·구독 가격/기간은 임의 확정하지 않는다. 아래 과거 약3회 체험/tier표 및 자동채점·성적기록 유료 후보는 이번 무료 정책을 뒤집는 근거가 아니다.

### 공통 권한 구조와 실행 상태

수능 LAB·내신 LAB이 **하나의 서버 entitlement 계약**을 공유하고 APP/WEB/Android/iOS는 동일 identity·권한을 사용하도록 설계한다. 구독 상품·feature scope·기간·체험·기여 포인트·사용량/quota·결제 검증·환불·만료·구매 복원을 공통 구조로 다룬다. 플랫폼별 결제 수신/검증 adapter가 달라도 서버 권한 원장은 복제하지 않는다. 논술 첨삭권은 별도 상품/원장으로 보존한다. UI 노출 flag는 서버 이용 권한 검증을 대신하지 않는다.

실제 상품 등록과 신규 구독 결제 활성화는 **통합 프리미엄 출시 단계까지 HOLD**. 무료 기능·이력은 구독 만료로 삭제하지 않는다. 기존 오답 Track C와 내신 entitlement/포인트 설계를 재사용하고 개발 결과를 보존한다. 신규 DB·상품·결제·포인트 발행을 이번 전략 기록만으로 실행하지 않는다.

### 제품별 다음 방향과 지표

- [오답노트](task03-mixed-scoring-20261111.md#2026-12-12-사용자-확보-전략-적용): 무료 출시 우선, 원본·문항·해설 콘텐츠는 지속 구축, 프리미엄 설계/개발 보존·단독 출시 HOLD. APP91 양OS BUILT는 실제 Store 공개와 구분한다.
- [내신 LAB](internal-lab-phase0-20261212.md#2026-12-12-사용자-확보-전략-적용): 2028학년도 대입·5등급제 중심으로 상세 구조를 우선하고 Codex/Claude 독립 조사·설계·교차검증의 기존 근거를 재사용한다. 실제 데이터 대량 구축은 후속. 무료 기능은 단계 출시, AI 응용/맞춤 학습은 통합 프리미엄과 연계한다. 셀티 조사·복구 HOLD 유지. 승인된 현재 작업을 계속하며, 내신 상세 명세 검토와 후속 구현의 기존 승인 순서는 유지한다.
- [성장 KPI 정의 v1](admin-integrated-analytics-task10.md#2026-12-12-사용자-확보-kpi-정의): 기존 Analytics/운영 원장을 우선 재사용하고 신규 분석 시스템을 만들지 않는다. 서비스 개선에 필요한 최소 행동만 다룬다. 지표 정의 완료와 실제 수집·측정 완료는 별개다.
- [장기 데이터 보존](longitudinal-learning-admissions-data-strategy.md#2026-12-12-사용자-확보와-최소-데이터): 사용자에게 유용한 학습 기록 축적을 목표로 하며 불필요한 클릭/원문/개인정보 수집 확대나 삭제권 제한을 뜻하지 않는다.

APP90·기존 운영 서비스·APP91 출시 후보를 보존한다. 불필요한 반복 조사/재설계/재빌드 없이 진행 중인 개발을 계속한다. 이번 변경은 공식 문서 반영이며 신규 제품 배포·구독 결제 활성화가 아니다.

## Post-audit commercial boundary — 2026-09-30

Owner 재확인: **ESSAY CREDIT ≠ AD REMOVAL ≠ PREMIUM INTELLIGENCE MEMBERSHIP**.

| Product | Meaning / canonical boundary |
|---|---|
| Essay Credit / 첨삭권 | 사용량·회차 기반. 무료·개인 구매·Coupon·Voucher·Institution 제공은 기존 credit_accounts/grants/transactions 및 essay_billing_decisions를 재사용한다. 새 wallet/balance 금지 |
| Ad Removal | **ONE-TIME PURCHASE**. Credit이나 Premium 구독과 별도. profiles boolean/entitlement table 등 저장 방식은 아직 확정하지 않음 |
| Premium Intelligence | 심층 성적·입결·대학/학과 비교·공식 환산·고교 보정·교과/학과 가중·진학 분석·합격예측의 기간형 서비스 후보. Subscription / Semester Membership / Annual Membership은 검토 가능하며 가격/기간/schema는 미확정 |

**USAGE CREDIT ≠ TIME-BASED SERVICE ENTITLEMENT.** 기관 사용권의 scope/기간/자격과 실제 Essay credit 지급을 분리한다. 기존 paid→included 반복 정책과 lifetime rewrite cap 없음은 유지한다. 이번 작업은 Coupon/IAP/Subscription/Entitlement 구현을 승인하지 않는다. 개발 순서는 [Academic/Admission phased roadmap](roadmap-academic-analytics.md#phased-and-source-gated--owner-clarification-2026-09-30)을 따른다. 아래 과거 상품 예시는 이 의미 경계를 바꾸지 않는다.

> **Essay Credit Coupon/Voucher = Launch P0** (distribution channel into the
> existing G1 ledger; no separate coupon balance): design in
> [School History & Coupon/Voucher design](school-history-and-coupon-design-v1.md#part-2--essay-credit-couponvoucher-launch-p0).
> B2B organization/membership/batch = P1.

## 2026–2027 roadmap and monetization — Owner decision 2026-09-29

당시 일정·사업 가설 이력. 현재 출시 순서·유료 출시 시점은 [12/12 Owner 결정](#2026-12-12-사용자-확보-우선과-통합-프리미엄)을 따른다.

**CANONICAL ROADMAP / STRATEGY ONLY.** 아래 일정은 Owner가 확정한 제품 목표와
개발 우선순위다. 개발·Store 심사·데이터 준비 상황에 따라 조정 가능하며 출시 완료
주장이 아니다. 이 절은 과거 내신→모의고사 순서, 10월 Beta 목표, 미확정 Essay 가격 및
구독 tier 예시보다 우선한다. 과거 기록은 아래에 보존한다.

### Delivery calendar

| 목표 시기 | 제품 목표 / 완료 의미 |
|---|---|
| ~2026년 10월 중순 | LegendStudy+ App + Essay LAB을 App Store / Google Play 등록·심사·배포 단계까지 포함한 출시 가능 상태로 완성. 단순 개발 완료가 아님 |
| 10월 중순~10월 말 | 실제 운영 결과 기반 Essay LAB v1 안정화·1차 고도화; 2026-10-31 전후 목표 |
| 10월 말~11월 초 | Essay 1차 안정화 후 모의고사/수능 LAB을 다음 최우선으로 개발 |
| 2026년 11월 | 모의고사/수능 분석 BETA |
| 2026년 11~12월 | 수능 분석 → 대학/학과 비교 → 정시 지원 분석 고도화 |
| 2026년 12월~2027년 | 실제 Application / Outcome data 연결·확대, 별도 개인정보/수집 승인 필요 |
| 2027년 | 내신 LAB + 모의고사/수능 LAB + Admissions Analytics 고도화 및 Subscription 정식화 검토 |

출시 핵심은 **문제 선택 → 답안 작성 → 제출 → 첨삭 → 결과 확인 → 재작성 →
재첨삭 → 변화 확인 → 필요 시 Credit 구매**가 실제 서비스에서 끊기지 않는 것이다.
기능 개수가 출시 기준이 아니다. App/LAB의 기존 native/deep-work 역할과 동일 학생
identity를 유지하며 별도 독립 성적 시스템을 만들지 않는다. Academic/Mock 설계와
기존 구현을 먼저 재사용하되 현재 기본 채점/기록과 미래 분석 완성을 구분한다.

### Essay launch critical path

1. G1 Credit Core — Production 완료, [배포 근거](essay-lab-server-transactions.md#g1-credit-commercial-core--2026-09-29).
2. Essay LAB Live Integration — [owner status RPC](essay-lab-server-transactions.md#owner-status-projection) blocker 해소; L1 재개는 별도 Owner 확인 후.
3. AI Worker / Provider / Scaffolding 연결 — 별도 구현·운영 승인.
4. 실제 작성→첨삭→재작성→재첨삭 E2E.
5. IAP / Paywall.
6. Store Sandbox / 실제 기기 E2E.
7. App Store / Google Play 등록·심사·배포.

광고, 고급 attribution, Deferred Deep Link, 부가 Growth 기능은 이 경로를 지연시키지
않는다. 이 일정은 현재 privacy/삭제/retention/AI provider/rights/Store gate를 자동
통과시키지 않는다. Store 상품·Console 작업도 이번 문서로 실행하지 않는다.

출시 후 10월 말까지 AI 첨삭 품질, Scaffolding 우선순위, 과잉 첨삭 방지, 문장 다듬기,
오류·timeout·reconciliation, Credit 정책/결제 안정성, 재작성 loop, 모바일 UX,
AI 운영비용과 실제 사용자 이탈 지점을 운영 근거로 개선한다.

### Product and commercial structure

장기 기본 가설은 **FREE CORE + SUBSCRIPTION ANALYTICS / ADMISSIONS + ESSAY CREDITS**다.
아래 후보는 현재 구현 목록이나 확정 entitlement표가 아니다.

| 축 | 역할 / 후보 |
|---|---|
| FREE CORE | 학생 기본 생활·기록 공간: 입시자료, Study Timer, D-Day, 급식, 기본 학습/성적 기록, 지원 대학 관리, 기본 분석 |
| SUBSCRIPTION ANALYTICS / ADMISSIONS | 내신·모의고사·수능 LAB, 장기 성적 변화, 상세 비교, 대학/학과 분석, 입시 전략, 장기 리포트, 충분히 검증된 이후 Prediction |
| ESSAY LAB CREDITS | 직접 AI 비용이 발생하는 논술 첨삭·재첨삭·Scaffolding·문장 첨삭·대학별 논술 분석의 사용량 기반 서비스 |

Subscription은 지속적인 Analytics/Admissions 이용권, Essay Credit은 AI-intensive
Essay workload 이용권으로 **별도 commercial product**다. 구독이 Essay 무제한을 뜻하지
않으며 월 일부 Credit 제공은 향후 별도 검토한다. 구독 여부나 무료 Credit 여부로
Essay 평가 품질·Learning Loop 기능을 낮추지 않는다.

### Confirmed 2026 Essay prices

| 상품 | 승인 가격 | 역할 |
|---|---|---|
| 1 Credit | 4,900원 | 단건 / 가격 anchor |
| 3 Credits | 11,900원 | 첫 유료 진입 |
| 5 Credits | 17,900원 | 기본 추천 — 표시는 ‘추천’ |
| 10 Credits | 29,900원 | 반복 학습 |
| 20 Credits | 2026 출시 제외 | 실제 사용 데이터 후 2027 검토 |

별도 출시 할인 없음. **신규 가입 +3 Essay Credits**가 Launch Benefit이다.
실제 Store price point·세금·지역 가격 제약이 승인 금액과 다르면 임의 변경하지 않고
Owner에게 보고한다. 구매 데이터 없이 ‘가장 많이 선택’은 쓰지 않는다. AI 호출당
저가 환산을 기본 포지셔닝으로 사용하지 않는다.

[G1 canonical policy](essay-lab-product-v1.md#credits--g1-commercial-policy-2026-09-29)가
실행 계약을 소유한다. 동일 Learning Cycle에서 **paid → included → paid → included**
반복; 최초 첨삭과 그 다음 제출 재작성의 첫 재첨삭이 한 Credit 학습 단위다.
versioned server decision/parent paid decision/ledger가 authoritative하며 attempt_no
홀짝으로 계산하지 않는다. 다른 문제/새 cycle은 새 유료 단위이고 기존 v1/in-flight
history는 유지한다. 신규 +3은 동일 auth identity에 한 번, 기존 계정 소급 지급 아님.
학생 안내는 ‘첨삭권 1회로 같은 답안을 두 번 첨삭받을 수 있어요’처럼 단순하게 하되
현재 행동의 차감 여부는 서버 판단으로 표시한다.

### 2026 Mock / CSAT BETA and 2027 subscription

11월 수능 전후 수요 가능성을 고려하되 **2026 모의고사/수능·입시 분석은 BETA**로
운영하는 방향이다. 사용자 longitudinal/지원·합불 표본, 대학·학과 정보, 공식 입결
수집·정규화, 외부 입시기관 배치자료 사용 검토와 예측 검증에 시간이 필요하다.
BETA는 근거 없는 결과를 제공할 면책이 아니다.

발전 순서는 **FACT → STATISTICS → COMPARISON → EXPLANATION → 충분한 검증 이후
PREDICTION**. 초기에는 성적 한눈에 보기, 과목별 기록, 이전 시험 대비 변화,
백분위/표준점수, 강점·취약 과목, 최근 추세, 목표 대학 및 전년도 공식 입결과의 비교,
검증된 참고 정보에 집중한다. 근거 없이 ‘합격확률 73%’ 같은 정밀 예측을 제공하지 않는다.

2026 BETA는 무료 또는 제한적 무료를 우선 검토한다. 단기 매출보다 성적 데이터의
품질, 사용 패턴, 분석 정확도, longitudinal 축적, 지원/Outcome 연결 및 사용자 가치
검증이 목적이다. 무료 범위/가격은 **미확정**, 영구 무료나 저가 상품 약속이 아니다.
2027 정식 Subscription 전환을 검토한다. 월간/6개월/연간/학년도/고3 수능·정시 시즌
이용권은 retention·시즌별 사용 패턴에 따른 후보이며 가격·기간·상품 구성·Essay
Credit 포함 혜택 모두 Owner 최종 결정 전이다.

### Longitudinal value and evidence boundary

[상위 데이터 전략](longitudinal-learning-admissions-data-strategy.md)의
**Learning History → Decision History → Outcome History**를 따른다.
고1 내신+Study → 고2 내신+모의고사+목표 대학 → 고3 상반기 내신+모의고사+수시+논술
→ 고3 하반기 9월 모평+논술+수능+정시 → 실제 지원+최초 결과+충원+최종 결과까지
학생에게 지속적 분석 가치를 돌려주는 것이 목표다. 구독의 가치는 데이터 수집 자체가
아니라 축적한 사실로 더 유용한 분석·관리를 제공하는 데 있다. History 없이 AI가
성장/입시 서사를 만들지 않는다.

학생 내신·모의고사·수능·학습 이력·목표 대학·실제 지원·응시·최초 결과·예비/충원·
추가합격·최종 결과와 대학 공식 입결·검토된 외부 자료를 단계적으로 연결한다.
자기보고/검증된 사용자 사실, 공식 자료, 외부 자료의 provenance를 구분한다.
외부 배치표나 전년도 입결은 LegendStudy 자체 Outcome Dataset이 아니다.
telemetry와 학습·선택·결과 사실, 금융 ledger를 혼합하지 않으며 개인정보/retention
경계를 보존한다. 이번 전략 기록은 새 수집·분석·DB·AI 실행 승인이 아니다.

## Historical strategy — precedence

아래 2026-09-19~24 tier/가격/구현 상태는 당시 기록이다. 최신 일정·상품 방향은 위 절,
현재 구현/배포는 [Current Status](current-status.md)와 G1 계약이 우선한다.

## Platform clarification — 2026-09-20

[Product architecture](product-architecture.md) and [platform boundaries](product-platform-boundaries.md)
now govern product family and delivery order. LAB is the multi-service deep-work
Web platform, not only Essay. Below, legendstudy.com means the public archive;
LAB is a separate Web surface for deep analysis/creation/management. App retains
quick actions, habit and notifications. Tier/credit examples remain undecided
planning and do not authorize payments or Teacher/School implementation.


Recorded 2026-09-19 from a Product Owner decision. **Documentation only.**
Nothing here is implemented, no price or product is final, and nothing here
promotes an excluded feature into v1.0 — `product-scope.md` governs that.

## 1. How features are evaluated from now on

Every new feature is assessed on four axes, and its role on each is stated at
design time:

| axis | question |
|---|---|
| **User value** | Does it solve a real student problem? |
| **App advantage** | Is there a clear reason to do this in the app rather than on legendstudy.com? |
| **Retention** | Is it one-shot, or does it bring the student back? |
| **Monetization** | Is it Free, Paid subscription, or Credit? |

## 2. Web and App are different products, not two skins

| channel | role |
|---|---|
| **Web** (legendstudy.com) | search acquisition, public archive, 입시정보, free public content, existing AdSense revenue |
| **App** | 자료 탐색, in-app viewing, solving, timer, answer entry, auto scoring, grade/result, Academic Record, Academic Analytics, Achievement, LS LAB, Target University, admissions analysis |

Canonical product loop: **FIND → VIEW → SOLVE → SCORE → RECORD → ANALYZE →
IMPROVE.** The app is never developed into a WebView wrapper or a blog-link
shell; that is already a durable decision (`decisions.md`, 2026-09-12 — Native
app, not WebView).

## 3. In-app PDF viewer direction

Today some resources open outbound to the original LegendStudy post. The
direction is that **core study material is read inside the app**, because it
reduces drop-off, connects browsing to studying, feeds Mock Exam directly, keeps
bookmarks and recent views coherent, makes the ad-free purchase feel consistent,
and creates app value the Web cannot match.

`product-scope.md` already lists PDF viewing inside the v1.0 core content
experience, and `ui-ux-v1.md` records the native viewer as a later
implementation. This entry does not change that; it explains why it matters
commercially as well as for UX.

**Not everything moves at once.** Historical PDFs are not bulk-migrated into our
own Storage.

### Open prerequisite — rights, not engineering

Two existing decisions gate any mirrored copy and must not be contradicted:

- `decisions.md` (2026-09-12 — Resource locations and ingestion identity): no
  bulk mirroring or Supabase Storage setup in v0.1; a future mirror must
  preserve original provenance.
- `day-9-ingestion.md` and `day-9-pilot-c-package.md`: a Storage mirror is
  redistribution of third-party exam material and **needs an explicit rights
  decision, which the Owner deferred**. Runtime re-resolution of expiring source
  URLs is forbidden by `AGENTS.md` §8.

So "in-app viewer" here means the product direction. Whether a given resource is
served from a mirrored copy, from a durable official URL, or only through the
source post is decided per resource **after** that rights decision.

## 4. Viewer pilot — recent three years, grade 3 core exams

First pilot candidate: roughly three years × three exam types — 6월 평가원
모의평가, 9월 평가원 모의평가, 대학수학능력시험. The Owner's recent view
statistics show demand concentrated on 고3 평가원/수능 material, so this is a
demand-driven pilot, not an arbitrary slice. The exact resource inventory is
re-confirmed against Historical ingestion results before any pilot starts.

## 5. Metadata coverage ≠ viewer coverage

An architecture principle worth stating plainly: the two need not match.

- Metadata may expand to 2020–present.
- Viewer may cover only the recent three years of 고3 core material.
- Anything the viewer does not cover falls back to the original post.

**Storage cost therefore never becomes a reason to slow Historical metadata
expansion.**

## 6. Primary and fallback resource access

`PRIMARY → in-app viewer`, `FALLBACK → original LegendStudy source page`. Even
when a viewer or a mirrored copy fails, the student must still be able to reach
the original material.

## 7. Storage, cost and device cache

Viewer coverage expands from measurement, not optimism. Candidate pilot metrics:
PDF count, total storage size, average file size, monthly opens, downloaded GB,
repeat-open rate, device cache hit ratio, storage cost, egress cost.

Repeated reads of the same PDF should not repeat egress forever, so a
device-private cache is a candidate: first open downloads into a private cache,
repeat opens read locally, and a change of resource hash/version forces a
re-download. Not implemented.

## 8. Free content principle — do not paywall basic access

Public educational material and the basic viewer are **not** the core of the
paywall. A free user must be able to search and read in the app well enough to
see the point of the app. The viewer's job is adoption, app advantage, retention
and conversion funnel — not revenue by itself.

## 9. Sell intelligence, not basic access

Premium value is 풀이 → 채점 → 기록 → 분석 → 개인화된 학습 지원 → 입시 지원
분석. In one line: **data + analysis + AI + continuity**, not content access.

## 10. Mock Exam premium funnel

Earlier candidate journey (Viewer-first ordering superseded by the paper-first
refinement below): free viewer → exam mode → answer entry → auto scoring →
원점수/등급 → 문항·영역 분석 → Academic Record → 성적 변화 → Academic
Analytics. This chain is the primary conversion candidate.

## 11. Free trial

Direction: let free users experience the premium learning/evaluation flow a
limited number of times — currently about **three** — before subscribing.

Undecided and deliberately not fixed here: whether it is exactly three, which
action consumes one, whether the counter is per account, per device or per
signup, and whether it expires. **Status: product direction, not a final
entitlement contract.** LS LAB records a comparable "first ~3 evaluations free"
direction in `roadmap-essay-lab.md`; the two must be reconciled when the
entitlement contract is actually designed.

## 12. Subscription tiers — concept only

역사적 후보표. 현재 무료 채점·성적·오답 기능을 유료화하는 근거가 아니며 [12/12 정책](#2026-12-12-사용자-확보-우선과-통합-프리미엄)이 우선한다.

Candidate tiers **FREE / BASIC / ADVANCED / MAX**. Names may change. This is
product architecture, not a product line-up. It supersedes the earlier
Free/Basic/Pro sketch in `architecture.md` as the working vocabulary; the
Entitlement-layer rule there still stands, including "a free viewing limit must
never delete attempts beyond that limit".

| tier | direction (not final) |
|---|---|
| **FREE** | 자료 검색; PDF viewer; bookmark; 최근 본 자료; Study 기본; Meal 등 생활형 기능; some Achievement; premium analysis trial |
| **BASIC** | 시험 모드; 자동 채점; 원점수·등급; Academic Record; 기본 성적 그래프; a bounded analysis quota |
| **ADVANCED** | Basic + Academic Analytics; per-subject Study × Score; 취약 영역; 학습 Gap; Target University/Department linkage; higher quota; some LS LAB entitlement/credit |
| **MAX** | Advanced + high analysis/AI quota; expanded LS LAB AI essay evaluation; future handwritten math / Vision evaluation; advanced admissions analysis; premium AI features |

Exact entitlements and quotas are undecided at every tier.

## 13. Subscription + credits for AI-heavy features

Features with a real marginal AI cost — LS LAB 장문 논술, AI evaluation,
handwritten math Vision, science/multimodal evaluation — combine a subscription
entitlement with usage credits.

**MAX is not defined as unlimited AI.** Candidate structure: subscription +
included credits + optional additional credits. Quotas and prices are set after
cost measurement, not before. LS LAB already records the server-authoritative
credit contract (`CHECK → RESERVE → EVALUATE → SETTLE`, with safe restore on
failure) in `roadmap-essay-lab.md`; that contract is the reference
implementation shape, still unimplemented.

## 14. LS LAB integration

LS LAB is not fixed as a separate payment island. It stays connectable to the
LegendStudy membership/entitlement architecture, so that 모의고사, 성적 기록,
학습시간, Academic Analytics, 논술 첨삭, Target University and admissions
analysis can read as one learning ecosystem to a student — while LS LAB's real
AI cost remains controllable through credits and quota.

Handwritten math and multimodal evaluation carry comparatively high inference
cost and are candidates for a higher tier or credit-based usage. No plan
assignment or price is fixed here.

## 15. Ad-free one-time purchase stays a separate product

The existing ₩4,900 one-time "커피 한 잔 후원" ad-removal idea is preserved, and
the price is not final. It and the subscription are **different product roles**:

| product | role |
|---|---|
| Ad-free one-time purchase | removes ads; neither a subscription nor a core-feature unlock (`decisions.md`, 2026-09-12) |
| Premium subscription | learning / analytics / AI entitlement |

Including ad removal in BASIC and above is a direction to evaluate, not a
decision.

## 16. Why outbound ads matter here

Choosing a resource in the app and then landing on the Web with AdSense again
hurts perceived app quality, pushes the user out of the learning loop, weakens
the value of the ad-free purchase, and clashes with a premium UX. In-app viewing
of core material is therefore a monetization-architecture issue as much as a UX
one.

## 17. Web monetization is preserved

An in-app viewer does not retire legendstudy.com. Web keeps search acquisition,
public material and AdSense; App carries the learning workflow and AdMob / IAP /
subscription. The two channels have separate roles.

## 18. Community — PLANNED, free and retention-oriented

Community is part of the long-term product map and must not be dropped from it.
It remains **PLANNED / NOT IMPLEMENTED**, and `product-scope.md` still excludes
"Community / free-talk board" and "Meal-photo/community" from v1.0.

- **Role: FREE / RETENTION.** Community is not the centre of the early paywall.
- Initial candidates: **학교 급식 자랑** (connected to the Meal feature — 급식
  사진과 학교생활 참여), and **잡담**. Later candidates: 공부 인증, 모의고사
  후기, 학습 팁.
- **Not a launch blocker.** Features that are valuable to a single user on their
  own — viewer, Mock Exam, Academic Record — come first. Community needs other
  people present to be worth anything, which is exactly why it cannot gate the
  first release.
- **Safety is designed with the posting feature, not after it.** The users are
  students, so reporting, blocking, moderation, spam and banned-word handling,
  prevention of personal-information exposure, image safety and an operator
  workflow are part of the same design task as posting itself.
- Meal → 급식 자랑 is recorded as a future cross-feature UX candidate.

## 19. App value principle

A student should never think "웹에서도 되는데 왜 앱을 설치하지?". The app's core
value is the continuous chain: 자료 발견 → 즉시 열람 → 문제 풀이 → 채점 → 기록
→ 분석 → 성장 추적.

## 20. Do not over-paywall

The basic experience is not deliberately degraded to drive conversion. Search,
PDF reading and core utilities keep real free value. Monetization is built on
more intelligence, deeper analysis, AI evaluation and longitudinal data value.

## 21. Relationship to ingestion work

**Historical expansion** prioritises metadata coverage; viewer Storage migration
is a separate later step, gated on the rights decision in §3. Candidate order:
Historical 2024 reconciliation → independent answer-first Exam Engine validation;
in parallel, rights-gated 고3 viewer pilot → viewer usage/cost measurement →
viewer coverage expansion. This refines the earlier viewer-before-exam sequence.

**Daily content sync** (Blog → App, incremental plus Owner manual sync) connects
as: metadata ingestion → validation → viewer mirror eligibility → optional
Storage mirror → viewer availability. **Automatic Storage mirroring of every new
PDF is not decided.**

## 22. Feature → monetization map (planning framework, not a price table)

| feature | candidate role |
|---|---|
| Meal | FREE / retention |
| Study basic | FREE / retention |
| Materials search | FREE / acquisition |
| PDF viewer | FREE / app advantage |
| Community | FREE / retention |
| Mock Exam basic trial | FREE TRIAL |
| Mock Exam scoring / record | BASIC candidate |
| Academic Record | BASIC candidate |
| Academic Analytics | ADVANCED candidate |
| Achievement | FREE / BASIC retention candidate |
| Target University | ADVANCED candidate |
| Admissions Engine | ADVANCED / MAX candidate |
| LS LAB AI essay | ADVANCED / MAX + credits candidate |
| Handwritten math Vision | MAX / credits candidate |

## 23. Current implementation status

| capability | status |
|---|---|
| Outbound resource open | **existing** |
| In-app PDF viewer | NOT IMPLEMENTED |
| Storage mirror | NOT IMPLEMENTED (and rights-gated) |
| Viewer cache | NOT IMPLEMENTED |
| Viewer ↔ Mock Exam integration | NOT IMPLEMENTED |
| Free analysis trial | NOT IMPLEMENTED |
| Subscription | NOT IMPLEMENTED |
| FREE / BASIC / ADVANCED / MAX | PRODUCT CONCEPT ONLY |
| Credit system | NOT IMPLEMENTED |
| LS LAB subscription integration | NOT IMPLEMENTED |
| Community | NOT IMPLEMENTED (PLANNED) |

This document is a strategy record. None of the above was built by writing it.

## 24. Not in this entry

No Flutter code, PDF viewer, Storage, DB migration, Supabase, RLS, RPC, Edge
Function, payment, IAP, RevenueCat, AdMob, AI, subscription, credit, resource
migration or PDF download. No price and no product line-up is final. Related
roadmaps: [roadmap-academic-analytics.md](roadmap-academic-analytics.md),
[roadmap-essay-lab.md](roadmap-essay-lab.md).

## In-App Exam RED TEAM gate

Detailed implementation prerequisites live in [architecture-in-app-exam.md](architecture-in-app-exam.md).
Basic Academic Record/history are V1-required; Advanced Analytics is V2. Payment
implementation remains separate, while an entitlement-compatible reserve/settle
boundary is required in design now. Rights, metadata/viewer separation and
undecided free quotas/tier pricing above are unchanged. No implementation started.

## Paper-first / answer-first product refinement

The prior RED TEAM gates remain safety requirements, but PDF delivery is not an
Exam Engine dependency. Primary mobile: obtain/print a permitted paper externally,
solve, select exam, enter answers, submit, receive server score/grade, record and
compare. Viewer is for preview/reference/original access/download convenience or
optional Tablet use, not the primary mobile paywall. Viewer failure cannot stop
answers/scoring/history. No mirrors or downloads were implemented here.

FREE candidates: search, basic resource access, original/download access, basic
Viewer and bounded Premium Trial. Paid value candidates: repeated automatic
scoring, grade/long-term records, exam comparisons, subject/area/weakness analysis,
study-strategy generation and advanced Analytics. Prices and tier/quota contracts
remain undecided; no new free-count promise. Basic Record/comparison is V1;
AI/deep strategy is later. Retention asset is USER ACADEMIC HISTORY, not PDF
collection: Exam → Score → Grade → Subject Performance → Historical Trend →
Weakness → Study Strategy. [Architecture](architecture-in-app-exam.md) separates
Viewer CONDITIONAL, mirror/Storage HOLD and independent Engine CONDITIONAL gates.

## Longitudinal business strategy linkage — 2026-09-24

[Canonical data flywheel](longitudinal-learning-admissions-data-strategy.md)
links existing Web acquisition to App records, personal/cohort value, LAB and
future consulting. [Marketing/lifecycle](longitudinal-learning-admissions-data-strategy.md#acquisition-and-marketing-strategy)
and [monetization/incentive boundary](longitudinal-learning-admissions-data-strategy.md#monetization-and-incentive-boundary)
own these new strategic details. Raw student-data sale is not the default business
model; existing meaningful free access and undecided pricing/entitlements remain.
Academic raw data is not automatically available for advertising/model training.
No payment, ads, campaign, reward, telemetry or data sharing starts from this entry.

## 2026-12-12 내신 LAB 이용 정책

[내신 LAB Phase 0](internal-lab-phase0-20261212.md)에서 학교 기출 무료 열람/다운로드, AI 응용 프리미엄·과목별1회 체험, 기여 포인트 사용과 수능/내신 통합 구독을 설계한다. 논술 Credit과 별도이며 가격/지급·차감/전환비율/문항수 미확정, 실제 결제 활성화0.

## 2026-12-12 내신 실제 개발 전환

Owner는 내신 상세 설계를 완료 기준으로 수용하고 격리 SQL/Backend/Native UI 구현을 승인했다. 문서 교차검증 대기는 전체 구현을 차단하지 않는다. [첫 실행 결과](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12). 사용자확보·무료순차·통합프리미엄·실구독결제HOLD와 운영배포 별도 결정은 그대로다.

## Meal community 20261212

**2026-12-12 · PARTIAL — 격리 구현/검수판 제공, 운영 미적용.** §18의 PLANNED는 역사 상태이며 이번 [Owner 구현 승인](decisions.md#2026-12-12--급식-자랑-무료-커뮤니티-격리-구현-승인)이 급식 자랑 범위를 승격했다. 잡담·대댓글·주간 인기·배지는 후속이다. APP91 출시 및 내신 LAB UI 작업은 보존한다.

### Source and reuse

- [작업 소스](https://github.com/LC3808/legendstudy-app/tree/e0fd604b) · branch `codex/meal-community-20261212`, APP91 source `9d668c2d` 기반 독립 worktree. 공식 main 제품코드 병합/운영 DB 변경/Edge 배포/스토어 제출 없음.
- 운영 읽기 확인: dedicated `stlhijzpjfgwwdgunlsd`의 profiles NEIS pair/display_name, admin_users, user_notifications, student_private.school_display_cache 컬럼 확인. meal_posts/user_blocks 기존 테이블 없음. 사용자 행/이메일을 조회하지 않았다.
- 기존 Auth·profile·학교 picker·NEIS proxy·image_picker·Storage SDK·admin_operator/account_private.allowed·14일 탈퇴 worker 재사용. private avatar를 공개하지 않으며 새 공개 profiles SELECT 없음. 알림/배지 인프라를 중복 구축하지 않았다.

### Native screens and API

실제 진입은 Home 급식 카드의 제목·학교 행 아래 `급식 자랑`, 펼친 날짜 버튼의 Wrap(12dp 간격), 메뉴 아래 `급식 사진 자랑하기`다. 학교 이름 버튼은 기존 `/my/school`로 이동한다. `/meals/community` 전국/우리 학교/내 게시글, 최신/인기, 페이지 조회; `/my/meal-posts` MY; 기존 관리자 문의 화면에서 `/my/admin/meals`로 진입한다. 별도 하단 탭 없음. 작성·수정·상세·하단 댓글·댓글 수정/삭제/좋아요·신고 사유·차단 해제 화면 구현. 작은320dp/2배 글자 자동 레이아웃 검증과 개별12개 PNG 렌더를 수행했다. 사진은 합성 검수 식판이며 실제 학생 사진이 아니다.

`lib/features/meal_community/`의 repository는 기존 auth 상태를 감시하며 계정 전환 시 이전 응답을 거부한다. 작성 중 내용/사진과 요청 UUID를 실패 후 보존하고 중복 전송 잠금/재시도를 제공한다. 사진 교체/삭제·최소1장, 서버정책 최대3장, 코멘트200자·댓글300자. 좋아요는 낙관 갱신/실패 복구, 서버 Unique 쌍/원본 행 count. 피드는 지연 생성하며 이미지는 autoDispose와 Flutter 이미지 캐시를 사용한다.

DB 후보는 `supabase/candidates/meal_community_20261212/`의 `precheck.sql`, `apply.sql`, `postcheck.sql`, `cleanup_schedule.sql`, `rollback.sql`이다. 공개7테이블(RLS ON/직접 SELECT·DML 미허용), private policy/terms/restrictions/cleanup/audit와 좁은 `meal_community` RPC. 서버가 auth.uid의 프로필과 검증된 NEIS cache에서 작성자/학교를 결정한다. 게시 시각/수정 시각/학교 스냅샷을 보존하고 현재 프로필 변경을 과거 글에 전파하지 않는다. 학교 cache 미해결 시 media `prepare`가 기존 NEIS proxy로 서버 확인한다. 학교는 자기 설정이며 재학 인증이 아니다.

`meal-media`는 실제 이미지 디코딩·픽셀 재인코딩으로 EXIF/GPS 제거, 비율 유지1600px 상세/640px 피드 PNG, 5MiB/1200만픽셀 상한을 검증한다. 업로드 완료 attestation 전에는 글에 붙일 수 없다. 별도 private meal-photos bucket에는 클라이언트 직접 권한이 없으며 restrictive Storage 정책으로 넓은 permissive 정책이 있어도 직접 접근을 차단하고 image RPC로 공개/소유/차단/탈퇴 상태를 확인한 뒤 bytes를 반환한다. 임의 MIME·경로·타인 사진·동일 UUID 충돌을 거부한다. 삭제/교체/탈퇴는 원본 및 파생 경로를 cleanup queue로 넘기고 Storage API로 제거한다. 탈퇴 worker의 기존 소유자 prefix 정리에 meal-photos를 등록했다.

초기 안전 구현 선택은 **사진/수정글 관리자 확인 후 공개**, 텍스트 개인정보/링크/욕설 필터, 사용자별 작성 속도 제한, 신고자에게 즉시 숨김, 차단자의 글/댓글/사진 조회 배제다. 관리자 대기 사진/신고 목록·공개 승인·숨김·삭제·신고 종결·7일 이용 제한·최소 감사 기록을 제공한다. 검토 화면 이후 수정된 글의 승인은 expected_updated_at으로 차단한다. 이용 기준 동의는 서버에 version/시각을 남긴다. 문의는 기존 feedback을 사용한다.

### Seven preservation questions

1. 게시/수정/검토 시각과 작성 당시 NEIS 코드쌍·학교명·닉네임을 구분한다.
2. 학교 당시 맥락을 스냅샷으로 보존한다. 사진 원본의 개인정보 metadata는 의도적으로 폐기하며 재학 인증을 추정하지 않는다.
3. 프로필 UPDATE는 과거 게시물을 변경하지 않는다. 본문 정정은 updated_at, 삭제는 권리 행사로 처리하며 삭제 본문을 별도 아카이브하지 않는다.
4. 동일 auth.users.id를 재사용하고 전학이 과거 작성 주체를 바꾸지 않는다.
5. 커뮤니티 참여를 Learning/Decision/Outcome의 성적·입시 사실로 편입하지 않는다.
6. 공개 닉네임/학교/사진/본문만, private Storage·권한·차단·신고·탈퇴 연동. B2B 활용/학생원본 신규 수집 없음. 검토/삭제와 무관한 영구 보존 없음.
7. 좋아요·댓글 수는 원본 행에서 서버 계산, 인기도를 학업 능력으로 해석하지 않는다.

### Verification and review build

- PostgreSQL17 loopback 합성 fixture **65 PASS**: 권한/학교 위조/타인 사진/미완료 업로드/중복·동시16좋아요/수정·삭제/필터·정렬·페이지/신고·차단·관리자·검토 stale/탈퇴·cleanup/RLS. 운영 JWT·Storage 서비스 E2E와 구분한다.
- Flutter 화면/동작 **6 PASS**, 기존 급식·탈퇴 **51 PASS**. 코드 변경 파일 Dart analyze 및 media Deno check PASS. 서버 이미지/탈퇴 worker **26 PASS**: 위조/큰파일·dimension 폭탄·비율·metadata 제거 포함.
- 개별 PNG: `build/meal-review/screenshots/01-meal-entry.png`부터 `12-small-large-text.png`까지. 실제 Flutter 렌더를 읽고 글꼴·이미지 로딩을 보완했다. 기능 테스트를 Owner 시각 승인으로 대체하지 않는다.
- `tool/meal_review/`는 실제 로컬 PostgreSQL에 연결하는 격리 Flutter 검수판이다. 실행 중 URL `http://127.0.0.1:8786`, API8765/DB55447, 합성 학생1/학생2/관리자 선택. 브라우저에서 댓글 입력·등록 후 DB row1 확인. 운영 계정/서비스 연결 없음. 재현은 seed.py/server.py/build.sh, 합성 이미지 fixture. 이 로컬 API는 production Auth/Storage 대체물이 아니다.
- Android 디버그 APK BUILT, Flutter Web 검수 renderer BUILT. iOS simulator BUILT. 기존 package version/build를 유지하며 신규 Store 후보를 지정하지 않았다. 양OS UPLOADED/SUBMITTED/APPROVED/RELEASED 아님.

### Deployment and remaining scope

`MEAL_COMMUNITY_ENABLED` 기본 false. **DEPLOYMENT_PENDING / APPROVAL_PENDING**: 운영 apply, private bucket/media Edge/탈퇴 worker 동시 rollout, cleanup token+Vault 및15분 cron 설치/관측, 활성화 빌드와 스토어 제출. 앱 공개 전에 운영 JWT A/B·Storage/미디어 업로드·탈퇴14일 workflow와 관리자 실계정 E2E 확인이 필요하다. iOS/Android 실제 기기 카메라·권한 거절·HEIC·네트워크 단절 및 앱 복귀는 **NOT_TESTED**. 원격 hosted 검수판 없음; 로컬 검수판과 혼동하지 않는다. 초기 bbb5d3d4 시점에는 알림 producer가 없었다. 아래 Meal release preparation에서 기존 앱 알림센터 연동을 추가했으며 OS push 발송은 포함하지 않는다.

Owner 실행 순서: precheck(기존 관계가 예상과 다르면 중지) → apply → media/탈퇴 worker 배포 → 동일 MEAL_CLEANUP_TOKEN과 Vault `meal_media_cleanup_token` 설정 → cleanup_schedule → postcheck/실제 계정·Storage·삭제/운영자 검수 → 앱 flag 활성화/스토어 절차. Secret을 SQL 파일/채팅에 기록하지 않는다. 원복은 먼저 앱 진입 비활성화; 사용 데이터가 있으면 rollback.sql이 거부하므로 보존·복구 계획을 별도 검토한다. 빈 후보만 관계를 제거하고 Storage bucket은 API로 확인/삭제한다.

[Apple UGC1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content), [Google Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937), [Supabase Storage access](https://supabase.com/docs/guides/storage/security/access-control)를2026-12-12 확인했다. 신고/차단/필터·관리자 처리/약관/연락 동선을 구현했으나 운영 대응 체계·개인정보 처리방침/스토어 표기 갱신·실제 심사 통과까지 인증한 것은 아니다. 출시 전 최신 정책 재확인 및 실제 운영 담당자 준비가 필요하다.

### Muselry reuse — 20261212

Owner 추가 결정에 따라 Muselry를 **읽기 전용** 참조했다. `~/development/muselry-app-release`의 clean HEAD `54e20f093756df06fc86d354b6c5c5399b95e510`와 `git ls-remote`의 공식 제품 branch `claude/release-20261012`가 일치한다. main(`0b51f8d`)은 최신 제품 기준이 아니다. AGENTS → index/current → 관련 코드·테스트·Git·보안/UGC Wiki만 조사했다. Wiki의 `7949c70`은1.0.6+52 보안 소스·제출 근거이며 이번에 스토어 출시/운영 DB를 재확인하지 않았다. Muselry 파일/Git/DB/Storage/운영설정 변경0, 사용자행·비밀값 반입0. LegendStudy APP91·내신 LAB과 서비스 독립성 보존.

| 재사용 자산·원본 위치(위 SHA 고정) | LegendStudy 적용·검증 |
| --- | --- |
| [block repository](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/data/repositories/block_repository.dart), [block provider](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/presentation/providers/block_provider.dart), [관리 화면](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/presentation/screens/mypage/blocked_users_screen.dart) · 최초 `befe085` | 본인 목록/해제, 인증 변경 시 재조회, 관련 피드 invalidation·실패 재시도 패턴 이식. school/nickname DTO·Riverpod3·AppTokens/20dp/12dp로 적용; private avatar/profile SELECT 복제 없음. 피드·상세·사진 갱신, 오래된 상세 응답 배제, 해제 연속 요청 억제. |
| [block SQL](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/supabase/migrations/20260904_user_blocks.sql), [report fix](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/supabase/migrations/20260904_review_reports_rls_fix.sql) · migration `4f3b995` | 소유자·자기차단 금지·unique·cascade·역방향 index·자기신고 금지 회귀 계약 재사용. FK는 LegendStudy auth.users, direct table 대신 좁은 RPC. 신고자 서버 확정. |
| [LikeController](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/features/likes/like_controller.dart), [LikeState](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/features/likes/like_state.dart), [원본 테스트](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/test/user_activity_likes_test.dart) · `b98d1e1` | 실제 코드 `like_controller.dart/like_state.dart` 이식. StateNotifier→ChangeNotifier, 현재 Auth에 맞춘 예외/세션 key, 기존 Like 버튼과 RPC의 실제 count 연결. 빠른 탭·실패 복구·성공 후 조회 실패·dispose 지연 응답·비로그인/비활성·음수 방지 **원본6테스트 실제 이식·PASS**. |
| [review repository](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/data/repositories/review_repository.dart), [comment repository](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/data/repositories/comment_repository.dart), [likes SQL](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/supabase/migrations/20260907_user_activity_likes.sql) | 공개/차단 필터를 정렬·페이지 앞에 적용하는 시나리오와 unique/서버집계/소유자 쓰기 패턴 재사용. 학교 사진 피드·댓글 좋아요·사진 검토는 기존 LegendStudy 구현 유지, museum/visit 모델은 반입하지 않음. |
| [image upload](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/features/review/services/review_image_upload_service.dart), [review providers deletion](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/presentation/providers/review_provider.dart) | 원비율·EXIF 제거·immutable UUID path·삭제 전 경로 확보/실패 관측 계약 교차확인. 이미 구현된 LegendStudy 서버 재인코딩·private bucket·두 variant cleanup queue 유지. Muselry media bucket/public URL/키 복제 없음. |
| [개인정보 수정/시험](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/test/profile_security_compatibility_test.dart), [보안 결과](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/wiki/reports/2026-12-03-supabase-security-phase1.md), [UGC 심사 기록](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/wiki/release/store-submission.md) | profiles email/wildcard 미노출 결함을 block DTO(id/nickname)·직접 SELECT 거부 시험으로 재현. Store의 실제 차단/해제/신고 검수 경험 재사용하되 LegendStudy Store PASS로 전이하지 않음. Muselry 탈퇴 Storage 미삭제 후속이 기록되어 있어 해당 결함을 복제하지 않고 기존 queue/worker 유지. |

**원본의 검증 한계와 신규 보완:** Muselry `BlockRepository`는 명시적으로 단방향 화면 숨김이며 리뷰 query에 클라이언트 block ID를 전달한다. likes INSERT에는 단방향 DB 조건이 있으나 전 영역의 양방향 강제·동시 차단 검증은 확인되지 않았다. 차단 전용 SQL/RLS/Integration 자동시험과 댓글 좋아요·완성된 관리자 UGC 처리 UI도 확인된 자산으로 확정하지 않는다. 원본의 PASS를 옮겨 적지 않았다.

LegendStudy는 `meal_private.blocked(a,b)`의 **양방향 서버 판정**을 feed/detail/comments/댓글수/image 및 댓글·게시글 좋아요 쓰기에 적용한다. block/unblock은 exclusive transaction advisory lock, 나머지 쓰기는 shared lock을 먼저 획득해 진행 중인 차단 뒤 stale 쓰기가 통과하지 않도록 한다(블록 변경은 전역 직렬화, 일반 쓰기는 병행 가능; 대규모 부하 성능은 미측정). 한쪽 해제로 반대쪽 차단을 지울 수 없다. 신고·모더레이션·계정 정리는 기존 구현과 결합한다. 작성자가 관리자를 차단해 검토를 회피하지 못하도록 **명시적 moderation 읽기만 admin_operator 검증 후 허용**, 일반 읽기/사회적 쓰기는 우회하지 않는다. 비관리자 flag 위조·관리자 좋아요 우회도 거부 시험했다. 공개 비로그인 읽기는 기존 제품 정책 유지: 계정 차단은 이미 내려받은 사진 회수/익명 공개 열람 방지를 보장하지 않는다.

알림은 원본 댓글 trigger/목록 구현을 확인했으나 차단자 알림 필터·서버 suppress 검증은 확인하지 못했다. bbb5d3d4 당시 LegendStudy 급식 알림 producer는 미구현/비활성이라 당시 차단 알림 검증은 **NOT_APPLICABLE(미출시)**, 전체 알림 구현완료가 아니다. 사용자 검색도 급식 범위에 없으며 새 디렉터리를 만들지 않았다. 알림 도입 시 기존 pipeline에 생성/목록/발송 직전 양방향 판정과 수신 설정을 연결해야 한다. 기존 공개 댓글/사진·관리자·탈퇴 기능은 유지한다.

**실행 근거:** `test_block_contract.py` **48 PASS**(원본 ownership/unique/self-report/filter/privacy/cascade 시나리오 재작성 + 양방향·관리자·동시 요청 신규 검증), 기존 SQL65 PASS → 합계**113**. `meal_reused_like_test.dart` 원본6 PASS, community Widget8 PASS(해제 후 mounted feed·실제 버튼 서버 count 추가), 기존급식/탈퇴51 PASS → Flutter**65**. 변경 파일 analyze 및 Edge typecheck PASS. 이미지/탈퇴 Deno26은 앞선 검증 근거 보존. SQL/RLS/RPC는 localhost PostgreSQL17 합성 계정으로 실제 실행했고 production JWT/Storage/실기기/스토어는 여전히 NOT_TESTED. 이식 후 native compile/Web 검수판 재빌드 결과는 기존 release 문서에 기록한다. [LegendStudy 작업 소스](https://github.com/LC3808/legendstudy-app/tree/bbb5d3d4).

저장·보존 검토7문답은 위 Seven preservation questions를 계승한다. 이번은 새 수집/학업판정 없이 양방향 관계 조회·쓰기 제한, auth.users cascade, 공개 profile 최소화이며 원본 학생정보·운영 자원 공유가 아니다. 운영 후보는 기존 apply.sql의 미적용 패키지 갱신이며 운영 실행은 Owner 절차다.

### Meal release preparation — 20261212

Owner는 bbb5d3d4/SQL113/Flutter65를 보존하고 실제 화면·급식 알림·출시패키지 보완을 승인했다. 저장 전 보존검토7답: (1) 원본 댓글/좋아요/공개시각과 알림 생성·읽음시각을 분리, (2) 원본 UGC FK와 이벤트 출처를 유지, (3) 하루 묶음은 현재 알림 projection이며 원본 댓글/좋아요를 덮어쓰지 않음, (4) 동일 auth.users와 작성시학교 스냅샷/현재수신학교를 구분, (5) 커뮤니티는 성적·입시 사실 아님, (6) private 수신설정·관계 참조만 추가하고 본문/사진/실명 복제 없이 차단·삭제시 노출 제외, (7) 묶음알림을 행동횟수/학업지표로 해석하지 않음. 공통 user_notifications와 기존 owner RPC를 확장하고 별도 inbox/push infrastructure는 만들지 않는다.

#### 최종 구현과 실제 검증

- bbb5d3d4의 Muselry 독립 이식/SQL113/Flutter65와 이미지·탈퇴Deno26 근거 유지. 신규 조사/전체 재설계 없이 알림·UI·운영 패키지만 보완했다. 사용자 데이터/운영 설정 공유0, APP91·내신 LAB 변경0.
- 공통 LAB 기준을 급식 페이지에 적용: 페이지20dp, 섹션32dp/제목-내용16dp, 버튼 간12dp, 제목24px, 작성자17px, 카드 radius20·공식 groupBorder/shadowSm. 사진 원비율·넓은 카드 유지. 관리자 내부 reason은 한국어로 표시하고 문의 동선을 기존 `/my/feedback`으로 연결했다.
- 기존 `public.user_notifications` 및 owner list/count/read RPC를 재사용. 댓글1건당 알림1, 게시글/댓글 좋아요는 **동일 대상·한국 날짜 하루1개**로 묶고 읽음·최초 생성시각을 재좋아요/동시 요청으로 초기화하지 않는다. 학교 알림은 기본OFF opt-in, 최초 사진 공개 시 현재 학교 코드쌍 일치 수신자에게만 생성(과거 글 소급 발송 없음). 본인 활동 제외. 모든 meal 알림은 생성과 list/unread 집계 전에 양방향 차단·삭제·신고·계정 상태·수신설정을 재판정한다. 같은 묶음에 차단되지 않은 다른 활동이 남으면 일반 알림은 유지된다.
- 실제 운영 메타데이터에서 기존 알림센터와 badge producer를 확인했다. 일반 사용자별 전체 push/알림 preference나 APNs/FCM token infra는 확인되지 않았다. 기존 알림·읽음·badge 계약은 유지하고 private **급식 전용** master/comments/likes/school 설정만 추가했다. MY 설정과 피드 종 아이콘에서 변경하며 저장/차단 후 cached inbox를 갱신한다. OS permission을 바꾸지 않으며 **앱 안 알림**이다. 휴대폰 push 발송 구현/검증으로 주장하지 않는다.
- 알림에는 UGC 본문·닉네임·사진·학교명을 복사하지 않는다. private event가 원본 FK를 참조하며 댓글/게시글 삭제 시 해당 inbox를 정리하고 auth 삭제 시 설정·actor event·recipient inbox를 cascade한다. 좋아요 취소로 비어 있는 일반 묶음 row는 당일 dedupe/읽음 보존을 위해 비노출 상태로 남는다.
- PostgreSQL17 고정 localhost 합성 DB: 원본65 + 차단48 + 신규 알림41 = **154 PASS**. 알림41에는 차단 양방향/미읽음/소유권/설정/동시16좋아요/자기활동/취소·재좋아요/학교변경·opt-in/삭제·탈퇴/기능중지/타 알림 보존 포함. `test_rollout.py` **7 PASS**: 기본OFF, 활성화/중지, 사용설정·동의기록 삭제 거부, 빈 설치 복구/재적용. 운영 JWT/Storage E2E와 구분한다.
- Flutter 관련10파일 **120 PASS**(community9·원본 likes6·알림센터/경로·기존급식/탈퇴 회귀), flagOFF route **4 PASS**, 변경파일 Analyze 및 diff whitespace PASS. 각 화면390dp와320dp/글자2배 렌더 예외0. Android debug APK/iOS simulator Runner.app/격리 Web **BUILT**. 기존Deno26 보존, 운영v39와 결합한 Storage후보도 별도3 PASS/Edge typecheck PASS.
- 격리 브라우저에서 합성 학생2의 댓글→학생1 공통 알림센터 읽지 않음1→게시글 상세→읽음 전환을 실제 확인했다. `tool/meal_review` seed/API도 동일 후보SQL과 공통 inbox를 쓰도록 갱신했다. 운영 DB·Edge·실사용자·스토어 변경0.

#### 실제 Flutter 검수 이미지

다음은 디자인 모형이 아닌 실제 widget 렌더이다. **합성 학생·학교·급식 그림·글**이며 운영 사진이 아니다. 모든 이미지 상단에 합성 표시, 파일을 기존 Wiki assets에 보존했다. 실제 사진 촬영/HEIC/물리기기 키보드 승인 근거가 아니다.

| 요청 화면 | 개별 이미지 |
| --- | --- |
| 기존 급식·상단 진입 | [01 급식 진입](assets/meal-community-20261212/01-meal-entry.png) |
| 전국 | [02 전국 피드](assets/meal-community-20261212/02-feed.png) |
| 우리 학교 | [03 학교 피드](assets/meal-community-20261212/03-school-feed.png) |
| 작성 | [04 작성](assets/meal-community-20261212/04-compose.png) |
| 상세 | [05 상세](assets/meal-community-20261212/05-detail.png) |
| 댓글·좋아요 | [06 댓글](assets/meal-community-20261212/06-comments.png) |
| 신고·차단 | [14 메뉴](assets/meal-community-20261212/14-report-block-menu.png), [07 신고](assets/meal-community-20261212/07-report.png), [11 차단해제](assets/meal-community-20261212/11-blocks.png) |
| 관리자 | [08 공개검토](assets/meal-community-20261212/08-admin.png), [15 신고처리](assets/meal-community-20261212/15-admin-reports.png) |
| 추가 | [13 알림설정](assets/meal-community-20261212/13-notification-settings.png), [09 내글](assets/meal-community-20261212/09-my-posts.png), [10 수정](assets/meal-community-20261212/10-edit.png), [12 좁은화면·확대](assets/meal-community-20261212/12-small-large-text.png) |

#### 출시 필수 항목과 UGC 점검

| 항목 | 후보 구현/검증 | 출시 전 잔여 |
| --- | --- | --- |
| 글·댓글 작성/삭제, 좋아요/취소 | 기존 RPC/Flutter 회귀 PASS | 실제 Auth A/B·오프라인·복귀 |
| 사진 업로드/접근 | private meal-photos, server re-encode/EXIF제거·RPC권한, 공개전 검토 | 실제 Storage/Edge·카메라/HEIC·권한거절 |
| 신고/관리자/차단 | 공개 글·댓글의 작성자와 콘텐츠를 함께 신고, 관리자 숨김/삭제/7일 제한·종결·감사, 양방향 서버제한 | 실제 admin_operator 계정과 담당자·응답운영 확정 |
| 부적절 콘텐츠 | 텍스트 입력 필터·사진 공개전 관리자 승인·신고 후 본인목록 제외 | 운영 검토 담당자/대응시간·우회표현 지속 보완 |
| 기준/동의/연락 | meal-v1 금지행위 명시·작성전 서버동의 검증·기존 문의 연결 | 공개 개인정보처리방침/연락정보·Store UGC/등급 응답 점검 |
| 탈퇴/데이터 정리 | Auth cascade·미디어 cleanup·삭제대기 접근차단·v39 worker 안전 패키지 | 운영14일 erasure·실제Storage/API 및 cleanup 관측 |
| 알림 | 공통 inbox·수신설정·자기활동/차단 제외·좋아요 묶음 PASS | 운영 Auth·페이지/미읽음·현재설정 확인, 학교동기 fanout 부하 미측정 |

[Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)와 [Google Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937)를2026-12-12 재확인했다. 필터/신고/차단/동의/연락 구현을 항목별 대응했지만 지속적인 moderation 운영 및 심사 통과까지 인증한 것은 아니다. Muselry의 기존 심사 기록 재사용 근거는 위 표를 유지한다. 후속 대댓글/DM/유료 커뮤니티를 초기 출시 조건으로 추가하지 않는다.

#### Owner 운영 적용·중지·복구

전체 상태 **PARTIAL**: 구현·격리검증·빌드 완료, **DEPLOYMENT_PENDING / APPROVAL_PENDING**, 운영·실기기 QA **NOT_TESTED**. 신규 Store 후보/버전/출시일 미지정. 패키지는 `supabase/candidates/meal_community_20261212/`. 아래 순서가 앞선 초기 apply-only 순서를 대체한다. SQL editor에서는 각 파일 전체를 순서대로 실행하며 중간 오류/드리프트가 나오면 다음 단계로 진행하지 않는다. 원본 notify consumer와 constraint hash를 설치 트랜잭션 안에서 비교한다. 이미 적용된 DB에 apply를 재실행하지 않는다.

1. Owner 승인 후 LegendStudy 전용 project `stlhijzpjfgwwdgunlsd` 확인, 현재 DB/Storage·worker 소스와 기존 grant/constraint 백업 → `precheck.sql`. 기존 meal_posts/user_blocks는 NULL, 필요한 account/admin/school 함수·profiles 필드가 존재해야 한다. 운영 알림 consumer 두 함수·allowlist 두 제약 hash는 notifications.sql 기대값과 일치해야 한다. secret/사용자행을 Wiki로 반입하지 않는다.
2. `apply.sql` → `notifications.sql`. private bucket·RLS/RPC·알림 확장 설치이며 `enabled=false`, `notifications_enabled=false`. `notifications_consumers*.sql`은 비교용 원본/후보이고 별도 실행하지 않는다. 테스트 fixture/test 파일은 운영 실행 금지.
3. meal-media Edge와 **아래 v39 기반 별도 worker 패키지** 배포. cleanup token은 서버 환경과 Vault `meal_media_cleanup_token`에 동일한 강한 값으로 Owner가 설정하고 소스/채팅에 남기지 않는다. `cleanup_schedule.sql`로15분 job 설치. 기존 삭제worker/알림 ACK cron·설정·secret은 그대로 유지한다. **급식 worktree의 account-deletion-worker 전체 디렉터리를 직접 배포하면 안 된다.**
4. `postcheck.sql`: RLS true/client direct grant false, bucket public=false, 두 gate false, narrow RPC grant/auth 검증, notification private SELECT=false·settings EXECUTE=true 확인. consumer 후보 hash는 list `e250a210c9f9802e28d9c2c1817d10da`, count `b3fb289df8b1802b3d0d6055ab5b3870`. 관리자 역할은 기존 admin_operator 계약 사용, 신규 임의 권한 부여 없음.
5. Owner의 통제된 실계정 QA 창에서만 `activate.sql`로 두 gate ON. 공개 앱 flag는 아직OFF로 두고 전용 검수빌드에서 A/B/admin의 사진작성→공개승인→댓글/좋아요→알림/차단→신고처리→삭제/탈퇴 정리 및 cleanup 성공을 확인한다. 실패 즉시 `disable.sql`. 과거 글/활동 알림 소급생성 없음. 학교 알림은 opt-in 계정만 확인한다.
6. 실기기/UGC운영·개인정보/Store 표기 검수 후 출시 통합 source/version 지정, `MEAL_COMMUNITY_ENABLED=true`로 서명빌드. APP91과 별도 승인/업로드/제출/승인/출시 결과를 기존 release 문서에 확인 기록한다. 컴파일 성공을 출시로 전이하지 않는다.

**즉시 중지:** `disable.sql`로 서버 조회·작성/사진 접근과 급식 알림을 중지(관리자 처리·삭제 cleanup은 유지). 다음 앱 빌드에서 flagOFF. UGC/동의/차단/설정/읽음/queue는 보존. 알림만 중지하려면 `update meal_private.policy set notifications_enabled=false;`이며 재활성은 승인 후 true. 휴대폰 push나 기존 다른 서비스 알림을 끄지 않는다.

**미사용 설치 제거만:** 알림/설정/event가 없고 소비자 소스 hash가 그대로일 때 `notifications_rollback.sql` → `rollback.sql`. 사용한 동의/차단/감사/제한/UGC/cleanup 기록이 있으면 제거를 거부한다(격리시험7 PASS). 이미 사용했다면 disable 후 데이터 보존·forward repair. Storage bucket 제거는 object가 비었음을 Storage API로 확인한 뒤 수행하며 metadata SQL 삭제 금지. 기존 v39 worker로 돌아가야 할 경우 meal-photos가 남아 있으면 탈퇴 사진 정리가 빠지므로 무조건 되돌리지 않는다. 급식만 중지하고 검증된 정리 worker를 유지하는 것이 기본이다.

#### 운영 탈퇴 worker 소스 보존

2026-12-12 read-only get_edge_function으로 ACTIVE **v39/verify_jwt=false**의 runtime11파일을 읽어 기존 ACK manifest after11해시와 전부 일치 확인. 급식 브랜치의 server/worker는 운영본과 달라 전체 폴더 배포를 배제했다. `prepare_worker.py`는 다운로드 원본11파일의 before hash를 검증하고 새 임시 프로젝트에 복사한 뒤 **storage.ts만** 검증된 두 bucket 정리 코드로 교체한다. 나머지10파일·ACK token/benefit/provider/finance 계약은 byte 동일. 원본을 수정하지 않는다. 실제 v39 소스로 패키지 생성/after11해시/타입 검사 및 Storage3시험 PASS. 운영 배포0.

```sh
# 읽기/로컬 준비 단계: meal feature checkout에서 실행. 아래 경로는 예시로 새 폴더 사용.
MEAL_REPO="$PWD"
MEAL_RUN=$(mktemp -d /private/tmp/legendstudy-meal-rollout.XXXXXX)
mkdir -p "$MEAL_RUN/before/supabase"
printf '[functions.account-deletion-worker]
verify_jwt = false
' > "$MEAL_RUN/before/supabase/config.toml"
supabase functions download account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --use-api --workdir "$MEAL_RUN/before"
python3 "$MEAL_REPO/supabase/candidates/meal_community_20261212/prepare_worker.py" prepare "$MEAL_RUN/before/supabase/functions/account-deletion-worker" --output "$MEAL_RUN/candidate"
# Owner 운영 승인·SQL/bucket 설치 후에만 실행:
supabase functions deploy meal-media --project-ref stlhijzpjfgwwdgunlsd --use-api --workdir "$MEAL_REPO"
supabase functions deploy account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --use-api --workdir "$MEAL_RUN/candidate"
# 배포 후 별도 after 디렉터리로 다시 download, after 해시 검증 및 실제 QA:
mkdir -p "$MEAL_RUN/after/supabase"
cp "$MEAL_RUN/candidate/supabase/config.toml" "$MEAL_RUN/after/supabase/config.toml"
supabase functions download account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --use-api --workdir "$MEAL_RUN/after"
python3 "$MEAL_REPO/supabase/candidates/meal_community_20261212/prepare_worker.py" after "$MEAL_RUN/after/supabase/functions/account-deletion-worker"
```

CLI deploy/download 옵션은 설치된 `--help`로 확인했고 [공식 배포 지침](https://supabase.com/docs/guides/functions/deploy)을 교차 확인했다. 드리프트 시 기존 정책/운영 기능을 덮어쓰지 말고 패키지를 재생성해야 한다. 코드와 hash는 승인 가능한 후보이며 이 문서 기록/명령 제공이 운영 실행 결과가 아니다.

검증 제품 source: [`a348b7b5c01b1fc0ac1b0227bbab2dc974202a3b`](https://github.com/LC3808/legendstudy-app/commit/a348b7b5c01b1fc0ac1b0227bbab2dc974202a3b). 공식 main에는 Wiki·이미지만 선택 게시하며 미출시 제품 merge/배포 없음.

### 급식 제목 옆 진입 버튼 — 20261212

Owner 요청으로 급식 자랑 버튼을 날짜/날짜칩 영역에서 제목 바로 오른쪽으로 이동했다. 오늘 급식·지난 급식·내일 급식에 동일 적용하고 펼침/접힘 위치를 통일했다. 정확히 다음 날은 내일 급식, 그 이후 제공일은 기존 다음 급식 표시를 유지한다. 학교명은 그 아래 오른쪽, 작성 CTA와 날짜 선택 동작은 유지. 관련 Flutter50 PASS·변경 Analyze PASS, 실제 합성 렌더01 갱신. 운영/APP91/내신 변경0; native 재빌드/배포 없음.

제품 source: [`7c7180ad`](https://github.com/LC3808/legendstudy-app/commit/7c7180ad). 공식 main은 Wiki·이미지만 게시.

### Final UI closeout — 20261212

Owner의 최종 지시에 따라 a348b7b5와 제목 옆 배치7c7180ad를 보존하고 UI만 보완했다. SQL/RLS/RPC/권한·알림·승인 정책 변경0. APP91·내신 LAB·Muselry 운영 변경0. 추가 전체 설계/반복 리뷰 없이 변경분 시험과 기존 출시 패키지를 재사용한다.

**최종 UI:** 제목 옆 급식 자랑 버튼에 브랜드 연한 배경/진한 글자, 선택된 학교 필터 배경. NEW는 검토했으나 출시일/종료일 미정인 현재 하드코딩하지 않고 배경색으로 가시성을 강화했다. 필터3개+정렬 아이콘을 한 줄 중심으로 구성하고 아래 여백을16dp로 줄여 사진 노출을 앞당겼다. 기존 최신/인기 정렬 계약은 유지하며 별도 인기 순위 서비스는 추가하지 않는다. 여러 사진은 4:3 영역에서 원비율 contain·좌우 PageView·현재장수 표시, 카드 테두리/그림자 유지. 선택 좋아요는 기존 빨간 하트를 보존. 시간은 방금/분/시간/일 전 우선,7일 이상 날짜로 표시한다.

작성 사진의 교체/삭제는 사진 위 관리 메뉴 하나로 모았다(기존 저장사진 삭제/새사진 추가, 새 초안사진 교체·삭제 계약 유지). 학교/닉네임 자동표시·촬영/갤러리·서버사진한도 유지. 댓글은 닉네임-학교2dp, 댓글간24dp; 입력과 등록을 하단 한 줄에 두고 Scaffold keyboard inset에 맞춰 이동. 입력은1–4줄,300자 제한 그대로이며270자부터 counter 표시. 신고/차단/사진/정렬 메뉴는 흰색·1px groupBorder·radius16·그림자3 적용, 전역 테마 변경 없음.

**변경분 검증:** 기존 SQL154/복구7/Deno26 및 v39 Storage3 근거 보존(서버 파일 변경0으로 이번에 반복 실행하지 않음). Flutter 관련10파일 **123 PASS** = 기존120 + 상대시간 경계/사진 스와이프·빨간하트/키보드 inset·counter·댓글등록3. 기능OFF경로4 PASS, 변경3파일 Analyze·diff whitespace PASS. 일반390dp/320dp·글자2배 렌더 예외0. 캡처 중만 Flutter의 실제 그림자 렌더를 켜고 원상복구하여 테스트용 검은 그림자 대체표현을 제외했다. 키보드 검증은 **합성 viewInsets300px**, 실제 iOS/Android 키보드·IME/HEIC 검증 아님. 실제 렌더17개 갱신, 운영 이미지/사용자데이터 사용0.

화면: [급식 진입](assets/meal-community-20261212/01-meal-entry.png) · [전국](assets/meal-community-20261212/02-feed.png) · [학교](assets/meal-community-20261212/03-school-feed.png) · [작성](assets/meal-community-20261212/04-compose.png) · [상세](assets/meal-community-20261212/05-detail.png) · [댓글](assets/meal-community-20261212/06-comments.png) · [신고](assets/meal-community-20261212/07-report.png) · [신고·차단 메뉴](assets/meal-community-20261212/14-report-block-menu.png) · [관리자](assets/meal-community-20261212/15-admin-reports.png) · [스와이프/빨간하트](assets/meal-community-20261212/16-photo-swipe-liked.png) · [키보드 영역 모사](assets/meal-community-20261212/17-comment-keyboard.png). 기존09–13 MY/수정/차단/확대/알림설정도 갱신했다. 모두 합성 표시를 포함한다.

#### 현재 공개 정책과 운영 부담

LegendStudy `apply.sql`에서 새 글 state 기본pending, 수정도pending으로 돌아가며 `moderate/approve`만 published로 바꾼다. **모든 새 게시글과 수정 게시글은 수동 승인 대상**이다. 텍스트/사진 교체 후 재검토가 필요하고 공개 전 글은 일반피드에 나오지 않는다. 댓글은 서버 금칙/개인정보·링크 필터와 권한/차단 검사를 거치며 게시글과 같은 사전 수동승인 대상은 아니다. 기존 신고·숨김·삭제·7일제한·감사·양방향 차단 유지.

Muselry 공식제품 `claude/release-20261012`와 로컬 SHA `54e20f093756df06fc86d354b6c5c5399b95e510` 일치를 read-only ls-remote로 재확인했다. [review_repository.dart](https://github.com/LC3808/muselry-app/blob/54e20f093756df06fc86d354b6c5c5399b95e510/lib/data/repositories/review_repository.dart)의 KoreanContentFilter는 **클라이언트 텍스트 키워드/정규식** 검사로 normal→published, suspicious→pending_review를 결정한다. 코드 주석의90%는 원본PoC20사례 근거이지 LegendStudy 사진 검증 PASS가 아니다. 서버 기반 사진 자동 안전검사·정상/의심 분류는 확인된 재사용 자산으로 확정하지 않는다. 따라서 뮤즐리의 기존 신고/차단/필터 경험은 재사용하되 **자동 검사 없는 자동 공개 전환은 하지 않았다**.

운영자는 새 글/수정 건마다1–3장과 본문을 검토하고 별도 신고 큐를 처리해야 한다. 승인 전까지 게시가 지연되므로 담당자·확인 주기·신고 대응시간을 정하고 초기 유입에 맞춰 queue를 확인해야 한다. 실제 처리량/평균 검토시간은 미측정이며 임의 수치로 staffing을 보장하지 않는다. 장기 정상 자동공개/의심만 검토는 검증된 서버 이미지 검사와 우회방지 계약이 갖춰진 후 별도 도입한다.

#### 운영 적용 패키지와 실제 출시 차단

기존 [Owner 운영 실행 순서](#owner-운영-적용중지복구)와 [v39 보존 패키지](#운영-탈퇴-worker-소스-보존)를 그대로 사용한다. 운영 SQL/Edge 변경은 이번에도0. 2026-12-12 read-only preflight: meal_posts/user_blocks/meal notification_settings/meal-photos bucket 모두미설치, account_allowed/subject_lock/admin_operator/school_cache 및 profiles4필드 존재. 기존 notification consumer2/constraint2 hash는 패키지 기대값과 일치. 이는 **설치 전 metadata PASS_SCOPED**이며 실제 Auth/JWT·RLS/Storage 동작 PASS가 아니다.

Owner 실행 순서: `precheck.sql` → `apply.sql` → `notifications.sql` → meal-media 및 검증된 v39 storage-only worker 패키지 배포·secret설정 → `cleanup_schedule.sql` → `postcheck.sql` → 승인된 통제 QA 창에서 `activate.sql` → 실제기기/계정 검증 → 출시 flagON·서명/Store 절차. 전용 project확인·드리프트중지·비밀값비기록 원칙 유지. 오류 시 `disable.sql`, 사용데이터가 있으면 삭제rollback 금지. 빈설치만 `notifications_rollback.sql` → `rollback.sql`. 각 파일/정확한 명령·예상hash·복구 조건은 위 기존 절차에 모두 있다.

| 출시 전에 닫아야 할 항목 | 현재 근거/상태 |
| --- | --- |
| Owner 승인·운영 DB/Storage/Edge/cleanup 설치 | APPROVAL_PENDING / DEPLOYMENT_PENDING; metadata만 확인 |
| 실제 Auth·사진 업로드/접근·댓글/좋아요·알림·관리자/양방향차단·탈퇴/미디어정리·OFF/재개 | NOT_TESTED; 전용 A/B/admin 계정으로 위 순서 검증 |
| 실제 iOS/Android 촬영·HEIC·권한거절·키보드·오프라인/복귀 | NOT_TESTED. 기존 native picker→decode/resize→PNG→server sanitize 경로 유지, HEIC 실제 성공을 추정하지 않음 |
| UGC 운영·연락·스토어 표기 | 신고/차단/동의/사진승인/문의 동선 IMPLEMENTED; 실제 운영담당·응답주기·공개 연락정보·개인정보/UGC·등급/심사 제출 전 확인 |
| 공개 앱 배포 | 새 source/version 통합·서명빌드·스토어 절차 미진행, APP91 보존 |

운영자 연락/대응 수단은 급식 기준 화면·작성 화면→기존 `/my/feedback`, `feedback_submissions` 접수 및 `/my/admin/feedback` 상태처리, 급식 `/my/admin/meals` 공개승인/신고 종결/숨김/삭제/사용자 제한이다. 실제 DB에서 feedback_submissions와 is_feedback_admin 존재를 확인했다. 접수 성공·관리자 접근·응답 담당자의 실제 운영 검증은 별도이며, 관리자 기능 존재만으로 신고 대응이 운영 중이라고 주장하지 않는다. [Apple UGC](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)/[Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937)의 필터·신고·차단·동의·연락 항목에 대한 기존 검토를 계승하고 심사 승인으로 전이하지 않는다.

**출시 차단이 아닌 후속 범위:** OS푸시(앱안알림센터는 유지), 대댓글, 팔로우, 개인메시지, 별도 급식 인기 순위, 급식 배지. 자동 이미지검사/의심분류도 현재 수동승인 정책의 대체 기능으로 별도 개발한다. 후속기능 때문에 핵심 출시를 지연하지 않는다. 전체 서비스 RELEASED가 아니라 **개발·출시 준비 완료 / 운영 출시 PARTIAL**이다.

최종 UI source로 Android debug APK·iOS simulator Runner.app·격리 Web 재빌드 BUILT. 서명/설치/UPLOAD/SUBMIT/APPROVED/RELEASED 진행0.

최종 제품 source: [`58008f25`](https://github.com/LC3808/legendstudy-app/commit/58008f25). 공식 main은 Wiki/검수이미지 선택 게시이며 제품 merge/운영 배포 없음.

### Independent pre-release review — 20261212

Claude가 급식 자랑 출시 전 최종 독립 코드 리뷰를 수행했다. 기존 PASS 결과 재인용이 아니라 격리 PostgreSQL 17.11(loopback 전용 cluster)과 pinned Flutter 3.47.6으로 **직접 재현**했다. 제품 코드·운영 DB·Worker·Muselry·내신 LAB 변경0, 기능 활성화0, 스토어 제출0. 리뷰 전용 detached worktree만 사용했고 Codex 작업 브랜치는 변경하지 않았다.

#### A. 검토 대상

제품 source는 origin/main이 아니라 `origin/codex/meal-community-20261212` HEAD [`58008f25`](https://github.com/LC3808/legendstudy-app/commit/58008f25)이다. **origin/main `8c0cb599`에는 `lib/features/meal_community/`와 `supabase/candidates/meal_community_20261212/`가 존재하지 않는다**(Wiki/검수이미지만 게시됨). 선행 `bbb5d3d4`(Muselry 재활용·양방향 차단), `a348b7b5`(알림·출시준비)도 같은 브랜치에만 있다. 검토 범위는 meal_community Dart 5파일(2,066줄), 운영 패키지 17파일, `supabase/functions/meal-media` 4파일, `account-deletion-worker/storage.ts`, 급식 테스트 5파일이다.

#### B. 뮤즐리 자산 재활용

`~/development/muselry-app-release`를 read-only로 확인했고 로컬 HEAD `54e20f0`은 코드 주석의 인용 SHA와 일치한다(작업트리 clean, 변경0). Muselry `20260904_user_blocks.sql`은 `blocker_id` 기준 **단방향** RLS이며 클라이언트가 테이블에 직접 접근한다. LegendStudy는 `meal_private.blocked(a,b)`에서 양방향 OR + `user_blocks_reverse` 인덱스로 서버 강제하고 클라이언트 테이블 권한을 전부 revoke했다. apply.sql:30의 "bilateral access is LegendStudy hardening" 주장은 **정확**하다. Muselry가 이미 고친 self-report 회귀(`can_report_review`)는 `SELF_REPORT_DENIED`로 계승되었고 재현 확인했다.

오염 검사: 급식 기능·패키지·Edge 전체에서 Muselry 식별자는 **출처 표기 주석 6건뿐**이고 런타임 자원·인증정보·URL 혼입0이다. Muselry project ref는 `cwvylnmbsofsnqthlmwb`, LegendStudy는 `stlhijzpjfgwwdgunlsd`로 분리 확인. 커밋된 비밀값0(service-role 키는 `Deno.env.get`만 사용).

#### C. DB·RLS·RPC·Storage

구조는 견고하다. public 7테이블 전부 RLS 활성 + anon/authenticated 권한 전면 revoke로 **정책 없이 직접 접근 불가**, 모든 경로가 단일 `public.meal_community` SECURITY DEFINER RPC를 통과한다. 모든 함수가 `search_path=''`이고, 특권 함수(`meal_media_register/ready/cleanup`, `meal_school_resolve`)는 service_role 전용이다. Storage는 private 버킷 + **restrictive** 정책으로 기존/미래의 광범위 permissive 정책이 있어도 meal-photos를 노출시키지 못한다.

재현한 공격 시도는 모두 차단되었다: 작성자 ID·학교·닉네임·state·좋아요수 payload 위조(서버 profile이 전부 덮어씀), 관리자 권한 위조 6종, meal_private 직접 읽기/쓰기, 좋아요·신고 state 직접 조작, 특권 함수 클라이언트 호출 4종.

#### D. 사용자 차단 및 공개 승인 — P0 결함 1건 확인

양방향 차단은 **실제 서버 차단**이다. A가 B를 차단하면 양쪽 피드·상세·사진·댓글·좋아요·신고가 모두 `NOT_FOUND`이고, 해제 시 정상 복구된다. `block`은 배타 advisory lock, 나머지는 공유 lock으로 직렬화되어 차단과 동시 요청이 경쟁하지 않는다. 사진은 **장기 signed URL을 발급하지 않고** 매 요청마다 RPC로 재인가하므로 "차단 이전 발급 URL" 문제가 구조적으로 없다.

그러나 **비로그인 경로에서 공개 승인과 관리자 숨김이 모두 우회된다.**

- 위치: `supabase/candidates/meal_community_20261212/apply.sql:34-36`(`meal_private.visible`), 가드 `apply.sql:54`·`apply.sql:57`, 노출 경로 `supabase/functions/meal-media/index.ts:115-129`, `supabase/config.toml` `[functions.meal-media] verify_jwt = false`.
- 원인: `auth.uid()`가 NULL일 때 `p.author_id=auth.uid()`가 NULL이 되어 `visible()`이 false가 아니라 **NULL**을 반환한다. PL/pgSQL `IF NULL`은 분기하지 않으므로 `raise exception 'NOT_FOUND'`가 실행되지 않는다. `feed`는 WHERE절(NULL=제외)과 `x.state='published'` 중복 가드가 있어 안전하지만, `detail`·`comments`·`image`는 이 IF 가드에만 의존한다.
- 재현(격리 DB): 게스트가 `pending`·`hidden` 게시글의 `detail`을 그대로 수신한다 — 본문, 닉네임, 학교명, author_id, 이미지 id. 이어서 `image`가 Storage 경로를 반환한다. 로그인 사용자 B는 동일 요청에서 정상적으로 `NOT_FOUND`를 받는다(대조군 확인).
- 실제 노출: meal-media는 `verify_jwt=false`이고 `action:"image"` 분기(index.ts:115)가 `getUser()` 검사(index.ts:131)보다 **먼저** 반환한다. 익명 요청의 RPC는 anon으로 실행되어 위 NULL 경로를 타고, 경로를 받은 뒤 **service 클라이언트**가 Storage에서 내려받아 PNG 바이트를 그대로 응답한다. 즉 인증정보 없이 사진 원본까지 도달한다.
- 조건: 게시글/이미지 UUID만 있으면 된다. 추측은 어렵지만 **추측할 필요가 없다** — 공개 피드가 모든 독자에게 id를 내려준다. 작성자가 글을 수정하면 `state`가 `pending`으로 돌아가고(재현 확인), 운영자가 `hide`로 내려도 그 id는 이미 유포된 상태다. 따라서 **이미 공개된 글의 승인 전 수정본과 운영자가 내린 게시물이 로그아웃만 하면 계속 열람된다.**
- 영향: 사전 승인 정책 무력화, 운영자 takedown 무력화, 승인 전 학생 사진·닉네임·학교명의 비인증 노출.
- 기존 시험이 놓친 이유: `test_isolated.py:45`의 "pending image private"는 `actor=B`(로그인 사용자)로만 확인하고, `actor=None`은 `test_isolated.py:51`의 승인 **후** 경로에서만 쓴다. 게스트 × 미공개 조합이 비어 있었다.

권장 수정(격리 환경에서 검증 완료):

```sql
create or replace function meal_private.visible(p public.meal_posts) returns boolean
language sql stable security definer set search_path='' as $$
 select coalesce(account_private.allowed(p.author_id),false)
   and (p.state='published'
        or (auth.uid() is not null and p.author_id=auth.uid())
        or coalesce(public.admin_operator(),false))
   and not meal_private.blocked(auth.uid(),p.author_id)
   and not exists(select 1 from public.meal_reports r
                  where r.reporter_id=auth.uid() and r.post_id=p.id)
$$;
```

더해 `apply.sql:54`·`apply.sql:57`의 가드를 `not coalesce(meal_private.visible(p),false)`로 감싸 3값 논리를 2중으로 차단하고, `test_isolated.py`에 게스트 × (pending·hidden·수정후 pending) × (detail·comments·image) 회귀를 추가할 것을 권고한다. 본 수정 적용 후 게스트 요청 6종이 전부 `NOT_FOUND`로 바뀌고 기존 65 검사는 **그대로 PASS**함을 확인했다.

승인 경로 자체는 건전하다. `moderate/approve`는 `expected_updated_at` 일치를 요구해 운영자 승인과 사용자 수정의 경쟁을 거부하고(`REVIEW_CHANGED`), 수정은 항상 `pending`으로 되돌아가며 기존 승인 상태를 재사용할 수 없다. 일반 사용자의 `moderation=true` 위조는 `OPERATOR_REQUIRED`로 거부된다.

#### E. 회원 탈퇴 및 알림

탈퇴 계약은 유지된다. `DELETION_PENDING` 즉시 게시글·상세·사진이 게스트에게서 사라지고 본인 접근은 `ACCOUNT_UNAVAILABLE`이 된다. `auth.users` 삭제 시 게시글·댓글·좋아요·신고·차단관계(양방향)가 전부 cascade하고 사진 2변형이 erasure 큐에 들어간다. Worker 변경은 `storage.ts` 1파일뿐이며 manifest의 before/after 해시가 이를 확인한다 — v39의 나머지 파일은 해시 동일. 로직은 소유자 scope·중첩경로 fail-closed·20배치 상한·실패 시 전파 후 재시도로 안전하다. 다만 **worker를 `apply.sql`보다 먼저 배포하면 meal-photos 버킷 부재로 기존 탈퇴가 전면 실패**하므로 문서화된 순서를 반드시 지켜야 한다(코드 주석에도 명시됨).

알림은 기존 알림센터를 그대로 쓰고 읽음 상태를 재설정하지 않는다. 핵심 강점은 `notification_visible`이 **읽는 시점에** `notification_allowed`를 재평가한다는 점이다 — 나중에 차단·신고·숨김·삭제가 일어나면 이미 생성된 알림도 소급해 사라진다. 자기 활동 제외, 좋아요 하루 묶음, 좋아요 취소 시 event 행 삭제, 학교 알림 opt-in 기본 OFF, 설정 반영, 학교 변경 후 대상 제외를 모두 재현 확인했다. 알림 본문에 UGC나 작성자 식별정보를 복사하지 않는 점도 확인했다. 운영 함수 교체는 md5 드리프트 가드로 원자적으로 보호된다.

#### F. UI/UX

렌더 하네스 `tool/meal_review/main.dart`가 `MealFeedPage`/`MealDetailPage`/`MealComposePage`/`MealAdminPage` 등 **실제 제품 위젯을 그대로 마운트**하므로 17개 캡처는 신뢰할 수 있는 근거다. "검수용 합성 자료" 배너는 `tool/`과 테스트에만 있고 **`lib/` 제품 코드에는 존재하지 않는다** — 합성 자료의 제품 노출0을 확인했다.

Owner 승인 디자인을 유지한 상태에서 실사용 방해 요소는 발견하지 못했다. 피드 카드 여백·테두리·4:3 contain 사진·좋아요/댓글 수, 상세의 하단 고정 댓글 입력(`SafeArea`+Scaffold inset), 270자부터 나타나는 counter, 로딩/오류/빈 상태와 "사진 다시 보기" 재시도, 신고·차단이 게시글과 개별 댓글 양쪽 메뉴에서 도달 가능한 점, 관리자 화면의 공개 승인/삭제·신고 종결/숨김/콘텐츠 삭제가 모두 정상이다. 글자 2배 렌더에서 overflow 예외는 없고 레이아웃이 재배치된다(최대 배율에서 "검토 중" 배지와 "· 8시간 전"이 줄바꿈되는 미세한 정렬 차이는 가독성에 영향 없음 — P3 관찰로만 기록하고 수정 요청하지 않는다). 디자인 취향에 대한 추가 수정 제안은 하지 않는다.

#### G. UGC 정책

Apple 1.2 / Play UGC의 필수 항목이 실제 구현으로 충족된다: 필터(서버 `text_ok` 개인정보·링크·욕설 정규식 + **모든 게시글·수정의 사전 수동 승인**), 신고(게시글·댓글, 사유 6종, 운영자 큐·종결, 신고 즉시 신고자에게 숨김), 차단(양방향 서버 차단·목록·해제), 동의(`meal-v1` 이용 기준 동의 게이트), 연락(`/my/feedback` 접수와 `/my/admin/feedback` 응답). 반복 위반자 7일 이용 제한도 동작하며 제한 중에는 작성·댓글·좋아요·차단·신고·업로드가 전부 거부된다. **정책 미구현으로 인한 출시 차단 사항은 없다.** 다만 심사 통과를 보장하지 않으며, 실제 운영 담당자·응답 주기·공개 연락정보 표기는 기존 Wiki 기록대로 제출 전 확인 대상이다.

#### H. 운영 적용 패키지

재실행·부분 실패·복구 설계가 견고하다. `precheck`의 read-only 확인, `notifications.sql`의 제약·consumer md5 드리프트 가드와 `ALREADY_INSTALLED` 가드, 두 rollback의 fail-closed(`LIVE_DATA_PRESERVE_AND_REVIEW`, `LIVE_NOTIFICATION_DATA_PRESERVE`, 알림 먼저 제거 강제), 기본 OFF 2중 게이트(`enabled`/`notifications_enabled` 모두 false + Flutter `MEAL_COMMUNITY_ENABLED` 컴파일 플래그 기본 false), `disable.sql`의 데이터 보존형 중지가 모두 의도대로 동작했다. cleanup은 Vault secret 32자 이상과 중복 job을 선검사한다. 고아 Storage 파일은 게시 실패 시 staged 행으로 남아 **소유자에게조차 열람되지 않고** 1일 후 sweep된다. 운영 DB는 변경하지 않았다.

#### I. 독립 시험 결과

| 항목 | 결과 |
| --- | --- |
| `test_isolated.py` | 65 PASS (격리 PG 17.11에서 직접 재현) |
| `test_block_contract.py` | 48 PASS |
| `test_notifications.py` | 41 PASS |
| `test_rollout.py` | 7 PASS |
| Claude 추가 probe 3종 | 게스트 가시성·payload/권한 위조·수명주기/탈퇴/제한/rate limit |
| `flutter analyze` (3.47.6) | No issues found |
| `flutter test` 전체 | **2,898 PASS / 9 skip / 0 fail** (급식 OFF 상태 = 기존 서비스 회귀 없음) |
| 급식 테스트 5파일 | 63 PASS |

rate limit 실측: 댓글 5/분, 게시글 10/시간, staged 업로드 20개에서 정확히 차단된다.

#### J. 발견 사항

| 등급 | 내용 | 출시 차단 |
| --- | --- | --- |
| **P0** | 비로그인 3값 논리로 `pending`/`hidden` 게시글의 본문·닉네임·학교명·사진이 노출(위 D항, 재현 완료) | **예** |
| P2 | worker를 `apply.sql`보다 먼저 배포하면 기존 회원 탈퇴 전면 실패. 순서 준수와 postcheck 확인 필요 | 아니오(절차) |
| P3 | 사진이 PNG 전용. 실측 1600px 사진 1.92 MB + 640px 0.32 MB로 JPEG 대비 Storage·전송량이 수 배. `no-store`와 `autoDispose`로 피드 스크롤마다 Edge 호출·Storage 다운로드가 반복되어 사용자 증가 시 운영비의 주 병목 | 아니오 |
| P3 | `sort=popular`이 조건에 맞는 모든 게시글의 좋아요 수를 계산한 뒤 정렬하므로 LIMIT pushdown이 없다. 현재 규모는 무관하나 게시글 수 증가 시 명백한 병목 | 아니오 |
| P3 | `like`/`comment_like`에서 `value`가 누락되면 `(p_data->>'value')::boolean`이 NULL이 되어 조용히 취소 분기를 탄다. 현재 클라이언트는 항상 전송하므로 영향 없음 | 아니오 |
| P3 | 차단 직전에 커밋된 좋아요 행이 남아 집계에 계속 포함된다(차단자는 글 자체를 볼 수 없음) | 아니오 |
| P3 | 같은 글을 다른 날 재승인하면 학교 알림 dedupe 키의 날짜가 달라져 중복 발송될 수 있다 | 아니오 |

P1에 해당하는 결함은 없다. 핵심 기능 사용 불가, 차단 정책 우회, 탈퇴 중대 결함, Migration 실패 위험, 스토어 UGC 필수 정책 미충족은 **모두 해당 없음**으로 확인했다.

#### K. Codex 필수 수정

1. `meal_private.visible`을 위 D항 SQL로 교체해 NULL 반환을 제거한다(필수).
2. `apply.sql:54`·`apply.sql:57` 가드를 `not coalesce(meal_private.visible(p),false)`로 감싼다(권고, 2중 방어).
3. `test_isolated.py`에 게스트 × pending/hidden/수정후pending × detail/comments/image 회귀를 추가한다(필수 — 없으면 같은 결함이 재발한다).
4. 수정 후 SQL 4개 suite를 재실행한다. 제품 Dart 코드 수정은 필요하지 않다.

위 1–3을 적용·검증한 패치를 [`supabase/candidates/meal_community_20261212_p0_visible_fix/`](../supabase/candidates/meal_community_20261212_p0_visible_fix/README.md)에 정리했다. `0001-fix-meal-visible-null-guest-bypass.patch`는 `58008f25` 체크아웃에서 `git apply`로 적용되며(`--check` 통과 확인) `apply.sql`과 `test_isolated.py` 2파일만 건드린다. 추가한 회귀 10건이 **수정 전 apply.sql에서는 실패**함을 먼저 확인한 뒤 채택했고, 적용 후 격리 재검증은 `test_isolated` **75 PASS**(65+10), 차단 48·알림 41·롤아웃 7 PASS로 총 **171 PASS**다. 이미 설치된 DB용 비상 경로 `fix_visible.sql`도 포함했으며(미설치 DB에서는 `MEAL_COMMUNITY_NOT_INSTALLED`로 거부) 설치 전 현재 상황에서는 패치 경로를 사용한다. 운영 DB·Codex 브랜치에는 적용하지 않았다.

#### L. 실제 출시 차단 사항

P0 1건. 운영 DB 적용 전에 `apply.sql`을 고쳐야 한다. **아직 운영에 설치되지 않았으므로 운영 데이터 영향은 없고, 설치 전에 패키지만 수정하면 된다.**

#### M. NOT_TESTED

실제 Hosted Supabase의 Auth/JWT·PostgREST·Storage 동작, meal-media Edge Function의 실제 HTTP 거동(위 D항 노출 경로는 격리 DB 재현 + 코드 경로 확인이며 Hosted 실호출 아님), 실제 기기 촬영·HEIC·권한 거절·실제 iOS/Android 키보드·IME, 서명 빌드·스토어 심사, 운영자 실제 처리량과 신고 응답 시간, cleanup cron 실제 실행, Worker 실제 배포. 격리 PASS를 운영 검증 PASS로 전이하지 않는다.

#### N. 최종 출시 판단

**B. PASS WITH FIXES** — K항 수정 후 운영 적용 단계로 진행 가능하다.

1. **제품 코드(Flutter) 출시 준비:** PASS. analyze 무결, 전체 2,898 테스트 PASS, 차단 결함 없음.
2. **운영 DB 적용 가능 여부:** 현재 **BLOCKED**. P0 수정 전 `apply.sql`을 적용해서는 안 된다. 수정·재검증 후 해제.
3. **Hosted 환경 검증 잔여:** M항 전체 NOT_TESTED. 변동 없음.
4. **스토어 제출 준비:** 2와 3이 닫힌 후. UGC 정책 요건 자체는 충족.

설계 전반의 보안 수준은 높다. 단일 RPC 게이트웨이, 전면 권한 revoke, restrictive Storage 정책, 양방향 차단, 읽기 시점 알림 재평가, fail-closed rollback은 이 규모의 제품에서 드물게 견고하다. 발견된 결함은 그 설계의 틈이 아니라 **한 함수의 3값 논리 한 줄**이며, 수정 범위도 그에 상응한다. 불필요한 개선 제안이나 반복 검증으로 출시를 지연시킬 사유는 없다.

검토 환경: 격리 PostgreSQL 17.11 loopback cluster(운영 자원 미사용), Flutter 3.47.6/Dart 3.13.5, detached review worktree. 운영 DB·Worker·Muselry·내신 LAB·Codex 브랜치 변경0.

### APP92 integration review — 20261213

Claude 독립 통합 리뷰. 제품 코드 수정0·운영 적용0·스토어 제출0·AI API 호출0. 격리 PostgreSQL 17.11(UTF-8/en_US.UTF-8, 운영 자원 미사용), Flutter 3.47.6/Dart 3.13.5, detached review worktree.

**A. 실제 검토한 제품 및 commit**

| 대상 | commit | 비고 |
| --- | --- | --- |
| APP92 통합 후보 | `origin/codex/meal-release-integration-20261212` @ `b99a5c6b` | 급식 자랑 + D-Day 통합 달력, main 기반 |
| 내신 LAB | `origin/codex/internal-lab-phase1-20261212` @ `06a5a395` (제품 tip `b887aed3`) | 통합 브랜치에 미포함 |
| 공식 main | `a46fef28` | 문서만, 제품코드 미포함 |
| 이전 Claude 리뷰 기준 | `58008f25` | 2026-12-12 급식 단독 리뷰 |

**B. 기능별 최종 판정**

- **급식 자랑 — PASS WITH FIXES.** 12-12 P0(비로그인 3값논리 노출) 해소를 직접 재현 검증했다. 내 원본 재현 스크립트를 `b99a5c6b`에 그대로 실행해 guest의 feed·detail·comments·image 4경로 전부 `NOT_FOUND`, `meal_private.visible()`가 NULL이 아닌 false를 반환함을 확인했다. 격리 SQL 스위트 재실행: test_isolated 83 / test_block_contract 48 / test_notifications 50 / test_rollout 7 / test_deployment_guard 8 / test_guest_http 19 / verify_package 31파일 = **약 215 PASS**. 12-12 P3로 지적한 `value` 누락 무음 처리도 `INVALID_VALUE`로 수정 확인. 즉시 공개(auto-publish) 전환 및 `moderate approve`→`restore` 교체도 확인했다.
- **D-Day 통합 달력 — PASS WITH FIXES.** 7열 탁상달력, 숫자 상단 방점, 날짜 선택 패널, 학교 일정 선택적 고정, 주요 일정 4개+더보기를 코드와 렌더 양쪽에서 확인했다. 요구 규칙 2건을 코드로 직접 검증: 방점 집합은 `rows`·`exams`·`pins` 합집합이라 **고정 해제 후에도 방점이 유지**되고, 고정 경로는 `calendarPreferencesProvider.pin()`만 호출해 **개인 D-Day(day_targets)를 복제하지 않는다**.
- **내신 LAB — PARTIAL, APP92 미포함 권고.** 농어촌 토글이 `b887aed3`에서 제거되고 학년도→모집시기→전형 유형→세부 전형→모집단위 계층으로 교체된 것을 확인했다(기본값 '전체 전형'). 부분점수는 '전형 총점 아님'·'교과 부분점수'로 명시되고 합격 확률은 부정 문구로만 등장한다. AI API HTTP 401은 **미해결**이며 생성 성공 0이다.
- **통합 빌드 — BLOCKED.** 아래 C.

**C. 실제 출시 차단 문제**

**C-1 (P1). 통합 후보가 자체 테스트 게이트를 통과하지 못한다.** `b99a5c6b`에서 `flutter test` 결과 **2,933 PASS / 9 skip / 6 FAIL, exit code 1**. `flutter analyze`는 No issues found. 원인은 두 가지이고 둘 다 테스트측 결함이며 제품 동작 결함은 아니다. 그러나 릴리스 게이트가 RED이므로 수정 전 APP92 빌드를 진행하지 않는다.

| 실패 | 파일 | 원인 |
| --- | --- | --- |
| 4건 | `test/widget_test.dart` ×2, `test/day7_school_test.dart` ×2 | main의 `day_target_card.dart:28` `title: rep?.label ?? 'D-DAY'`가 통합 브랜치에서 `title: 'D-Day · 학교 일정'`(`:130`)로 변경됐는데 `find.text('D-DAY')` 단언이 그대로다. **`MEAL_COMMUNITY_ENABLED=true`로 재실행해도 동일하게 실패**한다. |
| 2건 | `test/meal_profile_sheet_test.dart` | 신규 테스트가 피처 플래그를 가드하지 않는다. 기본(플래그 OFF) 실행에서 `급식 자랑` 텍스트를 찾지 못한다. `--dart-define=MEAL_COMMUNITY_ENABLED=true`로 재실행하면 통과를 확인했다. |

**D. 출시 전 수정 권고**

1. C-1의 6건. D-DAY 4건은 단언 문자열을 현재 제목으로 교정, 급식 2건은 플래그 가드 추가(다른 급식 테스트와 동일 방식).
2. 급식 진입부 어포던스(F-1). 저비용이고 첫 진입 화면이라 출시 전 처리를 권고한다.

**E. 출시 이후 개선 가능 사항**

- LAB `연도별 공개값` 추세 차트가 데이터 2점일 때 카드 높이 대부분이 빈 공간이다(`wiki/assets/lab-general-admissions-20261212/admissions-history-trend-390-1x.png`). 값은 하단에 텍스트로 중복 표기된다. n이 작을 때 차트 높이를 줄이거나 비교 표기로 대체하는 편이 낫다. LAB은 APP92 범위 밖이라 출시 후 처리로 충분하다.
- 12-12 P3 잔여: PNG 전용 저장 비용, `sort=popular` LIMIT 미푸시다운, 차단 사용자 like 행 잔존, 익일 재승인 중복 학교 알림.

**F. UI/UX 문제 및 실제 화면 근거**

- **F-1 (출시 전 권고). 급식 진입부가 세그먼트 탭처럼 보인다.** `wiki/assets/meal-community-20261212/ui-390-entry.png`에서 `🍴 오늘 급식`(정적 제목 텍스트)과 `📷 급식 자랑`(파란 채움 pill)이 한 줄에 놓여, 사용자는 "급식 자랑 탭이 선택된 상태"로 읽는다. 실제로는 `급식 자랑`이 `home_meal_card.dart`의 `_MealCommunityHeader` 안 `FilledButton.tonalIcon`이고 `/meals/community`로 **이동**하는 버튼이다. 현재 보이는 본문은 선택된 탭의 내용이 아니라 오늘 급식이다. 같은 화면 아래 `급식 사진 자랑하기`(OutlinedButton, 작성 화면으로 이동)가 따로 있어 이름도 인접하다. 이동 버튼임이 드러나게 바꾸는 편이 낫다(우측 정렬·chevron·테두리 버튼 등). 전면 재설계는 필요 없다.
- **달력 — 문제 없음.** `calendar-selected-day.png`에서 월~일 헤더(토 청색/일 적색), 숫자 상단 방점, 오늘(채움 원)과 선택일(연한 박스)의 구분, 선택일 패널 `12월 14일 월요일 / 기말고사(1,2) / 고정`이 확인된다. `calendar-final-many-collapsed.png`에서 `나의 주요 일정` 4개 후 `일정 2개 더보기`가 확인된다. 빈 상태 문구도 `등록된 일정이 없어요.`·`고정한 일정이 없어요.` 2종이 있다.
- **LAB — 지적사항 해소 확인.** `results-390-1x.png`에서 특정 특별전형이 아니라 `입학 학년도 / 전체 전형(모집시기·전형 유형·세부 전형) / 모집단위` 계층이 보이고, 결과 카드가 `학교생활우수자전형`·`강원인재(일반)전형` 등 일반 전형으로 나열된다.

**G. 제품 통합 상태 및 통합 순서**

머지 시뮬레이션은 전용 scratch worktree에서 `--no-commit --no-ff`로 수행하고 전부 abort·reset 했다. 커밋·푸시0.

| 머지 | 결과 |
| --- | --- |
| `origin/main` → 통합 브랜치 | **충돌 0** |
| `origin/codex/internal-lab-phase1-20261212` → 통합 브랜치 | **충돌 20파일** |

LAB 충돌 20파일 중 제품코드 7(`lib/app/router.dart`, `day_target_card.dart`, `notification_models.dart`, `notifications_page.dart`, `profile_page.dart`, `settings_page.dart`, `.gitattributes`), 테스트·도구 3, candidate JSON 1, wiki 9. `day_target_card.dart`와 알림 모델을 두 기능이 함께 건드려 기계적 해소가 아니다. LAB 분기점(`4b6e8dd7`)이 통합 분기점(`42e4ca4b`)보다 훨씬 오래됐다.

권고 순서: ① 통합 브랜치에서 C-1 6건 수정 → ② 통합 브랜치를 main에 병합(충돌 0) → ③ 내신 LAB은 main 재기반 후 별도 병합. ③을 APP92에 끼워 넣지 않는다.

**H. 운영 SQL 적용 순서 및 주의사항**

두 패키지는 서로 독립이며 순서 제약이 없다. 각 패키지 내부 순서는 지켜야 한다.

급식: `precheck.sql`(읽기) → `apply.sql` → `notifications.sql`(+`notifications_consumers_before.sql`/`notifications_consumers.sql`) → **`deployment_guard.sql`(읽기 전용 게이트)** → meal-media Edge·worker 배포 → `postcheck.sql` → `activate.sql`(마지막, 실계정 QA 승인 후).

- `deployment_guard.sql`은 12-12에 내가 P2로 지적한 "worker를 apply.sql보다 먼저 배포하면 탈퇴가 전면 실패" 문제를 **해소한다.** apply/notifications 설치, 비공개 `meal-photos` 버킷 계약, restrictive Storage 정책, 커뮤니티 비활성, 학교 알림 트리거, RLS·권한 계약을 모두 검사하고 하나라도 어긋나면 예외로 배포를 막는다. 예외가 나면 Edge/worker 배포를 중단한다.
- `activate.sql`은 `enabled`·`notifications_enabled`를 동시에 켠다. 앱 컴파일 플래그는 별도로 OFF 유지가 가능하다.

달력 계정 동기화: `calendar-sync-preflight.sql`(읽기) → `calendar-sync-install.sql` → `calendar-sync-postflight.sql`(읽기).

- `calendar-sync-install.sql`은 `public.my_home_configuration()`과 `public.save_my_home_configuration(jsonb,bigint)`의 **md5 preimage를 고정 검사**한다. 운영 정의가 조금이라도 다르면 `HOME_RPC_PREIMAGE_CHANGED`로 중단된다. 선행 preflight로 해시를 먼저 확인한다.
- **재실행 불가.** 1회 적용 후 다시 돌리면 교체된 함수의 md5가 달라 같은 예외가 나고, `add column`도 실패한다. 재설치가 필요하면 `calendar-sync-rollback.sql`을 먼저 적용한다.
- 신규 테이블·신규 공개 RPC 생성 0. 기존 `home_configuration_revisions`에 nullable jsonb 1열 추가 및 기존 Home RPC 2개 교체뿐이다. 기존 입시 일정 DB를 중복 구축하지 않는다.

**I. APP92 권장 출시 범위**

**급식 자랑 + D-Day 통합 달력.** 내신 LAB 제외. 근거: 통합 브랜치가 이미 두 기능을 담고 main과 충돌 0인 반면 LAB은 20파일 충돌에 분기점이 오래됐고, AI API 401이 미해결이다. 통합 프리미엄 출시 HOLD 유지, 셀티 합격 가능성 예측은 추후. 최종 결정은 Owner.

**J. Codex가 수행해야 할 최종 잔여 작업**

1. C-1 테스트 6건 수정 후 `flutter test` 녹색 확인.
2. F-1 급식 진입부 어포던스 조정.
3. 실기기·실계정 검증(K).
4. 통합 순서 G의 ①②.

**K. 미검증 항목 (NOT_TESTED)**

실제 Supabase 호스티드 환경 전반(모든 SQL·Edge 검증은 격리 cluster와 합성 loopback gateway 기준), 실기기 카메라·HEIC 업로드, 실계정 2기기 달력 동기화, 실제 탈퇴 worker 실행, APP92 빌드·스토어 제출. AI API HTTP 401은 미검증이 아니라 **미해결**로 구분한다. 격리 환경 PASS를 운영 검증 PASS로 해석하지 않는다.

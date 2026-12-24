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
3. `deployment_guard.sql`을 통과한 뒤 `deploy_functions.py --owner-approved-deploy`로 meal-media Edge와 **아래 v39 기반 별도 worker 패키지** 배포. cleanup token은 서버 환경과 Vault `meal_media_cleanup_token`에 동일한 강한 값으로 Owner가 설정하고 소스/채팅에 남기지 않는다. `cleanup_schedule.sql`로15분 job 설치. 기존 삭제worker/알림 ACK cron·설정·secret은 그대로 유지한다. **급식 worktree의 account-deletion-worker 전체 디렉터리를 직접 배포하면 안 된다.**
4. `postcheck.sql`: RLS true/client direct grant false, bucket public=false, 두 gate false, narrow RPC grant/auth 검증, notification private SELECT=false·settings EXECUTE=true 확인. consumer 후보 hash는 list `e250a210c9f9802e28d9c2c1817d10da`, count `b3fb289df8b1802b3d0d6055ab5b3870`. 관리자 역할은 기존 admin_operator 계약 사용, 신규 임의 권한 부여 없음.
5. [2026-12-15 적용 절차](#app92-급식-운영-20261215)로 대체. 커뮤니티만 ON, 알림 OFF.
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
python3 "$MEAL_REPO/supabase/candidates/meal_community_20261212/deploy_functions.py" --worker-project "$MEAL_RUN/candidate" --owner-approved-deploy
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

이전 설치 이력(재실행 금지). Owner 실행 순서: `precheck.sql` → `apply.sql` → `notifications.sql` → meal-media 및 검증된 v39 storage-only worker 패키지 배포·secret설정 → `cleanup_schedule.sql` → `postcheck.sql` → 승인된 통제 QA 창에서 `activate.sql` → 실제기기/계정 검증 → 출시 flagON·서명/Store 절차. 전용 project확인·드리프트중지·비밀값비기록 원칙 유지. 오류 시 `disable.sql`, 사용데이터가 있으면 삭제rollback 금지. 빈설치만 `notifications_rollback.sql` → `rollback.sql`. 각 파일/정확한 명령·예상hash·복구 조건은 위 기존 절차에 모두 있다.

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

### Immediate publication and post-publication management — 20261212

Owner 통합 실행 지시서(2026-12-12)는 기존 사전 승인 결정을 대체한다. 업로드 완료·서버 검증·원자적 등록 후 정상 글과 수정은 즉시 공개한다. 내부 pending은 미완료 상태이며 관리자 승인 대기 UX가 아니다. hidden은 작성자 수정으로 해제되지 않고 관리자 복구만 허용한다. 학교 알림은 최초 등록 시 한 번만 발생하며 수정/복구는 재발송하지 않는다. 기존 신고·차단·필터·동의·탈퇴·권한·감사 기록을 보존한다. 관리자 역할은 게시글 조회/검색/학교 필터/숨김/복구/삭제 및 신고 사후 처리이다.

공통 원칙: 상식적이고 단순·직관·정확·가독성 높은 사용자 경험. Backend는 정교하게, Frontend는 단순하게, 운영은 효율적으로. 검증된 구현 재사용, 수동 업무 최소화, 과잉 설계와 중복 전체 리뷰 금지. 내신/수능/논술 LAB와 향후 개발에도 동일 적용한다.

변경 전 preservation 검토: (1) 작성/수정 시각과 운영자 조치 audit를 구분한다. (2) 기존 학교/닉네임 snapshot과 계정 주체를 보존한다. (3) 본문 수정은 기존 UGC 정정 계약이고 학습 이력에 해당하지 않으며 hidden을 유지한다; 기존에 수집하지 않은 본문 이력은 새로 수집하지 않는다. (4) canonical auth user ID 유지, 전학으로 과거 글의 주체/학교 snapshot을 덮어쓰지 않는다. (5) 커뮤니티 UGC이며 학습/진로 판단/입시 결과로 해석하지 않는다. (6) 기존 동의·최소수집·관리자 권한·탈퇴 삭제 계약 유지; 새 개인정보 수집 없음. (7) 좋아요/댓글 집계는 원본 활동에서 파생하며 학업 사실로 저장하지 않는다.

구현/검증 진행 중. production/main integration/store는 Owner 승인 전 적용하지 않는다. 기존 58008f25 및 b5a1ebff 검증은 역사적 결과이며 변경 후 검증과 구분한다.

#### Independent review disposition

Completed Claude review source `b5a1ebff` ([review record](https://github.com/LC3808/legendstudy-app/blob/b5a1ebff/wiki/roadmap-monetization-and-in-app-learning.md#independent-pre-release-review--20261212)): historical SQL161, Flutter2898 PASS/9 SKIP, meal63, analyze clean; P0 1/P1 0/P2 1/P3 5, PASS WITH FIXES. No new independent full review. The prior manual-approval recommendation is superseded by the Owner policy above.

- P0 fixed: visible always boolean; defensive guards and completed-photo predicate; guest hidden/pending/unready detail/comments/image denied; actual local HTTP handler never fetches Storage bytes on denial. Admin explicit moderation preserves existing access.
- P2 fixed: `deployment_guard.sql` raises on absent core/notifications/private bucket/restrictive policy/RLS or active gates. `deploy_functions.py` verifies package and v39-preserving worker files, executes that DB guard, and only then runs deployments. No runtime worker replacement from stale repository sources.
- P3 #1 PNG size/no-store repeat costs: deferred, retain privacy and proportional limits. #2 popular-sort correlated count cost: deferred, retain latest/popular behavior. #3 missing/nonboolean like values now rejected (also comment-like/block). #4 historic blocked-user likes remain in aggregate counts: existing semantics retained; blocked actors still cannot access/write. #5 date-scoped school reapproval notification: eliminated by first-registration-only trigger and post-scoped dedupe key; restore/edit do not dispatch.

2026-12-12 UGC requirement recheck: [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content) requires objectionable-content filtering, reporting/timely response, blocking and published contact; [Google Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) requires acceptance before upload, prohibited-content terms and effective ongoing reporting/blocking/moderation. Neither requires universal manual preapproval or a specific AI image service. Existing server text filter/terms-before-upload, report/block, admin hide/delete/restrict/audit and in-app operator inquiry remain. Images are not AI safety-scanned; prohibited photos require effective operational handling. Store acceptance and hosted operator/report end-to-end remain unverified until release QA.

#### Immediate-publication validation and executable rollout

Changed SQL: core78 + block48 + notification44 = **170 PASS**. Rollout7 PASS. Guest/real-local-HTTP19 PASS (synthetic Auth/Storage gateway backed by real local PostgreSQL; not hosted evidence). Deployment guard8 PASS, including no deploy subprocess after guard failure. Flutter focused53 PASS; final affected UI12 PASS with rendered synthetic banner; direct Dart analyze2files and Deno Edge typecheck PASS. Flutter analyze wrapper hit existing Unicode-path FormatException; direct Dart analyzer passed. Existing baseline tests remain historical evidence, not automatically recertified.

Actual Flutter screenshots: [post management](assets/meal-community-20261212/08-admin.png), [report handling](assets/meal-community-20261212/15-admin-reports.png). Synthetic fixture artwork/data is explicitly labelled. Prior unchanged feed/compose/detail screenshots remain in the same directory. No synthetic fixtures are referenced by the production entrypoint.

Executable package (run from selected product/integration checkout; SQL editor may execute the identical complete files):

```sh
MEAL_PACKAGE=supabase/candidates/meal_community_20261212
python3 "$MEAL_PACKAGE/verify_package.py"
# Read-only preflight; STOP on unexpected schema/consumer hashes.
supabase db query --linked --project-ref stlhijzpjfgwwdgunlsd --file "$MEAL_PACKAGE/precheck.sql"
# ONLY after Owner approval of the exact manifest:
supabase db query --linked --project-ref stlhijzpjfgwwdgunlsd --file "$MEAL_PACKAGE/apply.sql"
supabase db query --linked --project-ref stlhijzpjfgwwdgunlsd --file "$MEAL_PACKAGE/notifications.sql"
# Prepare fresh v39 source with the existing download/prepare commands above.
python3 "$MEAL_PACKAGE/deploy_functions.py" --worker-project "$MEAL_RUN/candidate" --owner-approved-deploy
# Owner configures matching Edge MEAL_CLEANUP_TOKEN and Vault meal_media_cleanup_token securely.
supabase db query --linked --project-ref stlhijzpjfgwwdgunlsd --file "$MEAL_PACKAGE/cleanup_schedule.sql"
supabase db query --linked --project-ref stlhijzpjfgwwdgunlsd --file "$MEAL_PACKAGE/postcheck.sql"
# Only approved dedicated-account QA window; public app remains OFF until QA succeeds.
# 2026-12-15 운영 반영 완료. 이전 활성화 명령 재실행 금지.
# On failure: preserve all UGC and restore service safety.
supabase db query --linked --project-ref stlhijzpjfgwwdgunlsd --file "$MEAL_PACKAGE/disable.sql"
```

The activation and failure-disable lines are separate decision steps, not an unattended batch. Verify current worker download again after deploy using `prepare_worker.py after`. Unused-only removal remains notifications_rollback → rollback; live-data removal is refused. `package-manifest.json` identifies all31 deployment/test/source/config files by SHA256 and length; `verify_package.py` stops drift before deployment. Source hashes do not certify a production installation.

Hosted QA pending after approval: dedicated A/B/admin real Auth/JWT; guest/private Storage HTTP; normal upload/immediate create/edit, interrupted upload/retry/HEIC and camera on both OS; comments/likes; post search/hide/author-edit/restore/delete/report/restriction; bilateral block and inbox preferences/self suppression; account deletion/v39 ACK/objects cleanup; OFF/recovery and APP91 smoke. Device/hosted results remain NOT_TESTED. Operating report response and contact delivery must be confirmed in the same window. OS push, replies/follow/DM, separate ranking/badges, AI image scanning and large-scale storage optimization are deferred, not this release's blockers.

#### Latest-main integration candidate — 20261212

Product source [`23de56ca1a744b27773d67f7ea73c18fe935283d`](https://github.com/LC3808/legendstudy-app/commit/23de56ca1a744b27773d67f7ea73c18fe935283d); behavior fix `05bb428f`, latest commit adds config to manifest only. Official main baseline `fdf6046d9205e2b122a4add6ebe17ed39a3a2d7a` still has APP88 product ancestry while APP91 released source is `9d668c2d`. Integration worktree/branch `codex/meal-release-integration-20261212` applies APP91 runtime/test/operation source changes and the meal diff with three-way patches; no blind review-branch merge or old Wiki overwrite. Runtime paths lib/test/assets/iOS/Android/pubspec match product source byte-for-byte. Latest main English standalone recovery/signup deployment receipts/release checkers preserved byte-for-byte. Main Wiki and independent 내신 LAB checkout preserved. One existing grade-policy JSON fixture was restored from APP91 for regression; unrelated data dumps and old task Wikis excluded. Historical SQL fixtures/scripts included for APP91 regression are not new deployment instructions.

Integration **Flutter2898 PASS/9 SKIP**, meal ON + inbox/deletion **123 PASS**. Existing skips remain skipped, not claimed tested. Pinned Dart analyzer changed2files PASS and Edge Deno typecheck PASS; earlier Flutter wrapper Unicode parsing failure is tooling-only, not masked as a pass. Candidate product main integration is **APPROVAL_PENDING**, not merged or deployed.

Deployment manifest31files SHA256: `591a080c45ede824b51674c2f2d5c49d8c8460f5b531a1fa7cdf683f64afa291`. `verify_package.py` PASS. Prepared actual-v39 worker at `/private/tmp/meal-worker-immediate-candidate`: before/after11 SHA matches, only storage.ts changed, no deployment. The production metadata recheck still shows meal tables/settings/bucket absent; notification consumer and constraint hashes match expected preimage. This is metadata-only PASS_SCOPED.

Next Owner gates: approve exact integration candidate for main and this manifest for DB/Edge installation plus controlled QA; Owner/default SQL executor remains in control. After hosted QA, confirm Store latest uploaded build and final scope, then generate signed AAB/IPA/Archive. New production apply, main product merge and Store submit/release have not occurred.

Final integration source: [`5957b94aa5f9cd10376c46077b6eae0e9d940847`](https://github.com/LC3808/legendstudy-app/commit/5957b94aa5f9cd10376c46077b6eae0e9d940847), pushed on `codex/meal-release-integration-20261212`. **Not merged to main.** Deployment ZIP: `/Users/woojinchang/.codex/worktrees/meal-release-integration/레전드스터디 앱/build/meal-release/LegendStudy_meal_23de56ca.zip`, 70,856 bytes, SHA256 `9e204d0931955d5b1c7cb9aa621f333a1e1f49edd4655457935e8e91eb00f575`. ZIP CRC and31 source hashes/11 prepared-worker hashes PASS. Contains `prepared-worker/` for the guarded deployment wrapper. No credentials included. SQL default executor is Owner; package availability is not execution approval.

Reviewable [draft PR #12](https://github.com/LC3808/legendstudy-app/pull/12) opened; no reviewer requested, no merge/deployment executed. Owner approval applies to this concrete integration candidate and the separately hashed deployment package.

Canonical-Wiki sync: latest integration head [`96da348b`](https://github.com/LC3808/legendstudy-app/commit/96da348b) incorporates official Wiki42e4ca4b into the candidate. Three Wiki conflicts were resolved using canonical main documents; product/test/asset/SQL/tool/data bytes remain identical to tested5957b94a. This is main→candidate documentation synchronization, not product merge into main. PR#12 remains draft/approval-pending.

### Consumer photo UI — 20261212

Owner 추가 지시를 적용해 UI/UX에 집중했다. 브랜드 blue 유지, 오늘/지난/내일 급식 제목 옆 진입 버튼 가시성·간격 보완. 전국/우리 학교+작은 정렬 메뉴, 내 게시글/설정은 더보기. 아바타·학교·상대 시간, 큰 사진/스와이프/장수/확대, 즉각적인 빨간 하트, 짧은 코멘트 순으로 카드 구성. 작성은 두 장 이상 썸네일·교체/삭제·하단 고정 게시 버튼, 실패 초안 유지·성공 피드 복귀. 댓글 아바타/본문 정렬·고정 입력창, 빈 피드는 첫 사진 CTA만 표시. 상세 복귀는 해당 글만 갱신해 스크롤 유지; 당겨 새로고침·추가 페이지 로딩 제공. 기존 UGC·차단·P0/P2·즉시공개·알림 계약 및 운영 패키지 변경0.

제품 [`cb0d634a`](https://github.com/LC3808/legendstudy-app/commit/cb0d634a29166fd874c07f060ccbb6b84f5c6738), 통합 후보 [`03246144`](https://github.com/LC3808/legendstudy-app/commit/03246144c6c30e73f5ccebd62016c264238d2b2c), [draft PR#12](https://github.com/LC3808/legendstudy-app/pull/12) 갱신. 변경 관련 Flutter126 PASS, 최종 사진 UI15 PASS, Dart3파일 Analyze PASS; backend manifest31파일 일치. 전체2898/9SKIP은 앞선 통합 검증 이력이며 이번에는 관련 변경분만 실행. main 제품 반영/운영배포0, APP91·내신 작업 보존.

실제 Flutter 렌더20장(360/390dp), 한빛·푸른·새봄 등 합성 학교/게시글과 image_gen으로 생성한 검수 전용 급식 사진2종 사용. 사진은 테스트 fixture에만 존재하며 제품 asset/운영 데이터가 아니다. [사진 생성 prompt·출처·PNG hash](https://github.com/LC3808/legendstudy-app/blob/03246144/tool/meal_review/evidence.json). 사진 디코딩 완료를 캡처 전에 검증했으며 gray placeholder 검수 아님. 키보드는300dp viewInsets로 위치/등록 동작 검증; 실제 OS 키보드·카메라/HEIC·hosted는 NOT_TESTED.

| 실제 화면 | 360dp | 390dp |
|---|---|---|
| 기존 급식/진입 | [화면](assets/meal-community-20261212/ui-360-entry.png) | [화면](assets/meal-community-20261212/ui-390-entry.png) |
| 전국 피드 | [화면](assets/meal-community-20261212/ui-360-national.png) | [화면](assets/meal-community-20261212/ui-390-national.png) |
| 우리 학교 | [화면](assets/meal-community-20261212/ui-360-school.png) | [화면](assets/meal-community-20261212/ui-390-school.png) |
| 게시글 작성 | [화면](assets/meal-community-20261212/ui-360-compose.png) | [화면](assets/meal-community-20261212/ui-390-compose.png) |
| 사진 스와이프 | [화면](assets/meal-community-20261212/ui-360-swipe.png) | [화면](assets/meal-community-20261212/ui-390-swipe.png) |
| 사진 확대 | [화면](assets/meal-community-20261212/ui-360-zoom.png) | [화면](assets/meal-community-20261212/ui-390-zoom.png) |
| 상세 | [화면](assets/meal-community-20261212/ui-360-detail.png) | [화면](assets/meal-community-20261212/ui-390-detail.png) |
| 댓글 | [화면](assets/meal-community-20261212/ui-360-comments.png) | [화면](assets/meal-community-20261212/ui-390-comments.png) |
| 키보드 인셋 | [화면](assets/meal-community-20261212/ui-360-keyboard.png) | [화면](assets/meal-community-20261212/ui-390-keyboard.png) |
| 빈 게시판 | [화면](assets/meal-community-20261212/ui-360-empty.png) | [화면](assets/meal-community-20261212/ui-390-empty.png) |


### Inline account profile — 20261212

Owner 결정: 급식 전용 프로필 없이 기존 계정 닉네임·학교를 재사용한다. 게시글/댓글 작성 때만 누락된 항목을 하나의 Bottom Sheet에서 설정하고 원래 작업을 이어간다. 열람·좋아요 및 기존 로그인 정책은 유지한다. 이메일/이메일 아이디/실명/UUID를 닉네임 대체값으로 사용하지 않는다. 현재 닉네임을 기존 게시글·댓글에 표시하되 작성 당시 학교는 보존한다.

IMPLEMENTED/TESTED: integration [`d94b0dc2`](https://github.com/LC3808/legendstudy-app/commit/d94b0dc2), feature `eb0c4dd5`; [draft PR #12](https://github.com/LC3808/legendstudy-app/pull/12). `meal_profile_sheet.dart`는 기존 `ProfileRepository`, `SchoolSearchPicker`, `nicknameValidationError`를 재사용한다. 사진·본문/댓글 입력을 보존하며 저장 실패 시 모달에서 재시도한다. 이미 설정된 항목은 요구하지 않고, 저장 직전 계정 정보를 재조회해 다른 설정 화면의 변경을 덮어쓰지 않는다. 계정 변경 시 작성 재개를 중단한다. 현재 프로필 변경은 열린 피드·상세 재조회와 연결한다.

공개 DTO는 profiles.display_name을 읽으며 없으면 중립적인 `사용자`만 표시한다. 비로그인 글/댓글 응답의 author_id는 null, 인증된 응답은 차단·관리자 처리에 필요한 ID만 유지한다. 이메일·실명 필드 추가 없음. 원본 nickname/school 스냅샷의 대량 UPDATE나 신규 프로필 테이블 없음. 보존 검토7항목: 작성 사실·시각 유지 / 기존 출처·ID 유지 / 스냅샷 손실 없음 / 기존 계정 FK 재사용 / 학습·성과 데이터 변경 없음 / 신규 개인정보 수집 없음 / 현재 닉네임은 표시용 파생 조회로 구분.

[공통 닉네임 정책](nickname-grapheme-phase3-20261114.md)을 그대로 사용: 신규·변경 1~20 grapheme, 변경 없는 과거 값 보존, 중복 허용. 12/12 운영 메타데이터 읽기에서 `nickname_private.validate_profile_name`의 길이·공백·제어문자 검증을 확인했다. 해당 트리거와 공통 클라이언트 검증에는 금칙어 필터가 없어 기존 필터가 있다고 주장하지 않는다. 별도 금칙어/중복 정책을 신설하지 않았으며 공통 금칙어 필터 부재는 GAP로 남긴다.

검증: Flutter **29 PASS**(새 모달6 + 기존 급식UI15 + 공통 닉네임8), 변경4파일 Dart analyze PASS, diff check PASS. SQL **175 PASS**(83 core +48 block +44 notification), 이번 추가5건은 글/댓글 현재 닉네임·학교 보존 및 비로그인 작성자 UUID/개인정보 필드 검증이다. 이전 전체/양OS 빌드 결과는 역사적 근거로 보존하며 이번 변경의 실행 결과로 대체하지 않는다. 실제 Flutter 360/390dp 및 300dp 키보드 inset 확인; 네이티브 OS 키보드/실제 Auth 저장은 NOT_TESTED. 검수 합성 사진·학교이며 실제 사용자 데이터가 아니다.

| 화면 | 360dp | 390dp |
|---|---|---|
| 닉네임+학교 모달 | [화면](assets/meal-community-20261212/profile-360-combined.png) | [화면](assets/meal-community-20261212/profile-390-combined.png) |
| 학교 선택·키보드 여유 공간 | [화면](assets/meal-community-20261212/profile-360-keyboard.png) | [화면](assets/meal-community-20261212/profile-390-keyboard.png) |

기존 운영 실행 순서·OFF/복구·P0/P2 보호는 유지한다. 갱신 manifest31 SHA256 `20a714ffb5f59346f0bca0605e973adfc9aab54a47db74a7ab67e861d600243a`, verify_package PASS. 최신 ZIP `/Users/woojinchang/.codex/worktrees/meal-release-integration/레전드스터디 앱/build/meal-release/LegendStudy_meal_d94b0dc2.zip`, 71,170 bytes, SHA256 `7fd4a6076a3befebd4f0c214f3d47d03ec23bd37538a268b15dc1652661a0aed`; CRC/31파일 SHA 검사 PASS. 이전23de56ca ZIP을 대체하며 prepared-worker는 기존 검증본을 유지한다. 운영 DB/배포 **DEPLOYMENT_PENDING**, 제품 main 통합 **APPROVAL_PENDING**, hosted Auth/Storage·실기기 QA **NOT_TESTED**. APP91·내신 LAB·뮤즐리 변경 없음. 다음 단계는 이 후보/패키지 승인 후 기존 전용 계정 QA 실행이다.


### Optional school welcome — 20261212

Owner 최신 지시 반영 IMPLEMENTED/TESTED: integration [`52cab1b9`](https://github.com/LC3808/legendstudy-app/commit/52cab1b9), feature `ca037153`, [draft PR12](https://github.com/LC3808/legendstudy-app/pull/12). 기존 홈 급식 조회·날짜 전환 유지, 제목 → 카메라 급식 자랑 → 학교 설정/학교명 순서로 배치하고 작은 화면·큰 글자는 줄바꿈한다. 홈 학교 선택의 기존 기능은 유지한다.

학교 없는 로그인 계정의 최초 급식 자랑 진입에 ‘우리 학교를 등록해 보세요!’ Bottom Sheet를 표시한다. 학교 설정하기는 기존 검색 모달을 열고 닉네임 없이 학교만 저장한 뒤 피드로 돌아온다. 나중에 하기/닫기는 전국 피드 열람을 유지한다. 우리 학교 탭에는 ‘우리 학교 급식 사진을 모아보세요.’와 설정 버튼을 표시하며 완료 후 학교 피드를 조회한다. 학교 저장은 기존 계정 정보와 연결되고 뒤에 열린 홈에도 즉시 반영된다. 글/댓글은 기존 결합 프로필 모달로 필요한 항목만 확인하며 초안을 보존한다. 로그인 없는 사용자는 자동 계정 안내를 받지 않고 열람 가능; 계정 학교 저장은 기존 로그인 정책을 따른다.

계정 최초1회는 기기 로컬 플래그가 아니다. 기존 `meal_private.notification_settings`에 비공개 단방향 `school_prompt_seen` bool을 추가하고 기존 설정 RPC의 `claim_school_prompt`가 원자적으로 최초 한 요청만 true를 반환한다. false 요청으로 재설정 불가, 호출자 계정만 처리, 기존 알림 ON/OFF 값 보존, 탈퇴 FK cascade 유지. 별도 테이블/API/프로필 인프라 없음. 선택형 안내 조회 실패는 전국 게시판 열람을 막지 않는다. 이는 미배포 candidate `notifications.sql` 변경이며 운영 적용 완료가 아니다.

보존 검토7항목: 안내 소비 여부는 현재 UX 설정 / 계정 FK·기존 updated_at 맥락 사용 / false→true 단방향이며 원본 학습·UGC 변경 없음 / 기존 사용자 identity 재사용 / Learning·Decision·Outcome 수집 아님 / 본인 전용 private 설정·탈퇴 삭제 / 분석·학습 원본으로 사용하지 않는 표시 설정. 과거 학교 스냅샷·현재 닉네임 정책과 금칙어 필터 GAP는 앞 절 유지.

검증: 관련 Flutter **80 PASS**, 기능 OFF 기존 급식 경로 **41 PASS**, 변경7파일 Dart analyze PASS, diff check PASS. SQL **181 PASS**(core83/block48/notification50): 이번6건은 최초/반복·동시 요청1회·다른 계정·재설정 금지·기존 알림값 보존이며 기존 탈퇴/차단 검증 포함. 실제 Flutter 360/390dp 화면10장 + 닉네임 단독 모달1장. 학교 설정 후 뒤에 열린 홈 갱신·나중에 하기 후 재진입·학교 탭 복귀 자동검증 PASS. 네이티브 OS 및 hosted Auth/Storage는 NOT_TESTED.

| 실제 Flutter 검수(합성 데이터) | 360dp | 390dp |
|---|---|---|
| 홈 학교 미설정 | [화면](assets/meal-community-20261212/school-360-home-missing.png) | [화면](assets/meal-community-20261212/school-390-home-missing.png) |
| 홈 학교 설정 완료 | [화면](assets/meal-community-20261212/school-360-home-set.png) | [화면](assets/meal-community-20261212/school-390-home-set.png) |
| 최초 학교 안내 | [화면](assets/meal-community-20261212/school-360-welcome.png) | [화면](assets/meal-community-20261212/school-390-welcome.png) |
| 우리 학교 미설정 | [화면](assets/meal-community-20261212/school-360-missing.png) | [화면](assets/meal-community-20261212/school-390-missing.png) |
| 학교 검색·선택 | [화면](assets/meal-community-20261212/school-360-search.png) | [화면](assets/meal-community-20261212/school-390-search.png) |

[닉네임 단독 설정 실제 화면](assets/meal-community-20261212/school-nickname-only.png). 신규 화면은 `tool/meal_review/evidence.json`에 SHA로 기록했다.

최신 배포 manifest31 SHA256 `b13980a951c53f300bb7e484bc67f94ba032ec9ccfb9f5050ad85879ce097f03`, verify_package PASS. ZIP `/Users/woojinchang/.codex/worktrees/meal-release-integration/레전드스터디 앱/build/meal-release/LegendStudy_meal_52cab1b9.zip`, 71,448 bytes, SHA256 `2128bde76a062d68e67614aeff9edeb4c8b4bfffb76b9347e58d09bdfd3eb31e`, CRC/31파일 SHA PASS. 이전d94b0dc2 ZIP을 대체하고 기존 실행 순서·prepared-worker·P0/P2·OFF/복구 절차 유지. 다음 단계는 이 후보/패키지 Owner 승인 후 기존 hosted QA. 제품 main 통합 APPROVAL_PENDING, 운영 적용·배포 DEPLOYMENT_PENDING. APP91·내신 LAB·뮤즐리 운영 변경 없음.

### APP92 integration review — 20261213

Owner 승인에 따라 Claude 독립 통합 리뷰(12-12 급식 단독, 12-13 APP92 통합) 결과를 공식 Wiki에 반영한다. 리뷰 과정에서 제품 코드 수정0·운영 DB 적용0·AI API 호출0·Codex 브랜치 변경0. 검토 대상은 통합 후보 `b99a5c6b`(급식+D-Day), 내신 LAB `06a5a395`(제품 tip `b887aed3`), main `a46fef28`. 환경은 격리 PostgreSQL 17.11(UTF-8, 운영 자원 미사용)과 Flutter 3.47.6/Dart 3.13.5다. 리뷰 기록 원본은 [리뷰 브랜치 `f699b785`](https://github.com/LC3808/legendstudy-app/blob/f699b785/wiki/roadmap-monetization-and-in-app-learning.md#app92-integration-review--20261213)에 있으며 이번 반영으로 Claude 리뷰 작업은 종료한다. 추가 리뷰·반복 검증은 수행하지 않는다.

**1. 급식 자랑 P0 — 해소 확인(과거 문제, 현재 미해결 아님).** 12-12 리뷰에서 `58008f25` 기준으로 보고한 P0(비로그인 상태에서 PostgreSQL 3값 논리로 `meal_private.visible()`가 NULL을 반환해 미승인·숨김 게시물이 노출되던 문제)는 **이미 수정되어 있다.** 12-13에 당시 재현 스크립트를 `b99a5c6b`에 그대로 재실행해 비로그인 feed·detail·comments·image 4경로가 전부 `NOT_FOUND`를 반환하고 `visible()`가 NULL이 아닌 false를 반환함을 확인했다. 위 741~743행의 기존 P0 fixed 기록과 일치한다. 12-12에 P3로 지적한 `value` 누락 무음 처리도 `INVALID_VALUE`로 수정됐다. 격리 SQL 스위트 재실행 결과 약 215 PASS(test_isolated 83·block_contract 48·notifications 50·rollout 7·deployment_guard 8·guest_http 19, verify_package 31파일).

**2. Worker 배포 순서 보호 장치 — 확인.** 12-12에 P2로 지적한 "meal-media Edge·worker를 `apply.sql`보다 먼저 배포하면 계정 탈퇴가 전면 실패" 위험은 신규 `deployment_guard.sql`이 해소한다. 읽기 전용 fail-closed 게이트로 apply/notifications 설치, 비공개 `meal-photos` 버킷 계약, restrictive Storage 정책, 커뮤니티 비활성 상태, 학교 알림 트리거, RLS·권한 계약을 검사하고 하나라도 어긋나면 예외로 중단시킨다. 격리 환경에서 8건 PASS.

**3. D-Day 통합 달력 UI/UX — 검토 종료.** 7열 탁상달력, 숫자 상단 방점, 날짜 선택 패널, 학교 일정 선택적 고정, 주요 일정 4개 후 더보기를 코드와 렌더 양쪽에서 확인했다. 요구 규칙 2건을 코드로 직접 검증했다. 방점 집합이 `rows`·`exams`·`pins` 합집합이므로 **고정 해제 후에도 방점이 유지**되고, 고정 경로는 `calendarPreferencesProvider.pin()`만 호출하므로 **학교 일정이 개인 D-Day(`day_targets`)를 복제하지 않는다.** 빈 상태 문구 2종(`등록된 일정이 없어요.`·`고정한 일정이 없어요.`)도 존재한다. 추가 UI 지적사항 없음.

**4. Flutter 전체 테스트 실패 6건 — 출시 전 수정 필요.** 통합 후보 `b99a5c6b`에서 `flutter test` 결과 **2,933 PASS / 9 skip / 6 FAIL, exit code 1**. `flutter analyze`는 No issues found. 둘 다 테스트측 결함이며 제품 동작 결함은 아니지만 릴리스 게이트가 RED이므로 APP92 빌드 전에 수정한다.

| 실패 | 파일 | 원인 |
| --- | --- | --- |
| 4건 | `test/widget_test.dart` ×2, `test/day7_school_test.dart` ×2 | `day_target_card.dart`의 Home 카드 제목이 `rep?.label ?? 'D-DAY'`에서 `'D-Day · 학교 일정'`으로 변경됐는데 `find.text('D-DAY')` 단언이 그대로다. `MEAL_COMMUNITY_ENABLED=true`로 재실행해도 동일 실패. |
| 2건 | `test/meal_profile_sheet_test.dart` | 신규 테스트가 피처 플래그를 가드하지 않아 기본(플래그 OFF) 실행에서 실패한다. `--dart-define=MEAL_COMMUNITY_ENABLED=true` 재실행 시 통과 확인. |

**5. 급식 자랑 진입 버튼 UX — 개선 권고.** [진입 화면](assets/meal-community-20261212/ui-390-entry.png)에서 `오늘 급식`(정적 제목 텍스트)과 `급식 자랑`(파란 채움 pill)이 한 줄에 놓여 세그먼트 탭처럼 읽힌다. 실제로는 `급식 자랑`이 `home_meal_card.dart`의 `_MealCommunityHeader` 안 `FilledButton.tonalIcon`이고 `/meals/community`로 이동하는 버튼이며, 아래 본문은 선택된 탭 내용이 아니라 오늘 급식이다. 같은 화면의 `급식 사진 자랑하기`(작성 화면 이동)와 이름도 인접하다. 이동 버튼임이 드러나게 조정하는 편이 낫다. 전면 재설계는 필요 없고 저비용이므로 출시 전 처리를 권고한다.

**6. 내신 LAB 통합 충돌 20파일 — APP92 미포함 근거.** 전용 scratch worktree에서 `--no-commit --no-ff` 머지 시뮬레이션을 수행하고 전부 abort했다(커밋·푸시0). `origin/main` → 통합 후보는 **충돌 0**, `codex/internal-lab-phase1-20261212` → 통합 후보는 **충돌 20파일**이다. 제품코드 7(`lib/app/router.dart`, `day_target_card.dart`, `notification_models.dart`, `notifications_page.dart`, `profile_page.dart`, `settings_page.dart`, `.gitattributes`), 테스트·도구 3, candidate JSON 1, wiki 9. `day_target_card.dart`와 알림 모델을 두 기능이 함께 변경해 기계적 해소가 아니며, LAB 분기점(`4b6e8dd7`)이 통합 분기점(`42e4ca4b`)보다 오래됐다. LAB의 AI API HTTP 401은 **미해결**로 구분한다(미검증 아님). 농어촌 토글은 `b887aed3`에서 제거되고 학년도→모집시기→전형 유형→세부 전형→모집단위 계층으로 교체된 것을 확인했다.

**7. 운영 SQL 재실행 주의사항.** 급식과 달력 두 패키지는 서로 독립이며 패키지 간 순서 제약은 없다. 패키지 내부 순서는 지킨다.

이전 설치 이력(재실행 금지). - 급식(**아직 운영 미적용**): `precheck.sql` → `apply.sql` → `notifications.sql`(+consumers) → `deployment_guard.sql`(읽기 전용 게이트) → meal-media Edge·worker 배포 → `postcheck.sql` → `activate.sql`(마지막). 게이트에서 예외가 발생하면 Edge/worker 배포를 중단한다. `activate.sql`은 `enabled`·`notifications_enabled`를 함께 켜던 과거 후보였으며 앱 컴파일 플래그는 별도로 OFF 유지가 가능하다.
- 달력 계정 동기화(**12/13 운영 적용 완료, postflight PASS**): `calendar-sync-install.sql`은 `my_home_configuration()`과 `save_my_home_configuration(jsonb,bigint)`의 md5 preimage를 고정 검사하므로 **이미 적용된 현재 상태에서 재실행하면 안 된다.** 교체된 함수의 md5가 달라 `HOME_RPC_PREIMAGE_CHANGED`로 중단되고 `add column`도 실패한다. 재설치가 필요하면 `calendar-sync-rollback.sql`을 먼저 적용한다. 이 패키지는 신규 테이블·신규 공개 RPC를 만들지 않고 기존 `home_configuration_revisions`에 nullable jsonb 1열 추가와 기존 Home RPC 2개 교체뿐이므로 기존 입시 일정 DB를 중복 구축하지 않는다.

**8. APP92 권장 출시 범위 — 급식 자랑 + D-Day 우선.** 통합 후보가 이미 두 기능을 담고 main과 충돌 0인 반면 내신 LAB은 20파일 충돌에 분기점이 오래됐고 AI API 401이 미해결이다. 따라서 **APP92 = 급식 자랑 + D-Day 통합 달력**, 내신 LAB은 main 재기반 후 별도 병합을 권고한다. 통합 프리미엄 출시 HOLD 유지, 셀티 합격 가능성 예측은 추후 개발. 내신 LAB 미완성을 이유로 급식·D-Day 출시를 지연시키지 않는다. 최종 출시 범위 결정은 Owner.

**9. 실제 운영 및 실기기 미검증 범위(NOT_TESTED).** 모든 SQL·Edge 검증은 격리 cluster와 합성 loopback gateway 기준이며 **격리 환경 PASS를 운영 검증 PASS로 해석하지 않는다.** 미검증: 실제 Supabase 호스티드 환경 전반, 실기기 카메라·HEIC 업로드, 실계정 2기기 달력 동기화, 실제 탈퇴 worker 실행, APP92 빌드·스토어 제출. 앞서 적은 대로 AI API 401은 미검증이 아니라 미해결이다.

### APP92 20261215

[제품 55d04e00](https://github.com/LC3808/legendstudy-app/commit/55d04e0070d99918772206839e5c6d6c26036640) · [Draft PR12](https://github.com/LC3808/legendstudy-app/pull/12) · [기존 리뷰](#app92-integration-review--20261213). 기존 6건 해소. D-Day 4건은 새 제목과 미설정 시 펼침·접힘을 확인하고 대표명·날짜·D-N·설정 검증을 유지했다. 급식 2건은 OFF에서 조회·학교 설정 유지 및 진입 숨김, ON에서 진입 버튼 노출과 활성 상태를 확인한다. 카메라 옆 문구에 이동 화살표를 추가했다. Flutter 합성 계정 렌더 [360dp 미설정](assets/meal-community-20261212/app92-school-360-home-missing.png) · [390dp 설정](assets/meal-community-20261212/app92-school-390-home-set.png).

기존 공통 닉네임 검증에서 급식 text_ok 기준으로 금칙어·연락처·링크를 안내한다. 급식 RPC가 작성·수정에도 검사하며 부적합한 과거 이름은 글·댓글·차단 목록에서 사용자로 표시한다. 작성 시 기존 시트에서 변경한다. 원본 일괄 수정이나 운영 프로필 트리거 교체 없음. 12/12 닉네임 GAP의 급식 공개 경로를 보완했다. 기존 이름·중복·20자 정책 유지. 사진 AI 검수 없음.

Flutter 3.47.6 기본 OFF 전체 2939 PASS / 기존 9 SKIP / 신규 SKIP 0 / FAIL 0. ON 급식·닉네임·대표 일정 111 PASS(전체와 별도). Flutter analyze PASS. 한글 경로의 분석 서버 JSON 오류로 동일 추적 Dart 소스와 설정·패키지 해석 파일을 영문 임시 경로에 복사해 확인했다. 격리 PG17 test_isolated 91 PASS. 새 닉네임 검증 8개 포함. 패키지 31파일 해시 PASS. 기존 P0/P2 결과 보존.

#### 운영 적용 순서와 중단 조건

12/15 LegendStudy stlhijzpjfgwwdgunlsd 읽기 전용 precheck PASS. PG17.6, migration 최신 20261212050511, meal_community 이름 이력 0. posts·user_blocks·meal_private·버킷 없음. 계정/관리자 함수·학교 캐시·프로필 4열 및 알림 제약 2개와 RPC 2개 해시 일치. meal-media 미배포. 운영 v39 탈퇴 Worker 새 다운로드 11개 원본과 storage.ts만 교체한 후보 11개가 각 manifest와 일치했다. 이번 운영 쓰기 0. [검증한 패키지](https://github.com/LC3808/legendstudy-app/tree/55d04e00/supabase/candidates/meal_community_20261212)만 사용한다.

1. Owner 승인 후 제품 checkout에서 verify_package.py와 precheck.sql 재확인. 변동 시 중단. apply.sql 전체(비공개 meal-photos PNG 5MiB·직접 접근 제한 포함) → notifications.sql 전체. 소비자 SQL 별도 중복 실행 금지. 두 플래그 OFF 확인.
2. deployment_guard.sql 통과 후에만 위 기존 prepare_worker.py 및 deploy_functions.py 절차로 meal-media → 탈퇴 Worker 배포. v39 변경 시 중단. 배포 후 다시 내려받아 after 해시 대조. 기존 Secret 유지. 신규 cleanup 전용 Edge MEAL_CLEANUP_TOKEN과 Vault meal_media_cleanup_token을 안전하게 일치시킨 뒤 cleanup_schedule.sql → postcheck.sql. 비공개 버킷·권한·두 플래그 OFF·15분 정리 확인.
3. 별도 승인된 NEIS 배포는 기존 v41 원본 보존 후 제품 루트에서 `supabase functions deploy neis --project-ref stlhijzpjfgwwdgunlsd --no-verify-jwt --use-api`. 기존 학교 검색·급식과 실제 월별 schedule 응답을 대조한다. 회귀 시 보존한 v41 소스로 복구한다.
4. [2026-12-15 적용 절차](#app92-급식-운영-20261215)로 대체. 커뮤니티만 ON, 알림 OFF.

[스토어·실기기 상태](app-release-89-preparation-20261125.md#app92-20261215). 내신 LAB 06a5a395 별도 보존. 소스 병합·프리미엄·셀티 작업 없음.

12/15 후속 승인 결과. [NEIS v42 운영 배포·공개 조회 확인](home-personalization-and-events.md#app92-20261215). 급식 DB 설치 승인, 55d04e00 패키지 31개와 운영 precheck 재확인 PASS. Owner SQL Editor에서 apply.sql 및 notifications.sql 실행 완료. 재실행 금지. 운영에서 공개 7개 테이블 RLS·직접 접근 차단, private 5개 기반 테이블, 비공개 사진 버킷·제한 정책 확인. 알림 트리거 6개, 제약 2개, 목록·미확인 함수 연동, 로그인 전용 설정 RPC 및 이벤트 직접 조회 차단 확인. 급식·알림 OFF. deployment_guard.sql PASS. CLI의 --linked 누락을 [800f75fd](https://github.com/LC3808/legendstudy-app/commit/800f75fd)에서 수정해 패키지 31파일과 Worker 전후 각 11파일 일치, 실제 운영 대상 배포 없이 wrapper GUARD PASS. 설치 SQL 변경 없음. 아래 후속 배포 전까지 두 기능은 OFF로 유지했다.

12/15 Owner 승인 후 800f75fd 배포 도구로 운영 프로젝트 stlhijzpjfgwwdgunlsd의 DB guard와 31개 패키지 해시 확인 후 meal-media v1 → account-deletion-worker v40 배포. 두 함수 ACTIVE, 기존 구성대로 verify_jwt=false. 미디어 index.ts·image.ts·deno.json 원본 일치, 탈퇴 v39 배포 전 및 v40 재다운로드 후 각 11개 해시 일치(storage.ts만 교체). 두 함수 GET 405 정상 거부. 실제 삭제나 업로드는 수행하지 않았다. enabled=false, notifications_enabled=false, 정리 대기 0. 당시 전용 키와 예약 작업 미설정. 이후 적용 결과는 아래에 기록했다. 실계정 업로드·탈퇴·사진 정리 NOT_TESTED. 검수 활성화 별도 승인.

#### 2026-12-15 급식 사진 자동 정리 운영 적용

Owner 5단계 승인. [기존 패키지](https://github.com/LC3808/legendstudy-app/tree/284021de/supabase/candidates/meal_community_20261212) 31파일 검사 통과. 기존 동명 키·동일 호출 작업 0건 확인 후 Vault meal_media_cleanup_token 신규 생성, Edge MEAL_CLEANUP_TOKEN 일치 확인. 기존 Edge Secret 38개 비교 일치. cleanup_schedule.sql 중복 방지 검사 후 meal-media-cleanup 1건만 등록(job 4, */15 * * * *). 기존 cron 3건 정의 비교 일치. postcheck.sql 실행, 공개 7표 RLS·직접 접근 제한, 비공개 버킷·게이트·알림 권한 확인. 급식 및 알림 OFF 유지. 신규 등록 SQL 재실행 금지.

- 수동 검증 KST 10:00. 동일 pg_net 호출 200 및 ok=true, 인증 누락 401. 자동 실행 건수에서 제외.
- 첫 자동 실행 KST 10:15. cron run 232703 succeeded, pg_net 92806 HTTP 200·ok=true·timeout 및 오류 없음. meal-media v2 Edge 호출 HTTP 200, 4014ms. 전후 사진 메타데이터·급식 버킷 객체·정리 대기열 모두 0건. 빈 대기열 성공, 운영 실사진 삭제·실패 주입 NOT_TESTED.
- 격리 PG17 합성 데이터 10 PASS. 일반·복원 가능한 숨김 게시물 연결 유지, 업로드 중 및 정확히 24시간인 미연결 사진 보존. 미연결 24시간 초과 또는 삭제 확정분만 두 경로 대기. 급식 버킷만 최대 100경로 처리, 성공 확인 전 큐 유지 및 다음 호출 재시도, 부분 확인·잔여 완료·타 버킷 보존 확인.
- Secret 설정 후 조회한 버전은 meal-media v2, NEIS v43, 탈퇴 Worker v41 모두 ACTIVE. 미디어 index.ts·image.ts 및 NEIS 2파일 소스 일치, 탈퇴 Worker 11파일 after 해시 일치. 기존 기능 재배포·APP91·D-Day DB 변경 없음. 중지 필요 시 해당 작업만 cron.unschedule('meal-media-cleanup') 대상으로 하며 다른 예약과 사용자 자료는 유지한다. 실계정·실기기 QA 및 공개는 별도 승인.

### APP92 실기기 정정

[2026-12-15 검수](app-release-89-preparation-20261125.md#app92-실기기-수정-20261215). 접힌 홈 배너와 펼친 주요 일정에 고정 항목 공통 적용. 급식 자랑과 알림은 OFF. 공개 전 실계정 UGC 검수와 별도 승인 필요.

## APP92 급식 운영 20261215

Owner 승인 후 서버 후보 ccbdcea7 운영 적용. 이전 설치·활성화 안내보다 본 절 우선. APP91 9d668c2d 및 배포 WEB b815269에는 학생용 게시판 진입이 없지만 API는 앱 버전이나 검수 계정에 한정되지 않는다. 전국·선택 학교 공개 피드와 댓글·사진은 비회원도 조회 가능. 내 학교·내 글은 로그인 필요. 쓰기는 계정 상태·약관·제재·행위별 학교/닉네임 조건, 운영 조치는 관리자 권한을 확인한다.

기존 OFF·빈 버킷·원격 함수 본문 확인 후 image_privacy.sql만 적용. image 응답은 id/post_id로 제한하고 권한 확인 후 Edge 내부에서만 저장 경로 조회. 기존 meal-media v2 → v3 ACTIVE, 두 소스 일치. activate.sql로 커뮤니티만 ON, 알림 OFF. 기존 설치 SQL·Worker·Secret·cron 재적용 없음. 이상 시 disable.sql로 중지하고 데이터 보존. [실기기와 출시 상태](app-release-89-preparation-20261125.md#app92-급식-운영-검수-20261215).

## APP92 급식 공개 정책 확정 20261215

[즉시 공개 결정](decisions.md#2026-12-15-급식-자랑-즉시-공개와-신고-처리)이 과거 사전 검수·신고자 자동 숨김 기록보다 우선한다. 사진·게시글 즉시 공개, 댓글·좋아요 즉시 반영. 신고는 관리자에게 접수되며 신고자 본인에게도 자동으로 숨기지 않는다. 운영자 확인 후 숨김·삭제하며 직접 차단한 사용자의 콘텐츠 제외, 신고, 필터, 접근 권한과 파일 검증은 유지한다. 최초 동의는 작성 화면에서 받는다. 서버 ON, 알림 OFF. [실제 검수와 배포](app-release-89-preparation-20261125.md#app92-급식-최종-20261215)

## 학원 구독 20261218

학생용 통합 프리미엄을 유지한다. [학원 교재](internal-lab-system-spec.md#학원-교재-확장-20261218)는 별도 기관 구독을 검토한다. 기관별 계정 좌석, 월간 문제 생성량, 추가 이용량 구매, 기관 문제은행 저장·활용과 PDF 교재 제작 권한을 구분한다. 개인 구독·개인 문제은행·논술 첨삭권·학생 자료 기여 포인트와 합산하거나 자동 대체하지 않는다.

향후 작업 영역별로 이용량을 예약하고 동일 요청의 성공분을 한 번만 확정한다. 실패·취소분은 해제하고 재시도 실비는 [관리자 분석](admin-integrated-analytics-task10.md#기관별-교재-지표-20261218)에 따로 남긴다. 가격·한도·좌석 수는 미정이다. 신규 결제 및 학원 구독 활성화 HOLD.

## 콘텐츠 파트너 보상 20261218

학원을 [구독 고객](#학원-구독-20261218)과 [기출 콘텐츠 파트너](internal-lab-system-spec.md#학원-콘텐츠-파트너-20261218) 두 관점에서 본다. 무료 공용 기출 정책을 유지한다. 구독 매출과 자료 확보 비용을 분리한다.

- 학생은 개인 기여 포인트를 유지한다. 학원은 문제 생성 크레딧, 구독료 할인, 무료 이용권을 검토한다. 개인 강사·교육기관의 별도 보상 기준과 보상량, 유효기간은 미정이다. 논술 첨삭권과 상호 전환하지 않는다.
- 파일 수로 지급하지 않는다. 검수로 인정한 최초 확보와 실질적 개선을 구별한다. 단순 중복·기관 전용 교재는 제외한다. 동일 기여의 중복 지급을 막고 철회·취소 시 기존 이력에 조정 근거를 연결한다.
- [확보 비용과 보상](admin-integrated-analytics-task10.md#기출-확보-현황-20261218)을 검토한 뒤 조건을 결정한다. 실제 지급·구독 활성화 HOLD.

## 급식 사진과 키보드 20261218

[제품 수정 14f9eeb2](https://github.com/LC3808/legendstudy-app/commit/14f9eeb2). APP93 74326bb0에 해당 패치만 적용 가능함을 git apply --cached --check로 확인했다. 제품 main 병합·빌드·배포 없음.

- 촬영과 앨범 선택 모두 PNG 재인코딩 후 5 MiB를 넘으면 선택이 실패할 수 있었다. 1600px 이내 변환 뒤 4 MiB를 넘는 고해상도 사진은 원본에서 약 120만 화소로 재조정한다. 서버 제한과 메타데이터 제거는 유지한다. 사진 선택 단계 오류 안내를 구분했다.
- 작성·수정 시 글상자 아래에 게시 버튼을 놓고 최초 동의 안내는 버튼 앞에 유지한다. APP92의 완료 키는 [APP96 대학 심볼·급식 입력](app-release-89-preparation-20261125.md#app96-대학-심볼과-급식-입력-20261224) 후보에서 줄바꿈으로 변경했다. 작성·수정 화면 상단 내리기 버튼, 바깥 터치, 드래그, 게시·저장 및 화면 이탈 시 키보드를 닫는다. 여러 줄 저장은 서버 적용 전까지 보류한다.
- Flutter 20 PASS. 합성 JPEG 3846×3024, 큰 PNG, 키보드 여백과 게시 실패 시 초안 보존 포함. 대상 Dart analyze PASS. flutter analyze는 분석 서버 JSON 파싱 오류로 미완료. 사용자 원본 원인 확정과 iPhone 실제 촬영·앨범·게시·열람은 NOT_TESTED.


## 1.0.12 후보 20261218

급식 사진과 키보드 수정 14f9eeb2를 e29c59a0로 통합했다. 서버 제한과 게시 정책은 그대로 유지한다. [검증 범위](app-release-89-preparation-20261125.md#1012-94-20261218).

게시하기 버튼은 공통 FilledButton 여백과 최소 높이 48dp를 적용한다. [실기기 결과](app-release-89-preparation-20261125.md#94-게시-버튼-수정-및-iphone-검수-20261218).

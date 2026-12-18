# TASK10 — 관리자 통합 분석·품질 검수

## 범위와 보존 검토

Owner 2026-11-01 지시. TASK09-B 베타 브랜치 및 TEST Preview를 보존하고 별도 `codex/admin-analytics-task10-20261101`에서 작업한다. 운영 적용은 별도 승인 대상이다.

[장기 데이터 전략](longitudinal-learning-admissions-data-strategy.md)의 일곱 질문:

1. 발생 시각과 기록 시각을 구분한다. 집계 기간은 KST, 품질 정정은 새로운 판단으로 기록한다.
2. 평가 당시 원본·Package digest·학생 답안·기존 피드백은 불변이다. 집계 UI가 원장을 수정하지 않는다.
3. 기존 판정/만족도를 새 점수로 UPDATE하거나 환산하지 않는다. 신규 계약은 기존 행과 구분하고 정정 이력을 보존한다.
4. 기존 auth.users/평가 run·question 및 feedback_id를 사용한다. 별도 사용자 원장이나 행동 수집 체계를 만들지 않는다.
5. 학습 사실, 운영자의 품질 판단, 학생 만족도는 서로 다른 사실이다. 만족도는 평가 점수나 입시 결과가 아니다.
6. 기존 관리자 권한과 사용자 소유권을 유지한다. 답안·OCR·위치 원문을 Analytics로 전송하지 않는다. 원장 보존 정책을 이번 작업에서 확대하지 않는다.
7. 출처·DTO 버전·통화·시간 범위·미연결/미상 여부를 표시한다. GA4 방문자와 서버 활성 학습자를 구분한다.

## 현재 구현

WEB 기존 `/admin/analytics/` placeholder를 기존 Analytics v1 RPC 소비자로 연결한다. 기존 AdminSurface/AdminGate, 공식 admin_operator/account_allowed 계약을 재사용한다. KST 기간 400일 제한, 로딩/오류/미설치/실제 0/UNKNOWN 구분, 계정 전환 시 이전 결과 제거. 비용은 ACTUAL·ESTIMATED·UNKNOWN, 매출은 LIVE·KRW payment_orders 범위와 Credit 예약 해제/환불을 분리한다.

품질 `/ql/`, 실제 답안 `/owner-review/essay/`, 베타·피드백·모니터링 기존 페이지로 연결한다. 새 대시보드/이벤트 원장을 만들지 않는다.

## 확인된 계약 차이와 남은 작업

- GA4 서버 보고서 인증/속성 연결 및 실수신 미확인. 스크린샷 수치는 Fixture나 운영 KPI로 복제하지 않는다.
- 기존 HQP는 legacy essay_evaluations 참조 및 판정형 rubric이며 현대 exam run/question과 직접 호환되지 않는다. 6개 1~5점은 기존 판정을 환산하지 않고 승인 후보 확장이 필요하다.
- 기존 피드백은 helpful/unhelpful 이진값이다. 1~5점 평균을 이진값에서 생성하지 않는다.
- 현재 대학별 집계는 legacy 문항 세션과 exam 회차를 함께 집계하므로 고유 사용자 순위로 이름을 바꾸지 않는다.
- 퍼널은 가입 코호트의 이후 전체 기간 단계별 도달 수이다. 익명→가입 연결 및 순차 퍼널이 아니므로 단계 전환율을 임의 생성하지 않는다.

## 검증 기록

단계별 진행: Phase A 기존 화면 연결 구현, Phase B GA4 연결 대기, Phase C 6개 수치 검수 미구현, Phase D WEB 선택형 만족도/SQL 후보 구현·APP 미구현, Phase E 기존 집계 표시만 구현. TASK10 전체 완료 또는 출시 준비 완료가 아니다.

WEB `37850ec`: 전체 1492 PASS / 4 SKIP (208 files PASS / 3 SKIP), TypeScript PASS, Production Build PASS, Lint 0 errors / 기존 5 warnings. 신규 analytics/feedback 계약 17 PASS. 실브라우저 반응형·실계정 DB 수신·모달 실기기·GA4 Data API 수신은 NOT_TESTED/BLOCKED로 남긴다. Flutter 소스 변경 없음; 이번 단계 Flutter 테스트 미실행.

격리 PostgreSQL localhost:55439 `task10_feedback_atomic`: TASK05 fixture/base → 만족도 확장 단일 transaction → 신규/기존 계약 테스트 → ACL postcheck → rollback → 기존 계약 재검증 PASS. Auth/admin stub 기반이며 운영 권한 인증 PASS로 간주하지 않는다. authenticated만 execute, anon/service_role 차단, SECURITY DEFINER 및 빈 search_path 확인. 테스트 데이터는 synthetic이고 운영 데이터와 무관하다.

운영 DB/Worker/Provider/Credit/History 및 TASK09 Preview 변경 없음. APP 기존 build33 유지; 신규 빌드/배포 없음.

## GA4 두 속성 조회 — Owner 결정 및 확인 (2026-11-01)

Owner는 기존 레전드스터디닷컴과 LAB 전용 GA4를 모두 조회하도록 확정했다. 기존 속성 데이터·설정은 보존하며, LAB 속성이 있으면 재사용한다. 연결 작업은 베타 출시의 선행 조건이 아니다.

읽기 전용 Chrome 확인: `레전드장` 계정 **47366112**, `레전드스터디닷컴 - GA4` 속성 **396674471**. 현재 계정 목록 및 접근 가능한 속성 검색에서 `LAB`, `LegendStudy`는 결과가 없고 `레전드`는 기존 속성만 표시됐다. 이는 현재 로그인 계정에서 LAB 속성이 발견되지 않았다는 뜻이며, 다른 계정/권한 아래 속성이 없다는 증거는 아니다. 속성/스트림/권한/태그를 생성하거나 수정하지 않았다.

### 연결 절차 (Owner 또는 해당 GA4 관리자)

1. LAB 소유 계정의 GA4 관리 → 속성 세부정보에서 숫자형 **속성 ID**를 확인한다. `G-...` 측정 ID, Firebase 프로젝트 ID와 다르다. 기존 속성은 `396674471`; LAB ID는 아직 미확인이다.
2. LAB 속성이 다른 계정에 존재한다면 기존 속성을 재사용하고 읽기 접근을 부여한다. 모든 소유 계정에서도 없다면 **신규 LAB 속성 생성 승인**이 필요하다. 생성 후보는 보고 시간대 Asia/Seoul, 통화 KRW; 기존 속성 설정은 변경하지 않는다. 웹 스트림과 기존 Firebase 프로젝트의 앱 연결 여부를 먼저 확인한다.
3. 승인된 서버 실행 환경의 Google Cloud 프로젝트에서 Analytics Data API를 활성화하고 전용 서비스 계정을 사용한다. 두 GA4 속성 각각의 관리 → 속성 액세스 관리에서 해당 서비스 계정 이메일에 **Viewer(뷰어)** 권한만 부여한다. 실제 보고서 조회에는 `analytics.readonly` 범위를 사용한다. 사용자 브라우저 로그인 성공은 서버 읽기 연결 완료가 아니다.
4. 서버 비밀 저장소에 자격 증명을 보관한다. 비밀 키 JSON/토큰을 채팅·Git·NEXT_PUBLIC 환경변수·Flutter define에 넣지 않는다. 가능하면 실행 환경의 단기 자격 증명을 사용한다. 숫자 속성 ID는 서버 허용 목록으로 고정하고 클라이언트가 임의 속성을 질의하게 하지 않는다.
5. 기존 관리자 권한 검증을 통과한 요청만 서버 보고서 어댑터로 전달한다. 현재 WEB은 static export이므로 브라우저에 Data API 비밀을 추가하지 않는다. 서버 어댑터 배포는 별도 운영 승인 대상이다.
6. 각 속성의 연결 시험(runReport)과 실시간 조회(runRealtimeReport)를 별도로 검증한다. 권한 실패/미연결/빈 결과/집계 지연을 구분한다. GA4 화면 열람은 이 어댑터의 실수신 PASS가 아니다.

### 지표와 연결 경계

- 기존 사이트: 방문·페이지뷰·검색/게시글·실제 배너 노출/클릭·LAB/스토어 이동. 배너 이벤트가 없으면 노출·CTR은 NOT_AVAILABLE.
- LAB: 방문·행동·유지율은 GA4, 실제 평가 완료·Credit·결제 매출은 기존 PostgreSQL 원장을 기준으로 한다.
- 두 독립 속성의 사용자 수를 더해 고유 방문자로 표시하지 않는다. 익명 방문→가입 연결이 없으면 연결 불가 구간을 명시한다. UTM/외부 이동 클릭과 실제 가입·설치는 서로 다른 사실이다.
- Google cross-domain 측정은 동일 웹 스트림/태그 ID를 사용하는 도메인 간 측정이다. 두 독립 속성 조회만으로 자동 연결되지 않는다. 기존 데이터를 보존하는 측정 설계와 Owner 승인 후 설정한다. 현재 교차 서비스 퍼널 및 앱 설치 완료는 미검증이다.
- APP/WEB 기존 Analytics v1 이벤트 수집을 재사용한다. 새로운 행동 이벤트 원장을 만들지 않는다.

공식 참고: [Data API 시작](https://developers.google.com/analytics/devguides/reporting/data/v1/quickstart), [속성·스트림 설정](https://support.google.com/analytics/answer/9304153?hl=en), [교차 도메인 측정](https://support.google.com/analytics/answer/10071811?hl=en).


## 만족도 확장 후보와 복구

[SQL 후보](../supabase/candidates/analytics_quality_task10/README.md). 기존 feedback 원장/context와 제출 RPC를 확장한다. 수치 1~5와 이진 만족도는 상호 배타적이고 과거 이진값을 점수로 환산하지 않는다. 사유 allowlist, 기존 평가 소유권, request hash 멱등성 및 계정별 lock/시간당 제한 유지. 관리자 보고서는 기존 공식 gate를 사용한다. 저평점 연결은 feedback_id를 통해 기존 관리자 결과 검수 RPC를 재사용할 계약이며 UI 드릴다운은 후속 작업이다.

WEB는 `NEXT_PUBLIC_ESSAY_SATISFACTION_V2_ENABLED` 기본 OFF. 별도 SQL 승인/검증 전 기존 binary UI 유지. 사용자가 버튼을 눌러야 모달이 열리고, 임의 자동 표시 없음. 새 rating과 기존 binary를 분리해 집계한다. 대학/시험/사유별 SQL 집계는 후보에 포함되지만 관리자 화면의 세부 표시 및 APP 모달은 남아 있다.

롤백: WEB 이전 artifact 또는 본 WEB 커밋 revert, 신규 flag OFF. SQL은 flag OFF 후 reviewed rollback.sql로 기존 submit 복원/report 접근 회수; 컬럼·제출 기록 보존. 이 문서는 운영 적용 승인이나 자동 실행 지시가 아니다. GA4 연결·품질 검수 추가 계약·만족도 활성화가 베타 TASK09의 선행 조건이 되지 않도록 별도 유지한다.

## TASK10 GA4 integration / pre-build readiness — 2026-11-01

### 결과와 범위

**PARTIAL / HOLD**. 기존 31개 행동 이벤트·14개 속성 allowlist를 재사용해 WEB 수집 bootstrap을 구현했다. 새 분석 원장·이벤트 체계·평가 엔진은 만들지 않았다. APP Firebase/Noop 및 관리자 원장 집계/품질 검수 연결은 기존 구현을 재사용한다. 운영 DB/Worker/배포·결제·Provider 호출 없음. 최종 native APP 빌드/스토어 제출도 실행하지 않았다. WEB production build는 로컬 컴파일 검증만 수행했다.

Owner의 LAB 운영 태그 미설치 설명을 기준으로 수집은 **미연결**로 취급한다. 기존 레전드스터디닷컴 속성 396674471은 읽기 화면에서 확인됐으나, 접근 가능한 계정의 LAB 속성은 확인되지 않았다. 모든 계정에 LAB 속성이 없다고 단정하지 않는다. 속성 ID는 웹 측정 ID(G-...)와 다르다. 저장소 설정 조사에서 LAB 측정 ID/활성 설정 및 APP Firebase 플랫폼 설정 파일을 찾지 못했다. 임의 ID나 Firebase 프로젝트를 생성하지 않았다.

### 구현과 보호

- WEB `src/lib/analytics/ga4.ts`: 허용 origin·경로 및 설정 검증 후 한 번만 SDK 로드. 자동 page_view를 끄고 pathname 전환으로 수동 page_view를 전송한다. StrictMode 동일 경로 중복은 막고 정상 재방문은 센다. page_view는 GA 표준 이벤트이며 v1 업무 이벤트 31개에 새 이름을 추가하지 않는다.
- `src/components/analytics-collection.tsx`, root layout: SPA 방문 연결. 기존 `client.ts`의 이벤트 이름/속성 필터를 그대로 사용한다. 전송 함수 예외 시 dedupe 키를 소진하지 않는다.
- URL query/hash, 동적 평가/문항 ID, 실제 document title은 전송하지 않는다. 알려진 public route만 사용하고 referrer는 허용된 도메인의 origin만 보낸다. 관리자·Owner 검수·인증 복구 경로는 수집하지 않는다. 광고 관련 consent는 denied, Google Signals/광고 개인화는 false다. 이 설정은 사용자 동의 관리 자체를 대체하지 않는다.
- 이미 gtag/GTM이 설치돼 있으면 소유권을 탈취하거나 두 번째 태그를 삽입하지 않는다. 기존 태그가 있는 환경은 별도 연결 검토가 필요하다. 로드 실패/설정 누락은 안전하게 전송을 중단하고 평가·로그인·결제 흐름을 막지 않는다.
- `admin-analytics.tsx`: LAB 수집 준비 상태와 기존 GA4 보고서 읽기 연결 상태를 분리한다. 설정 존재만으로 실제 수신 완료를 표시하지 않는다. 기존 KST 필터/RPC/권한/원장 수치/품질·피드백 링크를 유지한다.
- 기존 만족도 피드백은 Postgres 원장으로 집계한다. 31개 allowlist에 없는 만족도/배너 이벤트를 임의 추가하지 않는다. banner impression/설치 완료/연결되지 않은 유입은 측정 완료로 표시하지 않는다.

### WEB 설정 및 외부 작업

다음은 승인된 TEST 환경에서 사용할 설정이다. 실제 값은 저장소에 추가하지 않았다.

| 설정 | 요구 조건 |
|---|---|
| NEXT_PUBLIC_ANALYTICS_ENABLED | 명시적으로 true일 때만 수집 |
| NEXT_PUBLIC_GA4_MEASUREMENT_ID | 기존 LAB 웹 스트림의 실제 G-... ID |
| NEXT_PUBLIC_GA4_ALLOWED_ORIGINS | 허용 TEST origin 정확한 목록, 쉼표 구분; wildcard 불가 |
| NEXT_PUBLIC_GA4_PRIVACY_REVIEWED | 아래 Enhanced Measurement·동의/개인정보 검토가 끝난 뒤 true |

Next public 설정은 빌드 시 반영된다. 현재 기본은 비활성이다. 기존 legendstudy.com 스트림 ID를 LAB ID로 추정하거나 자동 복사하지 않는다.

**활성화 전:** GA 관리 → 해당 LAB 속성 → 데이터 스트림 → 웹 스트림에서 ID를 확인한다. 기존 LAB 속성이 있으면 재사용한다. 없으면 신규 속성/스트림 생성이 필요하다는 사실을 Owner에게 보고하고 별도 진행한다. 이 수동 계측과 중복되거나 개인정보가 포함될 수 있는 **Enhanced Measurement 전체를 해당 LAB 스트림에서 비활성화**하고 검토한다. `send_page_view:false`만으로 Enhanced Measurement 수집이 모두 중단되지 않는다. Google 문서: https://developers.google.com/analytics/devguides/collection/ga4/views 및 https://developers.google.com/analytics/devguides/collection/ga4/reference/config . 기존 본사이트 설정은 변경하지 않는다.

보고서 조회는 별도다. 기존 본사이트/LAB **숫자 속성 ID**, 각 속성의 승인된 서버 identity **Viewer 권한**, Analytics Data API 읽기 인증(`analytics.readonly`) 연결이 필요하다. 비밀 인증값은 브라우저 public env나 Git에 넣지 않는다. 정적 WEB에서 Data API 비밀키를 직접 사용하지 않는다. 서버 reporting adapter/배포는 별도 승인·연결 대기다. 크로스도메인·UTM/배너 실측은 실제 설정/수신 전까지 미검증이다.

APP은 기존 Firebase AnalyticsService/bootstrap을 유지한다. 필요한 플랫폼 Firebase 앱 등록 및 `GoogleService-Info.plist`/`google-services.json`(또는 기존 초기화 경로에 맞는 FirebaseOptions), 실제 Bundle/Application ID 일치, ANALYTICS_ENABLED 설정이 필요하다. 현재 미설정 Noop을 유지한다. 신규 프로젝트/최종 APP 빌드는 수행하지 않았다. pubspec 선언은 `0.1.0+1`, 기존 QA 버전은 override 기록을 따르며 build33 산출물을 교체하지 않았다.

### 검증 증거

| 검사 | 이번 실행 결과 |
|---|---|
| Flutter 3.47.6 analyze | PASS, 0 issues |
| Flutter 전체 test | 1306 PASS / 7 SKIP / 0 FAIL |
| APP/WEB Analytics 계약 검사 | PASS, 31 events / 14 params |
| WEB Node 22 TypeScript | PASS |
| WEB Node 22 production build | PASS, 로컬 컴파일만 |
| WEB Node 22 lint | 0 errors / 기존 5 warnings |
| WEB 전체 Vitest | 1509 PASS / 4 SKIP / 0 FAIL; 209 files PASS / 3 SKIP |
| Analytics/bootstrap/admin 집중 테스트 | 27 PASS: 설정/host/PII/중복/예외/권한/로그아웃/미설치 |
| 실제 GA4 DebugView/Realtime 및 Data API | NOT_TESTED, ID/권한 미연결 |
| Firebase 실수신·실기기·실계정 관리자 RPC | NOT_TESTED, 이번 자동 테스트와 구분 |
| 운영 데이터 전후 직접 대조 | NOT_TESTED; 운영 쓰기/평가 호출은 수행하지 않음 |

첫 pnpm 래퍼 실행은 Node24를 선택해 지원 버전 경고가 발생했다. Node22 바이너리로 TS/lint/build/전체 테스트를 다시 실행했다. 테스트 SKIP는 PASS로 계산하지 않았다. 기존 명시적 통합/외부 Fixture 게이트를 해제하지 않았다. 공지·베타 KST/한도·재첨삭·Credit·History·OCR·피드백·결제/관리자 권한 관련 기존 자동 회귀를 포함하지만 운영 E2E/실결제/실평가 증거를 대체하지 않는다.

### Owner 검수 및 다음 단계

1. 외부 설정 확보 전: TEST에서 GA SDK 요청이 없고 평가/로그인/공지·피드백 화면이 유지되는지 확인한다.
2. LAB 실제 스트림/Enhanced Measurement 및 개인정보 검토 후 TEST origin만 허용해 승인된 빌드에 설정한다.
3. 로그인/대학 선택/작성/저장된 결과 조회의 이벤트를 Realtime 또는 Tag Assistant/DebugView로 대조한다. 답안/OCR 원문·query·token·동적 ID가 전송되지 않는지 Network payload에서 확인한다. 테스트를 위해 실제 평가/결제를 호출하지 않는다.
4. 관리자에서 수집 준비와 보고서 조회를 각각 확인한다. 일반/비로그인 접근 차단, 계정 전환 데이터 제거를 실계정으로 확인한다.
5. Firebase 플랫폼 설정 후 APP 별도 검수 빌드 승인을 받는다. 양 플랫폼 수신 검증 전에는 연결 완료/출시 완료로 판정하지 않는다.

TASK01~09는 현재 코드/기존 보고서를 재사용했다. TEST Gateway·SQL 설치·계정/실기기 등 잔여 게이트는 [TASK09 현황](essay-shared-test-task09-20261101.md)과 [TASK07 판정](essay-beta-release-readiness-task07-20261101.md)을 유지한다. 이번 변경으로 베타 사용량, Credit, 결제, History, Worker, Analytics SQL을 변경하지 않았다. TASK10 원래 범위의 GA reporting/6항목 수치 품질평가/APP 5점 만족도 확장은 여전히 미완료이며 기존 데이터로 값을 추정하지 않는다.

롤백: 설정 활성화 전에는 SDK 미로드. 코드 문제 시 이번 WEB 커밋만 revert하고 재검증한다. 배포된 환경에서 향후 수집을 끄려면 public flag=false로 승인된 재빌드/배포가 필요하며, 브라우저 신규 로드부터 적용된다. DB 롤백은 필요 없다. 기존 본사이트 GA4와 Analytics 원장은 수정하지 않는다.

구현 기준: APP baseline `8f3279b782cbe3e80119ddb447d3b72ac29e7eca`, WEB baseline `37850ec1534ee93f974e42cd8061da7c99336a41`. WEB 수집/검증 커밋 `017ecd3` (TASK10 별도 브랜치). APP 이번 변경은 Wiki 현행화이며 native source 변경 없음. 최종 SHA/원격 일치는 handoff 시 Git에서 확인한다.


## 2026-12-12 사용자 확보 KPI 정의

[사용자 확보 우선 전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)의 **측정 정의 v1**. 이번에는 정의·재사용 경로만 기록하며 신규 수집/SDK/테이블/대시보드/운영 설정 배포0, 실제 KPI 숫자 산출0이다. 기존 APP AnalyticsEvents/usage_actions, WEB Analytics v1, 기존 관리자 보고 RPC와 운영 학습/채점 원장을 우선 재사용한다. 과거 구현/연결 기록을 현재 운영 수신 PASS로 확대하지 않는다.

공통 기준: Asia/Seoul의 일 경계, 확정 원천ID별 중복 제거, 시험용/운영자 검수 활동은 확인된 분류가 있는 경우만 제외하고 미분류 범위를 표기한다. APP/WEB 동일 auth identity가 검증된 범위만 교차플랫폼 고유 사용자로 합친다. 익명 GA4 방문자는 별도이며 두 속성 합계를 고유 회원으로 표시하지 않는다. DAU/WAU/MAU는 같은 활성 정의의1/7/30일 이동창이고 월력집계는 별도 이름을 쓴다. 백그라운드갱신/Worker/cron/재시도는 활성 사용자 행동에 포함하지 않는다.

활성 정의: 허용된 기존 foreground app/menu/resource 조회나 명시적 학습·채점·복습·확정성적·유효기여 행동이 실제 관측된 회원. 단순 로그인 성공만으로 학습 완료를 세지 않는다. 전체 행동 수신이 검증되지 않으면 기존 서버 사실로 산출 가능한 값은 **서버 활동 사용자**로 별도 표시하며 완전한 DAU로 이름을 바꾸지 않는다.

| 지표 | 분자·분모 및 중복 기준 | 기존 원천/현재 측정 한계 |
| --- | --- | --- |
| 신규 가입자 | 기간 중 최초 생성된 실제 회원의 고유 auth identity 수. 재로그인·재설치 제외; 가입과 인증완료 별도 | 기존 Auth/가입 원천; sign_up telemetry는 보조. 탈퇴 후 원천 소실 범위를 명시 |
| DAU / WAU / MAU | 위 동일 활성 정의로1/7/30일 내 고유 회원 수; 각서비스값과통합값분리 | Analytics v1/기존앱이벤트와 서버사실; 연결·수신확인 전 전체값 NOT_AVAILABLE |
| D1/D7/D30 Retention | KST가입일 cohort 중 정확히+n일에 활성인 회원 / 관측n일을완료한 cohort회원. rolling retention과구분 | 가입시각+일별활동 필요. 아직n일미경과는NOT_MATURE, 수집누락은NOT_AVAILABLE. 현재회원만으로삭제된분모를소급복원하지않음 |
| 최초 학습 완료율 | 가입 후7일 내 최초 학습완료한 회원 / 가입후7일관측완료회원 | 기존유효완료study session, 서버확정mock attempt, 정상완료essay run 중최초1회. 클릭·초안·실패·retry는완료아님;서로다른완료종류를사람단위dedup |
| 모의고사 채점 건수 | 기간 중 서버확정 attempt ID수. 같은attempt replay는1건, 실제재응시는새1건 | mock_exam_attempts/answers·기존성적원천. 입력수·RPC호출수와구분 |
| 오답노트 이용률 | 기간 중 조회가능오답을보유한회원 중 오답목록/상세를성공조회한고유회원 비율 | wrong_note_source는보유현황, review_events는상태변경뿐. 읽기조회 telemetry·기간별자격근거미확인 시NOT_AVAILABLE;상태변경수를전체조회로대체금지 |
| 내신 성적 등록률 | 기간 중 무료성적관리접근가능 활성회원 중 새확정성적을1건이상등록한회원 비율 | 기존내신확정transcript/revision계약 재사용. OCR초안/단순업로드 제외;운영연결 전NOT_AVAILABLE |
| 사용자별 누적 학습 기록 | 사용자별 유효공부시간/완료session수·채점attempt수·확정성적수·복습event수를각각표시 | 기존domain원장, 중복/무효/삭제정책반영. 시간·시험·복습을하나의가공총점으로합치지않음 |
| 시험지 기여 건수 | 기간 중 유효검수승인된 고유기여ID수 | 기존학교기출기여/검수계약. 제출/반려/중복/수정revision은별도,포인트발행량과구분.운영연결 전NOT_AVAILABLE |
| 학교별 활성 사용자 수 | 동일활성정의+동일창의 학교별고유회원. 학교미확인별도 | 기존NEIS식별·당시확인된소속context. 현재학교로과거학교를덮어쓰지않음. 소규모집단공개차단/권한을기존학교분석정책에연결 |

7일 최초완료창·exact-day retention·이동창은 재현을 위한 정의v1이며 기존 운영 보고RPC를 즉시 바꾸는 지시가 아니다. 기존 지표 정의가 다르면 별도버전으로 명시하고 과거값을 무통보 재해석하지 않는다. 목표 수치·성공 임계치는 현재 실측기준이 없으므로 미확정이다. 정의가 있어도 데이터가 없으면0이아닌NOT_AVAILABLE, 소스연결검증 미실행은NOT_TESTED, 실수신 후 관측0만0으로 표시한다.

운영 오답 원천/리뷰행을 Analytics raw event로 복제하지 않는다. 추가로 필요한 것은 오답 성공조회 및 무료기능노출의 최소 허용 이벤트 연결 여부 확인이며, 현재 출시를 막지 않는 후속이다. 답안·성적 원문·학교/학생 개인정보를 광고 Analytics로 보내지 않는다. 신규 권한·장기보관·데이터 공유 승인을 추정하지 않고 기존 [7개 보존 검토](longitudinal-learning-admissions-data-strategy.md#2026-12-12-사용자-확보와-최소-데이터)를 적용한다.

## 2026-12-15 회원 원장 실측

12/12 정의 v1 부분 관측. KST 12/15 오전 포함, 익명·관리자·삭제 계정 제외 보유 1,145. 회원별 유효 공부시간 포함 세션(모의고사 포함), 제출된 채점, reviewed 이벤트, 정상 학생 첨삭 완료를 발생일로 합쳐 서버 활동 1/7/30일 0/8/23명. 오늘 부분 집계. GA4와 연결하지 않으며 전체 회원 활성·재방문은 NOT_AVAILABLE. 결제·로그인만으로 활성 처리하지 않음. 검증된 첨삭 테스트 제외, 미분류 검수 활동과 탈퇴·삭제된 과거 이력 한계 있음.

| 기간 | 신규/직전 신규 | 학습 세션 건/명 | 채점 건/명 | D1 | D7 | D30 | 168시간 내 첫 학습 |
|---|---|---|---|---|---|---|---|
|7일|34/67|10/8|1/1|1/29|—|—|—|
|30일|434/707|53/22|15/4|4/429|0/394|—|11/395|
|90일|1144/1|125/51|35/7|13/1139|0/1104|0/671|41/1105|

기간 가입자 중 해당 일자가 끝난 회원만 exact-day 분모, — 미성숙. 최초 완료는 168시간 관측자 중 복습 제외 1회 이상. 세션과 채점 합산 금지. 학교는 기존 admin_study_by_school 현재 소속 공부 기록자 5명 이상만 표시, 당시 학교 기준 통합 활성 미확인. 보유 오답만으로 조회율 추정 금지. [GA4 실측과 변경분](app-usage-analytics-implementation-20261115.md#2026-12-15-앱-수신과-계측-확대).

APP 121ba3a1 supabase/candidates/admin_app_growth_20261215.sql. 운영 SELECT 본문만 실행, 격리 PostgreSQL 17 합성 데이터로 관리자 외 거부·기간 제한·중복·성숙 분모 PASS. 새 저장소 없음. 승인 후 SQL 적용, 관리자/일반 회원 권한 검증, WEB 배포 및 실제 조회 필요. 복구는 해당 함수만 제거. 운영 RPC 미설치, APP91·급식 OFF·기존 삭제/보존 정책 유지.

## APP92 운영 관리자 확인

2026-12-15 KST [운영 화면](https://lab.legendstudy.com/admin/data/app-usage/) 실측. 보유 회원 1,145명, 학습·채점·복습·첨삭 원장 기준 1·7·30일 활동 0·8·23명. 신규 7·30·90일 34·434·1,144명. 90일 가입 코호트 D1 13/1139, D7 0/1104, D30 0/671, 168시간 내 첫 학습 41/1105. 당일 진행 중이며 GA4 앱 인스턴스와 구분. [배포 근거](app-usage-analytics-implementation-20261115.md#app92-회원-집계-운영-배포).

## 2026-12-18 학생별 학습과 성적

[Student 360 운영 및 검증](admin-data-task11.md#학습성적-20261218). 7·30·90일·전체·지정 기간, 학교·학년·연도·과목, 가명 CSV 유형 필터. 학생 수와 기록 수 분리. 응시 전체·최초·최근·최고를 구분하고 국수 선택별 비교에서 홀짝은 합친다. 월별 이용, 시험 전 공부와 성적, 내신 동시 보유, 학교·학년 분포와 대학별 논술 평가를 관찰한다. 비교는 인과 추론이나 합격 예측에 사용하지 않는다.

## 집단 분석 20261218

[데이터별 조회와 검증](admin-data-task11.md#데이터별-조회-20261218). 공부시간 구간·과목·변화, 모의 동일 시험 국영수 완전 기록과 부분 기록, 내신 학점·단위 가중과 5/9등급제 분리, 대학·학과별 고유 학생을 필터 전체에서 비교한다. 최초·최근·최고, 직접·자동 구분. 범위 등급과 미등록은 평균에서 제외. KST 최근 7·30일과 기간 필터 교집합, 공부 중복 시간 제거. 5명 미만 평균·비율 비공개, 실제 목록 조회 유지. 내신 실자료 누적 후 학기 변화 재확인. 예측·인과 해석 금지.

## 기관별 교재 지표 20261218

[학원 구독](roadmap-monetization-and-in-app-learning.md#학원-구독-20261218) 도입 시 기존 통합 분석에서 개인·기관을 분리한다. 현재 신규 수집은 없다.

- 기간별 신규 가입 기관, 기준일 유효 구독과 소속 강사 수·좌석 점유를 구분한다. 교과별 검증 완료 문항 수와 학교별 생성 수요를 센다. 복수 학교 요청은 학교당 한 번, 전체는 요청 ID로 한 번만 센다.
- 기관별 모델·버전·사용량과 실제 처리 비용은 재시도까지 포함한다. PDF 생성 성공과 다운로드를 구분한다. 구독 및 추가 구매 매출에서 환불과 귀속 AI·처리·저장·전송 원가를 뺀 기여이익을 본다. 단가 누락은 미산정으로 표시하고 추정 배분은 별도 표기한다.
- 학생 학습·성적 이력은 그대로 유지한다. 분석에는 원문·개인 성적을 넣지 않고 권한과 소집단 보호 기준을 적용한다.

## 기출 확보 현황 20261218

[기여 귀속](internal-lab-data-dictionary.md#기여-귀속-20261218) 기준의 향후 관리자 조회 설계다. 현재 신규 수집이나 화면 구현은 없다.

| 조회 항목 | 집계 기준 |
|---|---|
| 기여 학생 수·학원 수 | 기간 내 승인 이력이 있는 고유 학생·기관 수. 강사 여러 명이 같은 학원으로 제출해도 학원 한 곳으로 센다. |
| 주체별 시험지 수 | 학생·개인 강사·학원·교육기관별 고유 시험 ID 수. 여러 주체가 보완한 시험은 전체에서 한 번만 센다. |
| 자료 확보 현황 | 학교·시행 연도·학년·학기·과목별 현재 제공 가능 시험 수, 정답지 유무와 누락 쪽 상태. 미확인은 완비와 구별한다. |
| 신규와 개선 | 승인일 기준 최초 확보 시험 수와 판독성 개선·정답지·누락 쪽 승인 건수를 분리한다. 철회도 별도 표시한다. |
| 확보 비용과 보상 | 처리·검수 실비, 보상 종류별 부여·사용·취소량과 실현 비용을 나눈다. 할인은 매출 차감과 중복 반영하지 않는다. 미정 단가는 미산정으로 둔다. |

개인 성적과 원문은 집계에 포함하지 않는다. 기존 관리자 접근 범위와 소집단 보호 기준을 적용한다.

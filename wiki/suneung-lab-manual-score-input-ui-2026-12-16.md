# APP93 수능 LAB 직접 입력과 통합 성적 기록

2026-12-16 · PARTIAL · 제품 후보 IMPLEMENTED · Flutter/격리 PostgreSQL TESTED · 수능 직접 입력 운영 APPLIED · 실기기 범위는 아래 참고

## 통합 범위

APP92 3a37851b 이후 시험명 2c2b1d28, 공부 순위 937c7a8d, D-Day 887285f9를 유지했다. [앱 PR 13](https://github.com/LC3808/legendstudy-app/pull/13) 3e133462와 [문서 PR 4](https://github.com/LC3808/legendstudy-docs/pull/4)를 참고해 APP92 라우터와 [기존 성적 기록](task03-result-ux-20261111.md)에 맞췄다. 내신 dd5d3eb2의 앱 화면·네이티브 연동·검사 자료를 선택 통합했다. 내신 INTERNAL_LAB_ENABLED 기본 OFF와 기존 운영 승인 절차를 유지한다.

- 기존 5탭 LAB → 수능 LAB. 시험 보기, 점수 입력과 동일한 회색 준비 중 카드 두 개를 배치했다. 성적 분석·합격 가능 대학 조회는 ‘서비스 준비 중이에요.’로 안내한다. 성적표 OCR은 후속, 통합 프리미엄은 HOLD다.
- 오답노트는 APP92의 WRONG_NOTE_ENABLED가 켜진 구성에서 /wrong-notes로 연결한다. 자동채점 회차와 기존 답안·오답·삭제 정책을 유지한다. 직접 입력은 답안과 오답을 만들지 않는다.
- 로그인 후 시험별 실제 채점 카탈로그에서 과목·선택과목·만점을 가져온다. 운영 읽기 확인 범위는 고1·2·3 전국연합 각 12개, 모의평가 12개, 수능 6개다. 시안 예시 점수는 테스트에만 사용한다.
- 원점수(소수 셋째 자리까지)와 1~9등급 중 하나 이상을 입력한 과목만 일괄 저장한다. 0점과 빈값을 구분한다. 등급만 넣으면 점수는 비워 둔다. 표준점수·백분위를 만들지 않는다.
- 연도·학년·과목 기본값은 전체다. 시험 ID로 자동채점과 직접 입력을 묶고 상세에서 구분한다. 입력 등급을 우선하며 미입력일 때만 기존 공개 정책·동일 시험 등급컷으로 산출한다. 확정과 학생 입력은 N등급, 추정은 예상 N등급 또는 근거 범위로 표시한다. 근거가 없으면 비워 둔다.
- 학습 하단 개인 백분위(파랑)와 학교 절대순위(청록), 홈 개인 순위, 전체 기간·최소 20명·기존 RPC를 유지한다. D-Day 아이콘·제목·화살표가 같은 달력을 연다.

## 성적 보존 검토

[장기 데이터 전략](longitudinal-learning-admissions-data-strategy.md)의 일곱 항목에 따른 선택이다.

1. 시행일 exam_date, 최초 입력 submitted_at, 정정 기록 시각 recorded_at을 구분한다.
2. 시험·과목 ID, 명칭, 유형, 만점, 원점수·학생 등급과 당시 산출 근거를 보존한다.
3. 새 입력은 별개 기록이다. 정정은 직전 revision이 일치할 때 새 버전을 추가한다. 명시적 삭제는 해당 과목 기록의 전 버전을 제거한다. 일괄 저장은 트랜잭션과 요청 ID로 중복을 막는다.
4. 로그인 계정 ID에 연결하며 학교·학년 변경으로 소유자를 바꾸지 않는다.
5. 학생 자기보고 Learning으로 한정한다. 지원·합격 실적이나 검증된 성적으로 취급하지 않는다.
6. 본인만 RPC로 접근한다. 직접 테이블 권한을 차단하고 탈퇴 시 연쇄 삭제한다. 외부 공유·성적값 분석 이벤트·추가 집계를 만들지 않는다.
7. student_grade와 system_grade를 분리한다. 채점 키, 정책 ID·버전 또는 등급컷 참조 ID, 방법과 불확실성 범위를 남긴다.

## 운영 적용 전 검증 및 절차 (01d0c0dd 시점)

- Flutter 360·390 논리 픽셀에서 테스트 계정 대역과 예시 자료로 카드·필터·오답노트 진입·선택과목·92.5점·0점·등급 단독·일괄 전송·수정·삭제를 확인했다. 실제 키보드·기기·운영 저장은 검증하지 않았다.
- 신규 테스트 3건과 기존 성적 기록·내신 입시 UI 29건 통과. 기존 화면 스타일과 내신 검수 자료 누락을 수정했다. APP/WEB Analytics 계약 66개 이벤트·23개 매개변수 통과. 원본 Dart analyze lib test 통과. 긴 경로에서 Flutter 분석 서버 응답 파싱이 실패해 같은 소스를 짧은 임시 경로로 복사한 뒤 flutter analyze --no-pub lib test 통과.
- 기존 자동채점은 문항·답안에 연결되므로 독립적인 직접 입력 이력만 기존 계정 DB에 추가하는 후보를 준비했다. 운영에는 미적용이다. 격리 DB에서 저장·재시도·직접 등급 우선·확정·예상·근거 없음·정정·삭제·타 계정 접근 차단·탈퇴 정리·권한 회수를 확인했다.
- 제품 후보의 supabase/candidates/app93_manual_scores/에서 run_isolated.sh는 폐기용 PostgreSQL 전용이다. 운영 승인 후 Owner가 install.sql을 한 번 적용하고 verify.sql로 RLS true, direct_access false, 세 함수 모두 prosecdef true, anonymous false, member true를 확인한다. 장애 시 rollback.sql로 실행권만 회수하고 이력은 보존한다.
- 출시 전 운영 계정 저장·재조회와 양 OS 검수가 남았다. 제품 main 병합·정식 빌드·스토어 제출·출시는 진행하지 않았다.

## 제품 및 렌더링 증거

[제품 01d0c0dd](https://github.com/LC3808/legendstudy-app/tree/01d0c0dd) · [운영 후보 SQL과 검증](https://github.com/LC3808/legendstudy-app/tree/01d0c0dd/supabase/candidates/app93_manual_scores)

[메인 360](assets/app93-csat/app93-main-360.png) · [메인 390](assets/app93-csat/app93-main-390.png) · [입력 360](assets/app93-csat/app93-input-360.png) · [입력 390](assets/app93-csat/app93-input-390.png)

## APP93 운영 연결 2026-12-16

- Owner 승인으로 01d0c0dd의 install.sql을 지정 프로젝트에 CLI로 한 번 적용했다. 플러그인 확인 만료 후 테이블 부재를 다시 확인했다. RLS true, 회원 직접 테이블 접근 false, 세 함수 모두 SECURITY DEFINER, 익명 실행 false, 회원 실행 true. 재설치하지 않는다. 장애 시 같은 패키지 rollback.sql로 권한만 회수한다.
- 검수 계정 실제 로그인 후 운영 REST RPC 사용. 2026년 10월 고3 모의고사 영어 88.5점 → 확정 2등급, 한국사 점수 없이 3등급, 미적분 0점과 직접 4등급을 한 번에 저장하고 같은 시험 ID로 조회했다. 영어 90.5점과 직접 5등급으로 정정 후 revision 2 확인. 검수 데이터 삭제 후 전체 직접 입력 이력 0건. 자동채점 39회·답안 1,160건·오답 복습 3건·보존 답안과 삭제 이력 각 0건은 전후 동일했다. 검수 계정 자체 자동채점 성적은 0건이므로 같은 시험의 자동채점·직접 입력 혼합은 Flutter 검수 데이터로만 확인했다.
- [APP93 후보 ef773751](https://github.com/LC3808/legendstudy-app/commit/ef773751)에서 [선택 화면 개선](personalization-motion-ux.md)을 추가했고 [eccf2830](https://github.com/LC3808/legendstudy-app/commit/eccf2830)에서 배경 예시 전환을 보완했다. 수능 입력 테스트는 화면 순서 대신 과목 키를 지정해 3건 통과했다. [내신 연결 상태](internal-lab-phase0-20261212.md#app93-운영-연결-2026-12-16)와 분리한다.
- 실기기는 01d0c0dd 기반 별도 QA 식별자와 테스트 대역을 사용했다. 네이티브 정식 빌드와 운영 저장을 동시에 검증한 결과로 해석하지 않는다. 기존 순위·달력 검증을 유지한다. 스토어 업로드·출시 없음.
- Galaxy [수능 LAB](assets/app93-csat/android/csat.png) · [점수 입력](assets/app93-csat/android/input.png) · [내신 입력](assets/app93-csat/android/internal.png). 입력·정정·삭제·오답노트 동선 진행 후 테스트 전환 시 ProviderScope 오류 발생. 내신을 별도로 분리해 두 과목 메모리 저장 통과. 작은 화면에서 등급 입력 순번이 달라져 캡처는 한국사 3등급이다.
- iPhone [수능 LAB](assets/app93-csat/ios/csat.png) · [점수 입력](assets/app93-csat/ios/input.png) · [내신 입력](assets/app93-csat/ios/internal.png). 초기 검수에서 키보드 입력이 기존값으로 남았다. 분리 앱 재설치 승인 후 테스트 입력 채널 등록과 과목 키 지정으로 재실행해 88.5→91.25 수정, 삭제, 국어 92.5·수학 0·영어 3등급 일괄 전송, 오답노트 연결, 내신 두 과목 메모리 저장 통과. 드라이버 종료 단계에서 앱 자동 중지 실패. 사용자 키보드 직접 조작은 별도다.

## APP93 정식 빌드

이전 검수 이후 [내신 운영 연결](internal-lab-phase0-20261212.md#app93-2026-12-16)과 [서명 빌드](app-release-89-preparation-20261125.md#app93-2026-12-16)를 완료했다. 수능 LAB 분석·대학 조회는 준비 중이다.

## 수능 양형 20261218

[APP93 기반 후보 d0e7cc64](https://github.com/LC3808/legendstudy-app/commit/d0e7cc64eea580c83b9c407f5b3bbfd056e57ca9) IMPLEMENTED·TESTED(Flutter 21건 및 analyze, 격리 PostgreSQL), 양 OS 미빌드·미배포. csat_forms.sql 운영 적용, 동일 선택 홀수/공통 키로 참조하고 실제 입력 형식 보존. 원복은 rollback_csat_forms.sql. APP93에서 [6개년 신규 시험](task03-result-ux-20261111.md#6개년-20261218)은 서버로 제공되지만 직접 입력의 홀수 우선 중복 제거와 자동채점 기존 짝수형 노출을 바꾸려면 후보 통합·빌드·출시 필요.

## APP94 통합 20261218

codex/app94-school-exams-20261216 81d785e0 위에 d0e7cc64를 81b25370으로 통합. [5103cf83](https://github.com/LC3808/legendstudy-app/commit/5103cf83bb514056a202f08c48139d452c1b4657)에서 비동기 미리보기 중 무한 대기를 피하도록 테스트 대기만 수정. [수능 정책](decisions.md#수능-시험지-20261218) 자동 홀수형, 직접 양형. app93_manual_score, task03_mixed_scoring, school_exams, school_exams_delivery 38 PASS. IMPLEMENTED·TESTED. 양 OS 미빌드·UNRELEASED. APP93 출시 유지.


## 1.0.12 후보 20261218

자동채점 홀수형과 직접 입력 양형 변경을 afa718c4로 통합했다. 실제 저장한 형식과 등급 우선순위를 유지한다. [검증 범위](app-release-89-preparation-20261125.md#1012-94-20261218).

## WEB LAB 20261221

**PARTIAL · 운영 배포 2026-12-21**. [WEB 6666d15](https://github.com/LC3808/legendstudy-lab/commit/6666d15369a230fcac97eeee77fd9a069fdbe2f0) codex/web-lab-integration-20261221. 기존 Pages 1f0386bd-79b2-4399-a15d-6e74cc6bb35a 운영 7a611ea에서 시작해 공통 42031ec 이후 내신 4bb5bb3 병합 d36fb79. WEB main 8991b51은 기준에서 제외. Cloudflare Pages legendstudy-lab Production **726a43d6-433a-45b9-b307-cd3c5335ff13** 소스 일치. APP93 출시본과 APP94 미출시 후보, DB, 기존 채점·AI Worker 변경 없음.

- [홈](https://lab.legendstudy.com/)과 [수능](https://lab.legendstudy.com/exam-analysis/), [내신](https://lab.legendstudy.com/score-analysis/)을 기존 인증과 SiteShell에 연결. 고정 경로와 ID 쿼리, 반응형 입력·메뉴, 환불 링크. 자료는 기존 resource-resolver와 MaterialPdfViewer 사용. 원본의 CORS 제한으로 로그인과 활성 자료 ID를 확인하는 동일 출처 Pages Function을 추가했다.
- 기존 [홀짝 정책](decisions.md#수능-시험지-20261218) 적용. 운영 공개 카탈로그 90회, 1948개 중 짝수형 제외 1913개. 객관식·단답형·답안 복원·타이머, 결과 필터, 직접 입력·정정·삭제, 시험별 통합 기록, 오답·복습 상태. 기존 과거 성적과 revision, request ID, 계정 소유권 유지. 초안은 브라우저 계정별, 서버 성적·내신 임시저장은 동일 계정 RPC로 재조회. 등급 출처와 추정 구분. 파생값 별도 저장 없음.
- 내신 일괄 등록·임시저장·5/9등급·성취도·지표·목표 대학. 운영 capability grades/targets ON, admissions_analysis/school_exams/ai_generation OFF. 전형 출처 링크만 제공, Gateway WEB Origin 미확인, 환산·상세 입결과 지원 조건 연동 보류. 시험지·생성 기능 운영 노출 없음.
- 변경·주변 회귀 Vitest 19개 파일 95 PASS, 변경 lint, TS, webpack export 183, Functions 컴파일 PASS. 격리 Chromium에서 공개 카탈로그와 합성 계정·응답으로 답안 복원, 채점 화면 이동, 직접 0점·등급 단독, 내신 복원·일괄 저장, 목표 등록·삭제 확인. 합성 응답은 운영 저장 증거가 아니다. 기존 verify-boundaries 3건 FAIL은 7a611ea에서도 동일하게 재현했다. 결제 문구와 관리자 academic-panel, admin-members-view 검사다.
- 운영 비로그인 Chromium 1440/375 각각 홈·수능·내신·점수입력·로그인·논술·공지·이용안내·관리자 성적·환불 200, 가로 넘침 및 JS 예외 0. [운영 홈](evidence/web-lab-20261221/live-1440-home.png) · [수능](evidence/web-lab-20261221/live-375-exam.png) · [메뉴](evidence/web-lab-20261221/live-menu.png). 격리 화면 [점수 입력](evidence/web-lab-20261221/1440input.png) · [답안](evidence/web-lab-20261221/375play.png) · [내신](evidence/web-lab-20261221/375grades.png).
- [논술 대학 카드](evidence/web-lab-20261221/live-1440-essay.png) 비로그인 오류는 배포 전부터 재현. useEssayServiceStatus에서 owner 부재 시 요청 없이 error 반환. 별도 복구 대상. 로그인 후 상태·기존 결제·관리자 실제 처리 NOT_TESTED.
- Owner 결정으로 격리 검증 후 운영 배포, 공식 도메인 직접 로그인 순서. 남은 검증은 QA 계정의 실제 RPC 저장·정정·삭제, PDF·오답, APP↔WEB 양방향 확인, 계정 전환 및 신규 테스트 기록 정리. 운영 계정 데이터 작성 0.

## WEB 실계정 검증 20261222

1차 배포 · [WEB 7012e3f7696ef94d207093b1bf099260ddd69160](https://github.com/LC3808/legendstudy-lab/commit/7012e3f7696ef94d207093b1bf099260ddd69160) · legendstudy-lab Production 88646993-8da1-43cd-bea0-11815cca615d DEPLOYED. 6666d15의 검증 결과를 유지하고 수정부 위주로 확인했다.

- 비로그인 논술 대학 카드에서 로그인 사용자 ID 부재를 서비스 오류로 처리해 재시도해도 대학 자료 진입이 막혔다. 실제 공개 동선 장애였다. 로그인 상태에서는 첨삭 시작 카드가 표시됐다. guest 상태를 구분해 공개 자료 링크를 제공하고 실제 조회 실패의 재시도와 첨삭 인증은 유지했다. 배포 후 공식 도메인에서 [자료 링크 12개](evidence/web-lab-20261221/essay-guest.png), 오류 문구와 인증 상태 요청 각 0건, [서강대 모바일 상세](evidence/web-lab-20261221/essay-guest-detail.png)의 학년도와 계열 목록을 확인했다.
- 경계 검사 3건은 정적 검사 오탐이었다. payment-checkout의 테스트 안내는 로그인 및 이용 가능 조건과 TEST 또는 REVIEW에서만 표시된다. LIVE에서는 숨김을 확인했다. academic-panel의 kind 삭제는 URL 필터 해제, admin-members-view의 member 삭제는 상세 닫기다. 두 호출 모두 URLSearchParams 조작이다. 해당 조건과 호출만 구분하도록 검사기를 수정했다. 결제·관리자 제품 코드 변경 없음. 실제 결제·회원 변경 미실행. 관련 Vitest, TypeScript, BOUNDARY_AUDIT PASS.
- 기존 관리자 계정은 조회만 진행했다. 수능 90회, 2024학년도 수능 수학 기하 홀수형 30문항, 직접 입력, 내신 입력·빈 분석·목표 대학 선택 화면을 확인했다. v2 대비 시험은 선택 상자, 좁은 화면에서는 입력 카드로 제공한다. 관리자 계정에 테스트 기록을 생성하지 않았다. 로그인 화면 캡처는 Owner 로컬에만 보관한다.

### 운영 QA와 수정 배포

중간 배포 · [WEB 8ba1ef7ea0976539c0bf3223a68b4302669fdffd](https://github.com/LC3808/legendstudy-lab/commit/8ba1ef7ea0976539c0bf3223a68b4302669fdffd) · Pages Production **52886728-57a7-4c80-9115-61cf287a9b1d** DEPLOYED. codex/web-lab-integration-20261221에 push, Pages 운영 대상 main. APP 및 DB 스키마, 채점·AI 엔진 변경 없음.

- Owner가 지정한 별도 QA 계정으로 공식 사이트 Chrome에서 검증했다. APP에서 저장한 기존 수능 계열 성적 2건은 Owner 실기기와 WEB 점수가 일치했다. 두 기록은 변경하지 않았다.
- 2024학년도 수능 수학 기하 홀수형 30문항 중 객관식 1번과 단답형 16번 입력, 0/100점 예상 9등급, 오답 2·미응답 28과 필터, 해당 회차 오답노트 및 1번 상세에서 내 답·정답을 확인했다. 같은 시험에 영어 직접 87점 확정 2등급, 93점 확정 1등급을 저장하고 통합 목록과 상세 재조회.
- 27028aa / Pages 37fc811b-175d-4b59-a5ce-91a66fe439d2. Workers에서 redirect error 미지원으로 PDF 전달이 인증 요청 전 502가 됐다. 로컬 Workers 런타임 재현 후 manual로 전환하고 각 응답의 성공 여부를 검사해 3xx를 거부했다. 시험지 12쪽, 모바일 2쪽 이동, 해설 20쪽 열람 성공. 상세 화면의 같은 주소로 이동할 때 점수 정정 전 데이터가 남아 저장 성공 후 해당 상세를 다시 읽도록 수정했다. 최종 운영에서 93→87→93점과 등급 즉시 갱신 확인.
- 8ba1ef7. PDF 도구의 전폭 페이지 입력칸과 줄바꿈을 교정했다. 배포 직후 성적 상세에서 ChunkLoadError 1회, 수동 새로고침 복구 및 파일 HTTP 200 확인. 최초 파일 로드 실패 원인 미확정. 이 오류만 사용자 재시도 시 문서를 다시 불러오며 다른 오류는 기존 reset 유지. PDF 관련 3건, 재시도 분기 2건, TypeScript와 diff 검사 PASS. 운영에서 로딩 장애를 강제로 발생시키지 않았다.
- 내신 등록·임시저장이 없음을 확인하고 2026년 1학년 1학기 5등급제 공통국어1·공통수학1을 임시저장했다. 새로고침 후 복원, 4학점씩 일괄 등록, 수학 3→1등급 수정, 국어 2등급과 평균 1.5 확인. 2024년 1학년 2학기 9등급제 영어 3단위 7등급 별도 등록 및 분석 분리 확인. 목표 대학이 없던 계정에서 2028 건국대 GLOCAL 경영학과 등록과 수정 폼 복원, 출처 링크 확인. 환산·비공개 기출·AI 응용 제외.
- v2와 1440/375 CSS px 비교. PC 시험지·답안 병렬, 모바일 탭 전환, 결과 필터·통합 이력·내신 등급제별 분석을 확인했다. 표 중심 목업과 달리 실제 항목은 반응형 행과 카드로 배치한다. 모바일은 Chrome 화면 폭 검증이다. PC·모바일 증거는 Owner 로컬 LegendStudy_WEB_QA_20261222에 보관하고 계정 캡처는 게시하지 않았다.
- Owner의 실기기 대조 답변 1번을 WEB→APP 영어 93점·확정 1등급, 기하 0점·예상 9등급 일치로 해석했다. 기존 두 기록과 함께 수능 양방향 확인. 내신 대조는 별도다.
- Owner 요청에 따라 수능 홈·성적 기록·상세·채점 결과의 점수와 등급을 오른쪽에 정렬했다. [WEB d492001](https://github.com/LC3808/legendstudy-lab/commit/d4920014210f65111b5b4521172569807097a858) Pages Production 332ee98c-9e42-45d1-9bdf-0e4adc64bddc DEPLOYED. 목록 4건의 1440px 점수·등급 열 오른쪽 끝이 각각 1105·1263px, 375px은 두 값 모두 340px. 상세에서도 수동·자동 두 행 정렬 일치. 배포 직후 이전 표시와 스타일 미적용을 한 차례 관찰했고 새로고침 후 재진입 정상. 원인은 미확정. TypeScript PASS, lint 오류 0, 기존 정정 이동 location.assign 경고 1. 로컬 QA06·13·15 및 QAM06·13·15의 -aligned 캡처 6장.

### 실기기 대조 및 종료 20261222

DONE · [WEB d492001](https://github.com/LC3808/legendstudy-lab/commit/d4920014210f65111b5b4521172569807097a858) · 운영 Pages 332ee98c-9e42-45d1-9bdf-0e4adc64bddc 유지. Owner가 수능 양방향 대조와 오른쪽 정렬을 완료로 확정했다. 종료 단계에서 WEB 코드·운영 배포·스키마·공개 범위 변경 없음.

- WEB→APP · WEB의 2026년 1학년 1학기 공통국어1 92/100점·2등급 및 공통수학1 1등급, 2024년 1학년 2학기 영어 7등급을 Owner 실기기에서 확인했다. 수학·영어 원점수는 입력하지 않았다.
- APP→WEB · 최초 작성 중에는 조회되지 않았다. 저장 후 2024년 1학년 2학기 영어의 과목명이 공통영어2로 수정됐고 WEB과 서버에 같은 값이 표시됐다. 3단위·7등급·원점수 공란은 유지됐다. 이후 APP에서 2026년 1학년 2학기 공통영어2를 별도 등록했다. 최초 원점수 공란, 상세 입력에서 원점수와 만점을 저장한 후 WEB 성적 관리에서 4학점·86/100점·3등급과 학기 일치를 확인했다. 동기화 불일치 없음.
- QA 정리 · 수능 영어 직접 입력 한 건과 수정 이력, 건국대 경영학과 목표 한 건은 제품 삭제 기능으로 정리했다. 자동채점은 QA 계정과 이번 기하 회차 ID·시험지·제출 시각·답안 검증 후 해당 회차 한 건, 답안 30건과 연결 결과, 삭제 트리거가 보존하는 해당 회차 오답만 단일 트랜잭션에서 정리했다. 기존 자동채점 13건·답안 340건은 전후 동일. 내신은 제품의 삭제 기능으로 WEB 생성 3건과 실기기 신규 1건만 정리했다. 해당 4건의 성적 이력과 목표 대학 상세 이력, 활성 내신·임시저장·목표 각 0건을 확인했다. 재요청 및 삭제 상태 관리용 메타데이터는 제품 정책에 따라 유지했다.
- 논술 공개 대학 카드와 경계 검사 3건은 위 7012e3f 해결 이력으로 종결했다. 추가 검증·복구·배포 없음. 내신 v6·기출·AI 응용·입시 환산 제외.

12/23 [2015년 이후 공통 카탈로그](task03-result-ux-20261111.md#2015-20261223) 연결 후보. 기존 직접입력 계약 352건 격리 PASS. 양 플랫폼 실계정 교차 저장·조회는 신규 연도 운영 전 NOT_TESTED.

### 12/23 확장 카탈로그 운영 배포

[fa96a06](https://github.com/LC3808/legendstudy-lab/commit/fa96a06d2349a117a1085e60e0dd373a858d2923) Pages Production c48af388-25fd-4e17-bcf5-2e591eefa63e DEPLOYED. 직전 332ee98c 대비 소스 변경은 v3→v4 조회 한 곳. lab.legendstudy.com 배포 JS 일치. 로그인한 Chrome 자동채점·점수 입력 각각 180회 확인. 2015년 시행 수능 수학 A/B형 홀수 30문항, A형 선택 후 시작 버튼, 2019년 가/나형, 직접 입력 홀짝 선택지 및 오답노트 화면 확인. 운영 계정에 신규 성적 미저장. 앱 양방향 신규 시험 검증 대기.

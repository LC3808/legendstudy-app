# APP 행동 분석 구현 — 2026-11-15

상태: 기존 앱 GA4 운영 조회·WEB 배포 DONE, 새 Flutter 계측 코드·빌드 DONE / 실기기 수신 NOT TESTED. 스토어 제출하지 않는다.

## 기존 구현과 설계 판정 차이

설계의 '실제 앱 이벤트 미수집' 판정은 현재 코드·기존 운영 검증과 다르다. APP `usage_tracking.dart` 및 `analytics-v1`은 이미 Firebase 초기화/수집 게이트·screen_view/menu_view/material_open·논술 LAB 및 첨삭 이벤트를 구현했다. APP Wiki `app-ga4-usage-20261105.md`에 iOS 실수신과 분리된 속성562560908/스트림16278486227,16278789792가 기록되어 있다. WEB `3cf19a3` 앱 보고서 구현은 현재 운영 코드/Worker에는 빠져 있어 해당 구현을 선택 복구하고 확장했다. 별도 Postgres 이벤트 저장소를 만들지 않는다.

## 수집 계약

| 이벤트 | 발생 지점 / 중복 방지 | 속성 |
|---|---|---|
| screen_view | 기존 확정 경로 변경, 같은 경로 rebuild/query 수정 제외 | 유한 화면명, Firebase 자동 platform/time |
| menu_view | 기존 확정 메뉴 진입, 클릭과 별도 | menu_id/schema_version=1 |
| menu_click | 하단 홈/자료/학습/LAB/MY의 실제 선택마다 | 유한 menu_id/schema_version=2 |
| material_search | 현재 요청의 검색 완료, 초기 browse/페이지추가/retry/낡은 응답 제외 | schema_version=2, 검색어 전송 없음 |
| pdf_view | PDF viewer ready 후 한 경로 인스턴스당 최초 1회 | schema_version=2, URL/제목 없음 |
| bookmark_add / bookmark_remove | 저장소 쓰기 성공 후, 기존 진행중 mutation 차단 재사용 | schema_version=2, 학생/자료 식별자 없음 |
| study_timer_start | 타이머 시작 로컬 영속 저장 성공 후, 복원/resume/모의고사 제외 | schema_version=2 |
| study_timer_complete | 실제 타이머 기록 로컬 저장 성공 후, 짧은/폐기/모의고사 제외 | schema_version=2/duration_ms |
| essay_lab_view / essay_submit_start | 기존 LAB 진입·첨삭 시작 호출 재사용 | 기존 비식별 허용 속성 |

식별은 기존 Firebase 앱 인스턴스 기준이다. 회원 UUID/이메일/닉네임/검색어/답안/평가문을 새 이벤트로 보내지 않는다. 호출 시각/platform은 SDK가 기록한다. 타이머 완료 행동은 서버 동기화 완료를 의미하지 않는다. 공부시간·Credit·평가 결과의 기준은 기존 DB 원장이다.

Firebase SDK의 기존 오프라인 큐를 사용한다. 별도 재전송 큐·이중 Postgres 쓰기 없음. 전송 실패를 catch하여 사용자 기능을 막지 않는다. 클라이언트 성공 경계에서 중복 호출을 줄이지만 분석 수신의 exactly-once를 보장하지 않는다. 새 버전 이전의 검색/클릭/기능 이력을 복원하지 않는다.

## 관리자 보고서

기존 `/api/admin/ga4?surface=app` 계약을 복구, `platform=all|ios|android` 추가. GET/same-origin/유효 사용자 조회/admin_operator 게이트/서버 서비스 계정 사용을 유지한다. WEB 스트림은 혼합하지 않는다. 기존 legacy WEB GA 보고서 변화 없음.

`/admin/data/app-usage/`: 오늘/7일/30일 및 플랫폼 선택, 행동 이벤트 수/화면 조회/메뉴 클릭/기능 실행/고유 이용자, 화면/메뉴 클릭/기능 TOP10. 기존 DAU/WAU/MAU 및 메뉴 진입/자료 상세 열림 보고서도 보존한다. 고유 이용자를 이벤트·메뉴별로 합산하지 않는다. 화면 순위는 등록된 화면명 범위이며 자동/미등록 screen_view가 포함되는 전체 화면 이벤트 수와 다를 수 있다.

기간별 원본은 GA Data API에서 집계하며 TOP10 페이지를 전체 합계로 사용하지 않는다. 배치는 최대5요청. 미설정·오류·수신 미확인·임계값·표본·기타행 통합을 구분한다. 최초 수신일은 2026-11-05 이후 보고서 관측 범위의 첫 날짜이며 설치일·최초 수집 시작일이라고 단정하지 않는다. 당일 지연 가능성을 표시한다. 신규 기능 이벤트의 값이 없으면 0회 이용으로 표시하지 않는다.

수집 게이트 `ANALYTICS_ENABLED`와 기존 Firebase 설정을 유지한다. 서버는 기존 읽기 서비스 계정과 앱 property/stream 두 공개 설정만 사용한다. GA 보존기간 콘솔의 이번 실측은 NOT TESTED. 기존 설정을 임의 변경하지 않았다. 신규 분석 테이블·SQL·권한 부여 없음.

## 보존 검토 7문항

1. 저장 사실: 비식별 행동 발생이며 공식 학습/지원/평가 완료 사실과 분리한다.
2. 기존 이력: Postgres 원장·기존 Firebase 이벤트 보존; 변경/삭제 없음.
3. 업데이트 의미: 새 앱 이후 이벤트 추가; 과거 projection을 이벤트로 변환하지 않는다.
4. 식별: 익명 앱 인스턴스/유한 메뉴 taxonomy, 신규 사용자 식별·교차서비스 연결 없음.
5. 분석 용도: 이용 경향만, 성적 향상/합격 인과·예측으로 해석하지 않는다.
6. 접근: 기존 관리자 게이트와 서버 credential; /ql 별도 권한 유지.
7. 확장·보존: 기존 SDK/GA4만 재사용, 원장 중복 저장 없음. 설정되지 않은 보관·동의 정책을 구현 완료로 주장하지 않는다.

## 검증

WEB GA 보고서33 PASS. Flutter 관련54 PASS(화면 이동/자료 열림·검색·북마크·타이머 포함), 변경 범위 analyze PASS. WEB 전체2049 PASS/1 FAIL/5 SKIP의 1FAIL은 추가 메뉴로 25→26개가 된 기대값이며 실제 링크와 기존7개 그룹 검증을 보완하여 해당12테스트 PASS. TypeScript/ESLint/production 정적 build PASS. Flutter iOS simulator build PASS. 실기기 신규 이벤트 발생→수신→보고서 연결은 NOT TESTED, 새 계측 운영 앱 배포 완료 아님.

API 기준: [GA Data API dimensions/metrics](https://developers.google.com/analytics/devguides/reporting/data/v1/api-schema). 배포·최종 전체 회귀·브라우저 검증 결과는 아래 후속 기록에 추가한다.

최종 전체 WEB 회귀: 2050 PASS / 5 SKIP / 0 FAIL / 0 ERROR (274 files, 270 passed/4 skipped).


## 실제 운영 조회

운영 `ac1c8d0b` / WEB `bf03b4c` / APP `103c35d`. 기존 GA4 읽기 계정 그대로, 누락된 앱 속성·스트림 공개 설정만 복구했다. 2026-11-15 20:36 KST 실제 관리자 브라우저에서 최근7일(11/09~11/15), iOS+Android: 등록된 행동28,788회/화면15,797회/고유 이용자522명/기능142회 조회 PASS. 기존 논술 LAB 진입142회, 신규 menu_click은 수신 미확인. 첫 관측11/05·최근11/15 표시. 이 결과를 새 Flutter 이벤트 배포 완료로 해석하지 않는다.

Android·오늘 선택/조회: 수신 미확인·관측일 확인 불가를 표시, 오류나 0회 이용으로 변환하지 않음 PASS. 기존 iOS 수집과 Android 미수신을 구분한다. 메뉴 클릭/검색/PDF/북마크/타이머의 실제 신규 앱→GA4 실기기 전송, 오프라인 재전송, Analytics 비활성 실기기 검증 NOT TESTED. 자동 테스트의 비활성/중복/예외 검증과 구분한다.

최종 운영 안내 정리: 대시보드의 과거 '메뉴 기록 미수집' 단정 문구를 앱 이용 분석 링크와 신규 이벤트 범위 안내로 교체. 화면 전체 값과 등록된 화면 TOP10의 집계 범위 차이를 UI에 명시.


최종 WEB 운영: `9105e9e8-3606-472d-976e-2b2ab493438e`, 코드 `902057c`. iOS·30일(10/17~11/15) 실조회 행동32,473/화면17,770/고유 이용자580/기능182 PASS. 대시보드 연결·집계 범위 안내 최종 브라우저 PASS. APP 코드 `103c35d` push 완료, 스토어 제출 없음. 최종 배포 세부·보존 검증은 WEB 저장소의 `wiki/learning-admissions-analytics-implementation-20261115.md` 참조.

## 2026-12-15 앱 수신과 계측 확대

PARTIAL. KST 12/15 오전 진행 중. 운영 /admin/data/app-usage/ 최근 7·30일과 앱 GA4 562560908 이벤트 보고서 대조. 운영 관리자에 90일 선택이 없어 GA4에서 9/17~12/15 직접 확인. 최초 관측 11/5 이전과 기능 도입 전은 소급 불가. 90일 전체 38종 181,570회/총 사용자 1,114명(자동 포함), 플랫폼별 38행 모두 iOS. Android 수신 미확인. 관리자 등록 행동 7일 4,128회/121명, 30일 51,844회/798명. GA4 활성 1·7·30일 2/127/827, DAU/MAU 0.24%. 비회원 포함, 메뉴별 사용자 합산 금지.

횟수/고유 사용자. — 수신 미확인. 1.0.9는 GA4 앱 버전이며 빌드 번호 분리 불가.

| 이벤트 | 7일 | 30일 | 90일 | 90일 중 1.0.9 |
|---|---:|---:|---:|---:|
| screen_view |1481/121|22121/798|41133/1065|311/22|
| menu_view |889/121|11950/798|22681/1065|172/22|
| menu_click |226회|2071/375|2081/375|33/9|
| material_search |809/83|6890/517|6890/517|134/16|
| pdf_view |325/72|2783/325|2783/325|62/13|
| bookmark_add |11/7|85/39|85/39|6/2|
| bookmark_remove |9/5|31/21|31/21|6/2|
| study_timer_start |6/6|40/18|40/18|1/1|
| study_timer_complete |3/3|28/13|28/13|—|
| essay_lab_view |17/13|197/139|393/268|2/2|
| essay_submit_start |—|2/1|2/1|—|
| grade_cutoff_view |11/5|3892/183|7802/311|6/2|
| essay_completed |—|2/1|2/1|—|

| 메뉴 | 7일 진입·클릭 | 30일 진입·클릭 | 90일 진입·클릭 |
|---|---|---|---|
| 홈 |332/120 · 44/26|4713/798 · 377/173|8948/1065 · 378/174|
| 자료실 |384/86 · 92/51|5648/724 · 913/331|10342/1010 · 913/331|
| 학습 |43/24 · 39/24|451/182 · 290/130|922/344 · 290/130|
| LAB |29/13 · 22/13|329/139 · 240/113|625/268 · 245/113|
| MY |36/18 · 29/18|369/153 · 251/126|864/301 · 255/126|

APP91 양OS 배포본 분석 설정 포함, AAB에도 iOS Firebase app ID가 들어 있고 당시 공통 설정 ON·iOS. Android 미수신 원인 후보. APP92는 기본 OFF, 플랫폼별 공개 설정을 tool/store-release --analytics-config 로 주입, 양OS --check PASS·혼용 거부. 빌드·배포·실기기 송수신 NOT_TESTED. OS별 실기기 설치 후 별도 스트림 확인 필요.

APP92 121ba3a1 (codex/meal-release-integration-20261212) 급식 펼치기·게시판 진입·등록·댓글·좋아요 반영, 달력 펼침·학교 고정·더보기, 시험 선택·성적 화면·결과 등급컷, 오답 목록 성공·상세·원본 PDF 준비. 기존 essay_lab_view는 LAB 첫 방문이며 실제 논술 메뉴 진입은 7/30/90일 8/4·70/27·143/48. 후보부터 /lab/essay 진입 기준. exam_select는 논술용. 첨삭·재작성 기존 이벤트 재사용, 재작성 수신 미확인. 채점·복습 확정은 서버 원장. 별도 내신 LAB dd5d3eb2 (codex/internal-lab-phase1-20261212) 진입·일괄저장·OCR 행 인식·입결 화면·시뮬레이션·기출 열기·AI 결과. 신규 전송은 정해진 이벤트명과 버전·플랫폼만 사용. 원문·현지 중복 키 전송 없음. 두 후보 통합 시 이벤트 허용 목록과 경로 모두 보존.

WEB legendstudy-lab codex/usage-kpi-20261215 b815269 기존 페이지에 90일·직전 동기간·빈도 막대·커뮤니티·미수신·회원 성장·학교 공부 기록자 추가. 신규 이벤트 추가로 등록 행동 합계 범위 변경. Flutter 89 + 내신 41 및 8 PASS, 변경 Dart analyze 양쪽 이상 없음, 출시 설정 5 PASS, APP/WEB 계약 양쪽 PASS, WEB 56 PASS·tsc·eslint PASS. [회원 산식](admin-integrated-analytics-task10.md#2026-12-15-회원-원장-실측). 후보 모두 DEPLOYMENT_PENDING, 운영 활성화 없음.

## APP92 회원 집계 운영 배포

2026-12-15 admin_app_growth(integer) 사전 부재 후 admin_app_growth_20261215 적용. 본문 809d20a5a68ff8633c0c3509dfa09b3b. anon 실행 거부, 일반 회원 권한 거부, 실제 운영 관리자 7·30·90일 조회 PASS. [WEB b815269](https://github.com/LC3808/legendstudy-lab/commit/b815269a12032e89b52055911b9e7f279a73e64b) Pages 2a1b2f4e-d096-4a7c-96a7-5bf16783fbb9 성공. 이전 224662a3 기준 /admin/data/app-usage/ 및 필요한 해시 자산만 교체. 배포 매니페스트·함수 라우팅·운영 설정 대조 PASS. 비인증 HTTP 도구는 403, Chrome 로그인 관리자 화면에서 집계를 확인했다. [지표](admin-integrated-analytics-task10.md#app92-운영-관리자-확인). APP92 실제 기기 GA4는 별도 미검증.

### APP92 Android 실수신

2026-12-15 Galaxy S8 QA에서 Missing google_app_id 및 Analytics disabled 재현. 기존 AAB의 Dart 앱 ID는 있으나 네이티브 리소스 누락. a5935510에서 기존 활성 설정만 Android 리소스로 전달했다. Analytics 집중 테스트 22 PASS. 수정 QA 앱 신규 프로세스에서 초기화 및 GA4 실시간 Android 1.0.10 app_open·menu_view·screen_view 각 1건 확인. 정식 AAB 리소스에 Android ID 포함·iOS ID 없음. iOS 1.0.10도 앱 실행·메뉴·화면·성적·등급컷 수신 확인. 전체 세부 이벤트 및 Store 설치본 수신은 미검증.

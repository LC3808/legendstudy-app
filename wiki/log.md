## 12/24 [APP96 D6 R6 최종 독립 검증](app96-r4-review-claude-20261224.md#11-r6-후속-검증-2026-12-24-claude) · P1 4건 CLOSED

후보 2e410cb9 / 61fd3f14 읽기 전용 검수. R4 결함 10건 전부 CLOSED. 한양대는 공식 원문(요강 p.40 1,000점 기준 · 산출방법 900점 배수)을 대조해 영어·한국사 ×0.9가 정당함을 확인하고 격리 엔진과 독립 계산 304건, 변환표 404값 전건 일치. 설치 7해시 일치, 철회 계약은 grant·security definer 전수 대조로 확인. 신규 비교 212경로·1,264지표와 잔여 61전형 재분류를 원문으로 검증. 신규 P0·P1 0, P2 3(무단위 점수 항목·보조 함수 기본 권한·WEB 성능 미측정). 개발 후보 준비 완료 판단, 운영 전환은 보류. 입시 영역 밖 테스트 13건 실패는 R4에서도 동일해 회귀 아님.

## 12/24 [APP96 D6 R6](internal-lab-phase0-20261212.md#track-d6-r6-20261224) · PARTIAL

APP·Backend 2e410cb9 / WEB 61fd3f1. 한양 서울 수능 산식 수정, 목표 대학별 과거 입결 연결, 비교 27개교 3,096경로. 완전 213/274 유지, 서강 농어촌 부분 연결. [R6 설치 검증과 플래그](app-release-89-preparation-20261125.md#app96-track-d6-r6-20261224). 독립 재검토 대기, 운영·실계정·공개 HOLD.

## 12/24 [APP96 D6 R4 독립 리뷰](app96-r4-review-claude-20261224.md) · P0 0·P1 4

후보 6d3dc493 / fea8147 읽기 전용 검수. 격리 PostgreSQL 17에 설치본 순수 산식 59개를 적재해 과거 비교 정상 1·거절 6, 5·9등급 혼입과 범위·중복·학기 차단을 직접 확인했다. 설치 7개 해시 일치, 접근 보호·비파괴 철회 결함 0. P1은 반영점수 단위 오표기(APP·WEB), 만점 없는 23개 전형의 APP 캡션, 목표에서 입결 비교 도달 불가, 한양대 1,000점 안내와 실제 최고 910점 불일치다. 공식 원문 대조·실기기·운영 설치는 NOT_TESTED. 제품 코드·운영 변경 0.

## 12/24 [APP96 D6 R5](internal-lab-phase0-20261212.md#track-d6-r5-20261224) · PARTIAL

후보 271ca156 / 00d729b. 고정 274전형 중 완전 209→213, 미연결 9전형 부분 계산, 입결 23개교·2,884경로·5,706지표. 변경분 격리 검증과 [설치 후보·철회](app-release-89-preparation-20261125.md#app96-track-d6-r5-20261224) 대조 통과. 운영과 실계정 HOLD.

## 12/24 [APP96 D6 R4](internal-lab-phase0-20261212.md#track-d6-r4-20261224) · PARTIAL

후보 6d3dc493 / fea8147. 기존 완전 195→208/273, 추가 전형 1개 별도. 입결 16→21개교, 내신 3,883→4,615지표. 격리 내신 편집·저장·조회, 시험 수정과 최저 갱신, M9과 원성적 분리, APP·WEB 동일 점수 확인. [설치 후보·미설치 확인](app-release-89-preparation-20261125.md#app96-track-d6-r4-20261224). 운영·실계정 HOLD.

## 12/24 [APP96 D6 R3](internal-lab-phase0-20261212.md#track-d6-r3-20261224) · PARTIAL

후보 c60b5047 / 084ccd6. 목표 944/944, 완전 195/273, 내신 연동 3,883지표. 격리 저장 RPC → WEB 원문 연습·복귀 → 새 채점과 홈 갱신을 확인했다. [설치·철회와 급식](app-release-89-preparation-20261125.md#app96-track-d6-r3-20261224) 후보 보존. 운영·실계정 HOLD, 실기기 미검증.

## 12/24 [APP96 대학 심볼·급식 입력](app-release-89-preparation-20261125.md#app96-대학-심볼과-급식-입력-20261224) · PARTIAL

후보 6646d840. 대학 42곳 심볼 및 줄바꿈·키보드 닫기 검증. 본문 LF 허용 SQL 격리 통과. 운영 보류, 실기기 미검증.

## 12/24 [Track D6 R2](internal-lab-phase0-20261212.md#track-d6-필수-대학-20261224) · PARTIAL

후보 8f3552b5 / e91d591. 국민대 학교장추천 두 전형과 경희·이화여대 부분값을 추가했다. 완전 187/273, 부분 64. [R2 설치 후보](app-release-89-preparation-20261125.md#app96-track-d6-20261224)만 적용 대상으로 관리한다. 운영·실계정 HOLD.

## 12/24 [Track D6 필수 대학](internal-lab-phase0-20261212.md#track-d6-필수-대학-20261224) · PARTIAL

후보 28c896b8 / 2c73578. 완전 환산 151→185/273, 목표 853→935/944, 내신 연동 입결 2,505→3,583지표. 합성 내신 입력·비교·최근 이력과 [캠퍼스 보호·격리 철회](app-release-89-preparation-20261125.md#app96-track-d6-20261224) 확인. 실계정·운영·공개 HOLD.

## 12/24 [Track D5 필수 대학](internal-lab-phase0-20261212.md#track-d5-필수-대학-20261224) · PARTIAL

후보 e19c315d / fbe0195. APP 저장→WEB 수정→APP 재조회와 옛 revision 거부 확인. 상세 목표 조회 853/944, 물리 캠퍼스 지정 299개. 기존 정량 83→148/270, 입결 2,307경로 중 1,277경로 내신 연동. 합성 APP·WEB 비교와 재산출, [설치와 철회](app-release-89-preparation-20261125.md#app96-track-d5-20261224) 확인. 실계정·운영·공개 보류.

## 12/24 [Track D4 입시 분석](internal-lab-phase0-20261212.md#track-d4-필수-대학-20261224) · PARTIAL

후보 3fad3853 / f0092e1. 필수 완전 83/270전형, 비교 15개교 2,121경로. 합성 APP→WEB→APP 공통 점수 정정과 WEB 실물 PDF 3문항 재개·채점·분석 복귀 확인. [격리 설치와 철회·출시 플래그](app-release-89-preparation-20261125.md#app96-track-d4-20261224). 운영·실계정·공개 HOLD.

## 12/24 [Track D3 필수 대학](internal-lab-phase0-20261212.md#track-d3-필수-대학-20261224) · PARTIAL

후보 12133f78 / bf549ab. 필수 완전 환산 26개교, 동일 기준 비교 5개교 485경로. 합성 APP·WEB 699→709→703점, [설치·철회](app-release-89-preparation-20261125.md#app96-track-d3-20261224) 격리 확인. 기존 CSV 갱신. 운영·실계정·배포 보류.

## 12/24 [Track D2 필수 대학](internal-lab-phase0-20261212.md#track-d2-필수-대학-20261224) · PARTIAL

[APP·Backend 1fe5a11f](https://github.com/LC3808/legendstudy-app/commit/1fe5a11f686088e46becaf2de5838c6e2bf2cd12) · [WEB 594f799](https://github.com/LC3808/legendstudy-lab/commit/594f7990a090fd1bc1be6f196d71697a54e46d4f). 필수 66행 추적, 전체 후보 880규칙·개인 비교 100경로. 격리 목표·재산출·M9 여정, 양쪽 직접 입력 일치. [설치 후보](app-release-89-preparation-20261125.md#app96-track-d2-20261224)와 변경 화면 기록. 일부 대학 원문·세부 산식 및 실계정 검증 미완료. 운영·공개 HOLD.

## 12/24 APP96 [Track D](internal-lab-phase0-20261212.md#track-d-대학별-환산-20261224) · PARTIAL

공식 산식 89개 범위와 APP·WEB 후보 c8688023/ef4f70d 연동. 격리 SQL 공식 예시 19건, 앱 입력 8건과 웹 2개 사례 확인. 직접 비교 0경로. [후속 승인 및 설치 순서](app-release-89-preparation-20261125.md#app96-track-d-20261224).

## 12/24 [APP96 출시 준비](app-release-89-preparation-20261125.md#app96-출시-준비-20261224) · PARTIAL

PR #18 Wiki 병합. 후보 83735d29·815ff24에 분석·연습 복구와 빌드 조건 반영. iPhone 17 및 로컬 APP·WEB 확인, 경희대 정시 53경로 격리 조회. 운영·실계정·배포·스토어 보류.

## 12/24 [APP96 최종 제품 리뷰](app96-final-review-claude-20261224.md) Claude

bed8e2bb·370da7f·b09db0f9 기준 대조 PASS, §3 수치 coverage_v4.json 일치. P0 0건·P1 8건·P2 13건. 캡처 4종 중 후보 빌드 화면은 1장뿐이어서 강점·보완 판정과 PDF 본문은 NOT_TESTED. 제품 코드 변경 0.

## 12/24 [M9 과목별 분석과 PDF 연습](app67-learning-integration-20261111.md#m9-연습-20261224) · PARTIAL

후보 bed8e2bb·370da7f 푸시. 분류 1,942문항 추가, 17,081문항 격리 설치. 듣기 799문항은 분석 전용. APP·WEB 원문 풀이와 채점·이어 풀기·결과 일치. 실계정 HOLD, 실기기 NOT_TESTED, 운영 설치·공개 0건.

## 12/23 [M9 문항 확대와 목적별 연습](app67-learning-integration-20261111.md#m9-확대-20261223) · PARTIAL

후보 2f0e28d9·2ef95e9 푸시. 수능·모평 6,222문항, 학평 보류 해소 4,062문항을 더하고 기존 67문항을 별도 연결해 15,139문항 격리 설치. A·B·C 분리, APP·WEB B 5문항과 C 3문항 채점 및 집계 일치. 실기기 NOT_TESTED, 실계정 HOLD, 운영·공개 0건.

## 12/23 [M9 과목별 분석·맞춤 세트](app67-learning-integration-20261111.md#m9-맞춤-세트-20261223) · PARTIAL

APP·Backend f7312bf9와 WEB 47dce6f 후보 푸시. 23과목 4,855문항을 분류하고 자료 연결 불일치 67건을 보류했다. 격리 DB 설치 후보 4,788문항. APP·WEB 같은 답안의 5문항 채점과 분석 일치, 3문항 WEB 및 비파괴 철회 확인. 실계정 HOLD, 기기 NOT_TESTED, 운영·공개 0건.

## 12/23 [APP96 최종 UI 개선과 M9 표본](app67-learning-integration-20261111.md#app96-m9-20261223) · PARTIAL

[구조 검토](app96-structure-review-claude-20261223.md)와 [제품 리뷰](app96-product-review-claude-20261223.md) 전문을 보존했다. APP·Backend 0dfd31c3, WEB 1778b9f 후보에 오답·미응답 구분, 입시 한글, 분석 화면과 연계 풀이를 반영했다. 540문항 중 96문항에 근거가 확인됐다. 격리 검증만 진행했다. 기기와 원격 연동은 NOT_TESTED, 실계정과 공개는 HOLD.

## 12/23 [APP96 3차](app67-learning-integration-20261111.md#app96-3차-20261223) · PARTIAL

APP 74de19ed와 WEB 99502ad 후보를 푸시했다. 홈·LAB 그래프와 학생 용어, 목표와 오답 흐름을 개선했다. 경희대 정시 53개 경로는 격리 조회에만 연결했다. 실계정과 운영은 보류 중이다. 기기 잠금과 연결 중단으로 3차 iPhone 미검증, Claude 검토 미완료.

## 12/23 [APP96 2차 통합](app67-learning-integration-20261111.md#app96-2차-통합-20261223) · PARTIAL

APP·Backend 816e4e34, WEB a8231a0 후보. 32개 계약 대조, 학기·학습 그래프와 목표 revision, 반복 손실·논술 집계, 입결 표시 보완. 격리 통합 설치·철회 및 iPhone QA 목표 조작 PASS. 실계정 보류. 추가 운영 설치·일반 공개·스토어 제출 없음.

## 12/23 [Track C 다년도 이력·반입 후보](internal-lab-phase0-20261212.md#track-c-v2-20261223) · [APP96](app67-learning-integration-20261111.md#app96-20261223)

APP·Backend ae18462a 및 WEB a774b43 후보. 이화여대와 경희대 1,129항목 추가. 208시리즈·67일정 후보, 이월 가능 7,921값 분류. 격리 설치·조회·철회 PASS. 운영 미반입, 실계정 보류.

## 12/23 [Track C 공식 발표 이력](internal-lab-phase0-20261212.md#track-c-v2-20261223)

APP 813217fb · WEB 3ff4aa2 후보. 경희대 2026년 2,726항목, 양년 106시리즈, 연세대 일정 19건 추가. 시행계획 288값 해소. 격리 검증만 완료. 개인 비교 0건, 운영 반입·공개 없음.

## 12/23 [APP96 개인화 QA](app67-learning-integration-20261111.md#app96-20261223)

APP 7cd34760 및 검사 ef7c3a89, Backend 후보 3052fe9a, WEB a59bff6. iPhone 격리 6건 통과. Android NOT_TESTED. 성적 시뮬레이션·문항 손실·재풀이·논술·학습·목표 비교 연결. 실계정 보류, 운영 변경과 배포 없음. 이전 [WEB LAB 실계정](suneung-lab-manual-score-input-ui-2026-12-16.md#web-실계정-검증-20261222) d492001은 별도 이력.

## 12/23 [Track C 입결 후보](internal-lab-phase0-20261212.md#track-c-v2-20261223)

3132a9f1 정시 5개교와 경북대 보류분에서 비공개 후보 375묶음 3,884항목 추가. 격리 DB 검사·롤백 PASS. 운영 반입·공개 0건.

## 12/23 [입시 LAB 운영 QA](internal-lab-phase0-20261212.md#track-c-v2-20261223)

QA 전용 RPC 8개 동시 설치. 운영 사후 검사와 Flutter 저장소↔비공개 WEB 목표 교차 확인, QA 생성분 정리. 활성 대학 192곳. cfd2ce1a 추가 후보 운영 반입 0건. 실기기 NOT_TESTED, 공개·환산·Worker 보류.

## 12/23 [입시 LAB 자료 대조](internal-lab-phase0-20261212.md#track-c-v2-20261223) · [APP95](app-release-89-preparation-20261125.md#app95-v4-20261223)

4bdfa8d6 신규 8개 RPC QA 제한 격리 확인. 회원교 187/197, 추가 모집값 25,946개·비율 1,423행 출처 검사 통과, 18개교 입결 후보 분리. 운영 DB·공개 대기. APP95 Android 출시 및 iOS 심사 대기 확인.

## 12/23 [입시 LAB 사전 검사](internal-lab-phase0-20261212.md#track-c-v2-20261223) · [APP95 콘솔](app-release-89-preparation-20261125.md#app95-v4-20261223)

설계 PR #15 병합 c1087dfa. 운영 01 읽기 전용 PASS, 설치·배포 미실행. 1cb1547d에서 2028 모집값 37,588개와 정시 비율 1,454행을 비공개 후보로 추가하고 변경 감지 연결 준비. APP95 Android 검토 중, iOS 제출 준비 화면 확인.

## 12/23 [입시 LAB V2](internal-lab-phase0-20261212.md#track-c-v2-20261223)

APP·Backend 013b75f1, WEB a025c8e 전용 브랜치에 구현. 독립 목표와 공개 입결, 격리 SQL 적용·롤백 및 클라이언트 검증. 운영 변경·실계정 교차 검증·출시 대기.

## 12/23 [APP95 시뮬레이터와 최종 서명본](app-release-89-preparation-20261125.md#app95-v4-20261223)

iPhone 17 Pro·Android LS_phone에서 v4 운영 180회와 자동채점 3,952개 조회, 위젯·내신 간격·PDF UI 확인. 351d08d1 양 OS 재빌드 및 서명 검증 완료. 실기기 QA·업로드·제출 대기.

## 12/23 [APP95](app-release-89-preparation-20261125.md#app95-v4-20261223) PARTIAL · 운영 DONE

[v4 채점 3,952](task03-result-ux-20261111.md#카탈로그-v4-20261223) · [PDF 2,270](operations-commercial-20261113.md#pdf-1425-20261223) · WEB fa96a06 운영 반영. 양대 콘솔 94 출시 확인. 95 서명본 유지, 기기 QA·제출 대기. C0 보존 DONE, 원문 검색 종료.

## 12/23 [입시 C0 원문](internal-lab-phase0-20261212.md#입시-c0-20261223) PARTIAL

기존 압축본 미발견. 재수집 52개 중 SHA256 일치 27개·상이 25개 분리 보관. 입결 13,551개 재추출 일치. 원문 Git 반입 없음.

## 12/23 [APP95 v4](app-release-89-preparation-20261125.md#app95-v4-20261223) PARTIAL

351d08d1 양 OS 재서명, WEB fa96a06, APP 데이터 450da223. 구버전 목록 보존 PG PASS, 예상 등급 29 추가, 원점수만 114. 운영·실기기·제출 대기.

## 12/23 [입시 C0](internal-lab-phase0-20261212.md#입시-c0-20261223) 자산 보존 DONE

e782a722 → eb62cf6c 55개 추가·1개 동일. SHA256 56/56 및 5개 집계 PASS. 원문 실물 NOT_TESTED. 운영·UI 변경 없음.

## 12/23 [APP95](app-release-89-preparation-20261125.md#app95-20261223) PARTIAL

스토어 1.0.12 확인. c38e21b5 양 OS BUILT, fed9e8d7 PDF 추가 후보 1425, ed83b645 2015~20 채점 후보 2039·등급 1896. 기기·구버전 보호·운영·제출 대기. 2014 이전 보존.

## 12/23 [차기 APP](app-release-89-preparation-20261125.md#차기-확장-20261223) 90d59c9c PARTIAL · 홈 내신, PDF 승인 대기, 과거 채점 검증 중.

Flutter 61, Deno 48, 격리 PostgreSQL, 과거 추출 2 PASS. 운영 변경 없음.

## 2026-12-22 [WEB LAB](suneung-lab-manual-score-input-ui-2026-12-16.md#web-실계정-검증-20261222) DONE

d492001 운영 배포. 수능 등급·점수 오른쪽 정렬, 논술 공개 자료·시험지 PDF·성적 정정 반영 복구, 경계 검사 오탐 3건 수정. QA 실채점·내신 저장·분석·목표 등록 및 APP↔WEB 수능 확인. 내신 APP↔WEB 실기기 대조와 QA 기록 정리 완료. APP 성적 정정 간격 78e05867 → be86b5f0. 20dp 및 9등급제 렌더링 확인·미출시.

## 2026-12-21 [WEB LAB](suneung-lab-manual-score-input-ui-2026-12-16.md#web-lab-20261221) PARTIAL

6666d15 Pages 726a43d6 운영 배포. 95 PASS, PC·모바일 비로그인 점검. 운영 QA 계정과 APP 동기화 대기.

## 2026-12-18 APP94 격리 연결 v5 PARTIAL

[실물 서비스 v5](internal-lab-phase0-20261212.md#실물-서비스-v5-20261218). 앱 35f85c99, Worker ab5fa0ee. 실물 23문항 저장·재시작·소유자 조회·철회 확인. 실기기와 운영 연결 대기.

## 2026-12-18 94 실기기 검수 PARTIAL

[게시 버튼 48dp 및 양 OS 수정본 d20d06ea](app-release-89-preparation-20261125.md#94-게시-버튼-수정-및-iphone-검수-20261218). iPhone 홈·키보드·짝수형 저장 후 재조회 확인. 사진 게시 생략, 미제출.

## 2026-12-18 APP94 디지털화 v4 PARTIAL

[실물 무인 처리 v4](internal-lab-phase0-20261212.md#실물-무인-처리-v4-20261218). Worker b3c38572. 최초 자동본 22/23, 조사 검사 보완 후 텍스트 23/23. 격리 저장 확인. 운영 연동·일반화 대기.

## 2026-12-18 1.0.12(94) PARTIAL

[급식·수능·홈 cb0d9adb 양 OS 서명 빌드](app-release-89-preparation-20261125.md#1012-94-20261218). Analyze·Flutter·격리 SQL·서명·체크섬 PASS. 내신 개발 브랜치 홈 7a914cb9 반영. 실기기·비공개 번호 확인 대기, Owner 미제출.

## 2026-12-18 APP94 문항 판독 PARTIAL

[실물 AI 판독 v3](internal-lab-phase0-20261212.md#실물-ai-판독-v3-20261218). 앱 c68c86a4, Worker 781b7b0d. 비공개 1회 한정. 재판독 후 23문항 텍스트 일치, 그래프 잔획과 무인 운영 보류.

## 2026-12-18 APP94 실물 분할·재조판 PARTIAL

[정제 v2·자동본 배포 보류](internal-lab-phase0-20261212.md#실물-분할과-재조판-v2-20261218). 실물 8쪽과 23문항 검수 전사 재사용. 인쇄선 손실과 수식 오독 확인. 외부 API 0회, 운영 변경 없음.

## 2026-12-18 급식 자랑 PARTIAL

[급식 자랑 작성 수정](roadmap-monetization-and-in-app-learning.md#급식-사진과-키보드-20261218) 14f9eeb2. 큰 PNG 자동 축소, 글상자 아래 게시, 키보드 닫기. Flutter 20 PASS.

## 2026-12-18 내신 LAB 콘텐츠 확보 설계 DONE

[학원 콘텐츠 파트너](internal-lab-system-spec.md#학원-콘텐츠-파트너-20261218)와 공통 Registry 기여 귀속·보상·확보 지표를 연결했다. 기관 기능과 지급은 HOLD. APP94 실물 정제 PARTIAL 유지.

## 2026-12-18 APP94 공통 문항 설계 · 실물 정제 PARTIAL

[학원 확장 설계](internal-lab-system-spec.md#학원-교재-확장-20261218) 반영. [실물 제2판](internal-lab-phase0-20261212.md#실물-정제-제2판-20261218) 두 줄 선지 포함 115개 위치 확인. 겹친 획 검수 잔여. 기관·결제 HOLD.

## 2026-12-18 APP94 실물 정제 PARTIAL

[비공개 8쪽·23문항](internal-lab-phase0-20261212.md#app94-문서-정제-20261218) 자동 정렬·번호 확인, 검수 마스크 및 수식 대조 조판. 겹친 획과 실기기 QA 잔여. 운영·빌드 변경 없음.

## 2026-12-18 APP94 시험지 자동 입력 PARTIAL

[촬영 우선·과목 매핑](internal-lab-phase0-20261212.md#app94-첫-장-인식-20261218) APP 합성 47·격리 서버 100 PASS. 실자료 인식률·기기 QA 대기. 운영 변경 없음.

## 2026-12-18 APP94 전 과목 기출 PARTIAL

[무료 기출과 AI 범위 분리](internal-lab-phase0-20261212.md#app94-전-과목-20261218). 합성 백엔드 96·APP 19·WEB 6 PASS. 실자료·운영 적용 대기, 지급 HOLD.

## 2026-12-18 6개년 등급 DONE

Owner 승인 후 40건 추가 APPLIED. [채점·등급 각 1913/1913](task03-result-ux-20261111.md#후속-등급-보완-20261218). APP93 운영 RPC 43건 PASS, QA ROLLBACK. 신규 빌드 없음.

## 2026-12-18 후속 PARTIAL

[등급 근거 43개](task03-result-ux-20261111.md#6개년-20261218) 수학 3 운영·40 승인 대기. [관리자 목록·분석·CSV 배포](admin-data-task11.md#데이터별-조회-20261218) Chrome PASS. [APP94 통합](suneung-lab-manual-score-input-ui-2026-12-16.md#app94-통합-20261218) 38 PASS, 미빌드.

## 2026-12-18 APP93 출시 확인 및 6개년·관리자 PARTIAL

[APP93 양 OS 출시](app-release-89-preparation-20261125.md#app93-출시-확인-20261218). [채점 1913·등급 1870 운영](task03-result-ux-20261111.md#6개년-20261218), [관리자 DB·WEB 배포](admin-data-task11.md#학습성적-20261218). 미완 등급 43, 양형 앱 후보·관리자 다운로드 검증 잔여. APP94 보존.

## 2026-12-16 APP94 회원 연결 PARTIAL

[회원 RPC·비공개 Storage 운영 적용](internal-lab-phase0-20261212.md#app94-회원-연결-20261216). Backend 932ce62d. 합성 파일 정리 완료. 실제 학교 시험지, 상시 처리 및 화면 검증 대기.

## 2026-12-16 APP94 비공개 연결 PARTIAL

[시험지 검수와 PDF 전달](internal-lab-phase0-20261212.md#app94-비공개-연결-20261216). 격리 79 PASS. 운영 테이블과 버킷 미설치. 검수 계정 간 실서비스 확인 대기.

## 2026-12-16 APP94 개인 수업 자료 PARTIAL

[국영수 우선 및 세 가지 입력](internal-lab-phase0-20261212.md#app94-수업-자료-20261216). APP f6f1010e, Backend 12a7bdee, WEB 4f1a710. 격리 73 PASS. 실제 자료·유료 생성 대기.

## 2026-12-16 APP94 학교별 시험지 PARTIAL

[선별 통합·검증](internal-lab-phase0-20261212.md#app94-시험지-20261216) APP ac549672, Backend e11b917b, WEB 7838f31. 격리 58 PASS. 실제 시험지·배포·유료 호출·실지급 없음.

## 2026-12-16 APP93 정식 빌드

[내신 운영·WEB](internal-lab-phase0-20261212.md#app93-2026-12-16) 성적·목표 ON. [74326bb0 양 OS 서명 빌드](app-release-89-preparation-20261125.md#app93-2026-12-16) 완료. Owner 제출 대기. 12/30 이후 탈퇴 삭제 확인.

## 2026-12-16 APP93 운영 연결 PARTIAL

[수능 직접 입력 운영 CRUD와 양 OS 화면](suneung-lab-manual-score-input-ui-2026-12-16.md#app93-운영-연결-2026-12-16) · [선택 UI](personalization-motion-ux.md) eccf2830 · [내신 전용 키·자체 제작 예시 8문항, 실제 기출 미검증](internal-lab-phase0-20261212.md#app93-운영-연결-2026-12-16) b67f57d9. 내신 운영 OFF, 신규 결제 HOLD.

## 2026-12-16 APP93 수능 LAB PARTIAL

[제품 01d0c0dd와 Flutter 검증](suneung-lab-manual-score-input-ui-2026-12-16.md). 내신·[순위](app82-post-rc-ux-20261112.md#app93-공부-순위)·[달력](home-personalization-and-events.md#app93-calendar-toggle) 통합. 운영 DB 대기, 기기 미검증.

## 2026-12-16 APP93 D-Day

[달력 아이콘·제목 터치](home-personalization-and-events.md#app93-calendar-toggle) 26건 통과, APP93 통합 대기.

## 2026-12-16 APP93 공부 순위 PARTIAL

[학습 하단 개인·학교 순위](app82-post-rc-ux-20261112.md#app93-공부-순위) 55건 통과. 출시 후보 통합 및 실기기 확인 대기.

## 2026-12-16 자료 찾기 시험명 PARTIAL

[검색 결과 표시 누락 수정](ingestion.md#자료-찾기-시험명-20261216). 41건 통과, 차기 빌드 대기.

## 2026-12-15 APP92 공부 시간 배너 간소화 PARTIAL

[3a37851b 최종 서명본과 제출 상태](app-release-89-preparation-20261125.md#app92-급식-최종-20261215). 홈 기간 생략, 배지 축소.

## 2026-12-15 APP92 급식 운영 검수와 D-Day 강조 PARTIAL

[0fbf3099 ON 정식 빌드와 제출 상태](app-release-89-preparation-20261125.md#app92-급식-최종-20261215). 즉시 공개, 신고만으로 숨김 없음, 알림 OFF. 실기기 게시·신고·차단과 실제 사진 정리 확인.

## 2026-12-15 급식 자랑 운영 공개 PARTIAL

[서버 ON·알림 OFF, 사진 경로 보호와 실기기 진입](app-release-89-preparation-20261125.md#app92-급식-운영-검수-20261215). 실사진 검수 전 정식 ON 빌드·제출 보류.

## 2026-12-15 APP92 실기기 수정 PARTIAL

[43eed720 양 OS 재빌드·기기 검수](app-release-89-preparation-20261125.md#app92-실기기-수정-20261215). 홈·학습·전체 순위 개선, 승인된 게시일 2건 적용. 이전 제출 파일 대체. 스토어 91 확인, 92 미제출·급식 OFF.

## 2026-12-15 APP92 양OS BUILT · Owner 직접 업로드 대기

[최종 검수와 파일](app-release-89-preparation-20261125.md#app92-최종-파일-및-검수-결과). Android 네이티브 설정 수정·실수신 확인, iOS 기존 IPA 유지. 업로드·심사 제출 미진행.

## 2026-12-15 APP92 실기기 자체 검수 PARTIAL

[기기별 확인 결과와 제출 조건](app-release-89-preparation-20261125.md#app92-실기기-자체-검수-및-심사-대기). 양쪽 QA92 실행, 정식90 보존. 실계정·Android 수신 대기. 내부 테스트 취소, 양OS 미업로드·미제출.

## 2026-12-15 APP92 내부 검수 준비

[Store 번호·공개 선언 확인](app-release-89-preparation-20261125.md#app92-내부-테스트-준비--2026-12-15). Play 92 검색 결과 없음, Apple 로그인 필요. 양OS 미업로드·미제출, 급식 OFF.

## 2026-12-15 APP92 양OS BUILT · 운영 연결

[1.0.10(92) 서명·보관·운영 범위](app-release-89-preparation-20261125.md#app92-정식-서명-빌드-및-운영-연결). 개인 순위와 회원 KPI 설치, 관리자 WEB 운영 조회 완료. Store 제출·급식 공개 없음.

## 2026-12-15 학교·관심 대학 선택 후속 등록

[Phase 1.2](personalization-motion-ux.md)를 APP92 출시 후 내신 LAB 통합 범위로 기록했다. 제품 변경 없음.

## 2026-12-15 APP92 통합 PARTIAL

[홈 수능 LAB·주간 순위·출시 확인](app-release-89-preparation-20261125.md#app92-홈과-순위-통합). 0a8ce777 전체 2972 PASS, 기존 9 SKIP. 운영 개인 RPC·서명·실기기·제출 대기.

## 2026-12-15 APP92 답안과 무료 오답 연결 PARTIAL

[답안 필터·복습 복귀](task03-result-ux-20261111.md#app92-답안에서-오답-상세로) · [원본 검증 범위](task03-mixed-scoring-20261111.md#app92-원본-문항-연결-확대). 후보 31cc93b1, 운영 변경 없음. 로그인 실기기 검수 대기.

## 2026-12-15 앱 이용 분석과 회원 성장 PARTIAL

[운영 실측 및 후보](app-usage-analytics-implementation-20261115.md#2026-12-15-앱-수신과-계측-확대). APP 121ba3a1·내신 dd5d3eb2·WEB b815269 검증, 운영 미배포. Android 수신 확인 필요.

## 2026-12-15 급식 사진 정리 5단계 운영 적용

[기존 패키지 및 결과](roadmap-monetization-and-in-app-learning.md#app92-20261215). 15분 예약 1건 등록, KST 10:15 첫 자동 호출 200·빈 큐. 격리 PG17 10 PASS. 기존 예약·Secret 보존, 급식·알림 OFF. 운영 실사진 삭제 미시험.

## 2026-12-15 APP92 수능 LAB 결과와 오답 복습

[통합 후보 284021de · UI 및 원본 PDF](task03-mixed-scoring-20261111.md#app92-수능-lab-결과와-오답-복습). 회귀264·버튼 보완58·PDF7 PASS, 변경분 분석 clean. 실계정·실기기·서명빌드 대기. 운영 변경 없음.

## 2026-12-13 — Claude 독립 통합 리뷰 결과 공식 반영 (Owner 승인)

Owner 승인으로 12-12 급식 단독 리뷰와 12-13 APP92 통합 리뷰 결과를 공식 Wiki에 선택적으로 반영했다. 검토 `b99a5c6b`(급식+D-Day)·`06a5a395`(내신 LAB)·main `a46fef28`. **급식 P0는 과거 문제이며 해소를 재현 확인했다**(비로그인 4경로 NOT_FOUND, `visible()` NULL→false) — 현재 미해결 아님. `deployment_guard.sql`이 worker 배포 순서 P2를 해소. 달력 UI/UX 검토 종료(방점 유지·개인 D-Day 미복제 코드 검증). **차단: `flutter test` 2,933 PASS/9 skip/6 FAIL(exit 1)** — D-DAY 단언 4건(플래그 ON에도 실패)·급식 플래그 미가드 2건, analyze clean. 급식 진입 버튼 어포던스 개선 권고. 내신 LAB 머지 충돌 20파일(main→통합은 충돌0). 운영 SQL: 급식 미적용, 달력 동기화는 12/13 적용 완료이므로 `calendar-sync-install.sql` **재실행 금지**(rollback 선행). APP92 권장 범위 = 급식 자랑 + D-Day. 호스티드·실기기·실계정은 NOT_TESTED, AI API 401은 미해결. 제품코드 병합·수정0, 운영 적용0. Claude 리뷰 작업 종료. [전문](roadmap-monetization-and-in-app-learning.md#app92-integration-review--20261213)

## 2026-12-12 — 내신 LAB 소비자 UI 품질 개선

제품ee9bec26 전용브랜치. 12주요화면·공통여백/타이포·숫자/차트·간결한 입력/대학/PDF/인사이트 적용, 전23장byte보존·후73장. Flutter3047PASS/11SKIP·AnalyzePASS, WEB실제86.50→88.00/원본보존·PDF확인. WEB/별도AndroidQA BUILT, 운영·APP91·Backend변경0. 물리촬영제외·Hosted/Owner시각검수잔여. [개별 전후](internal-lab-ui-spec.md#2026-12-12-소비자-ui-품질-개선)·[구현/검증](internal-lab-phase0-20261212.md#ui-quality-runtime--2026-12-12).

## 2026-12-08 — APP90 최종 정보 위계 폴리싱


## 2026-12-12 — 내신 Track A/B/C 실제 구현

제품04b98ff1 전용브랜치 push. 목표CRUD·공식2028부분환산/미래학기·개선순위, 무료학교PDF검색/열람/다운로드/기여, 개인인사이트·peer기반OFF 구현. Flutter3036/11SKIP·SQL318·Rule98·HTTP11PASS·AnalyzePASS. WEB목표86.50→가정88.00 및PDF다운로드 확인, iOS단일합성표27/27자동PASS. WEB/별도AndroidQA BUILT, 물리촬영은Owner자동검증한정. APP91/운영변경0·연구/셀티/결제HOLD. [구현·화면·한계](internal-lab-phase0-20261212.md#track-abc-runtime--2026-12-12).

제품 `e403f2cd6d9ff98bc83726013391196adf25f5ca`. 공통flat·홈 브랜드·통계 요약/차트·LAB 아이콘·자료/MY/알림 목록 정리. 전체2841PASS/9SKIP·AnalyzePASS·렌더62PASS, 18개별+8전후. 운영/지급/Store변경0, 실기기·업데이트·시각승인·Claude2대기. [근거](student-activation-ui-20261130.md#2026-12-08-app90-최종-정보-위계-폴리싱).

## 2026-12-08 — 카드 경계와 성적 행 구분 보강

## 2026-12-08 APP90 Claude 리뷰 및 PHASE3

R1조건부시험정보/R2실제조작/R3분단위Semantics/긴CompactFilter 보완, PHASE3 홈·자료·타이머·통계·MY 구현22e67a62. 전체2816PASS/9SKIP·AnalyzePASS, 합성Flutter전후15렌더. 실기기연결불가Owner확인·신규설치QA NOT_TESTED, PHASE4화면승인후. DB/지급/운영/Store변경0. [근거](student-activation-ui-20261130.md#2026-12-08-claude-독립-리뷰-반영-및-phase-3).

Owner 실기기 피드백에 따라 fe1f22f4로 테두리·구분선·약한 그림자 수정. 전체2799PASS/9SKIP·AnalyzePASS, 양OSQA1.0.8(90) 설치. iPhone잠금으로 수정화면검수NOT_TESTED. 제품계약/운영변경0. [화면·근거](student-activation-ui-20261130.md#2026-12-08-owner-실기기-피드백-경계선-보강).

## 2026-12-08 — PHASE1/2 양OS QA 및 개별 화면

구현 b0e70b8b 보존, 캡처 테스트 aec7b97c. Android/iPhone1.0.8(90) 별도QA빌드·설치·일반앱복원PASS. 기기fixture 각7PASS, 테스트21PASS·AnalyzePASS. 실계정저장/업데이트 검증과 구분, 디자인승인/PHASE3/Store HOLD. [개별14장](student-activation-ui-20261130.md#2026-12-08-phase-1-2-양os-실기기-디자인-검수).

## 2026-12-08 — APP90 공통 디자인 및 우선 7화면

구현 `c9f70f01`: Light Refined 공통 테마·LAB/성적/모의고사/OMR/결과. 실제 Flutter 전후7·크기/큰글자21PASS, 전체2799PASS/9SKIP·AnalyzePASS. 새 빌드/실기기NOT_TESTED, 운영변경0. Owner 방향 확인 후 PHASE3/4, 기존 기능·배지·설명 보존. [검수판](student-activation-ui-20261130.md#2026-12-08-app90-light-refined-phase-1-2).

## 2026-12-07 — 배지·ACK 승인 단위 및 잔여 성적 QA

배지24검수판/미확정정책·OFF설치/dry-run·실지급 분리, 삭제ACK독립전환범위 최종제출. 기존G/H16파일hash일치. Android영어19/20·한국사9/10경계와저장/재실행회차PASS, iPhone기존성적재실행Owner확인. Owner후속LAB카드통일35PASS,기존설계재탐색0. 운영배포/배지/ACK변경0. [실제검수·E18부분근거·잔여](task03-result-ux-20261111.md#2026-12-07--잔여-절대평가-및-저장복원-qa).

## 2026-12-07 — iPhone QA 후속 UI 수정

과목 선택과 시험시간 동기화, root 결과 overlay→수능 LAB 이동 수정. Owner LAB순서/문구/논술CTA 간소화 반영. 변경범위50PASS·Analyze/양OS QA빌드PASS·iPhone시간/성적이동Owner확인, 운영데이터/배포0. [근거·검수 상태](task03-result-ux-20261111.md#2026-12-07--owner-iphone-qa-시간-설정성적-이동-및-lab-간소화).

## 2026-12-06 — 승인된 성적 DB A 운영 적용

19:45:42 KST Migration20261206104542. 2테이블/조회RPC2/357기존참조·captureON. 기존347함수·권한/RLS·성적30/답안보존,authenticated 계약10PASS(테스트rollback). iPhone동일계정 재실행까지 Owner확인. 고1/2 Registry는존재하나 채점공개0,후보20/31과목 운영미적용 확인. B/C/D·과거소급·배지·ACK·배포0. [검증·원복·다음일](task03-result-ux-20261111.md#2026-12-06-성적-db-a-운영-적용).


## 2026-12-06 — APP90 자료86·수능 LAB 연결·기기 검증

구현 `c8987580`. 45시험932선택단위 재정의, 신규86/2210·A18C68 후보, 기존30 dry-run A1C29. Flutter2761/9SKIP·DB1322/경계3362·G51/H26·Android서명AAB/iOSunsignedcompile PASS. LAB준비중route수정·iPhone별도QA. Owner필터실패→운영A RPC부재확인,적용승인대기. Emulator게스트채점/성적복원PASS. 기존APP89/사용자기록보존,운영0. [통합 결과·SQL·남은일](task03-result-ux-20261111.md#2026-12-06-app90-자료-확대-및-통합-검증).


## 2026-12-06 — 절대평가·자체 추정·소수 배점 구현

구현 `b2a40c0f`. 공식A18키/D3후보·C재사용, DB 이력/소수정확계산·Native연결. Flutter2761/9SKIP·Analyze/개발빌드PASS, DB161/경계618·자료SQL539, 운영0. 키254→206보고정정,655=186+22+13+3+431. 기존30 dry-run A1/C19/E10. [상세·후속·SQL](task03-result-ux-20261111.md#2026-12-06-등급-정책-보완-및-소수-배점).

## 2026-12-01 — B 운영조회 복구 확인·A 실제 배포 경로 정정

Owner14:21 정상확인,개인list/count200·공지9개기존계약일치·B Migration이력잔여. A는Supabase Edge v38이며기존혜택진단보존후보710f400/63PASS 준비. Cloudflare403별도,운영변경0. [Owner SQL원문·배포명령·전환절차](notification-loading-fix-20261111.md#2026-12-01-b-운영-복구-종료-및-a-최종-전환-패키지).

## 2026-12-01 — ACK 토큰 수정·독립 B SQL 제출

A01–18격리/Mock PASS, Worker62PASS/check PASS. 토큰fencing·sink계약보존·개별재처리/감사·정지원복/재적용. Worker는개발브랜치5f7dfa7, 공식main은후보SQL·검증·Wiki만. B 원문변경없이제출. 운영/배포/스케줄/지급0. [전환절차·한계](notification-loading-fix-20261111.md#2026-12-01-토큰-ack-구현-및-독립-b-제출).

## 2026-11-30 — ACK 최종 경계 검토: A 적용 HOLD

새 claim 뒤 지연 ACK 결함 추가 격리 재현. 기존 검사 누락 정정, 토큰 fencing·소진 감시/재처리·기록 보존 재적용 필요. 운영 변경/배포0. [근거](notification-loading-fix-20261111.md#2026-11-30-a-최종-경계-검토--apply-hold).

## 2026-11-30 — 학생 활성화 UI/UX 설계 (Claude)

고1·고2 배지·통합 알림센터 UI/UX 9개 결과물 설계. 등급=프레임 형태·분류=심볼 배지 디자인 시스템, Catalog25 화면, MY 컬렉션·상세·진행률·비차단 묶음 축하·홈 release-hold 카드, 알림 세 필터·공지 직접표시·부분실패/캐시 상태, 접근성·Codex 명세. 기존 Owner Catalog·조건·등급·색·정책 변경0, 운영DB·지급·배포0, 88/89보존. [명세](student-activation-ui-20261130.md)·[시각 HTML](student-activation-ui-20261130/badge-design-system.html). DESIGNED/NOT_IMPLEMENTED.

## 2026-11-30 — 학생 활성화 P0 A/B 구현·격리 검증

기준0dc2162. ACK 보호 예외·claim/backoff 및 기존 inbox 소비 SQL을 별도 준비, terminal 변조/동시성/독립원복 PASS, Flutter47PASS·analyze PASS. 기존8건 sink 수신 확인/운영 변경0. 배지25개 원천·승인상태 및 지급 엔진/Claude 계약을 기존 Wiki에 통합. 별도 신규릴리스,88/89보존. [적용 패키지와 검증](notification-loading-fix-20261111.md#p0-ab-owner-적용-패키지--2026-11-30).

## 2026-11-26 — 학생 첨삭 진입 P0 원인 확정

QA 학생 잔액95 조회 정상/서강 availability503 재현. Registry JWT EXPIRED를 안전한 진단 로그로 확정, Finance와 구분. WEB513e641f/Pages5fd50a21 진단만 배포, 정적3207경로·설정 보존. 관련79검증·타입검사 PASS. 실제 제출/차감0, Owner credential 갱신 대기. [근거 및 복구 절차](finance-auth-renewal-20261117.md).

## 2026-11-25 — 독립 인수인계 최종 PASS

첫 검토 FAIL의 과거 APP82/HOLD 라우팅을 정정하고14개 회귀검사 PASS. 독립 검토11/11 PASS, 공식main 원격 반영·출시 ancestry·제품88불변 확인. [결과](project-cross-review-20261125.md).

## 2026-11-25 — 공식 main Wiki·릴리스 정상화

출시88 main FF, 기존88 기록에 양OS 실제출시 회수, current 모순 정리·역사 보존, 누락 Wiki83개 통합. 검사13테스트 PASS·운영변경0. [구현·검사·독립 인계](project-cross-review-20261125.md).

2026-11-17: [PDF P0](pdf-white-screen-hotfix-20261117.md) 다운로드 가능 자료 본문 높이0을 위젯/Android에서 재현. 운영 파일 A/B 정상 바이트 확인, Column 최소 높이 수정. Owner 화면 확인 중단·직접 스토어 업데이트 지시.1.0.6(88) IPA/AAB서명·2632 PASS/9 SKIP/0 FAIL·analyze·Android네이티브2 PASS.실기기 NOT TESTED,제출0.

2026-11-16: [APP105(87)](app105-build87-release-20261116.md) 종료 배너 제거·signed IPA/AAB·2629 PASS/analyze PASS·iPhone 업데이트 및 Owner PASS. Apple 개인정보9종 게시·Play 초안 저장. GA4 PDF 수신. PAUSED/제출 HOLD 유지.

2026-11-16: [1.0.5(86) 최종 출시 준비](app105-store-preparation-20261116.md). 산출물 해시·원격Git·고정SDK2629 PASS/analyze 확인, 신규 menu_click10건 수신, Play 신고 초안 보완, Apple 게시/스토어 제출0. 실기기·신고 잔여 명시.

[APP105 통합·QA·출시 준비](app-release-105-readiness-20261115.md): 2629 PASS/9 SKIP, iPhone12 84→85 설치·실행 PASS, 화면·신고 확인 대기, 제출 없음.

2026-11-15: [운영 정합성·지원 삭제·요약 캐시](operations-integrity-20261115.md). 지원 목록 파생 요약으로 갱신 누락 수정, 기존 기록 접근·삭제 UX 개선. Flutter20 PASS. 운영 데이터 직접 변경·스토어 제출 없음. 단말 검증 NOT TESTED.

## 2026-11-14 — 논술 LAB 관리자 조회 1차

[구현·계약·운영 조사](admin-lab-operations-20261114.md). 요청순 서버정렬/회원이력/원본답안·결과/처리추적/기존검수 연결. SQL 격리 검증,운영58회 중47완료·10실패·1진행·베타1. 원장·엔진 변경0. Owner 직접 실행 위임으로 R1 운영 적용·원장/회차 해시 보존 PASS. WEB698baa47/source3d19c03 운영·관리자 실제 답안/결과/검수 연결 PASS. 원장/엔진 변경0(DONE).

## 2026-11-13 — temp_file_limit P0 추적

[조사 근거](supabase-temp-incident-20261113.md): 18건 모두 postgres_exporter/supabase_admin/PID2973075/query_id-8285757822602875730. cron·Edge 이력 및 EXPLAIN 대조, 통계 reset으로 사고 전 비용 복원 불가. 진단 SQL 숫자 조회 showtext=false 적용·전체 READ ONLY 실행 PASS, EXPLAIN ANALYZE 2.106ms/temp0. 522·재시작 인과관계 및 호스트 원인 미확정, 지원 요청 초안 미전송. 운영 설정/데이터/cron/Compute 변경0.

## 2026-11-13 — APP84 Owner 확인·main 통합 승인

Owner 로그인 화면 확인 후 main 병합/Push 승인. [통합 근거](auth-verification-ux-hotfix-20261113.md#owner-확인-후-main-통합--2026-11-13): 최신main9f533d2가 hotfix 조상, 충돌0·제품 트리/배포 소스 동일·IPA/AAB 해시 PASS. fast-forward/일반 Push로 통합하며 스토어 업로드는 Owner 담당. 운영/바이너리 변경0, 실제 계정 로그인·Android 기기 NOT TESTED 유지.

## 2026-11-13 — APP84 iPhone 로그인 UI·Android AAB

[실기기·Android 후속](auth-verification-ux-hotfix-20261113.md#iphone17-업데이트로그인-ui-및-android-빌드-후속): Owner 승인으로 iPhone17 Pro Max83→84 삭제 없는 업데이트·실행/로그인 안내 숨김 PASS, 계정 로그인·로그아웃·초기화0. Android 생성 registrant 잔여 참조 재생성 후 동일 소스 AAB/서명·16KB 검증 PASS. 기존 APP83 해시 보존. 실제 인증/Android 기기·스토어 NOT TESTED; main/운영/스토어 변경0.

## 2026-11-13 — APP84 서명 IPA 완료

[로그인 UX hotfix 빌드](auth-verification-ux-hotfix-20261113.md#최종-서명-ipa-완료): Owner ASC 로그인 후 최신1.0.3(83)/처리 중84 없음 확인, 1.0.4(84) 확정. 제품 소스8195bb0, 배포 서명·동일 entitlement·버전/설정/UUID 검사 PASS. APP83 해시 보존, hotfix 브랜치만 Push. main/운영/설치/업로드/제출0. 실기기·실제 Auth·스토어 E2E NOT TESTED, Owner 최종 승인 대기.

## 2026-11-13 — 로그인 인증 안내 P0 hotfix

[원인·조건부 재발송·오류 분류·검증·빌드 게이트](auth-verification-ux-hotfix-20261113.md). APP83 제품 소스/최신 main 대조 후 독립 hotfix 브랜치에서 수정. 가입 직후/실제 미인증 응답만 안내, 오류별 카피와 20초 제한. 운영/회원/세션 저장/온보딩 계약 변경0. 전체2601 PASS/8 SKIP/0 FAIL·Analyze/Wiki PASS. 소스5059c88 hotfix 원격 Push 확인, iOS unsigned compile PASS/APP83 산출물 보존. ASC 로그인 만료로1.0.4(84) 중복 조회·번호 확정/서명IPA 대기(PARTIAL), main/스토어 승인 전 보류.

## 2026-11-12 — APP83 iOS 심사 신청 완료 Owner 확인

Owner가 “ios도 신청완료”로 직접 제출 완료를 확인했다. [APP83 플랫폼별 상태](app83-store-handoff-20261112.md#스토어-제출-후속--2026-11-12)에 Owner 보고 근거로 반영했다. Android는 앞서 심사 전송 요청 완료·자동 검사 중을 Console에서 확인했으며 이번에 재조회하지 않았다. 양쪽 심사 승인·실제 공개와 최종 바이너리 실기기 검증은 미확인 상태 유지. 문서만 갱신, 제품·바이너리·운영 변경0.

## 2026-11-12 — APP83 Android 심사 전송 요청

Owner가 제출 지원을 재요청하고 IPA/AAB 업로드 완료를 보고했다. [플랫폼별 결과](app83-store-handoff-20261112.md#스토어-제출-후속--2026-11-12): Android83(1.0.3) 서버 수락·지원기기 감소0 확인, 출시 노트 저장·프로덕션 변경1개 심사 전송 요청 완료. Console은 검토 중/빠른 자동 검사 중(최대14분)을 표시했다. 기존100%·대상국가·관리형 게시 비활성 유지, 승인 후 자동 출시. iOS는 Owner 직접 진행하여 심사 결과 미확인. 소스/재빌드/DB/RPC/Auth/회원 변경0, 최종 바이너리 실기기·심사 승인·실제 공개 NOT TESTED 유지.

## 2026-11-12 — APP83 main 통합·서명 빌드·Owner 인계

[APP83](app83-store-handoff-20261112.md): 중앙 스플래시6962c0f 포함, 원격main02977ef 보존 fast-forward→제품소스dbbb52e Push 확인. 1.0.3(83) IPA/AAB·버전/서명/공개설정 PASS. 전체2580 PASS/8 SKIP·Analyze·Python33·격리SQL71/42·JVM2 PASS. 신규RPC 미배포·기존TOP10 fallback 유지. Owner 최종 지시로 빌드/파일 인계까지만, 최종산출물 기기설치/스토어 업로드·제출0. 기존설치·사용자·APP82 산출물 보존.

## 2026-11-12 — Post-RC 중앙 스플래시 정정·iPhone 격리 검증

Owner 현행3/1 임계·Android 시스템 중앙 배치 예외 승인. 후속 시각 검수로 스플래시 그룹 상단1/3을 중앙으로 정정(20dp/navy+ 유지). [후속 검증](app82-post-rc-ux-20261112.md#owner-후속-정정iphone-실기기-검증): 관련32/렌더2·Analyze PASS, iPhone17ProMax/iOS27.0.1 격리6항목 PASS. 별도QA 앱으로 검증 후 제거, 기존1.0.2(82) 설치본 경로/버전·APP82 IPA/AAB 해시 보존. Android 실물·운영RPC/live E2E NOT TESTED. 운영 변경·main통합·신규 릴리스 빌드0. 신규RPC2 적용 승인은 별도 대기.

## 2026-11-12 — APP82 Post-RC UX 후보·격리 검증

[학교/개인 순위·스플래시·홈 가이드](app82-post-rc-ux-20261112.md): main02977ef 기반 별도 브랜치, APP82 IPA/AAB 체크섬 보존. 운영 읽기에서 실제3/1임계 확인·유지, 새조회RPC2는 후보만 준비. 전체Flutter2580 PASS/8 SKIP·Analyze·Python33·신규격리SQL71/기존42·Android JVM2 PASS, 양OS Native 격리 검증. 기존 MY 테스트 harness/가이드 의미구조·초기로딩/심벌 투명여백 보완. 실물·운영 신조회/live E2E NOT TESTED. 운영DB/Auth/사용자/Provider/배포0, main/newrelease HOLD. 후속 승인 범위와 원복은 상세 문서.

## 2026-11-12 — APP82 Owner 승인·main 통합·스토어 빌드

[최종 승인·소스/산출물·서명·잔여 검증](app82-store-handoff-20261113.md): RC975b3c0 승인, 추가 Apple/Google·논술 실사용 검증 WAIVED, 기존46개 marker 영향 ACCEPTED/보호 로직 없음. 공개1.0.2 확인 후1.0.3(82), 코드 변경 없이 버전 metadata만 ce24bfd에 기록. 최신main 보존 fast-forward, 통합 후전체2557 PASS/8 SKIP/0 FAIL·Analyze/Python29/Android JVM2 PASS, 원격main 소스SHA 확인. 배포 IPA·서명 AAB/체크섬·설정 대조 완료. Android 공간 부족/잔여 잠금2회 실패는 현재 작업 캐시·해당 idle daemon만 정리하여 동일 소스 재시도 성공. 기존 앱/회원/운영DB/Auth/Provider 변경0. Wiki 결과 커밋 후 main Push, 스토어 업로드·심사·게시0. 배포 바이너리 설치/스토어 처리·Android Play 업데이트는 NOT TESTED.

## 2026-11-12 — APP82 전체 릴리스 후보 통합

[기능/소스 정합성·검수·미완료·승인 경계](app-release-rc-20261113.md): Catalog 단독 통합 중단 후1eb8e1f+원격main aeb8be2를 별도RC에 충돌 없이 통합. main25파일/APP75 LAB·학습 제품 소스 보존, feature ancestry 확인. 기존5개 실패 재현 후 UI 기대값만 보정, 최종2557 PASS/8 SKIP/0 FAIL·analyze/Python26/liveCatalog2 PASS. APP82 iPhone17 삭제 없는 설치·실행, iPhone12 APP75 보존. Owner 신규 테스트 계정에서 N수 온보딩·한국교원대 양쪽 검색·지원 저장·MY·중단복원·완료/홈복원·알림오류/논술PDF 확인. 기존 회원 로그인·홈·계정 격리 확인, 소셜 실기기/marker 없는 기존 회원 영향은 미완료. 운영관리변경/기존회원쓰기/Provider/main merge·Push/스토어0, HOLD 유지.

## 2026-11-12 — Catalog main 통합 의존성 확인·병합 보류

[검토·대안](university-catalog-main-integration-20261112.md): origin/main aeb8be2와 완료6e2f138 비교. main에 검색Repository/관심·지원UI가 없고 전체2161파일 차이. 데이터 증거는 분리 가능하나 검색 기능은 선행 개인화 의존. Owner의 미검증Auth/온보딩 제외 조건에 따라 임의main병합0. 운영Catalog CLOSED, APP HOLD 유지.

## 2026-11-12 — 대학 검색 Catalog 확장 CLOSED

[최종 마감](university-catalog-closure-20261112.md): Owner 신규78 추가 완료 승인. 전체131/활성128, 양쪽 검색 PASS, 기존 ID·사용자·논술 LAB 보존. 보류7 사유·운영 영수증 정리. iPhone 검색/WEB 배포본 E2E NOT TESTED, 추가 DB·배포0, APP HOLD. Catalog 원래 브랜치만 커밋·원격 Push 대상으로 인계.

## 2026-11-12 — 승인 Catalog78 운영 추가

[운영 반영·검색 검증](onboarding-p0-ux-20261112.md#catalog-운영-반영--2026-11-12-owner-후속-승인). 신규78 INSERT(53→131/활성128), 보류7 제외. 기존53행/프로필/관심/지원/논술 시험·문항 해시 보존. 공개 검색78개 및 관심·실제 지원 Flutter 검색 검증, 물리기기 재검색 NOT TESTED. Auth/LAB/배포 변경0, APP HOLD.

## 2026-11-12 — 온보딩 P0 실기기 피드백 후속

[정렬·카피·저장 우선·현재 단계skip·Catalog 후보](onboarding-p0-ux-20261112.md). 중간skip이 전체완료하던 경로 수정, 지원open에서 next차단. 집중80/렌더6/analyze PASS. 대학53행 전수조회, 공식118대조/신규78·보류7, 후보SQL 로컬 보존/충돌/재적용 PASS. 운영0, 전체2552 PASS·8 SKIP·기존5 FAIL, iPhone17 APP81 설치·실행/MY 폼·이탈확인 PASS, 신규온보딩 실기기 NOT TESTED/HOLD.

## 2026-11-11 — 실제 지원 카피·컴팩트 폼

[구현·화면·검증](onboarding-compact-layout-20261111.md): 따뜻한 Owner 카피, 검색 suffix아이콘/키보드 action, 학년도1900~2200·모집 시기2열과 접근성 세로 전환, 간격 축소·저장 카드. 집중66 PASS/렌더3 PASS/analyze PASS, 운영 변경0. 전체2551 PASS·8 SKIP·기존5 FAIL. iPhone17 APP80 삭제 없는 설치·실행/버전 확인 PASS, iPhone12 APP75 보존. 미러링 사용 중으로 실기기 UI 검수 NOT TESTED,Owner 확인 전 HOLD.

## 2026-11-11 — 온보딩 inline APP79 검수본

[최종 검사·APP79](onboarding-inline-applications-20261111.md#최종-검사--app79): 소스8470a15, iPhone17 APP79 삭제 없는 업데이트 설치. 집중62 PASS/전체2548 PASS·8 SKIP·기존5 FAIL/analyze PASS. 200% dropdown overflow 수정·격리 렌더5장 보존. iPhone17 79/iPhone12 75 재조회 PASS. 잠금·미러링 사용 중으로 에이전트 화면검증 NOT TESTED. Owner 실기기 CRUD/복원 최종검수 대기,운영 변경0,HOLD.

## 2026-11-11 — APP78 온보딩 Native UX 후속

[구현·보존·렌더](onboarding-inline-applications-20261111.md): N수/기타 학교 단계 생략·과거 단계 정규화, 실제 지원 inline CRUD·MY 공통 외부라벨/카드 폼·미저장 이탈 확인. 기존 Repository/Backend/학교 소속 불변,운영 쓰기0. 최종 회귀·기기 영수증 후속,릴리스 HOLD.

## 2026-11-11 — N수 온보딩 APP78 설치·최종 회귀

[APP78 영수증](onboarding-auth-routing-fix-20261111.md#app78-최종-영수증): 소스79f5a12, iPhone17 삭제 없는78 업데이트·실행/버전 확인, iPhone12 APP75 보존 확인. 전체2540 PASS/8 SKIP/기존5 FAIL,analyze/Wiki PASS. 학교 완료회원 fixture 보정 후 추가 실패 해소. APP77 노출 Owner PASS,APP78 실제 신규 N수 입력·단계 복원·로그인 조합 NOT TESTED,릴리스 HOLD. 운영/기존 회원 데이터 변경0.

## 2026-11-11 — N수 온보딩 실제 지원 단계·진행 복원

[Owner 결정·구현·영향](onboarding-auth-routing-fix-20261111.md): APP77 온보딩 노출 Owner 확인. N수 관심 대학 다음 기존 실제 지원 등록 UI 진입 단계 추가, 개별 skip. 계정별 로컬 단계 ID 복원/완료 시 제거. 집중69 PASS; 이전 전체2538 PASS/8 SKIP/기존5 FAIL. 현재 marker 없는62개 중 기존46개, 과거 완료 여부 확정 불가. 운영 데이터 변경0.

## 2026-11-11 — iPhone17 온보딩 수정 앱77 설치

[설치 영수증·한계](onboarding-auth-routing-fix-20261111.md#owner-승인-iphone17-업데이트-설치--후속): Owner 데이터 유지 조건 승인. 소스1b2a925,1.0.2(77) 동일 team/bundle ID/provisioning·서명 검증 후67 위 업데이트·실행·버전 재조회 PASS. 삭제/초기화0. 미러링 사용 중 시간 초과; 온보딩 화면/로그인 보존 실제 검증 대기.

## 2026-11-11 — Owner 재현 설치본 정정

[온보딩 P0](onboarding-auth-routing-fix-20261111.md): Owner iPhone17 Pro Max 홈 화면 앱. 일반 배포 앱 포함 조회로1.0.2(67) 확인, 빌드 기록2fa70bf의 동일 gate 결함 대조. 이전 개발 앱 전용 조회로 생긴 APP75 설치본 연결 오류 정정. 앱 설치/삭제/운영 변경0.

## 2026-11-11 — 인증 후 온보딩 P0

[원인·수정·기기 근거·남은 검수](onboarding-auth-routing-fix-20261111.md): iPhone12 일반 앱75 조회. 로그인 profile 자동 생성과 존재 기반 gate로 온보딩 누락. 완료 marker 기준으로 수정,212 집중 PASS/analyze PASS. 운영 변경0; 수정 실기기와 저장 전 임시 draft 복원 미완료.

## 2026-11-11 — 알림 안정화·이메일 인증 읽기 조사

[알림 수정](notification-loading-fix-20261111.md): 운영 RPC 부재404와 기본 자동 재시도 확인, 단계별8초/4상태/재시도 중복 억제. 관련46 PASS,전체2532 PASS/8 SKIP/기존5 FAIL,analyze/iOS/Android build PASS. Android 오류·재시도·공지 이동 확인,iPhone 회신 대기. [이메일 조사](email-verification-audit-20261111.md): 현재19개 중5미인증,오늘 발송 한도 로그21; 수신·SMTP 미확인. 운영 변경0.

## 2026-11-11 — 작업04-C 실계정·기기 검수

[최종 검수 범위·미완료](task04c-device-verification-20261111.md): iPhone A 저장/재실행/재로그인/B격리 확인, Owner 일반 앱 초기화 확인+A revision8 기본값·B0행 읽기 검증. Android360dp guest 터치/로컬저장·LAB/학습 진입 PASS. 기존 APP75/Android67 보존. 테스트 harness 단일 run 실패와 수동 완료 구분. 신규 온보딩 이메일 인증 장애 NOT TESTED,C/D HOLD. SQL 재적용·운영 설정·배포0.

## 2026-11-11 — 작업04-C 홈 설정 제한 운영 적용

[운영 영수증·UI·미검증](task04c-home-production-20261111.md). Owner 승인 수정 A만19:30:58 KST 적용(migration20261111103058). 기존371함수/119정책·9table1168행 지문 동일, pending3 read/save 거부. 실계정 저장/복원·ERASING 운영 검수 미완료. 홈 편집을 알림 옆으로 이동·카드 간격16dp, 회귀130PASS/analyze0. B 유지·C/D HOLD, WEB/릴리스/스토어 변경0.

## 2026-11-11 — 작업04-B 운영 사전 검토

[SQL/RLS·APP75 비교·실기기·승인 범위](task04b-production-preflight-20261111.md). 원본 홈 lifecycle 누락·뉴스 snapshot 중복/누락 재현. 보완 A 후보 격리 검증 및 이력 보존 soft rollback PASS, C/D HOLD. 관련94 PASS/analyze0, 실제 APP75와 동일56PASS/5FAIL. iPhone12 별도 오프라인 앱 설치·실행·재실행/APP75 보존, Android 미연결. 운영 DB/WEB/릴리스/스토어 변경0.

## 2026-11-04 — 인하 Q1 공식 해설 한정 운영 적용

[APP66 최종 빌드·운영 검증·스토어 인계](app66-final-release-20261106.md) · 실기기 최종 검수 진행.

## 2026-11-06 — TASK20 건국·경희 우선6문항

[공식자료 복구·검증·승인안](task20-priority-natural-connection-20261106.md): DRAFT96행 후보/기존Q1 보존. Owner 승인 OpenAI12회와 실제결과 격리저장12회 PASS,7문항 무료재첨삭·중복·권한·원복 PASS. APP31/WEB74/후보7 PASS. 운영DB·WEB·APP65·스토어 변경0. 다른TASK20-C 중복 작업 확인, 적용 전 후보 단일화 필요.

## 2026-11-05 — TASK19-B 등급컷 초안·Native 공통 조회
[상세·한계](task19-lab-ux-grade-cutoff-20261105.md): 11기존시험/273과목선택 조합, 2,212점수행+245미확인NULL. 원점수2,092/표준대체120. 자료·학습 동일 RPC/UI, 공개값 불변revision, 기존 grading 보존. 전체1,500 PASS7SKIP, 로컬DB/Widget 검증. 운영 적용·실기기·GA4 수신 미검증. A/B 독립 커밋, APP58·스토어·다른PDF브랜치 보존.

[상세·보존 검증](task16-final-quality-20261104.md#owner-승인-후-공식-해설-운영-적용). Owner 승인 후 권한 변경 없는 공개 래퍼·공식해설1건 적용. 실제 authenticated RPC에서 비공개 차단/공개 reference1건 확인. 평가·답안·참조·공개이력·원장 hash 동일. APP/WEB 화면 검수·별점 산출·중앙 Q2는 별도 잔여.

## 2026-11-04 — TASK16 최종 품질 후속(미완료)

[구현·검증·잔여](task16-final-quality-20261104.md): 근거 기반 학습 단계 계약/표시, indexed-root 표시, 인하 공식 해설 후보·정확한 원복 검증. 운영 적용 승인 대기; 중앙 실제 재시도와 신규 별점 서버 영속 연동 미완료. 기존 평가·이용권·APP58 보존.

## 2026-11-03 — APP review candidate B integration

[통합 보고](app-release-integration-20261103.md): APP41+A에서 TASK16-K d7d5bb1 병합, 14충돌 해결. 인문 최신 UI/Analytics·수리 UI/수식·owner 보호 보존. Math rewrite migration/계정 전달 충돌 수정. Analyze/전체1383 PASS7SKIP. 운영 활성화·Store 제출 없음, Owner 설치 보류. iOS43 signed Archive/IPA18.7MB·Android43 signed AAB99.3MB PASS, 실제 binary 설정·서명·AD_ID 부재 확인. B Native 혼합 사진 제출은 BLOCKED/운영 NOT_READY.

## 2026-10-31 — TASK 02 베타 일일 무료 이용

[2026-11-01 TASK07 최종 통합 검수·HOLD·버전/자동/실환경 구분](essay-beta-release-readiness-task07-20261101.md).

## 2026-10-31 — TASK04 관리자 베타 운영

[기존 v2 확장·설정/이용/실패 복구·권한/감사/승인/롤백](admin-beta-operations.md). 다음 KST 자정 한도, 공식 admin+별도 승인 UUID, 과거 grant/결과 보존. APP/WEB quota 호환, 전체 자동 검증. 운영 미적용·실계정 검수 대기.


- 2026-10-31 TASK03: Claude Analytics 기존 통합 확인, APP/WEB v1 이벤트 보완·중복/PII guard·31/14 계약 검사. 로컬 SQL ACL/토큰 검증, 운영 미적용·집계 범위/통화 GAP. [상세/테스트/Owner 설정](analytics-v1-implementation-20261030.md#task03-existing-integration-verification--2026-10-31).

[베타 v2 정책·SQL 후보·동시성·APP/WEB 검증](essay-beta-daily-v2.md). Owner 종료 경계 확정, 기존 원장 재사용·별도 표시·실패 1회 복구·재첨삭 cutoff. Production SELECT만 수행, 캠페인/공지/평가 실행 없음.

## 2026-10-31 — TASK 01 공통 공지사항

[공통 콘텐츠·읽음·관리자 계약 및 검증](notices-system.md). 기존 개인 알림을 유지하고 APP 종/MY·WEB 목록/상세/관리자 연결. SQL은 Owner 승인 후보, 운영 미적용. 격리 PostgreSQL에서 권한/기간/채널/공유 읽음/충돌/보관/롤백 보존 검증.

## 2026-10-31 — Owner 검수 조건부 배포 재검증·롤백

[실계정 권한 실패와 롤백](web-safe-owner-preview-20261031.md): ef5c635/94ae321b 확인, 권한11PASS·anonymous401. Owner 신규 로그인/기존49기록 정상이나 검수 API403 ADMIN_REQUIRED. 승인 조건 미충족으로 기존f9e0e83f로 실제 롤백 확인. DB/Auth/평가Worker/Credit/History 변경 없음. 해당 계정 관리자 권한 확인 후 재배포 필요.

## 2026-10-31 — WEB 동일 도메인 안전 검수

[관리자 읽기 검수·실계정 결과·실제 배포/백업/롤백](web-safe-owner-preview-20261031.md). 기존959asset/20API/설정 보존, 검수3asset/1GET 추가. UI1390452·구현ef5c635·Pages94ae321b. 전체1420PASS/4SKIP/0FAIL. 기존 인증 세션·15기록·3문항/parent 및 일반 운영 결과 확인. 전체 운영 페이지 교체 승인 대기; DB/평가Worker/Provider/Credit/History 변경 없음.

## 2026-10-31 — 공식 채점기준 구조

[10/31 최종 피드백 UX·빈 재작성·명시적 원본 불러오기·Draft 보존·검증/미완료](final-feedback-ux-refinement-20261031.md). 학생 중심 결과 정책의 후속이며 평가·과금·이력은 유지한다.

## 2026-10-31 — 학생 중심 결과 개편

[학생 중심 첨삭 결과 정책·구현·검증·미완료](student-centered-essay-feedback-20261031.md) APP/WEB 공통 저장 피드백으로 결과·가이드·강점·개선·재작성 연결. 합성 A–L 회귀, APP1285PASS/7SKIP·Analyze0, WEB1408PASS/4SKIP·TS/Lint0error/buildPASS. iOS31(3368e2c) 서명/ObservationON·30보존. 실평가 품질 미검증·운영 적용 없음.

[숭실 PDF 열 혼합 재현·v3 별도 후보·6대학 제한 검사·APP/WEB 표시 분리](rubric-structure-fix-20261031.md). 운영 교체/과거 결과 변경 없이 검수본 전용 optional 읽기모델 준비. APP2419808/WEBe809969. Analyze0·APP1267PASS/7SKIP·WEB1395PASS/4SKIP·TS/buildPASS·Lint0오류/4기존경고·Python9PASS. 로컬 5너비 확인, 운영/Provider/설치0.

## 2026-10-30 — 출시 전 안정화

[공식 PDF 추출 오류·SWU 별도 후보·품질 도구·WEB18실패 분석·APP/WEB 계약](pre-release-stabilization-20261030.md). APP9e555ac/WEB93b3741. Analyze0·APP1233PASS/7SKIP·WEB1393PASS/0FAIL/4SKIP·TS/buildPASS·Lint0오류/4경고·Python32PASS. 운영 쓰기/Provider/기기설치0. 기존 기록·버전 보존.

## 2026-10-30 — WEB 결과 표시 개선

WEB0ae9e2f push/remote일치. 설명/근거 중복 통합·누락 안내·검수 별칭 재사용·비교 단계별 배치·문장/재작성 카드 개선. Typecheck/Lint/build PASS, 5너비 offline 검증. 전체1373PASS/18FAIL/4SKIP+파일로딩1실패; baseline 동일실패. 운영 배포/데이터 쓰기/Provider0. [상세·제한·복구](essay-web-result-refinement-20261030.md).

## 2026-10-30 — APP Round29 후속

[수정·근거·검증](app-device-round29-20261030.md): 운영 SELECT로 준거 위치 오류가 고정 자료 패키지→저장 결과→RPC에 이미 존재함을 확인. APP 문단/표 경계 보존, 기록 이동 텍스트, 재처리 애니메이션, 다문항 확인 하단 배치. 평가/정산 변경 없음. 원본 구조화는 별도 후속. Analyze0·1233PASS/7SKIP, iOS30서명/설정검증·29보존, 소스8c58961. 실기기 미설치.

## 2026-10-29 — LAB 디자인 Addendum

## 2026-10-30 — 빌드28 실기기 후속 수정

전문 전달/단일 펼침·TTS iOS playback/콜백/중지 대기 해제·표시 줄바꿈/제목중복·기록직행·processing 전용 애니메이션·페이지전환 접힘. Analyze0/전체1226PASS·7SKIP, 실음향 미검증. 29서명 빌드·소스c6ecdff·Observation/소셜ON·서명/설정동일,28해시보존·미설치. 운영 접근/평가0. [상세·보존·롤백](app-device-followup-20261030.md).

기존 기능/데이터 계약을 유지하고 결과·기록·성장3면의 카드/타입/간격/네이비선택/오렌지강조 반영. 320/360/390/430dp·글씨1/2배, 넓은 화면 문항2열, 합성 Native PNG 검증. Analyze0·전체1217PASS/7SKIP·targeted24PASS. iOS1.0.1(28)서명 완료·소스bde72b4·Observation/소셜ON·scheme/entitlements동일,26/27보존·미설치; 운영 접근/평가/스토어 제출0. [변경·시안 차이·검증·롤백](app-lab-refinement-20261029.md#owner-디자인-addendum--2026-10-29).

## 2026-10-29 — APP 논술 LAB 결과·기록·성장 일괄 정리

결과 펼침 단일본문/원문보존·간결헤더·공통아코디언·PDF유지/개별성장공유제거, History 검색제거·학습회차3종필터/공식문항순서, 성장 시험5개 이전/다음·단일펼침/긴기준상세. Analyze0·전체1208PASS/7SKIP. Owner서울여 child6fe629cb완료/원본해시동일/추가Credit posting없음 읽기확인. iOS1.0.1(27)서명 완료·소스a9412de·Observation/소셜ON·서명/설정동일 확인,26보존·미설치. [함수·검증·운영보존·롤백](app-lab-refinement-20261029.md).

## 2026-10-29 — Observation V1 APP 활성화·iOS25 검수 빌드

## 2026-10-29 — 서울여 무료 재첨삭 iOS26 서명 검수 빌드

소스ded2daf2 고정·Flutter3.47.6·Observation/소셜ON·Bundle/URL/entitlements동일. Analyze0/Flutter1193PASS·7SKIP/QA설정4PASS/실제수정답안2 격리복원1PASS. 서명1.0.1(26) qa-swu-rewrite-26/Runner.app 보존, 기존25해시불변·미설치/미제출. Owner가직접무료1회제출, Codex운영실행0·이후읽기검증. [전체경로·영수증·롤백](essay-evaluation-stability-p0-20261029.md#swu-ios-qa-build-26--2026-10-29).

## 2026-10-29 — 서울여 무료 재첨삭 경로 오류 수정

iPhone21:27 quote422 ADDITIONAL_CYCLE_UNAVAILABLE/parentnull 확인, submit0. APP상단 유료진입 vs 무료자격·Gateway유료flagfalse 충돌. 무료우선+fresh자격확인·기존additional TEXT답안 비파괴 복원·진단 predecessor 기록 수정. Analyze0·Flutter1193PASS/7SKIP·격리Credit18/async PASS. 운영제출/Provider/DB/Worker변경0, 최초run/result/원장보존. 별도 경희g15완료관측(Codex실행아님). [근거·코드SHA·검증·승인대기](essay-evaluation-stability-p0-20261029.md#swu-free-rewrite-routing-fix--2026-10-29).

## 2026-10-29 — API 충전 후 경희 추가 승인 재처리1회

잔액99.81/운영키Owner확인·Worker설정불변. 공식 WEB1회→g14, Provider생성성공(12897/5530tokens)·429재발0, 학생답안 인용/offset EXACT_QUOTE 거절. 논제1failed/논제2completed/runreserved, checkpoint7·답안·History·원장불변. 예약1유지/추가차감0/재반복0. WEB실패상태·APP RPC논제2조회 확인, 실기기추가검수0. [실제결과·남은조치](essay-evaluation-stability-p0-20261029.md#funded-provider-recovery-attempt--2026-10-29-2117-kst).

## 2026-10-29 — Owner 승인 경희 실제 재처리 및 최소 APP 수정

공식 WEB 재처리1회→g13/ProviderHTTP429실패, 2회차미실행. 논제2checkpoint7/답안/History/원장 해시불변, 예약1유지·정산0. 서울여 read-only quote included0·새run0, 과거HTTP원인미확정. APP시험명중복 및 HTTP진단코드 덮어쓰기 수정. Analyze0·Flutter1190PASS/7SKIP·Worker74·격리Credit18/async보존 PASS. iPhone25이미설치 확인·신규빌드/Worker/DB배포0. [실제결과·코드SHA·남은문제·롤백](essay-evaluation-stability-p0-20261029.md#owner-authorized-recovery-attempt--2026-10-29-2056-kst).

Owner APP-only 승인. 별도 ignored QA config에서 flag ON·기본config/fvmrc 보존. 컴파일define 검증/영수증 기록, 기존24 해시보존. Analyze0·전체1188PASS/7SKIP·핵심ON/OFF25각PASS·빌드설정4PASS. 코드9188c9b로 서명 iOS1.0.1(25), Bundle/URL/entitlements 유지·미설치/미제출. 운영읽기3RPC 재확인, DB/Worker/Provider/재실행/Credit변경0. [산출물·검증·롤백](essay-evaluation-stability-p0-20261029.md#observation-v1-ios-qa-build-25--2026-10-29).

## 2026-10-29 — P0 읽기 RPC 운영 검증·Worker 배포 완료

Owner 최종 install 재실행 후 RPC3 존재/정의일치/권한·본인/타인/실패문항 거절 직접 확인. Codex SQL재설치0. 실제 Worker451b8cae→a462a9a8 100%, 기존3모듈수정+1추가/69불변·설정/Secret/Registry보존. 재다운로드74tests·격리DB PASS. 경희/서울여 run·답안·checkpoint·원장·History해시 불변, Provider/기존run재실행0. APPflag OFF·빌드0, 재처리와 실기기 별도단계. [배포·보안·롤백](essay-evaluation-stability-p0-20261029.md#production-verification-and-deployment--2026-10-29-2025-kst).

## 2026-10-29 — 논술 P0 상태 동기화·실패 진단 / 운영 미적용

별도 essay-evaluation-stability-p0 브랜치. 경희 실제 논제2 완료/논제1 최초+명시재처리9회 실패 확인, UUID순번 표시·중복 PROCESSING 수정. 공통상태·응답유실 키조회·완료문항 조회 후보 및 초기 Worker 실패진단 보강. 실제 고정입력은 transport 직전까지 PASS; 기존 실패코드/서울여 HTTP 원인은 미확정. Analyze0·Flutter1186PASS/7SKIP·Worker74·격리Credit18 및 읽기권한/부분결과/롤백 PASS. 운영쓰기·Provider·기존run재실행0, 경희1Credit예약 보존. 코드94d9f4d 기반 iOS1.0.1(24) 서명빌드·미설치, 기존23 보존. [상세·적용승인대기](essay-evaluation-stability-p0-20261029.md).

## 2026-10-29 — APP 실기기 2차 수정·서명 검수 빌드

기준 LOCAL/REMOTE80a5ab4d 확인, 별도 app-device-qa-fixes 브랜치. 서울여 완료/명시적재처리1/1Credit정산, 광운 published gate, iPhone0.1.0(1) 설치 확인. APP 상태/재처리/재첨삭 계약·작성/선택 UX 수정, Worker 품질거절 피드백 및 좁은 Draft 권한 SQL 후보 준비. Analyze0, Flutter1178PASS/7SKIP, offline28·격리Credit18·Draft6PASS. 코드a65cc76 기반 iOS1.0.1(23) 서명빌드·기기provision 확인, 미설치. 운영 변경·실평가0. [근거·검증·승인 대기](app-device-qa-fixes-20261029.md).

## 2026-10-29 — APP 실기기 수정·새 Release 산출물

별도 수정 브랜치에서 카드 CTA 제거·제목 정규화·3계열/문항별 실행 상태·혼합 안전 제한·실제 checkpoint 진행/실패 표시·계정 Draft 오류 구분·OAuth build guard 반영. 운영 SELECT: 외대/건국2023 반복 실패는 인용/독립검토 거절, 두 run completed·각1Credit 정산. 광운 legacy Draft 공개flag 계약 GAP 확인; 운영 수정/실평가0. Analyze0, Flutter1165PASS/7skip, Worker mock13·격리Credit18·release config2PASS, iOS1.0.1(22)/Android1.0.1(2026102901) 빌드·서명확인. Worker 반복거절·광운 서버저장·혼합 일괄제출·공식 계열metadata·실기기 재검수 미완료. [근거·파일·해시·롤백](app-owner-fixes-20261029.md).

## 2026-10-28 — Codex APP 인수·추가4과제 통합 및 Release 후보

별도 worktree에서 Codex 미커밋 보존0ebad6e→Claude eedd28f merge777911e. owner 이력 기반 재작성 metadata/답안 복원, runId 복귀·완료 결과 자동열기, 과금 분리 학습회차·전체 성장 그래프·5시험 표시, iOS Vision/Android ML Kit Korean OCR→확인TEXT→기존 draft 구현. 원본 두 작업트리 보존. Analyze0, 전체1158PASS/7skip+최종23대상PASS, 격리SQL123행 pagination/owner/redaction PASS. Android AAB/APK1.0.1(2026102802), iOSIPA1.0.1(21) 성공. 운영페이지SQL은 Owner 적용 대기; 실기기·손글씨·실정산 미검증, Provider/운영쓰기/Store업로드0. [구현·산출물·게이트](app-final-integration-20261028.md).

## 2026-10-28 — 논술 사진 OCR 설계·격리 인쇄 PoC

iOS Vision/Android ML Kit 우선 후보, 실필기 미검증. Mac 합성3장×3회 CER/WER0·문단빈줄 유실, 실기기 일반화 금지. OCR사진과 기존 평가첨부 분리·학생확인 후 TEXT 저장 설계. APP/Claude/운영 변경·Provider0. [설계·출처·실측](essay-photo-ocr-design-20261028.md).

## 2026-10-28 — 건국 중단 run 종료·예약 해제 완료

Owner 승인 기존finish로 대상 run failed/billing released(16:47KST). reserve1/release1, 순차감0·잔여예약0. snapshot/답안2/History RPC 보존, 동일계정 다른run·원장·grant 불변, finish 재호출 중복해제0. 새요청키 재제출 계약 가능·실제제출/Provider0. [잠금조건·독립검증](essay-worker-incident-20261028.md#중단-run-종료-및-예약-해제--2026-10-28).

## 2026-10-28 — 건국 기존 run 복구 사전검증 후 중단

Owner 기존run 재개 요청에 따라 운영 함수를 SELECT 대조. reserved/checkpoint0/만료lease는 기존 retry 조건 미충족. Worker451b8cae100% 유지, 학생snapshot/History/1Credit예약 보존, Provider·운영쓰기0. 전용복구 후보 또는 기존finish 실패/예약해제 실행안 별도 검토·승인 필요. [근거·후속안](essay-worker-incident-20261028.md#기존-run-복구-사전검증--2026-10-28).
## 2026-11-03 — TASK16-G 품질 검수 / H 준비

Owner 기능 PASS 기록. 기존 실제 OCR/평가·공식4PDF 재검수, Provider0. Q1 OCR FAIL/Q2 PARTIAL, 구체 힌트·공식 해설·WEB 공통 표시 GAP. TEST 혼합형503/잔액0·Native gate401로 실제 Worker 미검증. WEB60·Native15·로컬SQL131+18/mixed PASS. [P0·공통 계약·PC UX 준비](task16g-quality-closeout-task16h-preparation-20261103.md). 운영 HOLD.

## 2026-11-03 — TASK16-G 신규 사진 학습 루프

Simulator 실제 사진→전사 확인/수정→Q1/Q2 실제 평가→무료 재첨삭→History PASS. TEST 최초1/무료0차감·중복 요청 무차감·기존 기록 보존. Math 사진 보정 연결/원본 재조회/재작성 legacy 사진 복사 수정, 영향25+인문·History49검사 PASS. OCR6+평가4회; OCR 정확도/일반 힌트 품질·혼합형·APP↔WEB 검증 GAP 유지. [검증 범위·증거](task16g-learning-loop-20261102.md#최종-결과). 운영 HOLD.

## 2026-11-03 — TASK16-G Simulator 전환

Owner가 휴대폰 수동 비밀번호 입력 대신 Simulator 진행을 지시. 실기기 로그인 요청 중단, 기존 계정/인증 설정 유지. 저장된 실제 평가로 힌트·명시 공개·History·무료 재작성 화면 Simulator PASS. 전체 풀이 한글/수식 구분 보완, 위젯11검사 PASS. Provider/새평가/차감0; 전체 신규 제출 E2E 미완료. [범위](task16g-learning-loop-20261102.md#2026-11-03-owner--simulator로-검증-계속).

## 2026-11-03 — TASK16-G 재개 / History 원본 연결

기존 private Storage와 active-owner RPC 재사용 원본 이미지 조회; TEST Q1/Q2 SHA-256 일치/미인증401/미등록404. Native Gateway 수명 유지 및 전사본 prose/TeX 구분. Simulator 저장 실제 Q1/Q2 결과·개념·History, 다음 무료 재작성 화면 PASS; 추가 Provider·평가·차감0. TEST RPC 표시명을 공식 문항명으로 연결, 평가6건 표시명/조회시각 외 동일. Owner iPhone 로그인 화면 확인, 전체 실기기 E2E는 진행 중. [공통 계약·검증 수준·남은 GAP](task16g-learning-loop-20261102.md#2026-11-03-재개--원본-조회-및-공통-계약). 운영 HOLD.

## 2026-11-03 — TASK16-G Owner 요청 작업 정리

Mobile First 결정 기록: F 디자인 유지, 모바일 E2E 우선, PC WEB UX는 G 완료 후 H. 공통 계약/양방향 History는 G 범위. Owner 휴식 요청으로 실기기 검증 중단; 기기 열기 요청 보류. 저장 API 결과 재사용, History 원본 이미지 연결 조사부터 재개. 추가 Provider·배포·DB 변경 없이 문서 체크포인트만 저장. [검증 결과와 재개 순서](task16g-learning-loop-20261102.md#mobile-first-결정-및-작업-중단-체크포인트--2026-11-03). 운영 HOLD.

## 2026-11-02 — TASK16-F Native 검수 빌드 / 운영 HOLD

Academic Purple, 사진 보정·전사 확인, 결과/과제/개념/힌트/공개 화면 및 공통 서버 후보. Analyze PASS, Flutter 1,141 PASS/7 skip, 로컬 SQL18+131/학습L01–40. iPhone12 Pro Max 별도 LS Math TEST 설치, Debug 홈 실행 제한은 Profile 교체. 운영/Provider 호출0, mixed 공개 경계·반복 이용권·실제 E2E 미완료. [화면·인계](task16f-native-math-ux-20261102.md).

## 2026-10-27 — MY 최종 UI 보정 Production 완료

- 2026-11-02 TASK16-E: Q1 기호 오류 확인 분류·UNCERTAIN Worker 차단·WEB/Native 상세 공개 gate. API 재호출0/DB변경0. [검증·잔여 차단](task16e-recognition-disclosure-p0-20261102.md).

WEB 49fee24: 프로필/대학 통합 카드, 고3·retaker 지원 노출, MY 성장 간결화. UI27/Typecheck/Build PASS, Lint 오류0. 일반 고2 계정 PC·400px 실화면 확인, 운영 데이터 변경0. [배포·보존·복구](my-college-management-20261026.md#2026-10-27--최종-my-통합학년별-노출성장-요약).

## 2026-10-27 — 광운 인문 WEB STANDBY 공개

16회차32문항 Registry·공식자료·Essay 실행 연결, 운영 사전26/사후7 true. WEB a0b1bcf/Worker 202f8f62 배포. 일반계정 16회차 문항 표시·대표 PDF/저장/1Credit 출처확인 후 취소, Provider/차감0. APP 기기 없어 미확인. [적용SQL·복구·검증범위](essay-kwangwoon-standby-20261027.md).

## 2026-10-27 — 베타 clock 권한 복구·운영 출처 확인

Owner 승인 migration20261027045140 적용, 사전3/사후5 true. 일반계정 조회 오류 해소·실제 출처확인창 확인 후 취소. 캠페인 비활성·차감/Provider0. [완료 범위·활성화 조건](essay-beta-credit-design-20261027.md#2026-10-27--clock-권한-복구-및-web-출처-확인-완료).

## 2026-10-27 — 베타 출처확인 WEB 배포 / clock 권한 보완 대기

Owner 적용 source SQL 사후5 true 독립 확인. WEB04aa7a8 배포, Native DTO/analyze/debug build PASS. 격리37+22·WEB70+13 PASS. 일반계정 운영에서 clock EXECUTE 누락 확인; 최소 권한 SQL 별도 승인 요청, 캠페인 비활성·회원Credit/Provider0. [상태·재개·롤백](essay-beta-credit-design-20261027.md#2026-10-27--출처-확인-연결-및-운영-권한-gap).

## 2026-10-27 — 베타 Credit DB 비활성 설치 완료

Owner 한시역할승인 후 migration20261027040022 성공. 사전7/사후11/권한·owner5/기존grant·finish2 true. 캠페인 비활성·지급0, 실제Provider0. 적용SQL 재실행 금지; 출처확인·클라이언트운영·캠페인 활성화 미완료. [설치·복구](essay-beta-credit-design-20261027.md#production-비활성-설치-완료--2026-10-27).

## 2026-10-27 — 승인된 베타 SQL 적용 권한 차단

운영 apply2시도 owner/SET권한 오류로 전부 rollback, 사전7 true 재확인. postgres→essay_executor SET=false. 격리37검사 및 한시역할원복 재현 PASS; 별도 권한 승인 대기. 신규 캠페인/지급0. [상세](essay-beta-credit-design-20261027.md#승인-후-적용-시도--내부-역할-차단).

## 2026-10-27 — 베타 일일 Credit 구현 후보

기존 grant/finish 재사용 SQL·WEB/Native claim 연결 구현. 격리34/WEB17/Native3검사, 타입·lint·build·analyze PASS. 운영 SQL/배포/캠페인 활성화 미수행. 출처 확인 quote-submit 연결 미완료로 출시 차단. [구현·승인·재개](essay-beta-credit-design-20261027.md#2026-10-27--일일-지급-런타임-구현-운영-승인-대기).

## 2026-10-27 — 무료 베타 Credit 운영 설계

운영 지급/회차예약/정산/잔액 함수 읽기전용 대조. 만료일우선과 가입무료 우선 충돌, 기존 grant 시험제한 부재 확인. 기존 promotion 원장 재사용안 및 피드백/권한/rollback 기록. 순수 정책 SQL 격리23검사 PASS; 지급/동시성/정산 통합·WEB/APP 미구현. Production/학생거래 변경0. [설계와 남은 구현](essay-beta-credit-design-20261027.md).

## 2026-10-27 — 상경 수학 코칭 선행 조건·P0 인수인계

5대학 P0 미완료 범위와 재개·재실행 금지·복구 경로 정리. 한양2027상경 대표 및 기존 MATH-4/5/6 재사용 범위 기록, Issue6 OPEN 확인. 코칭 코드/Production/Provider/Credit 변경0. [P0 인수인계](essay-all-university-standby-20261026.md#2026-10-27--상경-코칭-착수-전-p0-인수인계) · [후속 실행 범위](math-technical-review-20261026.md#2026-10-27--상경-수학-코칭-owner-실행-범위-확정).

## 2026-10-27 — WEB MY 2차 압축 보정

프로필·관심 목록 압축, 관리 ⋯ 메뉴, 지원 상태/단계별 합격 요약 분리. UI15/타입/변경파일 lint/build PASS, Production efe137e9/WEB780eff8 반영·remote 일치. 운영 쓰기0, 모바일 재확인·APP 별도 미완료. [상세/복구](my-college-management-20261026.md#2026-10-27--2차-밀도관리-메뉴-보정).

## 2026-10-27 — 수리 코칭 필수 후속 재개 기준 연결

Unified Wiki·Issue #6 OPEN·Claude f496c20 기술 검토 대조. 코드 자산과 운영 연결 확인을 분리하고 출시 준비 후 8단계 읽기 전용 추적, MATH-5/6 재사용 및 완료 조건 기록. Production/Provider/Credit 변경0. [수리 코칭 필수 후속](math-technical-review-20261026.md#2026-10-27--owner-필수-후속-ai-풀이-코칭성장).

## 2026-10-27 — 관리자 사용기한 지급·지급 건별 회수

Owner 승인 RPC 3개 및 시각 함수 보완 운영 적용. 격리30/UI59 검사·타입·빌드 PASS, 운영 사후8 true. WEB41bd8f6/Pages1517370e, 실제 지급·회수0. PC 모달 확인, 모바일 에뮬레이션 조작 시간 초과는 미확인으로 기록. [구현·운영·복구](admin-credit-operations-20261027.md).

## 2026-10-27 — WEB MY 대학 관리 통합

프로필 압축·관심/지원 2열·최신학년도 필터·명시적 지원 사전입력. 14 UI검사/타입/빌드 PASS, 운영 PC·모바일 미리보기 확인. WEB6934af8/Pages30bfbe41, 학생 데이터 쓰기0. [범위·배포·복구](my-college-management-20261026.md).

## 2026-10-26 — 고려 평가 의심 정정·인하 Math 집중

Owner가 다른 문항 답안 오입력을 확인. 공식 예시답안 재검수 Q1=4/5,Q2=5/5로 해당 의심 해소, 평가설정/Registry/기존History 수정0. [정정](commerce-korea-20261026.md#2026-10-26--owner-고려대-평가-이상-의심-정정). 인하 기존 예약/성공문항 보존, 실패 원인 조사 계속.

## 2026-10-26 — 결과 화면 공통 UI 개선

실제 저장 결과·기존 컴포넌트로 브랜드/섹션/문항접기/재작성 자격 표시. PC·400px 확인,11검사/build PASS, Provider0. 원본 사진 미리보기는 미완료. [상세](essay-web-studio-ui-20261026.md#2026-10-26--완료-결과-화면-브랜드섹션-통합).

## 2026-10-26 — 고려 무료 재작성 문항 복구

두 문항 동시 표시·미작성 문항 안내·기존0Credit 계약 보존. WEB d03f4f4, 20검사/build PASS. [상세](essay-web-studio-ui-20261026.md#고려대-무료-재작성-문항안내-복구--2026-10-26).

## 2026-10-26 — 고려대 카드 문구 삭제

고려대 공개범위 안내 문구만 제거, 실제 공개/평가 정책 보존. WEB2b1368d. [UI 기록](essay-web-studio-ui-20261026.md#고려대-카드-안내-삭제--2026-10-26).

## 2026-10-26 — 재처리 진행 UX

결과/작성화면에 공통 진행 모달·서버 허용0Credit 재시도 버튼 연결. WEB ea7768c/Pages185a0fb9 운영반영·17검사 PASS. 실제 재처리/Provider0. [상세](essay-web-studio-ui-20261026.md#2026-10-26--실패-재처리-진행-모달직접-버튼).

## 2026-10-26 — 인하 사진 Owner 확인 후

동일 attempt3개 CONFIRMED·사진8장 보존. 후속 확인 시 기존3문항 요청이 이미 접수/1Credit예약 상태. 추가 제출·재추출0, 사용확정/평가완료 미확정. [현재 증거](inha-photo-extraction-20261026.md#owner-확인-후-읽기-전용-확인).

## 2026-10-26 — 인하 자연 다중 사진 추출 복구

Postgres reading_order unique 충돌 확인, 사진 순서에 따라 문항 단위 순번 연결. 기존 attempt 재개/복원·촬영/첨부/History 버튼 개선. WEB3e2e0e4/Pages00f8c3a8 Production. 학생 사진 확인 전 확정/유료평가 없음. [상세와 완료 범위](inha-photo-extraction-20261026.md).

## 2026-10-26 — 42대학 브랜드 히어로

WEB86282c7 / Pages e8def797 Production success. Manus27/Claude33 매칭, A1/B11 공식색·C5/D2/E23 임시색 구분. 경희 원문B22 환산정정, 인하·건국 원문 접근 보류. PC/400px 확인·관련7검사/typecheck/build PASS·lint 기존2경고. DB/Worker/APP/Provider 변경0. [근거·검사범위·복구](university-brand-hero-20261026.md).

## 2026-10-26 — 기존 첨삭 시험 재진입 UX

WEB b49d52f/460e65a3 Production. 자동 결과 이동 대신 exact 시험ID 모달·필터History, 독립 새 초안과 기존초안 이어쓰기. 한양2026인문오후1 일반계정 PC/400px, 신규1견적/재작성0안내, 기존1314자/결과보존, Credit7유지. 관련37검사·보완3검사·Build PASS, Provider/제출/SQL0. [보존·한계·복구](essay-web-studio-ui-20261026.md#2026-10-26--기존-첨삭-시험-재진입과-독립-초안).

## 2026-10-26 — 미제공 회차 버튼 안내

자연계 포함 서버 미제공 회차 하단을 비활성 ‘첨삭 서비스 제공 예정’으로 표시. 조회 중/오류와 구분, 정상 제출 계약 보존. [상세](essay-web-studio-ui-20261026.md).

## 2026-10-26 — 답안 토글·입력 메뉴 분리

WEB8cb9342/3909b32a 배포. 첫문항 펼침·저장 후 다음문항·수동선택 우선, TEXT/Math 계약별 메뉴. 운영 한양혼합 기존답안/사진 보존·CTA 확인. 건국 자연1번 기존실제 Math·이미지 성공과 다문항 미확인을 구분. Provider0. [상세·복구](essay-web-studio-ui-20261026.md).

## 2026-10-26 — 완료 결과 전용 URL 통합

WEB ce433f8/Production bb120a6a. History 공통 결과 재사용·전체 완료 자동 이동·4단계 제거·비교 없는 성장영역 숨김. 기존 한양 결과와 0Credit재작성 UI 확인, 새평가/차감0. [검사·복구](essay-web-studio-ui-20261026.md).

## 2026-10-26 — WEB 작성·진행 UI 배포

네이비 히어로·전체 문항 카드·회차 제출·실제 상태 진행 모달·History 목록 반영. Production93aaf61c, Provider/SQL0, APP·결과 상세·Worker 불변. [검사·복구·Owner 확인](essay-web-studio-ui-20261026.md).

## 2026-10-26 — 고려4회차 운영 공개·서강 예약 해제

Owner 승인SQL 사전18/사후7 true. 고려4회차 PDF·입력·버튼 확인, 추가 Provider0. 서강 release1/consume0. 한양 사진확인 대기. [배포·미완료·복구](commerce-korea-20261026.md).

## 2026-10-26 — 상경 정책 분리·고려 준비·대표평가 차단

Worker c2766277 반영, 기존정산/화면 보존. 고려4회차 SQL준비/사전18true·승인대기. 한양사진확인대기. 서강대표 검수실패·예약1/확정0/해제승인대기, Provider2회. [실제 범위·다음 순서](commerce-korea-20261026.md).

# Development Log

## 2026-10-26 — 서강·고려 카드 공개/앞쪽 배치

Owner 고려1문항 예외 승인: 2025수시 인문오후 문제2만 공개목록 추가, 서강23회차 보존. 기본순서 서강→고려, 나머지 기존정책 유지. 전체회차STANDBY와 구분. [승인·범위·복구](essay-standby-expansion-20261026.md#서강고려-카드-우선-배치--고려-1문항-예외--owner-2026-10-26).


## 2026-10-26 — 한양 상경 사진 입력 확인 복원

실제 요청 조사: 후보추출 완료/CONFIRMED0, 회차·평가·예약0. 해당 시험만 기존 사진 입력 자동조회 및 안내 수정, WEB2737bf18/d861586. 9회귀 검사·배포 build 및 운영 자동복원 확인. Provider/DB쓰기0, 실제 사진 확인 이후 제출은 Owner 대기. [상세·복구](hanyang-mixed-incident-20261026.md).


## 2026-10-26 — 외대·건국·서강 STANDBY 확대 마감

Owner 승인 SQL·기존 Worker 재사용으로 신규54회차(20/12/22) WEB 입력·저장·PDF·서버1Credit 안내 확인. 건국2026수시1 기존 제출 확인 보류. 기존82·기존ID·91runtime·금융/reader5함수 보존. Provider/새평가/차감0. WEB aedbf200/c01caf0·Worker a99a7cfc100%. [회차·배포·SQL·복구·Owner QA](essay-standby-expansion-20261026.md). 추가 개발 종료.


## 2026-10-25 — 38회차 실제 STANDBY 입력 경로 확인

일반계정38회차 입력/로컬저장→활성버튼→서버1Credit quote 확인 후 취소·초안복원. Provider/평가제출/차감0. WEB0465161/fd558454 조회중·오류와미승인상태분리 배포. Worker/SQL/APP변경0,사회그래프2회차보류유지. [증거·범위](essay-group-1a-20261025.md#standby-실제-입력서버-견적-확인).

## 2026-10-25 — 1-A Manus 구조 대조·3시험 SQL 준비

Manus 실제38회차와 운영54시험131문항 대조, 중앙누락자연6시험 기존자료12개 연결후보 확보. 경희2/성균1 전체7문항 입력·격리SQL(10/12)·운영사전PASS, Owner승인대기. 중앙인문10시험은 구조초안PASS/의미검수·공개미완료. 신규Provider·DB쓰기·배포0, 기존1/0Credit·History 보존. [상세](essay-group-1a-20261025.md).

## 2026-10-25 — Native APP 통합 업데이트 진행

Owner 최신 지시로 APP 수정 후 빌드 재개, 제출 승인 별도. MY 공유 계약·Math 회차·고객 Credit·성장/내보내기 구현. WEB e9f1d4a/e6af7b54 고객 내역 배포 실측, 원장 원본 유지. [상세·미완료](app-release-20261025.md).

## 2026-10-25 — Owner 통합 WEB·ADMIN 배포

WEB `e5106e3` / Production `f73a03d0-6fa7-4969-9e93-d099fb513a1c` canonical API 확인. Essay Worker17b3bd65 유지, Math는 같은 WEB Pages Functions. MY 목표 통합·공유 팝오버·공통 관리자 디자인 반영. Owner가 추가 조회 RPC 적용, 실화면 회원13/profiles12·인문30회·실행승인10시험12문항 확인. 0건 원인은 legacy 단일문항 집계 누락, 공개0은 is_published와 runtime scope 차이. 관련244PASS/3skip·타입/Lint/boundary/buildPASS. 기존 catalog6FAIL+빈suite, 신규 실운영 다문항Math·Native실기기 미검증은 남김. Provider/과금/Secret/APP코드 변경0. 롤백WEB eba32637; Worker 과거 단일문항 버전 rollback 금지. [증거](https://github.com/LC3808/legendstudy-lab/blob/codex/web-app-release-20261024/docs/integrated-release-20261025/README.md).

## 2026-10-23 — P0 remaining universities and physical builds (in progress)
Owner confirms SKKU PDF service-use rights. Payment UI integrated; native tests51 PASS; Android/iOS release builds and existing-app physical update installations PASS. SKKU isolated quality failures require further repair; no Production SQL or new public E2E claimed. [Evidence and remaining work](essay-p0-direct-execution-20261023.md).

## 2026-10-23 공식 평가자료 연결 후속 — PARTIAL

28개 기본체계 유지, 기존387 보존·36추가로423/512상속(미상속89). Production512문항 ID·시험·학년도·유형 대조 일치. 고려 공식해설 전달 누락을 로컬 조립에서 보완하고 v12로 공식반대/재작성2사례 독립검수 PASS; 운영 미적용. 서강2023모의 인문 공식5기준 입력·실제 품질 PASS, 수준 calibration은 별도. 관련44검사PASS. 품질 원장57회·추산USD4.691360(이번16회·USD1.312576), 실청구 미확인. 운영 변경/Credit0, 기존5 E2E·공개 건국2 보존. 문항별 근거·운영확대 미완료. [상세·89문항 실패명세](official-answer-quality-20261023.md).


## 2026-10-23 공식 예시답안 품질 검증 진행 — PARTIAL

기존 원본113개 해시대조, 숙명/서강/고려 공식 답안·변형 답안 실제 Provider 검증. 숙명 문장 관측 누락·고려 의미 과잉 해석을 v10 격리 후보에서 보완. 기존 runtime명시 binding만 허용, 회귀62개PASS. 부모 snapshot 고정/무료 재첨삭 보호 후보는 격리 PostgreSQL PASS, 운영 미적용. 고려 v11 공식대안 회귀 실패로 HOLD. 실제 Provider41회·추산USD3.378784, 실청구 미확인. 새 Production 변경/운영 E2E/Credit0, 전체11대학 미완료. [품질 결과·실패·비용 체크포인트](official-answer-quality-20261023.md).

## 2026-10-22 — iPhone build mismatch P0

실기기0.1.0(1)과 Simulator1.0.0(2026102201) 불일치, 로컬 device build Supabase defines누락 확인. 제품코드 수정 없이96830e22+검증설정으로 재빌드/삭제 없는 업데이트. 실기기 설치버전 확인, Owner 최신목록/PDF 표시 PASS 회신. Native PDF6/6·3/3페이지 로드로그 확인. [원인·한계·재현](native-material-pdf-20261022.md#iphone-mismatch-investigation-owner-p0).

## 2026-10-22 — Native 자료·PDF 연결 및 검증용 빌드

Owner가 KAU WEB 검증을 수용하고 APP 단계 승인. 기존71701·Native 선택·pdfrx·WEB 승인매핑 재사용:11대학157시험512문항,485문항153PDF 연결, 성균관27문항 권리HOLD. 기존42대학 및 WEB정렬 보존. 관련35tests/analyze·Android/iOS Simulator 빌드PASS. 플랫폼별 실제 확인 범위·테스트 도구 로그인 초기화 문제와 수정은 [상세](native-material-pdf-20261022.md). Production쓰기·Provider·Credit·스토어제출 없음. Owner실기기검수 전 AI작업 HOLD; 경희·동국 WEB보강 후속 보류.

## 2026-10-21 — 건국대 Math DRAFT 등록 승인 적용 PASS

Owner 별도 승인 범위14행만 Production 적용: 세트1·문제1·소문항1·출처4·profile1·criterion1·solution1·step4. 기존 자연2026시험/문항 ID 보존. 상태열4개 DRAFT, 시험inactive·문항unpublished 유지. 동일내용 검증 포함 단일 트랜잭션 성공. 신규ID 중복없음.

기존 Math/논술 시험·문항/답안·평가/시험History/Credit·결제/Storage/근거/runtime control 및 RLS·ACL 등31개 비교 항목 건수·전체행해시 전후 동일. 정책132개 유지. 대상8테이블 anon/authenticated 직접SELECT 차단. 합성subject catalog조회는 ACCOUNT_RESTRICTED; 실제회원 조회PASS는 아님.

DRAFT등록 PASS와 실제서비스 PARTIAL을 구분. Migration/Provider/실제Credit/WEB·APP배포/공개활성화 없음. 다음: 인문 운영입력 binding·검수/권리, 실제Provider 실행범위 준비. 비공개 근거 `essay-validation-2026-10/건국대/service-20261021/production-draft-postflight.json`.


## 2026-10-21 — Konkuk representative connection / LOCAL PARTIAL

Reused existing Worker/Math/History contracts. Native pinned-leaf guard and six-image ordered partial retry added. WEB physical step enum defect corrected. Private official-input Mock +27 isolated SQL checks; Flutter8 tests/analyze and Androiddebug/iOSsimulator builds PASS. No Production writes/Provider/Credit/deploy. [Scope and gates](konkuk-service-20261021.md).


## 2026-10-15 — iPhone logos/Hero/History follow-up / LOCAL VALIDATION

Four official basic logos replace admissions signatures; SKKU display enlarged.
Hero vertical padding reduced; History identity and navy/green textual badges added.
Existing result/comparison/Draft/query contracts preserved.13 tests PASS,4 private
fixture SKIP; Analyze PASS. iOS simulator debug build PASS. Owner device recheck pending.
Paid/free pairs can reuse existing Ledger, but continuous paid-cycle lineage and
new-intent client flow require minimal shared contract/UI work (READ-ONLY analysis).
Additional-paid badge is deferred until reliable cycle metadata exists.
No Provider/Credit/DB/config change. Public HOLD.

## 2026-10-14 — iPhone usability closeout; today stopped

Owner confirmed prior dc722315 iPhone Release, login, Credit10, first/rewrite results,
comparison/stars, Native PDF and photos. New15-item UX polish implemented: tab-scoped
PDF/CTA, writer identity, fit-width root PDF, one photo picker/confirmed × deletion,
truthful Draft status, collapsed/deduplicated feedback, N/5 labels, empty-evidence
hiding, changed-first comparison and consistent actions. Existing components reused.
41 local tests, Analyze and iOS simulator build PASS. No Provider/Credit/DB operation.
Physical recheck of these new changes remains for next workday; public HOLD retained.
WEB/APP photo sharing and AI quality excluded. Today ends after Git/Wiki handoff.
[Exact findings, changes, evidence and remaining device checks](essay-lab-ui-ux-v1.md#iphone-usability-closeout--2026-10-14).


## 2026-10-14 — Approved Flutter Essay UX operating-data connection

Existing EssayResultView, History/comparison and exam submission reused; full42/Owner22
Catalog, metadata, rewrite/Draft protection and exact approved Native PDF connected.
59 distinct focused checks passed; Analyze/iOS simulator build PASS. Saved real results
only; no Provider/Credit/DB change. Owner device acceptance and shared photo Draft
remain pending. Historical Oct14 checkpoints moved intact from oversized current-status
to essay-runtime-completion. See essay-lab-ui-ux-v1 for steps and limitations.

## 2026-10-14 — Actual Worker HTTP and disabled API preparation

Cloudflare→Supabase Registry200/234 verified with existing allowed Chrome account.
Non-superuser/lifecycle API installation and Ledger integration PASS locally; formal
SQL approval requested, no production apply/trade. Existing runtime host transport
implemented; private deployment/reviewer and real E2E still pending.

## 2026-10-14 — Reviewed material to durable exam execution

Connected pinned material and frozen exam claims to existing ReviewedRuntimeWorker;
added canonical exam context to Provider input.44 local tests PASS, fake transport
only. Package16 verified but transmission rights/Worker membership/telemetry and
production exam hosting remain blocked or unimplemented. No SQL, Provider, Credit
transaction or activation. Owner PDF PASS accepted; no PDF/admin UX changes.

## 2026-10-13 — Materials review operational connection

Explicit Owner approval received; private review DB2 migrations applied and checked.
LAB admin/materials deployed5987e864/e464477; server Package creation added without
activation. Existing administrator login needed for live upload/save/restore check.

## 2026-10-13 — Materials review / PDF delivery

Protected WEB review UI + Native pdfrx viewer, source hash/page candidates and
revision-safe private SQL candidate implemented. Local SQL/Python/WEB/Flutter
checks and Android/iOS simulator builds passed. Hanyang2 PDFs analyzed privately;
no verification or publication inferred. New DB, actual Provider/Credit and
student PDF delivery remain pending. [Details](essay-full-service-implementation-20261011.md#oct13-materials-review-and-pdf-delivery--partial).

## 2026-10-13 — Owner-approved private source registration applied

74new exams+234unpublished questions applied/read-back;2existing exams reused, Yonsei1/3held. RLS/ACL unchanged. Registry-bound real content19RPC checks and durable Worker34tests PASS. Actual service/Provider/Credit E2E still incomplete. [Details](essay-full-service-implementation-20261011.md#oct13-p0-final-connection--registration-applied-service-partial).

## 2026-10-13 — Shared Draft and canonical registration review

Native+WEB canonical text Draft/CAS connection preserves local/conflicting answers; optional text-image attachment. Analyze46tests/APK/iOS PASS. Registration review76/234,1exam/3inputs held; no production apply. Actual new-source Provider/Credit/History service remains PARTIAL/HOLD. [Details](essay-full-service-implementation-20261011.md#oct13-shared-draft-and-registration-continuation--partial).

## 2026-10-11 — Catalog Production release and Owner scope correction

Owner overrides historical10–15 cap. Restored all30 Manus inventory universities
(28 unique metro + Pusan/Kyungpook), not only11 detailed-review entries;19 restored.
A–H matrix/source/region/type comparison in [existing roadmap](roadmap-essay-lab.md).
Public42/49 deployed source35fd8f9, Pages9d802cb2; real-domain search/filter/detail
and6 widths PASS; local200% text simulation PASS. WEB1016 PASS/1 optional skip;
lint/types/build/boundaries PASS. Env/allowlist unchanged; Math8 completed/1 failed,
general questions/evaluations0. No migration/Provider/Credit/native changes; HOLD.

## 2026-10-11 — Runtime adapter / approved human UI / national catalog

Continued existing branch:42 universities/49 offerings (27 DB identities/15 null),
search/filter/pagination/detail, Sep28 report hierarchy and actual-prior comparison.
Existing worker private adapter stays default closed. Python26/WEB1014 PASS,1 skip;
lint/types/boundary/build PASS,6 widths/catalog200% checked. General questions and
evaluations remain0; Math8 completed preserved. No Production/Provider/Credit writes.
[Current evidence](essay-full-service-implementation-20261011.md#oct11-continuation--runtime-adapter-approved-ui-and-full-catalog).

## 2026-10-11 — Essay service contracts and recovery

Reused private officialSKKU3 questions/9 criteria; isolated19 content +21 recovery
checks PASS. WEB catalog/draft/CAS/submit/result/retry and default-closed worker
gateway implemented;96 tests PASS/1 optional skip, lint/typecheck/boundaries/build
PASS. Production/Provider/Credit writes0. Hosted adapter/rights/public content and
real E2E still pending. [Evidence](essay-full-service-implementation-20261011.md).

## 2026-10-10 — APP WEB UX cleanup

Fresh Android re-login/catalog/read-only evaluation-OFF QA closes the stale-session gap.
Login/footer/CTA/LAB/MY Credit and WEB guide/refund cleanup; approved catalog read
separated from closed evaluation gate. No billing/Provider mutation. Analyze/full
regression and focused tests, Android/iOS builds and WEB responsive checks PASS.
[Details](essay-runtime-activation-2026-10-09.md#app-web-ux-cleanup--2026-10-10).

## 2026-10-10 — Native Math / first-run and actual UI QA

Android Google real OAuth/session PASS. WEB + physical Android/iPhone completed
3 initial +3 included reevaluations; Credit4→1, shared History PASS. One Android
PROCESSING timeout recovered through existing RPC, reservation released; cause and
automatic recovery remain follow-up. LAB header route/focus refresh fixed.
Analyze/1019 tests (2 skips)/Android/iOS builds PASS; LAB16 UI tests/build PASS.
Production9c66fe2 deployed; all Math gates OFF/single allowlist/public HOLD verified.
Remaining physical OAuth/clean-install/Profile matrix is not claimed complete.
[Evidence](essay-runtime-activation-2026-10-09.md#google-auth--essay-production-user-flow--2026-10-10).

## 2026-10-04 — APP-RELEASE-CLOSEOUT-1

[Closeout](app-release-closeout.md): five stale baseline assertions corrected; owner-scoped deletion routing, email reauth, cleanup retry/logout and timer privacy manifest added. Local test/analyze and unsigned release compiles PASS. Apple revoke transport tested but token lifecycle connection remains blocked. Separate LAB deletion request candidate; no Production/deploy/upload. Privacy/public-policy mismatch, signing, credentials and device acceptance remain release gates.

## 2026-10-04 — Dedicated Cloudflare TEST token lifetime

Owner-approved24h option added to offline signer; default1h unchanged. Synthetic signing/security tests PASS. Runtime verification and key/MID gate remain pending; no Production/provider action.

## 2026-10-04 — PAYMENT-E2E-FINANCE-1A lineage correction

[Finance COMPLETE](payment-app-foundation.md#payment-e2e-finance-1a--2026-10-04-complete): canonical signup+6 classified; payment-attributable delta0/unexplained0. Prior safety stop retained, no cleanup. Payment69/Math regressions PASS; ready for separate Cloudflare setup authorization. Production/Toss unchanged.

## 2026-10-04 — PAYMENT-E2E-FINANCE-1 safety stop

[Gateway evidence](payment-app-foundation.md#payment-e2e-finance-1--2026-10-04): A–G and profile RLS pass, but profile signup trigger created+6 TEST credits; zero-delta requirement failed. No payment purchase grants; no corrective writes or Production/Cloudflare/Toss action. Owner review pending.

## 2026-10-03 — PAYMENT-E2E-HOSTED-1 TEST bootstrap

[Actual Hosted verification](payment-app-foundation.md#payment-e2e-hosted-1--actual-test-installation-2026-10-03): exact24 SQL files installed, preflight/postflight/catalog114/ACL/roles PASS; payment/Credit/Auth counts0. No ledger tracking/repair, Production, Finance gateway, Cloudflare or Toss action. Ready for separate Finance setup authorization.

## 2026-10-03 — PAYMENT-E2E-HOSTED-COMPAT-1

[Payment compatibility](payment-app-foundation.md#payment-e2e-hosted-compat-1--2026-10-03): corrected local public owner/grantor fixture; unchanged 24-file non-superuser bootstrap, regression and six failure/rollback checks PASS. Hosted remains untouched0/24; ready to resume HOSTED-1.

## 2026-10-03 — Payment provider-neutral amendment

[Foundation](payment-app-foundation.md): typed provider and environment-scoped purchase uniqueness; Toss-only runtime retained, Apple/Google adapters disabled. No second wallet or pricing changes. Pre-apply hash regenerated with prior hash marked superseded; isolated regression rerun.

## 2026-10-03 — PAYMENT APP foundation

[Implementation/Owner package](payment-app-foundation.md): server order snapshots, TEST isolation, existing Ledger purchase binding, posting-once confirmation and full/partial cancellation/reconciliation. Isolated non-superuser migration/rollback, concurrency, G1/Humanities/Math regressions pass. Provider TEST remains configuration-gated; calls0. No Production, LAB or Unified Wiki changes; next Owner review.

## 2026-10-02 — MATH-2E learning runtime

[Implementation/handoff](math-essay-learning-runtime.md): bounded learning state, authorized hint/solution delivery, immutable resolves, included reevaluation and history. L01–L40 +131 Math +C01–C30 +102 Humanities/HQP pass; real concurrency, failure and non-superuser rollback verified. Owner package ready. C/D and Credit authority preserved; R21 remains gate. Production/provider/LAB changes0.

## 2026-10-02 — MATH-2D runtime consumer boundary

[Contract/closeout](math-essay-runtime-consumer.md): versioned student/worker/QLM RPCs, deterministic extraction confirmation/readiness and physical mapping. C01–C30 +131 Math +102 Humanities/HQP checks PASS;8 runtime and14 base install/failure/rollback checks PASS. R21 Storage remains an activation gate. No Production/provider/LAB changes; MATH-2C hash preserved.

## 2026-10-02 — MATH-2C persistence isolated verified

[Implementation](math-essay-persistence-implementation.md): canonical migration, HQ-A and single-ledger Math binding;131 Math +102 legacy assertions and14 installation/topology/rollback checks PASS. R21 actual Storage API remains NOT_ASSESSABLE; metadata safeguards verified and ADR-2 Math erasure hook remains an activation gate. Owner package ready, Production NOT_APPLIED; no provider/Production/LAB changes.

## 2026-10-02 — MATH-2R shared integration reconciled

[Contract](math-essay-shared-integration-contract.md): HQ-A typed exclusive binding, two supersession FKs and legacy DTO projection; single-ledger Math billing binding; phased Storage/erasure and split worker capability contracts. MATH-2B integration blockers resolved at design level;24 future regression groups, no runtime PASS claim. Ready for separately authorized MATH-2C; no code/migration/DB/provider/LAB changes.

## 2026-10-02 — MATH-2B canonical cross-review

[Review](math-essay-canonical-db-security-review.md): ACCEPT_WITH_CORRECTIONS;21 candidates, exact identity/FK reuse, shared Credit/HQP limitations and E1 CASCADE correction. Live read-only ledger23/no Math collisions; ADR-2 absent; provider005/day_targets tracking separate. Owner D1 reference+hash/D2 finite+erasable accepted. Shared-HQP typed extension must be reconciled before Math DDL. Documentation only, no Production/provider/LAB changes.

## 2026-10-01 — ADR-2D ownership correction verified

[Closeout](account-deletion-ownership-compatibility.md): five-function and single finance-owner bridges preserve membership/schema ACL; all nine security contracts preserved. Non-superuser full apply/rollback,112SQL+17ownership,48Deno,7Flutter/analyze PASS. Failed Production hash superseded; new Owner package ready, no retry/apply/deploy. Managed Storage policy delegation read-only verified; runtime gate remains. ADR-2C privacy semantics unchanged.


## 2026-10-01 — ADR-2D partial ownership correction

[Blocker](account-deletion-ownership-compatibility.md): approved five-function bridge/transaction rollback locally verified; full non-superuser migration reaches a separate account_erasure_executor ownership failure. No scope expansion, Production writes or retry. Full validation and publication withheld.

## 2026-10-01 — ADR-2C completed / Owner policy resolved

[Closeout](account-deletion-14-day-implementation.md#adr-2c-narrow-correction--owner-policy-accepted): P-01/P-03 resolved; P-02 trusted adapters locally verified, provider activation external. Privacy erasure takes priority; no global promotion hold; missing historical marker duplicate risk accepted, current outages still defer grants. PG17 111/Deno48/Flutter7 PASS; rollback/analyze PASS. Same unapplied SQL hash/package regenerated. Read-only ledger23/ADR-2 absent; no Production writes/deploy/providers/LAB edits.

## 2026-10-01 — ADR-2C working correction / historical policy gate

[Working correction](account-deletion-14-day-implementation.md#adr-2c-narrow-correction--owner-policy-accepted): restore cancellation/typed intent and trusted Auth adapters added; promotional capture detached from erasure. PG17 105/Deno47/Flutter7 PASS, rollback/analyze PASS. No-marker future benefit safety requires Owner choice; I7 incomplete, apply/commit/push held. No Production/LAB/Unified Wiki change.

## 2026-10-01 — ADR-2P read-only activation preflight

[Preflight](account-deletion-production-activation-preflight.md): live ledger23, ADR-2 absent, no object collisions; delete-account/worker absent; catalog/FK/ACL anchors checked. OFF install is only partially dormant. Restore cancellation/intent replay requires correction; reauth/admission wiring and external activation gates remain. Owner phase checklist/postflight/test strategy prepared. Documentation only; no code, Production writes/deployment, credential-value exposure, provider calls, LAB or Unified Wiki changes.

## 2026-10-01 — ADR-2 isolated lifecycle candidate

[ADR-2](account-deletion-14-day-implementation.md): fixed336h request/cancel/worker, server restrictions, canonical Essay release/HQP E1/E2, finance detachment, feedback/Storage/Auth-last, purpose-limited benefit and30day receipt. Local PG17/mocked transport/Flutter verification and bounded Owner package; Production NOT_APPLIED. External activation and full consumer UX gates remain. No DB/ledger/provider/LAB changes; historical ADR-1/1B preserved.

## 2026-10-01 — ADR-1B retention / re-registration design

[ADR-1B](account-deletion-erasure-retention-boundary.md): Owner A/B/C/D accepted; fixed336h, minimal30-day receipt, finance detachment and purpose-limited benefit markers. Current UUID-based signup protection does not cover rejoin. Auth linking independently PARTIAL; provider/backup/finance/secret deployment activation gates remain. ADR-2 YES_WITH_EXTERNAL_GATES, not started. ADR-1 preserved; docs-only, no DB/Auth/LAB/provider operation.

## 2026-10-01 — ADR-1 account deletion architecture review

[ADR-1](account-deletion-14-day-architecture.md): immediate-delete candidate lacks 14-day lifecycle. Designed fixed deadline, restricted access/cancellation, erasure/retry/watchdog and HQP E1/E2 ordering. Found signup UUID/finance actor linkage surviving FK detachment; retention/cleanup gates require resolution before implementation. APP documentation only; no credentials, DB, SQL, code, LAB/HQR-1 or Unified Wiki changes.

## 2026-10-01 — HQP Production gateway authorization PASS

[Closeout](human-quality-persistence-implementation.md#production-gateway-closeout--2026-10-01): Owner applied/tracked HQP; real JWT operator reads/non-operator+anon denies/direct-table denies/forgery denies PASS. Missing case=P0002/HTTP500, not404. Normal INSERT NOT_ASSESSABLE; no valid writer payload or app/HQP data writes. Existing Quality gateway behavior PASS; exact live catalog equality not rerun. Six safety tests PASS; no secrets/bodies stored, SQL/ledger/LAB/provider changes. Separate write-UI task may follow; Pilot closed.

## 2026-10-01 — HQP-3 isolated implementation / Owner package

[HQP-3](human-quality-persistence-implementation.md): one migration, two QA tables, three gated RPCs; E1 evaluation cascade/E2 reviewer nulling, immutable correction/idempotency/rubric/targets. PG17 105 checks and bounded rollback PASS; existing Quality/Essay/Credit catalogs unchanged. Owner apply package ready, Production NOT_APPLIED; no ledger repair/provider/LAB/UI/Pilot. 14-day account lifecycle and deletion notice require separate implementation; analytics retention separate future design.

## 2026-10-01 — HQP-2 canonical Human Quality review

[Review](human-quality-persistence-canonical-review.md): accept HQP-1 with narrow corrections; D1–D5 accepted. Existing evaluation/JSON/root/operator facts reused; bounded RPCs, correction/idempotency and rubric targets clarified. Owner E1 student erasure retention and E2 reviewer attribution decisions remain: READY_FOR_IMPLEMENTATION=NO. No SQL, DB access, credential/provider call, code or LAB change. Production states unchanged.

## 2026-10-01 — LSA-2C Production authorization VERIFIED

[Gateway closeout](essay-lab-worker-provider-l2.md#lsa-2c-production-gateway-verification--2026-10-01):
Owner-applied/tracked SQL and operator registration verified. Real operator JWT true/list200;
normal user false/list+detail403; anon three401; forged JWT401/caller user_id404. Live functions
match canonical SQL;17 Essay catalogs/RLS/ACL unchanged; remote22, provider005/day_targets
tracking unchanged. No evaluation cases: real operator detail/full answer NOT_ASSESSABLE.
Credentials/PII/JWT/answers not logged; no app DB write, fixture, SQL apply/repair, provider,
UI/adapter/Human QA work. Six offline safety tests PASS. Stop for Owner next-task decision.

## 2026-10-01 — LSA-2C canonical Quality migration preparation

[Cross-review/package](essay-lab-worker-provider-l2.md#lsa-2c-shared-quality-authorization--2026-10-01):
old development/main had1 migration, canonical branch23 before/new24; live21 AST matches.
Four Quality-only objects prepared with exact ACLs, paired cursor, full-answer detail and
canonical JSON sentence/CORE/history mapping. Actual-migration PG17 T1–T15/registration/
rollback PASS; global recent index candidate separated. Owner SQL/tracking package ready,
not applied. provider005/day_targets tracking untouched; no Production write/UI/AI/LAB edits.

## 2026-09-30 — day_targets security closeout / Production verified

Owner directly applied least-privilege SQL. Read-only Production verification: anon none,
authenticated CRUD only; RLS4/owner/service/default ACL preserved, other43 relations unchanged.
Finding RESOLVED. SQL20260930000100 effect applied but remote ledger still21 versions and
this version absent; tracking gap reported without repair. Provider005 remains unapplied.
Migration, Cross Review A, Owner clarifications/private artifacts unchanged. No Codex DB write,
provider or new feature work. [Closeout](day-7-dday-storage-proposal.md).

## 2026-09-30 — Post-audit alignment / day_targets ACL migration ready

Owner clarified one Profile experience/domain facts, distinct credit/ad removal/period membership,
post-CSAT→January source-gated Academic/Admission, Deep Analytics/context/re-identification and
Quality design gates. Live17.6 reconfirmed client ALL incl. MAINTAIN; default-ACL/original-migration
mechanism reproduced locally. One day_targets-only ACL migration, isolated owner/non-owner/anon/
service/RLS/idempotency regression PASS. Owner apply policy: NOT_APPLIED; live debt remains.
No unrelated schema, provider, model-selection or LAB changes. [Security handoff](day-7-dday-storage-proposal.md).

## 2026-09-30 — Architecture Cross Review A / report only

Fresh read-only catalog:43 tables/1view,67 functions/40 definers;21 remote migrations all match local SQL AST; provider005 remains DRAFT. Full capability/SoT/health/debt inventory records HIGH day_targets client overgrant, missing Human Quality persistence, school/context boundary, analytics writer/doc drift and LAB mock-contract gap. Owner now accepts Gate D strong-answer/CORE0/Positive Learning quality; Primary remains unselected. No code/schema/provider/deploy change. [Report and evidence](platform-architecture-health-review-a.md). New foundations await cross-review.

## 2026-09-30 — L2-C3 Gate D structural PASS / Owner review pending

Owner explicitly approved frozen payload/destination; same unused slot dispatched once.
GPT HTTP200/Contract1.3/root PASS, CORE0/improvements0/sentences0/strengths3;18.609s,
5681 input +1051 output tokens, actual costNULL. Private raw-before-parse and Owner artifact
preserved.143 offline tests PASS;104 prior private files unchanged. No retry/repair/fallback,
Claude/Round2/Production/model selection. [Canonical result](essay-lab-model-bakeoff-l2-b.md#l2-c3-gate-d-real-calibration--2026-09-30).

## 2026-09-30 — L2-C3 Gate C Owner PASS / Gate D approval block

Sookmyung/Hanyang educational PASS explicitly accepted; original-answer validation COMPLETE.
Selected verified Sookmyung official example as a blind calibration answer with exact source
hash and separate execution assembly. New closed one-slot adapter/private renderer;143 offline
tests PASS,104 historical files preserved. Automatic approval review rejected provider command
before process/STARTED: new calls0, slot still NOT_STARTED. Private exact-payload review ready;
no bypass/retry. Primary not selected; no Round2/Production. [Canonical](essay-lab-model-bakeoff-l2-b.md#l2-c3-gate-c-owner-pass-and-gate-d-preflight--2026-09-30).

## 2026-09-30 — L2-C3 Hanyang structural PASS / WAIT_OWNER_REVIEW

Old UNKNOWN preserved; local investigation finds insufficient evidence for a specific cause.
New bounded600s Pilot transport records stages without exception text/credentials; same v3/
Contract1.3/C1 evidence. One new Hanyang call: HTTP200, parser/root PASS, CORE2,87.079s. Private
source-linked Owner artifact created. Sookmyung human PASS recorded; Hanyang human pending,
Gate C WAIT, strong-answer0.128 offline tests PASS;94 historical hashes preserved. Production
latency risk HIGH against75s generator/120s lease; no Production/schema change. [Canonical](essay-lab-model-bakeoff-l2-b.md#l2-c3-hanyang-investigation-and-sequential-gate--2026-09-30).


## 2026-09-30 — L2-C2A protection PASS / bounded GPT PARTIAL

Repository-owned private ignore repaired on main and both related worktrees;0 tracked private
files,77 frozen hashes unchanged. Phase A/security PASS, existing unused slots consumed once:
Sookmyung HTTP200/Contract/root PASS/CORE1; Hanyang300071ms UNKNOWN/no raw, no retry/query.
Private Owner report created;107 offline tests PASS. GPT candidate only, human review pending,
Production/DB/AI/traffic unchanged. [Exact record](essay-lab-model-bakeoff-l2-b.md#l2-c2a-private-protection-repair-and-resume--2026-09-30).


## 2026-09-30 — L2-C2 positive learning / execution BLOCKED

Owner positive reinforcement/zero-core/no-forced-defect recorded; immutable prompt v3 added,
Contract1.3 and C1 Evidence unchanged. Offline99 + historical45 + static/review30 + Data
Foundation26 PASS (10 private SKKU skipped). Original checkout main lacks private Pilot Git
exclusion: STOP before credentials/STARTED/calls. Existing77 private files hash-identical.
No model selection/Production/DB/Flutter change. [Exact blocker and sanitized report](essay-lab-model-bakeoff-l2-b.md#l2-c2-vnext-validation--2026-09-30).


## 2026-09-30 — L2-C1 evidence foundation

Exact L2-B4 fast-forward integration; two private versioned evidence packages,27 new guards,
CORE-first UI/detail preservation,66 Flutter PASS/analyze ASCII PASS. Existing frozen46 intact.
[Canonical source/provenance/test report](essay-lab-data-foundation.md#l2-c1-official-evidence-vnext--2026-09-30).
No provider, DB mutation, model selection or archive ingestion. Next2-call proposal NOT authorized.

## 2026-09-30 — L2-B4 offline scaffolding vNext

Owner Option A implemented as prompt v2 + unchanged1.3 regression fixtures; evidence sidecar
preparation only. New20/existing47/static50+55 PASS. Private46 unchanged, providers/DB0.
[Canonical result / UI overview limitation](essay-lab-scaffolding-persistence.md#l2-b4-option-a-implementation--2026-09-30).
Original development checkout was main; isolated codex/essay-scaffolding-vnext starts from
accepted82fa70a without resetting Owner checkout. No Flutter, billing, policy activation or AI.

## 2026-09-30 — L2-B3 Owner review freeze / vNext design

- [Owner quality evidence](essay-lab-model-bakeoff-l2-b.md#l2-b3-owner-human-review-freeze--2026-09-30):
  GPT preferred in two cases, candidate only; Claude X-country finding and both-model concreteness needs recorded.
- Product concrete/logic/strength/repeated-learning principles; [root contract design](essay-lab-scaffolding-persistence.md#l2-b3-vnext-contract-design--no-implementation)
  recommends real non-core roots. Null rejected by Python and SQL; orphan storage blocked pending review.
- T1–T16 designed, UI mapping/evidence provenance reviewed. No L2-B4 implementation, provider call,
  DB/RPC/migration/Production change or frozen-history rewrite. Owner decision before implementation.


## 2026-09-30 — L2-B2S new supplemental GPT slots

- [Canonical execution](essay-lab-model-bakeoff-l2-b.md#l2-b2s-supplemental-frozen-gpt-comparison--2026-09-30-current):
  two new sequential GPT requests, HTTP200/model match but SENTENCE_ROOT parser rejection.
  Original39 files/Claude outputs/429 history preserved; no retry/fallback/repair/probe.
- Private new comparison includes Claude validated results + GPT UNVALIDATED raw full text;
  input limitations isolated from model errors, quality pending, no winner. Synthetic68 PASS.
- Minimal registry/storage identity extension only; request semantics unchanged. No DB/RPC/
  migration/Production/Anthropic/Round2/ingestion. Next: Owner human review.

## 2026-09-30 — Official Essay evidence source strategy (documentation)

- [Official evidence archive strategy](essay-lab-data-foundation.md#official-evidence-archive-strategy--owner-decision-2026-09-30): verified Owner10yr+ archive first,2026 separate acquisition target;
  raw PDF truth, distinct scoring/non-criteria/calibration, versioned transcription corrections.
- Owner Human Review findings recorded without student quotes; next-version core1–2 preference.
  Frozen comparison unchanged; no PDF handling/ingestion/code/DB/AI or Supplemental execution.


## 2026-09-30 — L2-B2 authorized private Round1 execution

- [Execution record](essay-lab-model-bakeoff-l2-b.md#l2-b2-round1-execution--2026-09-30-historical-preserved):
  exactly4 sequential requests; Claude2 parser PASS, OpenAI2 HTTP429 insufficient_quota.
- Four immutable STARTED/raw/terminal sets, two normalized results and private full Owner
  comparison frozen. No retries/fallback/repair; quality pending; no model selection.
- Credential/file/hash preflight and synthetic67 PASS. STARTED hash metadata enriched before
  first call; checked-in real gate remains closed. No Production/DB/005/Round2/traffic changes.
- Owner iOS/private inputs preserved. Next: human review and separately authorized follow-up only.

## 2026-09-30 — L2-B1 Product revision-limit clarification

- Owner addendum: Pilot4/2 external-call caps are not student revision/lifetime limits.
  [Product v2](essay-lab-product-v1.md#credits--g1-commercial-policy-2026-09-29) repeats paid/included;
  Scaffolding continues prior-task review and next guidance without a round cap.
- Narrow code/G1 fixture check: no conflict. Historical v1 stays pinned. Documentation only;
  no DB/RPC/migration/function change, actual AI0. Existing private/iOS artifacts preserved.

## 2026-09-30 — Essay L2-B1 private Round1 dispatcher

- [L2-B canonical](essay-lab-model-bakeoff-l2-b.md#l2-b1-private-round1-dispatcher--2026-09-30):
  four frozen slots, exact endpoint/model/hash checks, permanent STARTED before one send,
  private raw-before-parse/normalized/terminal, full human comparison builder. Real mode closed.
- Synthetic20 + existing47 + static105 PASS; no retries/fallback/repair, unknown consumes slot.
  Credential safety and separate result-deletion tombstone tested. No actual credential inspection.
- Real provider/AI calls0, DB writes0,005 unchanged, no Round2/Production activation.
  Owner iOS/parallel work preserved. Next: separate L2-B2 authorization + secure provisioning.

## 2026-09-30 — Essay L2-A3 reviewer architecture review

- [Existing worker/provider canonical](essay-lab-worker-provider-l2.md#l2-a3-reviewer-architecture):
  recommend single evaluator + narrow sentence/progression review; keep current full signed boundary unchanged.
- First proposed API Pilot: private artifacts, human QA, staged2+2 calls only after separate authorization;
  no DB lease held for manual review. Model selection ready; real Pilot/reviewer deployment not ready.
- 005 conditional apply recommendation; no source/SQL/DB/AI changes. Existing23/50/55 tests PASS,
  accepted runtime reused. Analytics/School/Coupon/Owner iOS work preserved.


## 2026-09-29 — Essay L2-A2 provider provenance / telemetry

- [Server binding + telemetry](essay-lab-provider-provenance-l2-a2.md): KEEP19, total_tokens nullable,
  empty deployment policy resolver, fenced worker RPC; native/local JWT and L1 regressions PASS.
- Forward005 NOT_APPLIED; no model selected, real AI0, reviewer BLOCKED, Production/traffic OFF.
- Historical v1.2/unconfigured runs and Owner iOS changes preserved. Owner review → model selection.


## 2026-09-29 — Essay L2-A partial worker integration

- [L2 boundary/report](essay-lab-worker-provider-l2.md): strict Provider parsing, frozen package, independent signed review, fenced synthetic orchestration and local JWT tests.
- Real API calls0; model/credential/reviewer and unconfigured immutable processing metadata remain blockers. No schema/RPC/Production mutation; L1/iOS/Claude files preserved.

## 2026-09-29 — Essay L1 live client integration

- [L1 contract and validation](essay-lab-ui-ux-v1.md#live-integration-l1--2026-09-29): Supabase gateway, authoritative status/credit, CAS/immutable submissions, result/Scaffolding/history and Auth isolation.
- Real local Dart JWT/PostgREST and existing G1/Scaffolding regressions PASS; Android/iOS simulator builds PASS.
- Production writes/AI OFF, no DB/RPC/migration changes; Owner/Claude files preserved. Next Owner review → worker/provider.

## 2026-09-29 — Owner 2026–2027 roadmap and monetization

- [2026–2027 canonical roadmap](roadmap-monetization-and-in-app-learning.md#20262027-roadmap-and-monetization--owner-decision-2026-09-29) integrates Store launch/stabilization, Mock/CSAT BETA and Subscription direction.
- Existing routes linked; prior decisions preserved with precedence. Wiki only, no code/DB/AI/Store changes.

## 2026-09-29 — L1 status projection blocker resolved

- [Owner status RPC](essay-lab-server-transactions.md#owner-status-projection): one read-only projection, no table/column/history/RLS changes.
- Native/JWT55 each, G1/Scaffolding regressions and static46 PASS. Approved29000400 applied; post25 PASS; ledger21/pending0, existing data/contracts unchanged.
- Ready to resume L1 after Owner review; no Flutter/AI/worker/IAP/student traffic started.

## 2026-09-29 — G1 Production apply PASS

- [G1 apply](essay-lab-server-transactions.md#production-apply--owner-authorized-2026-09-29): approved29000300 only, exact2ce0840 bytes; current HEAD retained.
- Preflight/dry-run/apply/read-only post151 PASS; ledger20/pending0, KEEP19, Product rows0, canonical fingerprints preserved.
- Signup activation deployed; no test users/manual grants/backfill/AI/IAP. Next Owner review → separate Live Integration approval.

## 2026-09-29 — Growth G1 Credit core implemented, not deployed

- [Canonical policy](essay-lab-product-v1.md#credits--g1-commercial-policy-2026-09-29): new session v2 repeated paid/included pairs; existing v1 preserved.
- Signup +3 once and finance-only manual grant use existing ledger; KEEP19, one column, two RPCs, one forward migration.
- [Runtime/security evidence](essay-lab-server-transactions.md#g1-credit-commercial-core--2026-09-29): native84/JWT88 plus legacy suites PASS; no Production/AI/UI/payment-provider work.
- Owner G1 review → Production apply decision → G2.

## 2026-09-28 — B1/B2 security resolution PASS

- [Resolution](essay-lab-security-resolution.md):9 helper EXECUTE revokes applied via single004 forward migration; original migrations unchanged.
- B2 exact managed ADMIN-only contract verified, including explicit self-regrant power; no worker/client membership.
- Native77+55+17, local JWT/PostgREST37, static52 PASS. Production47 definitions match, ledger17/no pending, canonical unchanged/new rows0.
- Schema DEPLOYED/security PASS; Product implementation ready, real student/AI/worker/UI remain disabled.

## 2026-09-28 — Product migrations applied; security contract blocker

- [Production apply](essay-lab-production-apply.md): approved3 applied once; ledger16, no pending;47 definitions match,19 tables empty, canonical unchanged.
- Post-apply FAIL:9 service_role trigger-helper EXECUTE grants and3 postgres ADMIN-only memberships differ from allowlist. No corrective mutation/retry.
-10 offline tests PASS. Student/AI/worker/UI remain disabled; Owner review of exact blockers next.

## 2026-09-28 — Authorized baseline write verified; dry-run PASS

- [Baseline](production-migration-baseline-reconciliation.md): supported explicit repair recorded exactly13 approved historical versions; metadata AST match.
- Actual migration list/dry-run show only Product3 pending; seed/role bundles empty, vault skipped. No actual Product apply.
- Application catalog and canonical counts/fingerprints unchanged.4 focused tests PASS; Owner files preserved; STOP pending apply approval.

## 2026-09-28 — Baseline adoption final current-state check

- [Adoption](production-migration-baseline-reconciliation.md): Owner confirms SQL Editor manual deployment context; no further CLI execution archaeology.
- Three correction invariants all0/PASS; existing1569 comparisons reused.13-version baseline adoption READY; Product3 pending.
- No history write/repair/list/push/dry-run/apply;4 focused tests PASS. Controlled write plan prepared, separate approval next.

## 2026-09-28 — Migration history read-only reconciliation

- [Baseline](production-migration-baseline-reconciliation.md):16 migrations;10 state-equivalent/unproven,3 historical backfill unknowns,3 confirmed pending.
- 1569 catalog comparisons match; no semantic divergence. History writes/apply NOT READY; canonical fingerprints unchanged.
- CLI explicit-version repair plan only; no list/repair/push/dry-run or Production writes. Owner files preserved.

## 2026-09-28 — Production read-only preflight blocked

- [Preflight](essay-lab-production-preflight.md): catalog/count checks PASS; migration history schema absent, apply readiness NO.
- Existing canonical5/21/134 and fingerprints unchanged; orphans0;19 target tables/28 functions absent.
- No history repair, Production apply, student seed or Owner SQL request. Offline10 tests and Wiki/diff checks.

## 2026-09-27 — Essay Pilot continuation applied

- [Pilot](essay-lab-pilot-2025.md): Owner released3 year holds and adopted batch review.
  Sequential university checkpoints applied3 universities/19 exams/121 official verified
  mappings over38 unchanged resources. Two answer-subtype roles await grouped review.
- Actual role RLS/read/write denial and repeated evidence queries PASS; guest REST3/19/121.
  Initial operator role restoration error rolled back0/0/0, corrected without DB changes.
  No schema/UI/AI/expansion; next Owner review and separate prototype/remaining-Pilot gate.

## 2026-09-27 — Essay Pilot Phase1 stopped before write

- [Pilot stop](essay-lab-pilot-2025.md): Owner foundation apply confirmed READ ONLY,
  counts0/0/0. Inspected38 candidate PDFs from3 universities; KHU source1633
  chemistry/biology/physics answer headers2024 versus file/section2025.
- Owner §17 identity-conflict STOP honored before any university apply. No mappings,
  source mutations, schema changes or prototype exam selection. Exact UUID/hash
  evidence retained; Owner resolution/scoped continuation gate next.

## 2026-09-27 — Owner-approved Essay schema migration promotion

- [Foundation](essay-lab-data-foundation.md#owner-application-package--approved-schema-execution-pending):
  platform-wide universities; removed context UNIQUE, retained UUID/stable-key identity.
- Existing text locator supports page/section/question citations; no new entity/column.
- Migration20260927000200 PREPARED/NOT APPLIED; Owner preflight/validation SQL ready.
- Focused19 + existing schema/Study16 tests PASS; no Production apply/seed/UI/AI.
  Owner iOS/accepted-state preserved; STOP before Production execution.

## 2026-09-27 — Essay LAB 2025 Pilot schema review package

- [Foundation](essay-lab-data-foundation.md): 3 new tables proposed, existing
  resources reused; exam/source identity separate, multi-role links and provenance.
- READ ONLY live schema + guest55 resources inspected:44 exam attachments across
  4 universities; Pusan2025 guide only, Chung-Ang2025 missing. No invented roles.
- Reused local Manus/LAB public subset and boundaries; full42/53 master unavailable
  locally, no broad research repeated. SQL draft outside migrations, no apply/seed.
- Offline17 + existing schema/Study16 tests and schema checker PASS; native PostgreSQL execution
  NOT_RUN (prerequisite absent). No Flutter changes. Owner schema review then STOP.

## 2026-09-27 — Materials final closeout / Essay LAB priority

- [Closeout](materials-final-closeout-2026-09-27.md):915 archive entries checked;
  +243 exams/+127 essays,37 bounded groups,14833 exact inserts. Public441 read paths
  PASS; active296 exams/135 essays. Duplicates/collisions/unrelated mutations0.
- Partial1474/1447 inactive, sources retained,2 test recent views deleted;1432 month
  corrected5→4. Source343 genuine exception; original52 hold releases18 full-set
  counterparts only. Accepted-state/1710/Owner iOS/onboarding preserved.
- Busan1593 `other` PDF works through existing deployed resolver (HTTP206/%PDF);
  Essay split/combined/guide CTA corrected. No schema/new architecture.
- Analyze/focused38/Python389/resolver38 PASS. Full855 PASS/skip1/known3 failures;
  native PostgreSQL25 NOT_RUN. Owner native QA remains PENDING, not CLOSED.
- [Owner handoff](materials-closeout-essay-lab-handoff.md): Essay LAB P0 canonical
  model after device PASS/separate instruction; analytics afterward. STOP for QA.

## 2026-09-27 — Phase3 FULL_SET22 Production publication

- [Four-group closeout](exam-full-set-publication-2026-09-27.md): planned=actual
  183/243/208/209 rows;843 total. Each group fresh FULL_SET/resource/private gate,
  apply/activation and exact/public checkpoint PASS before the next group.
- Active73 content/55 exams; new G1:13/G2:8/G3:1. Existing24, recent ordering and
  outside-scope canonical digests preserved; duplicates/collisions0. Script13/Box22
  fallback explicitly accepted; no resolver/schema/classifier/App code changes.
- Python384/resolver37 PASS; native PostgreSQL25 NOT_RUN. REVIEW35/identity52 HOLD,
  replacement pairs/1710/accepted-state/Owner files preserved. Remaining171.
- NEXT Owner device spot-check; no further publication authorized.

## 2026-09-27 — Exam FULL_SET publication preflight (no writes)

- [Fresh22 + private preflight](exam-full-set-publication-preflight-2026-09-27.md):
  FULL_SET22 retained, no downgrade/drift. Planned843 rows (resources515), all insert;
  collisions/existing active/inactive/noop/update0. Existing24 exact/public PASS.
- PDF493 HTTP206/signature PASS;480 direct contract,13 scripts +22 Box audio fallback.
  Box GET200/MP3 metadata22; HEAD404 alone was not a valid availability verdict.
- Propose four groups111/151/126/127 resources, no apply/activation. Python384 and
  resolver37 PASS; native PostgreSQL25 NOT_RUN. REVIEW35/52 HOLD and1710 preserved.
- Owner approval gate only; no Production/schema/accepted-state/App code changes.

## 2026-09-27 — Materials Exam Canonical Audit Phase2 (offline)

- [Evidence/classifier/replacement plans](exam-canonical-audit-phase2-2026-09-27.md):
  writer27 + active16 reevaluated;77 bounded source rechecks, attachment metadata
  unchanged;185 cached sibling scan. Strict FULL_SET0; prior30 remain provisional
  pending independently verified profiles. No forced ambiguous resolution.
- 27 focused tests,190 ingestion tests,344 available offline Python tests PASS;
  25 native-PostgreSQL tests prerequisite unavailable. No Flutter code changes.
- 1474→1431 confirmed subset but target52 HOLD;1447→1404 candidate retains date/
  historical-profile conflict. Both bookmark0/recent1; scoring/study refs0. Existing
  merge pointer sufficient, App redirect/reference preservation needs separate gate.
- Read-only Production hashes unchanged; no apply/activation/deactivation/delete,
  migration, next batch, accepted-state/52/1710 changes. Owner iOS/QA preserved.


## 2026-09-27 — D-Day micro-polish: title 15, representative D-N 19sp

- Delete on device re-check: PASS (cancel + actual delete). Two micro changes only:
  app title limit 20 → **15** code points (domain/form/validator; repo decode clamps
  legacy titles to 15; Production `day_targets.title` check stays 80, no migration);
  representative D-N font +1pt (sectionTitle 18 → **19sp**), no other UI/color/spacing
  /layout change. day_event_test title case → 15 PASS / 16 FAIL; analyze clean;
  Home regression PASS. Final visual device check pending.

## 2026-09-27 — D-Day device follow-up: delete fix + representative polish

- Owner device first pass: all tested D-Day functions PASS except event deletion
  (confirm modal 취소/삭제 unresponsive). Fixed + applied requested UI polish; no
  DB/schema/migration change.
- Delete-confirm dialog now pops via its own dialog context (was the captured
  sheet context → stale after rebuild → unresponsive). 취소 keeps event; 삭제 =
  confirmed delete; failure keeps sheet open; primary delete → nearest fallback.
- Representative consolidated into one strong row `📅 title · date(요일)  D-N` +
  설정 (removed the large hero D-N row); wraps at 360/2×. Accent → clear blue
  `AppTokens.info`; primary text → `AppTokens.textPrimary`. Compact keeps trailing
  D-N. Title limit 80→**20** code points (domain/form/decode; DB stays 80, no
  migration; legacy >20 titles clamped on load).
- Tests: day_event_test 18 PASS (adds title 20/21, representative row, delete
  cancel/confirm); Home regression (day_target, persistence, home_compact, day10_b,
  study_home_polish) PASS; flutter analyze clean. Device re-check pending.

## 2026-09-26 — Multi D-Day implemented (Production schema applied)

- Expanded D-Day from a single profile target to an owner-scoped event collection
  with one user-chosen representative. New `lib/features/home/domain/day_event.dart`
  (+ weekday `YYYY.MM.DD.(요일)` formatter, representative/compact helpers),
  `day_event_repository.dart`, `data/supabase_day_event_repository.dart`,
  `day_event_providers.dart`; `day_target_card.dart` rewritten to the representative
  big card (existing hierarchy) + compact upcoming list (collapsed 2, more/less) +
  manage sheet (RadioGroup primary, add/edit/delete). Single-target domain/repo kept
  for compatibility.
- Migration `supabase/migrations/20260926000100_day_targets.sql`: `day_targets`
  (RLS owner-only CRUD, partial unique index `(owner_id) where is_primary`), backfills
  each existing `profiles.target_date/target_label` as a primary event (guarded),
  keeps the legacy columns. Owner applied to Production 2026-09-26: table_exists=1,
  rls_enabled, 4 policies, single-primary index, event_rows=2, legacy_pairs=2,
  backfill_missing=0, multi_primary=0, null_owner=0, columns_kept=2. Claude performed
  no Production mutation.
- Guest session-only; auth owner-scoped persistence + account isolation; representative
  fallback (nearest upcoming) is display-only (no DB write); primary past kept.
- Tests: `test/day_event_test.dart` 14 PASS (domain/controller incl. save-failure +
  responsive 360/428 × 1×/2×); direct regression (day_target, persistence, home_compact,
  day10_b, study_home_polish) PASS; `flutter analyze` clean. Owner device acceptance
  pending. Calendar/자동 입시 일정 = PLANNED; 학교 수행평가 공개 평가계획 연동 = FUTURE RESEARCH.

## 2026-09-26 — 1710 9월 모의평가: non-core taxonomy gap no longer blocks publication

- User-first product decision: an incomplete non-core subject taxonomy (제2외국어/
  한문) must not hold back a whole exam post. Made `subject_taxonomy_gap` an
  ADVISORY case (was soft/confidence-downgrading). This aligns the publication
  gate with the existing canonical decision that "taxonomy activity does not
  determine occurrence/resource publication" (decisions.md); no 1710-specific
  code, no new writer/taxonomy/migration.
- Effect: a recognized-but-unmapped subject publishes with its raw label and
  subject_id NULL (never force-mapped to a wrong subject); the gap is recorded as
  a deferred advisory to complete in Wave 1. Blocking gates (exam metadata,
  identity collision, category) still hold the whole post; `resource_kind_unknown`
  stays soft (1618 remains HELD, untouched).
- 1710 fresh dry-run now: content_type exam / evaluation_mock / 2026 / 2027학년도 /
  9월 / 고3, confidence high, publishable. Core 24 subjects mapped; 9 제2외국어/한문
  unmapped (raw label, subject_id NULL, 0 forced provisional). PLANNED_INSERTS:
  source_posts 1, content_items 1, exams 1, exam_subjects 33, resources 67.
- test_subject_recognition updated to the new policy (+ a blocking-still-holds
  test); full ingestion + Pilot C + controlled-apply/activation regression green.
  PRODUCTION_WRITE 0 (Owner runs apply then activation).

## 2026-09-26 — Daily Sync A3-1 generalize controlled activation (offline; PRODUCTION_WRITE 0)

- Owner completed the controlled Production apply of 1712/1711/1649 (insert-only,
  staged inactive): totals 26/26/26/399/814, active still 23/363/739.
- Generalized the activation core `publish_pilot_c.py` to activate an explicit
  approved post set, reusing the same scope-parameterized ACTIVATE SQL and
  affected-row guards. New `publish_scope()` runs a scope-LOCAL fail-closed
  preflight (expected shape, target fully inactive, no verified/signed/blocking/
  orphan in scope) and a UPDATE-only postflight (active +expected, row totals
  unchanged, scope stable). Pilot C's whole-table validator/`publish()` are
  untouched; `--post-ids`/`--expect` share the same core.
- test_general_activation (8) covers happy path + every refusal; Pilot C
  regression (test_publish_pilot_c) and full ingestion suite unchanged/green.
- Activation is Owner-run interactively (getpass DB password); PRODUCTION_WRITE 0
  here. Accepted-state advance + delta re-check follow the Owner's activation.

## 2026-09-26 — Daily Sync A3-1 generalize controlled apply (offline; PRODUCTION_WRITE 0)

- Generalized the existing controlled apply so it accepts an explicit
  Owner-approved id set, not only Pilot C. No new writer/architecture: the same
  `writer.assert_in_scope` / `apply.py` core and every safety gate are reused.
  - `writer.PilotScope` gains optional `approved_ids` (None = Pilot C, unchanged);
    `assert_in_scope` refuses any plan outside the approved set. New `approved_scope()`
    keeps all Pilot C invariants (exam type, high confidence, no verified mapping,
    is_active=false) but drops the fixed pilot list and the 2025-2026 year window.
  - `ingest_legendstudy.py` adds `--post-ids`; it and `--pilot c` share the apply
    core. `--post-ids` fetches/plans/apply only those ids; missing → fail closed;
    mutually exclusive with `--pilot`.
- Gates verified offline (test_controlled_apply, 10): no ids → refuse; approved
  high-confidence NEW → allowed; outside-approved → refuse; medium/low → refuse;
  identity collision → refuse; verified mapping → refuse; 2024/2025학년도 CSAT +
  approval → allowed; Pilot C scope unchanged. Full regression (146+12+12+11+4) green.
- Network dry-run for approved 1712/1711/1649 (no apply): 3 high-confidence,
  advisory-only quarantine; apply would be accepted. INSERT plan: source_posts 3,
  content_items 3, exams 3, exam_subjects 36, resources 75. PRODUCTION_WRITE 0.
- 1710/1618 remain HELD (unchanged this task).

## 2026-09-26 — Daily Sync A3 preflight (dry-run only; PRODUCTION_WRITE 0)

- Re-observed the 5 A2 candidates through the existing crawler/parser/normalizer
  (source read only, attachment fetch 0, no new pipeline). Preflight canonical plan
  only; no apply/publish, no accepted-state advance.
- SAFE_TO_PUBLISH (high confidence, valid canonical exam): **1712** (national_mock
  2026-09 고1), **1711** (national_mock 2026-09 고2), **1649** (csat 2024/2025학년도).
- HELD: **1710** — Owner fixed the source title (2027학년도 9월 모의평가) but the source
  category is `◆ "고3"을 위한 공간` (no `모의고사` subcategory token), so classify() —
  which is category-based by contract — yields study_material, not the expected
  평가원 모의평가(exam). This is a source-category data mismatch, not a classifier bug
  (sibling 1706 등 have the full `/3학년 모의고사 전과목 자료` category and classify as
  exam). No taxonomy change made; needs Owner decision. **1618** — evaluation_mock
  parsed but medium confidence (soft `resource_kind_unknown`/`resource_subject_unknown`
  on 1–2 resources); held for resource review.
- Production existing-rows not queried here; per Owner Phase 0 (source_posts=23 =
  Pilot C set) the 5 are expected absent → INSERT, pending a read-only confirmation.
- `.gitignore`: added `.local/` so operator accepted-state/report artifacts are not
  committed. No pipeline code changed; ingestion regression (146+12+11+4) green.

## 2026-09-26 — Daily Sync A2 recent delta (bounded, source read-only)

- Added `tool/ingestion/recent_delta.py` (glue only): loads the A1 accepted state,
  runs the existing bounded discovery + delta contracts, and reports NEW/MODIFIED/
  UNCHANGED. Reuses `BoundedDiscoveryRunner`, `select_candidates`, `observe_selected`,
  `delta` — no new crawler/engine/state model; `discovery.py` unchanged.
- Recency fix: the sitemap carries a real `<lastmod>` per post; `select_candidates`
  ranks not-in-state posts by ascending numeric id, which under the sparse 23-post
  baseline would surface the OLDEST posts (2/4/6/7/8, 2013 lastmod) — a historical
  flood. The glue adds `select_recent_by_lastmod` so the recent unaccepted slice is
  chosen by `lastmod` (per rollout §3, not numeric id) before the unchanged
  `select_candidates`/delta run.
- Live bounded run vs Production accepted state (23): recent candidates
  `1618, 1649, 1710, 1711, 1712` all classified **NEW** (2026-09 mock exams +
  recently-modified 2024/25 기출); baseline post `1709` re-observed → **UNCHANGED**
  (COLD_START_BASELINE_GAP fixed). No historical flood, no failures.
  Source requests ~8 (robots+sitemap+5 landing+1 baseline verify), attachment
  fetch 0, Production write 0, publication 0. Candidates await A3 human review.
- Focused tests `tool/test_recent_delta.py` (4) + ingestion regression
  (146+12+12+11) PASS.

## 2026-09-26 — Daily Sync A1 accepted-state bootstrap (offline)

- Added `tool/ingestion/bootstrap.py`: reconciles the Production canonical
  baseline (23 published `external_post_id`s as authority) with one bounded
  re-observation per post (reusing `PoliteFetcher`/`parse_html`) into a
  `LocalDeltaState`. Fixes COLD_START_BASELINE_GAP so already-published posts are
  not classified `NEW` from empty state.
- Reused delta contract via a new additive public wrapper
  `delta.build_accepted_state_entry` (no duplicate hash/fingerprint/projection
  logic, no second state model). Only canonical IDs accepted; duplicate/mismatch/
  malformed/fetch-failure fail closed; deterministic + idempotent.
- Offline core + `tool/test_ingestion_bootstrap.py` (11 tests) PASS; ingestion
  regression 146+12+12+12 unbroken. No Production read/write, scheduler, migration,
  or attachment fetch. Operator run (read-only baseline query + `--observe`) pending.

## 2026-09-16 — Day 12 Home Information Architecture & Visual Hierarchy

- Reordered Home to D-Day, Study, Meal, Search, Recent Updates and Recent Views;
  removed the duplicate `오늘의 공부` heading and emphasized populated Study
  duration without adding unsupported metrics.
- Added centralized semantic section accents with neutral surfaces and preserved
  Meal, Search, Recent, D-Day, Auth, Feedback and personal-state behavior.
- Focused/full Flutter tests, analyze, Android debug, iOS simulator and physical
  iPhone Profile launch passed. No Production or Supabase mutation.

## 2026-09-15 — Day 9-C3 Saved / Recent UI + MY Integration

- Replaced Saved and Recent placeholders with authenticated personal lists,
  existing MY routes, detail navigation, retry/error/empty states, and Home's
  small recent section. Hydration uses a bounded public content batch query and
  omits inactive/missing content safely.
- Added C3 list, guest safety, ordering, batch, long-title/2× layout and retry
  tests. Full Flutter regression, analyzer, Android debug and documented iOS
  simulator validation passed. No production mutation, publication, or DB/RLS
  change. Publication readiness is YES; actual publication remains unexecuted.

## 2026-09-15 — Day 9-C1 Resource Detail + Safe Open Target

- Reused the existing search → content-detail route and resource repository.
- Added deterministic resource target resolution: unknown resources open only the
  parent LegendStudy source, landing pages open their own source URL, and files
  require a valid `file_url`; no source URL fallback is used for unknown/file.
- Detail resource presentation keeps occurrence-scoped subject grouping, adds the
  approved Korean labels and concise original-page guidance for unknown resources.
- Relevant tests and analyzer pass. No bookmark/recent/MY, DB, ingestion,
  publication or Production mutation. Day 9-C1 is implemented; Day 9-C remains
  incomplete.

## 2026-09-12

- Created public GitHub repository `LC3808/legendstudy-app`.
- Initialized repository with `README.md`.
- Added `AGENTS.md` and `CLAUDE.md`.
- Established repository-local `wiki/` as the canonical long-term development knowledge base.
- Recorded role split: Codex main coder, Claude support/review, ChatGPT planning/review, Manus execution support, user as product owner and default Supabase executor.
- Recorded core constraints: separate from Muselry, no simple WebView, verify wiki against actual code/DB/Git state.
- Added initial product scope, architecture, database, ingestion, design system, and durable decisions documents.
- Re-read the canonical chain in order: `AGENTS.md` → `wiki/index.md` → `wiki/current-status.md` and confirmed the role split and operating rules are internally consistent.
- Re-checked representative current and older `legendstudy.com` content. Confirmed 1,673 archive items and verified that older posts also use a one-post-to-many-resources pattern with PDFs, audio, scripts, and grade-cut material.
- Confirmed legacy taxonomy differences such as mathematics `가형/나형`; ingestion must preserve raw labels and avoid silently forcing modern taxonomy onto historical data.
- Froze the existing `wiki/product-scope.md` as the initial v1.0 implementation scope.
- Advanced project status from Phase 0 to **Phase 1 — implementation kickoff / Flutter scaffold ready**.
- Sitemap/RSS/robots/direct attachment mechanics remain implementation-time verification items where current inspection was inconclusive.

### Issue #1 — Day 1 Flutter scaffold

- Implemented native iOS/Android Flutter shell with Korean Home, Browse, Saved,
  and My Page destinations; feature-oriented presentation and documented future
  domain/data boundaries.
- Chose Riverpod 3.3.2 and go_router 17.0.0 with lifecycle-managed router and
  independent tab branches; added orange/light theme tokens and public config pattern.
- Used Flutter 3.32.0 / Dart 3.8.0. Temporary platform identity is
  `dev.legendstudy.scaffold`; production identity and signing remain owner decisions.
- Added strict analyzer settings and 4 passing tests for startup/navigation,
  direct routes/recovery, 2× text scaling on a small display, and configuration.
- `flutter analyze`, `flutter test`, Android debug APK and iOS simulator build passed.
  Installed and launched on iPhone 17 Pro / iOS 26.5 simulator; home shell verified visually.
- First Android build installed NDK 26.3.11579264. No unresolved build blocker.
- Updated README, current status, architecture, and design system. Secret-pattern
  scan and ignore checks passed. No Supabase schema, backend keys, or production
  signing configuration added. Original launcher branding remains follow-up work.
- Pushed branch `codex/issue-1-flutter-scaffold` to GitHub and opened PR #2.
- ChatGPT review checked routing, Riverpod composition, theme/config setup, test coverage,
  secret handling, temporary platform identifiers, and wiki consistency; no blocking issue found.
- PR #2 was marked ready and squash-merged into `main` as commit
  `873f4e1e0d131bb81dfa63766ff51966764ddd42`; Issue #1 closed through the PR.
- Post-merge `wiki/current-status.md` was corrected so the canonical status no longer
  claims the implementation branch is local/unpublished.

### Issue #3 — Day 2 production identity and brand baseline

- Updated Android applicationId/namespace/Kotlin package and iOS Runner bundle
  identifiers to owner-approved `com.legendstudy.app`; moved MainActivity under
  `com/legendstudy/app/`. RunnerTests uses `com.legendstudy.app.RunnerTests`.
- Both platforms now display `레전드스터디`; Dart package remains `legendstudy_app`.
- Established `assets/brand/` and `source/` with original-asset conventions; no
  original logos are present, so Flutter launcher icons and palette remain unchanged.
- Updated README and current-status, decisions, design-system, architecture wiki.
- Flutter 3.32.0 / Dart 3.8.0: pub get, analysis, 4 tests, Android debug build,
  iOS simulator build and diff checks passed. Verified new identity/display names
  directly in APK metadata and built iOS Info.plist, plus all Xcode configurations.
- Old identifier remains only in historical Day 1 wiki entries. No secrets,
  signing/team, OAuth, backend or feature changes. Store registration not attempted.
- Worked in `~/development/legendstudy-app` on `codex/day-2-production-identity`.
- Pushed commit `017630067c97578008b9f93359af0caef018ede2` and opened PR #4.
- ChatGPT review found no blocking issue in platform identity, display-name, brand-source,
  secret/signing boundary, or wiki changes.
- PR #4 was squash-merged into `main` as commit
  `5699af00c34d5101483f9f2750d2474ecd9aa686`; Issue #3 closed through the PR.
- Post-merge `wiki/current-status.md` was updated so canonical status matches the merged state.


### Day 3 — Data Model v0.1 and Supabase SQL draft

- Re-read canonical documents, verified origin/clean state, updated main and created
  `codex/day-3-data-model-v01` in the official development checkout.
- Read representative public source posts for modern options, legacy 가형/나형,
  calendar/academic-year differences and audio/script/landing-page attachments.
- Initial pre-review baseline (superseded by remediation below): designed eight tables with versioned nullable taxonomy mappings, raw labels,
  resource provenance/composite FK, source-link-first access and stable ingestion keys.
- Added draft migration, offline parser/structural checker and future read-only
  inspection SQL; documented grants/RLS, indexes, cascade boundaries and review cases.
- Initial pre-review validation (historical only): pglast 8.4 accepted 67 migration statements, two PL/pgSQL bodies and eight
  inspection SELECTs; structural checks and diff checks passed. Five offline
  injected safety regressions were detected; credential-pattern scan found no matches.
  No SQL executed.
- Updated database, ingestion, current-status, decisions and architecture wiki.
  No Flutter or platform/dependency changes, and no Supabase project/backend applied.
- Local commit only; push/merge/application require later authorization. ChatGPT
  review followed by Claude RLS/FK/idempotency review is recommended before execution.

## 2026-09-12 — Day 3 review fix

- Applied owner-provided corrections following Claude verdict C against
  `413b58849b1d395815a5090102aa2aa26c8f8b04`, on the same Day 3 branch.
- Fixed source/slug identity, generated date sorting, soft merge, persistent
  quarantine, mapping states, column exposure, taxonomy/content visibility and
  profile/recent upsert contracts. Removed premature indexes/extension dependency.
- Review-fix inventory at that commit (superseded by unified model below): 68 statements,
  9 tables/RLS tables, 15 policies, 9 non-constraint indexes, 7 triggers, 2 functions.
  Fourteen SELECT-only review queries prepared, not executed.
- Strengthened AST/grant/FK/function/trigger/index checks and checked-in mutation
  regressions. Five tests pass, including 31 unsafe schema, two contract and three
  inspection mutation cases. SQL/PLpgSQL grammar checks and diff whitespace check pass.
- S-9 deliberately uses a verified-row ingestion contract, not a protection trigger.
  Deferred URL UNIQUE pending evidence; notifications stay v1.0 with later schema.
- Updated database/ingestion/status/decisions/architecture/product scope and README.
  Complete Claude S-number mapping is unavailable in the supplied directive;
  known S-7/S-8/S-9/S-12 decisions are documented without inventing the rest.
- Owner confirms LegendStudy Supabase is not created/linked. No DB commands,
  SQL execution, source import, SDK/UI work, remote push, merge or other project access.
  Runtime validation remains explicitly pending. Follow-up commit preserves the
  reviewed baseline; no amend.

## 2026-09-12 — Unified content model before deployment

- Applied follow-up scope after review-fix commit 9a45b08, same Day 3 branch.
  Revised the existing unapplied initial migration; no new migration or amend.
- Added content_items for native search/Home/category/detail; moved common source
  identity, slug/publication and merge state there. Exam extension uses shared PK
  and enforced type discriminator. General resources, Saved and Recent target content.
- Preserved versioned/raw taxonomy, same-content scope FK, owner RLS, column grants,
  verified ingestion contract, quarantine and source-link-first behavior.
- Home is source publication/update chronology; modified posts preserve parent IDs
  and upsert resources. Private classification/quarantine precedes publication.
- Read representative study collection (991), admissions column (927), university
  essays (1612/1610) and exam pages; documented five cases, no binary downloads/imports.
- Final draft: 74 statements, 10 RLS tables, 16 policies, 10 non-constraint indexes,
  8 triggers, 2 functions. Fifteen future SELECT-only inspections, never executed.
- Six offline regression methods pass: 45 schema, four personal target/policy, two
  contract and three inspection mutations rejected. SQL/PLpgSQL parser and diff
  whitespace checks pass. No credential-pattern matches in changed files.
- Updated database/ingestion/architecture/product scope/status/decisions/README.
  Supabase still not created/linked/applied. No SQL/DB commands, Flutter feature,
  SDK, import, remote push or merge. Actual runtime acceptance remains pending.

## 2026-09-13 — Final checker hardening

- Applied the supplied Claude Final Delta Review verdict B (minor corrections before
  merge) against b28c003 on the same Day 3 branch. Migration SQL is unchanged.
- Added independent AST checks for slug/URL required global uniqueness, default-private
  publication, generated-date input ranges and critical domain/order constraints.
- Added 52 scalar mutation cases; all 14 test methods pass (106 negative cases total),
  including formatting/comment and equivalent single-column UNIQUE acceptance.
- Prepared orphan active exam SELECT-only inspection (16 inspection statements total)
  and three conditional generated-column fallback notes. No fallback applied.
- SQL/PLpgSQL parsing, checker and git diff --check pass. Updated README/status/database
  minimally; no schema, Flutter, ingestion implementation or architecture changes.
- No Supabase project/link/DB connection/SQL execution, remote push or merge. New
  follow-up commit, no amend. Actual target runtime acceptance remains pending.

## 2026-09-13 — Supabase deployment and runtime results recorded

- Day 3 main merge verified locally at c16350c0a60fe1c6281234a7c2056cf02b54d9ad.
  Owner reports initial migration applied: Success. No rows returned.
- Dedicated LegendStudy project stlhijzpjfgwwdgunlsd, ap-northeast-2 (Seoul), PG 17.6;
  prerequisites passed, separate from Muselry. Inventory: 10 tables, 16 policies,
  10 non-constraint indexes, 8 triggers, 2 functions; RLS enabled, FORCE RLS false.
- Generated feed/date/type columns created/calculated successfully; no fallback.
  Anon REST active reads/inactive [] and private-table permission denials passed.
- Real password-grant JWT users A/B: profiles ownership, bookmarks isolation,
  HTTP 403 spoof rejection, recent isolation and ID-preserving timestamp upsert
  passed. Anon profiles denied HTTP 401. No credentials retained in documentation.
- Taxonomy/content policy separation retained structurally; SQL Editor SET ROLE
  rejected as authoritative client-path proof. Full taxonomy REST trace not supplied.
- Owner confirms fixture cleanup: all 10 application tables 0 rows. Two Auth test
  users may remain for future tests; user deletion is not claimed.
- Updated deployment docs on codex/day-3-post-deployment-docs, including the stale
  ingestion status paragraph. Initial migration unchanged; future changes require
  new migrations. Docs task performed no SQL/DB operations, push or merge.
- Documentation validation: git diff --check and the offline schema checker pass;
  initial migration verified byte-identical to the Day 3 main merge. No SQL executed.
- Next: Day 4 Flutter ↔ Supabase connection; Flutter remains unconnected now.

## 2026-09-13 — Day 4-A Flutter–Supabase foundation

- Started from post-deployment main 5af7905 on codex/day-4-supabase-foundation.
- Added SDK-compatible supabase_flutter 2.15.4, explicit public config validation,
  awaited initialization and injectable client/Auth/repository providers. Existing
  Riverpod/go_router versions preserved; test-only http/integration_test added.
- Content uses exact public projection, source-time feed ordering, bounded escaped
  title/summary search and nullable slug reads. Personal repositories enforce current
  session ownership and narrow profile/bookmark/recent payload contracts.
- Home/Browse display minimal loading/empty/error/data/search; no UI redesign,
  login/OAuth, ingestion, DB schema or migration change. Signed-out personal calls
  are safe (empty reads, typed rejected writes without network).
- AGENTS/CLAUDE and Wiki align Claude UI/UX leadership with Codex implementation.
- pub get/analyze and 18 tests (14 new): PASS. Android/iOS simulator debug builds
  PASS; Android NDK 27 required by native plugins. CocoaPods configuration added.
- Installed/launched iPhone 17 Pro iOS 26.5; config-missing screen visually verified.
  Real LegendStudy init/read smoke NOT RUN: no local publishable key/config supplied.
  Opt-in read-only integration test prepared; no test login or fixture creation.
- diff check, credential scan, local-config/signing ignore checks and initial
  migration byte comparison: PASS. No Supabase SQL, remote push or merge performed.
- Next: local configured smoke, then Claude UI/UX v1 specs → Codex UI implementation.

## 2026-09-13 — Day 4-A final actual Flutter smoke

- Continued from clean 033ec66 on codex/day-4-supabase-foundation.
- Expanded the opt-in iOS test to observe actual Home/Browse loading-to-empty,
  active Auth subscription and all signed-out personal repository read/write paths.
- Real Supabase initialization PASS; dedicated LegendStudy content GET x3 HTTP 200,
  empty content_items as expected; Home/Browse empty and Auth signedOut PASS.
- Fixed test-harness subscription lifetime after a timeout; no production code fix
  was needed. Read-only host/path/method guard prevents DB writes; transport logs
  only status/count. Local public key never enters source/fixtures/Wiki/logs/Git.
- No SQL/schema/migration, data insert, OAuth test, UI redesign, push or merge.
- Next after Day 4-A merge: Day 5 approved Claude UI/UX v1.1, planned canonical
  wiki/ui-ux-v1.md; start with 홈 · 자료 · 학습 · MY shell in a separate task.

- Final regression: flutter pub get/analyze PASS; 18 unit/widget tests PASS;
  one actual iOS integration smoke PASS. Android debug and iOS simulator debug
  builds PASS. Configured normal app installed/launched separately; Home empty
  screenshot visually checked with no settings/network error.
- git diff --check, credential-pattern scan, exact supplied-key scan and local
  config ignore checks PASS. Initial migration byte-identical; only integration
  test and these two Wiki documents changed. No credentials committed.
- No remaining blocker; local follow-up commit only, no push/merge.

## 2026-09-13 — Reverification with owner-managed external config

- Re-ran on codex/day-4-supabase-foundation from clean 5dcded2 using
  --dart-define-from-file=/Users/woojinchang/legendstudy-local.json.
  The owner-managed file remains outside the repository and was not modified;
  its credential value is not copied into these documents, tests or Git.
- Actual iPhone 17 Pro / iOS 26.5 smoke PASS: Supabase initialization, dedicated
  project content GET x3 HTTP 200, content_items [], Home/Browse loading → empty,
  auth signedOut; personal reads empty and writes SignedOutException without network.
- Full regression PASS: pub get, analyze, 18 unit/widget tests, one actual iOS
  integration test, Android debug build and iOS simulator debug build. Both builds
  used the same external configuration. git diff --check PASS.
- Credential-pattern and exact external-key scans PASS for repository candidates;
  local-config ignore checks PASS. Initial migration remains byte-identical.
  No app/test code, DB/schema/migration/SQL, imports or UI changes in this rerun.
- Documentation-only follow-up local commit; no push/merge. No blocker.

## 2026-09-13 — Day 5 UI shell and official v1.1 specification

- Verified main merge 20ae5bf and started codex/day-5-ui-shell. Added canonical
  ui-ux-v1.md from the owner's approved directive, registered UI reading order and
  updated product scope/decisions: school/NEIS/timer/history/social Auth/ad support
  are v1 goals but remain outside Day 5 backend implementation.
- Four stateful branches 홈/자료/학습/MY. Preserved Saved code under /my/saved,
  added school/recent shells, legacy redirects and root native material detail shell.
- Home section skeleton retains actual recent updates; Materials retains repository
  search. Study is idle-only, MY observes Auth. No fake ads, records, meal or purchase.
- Refined spacing/type/radius/divider tokens and shared header/card/state widgets;
  page-local Material boundaries keep ink effects scoped through nested navigation.
- pub get/analyze PASS; all 24 tests PASS, six new shell/state/semantics cases.
  Android/iOS builds PASS. iPhone 17 Pro visual checks: all tabs and MY Saved.
  Existing real Supabase smoke also PASS (3 GETs, HTTP 200, empty, signedOut).
- diff/security/ignore checks PASS; exact local key absent from Git candidates.
  Migration, repository data implementations and dependencies unchanged. No SQL,
  school/meal DB, timer runtime, OAuth, ads/IAP, import or ingestion.
- No separate Claude original supplied: canonical document explicitly identifies
  its approved-directive provenance. Local commit only; no push/merge; no blocker.


## 2026-09-13 — Day 5 official brand assets

- Added the owner's three canonical originals unchanged with hashes/provenance.
  Replaced Home's temporary book icon/Text lockup with the official Korean wordmark
  crop; maintained system typography, orange theme and existing navigation/data.
- Initially classified the 72×72 image as the launcher canonical source; the
  owner corrected that classification in the subsequent asset-role entry below.
  Platform launcher icons remained Flutter placeholders.
- analyze PASS, 24 tests PASS, Android debug/iOS simulator builds PASS. Configured
  iPhone 17 Pro Home screenshot inspected. Source hashes, exact crop pixels,
  packaged Android asset and diff/security checks PASS. Existing Supabase code and
  migration unchanged; no SQL, OAuth, school/meal/timer service, AdMob or IAP work.
- Local follow-up commit only, preserving 56ecec5; no push or merge.


## 2026-09-13 — Correct official symbol and legacy favicon roles

- Corrected assets/brand/README.md, design-system and active status/architecture:
  square logo's orange memo/document + pencil is the official core symbol and
  future launcher design reference; 72×72 “study” is a legacy favicon only.
- Launcher replacement and high-resolution production/restoration remain future
  brand work. Do not enlarge the low-resolution square image into final launcher art.
- Home remains unchanged; size/spacing/hierarchy and contrast refinements recorded
  as provisional future UI work. Source/generated image bytes and all code unchanged.
- Documentation-only follow-up after 9abbb08; diff/scope checks PASS. Flutter tests
  and builds not rerun. No DB/Supabase changes, push or merge.


## 2026-09-13 — Day 6 entry P0 search/cards

- Verified clean main/origin at 7e241e8; created codex/day-6-materials-search.
- Refined Home search entry, Materials submit/clear and IME-aware 200-character
  limit. Compact content cards add neutral type badges and real date metadata.
  Preserved routing, projections, Auth/personal repositories and DB contracts.
- P0 validation: flutter analyze PASS; 26 unit/widget tests PASS; git diff --check
  PASS. UI tests cover navigation, submit/clear, tab/detail return state, type/date
  cards and 360×640/2× scaling. No push/merge; P1 refinement follows.


## 2026-09-13 — Day 6 entry P1 hierarchy / completion

- Applied smaller spacing/wordmark, separate divider/card borders, section typography,
  centered spinner and consistent selected NavigationBar icons/label weight.
  Recorded canonical UI/token refinements and deferred feature boundaries.
- Final analyze PASS; 26 tests PASS; Android debug and iOS simulator builds PASS.
  Home→Materials visual check on iPhone 17 Pro / iOS 26.5 passed. Diff/security and
  unchanged router/backend/config/assets/dependency checks PASS. No DB/SQL work.
- Two local refinement commits on codex/day-6-materials-search from main 7e241e8.
  Ready for scoped Day 6 actual features; no blocker, push or merge.


## 2026-09-13 — Day 6 Materials/Search/native resource detail

- From clean 027ba1d on codex/day-6-materials-search, added real content-type filters,
  batched exam metadata, native single-title detail and resource/subject left fallback.
  All existing query guards and routing topology retained; no schema/migration work.
- Actual projections verified on five public tables (HTTP 200/0 rows). Used existing
  file_extension/file_size; link_status is private, so no availability claim or
  broken/restricted classification. A future eligibility contract is needed for that.
- url_launcher already locked at 6.3.2 promoted to direct dependency for external
  HTTP(S) actions; no WebView/PDF renderer or fake runtime data. Source/file priority
  and OS launch failure feedback tested; live files unavailable in the empty DB.
- analyze PASS, 56 tests PASS, Android debug/iOS simulator builds PASS. Real Flutter
  read-only smoke: eight GETs HTTP 200/empty, initialized/signedOut, safe personal
  calls. Normal simulator Home→exam filter and tab-return state visually checked.
- diff/security/exact-key/immutable schema checks PASS. One local feature commit;
  no push, PR or merge. Day 7 can build on this baseline with the documented limits.


## 2026-09-13 — Day 7 storage contract preflight / proposal only

- Branched from 30cdcb47; profiles has no school fields. Read-only proposed-column
  probe returned 42703. Stopped feature work per owner's STOP 2/3.
- Added school storage proposal with exact new SQL, owner RLS impact, validation
  and rollback. No migration file or SQL execution. Official NEIS school sample
  confirmed identifier names only; production key/meal review still pending.
- Documentation-only local commit; diff check PASS. Existing code/schema untouched,
  tests/builds not rerun. No Supabase write, push, PR or merge; approval required.


## 2026-09-13 — Prepare approved school storage migration

- Preserved 4078017; added new profile_school_selection migration and read-only
  before/after verification SQL. Nullable code pair + value CHECK, authenticated
  column INSERT/UPDATE only; existing owner RLS/profile contract unchanged.
- Official NEIS sample reconfirmed code examples; no invented code regex. Proposal
  updated to approved direction / prepared / NOT APPLIED with exact owner SQL.
- pglast syntax and new AST gate PASS; five unsafe mutations rejected; existing
  checker/14 tests PASS; diff/secret scan PASS. Initial migration and Flutter intact.
- No DB application or production writes. Owner deployment/REST/JWT verification
  pending before Day 7 implementation. Local commit only; no push/PR/merge.


## 2026-09-13 — Day 7 School / NEIS resumed implementation

- Owner reports school-storage migration deployed/validated; updated database and
  current status, keeping applied migration bytes unchanged. No Codex production SQL.
- Added Profile pair save/clear, school domain/repository, MY submit-search/selection,
  guest session selection and Home meal states. Auth-change/late-write isolation,
  Korea date rollover, source attribution and menu normalization included.
- NEIS official terms forbid issued-key disclosure: prepared a public read-only
  bounded Edge Function; key stays server-side, not in Flutter. Not deployed.
- Analyze/77 Flutter tests/Deno check/9 proxy tests/Android/iOS builds PASS.
  Actual simulator Home → school → back verified. Official sample school, dated
  meal and INFO-200 reads confirmed; production keyed/proxy smoke not claimed.
- Actual JWT A/B tests pending external account credentials; reusable safe harness
  prepared. No production fixture writes or auth-user creation/deletion this run.
  Live Day 7 acceptance pending; no Day 8 completion/readiness claim, push/PR/merge.

- Final repository checks: credential-pattern and exact external publishable-key
  scans PASS; applied migration bytes unchanged; git diff --check PASS.


## 2026-09-13 — Compact NEIS attribution UI

- Moved Home source to the right of the school action in the same row; original
  no-school visibility retained. School footer now uses short secondary/meta copy.
- Shared >=48×48 source button opens a concise native explanation with close action.
- Analyze and 85 Flutter tests PASS; 360×640 at 1×/2× covers Home no-school/data/
  empty, school setup, touch bounds and dialog. Existing card height unchanged
  when unset; reduced by 18px/40px for selected-school data/empty in layout tests.
- UI-only refinement; data/API/storage/state logic unchanged. diff --check PASS.
  Existing untracked supabase/.temp/ excluded. No push, PR or merge.


## 2026-09-13 — Home daily dashboard follow-up

- Preserved compact-attribution commit; official wordmark derivative now crops
  레전드스터디 only (216×55, x=718..933/y=64..118), renders at 180px. Originals unchanged.
- School/study actions share heading rows; no Home attribution. Compact school
  footer/dialog retained. Cards retain 48px actions and reduce vertical padding
  from 16px to 8px; header/inter-section spacing is tightened without font changes.
- One session-only D-Day supports date/label/settings/clear; exit reset and no
  account save are disclosed. Korean midnight, leap/year boundaries, expired
  states and identity isolation tested. Production target fields absent (42703);
  no permanent persistence or production SQL/data write performed.
- Analyze PASS; 93 Flutter tests PASS including existing NEIS/School tests and
  360×640 at 1×/2×. At 1×, study body bottom is y=539 (unset), 535 (meal fixture),
  514 (empty), above NavigationBar at y=560. This is current extent, not a claimed
  before/after pixel reduction. Longer real menus and 2× text require scrolling.
- Android debug and iOS simulator builds PASS. Configured iOS app Home, D-Day
  reset notice and calendar inspected; /tmp/legendstudy-home-refined.png captured.
  Guest school selection resets on app restart as before. No authenticated
  persistence/runtime-gate completion is claimed.
- Credential-pattern scan and git diff --check PASS; applied migrations and
  canonical brand source bytes unchanged. CLI .temp remains untracked/excluded.
  No push, PR or merge.


## 2026-09-13 — D-Day storage proposal / STOP

- Prepared supabase/proposals/profile_day_target.sql and
  day-7-dday-storage-proposal.md: nullable target_date/target_label pair, finite
  date, trimmed 1–80-char label and authenticated column grants. Existing RLS,
  anon restrictions, profile/school payload contracts and migration bytes preserved.
- Proposal execution SQL (5 statements), verification queries and rollback parse
  successfully with pglast; embedded SQL identical. Diff/credential scan PASS.
- No production SQL/schema/data change. Proposal deliberately stays outside applied
  migrations pending approval. STOP before application; session UI is not persistent.
  No push, PR or merge. Existing untracked CLI metadata excluded.


## 2026-09-13 — D-Day information hierarchy

- Schedule name and countdown now share the first row with settings at the right.
  Long names ellipsize; countdown and >=48px settings target take priority.
- Active countdown uses primarySoft pill, textPrimary 16sp/w800 with zero tracking;
  no orange-on-white small text or red warning color. Exact date is secondary on
  the second row. Expired targets use plain secondary 지난 일정, without a pill.
- 360×640 at 1×/2× verified for long labels and D-DAY/D-1/D-23/D-999/D-7300/expired;
  header alignment, full countdown, date position, targets and no increased card
  height verified. Analyze PASS, all 95 Flutter tests PASS, diff check PASS.
- UI only; session storage, calendar rules and pending DB approval remain unchanged.
  Platform builds not repeated for this typography-only change. No push/PR/merge.


## 2026-09-13 — Final D-Day storage migration preparation

- Owner approved Home UI and requested the migration stage. Added new migration
  20260913000200_profile_day_target.sql; neither existing migration was modified.
  Historical proposal retained, final execution/validation/rollback SQL and dedicated
  save/clear contract documented in day-7-dday-storage-proposal.md.
- Nullable finite date + trimmed 1–80-character label pair; authenticated column
  grants only, existing ownership RLS reused. No current_date-dependent CHECK.
- Migration/preflight/catalog/rollback parser PASS; embedded file identity, original
  migration bytes, credential scan and diff check PASS. No Flutter code change.
- Production applied: NO. Next: owner preflight → owner SQL Editor execution →
  catalog checks → actual JWT/REST pair and other-field preservation acceptance.
  Home remains session-only until authenticated repository work is approved and verified.
  No production SQL/data mutation, push, PR or merge. Existing CLI .temp excluded.


## 2026-09-13 — Owner D-Day migration application report

- Owner confirms production D-Day migration and pre/post checks completed:
  profile_rows 0→0, digest unchanged, populated_targets=invalid_pairs=0.
  DB preparation STOP released. No SQL executed by Codex.
- Dedicated tool/verify_day_target_jwt.py prepared. Uses actual login JWTs,
  narrow save/clear payloads and owner-only fixture cleanup; no service credentials.
  Hidden terminal password entry supported. Python syntax/diff checks PASS.
- Awaiting external credentials or owner execution result. D-Day JWT acceptance,
  Flutter persistence and runtime smoke are NOT yet verified. Flutter remains
  session-only; no feature commit, push, PR or merge at this checkpoint.


## 2026-09-13 — D-Day JWT preflight diagnostics fix

- Owner independently confirmed A/B login and empty profile reads plus migrated
  target fields, validated CHECK and grants. Do not infer a DB/account defect from
  the old generic preflight failure message.
- Verifier now reports A/B login status, profile read status/count, named identity/
  shape/empty checks, safe HTTP/JSON/TLS/timeout failure codes; unknown acceptance
  failures retain source-line identifiers. No response bodies, tokens or headers printed.
- Input/returned email case and surrounding whitespace normalized while retaining
  pinned account identity. User UUID/token shape validated. Entire SELECT/filter
  query encoded together; A and B empty checks no longer short-circuit silently.
- --preflight-only performs authentication and reads, with no profile mutations.
  Full mode retains cleanup of only this run's registered profiles and auth-user retention.
- 12 offline regression tests PASS, including healthy preflight, malformed responses,
  TLS/status diagnostics, non-disclosure, existing-row refusal and uncertain-write
  cleanup. Python syntax, credential scan, unchanged migrations and diff check PASS.
- Exact production failure cause remains unconfirmed without rerun diagnostics.
  No production request/SQL/user change performed in this debugging task. Flutter
  persistence remains gated on real JWT acceptance. No push, PR or merge.


## 2026-09-13 — D-Day Flutter persistence implementation

- Owner confirms D-Day JWT/REST acceptance and cleanup PASS after production migration.
- Added dedicated narrow-payload repository and authenticated asynchronous target
  controller, failure-preserving editor, guest-only memory state and stale identity
  response guards. Approved pill/date layout and 48px actions retained.
- Analyze, 107 Flutter tests, 13 Python tests, Android debug/iOS simulator builds,
  credentials and diff checks PASS. Production/schema/migrations unchanged.
- Prepared opt-in real Flutter test using hidden local password input and one-shot
  loopback handoff; credentials never embedded in defines/artifacts or logged.
  Authenticated Flutter runtime NOT RUN without owner credentials. No fixtures
  created this turn; prior JWT cleanup PASS is owner-reported. No COMPLETE claim.
- Local feature commit only; no push, PR or merge. Existing CLI .temp excluded.


## 2026-09-13 — Day 7 final runtime closeout / COMPLETE

- Checked actual codex/day-7-school-neis checkout, feature code, acceptance markers
  and current Wiki before editing. Product Owner supplied final real Flutter smoke
  PASS; results recorded as owner-run evidence, not rerun by Codex in this docs task.
- Day 7 School + NEIS Meals COMPLETE: production school migration and real JWT/RLS
  storage/ownership checks accepted; server-only NEIS secret, deployed proxy search/
  meal/empty and Flutter guest search/selection/Home empty runtime PASS.
- Home UI refinement COMPLETE. D-Day production migration, JWT/REST acceptance and
  actual Flutter persistence runtime PASS: save, container restore, edit, clear,
  account switch isolation and profile/school field preservation.
- Fixture cleanup PASS; Auth users retained. Restore evidence is ProviderContainer
  reconstruction, not an assertion of OS process restart or OAuth runtime testing.

```text
DDAY_RUNTIME PASS login_preflight
DDAY_RUNTIME PASS home_save
DDAY_RUNTIME PASS container_restore
DDAY_RUNTIME PASS home_edit
DDAY_RUNTIME PASS account_switch
DDAY_RUNTIME PASS home_clear
DDAY_RUNTIME PASS profile_school_preserved
DDAY_RUNTIME PASS fixture_cleanup
DDAY_RUNTIME PASS auth_users_retained
Flutter persistence smoke: PASS
```

- Day 7 = COMPLETE; next stage = Day 8 Study. Planned: general timer, today's total /
  study history / recent seven days, platform-capability-aware focus/DND integration,
  mock-exam mode, then automatic-grading/score/grade feature design. No Day 8 code yet.
- Preserved long-term backlog: Admissions Engine / 수시 prediction, university
  official calculation rules, admissions data collection/normalization, official
  service-page maintenance, Privacy/Terms/Support/Account deletion and potential
  prediction web service. Routine detail was not added to decisions.md.
- Reconciled stale pending status in current-status and related Wiki references.
  Documents only; no Flutter/DB/production/migration/Auth change. Markdown link,
  unchanged SQL-block and diff checks PASS; tests/builds not rerun. No push/PR/merge.


## 2026-09-14 — Day 8 Study architecture / DB contract proposal

- Inspected local Day 7-complete checkout, Wiki, Study/Home/Auth code and all applied
  migrations. Study remains disabled idle shell; no existing Study storage contract.
- Proposed durable local running state plus immutable terminal cloud intervals,
  clock/lifecycle/recovery, guest/account isolation, idempotent retries, Home and KST
  seven-day totals. Documented concrete UI states for Claude review.
- Included mock countdown/scoring extension boundaries and official Android/iOS
  capability research. Device-local focus preference; no iOS global toggle promise.
- Added SQL proposal, read-only preflight/catalog and destructive rollback reference,
  with owner JWT/REST acceptance plan. No applied migration edits or production calls.
- Day 7 remains COMPLETE; Day 8 design / DB contract pending Product Owner approval.
  No Flutter/native/DB deployment, Study implementation, push, PR or merge. Existing
  untracked supabase/.temp/ remains excluded. Static checks recorded in proposal.
- Static validation PASS: SQL and PL/pgSQL parser, proposal scope, unchanged applied
  migration bytes, Wiki links, added credential-pattern scan and git diff --check.
  Parser uses PG 18.4 grammar; production PG 17.6 execution compatibility remains
  an owner deployment gate. Flutter tests/builds and live checks were not rerun.


## 2026-09-14 — Day 8 approved storage migration package

- Owner approved local running/paused state, completed cloud records, KST split/union
  totals, limits and platform boundaries. Removed cloud cancellation/status column.
- Added 20260914000100_study_sessions.sql: 11 columns, generated duration from validated
  active intervals,6 CHECKs,owner policies and narrow grants,one query index.
- Prepared read-only preflight/catalog,copy-ready SQL package,rollback and actual A/B
  JWT acceptance plan. Summary SELECT bounded to KST window and2,000 rows with explicit
  overflow; no aggregate RPC or lifetime-history download.
- Existing applied migrations and Flutter/Day7 contracts unchanged. No production
  request/SQL,fixture/Auth changes,push,PR or merge. Day7 COMPLETE; Day8 production
  application and actual JWT acceptance remain pending before implementation.
- Offline checker and2 tests (11 forbidden-contract mutations) PASS; SQL/PLpgSQL,
  immutable migration hashes,package/source equality,links,credential-pattern and
  diff checks PASS. ParserPG18.4; actualPG17/JWT execution not performed. Flutter
  tests/builds not rerun because implementation is unchanged.


## 2026-09-14 — Study production accepted / JWT verifier prepared

- Owner confirms migration/postflight PASS,study/profile rows0,empty profile digest,
  interval example true,expected grants and unchanged existing RLS/constraints.
- Added dedicated getpass-based Study JWT verifier and preflight-only mode; existing
  A/B Study rows STOP. Narrow random-ID cleanup includes uncertain INSERTs,profile
  snapshots remain read-only,Auth users retained. Explicit A/B count scope; global
  zero remains Owner-reported until independent global post-run count.
- Python syntax,13 offline tests,credential-pattern scan,unchanged migration/Flutter
  scope and diff checks PASS. Actual JWT acceptance NOT RUN. No fixtures or production
  request this task; no Flutter/DND/mock UI,push,PR or merge. Day8 remains incomplete.


## 2026-09-14 — Study generated rejection verifier fix

- Owner observed normal400/428C9 on direct generated duration INSERT after initial
  runtime stages passed; cleanup/baseline/profile preservation/Auth retention PASS.
- Restricted duration-only expected pairs to400/428C9 or403/42501. Ordinary user_id /
  created_at remain403/42501 only; no blanket400 pass or cleanup changes.
- 17 offline tests,Python syntax,credential scan,diff and unchanged schema checks PASS.
  Full live acceptance awaits rerun. No production/Flutter/migration/push/PR/merge.


## 2026-09-14 — Day 8-A Study Core implementation

- Start: codex/day-7-school-neis at b7086cf (historical baseline only). Owner confirms
  full Study production JWT acceptance PASS; no new schema/production deployment.
- Added local monotonic stopwatch,atomic per-owner draft/history/outbox,immutable
  cloud repository,pending retry,KST interval-union seven-day/current overlay and Home.
  Timer-first UI,48px controls,tabular figures and narrow/large-text layout. Claude
  source review preserved verbatim; Owner overrides explicitly appended.
- Analyze,134 Flutter tests,Android debug/iOS simulator builds,18 Study Python tests,
  syntax,credential scan,diff checks PASS. iOS guest native start/pause/resume/end,
  running-state reconstruction,local history/Home and original snapshot restoration PASS.
- A/B Flutter runtime is awaiting hidden-password Owner runner; not marked PASS.
  Physical-device lifecycle/process-kill acceptance remains outstanding. No DND,
  Focus,mock UI,notification/scoring implementation. Day8 overall not COMPLETE.
- Existing migrations/profile/school/D-Day preserved. No push,PR or merge. Existing
  untracked Claude outputs source and Supabase CLI temp metadata remain excluded.


## 2026-09-14 — Day 8-A runtime closeout: COMPLETE

- Owner reports all14 STUDY_FLUTTER stages and final Flutter persistence smoke PASS;
  checked against the repository runner/integration test. Guest and authenticated
  flows, cloud save/restore, Home aggregate, account isolation and pending sync/retry
  PASS. Profile/school/D-Day preservation and fixture cleanup PASS; Auth users retained.
- Production Study migration applied, Postflight and full real JWT acceptance PASS.
  **Day 8-A Study Core = COMPLETE. Day 8 overall is not COMPLETE.** Earlier pending
  entries are historical. Physical lifecycle/OS restart checks remain follow-up.
- Next: Day 8-B Focus / DND using official platform capabilities. Android first-use
  항상 사용 / 이번만 / 사용 안 함; preference device-local. Permission denial or failure
  never blocks Study start; iOS does not claim automatic system Focus toggling.
- Docs-only closeout; diff/scope checks PASS. Prior implementation tests/builds retained,
  not rerun. No Flutter/DB/production changes, Push, PR or Merge.


## 2026-09-14 — Day 8-B Focus / DND implementation

- Start: codex/day-7-school-neis at3c211fe (historical baseline). Reviewed local
  timer/native storage and official Android/Apple API behavior; target/compile35.
- Added capability-based Focus service/controller and compact first-start/settings
  UI. Android API29+ owns explicit Zen rule; previous Android/iOS manual guide.
  Device preference ask/always/disabled; once ephemeral; backup exclusions. Timer
  commits before permission handoff, all Focus failure paths allow Study start.
- Latest policy: pause/resume keep Focus; end/recovery/account switch reconcile only
  the app's activation. No global DND overwrite, notification reading or cloud fields.
- Analyze,156 Flutter tests,2 Android JVM lease tests,Android debug/iOS simulator
  builds PASS. iOS native guide/timer/preference/cleanup smoke PASS; diff/security/scope
  checks PASS. Existing Day 8-A134 tests preserved; DB/migrations unchanged.
- Physical Android DND/user-state/permission/kill/restart and iPhone guide unverified;
  no connected Android device or AVD. Owned rule can outlive app kill until re-entry;
  deadline is not a scheduled OS expiry. Day 8-B NOT COMPLETE; Day8 overall NOT COMPLETE.
- No DND bypass or third-party runtime/DND package (JUnit is test-only), mock UI, notifications, scoring, Push, PR or Merge.


## 2026-09-14 — Day 8-C Mock Exam design

- Reviewed current Study model/controller/repository, native Focus draft recognition
  and deployed migration contract; no new production verification or DB changes.
- Designed compact entry/setup, presets/custom, separate mock states, monotonic active
  countdown and explicit timeUp confirmation; corrected earlier auto-completion wording.
- Defined local v1 migration preservation, guest/auth isolation/outbox, KST aggregate,
  Focus cleanup, optional best-effort notification and physical/runtime test gates.
- Day 8-C DESIGN COMPLETE only; implementation pending. Day8-B physical acceptance
  remains pending; Day8 overall NOT COMPLETE. No scoring/answer schema or UI.
- Documentation links/scope and git diff --check PASS; no code tests/builds rerun
  for this documentation-only task. No Push, PR, Merge or production changes.


## 2026-09-14 — Day 8-C Mock Exam implementation

- Implemented compact mode switch/setup/presets/custom countdown, separate mock state,
  durable timeUp awaiting confirmation, early submit and shared local/outbox/aggregate.
- Upgraded local envelope v1->v2 preserving prior work; account-switch mock freezes
  without auto-upload. Existing Focus reuse and optional native local notifications;
  no schema/migration, answers/scoring/grades or new runtime dependency.
- Analyze and177 Flutter tests PASS; Python runner2 tests/syntax PASS; final Android
  debug/iOS simulator builds and diff/credential/scope checks PASS. Real iOS Guest
  setup/pause/resume/running restore/one-minute timeUp/frozen restore/confirm/local
  result/Home/fixture cleanup PASS. Auth Mock smoke awaits Owner getpass execution.
- Physical Android/iPhone background/lock/Focus/notification/kill/reboot pending;
  Day8-C implemented / runtime validation pending, NOT COMPLETE. Day8 overall NOT
  COMPLETE;8-D implementation not started. No Push, PR or Merge.


## 2026-09-14 — Day 8-C Flutter runtime acceptance recorded

- Owner reports full Mock Flutter persistence smoke PASS: Guest/Auth runtime,
  cloud save/restore, Home aggregate, account isolation and pending sync/retry.
- Profile/school/D-Day preservation, fixture cleanup and Auth users retained PASS.
  Full safe stage output preserved in day-8-mock-exam.md; prior pending entry above
  describes the implementation checkpoint, not the current runtime state.
- Day8-C implementation complete; final COMPLETE remains on hold for physical
  background/lock/Focus/local notification/kill/reboot. Day8 overall NOT COMPLETE.
  Day8-D Scoring requires separate Owner approval.
- Documentation only; diff/scope checks PASS. No tests/builds rerun, code/DB/production
  changes, Push, PR or Merge.


## 2026-09-14 — Day 8-D Scoring architecture/storage proposal

- Cross-checked actual exams.content_item_id, occurrence same-content FK, resources,
  Study immutable storage and private quarantine. Reviewed official scoring/subject
  references; no scraping, key ingestion, production query or data import.
- Proposed timer-only independence; complete MCQ keys first, per-item points,
  version-pinned Dart preview/server recomputation and owner-private immutable attempts.
  Raw-score estimates distinguished from official absolute-rule grades.
- Added five-table migration proposal with publication/aggregate guards, FK/grants,
  indexes, deletion/rollback and real JWT/engine/UI acceptance plan. No executable
  migration, scoring Flutter implementation or applied-schema change.
- Owner review needed for launch question types, grade labels and Study-delete cascade;
  8-D1 data/storage ->8-D2 entry/raw score ->8-D3 grade/results recommended.
- Doc links/scope/diff checks PASS. No SQL syntax/runtime or scoring test PASS claimed;
  these await executable8-D1 package. Day8-D NOT COMPLETE;8-B/8-C physical gates pending.
  No Push, PR or Merge.


## 2026-09-14 — Day 8-D1 Scoring storage package

- Recorded Owner-approved MCQ-first and grade labels; replaced proposed Study cascade
  with owner-safe SET NULL(study_session_id). Attempts/answers survive Study deletion.
- Added new scoring migration: five tables, independent cutoff versions, 12 functions,
  trusted scoring RPC, immutable publication/results, derived public availability and RLS.
- Prepared full Preflight/Postflight/empty-only rollback SQL and JWT/RPC acceptance plan.
  Updated scoring contract, architecture, database, current status and index.
- Static SQL/scope/old-migration hashes/package parity/credential checks PASS. In-memory
  PostgreSQL17.5 synthetic tests PASS, including grade vectors, role isolation, Study
  unlink/retry, field preservation and rollback. This is not real JWT/REST evidence.
- No production request/application/fixture, Flutter scoring, scraping or real key import.
  Day8-D1 migration package prepared / Owner approval pending; Day8-D NOT COMPLETE.
  Day8-B/8-C physical gates pending. No Push/PR/Merge.


## 2026-09-14 — Day 8-D1 current-version submission guard

- Owner confirmed scoring migration remains unapplied. Updated that migration's new
  submission path and INSERT guard to require current published key/cutoff; scope
  matching unchanged. Existing same-ID/same-request retries retain historical results.
- Added key/cutoff v1 -> v2 regressions proving stale new submissions reject, current
  versions succeed and prior snapshots/scores/grades remain unchanged. Original19 +2
  local groups and37 vectors PASS; static grammar/credential/package/diff checks PASS.
- Native PostgreSQL17.6 independent READ COMMITTED sessions:7 concurrency groups PASS,
  covering actual lock waits, current switches in both orders, idempotency, competing
  current uniqueness and publication/edit races. Private cluster and fixtures removed.
- Migration/package/proposal/acceptance and related Wiki synchronized. No production
  SQL, Flutter implementation, real key input, Push/PR/Merge. Owner final review pending.

## 2026-09-14 — Day 8-D1 JWT verifier preparation

- Recorded Owner-reported scoring migration/Postflight PASS; five empty scoring tables,
  catalog/engine checks and prior public baseline preservation confirmed by Owner.
- Added actual A/B REST/RPC verifier with hidden inputs, external pinned driver,
  project/admin identity checks and optional read-only preflight. Runtime remains pending.
- Implemented the explicitly approved run-UUID-only cleanup: three named USER triggers
  in one transaction, locks, count/digest/scope checks, FK cascade retained, trigger
  restoration and baseline comparison before commit. No ordinary deletion contract change.
- 45 Python offline tests PASS (16 new scoring tests plus29 existing JWT tests),
  including native PostgreSQL full flow, cleanup rollback and safety failures. Syntax,
  credential scan, unchanged migration hashes, SQL package parity and diff checks PASS;
  these are not real JWT evidence. No production connection/fixture/schema operation,
  migration or Flutter change, Push/PR/Merge.

## 2026-09-14 — Day 8-D1 COMPLETE

Owner reports actual A/B JWT/RPC acceptance PASS: server-side scoring, own result
and snapshots, direct score/grade forgery denial, owner isolation, idempotent retry,
current version switch and stale key/cutoff rejection, invalid inputs, Study deletion
retaining attempts/answers with a NULL link, and owner attempt deletion/cascade.
Fixture scope/cleanup, cleanup trigger restoration, scoring baseline restoration,
existing data preservation and Auth user retention all PASS.

**Day 8-D1 = COMPLETE. Next: Day 8-D2 Flutter Answer Entry + Raw Score.**
Day 8 overall is not COMPLETE; Day 8-B/8-C physical-device gates remain pending.
Flutter scoring/Dart parity and real source ingestion are not verified by this result.
This is Owner-run production evidence; this documentation closeout made no DB requests.

- Updated current status, scoring contract/architecture/database, execution package,
  acceptance evidence and index. Documentation-only closeout; no test/runtime rerun,
  code/DB changes, Push/PR/Merge. Day 8-D2 implementation has not started.

## 2026-09-14 — Day 8-D2 Answer Entry + Raw Score implementation

- Added typed availability/answer-only questions, v3 atomic answer drafts and scoring
  outbox, Guest mcq5-v1 and Auth fixed-payload RPC/read-back. Owner epochs, pause/timeUp
  locks, pending/stale recovery and separate result review preserve existing contracts.
- Added compact five-choice/group/grid answer UI and raw score/review. Timer-only remains
  with empty production data; correct answers are withheld until submission.
- Full228 Flutter tests and37 shared vectors PASS. Android debug/iOS simulator builds
  PASS. Native iOS synthetic Guest answer/pause/restore/submit/result and local file
  cleanup PASS. Real A/B Flutter scoring remains pending; D1 acceptance is separate.
- Actual public availability-empty Flutter read PASS; analyze/diff checks PASS.
- No DB/schema/migration change or production fixtures. Day8-D2 implemented/runtime
  validation pending; Day8 overall not COMPLETE. D3 requires separate approval.

## 2026-09-14 — Day 8-D2 A/B Flutter smoke runner prepared

- Added opt-in native Flutter SDK login/AnswerEntry/RPC/result-restore smoke with
  hidden inputs and one-shot loopback delivery, separate from D1 acceptance.
- Tests real scoring/read-back, pause/draft restore, account switch, historical
  same-ID retry after current switch, and stale submission answer preservation.
- Reuses D1 UUID-scoped transactional fixture cleanup; checks every registered
  Study owner, restores the three approved USER triggers and verifies baseline.
- 9 runner offline tests plus45 existing JWT tests, full228 Flutter tests,
  analyze and iOS simulator integration-target build PASS. Syntax/credential/diff
  checks PASS. No production calls, schema changes or Flutter feature changes.
- Owner actual A/B execution remains pending. No Push/PR/Merge; Day8-D2 is not COMPLETE.

## 2026-09-14 — Day 8-D2 COMPLETE

- Owner reports actual A/B Flutter scoring smoke PASS: login/preparation, answer
  entry, pause/resume, draft restore, server RPC/raw result, server-confirmed result
  restore, account isolation, retry/idempotency and stale-version handling.
- Existing native synthetic Guest runtime PASS retained. Pause/timeUp mutation policy
  PASS combines runtime pause verification with existing automated timeUp lock tests.
- Local fixture cleanup, run UUID scope/cleanup, cleanup trigger restoration, scoring
  baseline restoration, existing data preservation and Auth user retention all PASS.
- **Day 8-D2 Answer Entry + Raw Score = COMPLETE. Next: Day 8-D3 Grade + Result UX.**
  Day8 overall NOT COMPLETE; Day8-B/8-C physical-device gates remain pending.
- Documentation-only closeout based on Owner evidence; no runtime/test rerun, Flutter
  or DB change, Push/PR/Merge. Documentation diff checked.


## 2026-09-14 — Day 8-D3 Grade + Result UX implementation

- Added source-validated confirmed/estimated/unavailable labels, primary raw score,
  separate incorrect/blank summary and jumps, accessible answer review, source dialog
  with safe external links and Study/Home navigation. No score/grade hardcoding.
- Preserve pinned key/cutoff provenance in native results; optional subject/date fields
  support future history. Legacy source-less caches retained without invented grade
  basis. Auth remains server-canonical; no current-version automatic regrade.
- 242 Flutter tests, analyze, Android debug/iOS simulator builds PASS. Native synthetic
  Guest three-grade-state/source/review/historical-restore and original-file cleanup PASS.
- Updated scoring/Study/architecture/index/status/D3 Wiki; corrected superseded paused
  marking and unimplemented-engine wording. Entitlement/Free/Basic/Pro remains planning.
- D3 implemented, NOT COMPLETE: actual A/B production runtime remains Owner-gated by
  this request's production-data-input prohibition. No production fixture, DB/schema/
  RPC/migration change, Push/PR/Merge. B/C physical acceptance remains pending.


## 2026-09-14 — Day 8-D3 A/B Flutter smoke runner prepared

- Added dedicated hidden-input, allowlisted-output D3 runner/native integration test
  for three grade modes, summary/review/provenance, restore/history, v1/v2 reproducibility,
  account isolation, exact retry, legacy fallback and actual Study/Home navigation.
- Reuses D1 transactional cleanup unchanged; every extra definition UUID is preflighted,
  each native Study/attempt UUID is registered before dispatch, maximum three each.
  Three approved cleanup triggers, owner/digest/baseline/Auth-retention guards retained.
- 11 new runner safety tests /65 combined Python offline tests PASS; actual-router
  offline widget test, full243 Flutter tests, analyze and iOS simulator integration-target build PASS.
- No feature code, schema/migration/RPC or production request/fixture operation.
  Owner execution remains pending; D3/Day8 NOT COMPLETE. No Push/PR/Merge.

## 2026-09-14 — Study/Home UI polish

- Added explicit meal expansion with complete lunch/dinner menus and responsive
  long school header; newest-first study rows; icon/style-distinct pause/resume;
  outlined selected modes; Korean default, English45 without listening and history30;
  ordered presets and consistent 시험 시간 copy.
- Owner-reported iPhone profile/start, background/lock, pause, mock timeUp,
  notification and kill/relaunch restoration PASS. Focus guide, Android physical,
  reboot and remaining acceptance stay pending; B/C/Day8 not marked COMPLETE.
- Analyze, all257 Flutter tests,14 render cases, Android debug/iOS simulator builds
  and diff check PASS. Real iPhone12 Pro Max profile UI at1×/2× PASS;22 final
  screenshots reviewed. Test-only native viewport/touch mismatch corrected.
  Normal profile app reinstalled without uninstalling and launched after UI tests.
  Details: study-home-ui-polish.md. D3 runtime runner
  work remains separate; DB/schema/migration/RPC untouched; no Push/PR/Merge.

## 2026-09-15 — D3 runner safe diagnostics; Owner execution pending

- Verified local HEAD88c4a60 / codex/day-7-school-neis and preserved existing D3
  untracked runner/integration/tests and four Wiki edits. No new commit.
- Owner's two-line runner FAIL lacks recoverable stage/exception evidence; exact
  prior root cause remains unknown. Reproduced generic-error hiding offline and
  added allowlisted stage/type/status/code/exit diagnostics, prefixed native markers,
  explicit missing stages, bridge and finalizer failure reporting.
- Today's missing temporary venv and shutdown simulator restored/prepared; these
  current observations do not establish yesterday's failure cause.
- Python syntax/credential/diff checks PASS; D3 offline20 and existing D1/D2 scoring25
  PASS on local PostgreSQL17. Integration analyze and15 relevant Flutter tests PASS.
- D1 UUID-scoped transactional cleanup unchanged; no production request or actual
  credential execution. STOP for Owner getpass run. D3 NOT COMPLETE; iPhone physical
  subset PASS and UI polish preserved. No schema/RPC, Push/PR/Merge or feature edits.

## 2026-09-15 — Optional external pooler host

- Added one shared host loader reused by D1 verifier and D2/D3 runners. External
  SUPABASE_SESSION_POOLER_HOST skips host prompt; absence retains prior prompt;
  invalid values fail closed. Existing host validation and project pin preserved.
- A/B/DB getpass unchanged. External JSON not edited; no host duplication in config,
  password storage or Keychain implementation. Future Keychain scope recorded as TODO.
- Offline49 tests, Python syntax, credential scan and diff checks PASS. No production
  execution/DB/schema/RPC, feature or cleanup changes; D3 acceptance still pending.

## 2026-09-15 — Day 8-D3 COMPLETE / verifier wrapper

- Owner reports all13 A/B application stages, local cleanup, six fixture/trigger/
  baseline/data/Auth retention stages and final Flutter grade result smoke PASS.
  D3 COMPLETE; D1/D2 COMPLETE retained; Day8 overall not declared COMPLETE.
- Flutter exit0; extra app_stop exit3 reproduced for an absent simulator process,
  consistent with already-exited test app. Preserve acceptance; raw original stderr
  unavailable, so do not generalize every termination3 into success.
- Later system-Python missing psycopg is an environment error, not D3 regression.
  Added executable shell wrapper: reuse external venv, explicit --setup to stable
  user directory with pinned dependency. No global pip/vendor or credential logs.
  Existing external pooler-host loader and all getpass prompts retained.
- Six new offline wrapper tests, shell/Python syntax, credential and diff checks PASS.
  Prior49 Python and15 Flutter checks retained; no accepted production runtime rerun.
- Current-status/D3/scoring/Study/architecture/index updated. iPhone physical subset
  and UI polish PASS preserved; Focus details/reboot/Android physical still pending.
  No production DB/schema/RPC or app feature changes; no Push/PR/Merge.


## 2026-09-15 — Day 9-A Search / Explore implementation

- Started from local 3519073 on codex/day-7-school-neis with no tracked changes;
  preserved existing untracked directories. Day 8 accepted results remain intact.
- Added typed search/filter/result/facet contracts, public Supabase repository,
  Riverpod controller, metadata/subject/resource queries, parent aggregation and
  bounded pagination. Home passes q to Materials; native detail identity retained.
- Read-only public counts each 0 for content/exam/subject/occurrence/resource tables.
  Verified PGRST118 inverse relation ordering and 42501 empty-embed projection
  constraints, then implemented explicit exam-first/public-field reads. Verified
  PGRST103 counted offset edge and fixed cross-stream paging with separate count.
  Actual SDK read-only search/facets/later-page smoke PASS; no production writes.
- Analyze PASS; full 306 tests PASS, one network opt-in skipped in default regression
  and separately PASS. 29 render/handoff tests PASS, 52 desktop Flutter PNGs generated,
  representative 360×640/428×926 at 1×/2× reviewed across required states. Filter
  contrast/density refined; long titles/subjects wrap. Android debug build PASS.
- iOS simulator build blocked before compilation: xcrun/xcodebuild exit 69 requires
  Owner acceptance of the Xcode license. Profile/device execution and native
  keyboard/screenshots cannot be verified yet. Owner notified; no license accepted
  by the agent. Prior Day 8 iPhone PASS is not relabelled as new-UI validation.
- Diff and credential checks PASS. Day 9-A implemented but NOT COMPLETE pending
  iOS closeout. Day 9-B can plan against stable identities/contracts; no ingestion
  authorized or performed. Wiki status/search/architecture/database/index updated.
  No DB/schema/migration/RPC, push/PR/merge or Study/scoring feature changes.


## 2026-09-15 — Day 9-A iOS validation / COMPLETE

- Owner resolved Xcode license gate. New Xcode27 rejects iOS12 and the default
  simulator architecture combination. Preserved repository targets/Podfile; used
  an external iOS15/arm64/ONLY_ACTIVE_ARCH validation xcconfig. Simulator and
  signed profile builds PASS under those conditions; plain/default build remains
  a separately documented release-toolchain issue requiring Owner policy review.
- iPhone17 Pro simulator iOS26.5,402×874 logical portrait:14 native screen scenarios
  (seven at1×/2×) and Home query handoff PASS.26 OS screenshots captured; representative
  hierarchy, spacing, long text, zero/one/many, loading/error/filter states reviewed.
- Added compositor wait/actual-width filenames and real keyboard inset assertion.
  Assertion exposed hardware-keyboard simulation; after switching to software
  keyboard,1×/2× inset and Korean OS screenshot checks PASS. Restored original
  keyboard setting. No focus-only screenshot counted as keyboard acceptance.
- Analyze and29 targeted widget tests PASS; prior full306 regression, public SDK
  smoke and Android debug PASS retained. Main simulator app restored without
  clearing its container; actual public Materials empty state verified in native UI.
  Profile build is not a physical profile launch; no
  physical phone was connected. Prior Day8 iPhone acceptance remains unchanged.
- Day9-A COMPLETE for Search/Explore scope; Wiki status/index/architecture updated.
  Next:9-B real-content ingestion under its own request;9-C/9-D remain open.
  No product feature, DB/schema/RPC/dependency changes or push/PR/merge.

## 2026-09-15 — Day 9-B legendstudy.com ingestion (survey, pipeline, dry-run)

- Surveyed the live site: sitemap lists 1,673 numeric posts; 227 modern posts
  (id 1481–1709) read in full, plus stratified legacy probes down to id 50.
  robots.txt allows post paths and the sitemap; `Crawl-delay` targets bingbot only.
- Found two attachment generations with a sharp boundary near id 1481/1475.
  Modern kakaocdn locators require a site-wide rolling signature expiring
  2026-10-01 00:00 KST; the unsigned path and an expired signature both fail to
  load. Legacy cfile locators are unsigned and stable. Signed query is never
  stored; `kage@{s1}/{s2}` is the stable resource identity.
- Confirmed the site writes the calendar year as `N학년도` on 교육청 학평 posts
  (post 1705 body vs its own title), so `academic_year` is trusted only for
  수능/모의평가. Organisation evidence is self-contradictory (body 경기도교육청 vs
  tag 인천광역시교육청) and is not populated.
- Implemented `tool/ingestion/` (models, taxonomy, parser, normalizer, crawler,
  pipeline, writer) and `tool/ingest_legendstudy.py`. Dry-run by default;
  `--apply` refuses and names the LegendStudy project ref first. Stdlib only.
- Dry-run over 38 real exam posts / 1,205 real attachments: 0 parse errors,
  0 blocking quarantine, 35/38 publish candidates, zero schema violations,
  byte-identical re-run. The only three failures are source-site typos.
  Title coverage over all 227 modern posts: 81/81 exam posts fully identified.
- Added a subject word-boundary rule after the source typo `생화활과윤리` was
  being read as the historical subject `윤리`.
- 65 offline tests PASS; py_compile, credential scan and `git diff --check` PASS.
  Pre-existing `psycopg`-dependent tool tests still fail for that reason alone.
- Network smoke implemented but not executed: this environment's egress policy
  blocks legendstudy.com from both shells. Must run once with egress before apply.
- No production write, migration, schema change, Supabase call, push, PR or merge.
  `Production pilot 적용 준비: NO`, pending one Owner decision on modern
  attachment access. Recommended pilot: 2025–2026 exam posts, 23 posts /
  23 exams / 363 exam_subjects / 716 resources, all publishable, zero quarantine.

## 2026-09-15 — Day 9-B2 subjects taxonomy v1 + Pilot C apply package

- Owner decisions recorded: modern attachment option (a) with the original post
  as the read path, Pilot C approved, subjects seeded first, legacy deferred.
- Designed canonical taxonomy v1: 36 raw tokens → 23 subjects. Decision basis
  documented from existing contract, not preference — the schema separates
  taxonomy from occurrence, Day 9-A's 과목 filter is flat with no parent
  expansion, and the measured grade distribution shows which tokens are
  spellings rather than subjects. 국어/수학 선택과목 map to their 영역 with the
  raw label preserved; 사탐/과탐 details stay distinct.
- Deterministic subject ids via uuid5 over "<taxonomy_version>:<code>", so a
  re-seed produces identical rows. taxonomy_version 'v1'; curriculum_version and
  parent_id left NULL with reasons recorded; grouping by the public `category`.
- Pilot C mapping dry-run: 363/363 provisional, 0 unmapped, 0 ambiguous,
  160 exact + 203 documented alias, all 23 subjects used.
- Seed emitted to supabase/seed/subjects_taxonomy_v1.sql via a CLI flag and
  asserted byte-identical by the test suite. INSERT … ON CONFLICT DO NOTHING
  only: no UPDATE, no DELETE, so a released row can never be edited by it.
- Added --pilot c / --no-taxonomy / --emit-subjects-seed to the CLI, and apply
  guards assert_in_scope / assert_no_collisions / expected_rows with PILOT_C.
  assert_apply_allowed still refuses every argument combination.
- Found that ContentResource.openUri falls back to source_url for
  link_kind='unknown', so all 716 pilot resources would open a 403. Recorded as
  the publication precondition and the 9-C contract; content_items.source_url,
  link_kind and LaunchMode.externalApplication already exist, so no schema,
  projection or repository change is needed.
- Prepared the full apply package (preflight/smoke/live dry-run/seed/apply/
  postflight/publication/rollback) with measured expected row counts.
- 91 offline tests PASS (65 → 91). No production write, migration, schema
  change, Supabase call, push, PR or merge. Package steps 1-4 are
  Owner-executable; the ingestion writer still has no write path.

## 2026-09-15 — Day 9-B2 live dry-run progress and scope fix

- Diagnosed `--source network --pilot c`: it fetched all 1,673 sitemap posts and
  only then filtered normalized results, so a healthy fast run could remain silent
  for about 42 minutes; repeated 20-second timeouts could extend much further.
- Network Pilot C now selects the approved 23 ids before fetching and fails closed
  if an approved id is absent or a post cannot be fetched. Serial crawling, robots
  rules and the 1.5-second polite interval are unchanged.
- Added flushed sitemap/post fetch/done output and retry diagnostics containing
  only post id, attempt, HTTP status or safe error kind. The 72-request budget
  permits the sitemap and 23 posts their initial request plus two bounded retries.
- Owner-reported Mac network smoke retained as PASS: 1,673 ids, posts 1709–1705
  parsed 5/5, 6 requests, 0 retries, 0 failures.
- 103 ingestion tests, py_compile, credential scan and diff check PASS. No live
  dry-run, production write, seed, migration, Flutter change, push, PR or merge.

## 2026-09-15 — Day 9-B2 Pilot C Box listening classification

- Owner live dry-run confirmed 23 Box landing pages, exactly one stable share id
  per Pilot C post. Source labels identify English listening files; two posts also
  repeat the same share URL on an answer-PDF anchor, and provider-key dedup retains
  the first listening anchor observed by the parser.
- Classification now ignores only the Box UI suffix `(실시간/다운로드)` variants,
  yielding `listening_audio`, English occurrence linkage and `mp3` where present.
  Raw source labels remain unchanged. The existing schema already supports the type.
- Expiration advisory counting is explicitly kakaocdn-only. Box stays
  `landing_page` and receives no signed-URL advisory.
- Pilot expectation updated to 23 posts / 363 occurrences / 739 resources:
  360 question, 356 answer/explanation and 23 listening audio. Quarantine is 23
  kakaocdn expiration advisories, zero blocking; all 23 remain publish candidates.
- Offline Pilot C source/evidence updated with stable Box identities and no query,
  credential, signature or expiry values. No production write, seed, migration,
  Flutter/Search change, apply, push, PR or merge.
- 106 ingestion tests, py_compile, credential scan and `git diff --check` PASS.

## 2026-09-15 — Day 9-B3 Pilot C apply writer

- Recorded Owner-completed verification as fact: live network smoke PASS (5/5),
  live Pilot C dry-run PASS (23 posts / 363 provisional occurrences / 739
  resources / 0 blocking), Production Preflight 1–9 PASS on PostgreSQL 17.6,
  and the subjects taxonomy v1 seed applied (23 rows). Production baseline is
  now subjects = 23 with every other content table at 0.
- Implemented tool/ingestion/apply.py, the write path Day 9-B2 deliberately
  omitted. assert_apply_allowed now refuses a wrong project ref first, then a
  missing Owner approval, then a plan that did not come from --source network.
- Chose one transaction for all 23 posts over the earlier per-post suggestion,
  and documented why: a mid-run failure would otherwise commit a partial pilot,
  break the expected-delta postflight and complicate rollback. Inserted counts
  are compared to the expectation inside the transaction before COMMIT.
  Quarantine commits separately afterwards, per ingestion.md.
- INSERT-only writer: no UPDATE, no DELETE anywhere, asserted by test. Partial
  pilot state fails closed rather than being repaired by an upsert, so manual
  corrections, activated rows and verified mappings are safe by construction.
- Deterministic uuid5 ids for source_posts, content_items, exam_subjects,
  resources and quarantine (exams reuse the content item id). A second run is a
  no-op and advisory quarantine rows cannot accumulate.
- DB password via getpass only; pooler host from config/development.json,
  --db-host or a prompt. No credential in repo, wiki, artifact, stdout.
- Added --postflight for read-only verification.
- 134 offline tests PASS (106 → 134) using an in-memory database double that
  refuses any UPDATE/DELETE and rejects unrecognised queries. No production
  fixture written. py_compile, credential scan and git diff --check PASS.
- NOT APPLIED to production. Execution is a separate Owner decision.

## 2026-09-15 — Day 9-B3 Pilot C applied to production; postflight query fixed

- Owner applied Pilot C to the LegendStudy production project. Inserted:
  source_posts 23/23, content_items 23/23, exams 23/23, exam_subjects 363/363,
  resources 739/739. Canonical transaction COMMIT, quarantine COMMIT (23 rows).
  Every count matched the expectation, so the in-transaction check passed.
- Owner manual postflight PASS: subjects 23, source_posts 23, content_items 23,
  exams 23, exam_subjects 363, resources 739, quarantine 23; active rows 0/0/0;
  provisional 363, verified 0; question 360, answer_explanation 356,
  listening_audio 23; signed_url_rows 0, unknown 716, landing_page 23,
  unknown_without_file_url 716; duplicates 0, orphans 0; anon RLS shows 0 content
  rows and 23 subjects. Content is in production and entirely inactive.
- CLI postflight raised ProgrammingError "only '%s', '%b', '%t' are allowed as
  placeholders, got '%c'" right after COMMIT. Cause: the signed-URL check kept a
  literal '%credential=%' LIKE pattern inside a parameterised statement, and
  psycopg parses placeholders whenever parameters are supplied. Read-only query
  only; no write path involved and no re-apply.
- Fix: the patterns are now a parameter (source_url ilike any(%s)), and
  PsycopgSession passes None rather than an empty tuple for parameterless
  statements so no literal % is ever parsed. Apply writer and ingestion logic
  unchanged.
- Added a PlaceholderStrictSession test double that reproduces psycopg's rule
  offline; it first proves it catches the original statement, then runs the
  whole apply plus postflight through it. 141 offline tests PASS (134 -> 141).
  py_compile, credential scan and git diff --check PASS.
- Day 9-B3 Pilot C Production ingestion COMPLETE. PUBLICATION NOT DONE: all rows
  remain is_active=false pending the 9-C open-target rule and Owner approval.
- 2026-09-15: Day 9-C2 implemented. Connected content detail to existing
  auth-derived bookmark/recent repositories with keyed bookmark state, guest
  no-write behavior, account isolation, one-touch-per-entry recent lifecycle,
  and non-blocking failure UX. Focused C2 tests pass; no production or DB
  changes. Day 9-C remains incomplete.

## 2026-09-16 — Day 9-D1 Pilot C publication package

- Confirmed branch `codex/day-7-school-neis`, HEAD `6338f3e`, and preserved the
  four pre-existing untracked directories. Implemented the dedicated,
  fail-closed `tool/publish_pilot_c.py` package for the exact 23-post Pilot C
  chain. It performs read-only baseline/scope preflight and, only with separate
  Owner approval, one transaction of exact `is_active=false → true` updates in
  content → occurrence → resource order with affected-row verification.
- Added idempotent all-zero / already-published / partial-state semantics,
  guarded soft rollback SQL (no DELETE), anon public-projection acceptance SQL,
  and credential-safe host/password handling. No production connection or SQL
  mutation was executed; no migration, RLS, Flutter, push, PR or merge.
- Added offline publication contract tests covering project/approval gates,
  baseline and scope mismatches, exact counts, mutation shape, rollback,
  idempotency and transaction rollback. Python compile, tests and diff check
  PASS. See [D1 package](day-9-d1-publication-package.md).

## 2026-09-16 — iOS 15 deployment target closeout

- Confirmed branch `codex/day-7-school-neis`, HEAD `a44710a`, and preserved the
  four pre-existing untracked directories. Changed the official iOS minimum from
  12.0 to 15.0 in `ios/Podfile` and all Runner Debug/Profile/Release project
  configurations. Added a Podfile post-install override so every generated Pods
  target also uses 15.0; `pod install` regenerated `Podfile.lock` checksum and
  the Pods project.
- The first default Xcode27 simulator build passed deployment-target checks but
  exposed the separate Flutter engine arm64/x86_64 mismatch. Added repository
  native `ARCHS = arm64` to Runner configurations, replacing the need for the
  historical external iOS15/arm64 xcconfig. Default simulator build PASS.
- `flutter pub get`, `flutter analyze`, full Flutter tests (316 passed, 1
  read-only network skip), `pod install`, and `git diff --check` PASS. Connected
  iPhone `00008101-001C39E02E61001E` built, installed and launched Runner; device
  process inspection confirmed Runner. Flutter runner interruption after launch
  prevents a full interactive runtime PASS claim. No DB/publication/feature logic
  or Android changes.

## 2026-09-16 — iPhone native startup SIGABRT diagnosis

- Reproduced the current HEAD (`f83d248`) on iPhone
  `00008101-001C39E02E61001E` (iOS 26.6.1): Debug and Profile both abort
  before `main.dart` in `Dart_Initialize → DartVM::Create`.
- The startup stack matches Flutter issue #175469's iOS 26 physical-device
  failure, whose report identifies `Unable to flip between RX and RW memory
  protection on pages`. The older ptrace/debug-tooling message is not present
  in the new verbose logs and cannot explain the identical Profile failure.
- Clean simulator Debug build/run PASS; the LegendStudy Home screen was
  captured on the iOS simulator. Device Home/Pilot-material rendering remains
  unverified because the engine aborts before Flutter UI startup.
- No repository iOS/toolchain setting was changed. Required next step is
  upgrading to a Flutter SDK containing
  the iOS 26 physical-device fix, then rerunning device Profile before Debug.

## 2026-09-16 — Day 10-A Flutter 3.47.3 official toolchain migration

- Adopted the separately installed Flutter 3.47.3 / Dart 3.13.3 SDK as the
  repository baseline while preserving the original Flutter 3.32.0 SDK. Pub
  constraints were raised without direct package upgrades; the lockfile records
  the required transitive resolution changes. Analyzer is clean and the test
  baseline remains 316 passed with one opt-in read-only network skip.
- Completed the minimum Android toolchain migration: Gradle 8.14, AGP 8.11.1,
  Kotlin 2.2.20 and NDK 28.2.13676358. Normal dependency validation and
  `flutter build apk --debug` pass. Flutter's `android.builtInKotlin=false` and
  `android.newDsl=false` migration properties are retained.
- Accepted Flutter 3.47 iOS Swift Package Manager generated integration while
  retaining CocoaPods. Migrated the custom AppDelegate to
  `FlutterImplicitEngineDelegate`, added the Flutter UIScene manifest, and
  retained iOS 15 / arm64. Simulator build/run and Home render pass; the
  previously verified 3.47.3 iPhone Profile launch has no DartInit SIGABRT.
  Device Debug remains pending CoreDevice availability.
- Recorded Pilot C publication as Product-Owner-confirmed COMPLETE and added
  the Home v2, Subject Alias and MY inquiry/suggestion backlog. No production
  data, RLS, ingestion or publication mutation was performed by this task.

## 2026-09-16 — Essay Lab roadmap priority

- Recorded Essay Lab as the next major product priority, ahead of Academic
  Profile, grade analysis and Admission Simulator, with a target of October
  2026 Beta/initial service. The roadmap defines a Web-primary authoring
  experience, shared Mobile/Web/Supabase identity and data, typed-answer MVP,
  structured question-level evaluation packages, and an initial 5–10 university
  content inventory focused on the latest 2–3 years.
- Recorded the account-level initial three free evaluations, server-side credit
  reservation/settlement, abuse-rate limiting posture, cumulative My Essay
  Pattern and growth history, package-based monetization direction, and later
  coach/university analysis. No code, schema, AI evaluation, billing, RLS or
  Production change was made.

## 2026-09-16 — Day 10-B Home Polish v2

- Implemented KST today/tomorrow meal presentation with 17:00 dinner/tomorrow
  priority, date/17:00 boundary scheduling and resume re-evaluation. Existing
  NEIS and meal contracts remain compatible; no Production read/write was used.
- Bounded Home recent updates and recent views to six records, collapsed to two
  by default with independent six-item expansion. Preserved Materials/MY full
  list semantics, guest safety and account-isolation generation guards.
- Added Day 10-B policy/widget coverage and passed the full Flutter suite:
  335 passed, one opt-in read-only network test skipped. Analyze, Android debug
  build and iOS simulator build/run pass. iPhone Profile build passed but
  CoreDevice launch automation timed out before physical Home interaction.

## 2026-09-16 — Day 10-C Legacy Subject Alias minimum foundation

- Added an offline alias resolver that keeps raw labels unchanged and separates
  safe formatting/source aliases from review-required and historically distinct
  labels. No historical archive ingestion or Supabase migration was executed.
- Added canonical-only search alias lookup and bounded physics/life-science
  display aliases. Python 146-test ingestion suite, targeted Flutter search/UI
  tests and analyze pass. Legacy ingestion remains deferred for curriculum
  review and the next Essay Lab inventory.

## 2026-09-16 — Day 11 Account & Personal Foundation + Feedback Operations

- Audited Auth, settings, profile, school, bookmarks and recent views. Added
  email/password and OAuth entry UI, logout, foreground-only meaningful recent
  view tracking with a 10-second threshold, and owner-scoped recent deletion.
- Added feedback form/diagnostic contract and a non-applied Supabase draft for
  feedback, server-managed admin authorization and notification outbox. Admin
  inbox/email delivery and real OAuth/Production acceptance remain pending
  Owner configuration. No Production, secret, email or Muselry change.

## 2026-09-17 — Day 11-B1 Feedback production security review

- Audited the Day 11 feedback draft and created a separate reviewed migration
  candidate with server-derived owner identity, deny-by-default admin/outbox
  access, explicit grants, empty `search_path` for definer functions, bounded
  outbox retries and duplicate-job protection.
- Added offline SQL contract tests and Gemini handoff artifacts under
  `/tmp/legendstudy-feedback-security-review/`. Updated Flutter to omit
  client-supplied `user_id`. Production apply, admin assignment, secrets,
  email worker and Admin Inbox were not performed.

## 2026-09-17 — Day 11-B1 Feedback Production JWT/RLS closeout

- Product Owner applied the reviewed feedback migration and confirmed RLS,
  grants, function security and trigger presence in Production.
- Final real JWT/RLS acceptance run `4060f61751ae` passed anon insert, A/B
  owner derivation and own reads, cross-user denial, normal-user status
  immutability, admin/outbox denial and exactly-one pending outbox per row.
- The Owner removed five TEST feedback rows from failed/successful runs;
  remaining TEST feedback/outbox rows are 0/0. Feedback DB/RLS is now
  Production Verified and B1 is COMPLETE. Admin bootstrap, Inbox, worker,
  provider secrets, email and push remain undone; retention and reverse-status
  policies remain open.

## 2026-09-17 — Day 11-B3 Admin Inbox

- Implemented the server-authorized MY Admin Inbox list/detail flow with a
  bounded newest-first query, status filters, diagnostic metadata and
  forward-only status actions. Guest and normal-user routes are denied while
  Production RLS remains the data boundary.
- Admin bootstrap and Admin JWT acceptance were already Owner-confirmed;
  controlled Production Admin Inbox E2E remains pending. No Production API,
  feedback mutation, email worker, provider secret or admin change was made.

## 2026-09-17 — Day 11-B3 final follow-up

- Owner confirmed physical Production E2E on a new iPhone running iOS 26.4.2:
  feedback submit, Admin Inbox list/detail, diagnostics and
  `new → reviewing → resolved` all passed.
- Fixed successful password-login navigation by waiting for the matching auth
  identity before returning to the prior route, with `/my` fallback when no
  route can be popped. Authenticated MY school/grade copy now differs from
  guest guidance. No Production mutation or email work was performed.

## 2026-09-17 — Day 11-B4-A Feedback Email architecture

- Audited the Production-verified feedback outbox and documented a
  provider-neutral Supabase Edge Function design with Resend as the recommended
  adapter, scheduler-only invocation, protected server configuration,
  idempotency, bounded retry and logging rules.
- Determined that safe concurrent claims require a small future migration for
  processing/lease/retry state. No migration, function, secret, DNS, provider
  account, Production mutation or email was performed; B4-B implementation and
  B4-C E2E remain pending.

## 2026-09-17 — Day 11-B4-B Feedback Email Worker package

- Implemented the local migration candidate, atomic claim/finalize/reclaim
  contract, secret-gated Deno Edge Function, provider-neutral adapter, Resend
  mapping, retry/idempotency handling and offline test sources.
- No Production migration/deploy, Cron, secret, DNS, Resend API call or email
  was performed. Python static contract checks pass; `pytest` and `deno` are
  unavailable locally. B4-C controlled email E2E remains pending.

## 2026-09-17 — Auth recovery foundation

- Added the forgot-password entry on login, `/auth/recovery` and
  `/auth/new-password`, reusing NestedPage/ShellPage/AppTokens rather than a new
  design system.
- Introduced `AuthRecoveryService` over `resetPasswordForEmail` and `updateUser`
  so the screens are testable with an in-memory double and no network call is
  reachable from a widget test.
- `AuthStatus` now carries the `AuthChangeEvent` and exposes `isPasswordRecovery`;
  the router routes only that event to the new-password screen. The recovery
  token is never read, logged or placed in a route. `/auth/new-password` renders
  no form without a session, because `updateUser` requires one.
- Centralized Korean auth error mapping keyed on `AuthException.code` first and
  message substrings second, with a safe fallback. Raw SDK English, tokens, URLs
  and status codes never reach the user; the reported `Invalid login credentials`
  is now mapped.
- Recovery success copy is identical whether or not the address has an account,
  so the screen does not disclose registration.
- Client password rules kept minimal (length 8, fields match); the project's real
  policy is not readable here, so the server rejection is surfaced instead.
- Redirect URL is configurable via `SUPABASE_RECOVERY_REDIRECT` and defaults to
  empty, so the SDK falls back to the Site URL. No LegendStudy recovery URI was
  invented and the OAuth callback was not reused.
- 15 focused tests added in test/auth_recovery_test.dart. NOT RUN in this
  environment: no Flutter SDK is reachable from the session, so analyze and test
  are pending on the Owner's machine.
- No production Supabase change, no redirect registration, no recovery email.

## 2026-09-17 — Final closeout: Auth Recovery + Feedback Email Worker

- Recorded Auth Recovery as **COMPLETE / CODE VERIFIED** after Owner-confirmed
  official Flutter 3.47.3 validation: focused 19/19 PASS, full suite 368 PASS
  with one existing opt-in skip, and analyze clean. Production Recovery E2E
  remains pending redirect configuration, real email, deep/app link, password
  reset and iOS physical acceptance.
- Recorded B4-A complete and B4-B **IMPLEMENTED / REVIEWED / PRODUCTION
  DEPLOYED** based on Owner-confirmed migration/function/secrets/postflight and
  wrong-secret 403 acceptance. Deno 2.9.6 runtime tests are 5/5 and type-check
  passes.
- Feedback Email Delivery E2E remains pending: Cron is disabled, no successful
  worker invocation or received admin email is verified. The first prerequisite
  is a real receiving `LEGENDSTUDY_ADMIN_EMAIL` mailbox; an Auth account alone
  does not imply mailbox delivery. Existing backlog priority is P0 delivery E2E,
  P1 recovery E2E, P2 OAuth/privacy, P3 Day 13-A, P4 Day 13-B, P5 v1 gap audit,
  P6 app-wide UI polish. Essay Lab roadmap is unchanged.

## 2026-09-18 — Essay Lab / LS LAB roadmap update

- Superseded the former approximately 5–10 university and latest 2–3 year
  starting scope. A nationwide survey of all 2027학년도 수시 논술 실시
  대학, grounded in official admissions materials, is now the prerequisite
  for university selection and content inventory.
- First-wave selection now prioritizes broad Seoul coverage and adds
  representative non-Seoul formats such as 부산대 and 경북대 only after their
  actual 2027 formats are researched. The latest three years of official
  materials are inventoried where available; missing items are recorded, not
  guessed.
- Added separate `long_essay` and `short_response` tracks, Web-primary LS LAB
  direction, domain/name TBD status, and Manus Phase 0 survey → Phase 1
  inventory/selection → Phase 2 Web MVP foundation. Documentation only; no
  code, Production, DB, Web project or domain mutation.

## 2026-09-18 — Auth recovery production readiness

- Audited the recovery flow end to end against the real SDK contract
  (supabase_flutter 2.15.4 / gotrue 2.25.0, PKCE by default) rather than the
  wiki, and found that no deep link was registered on either platform, so the
  recovery email could never have opened the app.
- Registered `com.legendstudy.app://auth-recovery` in `Info.plist` and
  `AndroidManifest.xml`, declared it once as `recoveryDeepLink`, and recorded
  why a custom scheme beats a universal link while legendstudy.com is on
  Tistory (both `.well-known` files 404 and cannot be hosted there).
- Gave an unusable recovery link a Korean explanation instead of silence, and
  taught the error mapper to read `error_code` when it arrives as `statusCode`.
- Focused tests 19 → 27. No Production mutation: no Dashboard change, no
  redirect registration, no recovery email, no Auth user, no DB write.

## 2026-09-18 — Day 11-B4-C Feedback Email Production Delivery E2E

- Owner confirmed the operational Gmail mailbox received the Production email
  from `feedback@legendstudy.com`; sender, subject, Korean content, metadata
  and Feedback ID passed acceptance. Resend delivery is Production-verified.
- The exact Owner-confirmed fixture was processed once:
  `claimed=1, sent=1, failed=0`. DB postflight passed with `sent`,
  `attempt_count=1`, non-null `sent_at`, cleared claim fields and no error.
- Deleted only the exact fixture by ID after acceptance; cascade removed its
  notification. Target feedback/notification counts are 0, remaining TEST
  feedback/outbox counts are 0, and actionable outbox count is 0.
- Rotated only `FEEDBACK_WORKER_SECRET` because the old raw value was
  unavailable; stored the rotated value in Vault without recording it in Git
  or Wiki. `LEGENDSTUDY_ADMIN_EMAIL` now uses the Owner-controlled operational
  Gmail mailbox; `LEGENDSTUDY_EMAIL_FROM` remains `feedback@legendstudy.com`.
- Enabled exactly one active `pg_cron` + `pg_net` job,
  `legendstudy_feedback_notification_worker`, on `* * * * *` with the exact
  LegendStudy function endpoint and Vault-held invocation header. No
  service-role key is used, no duplicate job exists, and no second test email
  was sent.

## 2026-09-18 — Home content priority adjustment

- Reordered only the Home sections after 자료 검색: 최근 본 자료 now precedes
  최근 업데이트 to prioritize the user's personal re-entry history over the
  global content feed.
- Preserved both sections' existing loading/empty behavior and 2→6
  expand/collapse behavior. No provider, navigation, database or Production
  behavior changed.
- Audited further Home personalization: profile/schema, cloud persistence and
  Guest/Auth merge policy would be required, so no local-only preference was
  introduced; defer the implementation plan to Day 13-A.

## 2026-09-18 — LS LAB Production Web architecture decision

- Recorded the Owner-approved canonical Production direction: separate Next.js
  App Router + TypeScript Web architecture in the `LC3808/legendstudy-lab-web`
  repository candidate; the Manus React/Vite/Express/tRPC foundation remains
  mock/prototype and the Flutter repository remains Mobile-only.
- Recorded Phase 0/1 research outputs as research status, not Production
  ingestion approval: 42 universities, 53 recruitment rows, 42/42 source
  audits, 188 historical source records, 330 official Quick Link candidates,
  188 component records, and separate 42-row rights/use and evaluation-
  readiness registers.
- Defined public metadata/provenance/official Quick Links versus private
  source-derived, evaluation and user data boundaries; recorded taxonomy,
  server-side evaluation job lifecycle, server-authoritative credit direction,
  and official-versus-derived labeling.
- Phase 2 is Next.js Web Foundation Migration. No code, repository creation,
  Supabase schema/Auth, AI, payment, domain, deployment or Production change
  was made.

## 2026-09-18 — Historical Exam Expansion Phase 1-A inventory

- Audited the applied schema semantics and repository ingestion artifacts for
  2020–current without crawling or writing data. The committed candidate set
  covers 2024–2026: 38 exams, 609 occurrences and 1,205 resources.
- Owner SQL postflight verified 2020–current Production coverage: 23 exams,
  363 occurrences and 739 resources; 2025 has 15 exams, 2026 has 8, and
  2020–2024 have zero rows. Current-year future/unpublished rows are not
  classified as missing.
- Owner also found 23 open `resource_url_expiring` quarantine rows mapped to
  the historical scope; no 1:1 relation to exams is assumed.
- Added read-only coverage CSVs, missing matrix, inventory report and Codex
  handoff under `reports/historical-exam/`. Phase 1-A is now ready for
  deterministic-key reconciliation; publication remains gated.

## 2026-09-18 — P2-A social login foundation

- Audited the Google/Apple/Kakao buttons against the real SDK contract and
  found four code gaps behind the "provider not configured" verdict: no Android
  callback filter, an ignored `signInWithOAuth` false result that left the
  screen permanently disabled, no return policy after a successful callback,
  and no seam to test any of it.
- Registered `com.legendstudy.app://login-callback` on Android (iOS already
  matches by scheme), constant-ised the callback, added an OAuth service seam,
  and gave password and social sign-in one shared return policy.
- Stopped a cancelled social login (`access_denied`) from being read as a
  recovery link failure by preferring the specific `error_code`.
- New `test/auth_oauth_test.dart` (16). No Production mutation: no Supabase,
  Google, Apple or Kakao console change, no Auth user, no DB write.

## 2026-09-18 — P2-B account deletion and privacy foundation

- Inventoried every `auth.users` reference in the applied migrations rather
  than assuming cascade: seven tables, six cascading and feedback detaching,
  which means deleting the auth user is the whole deletion and no migration is
  required.
- Added a server-authoritative delete-account Edge Function candidate (caller
  from the token, body ignored, admin refused, idempotent, nothing logged) with
  Deno tests, and a fail-closed Flutter foundation: seam, two-step confirmation
  screen, MY entry, route, Korean failure copy and local study purge.
- Recorded the Apple and Google Play deletion requirements from their official
  pages, including the two gaps LegendStudy still has: the web deletion-request
  URL and Sign in with Apple token revocation.
- No Production mutation: nothing deployed, no Auth Admin call, no account
  deleted, no DB or RLS change.

## 2026-09-18 — end-of-day product decision closeout

- Auth: account deletion and social-login foundations were verified on the
  Owner's Mac (focused 63 PASS, full 412 PASS with one existing skip, analyze
  PASS, delete-account Deno 9/9). Foundations are READY; Production OAuth E2E
  and Production deletion E2E both remain PENDING, as does Apple Sign in with
  Apple token revocation.
- Historical: Phase 1-A1 (2024 reconciliation) was interrupted by quota
  exhaustion and is marked INTERRUPTED / RECHECK REQUIRED; its trailing figures
  are preliminary and were not promoted. Gemini's "publication architecture
  ready" verdict was recorded as an architecture judgement only.
- LS LAB: recorded the essay-centric product model (전형명 becomes provenance;
  University → Essay → Track → QuestionSet → Question), the four separate axes,
  Core-first depth with Owner-only Core selection, the multimodal
  `answer_format`/`input_mode` split with a staged rollout, and the Public
  Catalog figures with structural QA PASS / publication CONDITIONAL.
- The decisive new state: **Core University selection is HOLD until the Owner
  review next week**, together with the list of work that does not start before
  it. Documentation only — no code, no Production mutation.

## 2026-09-19 — Academic Analytics and Achievement roadmap recorded

- Product decision: Study and Mock Exam are not standalone features but the
  first data sources of Subject Study Tracking → Academic Record → Academic
  Analytics → Achievement Engine, with Academic Profile → Target
  University/Department → Admissions Engine alongside.
- The earlier badge/achievement idea was reinstated as an Achievement Engine
  based on learning behaviour and confirmed growth, with the two kinds modelled
  separately, prediction-style badges forbidden, and the Achievement and
  Admissions engines kept apart.
- Recorded the binding boundaries — study time is not an admission-probability
  predictor, correlation is not causation, a score gap is not an admission
  probability, and LS LAB essay results never share a score scale with
  모의고사/내신.
- New `wiki/roadmap-academic-analytics.md`, two durable entries in
  `decisions.md`, a PLANNED entry in `current-status.md`, an index link and a
  cross-reference from `product-scope.md`. v1.0 scope unchanged. Documentation
  only; no code, no schema, no Production mutation.

## 2026-09-19 — Monetization and in-app learning strategy recorded

- Product decision: Web and App take different roles, and features are now
  evaluated on user value, app advantage, retention and monetization together.
- Recorded the in-app PDF viewer direction with a recent-three-years 고3 pilot,
  the separation of metadata coverage from viewer coverage, the permanent
  source-page fallback, and the storage/cache measurements that must precede any
  expansion. Noted explicitly that a mirrored copy is still blocked by the
  deferred rights decision from Day 9, so the strategy does not override the
  2026-09-12 no-bulk-mirroring rule.
- Recorded that premium sells analysis, AI and continuity rather than basic
  access: FREE / BASIC / ADVANCED / MAX as concept, an approximately three-use
  free trial as direction, subscription + credits for AI-heavy features, MAX not
  equal to unlimited AI, and the ₩4,900 ad-removal purchase kept as a separate
  product role.
- Reinstated **Community** on the product map as PLANNED with a FREE / RETENTION
  role — 학교 급식 자랑 and 잡담 first, moderation and safety designed with the
  posting feature, and explicitly not a launch blocker.
- New `wiki/roadmap-monetization-and-in-app-learning.md`, five durable entries in
  `decisions.md`, a PLANNED entry in `current-status.md`, an index link and
  cross-references from `product-scope.md` and `architecture.md`. v1.0 scope
  unchanged. Documentation only; no code, no schema, no Production mutation.

## 2026-09-20 — Historical Phase 1-A1 resumed and inventory closed

- Revalidated from starting HEAD `6474b4e`; interrupted temporary work was not
  treated as evidence. Historical/current parser × fixture replay explains all
  23 additional Box resources from `bf89548`; original 1,205 rows unchanged.
- Current 38/609/1,228; 2024 15/246/489; grade 3 7/151/299. Wrote exact drift,
  natural-key, candidate, resource and raw-subject-pairing CSVs and dry-run reports.
- All candidate keys unique, no merge candidates, inactive rows, source-clock
  determinism and raw-label safety verified. Three ambiguous grade-3 files remain
  unscoped; 7 candidate URL expiration advisories remain. No publication claim.
- Ingestion 146 PASS + 4 historical regression tests PASS; CSV/static/credential
  checks PASS. Production exact keys remain UNVERIFIED; added unexecuted Owner
  SELECT pre/post evidence and controlled-batch handoff. Inventory/dry run COMPLETE;
  publication NOT READY. No Production mutation, PDF download, Storage or push.

## 2026-09-20 — Historical Phase 1-A2 Owner preflight evidence reviewed

- Owner SELECT reconfirmed 23/363/739, no 2024 exams, and 23 open expiration
  cases for 2025/2026. The initial final empty result covered only seven
  grade-3 content parents. Follow-up 15-row LEFT JOIN probe now confirms all
  source/content IDs NULL and zero child/provenance/exact foreign URL/slug
  conflicts for all candidates. This closes A2 structural preflight in scope.
- Updated existing report/handoff and current status; A1 remains COMPLETE,
  A2 structural preflight COMPLETE, publication NOT READY. No duplicate log
  entry. Earlier A1 CSVs remain snapshots, with current scoped evidence in A2.
- Next is semantic/quarantine/file validation: provisional mapping, three
  ambiguous files and ten grade-3 quarantine cases remain unresolved; keep
  is_active=false and require final Owner approval. No automatic semantic fix.
- Offline tests 150 PASS, including historical CSV/key regression; diff check
  PASS. Production mutation 0; no publication SQL, behavior changes or push.

## 2026-09-20 — In-App Exam RED TEAM architecture gate recorded

- Added one canonical pre-implementation contract and cross-linked existing
  architecture, product, Study/scoring and monetization/analytics roadmaps.
- Recorded V1 loop/pilot, atomic persistence, continuous timer/server anchors,
  device ownership, immutable submissions/scoring provenance, lazy-render memory
  gate and separate rights/audio gates. Basic Record is V1, deep Analytics V2+.
- Preserved current Guest preview/Study pause and accepted scoring contracts;
  actual server entry point is submit_mock_attempt, not calculate_mock_score.
- Recorded durable decisions, matrix and seven start prerequisites. Implementation
  HOLD. Markdown links/consistency/diff checks PASS; only Wiki files changed.
  Production mutation 0; no migrations, Storage, downloads, payment or push.

## 2026-09-20 — Paper-first / answer-first Exam product refinement

- Refined the existing canonical gate, preserving original decision history and
  safety contracts. Mobile users can solve on paper and enter answers without
  Viewer; optional Tablet viewing remains independent.
- Separated Engine CONDITIONAL (dataset/scoring/lifecycle/Record dependencies)
  from Viewer CONDITIONAL and rights-gated PDF Storage/mirror HOLD. Core Pilot
  acceptance is identity→answers→server score/grade→Academic Record.
- Recorded V1 basic history/comparison, USER ACADEMIC HISTORY retention and
  personalized paid-value boundary. Advanced Analytics/AI strategy remains later;
  quotas/prices unchanged. Updated existing Wiki/roadmap/handoff, no new roadmap.
- Internal links, documentation consistency and diff checks PASS. Documentation
  only; no code, schema, Production mutation, downloads, payment or push.


## 2026-09-20 — Core Materials and account UX improvements

- Split month/type filters without query changes; added empty-state actions,
  occurrence-preserving resource collapse and truthful external destination CTAs.
  Guest bookmark now returns from login to detail without auto-saving.
- Added grade settings via existing sparse profile path, native version/build,
  policy URL seams and opt-in provider visibility. Separate successful server
  deletion from retryable local cleanup/sign-out; no deployment/enable changes.
- Search-row bookmark HOLD pending bulk/optimistic state contract. Daily Sync
  requirements only; LS LAB MY external-link placement recommendation only.
- Flutter 3.47: full tests 423 PASS / 1 existing skip, Core render 8 PASS,
  search render 29 PASS, analyze PASS, Android debug/iOS simulator build PASS,
  diff check PASS. Reviewed small-screen/2× widget renders; no physical or
  Production E2E claim. Existing native toolchain deprecation warnings remain.
- Core implementation complete; release waits for real policies, provider and
  recovery/deletion gates, and device acceptance. Production mutation 0;
  Historical A2, existing untracked artifacts and earlier iPhone results preserved.
  No push. Details: core-app-improvements.md.


## 2026-09-20 — LegendStudy+ display identity / launcher source HOLD

- Updated native display names, Flutter/About/Home and native notification/Focus
  copy to 레전드스터디+; technical identifiers and dynamic app version unchanged.
- Audited Owner sources and Git history: legacy favicon and low-resolution square
  reference are not a production launcher source. No icon/splash assets changed;
  Owner high-resolution original required. Preserved source hashes and wordmark.
- Existing suite 423 PASS / 1 skip; brand render 4 PASS (360×640/428×926, 1×/2×),
  analyze PASS, Android debug/iOS simulator builds PASS, APK/plist labels verified,
  iPhone simulator launch/Home review PASS, diff/credential checks PASS.
- Display work committed independently; full brand identity remains incomplete.
  Production mutation 0; no push, no Historical A2 or other feature changes.


## 2026-09-20 — Official LegendStudy+ launcher icon completion

- Confirmed Owner 1024×1024 PNG as sole canonical launcher source; preserved
  original bytes, existing low-resolution references and in-app display branding.
- Exported Android density icons/adaptive resource with centered safe-zone canvas
  padding only, and complete opaque iOS AppIcon set; no design or identifier change.
- Export/pixel/alpha/safe-zone check PASS; analyze PASS; full tests 427 PASS/1 skip;
  focused brand renders 4 PASS; Android debug and iOS simulator builds PASS.
- Actual Pixel 5/API36 circle launcher/name, cold splash and Home PASS; squircle
  offline mask PASS. iPhone 16 Pro/iOS18.6 launcher, white launch and Home PASS.
  Pixel launcher can ellipsize label visually; full accessibility/name preserved.
- Replaced current Brand HOLD status with COMPLETE (brand scope only). Owner review
  and push remain. Production mutation 0; no new Flutter dependency or push.


## 2026-09-20 — Core Account/Auth UX and release readiness

- Added validated email/signup forms, confirmation/show-hide/autofill, safe error
  mapping and request guards; preserved existing SDK/service/navigation contracts.
  Recovery now reports a request without claiming delivery/account existence.
- Organized MY/account support, guarded local logout and unavailable deletion
  entry, blocked back during deletion. Server/local retry and Guest no-auto-save
  return preserved; A→Guest→B saved/recent regression added.
- Full suite 446 PASS / 1 skip, account/render/deletion focused 35 PASS, analyze
  PASS, Android debug/iOS simulator builds PASS. Reviewed 360×640/2×/keyboard
  renders, actual Android login/keyboard and iOS launch/Home. Credential/diff
  checks PASS; no brand/native/dependency/ingestion changes.
- Recorded separate code/local/Production/Owner matrix and corrected stale
  recovery/deletion Wiki statements. Official social-button design HOLD; real
  policies, auth/recovery/deletion E2E and deletion lifecycle/store gates remain.
  Full AUTH UX COMPLETE NO; RELEASE READY NO. Production mutation 0; no push.


## 2026-09-20 — Materials delivery resolver and return UX

- Centralized delivery URI/CTA/fallback decisions using existing public metadata;
  no suffix inference or official/rights claim. Invalid/missing/transient direct
  targets use parent source; valid direct/landing actions keep original fallback.
- Resource-local launch errors/retry and host-only destination display; keyboard
  unfocus requests at filter/detail/open boundaries. Grouping/collapse retained.
- Full 472 PASS / 1 existing skip, focused 64 + 2 PASS, native iOS offline journey
  2 PASS (1×/2×), analyze and Android debug/iOS simulator builds PASS. Reviewed
  360×640 and native renders. Return preserves query/filter/pages/selected row;
  assertion handles measured OS keyboard/safe-area adjustment without hiding reset.
- Corrected stale recent-view documentation to existing intent/10-second dwell
  semantics. Public metadata limits, bookmark HOLD and real destination/device
  Owner acceptance documented. Credential/diff checks PASS. Production mutation 0;
  no viewer/mirror, backend/ingestion/Historical/Auth/Study/brand changes or push.


## 2026-09-20 — LegendStudy LAB Production app entry

- Added one canonical HTTPS root and a shared small Home/MY service card;
  reused external-browser launcher with busy/error/retry behavior. Guest/account
  access is identical, with no credentials or personal data in the URL.
- Full 482 PASS / 1 existing skip, focused 10 PASS, native iOS rendering plus
  real Safari launch/return PASS; 360×640/1×/2× reviewed. Analyze, Android debug,
  iOS simulator, credential scan and diff check PASS.
- App root retained as URL source of truth. The initial redirect-direction note
  is superseded by the verified canonical correction in the inline entry below.
  Web repo corrected to LC3808/legendstudy-lab. Shared auth/payment/entitlement/
  record sync remain unimplemented; no WebView or Materials/Auth/Study changes.
- Physical-device browser acceptance remains Owner follow-up; existing release
  gates preserved. Production mutation 0, no web/Cloudflare/backend edits or push.


## 2026-09-20 — Materials search inline bookmark

- Closed search-row HOLD with one shared list/detail owner store and bounded
  membership reads (max 100 IDs/query, no per-row read or recent-100 shortcut).
  Optimistic save/unsave, per-ID duplicate guard, safe rollback and read retry;
  stale account IO discarded and same-owner token refresh preserves mutation.
- Guest dialog/Auth push returns without auto-save; real-router checks preserve
  query, all six filters, loaded pages and scroll. List/detail consistency and
  A→Guest→B tested. Existing writes/RLS and Materials delivery/recent rules kept.
- Full 493 PASS / 1 existing skip, new focused 11 PASS, native iOS fixture journey
  2 PASS; 360×640/1×/2× long-title/rollback renders reviewed. Analyze, Android debug,
  iOS simulator, credential scan and diff check PASS.
- Corrected LAB canonical documentation: https://lab.legendstudy.com/ is root
  (HTTP 200), /lab/ → / is HTTP 308, verified read-only. LAB app code unchanged.
- Production mutation 0; no schema/ingestion/provider changes. Production/device
  acceptance and existing release gates remain. One local commit, no push.


## 2026-09-20 — Auth/account lifecycle code completion

- Reused existing email/signup/OAuth/recovery/account architecture. Added signup
  redirect config, conditional duplicate-account copy, email-forgotten guidance,
  safe policy links and Guest support/back navigation. No email lookup API.
- Fail closed on expired/malformed initial SDK sessions; password updates clear
  fields and suppress stale owner completion. Dedicated auth.users identity
  retained; no LAB code/session handoff or Materials feature changes.
- Full 501 PASS / 1 existing skip; new SDK 5/UI 3 PASS, native iOS 3 PASS;
  360×640/2×/keyboard renders reviewed. Analyze, Android debug/iOS simulator,
  credential scan and diff checks PASS. Normal simulator app restored/launched.
- Canonical Auth/core status separates code/local evidence from unverified
  Production configuration/E2E and Owner gates. Apple revoke/deletion HOLD kept.
  Production mutation 0. One scoped local commit; no push.


## 2026-09-20 — Long-term product/platform/B2B canonicalization

- Recorded App/LAB/Teacher/School family and App quick-action vs Web deep-work
  boundary in two canonical documents, linked from index/status/architecture.
- LAB multi-service definition supersedes essay-only/essay-first wording; Essay,
  Analytics and monetization roadmaps keep their domain constraints. Current app
  copy is explicitly unchanged and awaits a separate alignment task.
- Recorded canonical identity/data, shared B2C/B2B analytics, evidence-only teacher
  drafts, future tenant/RBAC/Portfolio, security targets, public IA and domain
  candidates. Current Auth/Core gates preserved; Teacher/School not implemented.
- Documentation-only link/scope checks and git diff --check PASS. No Flutter
  tests/builds rerun; no code/schema/Production/DNS changes, mutation 0. No push.


## 2026-09-21 — App Auth UI/native providers/shared-account readiness

- Added Google Android/iOS and Apple iOS native ID-token adapters; existing
  Supabase identity/events/persistence retained. Kakao/Android Apple browser flow
  preserved, Kakao email-only scope. No LAB or external console changes.
- Local provider marks, common button geometry, Account copy, direct Home return;
  original protected destination/no-auto-save contract retained. Added opt-in
  debug GET-only identity comparison without UUID output/storage.
- Full 508 PASS / 1 skip; new seam 7 PASS, native iOS offline UI 9 PASS, widget
  360×640/2× render 6 PASS. Analyze, Android/iOS builds, credential/diff PASS.
- Recorded Owner-reported LAB Web PASS separately from unverified App/shared-ID
  E2E. Owner setup preserves Web client IDs/callbacks. Apple revoke/renewal,
  Google credential rotation and provider brand review remain OPEN.
- Production mutation 0; schema/deployment/payment changes 0; no push.

## 2026-09-21 — Auth acceptance sequencing and release-gate clarification

- Cross-checked native/browser Auth code and platform callbacks at 46d0165;
  retained existing implementation and local 508 PASS / 1 skip evidence.
- Documented independent Code/Console/Device/Shared identity stages, Email-first
  Owner sequence, deferred linking, final App-policy review and credential operations.
- Production device restore/isolation/identity remain unverified; no new runtime
  PASS claimed. Documentation-only diff/credential checks passed. No Production
  mutation, provider-console change or push.

## 2026-09-21 — MY school/grade configured value fix and mobile audit

- Fixed static setup copy masking canonical school/grade values; explicit loading,
  unset, configured and retryable error, owner-scoped grade read/save invalidation.
- Added MY state/restore tests and updated grade save/label regression; full suite
  513 PASS / 1 existing skip, analyze/builds PASS, 360px/2× MY raster reviewed.
- Recorded scoped Home/Materials/Saved/MY/Auth/Settings audit and deferred P2 items.
  Debug iOS relaunch restriction is not session failure; profile/release E2E pending.
- Existing iOS local edits preserved; Auth flows and Production unchanged; no push.

## 2026-09-21 — Project Flutter patch and constrained dependency maintenance

- Upgraded dedicated stable SDK 3.47.3/Dart 3.13.3 → 3.47.5/Dart 3.13.4; preserved
  old SDK/global PATH. Added version-checked project helper and exact profile guidance.
- Retained ten preferences/URL-launcher updates; deferred Auth/router/state major
  migrations and SPM cleanup. SDK automatic broad pub upgrade was corrected before
  final verification. No app/UI or signing edits; MY fix remains a separate commit.
- Final full 513 PASS / 1 existing skip, analyze, Android debug/iOS simulator PASS;
  helper 3 checks and MY 2× render PASS, credential/diff checks PASS. First iOS
  cache-download failure resolved after SDK completion/rebuild. Owner native files
  hash-preserved; actual physical profile/session E2E pending. Production mutation 0.

## 2026-09-21 — Owner Profile acceptance / meal progression / MY Settings

- Recorded Owner Email login/session restore/MY school/grade device PASS; preserved
  social/shared-identity and deletion/policy release gates.
- Replaced actual 17:00/all-meals policy with KST 14:00/19:00 lunch/dinner Home
  selection; breakfast stays in full dated detail. Fixed tomorrow async states and
  added boundary/resume/revisit/midnight tests. No NEIS backend mutation.
- Removed Home LAB banner only; MY gear routes to Settings with existing version,
  policies/logout/deletion. Auth and canonical school/grade implementations retained.
- Full 545 PASS / 1 existing skip; new focused 31 PASS, analyze/builds and raster
  checks PASS. Owner iOS edits preserved. New UX physical recheck pending; no push.

## 2026-09-21 — Owner EOD wiki checkpoint

- Reconciled current status with today's implementation commits and Owner iPhone
  Profile results: Email App login/session restore, configured MY school/grade,
  time-aware meal UX, Home LAB banner removal and MY Settings all recorded at the
  evidence level reported. LAB/App `auth.users.id` comparison remains unverified.
- Canonical toolchain is Flutter 3.47.5 stable / Dart 3.13.4 via `./tool/flutterw`;
  latest automated suite is 545 PASS / 1 existing skip. Superseded 3.47.3 and meal
  17:00 claims remain only as historical context where clearly labeled.
- Preserved release gates OPEN and set next Owner sequence to Apple Native Login →
  shared identity → Google → Kakao → Email identity → A/B isolation. Updated Auth,
  meal, platform-boundary and toolchain references. Documentation only; no runtime,
  DB, console, native configuration or production changes; no push.

## 2026-09-22 — Apple native safe failure diagnosis

- Owner reported generic Apple failure on new iPhone Profile; stage/root cause
  unknown. Reviewed native nonce/token → Supabase session → auth-event return.
- Added explicit Profile/debug opt-in stage/allowlisted-code diagnostics and native
  seam tests (11 PASS). No token/raw error/UUID output or guessed configuration fix.
- Recorded reproduction and preserved Web/native identifier distinction, existing
  Email/restore/MY acceptance and Owner iOS edits. Apple E2E BLOCKED pending safe
  Owner reproduction; no Production mutation or push.

## 2026-09-22 — Home compact cards / inline meal details

- Reduced shared daily-card vertical padding/gaps and strengthened warm-neutral
  border. Configured school setup CTA/semantics removed; unset CTA retained.
- Replaced sole Home meal detail-page navigation with inline expand/collapse,
  selected-day breakfast/lunch/dinner and date switch. KST policy/refresh unchanged.
- Full 556 PASS/1 existing skip; analyze, Android debug/iOS simulator builds, secret
  scan and diff check PASS. 360/428px 1×/2× raster reviewed; Home route/tabs preserved.
  New physical compact/inline check remains Owner action; prior Email/restore/MY/
  meal-policy acceptance preserved. Owner iOS edits retained; Production mutation 0.

## 2026-09-22 — Kakao KOE205 email-only scope correction

- Owner final authorization URL proved disabled profile scopes and duplicate email.
  Locked Flutter/GoTrue source forwards scopes unchanged; Auth server Kakao defaults
  append the extra email. Official queryParams singular scope now overrides to email
  only. No consent expansion, native SDK migration or provider configuration change.
- Added actual SDK browser URL seam tests on both platform service paths, including
  PKCE/callback and Android Apple non-regression. Focused 13 PASS, full 558/1 skip,
  analyze and Android/iOS builds PASS; secret/diff checks PASS.
- Owner Apple/Google App Production E2E PASS supersedes older pending/block records;
  Email/session and native edits preserved. Kakao final hosted redirect/login still
  requires Owner acceptance. Production mutation 0; no push.

## 2026-09-22 — Kakao iOS browser presentation handoff

- Owner Kakao authorization/scope/exchange/session PASS; Safari X required to reveal
  authenticated App. Traced iOS platformDefault to Safari view controller without
  auth-success dismissal. Kakao iOS alone now launches externalApplication.
- Built plist app/Google schemes verified; Owner native edits unchanged. Simulator
  direct links resolve to OS Open prompt; post-confirmation completion not verified.
  app_links/UIScene warning not assumed causal. Diagnostic/Owner procedure recorded.
- Full 558/1 skip, analyze and Android/iOS builds PASS, secret/diff checks PASS.
  Owner Apple/Google shared identity PASS preserved; Kakao final device handoff still
  pending. No Production/config mutation, dependency change or push.

## 2026-09-23 — Owner Auth checkpoint and Mobile IA

- Owner App/LAB Email/Apple/Google/Kakao login PASS recorded; Apple/Google shared
  identity PASS, Kakao cross-platform equality NOT VERIFIED. LAB workerd redirect
  fix b4360b7 is a historical reference, not this repo HEAD. Release gates stay OPEN.
- Added LAB fifth tab, compact own-profile MY, combined optional school/grade and
  grouped Settings/logout confirmation; old paths retained. Profile schema/RLS reused.
- Timer history separated from Mock workflow. Owner-local default and per-exam
  study-time inclusion preserved through draft/record/cloud payload and common KST
  aggregates; raw records never discarded for exclusion. Additive migration local
  only; Owner application + A/B server acceptance required before release/push.
- Full 589 PASS/1 existing skip; analyze and Android/iOS builds PASS. 24 small/large
  viewport 1×/2× renders PASS, selected rasters inspected; iPhone simulator native
  Home/five tabs verified. Owner new UI device E2E remains open. SQL grammar/review,
  credential/ignore audit and diff PASS. Owner iOS edits retained byte-for-byte.
- No Production mutation, Auth redesign, meal change, package update or push.


## 2026-09-23 — MY dashboard / Study Trends / LAB second refinement

- Owner study-total inclusion migration application PASS recorded (all three
  reported counts zero). Prior Auth/session/meal acceptance and first IA preserved.
- Conditional Profile CTA, gated own private avatar pick/replace/remove, study
  actions and KST daily/weekly/monthly bars with deterministic comments implemented.
  Shared interval union and bounded owner query; no separate MY time calculation.
- Real device-known Mock summary/result entry added to MY/LAB; internal grades,
  admissions, essay targets and Community remain honest foundation/future contracts.
- New private Storage candidate and account-deletion cleanup prepared only; no
  Production apply/deploy. Owner policy/retention/deletion review precedes photo ON.
- 628 Flutter PASS / 1 existing skip; analyze, Android debug, iOS simulator PASS;
  40 responsive renders PASS with selected rasters reviewed. Deno 11 PASS + type
  check, SQL grammar/ownership review, secret/ignore/readiness and diff checks PASS.
  Owner iOS edits retained separately; new device/photo E2E NOT VERIFIED. Push NO.


## 2026-09-23 — Owner device final UX corrections

- Removed stale default-false App photo gate after Owner private bucket/RLS SQL
  acceptance; no production write or RLS change. Device upload E2E still pending.
- New-login default HOME separated from explicit protected stack return; unchanged
  Email/native/browser provider foundation and restore. Simplified login copy.
- Seven-day next-meal traversal now skips empty/breakfast-only dates, preserves
  KST14/19 policy, full selected-date detail and boundary/resume invalidation.
- Vertical proportional chronological study chart (zero unpainted, minimum60min
  axis), Trend-first MY CTA, score copy, independent LAB entries and Settings IA.
- Wiki/code audit:14 PASS,4 GAP_FIXED,4 GAP_OPEN,1 STALE_WIKI corrected. Community
  block/report/moderation/support release coupling documented, no backend created.
- Flutter3.47.5/Dart3.13.4:647 PASS/1 existing skip, analyze PASS; Android debug and
  iOS simulator PASS. Mobile IA40 render cases plus account7 render cases PASS;
  selected PNGs inspected. Avatar/delete Deno11 PASS. Secret signature scan,
  tracked local-config/signing/build-artifact audit, ignore checks and diff PASS.
- Owner iOS files remain unstaged; no dependency/schema/Storage migration change.
  Local commit only; push NO, Production mutation0, new Owner UI E2E NOT VERIFIED.


## 2026-09-23 — Second final Owner device UX corrections

- Baseline d7008bd reviewed; existing Owner iOS changes/untracked files preserved.
- Profile Save waits for success then returns once; pending/failed photo blocks
  partial exit. School search results moved below input; candidate is an edit
  draft, unified Save persists school and optional grade before returning. Failures
  remain retryable, including school-success/grade-failure; no DB transaction added.
- MY grouping uses subtle dividers and two outlined study CTAs. Dynamic chart max
  replaces the prior minimum60min policy; seven weekdays/eight weeks/six months
  fit one screen, oldest→newest, zero unpainted. Compact theme labels pass2×.
- LAB Mock detail no longer includes internal grades; old /lab/scores retained,
  independent /lab/school-scores honestly reports unsupported backend. Settings
  account-management heading removed; logout confirmation/order retained.
- Meal Owner iPhone E2E PASS recorded. Meal, Auth HOME/safe return, provider flows,
  Storage/RLS and inclusion policy unchanged; Community safety gates retained.
- Full657 PASS/1 existing skip; final focused save/profile23 PASS; analyze PASS;
  47 responsive/render cases PASS, selected daily/weekly/monthly/MY PNGs inspected.
  Existing avatar/delete Deno11 PASS. Build/security verification recorded in
  current-status and policy audit. No new migration/dependency/Production mutation.
- Owner recheck: login/Home → MY → Profile Save/back → school search/selection/
  optional grade Save/back → trends7day/weekly/monthly → LAB independent details
  → Settings/logout cancel/confirm → Meal sanity. New UI Owner E2E NOT VERIFIED.
  Local commit only, push NO.

## 2026-09-23 — Owner fixes and Wiki handoff recovery (after bcb15dd)

- Restore protocol/task routing/current-state separation used for this task.
  Prior105206B current checkpoint history preserved with feature references and
  [historical evidence](history/status-checkpoints.md); current holds latest facts.
- Fix logout HOME after async signOut/disposal, await avatar verified reload before
  success, single deletion action, shared section hierarchy in five screen families.
- Badge remains documented foundation: no approved catalogue/award persistence,
  no fake menu or Level. Existing Achievement philosophy retained.
- [Focused policy/handoff evidence](mobile-policy-audit.md#owner-fixes--handoff-recovery--after-bcb15dd);
  [photo/account contract](core-app-improvements.md#owner-handoff-correction--2026-09-23-after-bcb15dd).
- Validation: Flutter673 PASS/1 existing skip; analyze PASS; iOS simulator and
  Android debug PASS;59 render cases/selected PNG inspection; Deno11 PASS.
  Secret/source-ignore/diff and Wiki302 internal links/four handoff routes PASS.
  Initial render command used a nonexistent filename; corrected full render run
  passed. No test was deleted/disabled. No Production mutation or push.
  Local commit contains this entry; identify it from git log, not a pinned HEAD.

## 2026-09-24 — Design System v2 proposal (Claude, UI/UX)

Created `design-system-v2-proposed.md` (PROPOSED): code-grounded diagnosis, Palette A/B (A recommended), token spec, global policies (deprecate emphasized peach SectionHeader; cool-gray page + white cards), screen redesigns (Home/Materials/Learning/LAB/MY/Guest MY/Settings), Materials initial-count cause (pageSize=24) + recommendation (10), REMOVE/SIMPLIFY/KEEP, audits, Codex phases/acceptance. No code/DB/Production/Git change. Owner→ChatGPT→Codex approval pending.


## 2026-09-24 — Owner-approved Design System v2 implementation

- Implement Palette A tokens, white cards/plain headers, shared rows/settings groups,
  Home/Materials/Learning/LAB/MY/Settings styling and explicit Guest Login.
  Materials24→10 keeps parent pagination/sentinel and explicit load-more.
- [Canonical design](design-system.md), [approved proposal mapping](design-system-v2-proposed.md#15-implementation-evidence--2026-09-24)
  and [policy evidence](mobile-policy-audit.md#design-system-v2--owner-approved-2026-09-24).
- Analyze PASS; Flutter685 PASS/1 existing skip; iOS simulator/Android debug PASS;
  responsive renders67 PASS with PNG inspection; secret/readiness/diff checks PASS.
  Deno unchanged (prior11 PASS). No DB/Storage/dependency or Production changes.
- Owner iOS files and unrelated untracked directories preserved. Local commits only,
  PUSH NO. New UI device review pending; prior Owner Auth/Meal acceptance preserved.


## 2026-09-24 — V2 device follow-up and analytics canonicalization

- Start03eebea; code commitbcaa79e: own-profile Home greeting, optional notification
  slot without fake entry, small daily accents, Meal header pairing, Materials5,
  shared Timer7day chart, Mock label/spacing, MY snapshot/push caller Back.
- Owner-approved [three-layer allocation](product-architecture.md#academic-analytics-three-layer-allocation--2026-09-24)
  and [Manus research registry](research-registry.md): five report titles and supplied
  findings, original reports/dates/locators unavailable; predictions research-gated.
- Analyze PASS; Flutter695 PASS/1 existing skip;71 responsive renders PASS with
  selected PNG inspection, Home4 rerun after test-font-only correction. iOS simulator
  and Android debug PASS. Old UI expectations updated, no test removed/disabled;
  new5→10 test fixture corrected from9 to10 genuine distinct fixture records.
- Wiki359 links/9 routing checks PASS; secret/source-ignore/diff PASS. Deno unchanged.
  No DB/Storage/Production changes, no push. Owner iOS hashes unchanged. Device UI
  review pending; see [policy audit](mobile-policy-audit.md).

## 2026-09-24 — Owner device follow-up2

Starting a29a4fd; compact Home/metadata/meal chips,7day value+mean reference, actual
exam→subject scoring setup with error retry, factual MY snapshot. Materials and
meal-selection implementation untouched.719 Flutter PASS/1skip, analyze, iOSsim,
Androiddebug,85 responsive/render-suite tests, signatures/source-ignore/Wiki/diff
PASS. Local commit only/PUSH NO/Production0; new Owner UI acceptance pending.
[Home](day-10-b-home-polish.md), [Study](study-v1.md),
[Mock workflow audit](day-8-d2-answer-scoring.md#current-exam-selection-and-scoring-handoff--2026-09-24),
[policy evidence](mobile-policy-audit.md). Missing requested research synthesis
recorded in existing [registry](research-registry.md); no invented source review.

## 2026-09-24 — Manus canonical Wiki import

Imported Owner-provided synthesis/Phase1 Markdown byte-for-byte; both reported
SHA256 values matched. Source Git objects unavailable, so no cherry-pick/provenance
claim beyond matched exports. Reconciled index→ingestion→package→synthesis→current
routing; preserved latest Codex App/Mock/three-layer decisions and719/1 test evidence.
Owner Phase0 PUBLISHED_COMPLETE and quarantine23 advisory baseline recorded;
Phase1 READY FOR CODEX/offline, NOT IMPLEMENTED; Phase2 NOT STARTED/OWNER GATED.
[Registry](research-registry.md#owner-provided-manus-exports--source-acquired) owns
hashes, precedence and four handoff self-tests. Wiki-only local commit, PUSH NO,
Production0; no Flutter/ingestion code or DB/scheduler/publication work.
Validation:399 inline Wiki links/anchors +15 reference links PASS;10 existing
routing checks and handoffA–D PASS; both imported SHA256 values match. Secret
signature/source-ignore scan and diff check PASS. Flutter tests/builds not rerun
for this Wiki-only task. Latest App validation remains unchanged.

## 2026-09-24 — Owner device follow-up3

Start b463201. Owner icon brand#FFA300/no peach; actual provided-day Meal context
and trailing control; measured neutral mean annotation; official year/grade/month/
subject/variant selection vs free title/time/manual score. Separate local owner
practice records, no scoring/admissions mixing. [Mock contract](day-8-d2-answer-scoring.md#owner-follow-up-3--dual-practice-modes),
[Home](day-10-b-home-polish.md#owner-follow-up-3--actual-provided-day-navigation),
[Study](study-v1.md#owner-follow-up-3--average-annotation), [design](design-system.md#owner-follow-up-3--confirmed-brand).
753 Flutter PASS/1 existing skip; analyze PASS;119 responsive/contract suite cases
PASS with representative1×/2× PNG inspection. iOSsim/Androiddebug builds and final
source/Wiki validation recorded in the policy audit. No new Production queries,
DB/Storage/migration/key publication; Daily Sync Phase1 not started. Local commit
only, PUSH NO; Owner iOS/untracked preserved, new UI device acceptance pending.

## 2026-09-24 — Owner final UI polish only

Home daily-only white border/shadow, Meal selected-check removal, displayed7day
Study total/daily max and line-bound neutral mean caption. Mock/LAB/Auth/providers/
Daily Sync/database unchanged; no Production mutation/push. Future study/score
comparisons recorded PLANNED/descriptive only. Starting60e60b1; resulting commit
is discoverable by this entry's Git history. [Design](design-system.md#owner-final-ui-polish--2026-09-24),
[Study](study-v1.md#owner-final-ui-polish--2026-09-24), [audit](mobile-policy-audit.md#final-ui-only-polish-audit--2026-09-24).
Validation:754 Flutter PASS/1 existing skip, analyze PASS,120 responsive/render-suite
PASS at360/428px1×/2× (includes contract assertions). Home/expanded Meal/mean PNGs
reviewed; iOS simulator and Android debug builds PASS. Secret/source-ignore audit,
417 internal links/10 task routes and diff check PASS.
Owner iOS/untracked preserved; physical acceptance NOT VERIFIED.

## 2026-09-24 — Longitudinal strategy canonicalization

Owner adopts [longitudinal data strategy](longitudinal-learning-admissions-data-strategy.md)
as upper-level Product/Data/Marketing/Business direction. Four event layers,
cohort/provenance/privacy/prediction gates and lifecycle marketing/consulting/B2B
boundaries documented; existing decisions linked, no feature promotion. Index
routes domain and Korean task aliases to the strategy; handoff A–F exercises
preserve correlation, sample, outcome, onboarding and sharing boundaries.
Wiki-only task starting37b0fe3; result commit discoverable through Git history.
No code/schema/migration/Production mutation; Owner files preserved; PUSH NO.
Validation: Wiki internal links480/10 existing routes PASS; all21 requested
strategy aliases and5 inbound integration links PASS; handoff A–F index→section→
guardrail assertions PASS. Current-status9218bytes stays under12KB. Prior Flutter
754PASS/1skip and builds remain prior-task evidence; not rerun for documentation.
Secret signature scan430 text reads/0 flagged files and final diff checks PASS.

## 2026-09-24 — Global surface final polish

- Extended fixed Owner-approved Home shadow to shared major surfaces; stronger
  neutral border, nested/results flat; Materials search/filter grouped once.
- Daily summary total primary, daily max secondary with neutral dots; approved
  mean-line geometry/domain behavior unchanged. No Mock/LAB feature/Daily Sync/DB change.
- Analyze,757 Flutter PASS/1 existing skip, iOS simulator/Android debug PASS;
  render/contract suites120 PASS at360×640/428×926,1×/2×. Six major screens and
  multi-hour summary inspected. New Owner UI E2E NOT VERIFIED; local only, no push.
- Canonical [surface override](design-system.md#global-surface-final-override--2026-09-24)
  and [audit](mobile-policy-audit.md#global-surface-final-audit--2026-09-24).

## 2026-09-24 — UI V2 device closeout

- Owner accepts Home/global/Learning/LAB/MY/Settings surfaces, Study chart/average
  and Meal UI. UI_V2 OWNER DEVICE PASS; border/shadow frozen.
- Materials removes exam-type picker/education-column chip; four metadata filters
  fit one row at1× and wrap at2×. Six category chips include existing CSAT filter;
  query/taxonomy/column discovery and initial5/load-more preserved.
- Study drops only week-to-total dot; total/max styling and mean geometry preserved.
- Analyze,758 Flutter PASS/1 existing skip, iOS simulator/Android debug PASS;
 120 render/contract cases PASS at360/428px1×/2×. Wiki routing/diff checks PASS.
  Small corrections locally validated; no new device-run claim or Production mutation.
  Local commit only, PUSH NO; Owner files preserved.
- [Materials contract](day-9-search-explore.md#ui-v2-final-mobile-filter-exposure--2026-09-24),
  [design acceptance](design-system.md#ui-v2-owner-device-closeout--2026-09-24),
  [Study copy](study-v1.md#ui-v2-owner-device-closeout--2026-09-24).

## 2026-09-25 — Daily Sync Phase 1-A audit / fixture foundation

- Restored the canonical ingestion → Phase 1 package → research context and
  verified the existing offline ingestion baseline: 146 tests PASS.
- Audited the Python crawler/parser/normalizer/pipeline. Existing source and
  resource identity, source-time separation, Kakao unsigned-path handling and
  quarantine behavior remain intact; versioned Phase 1 state, classification,
  RSS/lastmod discovery, reconciliation cursor and redacted artifacts are not
  implemented yet.
- Added the metadata-only 15-case fixture manifest and a focused contract test.
  The classifier boundary is explicit as one EXPECTED_FAIL; no Production
  crawl, mutation, migration, scheduler or publication occurred. Owner iOS and
  untracked files were preserved; PUSH NO.

## 2026-09-25 — Daily Sync Phase 1-B1 offline delta core

- Implemented the offline-only versioned local state, safe observation
  fingerprint, deterministic NEW/UNCHANGED/MODIFIED/MALFORMED/AMBIGUOUS plus
  SOURCE_MISSING/FETCH_FAILED handling, stable resource diff, and atomic
  redacted summary/candidate artifacts.
- Split subject fixtures into known mapping and ambiguous mapping; completed
  16 fixture cases and determinism/artifact-failure tests. Existing canonical
  content hash semantics and Pilot writer paths remain unchanged.
- No crawler/discovery expansion, Production crawl, DB/schema/migration,
  scheduler, publication or push. Phase 1-B2 and Phase 2 remain not started.

## 2026-09-25 — Daily Sync Phase 1-B1 corrective pass

- Fixed incomplete-observation safety: `MALFORMED` partial observations now
  emit no resource absence or subject-change evidence and never advance state.
- Fixed numeric external-post ordering and added manifest-to-engine parity
  execution for all 16 fixture declarations, including signature rotation,
  subject ambiguity, unknown provider query, partial fetch and timeout.
- Existing B1 contracts remain unchanged. Status is READY FOR INDEPENDENT
  RE-REVIEW; B2 remains not started. No Production crawl/write or publication.

## 2026-09-25 — Daily Sync Phase 1-B2 offline discovery

- Added sitemap `lastmod` discovery hints, metadata-only RSS/Atom parsing with
  no guessed live endpoint, deterministic numeric candidate priority/dedup,
  wrap-around reconciliation cursor, and retry-inclusive 24-attempt budget.
- Connected selected landing-page observations to the existing B1 delta engine;
  no attachment fetch or source crawl was executed. Added offline discovery
  fixtures and eight B2 tests covering cursor, priority, feed/sitemap parsing,
  budget exhaustion and artifact/cursor integration.
- B2 offline validation passed. Bounded source dry-run remains Owner-gated and
  unverified; Phase 2 remains not started.

## 2026-09-25 — Phase 1 source validation and Materials direct-open audit

- Completed one bounded read-only `legendstudy.com` observation with the existing
  runner: sitemap 1,676 posts; recent IDs 1712,1711,1710; five landing pages;
  7/24 attempts; retries 0; attachment fetch 0; mutation 0. Feed remains
  UNAVAILABLE. Empty accepted local state produced NEW for IDs 2,4,6,7,8; this
  is recorded as the cold-start baseline gap, not a Production-new-post claim.
- Audited the actual Materials path: search → ContentDetailPage → ResourceSection
  → safe resolver → external `url_launcher`. No in-app PDF viewer or signed-URL
  re-resolution exists. Direct PDF open is now recorded as release-critical;
  direct source open remains the no-mirroring boundary.
- Recorded planned Multi D-Day, role-based Home presets and the analytics platform
  direction in canonical routing/decision documents. No code, DB, Storage or
  Production change.

## 2026-09-25 — Materials Direct PDF Phase A

- Added one `pdfrx` 2.6.5 MIT dependency and an internal
  `/materials/:slug/resource/:resourceId` viewer route. PDF entry requires safe
  HTTP(S) file delivery plus PDF MIME/extension metadata; question, answer,
  explanation and answer/explanation retain their existing resource types.
- Non-PDF and audio resources retain external safe-open. Viewer loading/error,
  retry, safe original-source fallback and Guest access are covered by focused
  tests; recent-view open-attempt behavior is reused without a new analytics
  schema. Full Flutter validation is 765 PASS / 1 existing skip; analyzer,
  iOS simulator and Android debug builds pass. Owner device validation then
  FAILED with viewer entry count 0: current Kakao rows are intentionally
  `link_kind='unknown'`, `file_url=NULL`, and lack PDF metadata, so Flutter
  safely falls back to the original source. This remains a release-critical
  data-contract gap; no Safe Open relaxation or Phase B implementation started.

## 2026-09-25 — Materials Direct PDF Phase B1 resolver foundation

- Added an offline-only `resource-resolver` Edge-shaped contract and 10 Deno
  tests. The contract accepts only canonical `resource_id`, uses provider plus
  stable `source_resource_key` matching, returns bounded fallback reasons, and
  keeps current signed targets out of logs.
- Added trusted-source/target validation, manual redirect checks, private/special
  host rejection, 10-second timeout, 1 MB response limit and three-hop limit.
  No Supabase client, source fetch, attachment-byte fetch, Edge deployment,
  Production invocation, DB change or Flutter connection was added. Independent
  Claude security review is required before any deployment work.

## 2026-09-25 — Multi D-Day and Home customization foundation audit

- Audited the current single `DayTarget`: authenticated persistence is
  `profiles.target_date/target_label`, Guest state is provider/session memory,
  and Home renders one editable card with existing KST/past-event behavior.
- Recorded the future event-collection contract shared by Home/List/Calendar,
  one-pin representative selection, non-destructive past-event policy,
  account/Guest persistence recommendation and admissions/notification boundaries.
- Recorded role-as-presentation-preset (not permission), optional progressive
  profiling, initial role presets, module visibility, fixed navigation, conditional
  provider loading and deferred reorder. No Flutter, DB, Production or resolver
  change.

## 2026-09-24 — End-of-day canonical handoff

App closeout baseline320c7fa on codex/day-7-school-neis; this is historical evidence,
not a permanent HEAD definition. Git-verified same-day sequence:
410df98 v2 →03eebea validation →bcaa79e device follow-up →8620afe analytics layers
→a29a4fd link correction →6d50e82 Home/Study/selection →b463201 Manus import
→60e60b1 dual Mock →37b0fe3 Home/Study polish →3552c7e longitudinal strategy
→45dee7f global surfaces →320c7fa UI device closeout.

UI_V2 OWNER DEVICE PASS: Home/Materials/Learning/LAB/MY/Settings surfaces,
Study chart/average and Meal UI; frozen border/shadow. Final Materials/separator
corrections have local automated evidence. Last App validation758PASS/1skip,
analyze/builds PASS,120 render/contract cases; not rerun for Wiki-only closeout.
[Design](design-system.md#ui-v2-owner-device-closeout--2026-09-24),
[Materials](day-9-search-explore.md#ui-v2-final-mobile-filter-exposure--2026-09-24),
[Study](study-v1.md#ui-v2-owner-device-closeout--2026-09-24),
[Meal](day-10-b-home-polish.md#end-of-day-meal-ui-acceptance--2026-09-24) own details.

[Longitudinal strategy](longitudinal-learning-admissions-data-strategy.md) remains
HIGH/CANONICAL/PLANNED, not implemented cohort/consulting/prediction. All sample,
provenance/privacy/correlation/evidence gates remain. [Current status](current-status.md)
retains Owner Phase0/PilotC23/23/23/363/739, integrity0 and quarantine23 advisory.
[Imported Phase1](daily-sync-phase-1-deterministic-delta-package.md) is READY,
offline/dry-run, NOT IMPLEMENTED; Phase2 Owner-gated. [Mock](day-8-d2-answer-scoring.md#end-of-day-foundation-and-phase2-gaps--2026-09-24)
remains foundation with explicit Phase2 gaps. Advanced LAB, Community, Achievement
and notifications retain planned/future gates, not promoted by UI PASS.

Next session: Daily Sync Phase1; Mock Phase2 only on Owner resumption; strategy
review before future Score/Application/Outcome DB work. Neither phase started.
Design-history refactoring deferred. No code/DB/Production mutation; local Wiki
commit only/PUSH NO; Owner files preserved.

Handoff self-test routes A–E (link/section/content assertions):
- A PASS: Daily Sync 시작하자 → index Daily Sync → Phase1 package (offline only).
- B PASS: 모의고사 완성하자 → index Mock → current foundation + Phase2 gaps.
- C PASS: 공부시간과 성적을 분석하자 → strategy personal analytics/correlation guardrail.
- D PASS: 합격 데이터를 모으자 → strategy Application/Outcome lifecycle + privacy gates.
- E PASS: UI 다시 수정하자 → design v2 + latest Owner Device PASS/frozen surfaces.
Internal links/task routing, diff check and secret scan PASS. UI PASS is not App
Production release PASS; recovery/deletion/policy/Store/Community gates remain.

## 2026-09-25 — Resolver B2 preflight stopped at infrastructure gate

Starting5ef511c; actual B1 implementation and ingestion identity/persistence checked.
No shared Guest rate-limit enforcement/actor configuration exists; Owner STOP
condition applies. DNS/IP binding still unverified, not declared impossible.
[Resource handoff](day-9-c-resource-detail.md#phase-b2-preflight-stop--2026-09-25)
records evidence, additional B1 deficiencies and restart requirements. Final B2
scope includes Flutter integration, but none implemented past this stop. B1 offline
10tests PASS; docs checks only, no new Flutter/build/security-matrix PASS claim.
No code/schema/deploy/Production source or PDF requests; Owner files preserved.


## 2026-09-25 — Materials PDF B2 candidate after Owner architecture decisions

Starting6031fae; fixed numeric canonical source/no redirects, persisted provenance
provider recovery, shared Postgres resource/global quota migration candidate.
Guest four-resource CTA→resolver→Safe Open→existing Viewer now wired; signed PDF
bytes/targets memory-only, no pdfrx URI cache; expiry retry re-resolves. index
remains disabled. [Canonical B2 evidence/gates](day-9-c-resource-detail.md#phase-b2-implementation-candidate--2026-09-25).
Flutter788PASS/1skip, analyze/iOSsim/Androiddebug PASS, resolver-focused23 tests
(including8 responsive cases), Deno48PASS, ingestion170PASS, parity/SQL-contract2PASS,
SQL/PLpgSQL grammar PASS. Quota live concurrency/role tests NOT RUN; deployment
requires independent Claude review and Owner migration/runtime acceptance.
Secret/scope/diff/Wiki checks PASS. Production mutation/source/PDF requests0,
Daily Sync Phase2 untouched. Owner iOS/untracked preserved; branch push authorized.


## 2026-09-25 — Resolver Production activation preparation

Starting4b90a47. Owner reports Claude B2 PASS and Production quota runtime PASS;
accepts residual Guest invocation/DB-cost DoS. Existing B2 factory now registered
by index.ts, Guest verify_jwt=false, platform server env only, fail-closed config.
[Activation handoff](day-9-c-resource-detail.md#production-activation-preparation--2026-09-25)
records exact runtime evidence and risk limits. Deno52PASS (resolver27), entrypoint
check/secret/diff/Wiki PASS; Flutter unchanged/not rerun. Quota migration unchanged.
READY TO DEPLOY / NOT DEPLOYED; Owner PDF NOT VERIFIED. No Production request,
source/PDF fetch, migration/deploy or Daily Sync Phase2. Commit/branch push authorized.


## 2026-09-25 — Resolver source_unavailable focused diagnostics

Startingfee8112. Owner reports v1 deployed/Guest working but controlled post1709
request source_unavailable; canonical DB and external HTTP200 checks reported PASS.
Added safe allowlisted stage logs and request-random trace, no client contract or
security/quota/matching changes. [Branch inventory and next diagnostic handoff](day-9-c-resource-detail.md#focused-source-unavailable-diagnostic--2026-09-25).
Deno58PASS including redaction/response equivalence; secret/diff/Wiki PASS.
Root cause awaits diagnostic redeploy/log evidence. No deploy/Production calls,
Flutter/DB/migration/ingestion/Daily Sync changes; Owner files preserved.


## 2026-09-25 — Resolver unrelated meta duplicate correction

Owner isolated Production rejection to one unrelated meta/content duplicate.
Minimal synthetic reproduction; parser scopes duplicate rejection while retaining
anchor/identity/article ambiguity protection. Deno62PASS, parity/contracts2PASS;
secret/diff/Wiki PASS. No Flutter/DB/quota changes or Production calls/deploy.
[Evidence and controlled-redeploy handoff](day-9-c-resource-detail.md#scoped-duplicate-attribute-correction--2026-09-25).


## 2026-09-25 — Materials detail presentation cleanup

Owner Production resolver/iPhone question+answer PDF PASS recorded. Shared exam
SEO display formatter, compact source header, grouped subject occurrences and
normal repeated source-action removal; failure fallback preserved. Analyze/full
Flutter795PASS/1skip; focused/responsive/render PASS. No backend/data/ingestion
changes; Owner iOS/untracked preserved. UI device acceptance pending; EOD not closed.
[Current handoff](day-9-c-resource-detail.md#materials-detail-cleanup-and-owner-pdf-acceptance--2026-09-25).


## 2026-09-25 — Owner final Materials title/source/badge corrections

Shared mock/evaluation title shortening across search/detail/saved/recent/material
cards; source label 닷컴; canonical exam_type badges including CSAT 수능. Existing
personal data unchanged. Analyze/focused72/diff/Wiki PASS. Owner UI recheck pending;
no EOD closeout. [Evidence](day-9-c-resource-detail.md#owner-final-title-and-classification-corrections--2026-09-25).


## 2026-09-25 — Saved/recent minimal visual hierarchy

Existing navy/white tokens for compact badges; white card with subtle existing
border and elevation0. Same shared component in both MY lists; no behavior change.
Analyze/focused26PASS (8 responsive cases), diff/Wiki PASS. Device pending.
[Scoped design override](design-system.md#savedrecent-card-hierarchy--owner-override-2026-09-25).


## 2026-09-25 — Saved/recent final badge polish

Owner accepts remaining Materials UI/PDF. Only badge changes: light neutral/navy
outline and canonical exam_type→학력평가/모의평가/수능; safe unknown fallback.
Broad search filter unchanged. Analyze/focused51/diff/Wiki PASS, final badge device
pending. [Handoff](day-9-c-personal-lists.md#final-badge-semantics-and-style--2026-09-25).


## 2026-09-25 — Badge centering and MY density

Even typography leading for outlined badge; MY-only card vertical padding16→8,
horizontal16 unchanged across profile/study/score/materials. Analyze, personal19,
MY render12 (Guest/unset/auth,360/428,1×/2×), diff/Wiki PASS. Existing Materials
Owner PASS retained; new visual spot-check then separate EOD closeout pending.
[Design evidence](design-system.md#badge-centering-and-my-density--2026-09-25).


## 2026-09-25 — End-of-day canonical closeout

Owner closed implementation work after `db55ae1`. **Materials direct PDF is
OWNER DEVICE PASS**: Production resolver returned resolved/pdf and actual iPhone
problem/answer PDFs opened in-app. OAuth local runtime configuration was restored;
the Production DB was not lost. Materials presentation now shares shortened exam
titles across search/detail/saved/recent, uses 레전드스터디 닷컴 source copy,
groups repeated subject occurrences without identity merge, and distinguishes
학력평가/모의평가/수능 badges from canonical metadata. Final badge centering and
MY-card density passed automation but did not satisfy Owner enough to freeze;
further micro-polish is deferred to a future UI session.

Daily Sync Phase1 remains COMPLETE and Phase2 NOT STARTED/OWNER GATED. Multi D-Day,
Home customization and analytics.legendstudy.com remain top-level planned work,
not implementation. Owner established the top-level engineering rule: minimize
cost; prefer the easiest, lightest and most concise viable solution; reuse existing
assets; expand only after real need/failure evidence. Required order is Wiki →
actual code/runtime → reuse → minimum solution → real validation → investigate
only the observed failure boundary. Tool usage should be appropriate rather than
minimized for its own sake; avoid repeated investigation and speculative
over-engineering. Full closeout and canonical device command:
[eod-2026-09-25.md](eod-2026-09-25.md).


### 2026-09-26 — Recent Updates ordering and1710 recognition/HOLD

Recent feed now uses full published_at DESC + existing id DESC across all active
types, leaving search unchanged. Nine observed foreign-language/Hanmun raw labels
recognized without canonical-ID invention.1710 unknown18→0; taxonomy gaps9,
medium/notpublishable; Owner explicitly chose HOLD pending taxonomy approval.
Plan1/1/1/33/67 not applied; accepted26 state unchanged. Flutter analyze and51
focused Flutter tests,181 ingestion +38 focused Python tests PASS. Details and
operator dry-run in [rollout](materials-data-rollout.md#recent-publication-ordering-and-1710-hold--2026-09-26).
Historical current-status sections moved without evidence loss to existing history.
Production write0; no migration,1618,PDF,OAuth or UI redesign.


## 2026-09-27 — Materials Wave1 inventory + minimal writer/parser checkpoint

Inventory complete:1676 sitemap,781 candidate observations,296 source-publication
Wave1 posts (27 published +269 new),485 pre2020; earlier-lastmod895 checked with13
bounded samples. Reused saved observations for implementation/reclassification.
Existing non-exam writer and narrow parser/confidence changes recover all109
false holds and78 writer gaps:217 ready (63 exam/135 essay/14 study/5 columns),52
identity-review posts frozen.229 offline tests, deterministic rerun/keys and
preservation checks PASS. Private preflight unavailable without DB credentials;
read-only SQL prepared, actual insert/no-op/collision counts unknown.1710 accepted
gap unchanged; no recrawl/fabricated body fingerprint. No Production mutation.
D-Day Owner PASS and prior Personalization continuity preserved. Owner authorized
one combined code/Wiki commit/push. [Full gate/evidence](materials-data-rollout.md#wave1-writerparser-extension--2026-09-27).


## 2026-09-27 — Wave1 private Production preflight PASS

Reused authenticated linked Supabase CLI; fully validated217-post/5692-key SQL,
52 frozen posts excluded. Read-only execution: potential inserts5692, no-ops0,
collisions0, inactive0, updates0.1710 active/exam1/occurrences33/resources67;
A1 still lacks trusted body fingerprint. No publication/activation/accepted write.
SQL output/minimal inactive-count fixes and bounded batch recommendation recorded
in [Materials rollout](materials-data-rollout.md#wave1-private-production-preflight--2026-09-27).


## 2026-09-27 — Wave1 four-type Production pilot PASS

Owner-approved1474 exam/1593 essay/1527 study/1478 column published sequentially
through existing controlled writer and activation.31 inserted rows, exact columns/
keys/linkages PASS, no unrelated canonical changes. Anonymous App-equivalent
search/detail/resources PASS; active31, recent1712→1711→1710 unchanged.229 tests
PASS. Remaining213 and frozen52 not published; accepted26/1710 A1 unchanged.
Device PDF/UI check pending; next bounded batch requires new approval. No code
changes. [Pilot evidence](materials-data-rollout.md#wave1-production-publication-pilot--2026-09-27).


## 2026-09-27 — Pilot Owner acceptance and next batch preflight

Owner iPhone exam/general detail, subject grouping and PDF direct-open PASS;
MATERIALS_WAVE1_PILOT_OWNER_DEVICE: PASS, pilot CLOSED. Logged-in Home school-setting
error recorded as separate [open bug](day-7-neis.md#home-school-setting-error--2026-09-27),
no Materials causality claim or fix. Next20 (exam5/essay7/study4/column4),157 resources,
283 potential inserts: private READ ONLY preflight PASS, collisions/inactive/active/
no-ops/updates0.229 tests PASS; Pilot/1710 canonical data and accepted state preserved.
No Production mutation. Remaining213/held52 unchanged; next apply requires approval.
[Exact batch](materials-data-rollout.md#wave1-next-bounded-batch-preparation--2026-09-27).


## 2026-09-27 — Wave1 Batch #1 Production published

Owner-approved20 only: live source/deterministic/scoped private preflight PASS;
existing writer/activation completed283 inserts (source20/content20/exam5/
occurrence60/resource157/quarantine21). Exact canonical and guest search/detail/
resource checks PASS; active51, recent1712→1711→1710. Pilot regression and unrelated
row preservation PASS;229 tests PASS. Remaining193, frozen52, accepted26 unchanged,
1710 A1 pending. No next batch selected. Concurrent personalization commit preserved;
only Materials Wiki closeout changed. [Evidence and STOP gate](materials-data-rollout.md#wave1-bounded-batch-1-production-closeout--2026-09-27).


## 2026-09-27 — Owner device QA follow-up

D-Day48px/24px toggle, confirmed-save router pop/status race guards, existing
CSAT display title, integrated-paper CTA and narrow stable cfile PDF delivery
fixed. Year gaps = DATA_NOT_YET_PUBLISHED (51 active); no DB/schema/publication.
Analyze/focused50 PASS; full848 PASS/1skip/3 baseline-reproduced failures. Owner
retest pending. Concurrent onboarding UX commit preserved. [QA evidence](owner-device-qa-2026-09-27.md).


## 2026-09-27 — Owner QA follow-up and preserved fixes

Preserved D-Day/title/CTA/save/cfile fixes; removed school NEIS footer only.
부산대1593 guidebook label corrected, signed PDF confirmed; existing other-kind
resolver contract still requires a separately approved backend extension.
Owner device PASS scope and72 focused/analyze PASS, full850/skip1/known3 failures
recorded in [QA evidence](owner-device-qa-2026-09-27.md). No Production mutation.


## 2026-09-27 — Exam full-set read-only canonical audit

185 observed exam posts/138 reviewed identities, not a full historical crawl.
Remaining57:30 full-set candidates/27 review; active33:15 full/2 partial/16 review.
1474→1431 reveals nominal/administered-month parser mismatch and52-HOLD boundary;
1447→1404 is a pre2020 sibling. Both active partials have recent-view references.
[Audit](exam-canonical-audit-2026-09-27.md), [policy](exam-full-set-canonical-policy.md),
offline reproducibility6 tests PASS. No Production/schema/accepted-state mutation,
next batch selection,52 release or1710 A1. Owner review is the next gate.


## 2026-09-27 — Materials Exam Canonical Phase3

Independent official coverage registry59 (verified55/partial3/unverified1), pure
offline lookup/classifier adapter and57-post rerun:22 FULL_SET/0 partial/35 REVIEW.
1431 coverage FULL_SET but52-HOLD;1474 confirmed subset;1447/1404 remain REVIEW.
Source-calendar conflicts stay review, no identity rewrites. Focused40 + prior33,
ingestion190 and available Python suite384 PASS;25 native PostgreSQL NOT_RUN.
No Production/writer/accepted-state/UI changes or next batch.
[Evidence, limitations and Owner gates](exam-canonical-audit-phase3-2026-09-27.md).

## 2026-09-27 — SKKU Essay Evidence Package v1

Owner closed RQ-001/002 with existing roles unchanged; three-university Pilot PASS.
READ ONLY scoped Production inventory; one SKKU2025 humanities1 PDF reused for
3-question private JSON+graph,21 official items,21,152 chars, exact source hashes/
locators and shared-passage references. No AI content/execution or DB/schema change.
Deterministic generator/contract/metadata manifest;17 new+32 regression tests PASS.
Owner iOS/accepted-state preserved. [Canonical handoff](essay-lab-evidence-package-v1.md);
Owner/ChatGPT package review then separate prototype gate.

## 2026-09-27 — 2010+ discovery and two-university Essay evaluation preparation

Shared repository policy hides pre2010 exams from ordinary search/Home only;
archive/history and non-exams preserved. Applied Sookmyung1/1/7 + Hanyang1/1/6
canonical rows with existing writer; Production5/21/134. Public read/RLS denial/
unrelated fingerprints PASS. Sookmyung official respondent1-1 image blind READY;
Hanyang example answer remains example, respondent source supplement required.
Private deterministic packages, separate ground truth; no AI evaluation/schema/UI.
[Next gate and review queue](essay-lab-evaluation-pilot-2025.md). Flutter41 + Python42,
public read/analyze PASS; Owner iOS/accepted-state and SKKU preserved.

## 2026-09-28 — Sookmyung single blind Evaluation Run A

Existing blind JSON/images reused; gpt-6-astra high via authenticated CLI, one run,
no tools. Original output hash frozen before ground-truth reveal. Execution PASS;
benchmark PARTIAL: substantive/rubric-based strengths and improvements, but E10
same omission repeated5/7 criterion sections. No invented score/criterion detected.
Private raw output retained; sanitized v1 receipt/scorecard committed.16 checks PASS;
no Production/schema/UI/other-university work. [First result and next Owner gate](essay-lab-evaluation-pilot-2025.md#2026-09-28--sookmyung-run-a-frozen-first-benchmark).


## 2026-09-28 — Hanyang recheck and official-source policy

After frozen Sookmyung Run A, rechecked1660 all10 PDFs/105pages (22 exam pages visual;
83 guide pages text + embedded-image pages visual). No verified2025 respondent answer
found; REVIEW, not global NONE.1659 metadata refers2024 exams/2025 competition.
No invented mapping/fixture, Production write or AI rerun. Existing official_source_url
supports Owner attribution/delivery separation; rights review before full release.
[Scope and follow-up](essay-lab-evaluation-pilot-2025.md#2026-09-28--hanyang-bounded-recheck--owner-official-source-decision).


## 2026-09-28 — Hanyang2024 v1.1 source blocker

Owner7 PDFs matched existing resources. Afternoon1-named answer contains business
answer images (2 exact image hashes), so no blind run/Production mapping. Official
afternoon1/2 questions binary-matched. Contract v1.1 prepared; Korean learner tone
and deduplication documented.48 focused tests PASS. Business remains REVIEW for
official answer provenance; Sookmyung frozen output unchanged.
[Evidence and next gate](essay-lab-hanyang-2024-benchmark.md).

## 2026-09-28 — Hanyang2024 afternoon2 v1.1 frozen benchmark

- Official guide establishes selected handwritten answer PDF2 provenance and criteria.
- [One Run A](essay-lab-hanyang-2024-afternoon2-run-a.md): execution PASS / benchmark
  PARTIAL; final weakness dedup PASS, level/teacher balance remains review.
- Contract unchanged; output frozen before reveal. No rerun/DB/schema/resource creation.
  H24-R01 preserved/stopped, business and Hanyang2025 REVIEW; Owner review next.

## 2026-09-28 — Two independent rewrite samples frozen

- [Rewrite Pilot](essay-lab-rewrite-pilot-v1.md): Hanyang1158 chars/PARTIAL and
  Sookmyung310 chars/PASS;1 generation each,0 evaluation reruns.
- All four confirmed improvements reflected; Hanyang adds one unsupported policy
  stance. Preserve first outputs. Product design CONDITIONAL, Owner comparison next.
- Full original/generated text private only; no DB/schema/UI changes.

## 2026-09-28 — Essay LAB Productization Phase 1 review package

Production catalog read-only:24 existing tables, shared profiles/auth identity, no proposed-name
collision. [Product spec](essay-lab-product-v1.md) and [Student architecture](student-analytics-data-architecture.md)
recommend19 new tables in2 review-only SQL drafts with RLS; existing tables unchanged. v1.2
adds stance preservation/minimal editing without AI execution.15 cases:12 supported by design,
3 partial (external erasure, common competencies, future School authorization). SQL/PLpgSQL
parse,37 FK/static RLS reviews,15 negative/positive tests, Wiki/diff/scoped-secret checks PASS. Runtime DB tests
NOT_RUN: no local PostgreSQL server. Owner review next; no migration apply/UI/payment/seed.

## 2026-09-28 — Essay Final Schema Review: history first

[Final review](essay-lab-final-schema-review.md) recommends KEEP19, no merges or removals.
Preserve issue observations/provider retries/zero-charge decisions; add immutable terms and
terminal telemetry guards, same-attempt request/posting dedupe, stage-view dedupe, explicit
progress predecessor and safe erasure detachment.12 read-only history queries prepared;30 static
tests PASS. Disposable PostgreSQL runner prepared, NOT_RUN (no local server/Docker daemon);
real RPC and shared-identity E2E remain rollout gates. No Production/UI/AI/migration promotion.

## 2026-09-28 — Essay Phase2A actual PostgreSQL runtime PASS

[Runtime report](essay-lab-runtime-validation.md): disposable PostgreSQL17.11,77 named checks,
12 history queries,5 actual guard refusals (including16.15),30 static tests PASS. KEEP19.
Fixed PL/pgSQL current_time name collision only; preserved constraints/RLS/immutability.
Two-connection races: duplicate logical evaluation1/consume1; last credit winner1/loser1/balance0.
Both disposable servers stopped. Production never connected/applied; actual endpoints/JWT and
App/LAB shared identity remain gates. No UI/AI/payment/migration promotion; Owner files preserved.

## 2026-09-28 — Essay Phase2B server boundaries / real local Supabase

[Server report](essay-lab-server-transactions.md):12 review RPCs; KEEP19 with4 additive identity/lease
columns.77 existing +55 operation checks,37 actual Auth JWT/PostgREST checks,5 guard/36 static tests PASS.
Concurrent included/last-credit claims, stale-worker fencing, rollback and bounded refunds verified.
Shared backend static PASS; provider E2E/real worker deployment/privacy gates remain. No Production,
UI, AI, payment or migration promotion. Owner iOS files preserved.

## 2026-09-28 — Essay Phase2C shared identity diagnostic preparation

[Identity gate](essay-lab-shared-identity.md): static backend PASS; Apple/Google historical Owner
PASS retained. Opt-in App + LAB browser read-only salted-digest harness prepared, no UUID/token output.
No phone connected, so Kakao/email fresh E2E and device install NOT_RUN; rollout BLOCKED. No Production
request/mutation, migration, LAB deploy or product UI. Owner device connection/login is next.

## 2026-09-28 — Owner Kakao shared identity acceptance

Owner directly confirmed equal actual Supabase auth.users.id after same Kakao account login in
App and LAB. [Phase2C](essay-lab-shared-identity.md): shared identity/identity rollout gate PASS;
Apple/Google historical PASS preserved, Email NOT_RUN is not a Migration Gate blocker. No repeat
login/build/SQL, identifiers stored, or Production changes. Other rollout gates remain separate.

## 2026-09-28 — Essay migration promotion approved / NOT APPLIED

[Formal package](essay-lab-migration-promotion.md):3 ordered migrations, KEEP19+4 columns/12 RPCs,
review AST MATCH (status comments only). Promoted-file77+55 regressions PASS; separate clean apply
proves47 object definitions, empty19 new tables, grants/orphans and canonical fixture preservation.
42 static tests PASS; read-only preflight/post-validation prepared. No Production connection/apply,
Owner SQL, seed/UI/AI or identity retest. Next package review → separate Production preflight approval.

## 2026-09-28 — Essay Workspace UI Phase 1

- Existing LAB → university/exam/question → writing → first result → rewrite → changes → optional example, native Flutter fixture-only implementation.
- Canonical [UI/UX](essay-lab-ui-ux-v1.md) restored; real Flutter desktop/mobile captures, CAS/conflict/failure and accessibility checks. No DB/RPC/migration/AI/real student writes.
- Owner visual review next; existing iOS files preserved. Full validation detail in canonical UI document.

## 2026-09-28 — Essay result visual polish

- Result-only hierarchy: title/status/right-side stars, diagnostic ▶; comparison stars/status/reason separated, four change summaries stay plain.
- 360/1120px, 1x/2x:20 widget tests + analyze PASS; four [Flutter review captures](essay-lab-ui-ux-v1.md#owner-visual-polish--2026-09-28). Writing/Rewrite/IA/backend unchanged; Owner visual review then STOP.

## 2026-09-28 — Essay visual polish 2

- Result-only high-contrast warm-white reading surface, compact PC criterion/status/stars, restrained semantic headings and lightweight change blocks.
- 1440/360px and 200%:20 widget tests + analyze PASS; four latest captures in [canonical UI](essay-lab-ui-ux-v1.md#owner-visual-polish-2--2026-09-28). No functionality/backend/DB changes; Owner review then STOP.

## 2026-09-28 — Essay result overview

- First/second result top four-group summary selects max2 existing items without AI inference; explicit resolution only, full details preserved. Desktop2×2/mobile1-column.
- 21 widget + analyze PASS; [mapping and captures](essay-lab-ui-ux-v1.md#result-overview--2026-09-28). No backend/data-contract change.

## 2026-09-28 — Final Essay result polish

- Summary: existing first item with deterministic ending shortening; full detail retained. Compact10px PC row, duplicate second-result blocks removed, unresolved evidence neutral.
- 22 widget/analyze PASS; [final captures](essay-lab-ui-ux-v1.md#final-result-polish--2026-09-28). No evaluation data/backend change.

## 2026-09-28 — Essay sentence review

- Added typed bounded own-answer quote validation and expandable 문장 다듬기; no synthetic critique of entered answers.
- [Storage reuse / v1.2 output proposal](essay-lab-sentence-review.md): history reusable, structured span/category/example persistence missing. No SQL/RPC/AI execution. Related27 Flutter + analyze PASS.


## 2026-09-29 — Essay scaffolding contract Phase1

- Canonicalized criterion-led progression and previous-core review; preserved v1.2, Pilot and sentence UI.
- [1.3 review / one-column proposal / next runtime gates](essay-lab-sentence-review.md): KEEP19, typed own-answer observations separate from official evidence. 19 offline review tests + Wiki/diff checks PASS; no Production/AI/student-data operations.


## 2026-09-29 — Scaffolding persistence implementation

- KEEP19 +1 nullable observation column, frozen previous-core snapshot and version-dispatched1.3 adapter; v1.2 path preserved.
- [Isolated runtime/JWT matrix](essay-lab-scaffolding-persistence.md):80/79 PASS; native77/55 and JWT37 regression PASS, static55/27, Flutter27/analyze PASS; no Production/AI/student data. Existing submit NULL/rounding issue remains OPEN after out-of-scope auto-review rejection; fixtures use explicit0 active seconds.

## 2026-09-29 — Essay submit timing forward correction

Owner separately authorized NULL/floor correction; accepted Scaffolding preserved.
[Exact scope and isolated validation](essay-lab-submit-timing-correction.md).
Existing CHECK/history/migrations unchanged; Production/AI/real student data NO.

## 2026-09-29 — Scaffolding and submit correction Production deployment

Owner-authorized00100/00200 normal migration push once; preflight/dry-run PASS.
[Read-only post-apply](essay-lab-scaffolding-production-apply.md):100 checks PASS,
ledger19/pending0, KEEP19, unchanged canonical fingerprints/security, Product rows0.
AI/student traffic disabled; next separately approved Scaffolding AI Pilot.

## 2026-09-29 — Authorized Scaffolding AI Pilot1.3 Run A

Exactly Sookmyung1 + Hanyang1 frozen; no retry, prior judgment/quality labels excluded.
[Review](essay-lab-scaffolding-ai-pilot-1-3-run-a.md): quotes6/6 PASS, core2/3,
sentences2/4, both quality PARTIAL. Private full report; transport/report-field gap disclosed.
Production DB/AI/student traffic unchanged. Owner review before any second-attempt run.

## 2026-09-29 — Long-term history strategy clarification

Extended the [existing canonical strategy](longitudinal-learning-admissions-data-strategy.md):
Learning/Decision/Outcome, target vs application, timestamped result history, progressive value,
shared B2C/B2B identity/model and derived analytics. AGENTS/seven-question review and domain
links updated. Wiki-only; no DB/migration/Production/UI/AI/Pilot artifact changes.

## 2026-09-30 — L2-B two-model bake-off preparation

[Preparation](essay-lab-model-bakeoff-l2-b.md): GPT-5.6 Sol/Claude Sonnet5.5 transports,
unchanged1.3 schema/parser, two private frozen packages with equal image/text inputs,
SQL-validated Pilot policy hashes, human rubric, four-call Round1 + future two-call Round2.
Offline47/static105 and isolated native802 fencing/regression checks PASS. No real AI/Production,
DB/RPC/migration/default change, credentials or new source collection. Execution awaits
separate approval; historical artifacts and parallel Owner files preserved.

## 2026-10-03 — PAYMENT-E2E-PREP-1

Reconciled provider-neutral payment candidate3b3b869/hash77b460bf…; original60 retained,
67 current checks + Credit84/HQP102/Math131+37+63 PASS. Fresh24-file TEST bootstrap
non-superuser install/rollback/failure PASS; gateway crypto remains Hosted gate.
[Owner TEST package](../supabase/verification/payments/hosted-test/README.md).
External configuration and Production writes0; merchant E2E not run.

### 2026-10-04 — PAYMENT-PRODUCTION-READINESS-1

Prepared [read-only Production audit and exact candidate package](../supabase/verification/payments/production/README.md);23 versions, ADR/Payment absent, no purchased grants. Payment81 + unchanged Credit/Essay/HQP/Math regressions PASS. TEST E2E remains COMPLETE; LIVE readiness BLOCKED by documented internal gates, separately from Toss approval. No migration SQL changed, Production writes/provider calls/main merges0.

- 2026-10-04 PAYMENT-PRODUCTION-IMPLEMENTATION-1: additive runtime read/support RPC, APP/LAB canonical balance, 5→4→4→3 integration and refund preview. Payment117/Essay84+7/HQP102/Math131+37+63 PASS. Native payment/Essay64 PASS+1 opt-in skip; full APP927 PASS/2 skips/5 failures reproduce unchanged baseline (materials/discovery, not payment). Production apply/LIVE calls/deploy/main merge0. Three-file Owner review package; see payment-app-foundation.

## 2026-10-07 — APP-FINAL-STORE-RC-1

Base73a2a35; Owner967~2 retained. Fresh analyze and unsigned AAB/iOS release PASS.
Fixed stale SDK wrapper3.47.5→approved3.47.6. Standard Android build regenerates release
registrant; --no-pub failed with dev-only integration_test. No Dart/dependency changes.
[RC report/checklist](final-store-rc-1.md) records signing, final defines, device/Store/policy
gates. Logos deferred; Production/Toss/Store writes0.

### Final release defines confirmed

Owner resolves both define P1s: deletion + essay writes + evaluation true. Added shared
Store build entrypoint preserving all other production values, and Android existing
upload-key properties binding. No feature-code change or key creation. Merge/override/
mode0600 cleanup tests PASS. Signing remains Owner action; focused device smoke includes
native essay save/evaluation entry and synthetic deletion request→cancel.


## 2026-10-09 — Integrated backend candidate

See [account/data follow-up](integrated-account-data-2026-10-09.md). Profile gate,
owner recheck, Google error classification and publication-date fallback updated.
No APP UI/Production migration change; Flutter verification blocked, RC not merged.

## 2026-10-08 — Shared MY foundation candidate

LAB school 3c432cd deployed and Owner verified auto-student/optional grade/save/reload.
New additive Application/event, Study summary and Student360/Essay read candidates
pass local SQL and PostgreSQL17 non-superuser/concurrency boundaries. Target unique
replacement remains Owner §74-held; Flutter SDK/network gate means APP regression
is NOT_RUN. No Production activation or Payment/deletion runtime modification.
See [contract, evidence and constraints](my-shared-foundation.md).


## 2026-10-08 — Shared MY foundation Production activation

Owner applied006–008 from APP35ab994. Postflight8 function definitions/grants and
2 tables RLS/direct-DML denial match; existing deletion cascade retained.
LAB507ed7b deployed; anonymous read RPC denial verified live, authenticated runtime
pending. Target005 remains held, no APP binary release or Flutter pass claimed.
See [activation evidence](my-shared-foundation.md#production-activation-postflight--2026-10-08).


## 2026-10-08 — Admin directory and Essay mixed-mode candidates

Owner execution update permits next foundation with predecessor authenticated E2E
pending and005 HELD. Directory009 adds paginated operator-only current member reads
and a2-entry verified NEIS display cache, preserving existing detail/Student360.
Essay current inventory/gap report plus offline typed planning contract; no new
Essay schema/runtime/provider or APP client changes.
See [directory](admin-member-directory.md) and [Essay analysis](essay-mixed-mode-foundation.md).


## 2026-10-08 — Admin directory009 Production activation

Owner applied009 and verified exact RPC hash/owner/ACL/empty search_path, private cache RLS/direct CRUD denial and both NEIS school names. LAB e7810c2 deployed as9e2dc6f2-af55-4210-9953-e64a092ae11a; live new bundle and anonymous gate verified. Follow-up b1ad6d1 corrects only search introduction. Actual anonymous RPC401/42501; authenticated operator acceptance pending. [Contract](admin-member-directory.md). No005/Essay runtime/Payment/Signup change.


## 2026-10-08 — Owner Admin acceptance and ordinal follow-up

Owner reports all requested directory/runtime/denial checks PASS, then requests row numbers. LAB bfc20c0 adds server-offset-based ordinals; first1/next26 assertions pass. Existing columns/permissions unchanged; concurrent brand0847170 preserved.14 focused tests, lint/typecheck/boundary/static build/browser8 PASS. No migration needed. Production ordinal deployment0494a6f8-c82d-40af-8722-f59f2f519d43 succeeded. Final merged LAB suite539 PASS.

### 2026-10-09 — Essay activation, canonical component persistence candidate

Existing access re-audit confirms Owner-local SQL/CLI path is not available in cloud;
management APIs reject unauthenticated access, Actions workflows0. New component
claim/finalize/read candidate reuses existing parent/ledger:38 isolated PG checks.
LAB bridge/history read preserves closed activation, durable checkpoint and account scope.
Real provider/authenticated E2E blocked; no Production DB write. Full evidence and
remaining content/access gates in [activation](essay-runtime-activation-2026-10-09.md).

## 2026-10-09 — Production integration (PARTIAL)

Integrated latest Claude Release/IAP + Codex backend/runtime. Production materials7/78;
IAP migration20261009000200 + verifierv1 JWT=true applied but activationOFF, grants0.
Flutter analyze/Android debug PASS, failed regression policy fixtures corrected and
rerun. Real Math/Store/device acceptance blocked/unverified. Exact evidence, authority,
preservation and one-batch Owner settings: [integration](production-integration-2026-10-09.md).

## 2026-10-09 — Shared evaluation growth UX

Extended native shared History with canonical structured reports, answer evidence,
Humanities level stars, qualitative Math rubric and explicitly pinned initial/rewrite
comparison. WEB uses the same byte-identical fixture contract. 21 focused Flutter
unit/widget checks pass, including Android/iOS layout simulation at 360px and 200%
text; focused analyze and Wiki handoff pass. Physical-device/store release and native
TTS are not verified. No new AI evaluation, Credit event, migration or public switch.
[Contract and limitations](essay-lab-product-v1.md#2026-10-09--evaluation-and-growth-display-implementation).


## 2026-10-10 — Local APP branch integration COMPLETE

Separate `codex/local-app-integration` worktree; base8e89dfc → essayb0facde →
loginc11fc84, no conflicts. Preserved original checkout/untracked files and all
Backend/Payment/Ledger/IAP implementations. Reproduced4 baseline policy-test failures,
updated stale expectations only, added actual-router Guest/History guard regression.
Flutter3.47.6 analyze PASS, final1015 PASS/2 existing opt-in skips/0 failures;
Android debug/iOS simulator builds PASS. No APP main merge/Store/Production action.
[Complete evidence and next gates](production-integration-2026-10-09.md#local-app-branch-integration--2026-10-10).

## 2026-10-10 — Quality traceability refinement

School/student state saves and Profile refresh corrected; MY canonical aspirations +
conditional application summary added; shared top-up visual padding reduced with48dp
touch area. Existing animation/Reduce Motion verified; school animation never existed.
Analyze PASS/full1034 tests2 skips; WEB180 contract tests/build PASS. No device use.
Admin8 records/4 pairs read-only audited; complete pseudonym/exam grouping requires
Owner-approved read projection extension. Public HOLD, no Provider/Credit/DB changes.
[Evidence](essay-runtime-activation-2026-10-09.md#quality-traceability-refinement--2026-10-10).

## 2026-10-10 — Admin Quality metadata candidate

Owner-approved bounded RPC extension + LAB grouping implemented. Canonical migration
20261010134235 and exact rollback prepared;34 isolated SQL checks PASS. Read-only
production8/1 pseudonym/4 roots/4 pairs/0 invalid links; unverified exam labels NULL.
WEB full963 + final78 related checks/typecheck/lint/build PASS. No APP UI/device work.
Final Owner apply approval is required; production unchanged/public HOLD.
[Review packet](../supabase/verification/quality_metadata/README.md).

## 2026-10-10 — Manus Essay overnight V2

Reused12 hash-verified source files and prior QA/evidence packages.53/50/101 links
validated;052 future notice held. Local LAB university/year exploration and import
validators implemented;10 Python/13 WEB tests, typecheck/lint/build PASS. Production
changes0, public HOLD, no devices/Provider/Credit. Separate Wiki PR; PR#1 untouched.
[Detailed handoff](essay-lab-manus-handoff-20261010.md).

## 2026-10-11 — Catalog/detail UX and Owner22 policy

Reused52 Master rows/10 Manus research records;42 universities/49 offerings preserved.
Cards/detail IA, scoped facts, official sources, disabled service states implemented.
Owner22/GroupA4/B18 fixed; original30 retained. Unknown statistics not ranked.
WEB1022 tests/Python5/lint/types/build PASS; responsive/live deployment evidence in
[existing task record](essay-full-service-implementation-20261011.md). No DB/Credit writes.

## 2026-10-11 — Owner Catalog visual fidelity

Official logos41/42, region/type pills, icon status rows, compact black CTA and
search affordance now match the supplied visual structure. Sogang uses temporary
monogram.114 WEB files/1026 tests +Python5 PASS; six widths/200% checked.
[Policy/reference](roadmap-essay-lab.md#catalog-visual-reference--owner-override-oct11);
[deployment evidence](essay-full-service-implementation-20261011.md). HOLD unchanged.

## 2026-10-11 — Catalog sorting correction

Default22 priority/Seoul/future groups; Kangnam/Eulji last; all42/49 preserved.
Unknown2027 statistics stay unknown; global applicant/rate/name options provided.
1034 WEB tests PASS/1 optional skip, lint/types/build/audits PASS; six widths and
200% text checked. No Math/Credit/History/GATE change.
[Policy](roadmap-essay-lab.md#catalog-sorting-correction--owner-override-oct11);
[release evidence](essay-full-service-implementation-20261011.md).

## 2026-10-11 — Demand research linkage and Owner fallback

Recovered44-row applicant workbook, all officially unverified. Joined existing42 IDs,
kept Korea Sejong/Yonsei Mirae separate, no aggregation or invented statistics.
Owner22 order now applies to unknowns: Gachon/Cau/SKKU.117 WEB files/1041 PASS,
1 optional skip; lint/types/build/audits PASS. No DB/Credit/runtime activation.
[Policy/source](roadmap-essay-lab.md#demand-data-integration--owner-correction-oct11);
[release evidence](essay-full-service-implementation-20261011.md).

- 2026-10-12: Shared21-university source Catalog Native selection/drafts and photo-first input; existing Math upload/extract/confirmation reused.75 tests PASS/1SKIP, analyze/builds PASS. Actual Provider/exam Credit/shared Draft/QA remain PARTIAL; no DB/Credit mutation.

- 2026-10-12 overnight: Added unmounted exam-unit SQL/ReviewedRuntimeWorker candidate, Native/Web canonical request/hash alignment. Local PG17 concurrency/atomicity/rollback12 scenarios PASS; synthetic Provider tests only. Runtime authorization, journal/lease, History/QA/erasure and source authority remain development gaps; no Production DB/Credit change.

- 2026-10-13: Universal Essay continuation PARTIAL. Approved private Registry read RPC applied/verified76/234; common accepted-source bindings,21-university role candidates, ordered multi-photo drafts and child recovery implemented. Related tests/WEB+APP builds passed. No real Provider/Credit E2E; server Draft/exam History/QA and production runtime remain development gaps. See existing full-service page.

## 2026-10-13 — Durable exam / Secret continuation

Existing reviewed Worker and journal connected for persistent exam recovery; local
PG Ledger lost-response retry/initial1/rewrite0 PASS. WEB worker configuration
preflight added. Production read76/234/unpublished234; API role membership absent.
Corrected Owner Secret runbook. No DB/operating Credit/Provider call; service PARTIAL.

- 2026-10-13: Hanyang reviewed-material adapter added with exact exam/source/version/rights checks;3 tests PASS. Actual private review draft saved via WEB. Provider RPC/auth and mounted evaluation remain incomplete; public HOLD.


### Oct13 Owner-reviewed Package v12 — service PARTIAL

Actual DB revision12 VERIFIED/approval_requested=true; package version12,17
verified mappings, digest978b4c6f07432b75055eff63baa415bb9061adf2b5ebbeb17c95dbecce323543
recomputed valid. runtime_ready=false, rights_status empty. Package is durably
stored, not runtime activation. Current UI approval label does not represent a
separate implemented approval endpoint.

Material host loader now consumes existing canonical registration manifest and
version-pinned package, reports content/rights blockers and returns HostedQuestion
bindings for existing RuntimeHost only when content is usable. No new engine.
Actual v12 binds0: original question text classified intent, new question empty
and points to criteria PDF6. Owner asked whether to correct just these mappings;
no review edits or approvals performed. Empty optional model-answer/image mappings
are not required content. Document Provider rights both absent.

Six local adapter tests PASS. No actual Provider/Credit E2E. Existing production
role/telemetry/policy/host/exam Credit/History deployment gaps remain. No DB or
Rights changes. Public HOLD. Private package export and preflight are outside Git.


## Oct13 final review and Package v16

Owner completed revision15 VERIFIED/all16 mappings. Generated Package16 via
existing admin UI; exact question binding succeeds (13 Runtime evidence/5criteria).
Package digest09b50772b37f69ec7544a752ba88f5cde6c8de555ab17339a13eb6ef4fdcf106.
No PDF reanalysis/review repetition. Provider rights absent; processing remains held.
Added narrow current-package Worker read candidate and fetch→existing RuntimeHost
loader. Local PG ACL/integrity/rights/rollback PASS;7 adapter tests PASS. No new
operating SQL, Provider or Credit transaction. Role/telemetry/host/exam settlement
remain unresolved operating integration. Candidate README gives impact/rollback.


Oct13 Owner-approved Package read RPC applied:20261013115731. Worker-only
EXECUTE verified, anon/authenticated denied, role membership remains false.
Registry234 intact; no Provider/Credit call. Worker JWT E2E still blocked by
existing authentication membership and missing source transmission approval.


## Oct13 problem viewer Owner policy update — PARTIAL

WEB uses existing PDF renderer in a separate PC window, new-tab attempt if blocked,
mobile full-screen dialog with close; answer component remains mounted. Native
uses existing pdfrx in a full-screen route with close, retaining underlying writer
and image state. No WebView or download/print/share controls added. Existing
student_question hash/rights gate retained; no private source exposed.
Native analyze and3 related tests PASS; no new Android/iOS build yet. WEB2 launch
tests/typecheck/lint PASS; real mobile browser modal/close/Draft retained in local
error-state fixture. PC popup not observable in IAB, actual authorized PDF asset
not available; do not claim full visual QA. No change to evaluation/Credit.
Hanyang Package16 remains correctly bound; Provider rights, Worker authentication,
telemetry/policy/host/settlement E2E outstanding. Public HOLD.

## 2026-10-14 — Operating essay API continuation (PARTIAL)

Added shared gated WEB/Native submit and rewrite route, DB worker-only exam API
candidate, lease fencing, existing Ledger settlement, owner History and approved
result adapters. Real local PG + fake Provider composition passed; no real Provider
or operating Credit transaction. Worker role-only migration reviewed/local verified;
Owner approval pending. See essay-runtime-completion.md and candidate README for
precise limitations. No PDF/admin UX changes, public activation or DB apply.

## Oct14 approved Worker role switching applied

Owner approved existing Worker role switching only. Migration20261014020622
applied; repository file renamed from proposal20261014011329 to match actual
Supabase history. SET=true/INHERIT=false/ADMIN=false; no student/anon Worker
membership or worker→executor membership. Worker remains NOLOGIN/NOSUPERUSER/
NOBYPASSRLS. Read-only rollback transaction authenticator→essay_worker and existing
Registry RPC returned234 questions. Fresh Cloudflare JWT HTTP E2E not verified.
No Secret access, Provider/Credit transaction, activation, other grants or API SQL
apply. Broader Runtime/Provider/exam API/E2E blockers remain as recorded above.

- Oct14: Owner approved disabled exam API installation. Migration tool twice returned invalid/expired requestState; postflight confirms no schema/RPC installed, Registry234 and Math/account definitions unchanged. No Provider/Credit calls. Approval retained; application pending.

- Oct14: Owner SQL Editor installation verified (5 RPC body hashes, RLS/ACL, zero runs/billing, null policies, Registry234, unchanged Math/account functions). Historical Package reader candidate locally tested; not deployed. Provider/Credit E2E pending.

- Oct14 host P0: confirmed Pages lacks host origin/binding/token; Registry JWT retained. Existing runtime admission-only execution guard implemented,13 local tests PASS. Host reuse question pending; exact configuration runbook added. Operating host/provider/Credit not exercised.

- Oct14 Owner A: no Linux host; shared evaluator async I/O, Cloudflare consumer entry and Supabase checkpoint candidate implemented. Local DB race/replay/credit/history/erasure +16 unit checks and workerd startup PASS. Operating settings/DB/provider unchanged; review service/deployment/policy/E2E pending.

- Cloudflare local queue smoke: fixture Auth/consumer, HTTP202 → queue1/1 ACK; native send/handler context compatibility fixed. No Provider/Credit or operating connection claim.

- Oct14 Owner approvals: checkpoint20261014044957 applied/ACL+Registry234 verified;
  Cloudflare scopes verified, private Worker/Queues deployed OFF. Owner JWT not
  retained; actual Legacy HS256 still-used screen verified and hidden-input mint/
  read-only validation helper prepared. No key rotation/Provider/Credit.

- Pages197c1ef5 source da479da deployed with private Worker service binding; build PASS, Hanyang200/public submit503 HOLD. Owner Secret entry pending; no actual authenticated host/Provider E2E claim.

- Oct14: HOLD-only private connection probe added to existing Cloudflare entry: fixed Registry/Package/policy reads and nonce-only Queue ACK; no runtime/Provider/Ledger path. Two queue boundary checks PASS; operating verification pending.

- Oct14 operating postflight: LAB/Worker Registry234 + service/user Auth PASS; Queue no-op ACK. Package rights and exam policy block evaluation; reviewer/provider bindings missing. Runs0/checkpoints0, Provider/Credit NOT_RUN, HOLD. See tool/cloudflare_essay/README.md.

### Oct14 Hanyang rights approval and independent review — PARTIAL

Owner confirmed OpenAI transmission permission for Hanyang2024 admission humanities
afternoon2 Packagev16's two PDFs, evaluation and independent review only. No operating
DB change or Provider/Credit call was performed. Prepared rights-only v17 candidate
with exact-exam/model policy, content/version guards and non-destructive rollback.
Local PostgreSQL17 non-superuser apply/content-preservation/repeat/rollback PASS.
Separate semantic review request reuses Responses and existing SignedReview; evidence,
usage and receipt use existing checkpoints. Five synthetic semantic/runtime checks
PASS, async parity and queue boundary checks PASS; local Cloudflare workerd startup
PASS after staging module fix. Not deployed; operating E2E NOT_RUN.
Next: Owner approval of candidate SQL, Owner Provider/review-signing Secrets, disabled
Worker deployment/configuration, then separately scoped actual Provider/Credit E2E.
No Math, Payment/IAP, Registry IDs, evaluation prompt/schema or approved UX changes.

### Oct14 Hanyang policy applied; Worker remains OFF

Owner approved rights/model-policy DB scope. Applied migration
`20261014064346_essay_hanyang_reviewed_execution_policy`. Package17 hash
`40ef4e7bbe5295facf146946b7f1924f086ff6e540108a3def8efb22e37ba4ae` verified;
v16 retained and all question/evaluation content unchanged. Existing Worker-role
Package RPC and exam preflight PASS, Registry234, private function ACLs unchanged,
runs0/checkpoints0. No Provider/Credit transaction.
Deployed existing independent-review connection to the same Worker, version
`f27efa26-42ef-4102-ad87-3d048d4363d6`; execution false, Pages unset/off, existing
Secrets preserved. Non-secret model/reviewer bindings now configured.
Owner action: Worker Secrets ESSAY_PROVIDER_KEY and ESSAY_REVIEW_VERIFY_KEYS only;
exact dashboard path and hidden clipboard generation instructions provided. No JWT
reset, no new infrastructure. After settings: safe admission validation, then separate
limited Provider/Credit E2E approval. Actual E2E NOT_RUN; overall PARTIAL/public HOLD.

### Oct14 Provider/review Secrets — operating preflight PASS

Owner entered ESSAY_PROVIDER_KEY and ESSAY_REVIEW_VERIFY_KEYS. Cloudflare metadata
confirms both secret_text; values were never read/output. Existing HOLD-only diagnostic
now reuses the actual exam-admission method (preflight RPC, exact Package converter,
ReviewedRuntimeWorker.authorize, reviewer signing/verification key identity). No
Provider evaluate, submission, reserve or finalize method runs in this check.
Operating browser result: HTTP200, no missing bindings, ready=true, Package17 digest
40ef4e7bbe5295facf146946b7f1924f086ff6e540108a3def8efb22e37ba4ae, question_count1,
model gpt-5.6-sol, review_key_binding PASS, provider_called=false. Credit visible11;
DB runs0/checkpoints0. Worker version c6e89ab9-7248-40c9-ac21-b5acd88158c4, execution
false. Local boundary3 + semantic5 PASS (synthetic only).
This validates key wiring and evaluation configuration, NOT OpenAI key validity,
model access, live model quality, signed live review or charged/free E2E. Actual
Provider/Credit remain NOT_RUN; public HOLD. Next is separately approved bounded
initial evaluation + free reevaluation on the existing allowlisted account. No more
Secret input is currently needed. Screenshot local /private/tmp/essay-runtime-admission-pass.png.

### Oct14 first paid E2E — operating WEB PASS; overall service PARTIAL

Owner approved one initial submission, at most2 Provider calls/$2, 1Credit and same-run
recovery. review@legendstudy.com submitted one 1152-character QA-generated text answer
for Hanyang2024 admission humanities afternoon2, Package17, question
4cbe8b69-2ccc-5c4e-9e77-0644f90e2cde. Package digest:
40ef4e7bbe5295facf146946b7f1924f086ff6e540108a3def8efb22e37ba4ae.
Run5b636cda-9915-42e1-b209-9934c7c0fcb1 completed at2026-10-14T08:30:54.827523Z
(17:30:54KST), submitted08:29:19Z. No schema/RLS/Registry change.

Actual OpenAI requests2: evaluator12934 input/2552 output tokens,31954ms;
independent review12546 input/3984 output tokens,52044ms. All8 independent checks
passed; signed review, reviewed output and final checkpoints persisted. No retry or
recovery transaction was required. Price-based estimate$0.23264 using input$4/output$20
per million (https://developers.openai.com/api/docs/models/gpt-5.6-sol); Provider
cost_amount is null, so this is NOT an invoiced cost or proven billing amount.
Ledger exactly reserve(0,+1), consume(-1,-1); available11→10, reserved0.
Existing History and result UI visibly show completed initial evaluation, summary,
strengths, five criteria/star ratings and improvement advice; screenshot local
/private/tmp/essay-first-e2e-result.png. Actual browser, not mock/build-only proof.

LAB093d417 adds server-only ESSAY_E2E_SCOPE pinning account/exam/request key and
rejecting parent runs;9 focused tests, typecheck, targeted lint and build PASS.
Request key b21dabf9-2d51-4446-9e0e-c2d6b4dc3796 retained to prevent another run.
Pages partial-variable PATCH initially blocked by automatic approval review; confirmed
official API null-only deletion and Wrangler single-key PATCH implementation, then
review permitted update. Before/after unrelated bindings identical; no secret values
printed, round-tripped or committed. Math/Payment/IAP/allowlists unchanged.

Both actual gates restored OFF: Pages deployment991b59fd-78a9-4a4f-a9f0-bd6b9d206993,
Worker version21c5dc83-ebcf-4962-b753-73d878a19c06. Metadata verified false on active
Pages deployment and Worker. Public HOLD remains. No extra Owner action for this run.

Remaining: separately approved free reevaluation E2E, native APP result consistency,
real failure recovery exercise and QA review. They are NOT claimed PASS by this run.
Observed UI follow-ups: repeated university in History title/raw admission label,
long criterion headings, formal rather than consistently teacher-style feedback,
and no linked evidence displayed in existing result UX. Do not confuse successful
runtime flow with full pedagogical/product acceptance. Preserve stored Package/output.


### Oct14 free rewrite preparation — not executed

Owner requests existing first result WEB/APP consistency before one free rewrite.
Initial run5b636cda-9915-42e1-b209-9934c7c0fcb1 remains completed; no child runs.
Free window ends2026-10-28 17:30:54KST. Same question/Package17 pinned.
Prepared1174-character revised QA answer (revision2) explicitly defines net pleasure
and states the justification's advantage; preserves original contract analysis and
rights criticism. Private local /private/tmp/essay-free-rewrite-answer.txt; not yet
submitted and not written over the original stored answer.

WEB first-result display was operating-verified in prior E2E; actual DB result
re-read unchanged. Native code uses the same essay_exam_history RPC and existing
EvaluationReportView. iOS simulator build PASS (56.5s Xcode), installed onto existing
iPhone17Pro AEC17AF7-4950-4B41-9520-45A60BB7C918 without erasing app data.
Native actual authenticated UI/result equality is NOT verified: computer-use opening
Simulator/Xcode failed/timed out. Owner must open Simulator, launch LegendStudy+,
login review@legendstudy.com and check latest essay History; never send password/JWT.
Do not relabel shared RPC implementation or successful build as native live PASS.

Pages scope code now optionally pins parentId, keeps initial scope rejecting rewrites,
and rejects new-paid submissions/wrong parents in rewrite scope. Fixed server request
key still prevents an additional run. Eleven focused tests/typecheck/targeted lint
PASS. Not activated or deployed in this preparation; existing production gates OFF.
No Prompt/Schema/result UX, DB schema, Ledger or Math/Payment/IAP changes.

Proposed approval: same account/exam/question/Package, first run as parent, one revised
answer; evaluator1 + independent reviewer1 (max2 calls), estimated$0.25–$0.80, cap$2.
Existing included_revision billing decision uses0Credit; no paid fallback, balance10
must remain10. Verify child-parent History, unchanged first result, duplicate free-use
rejection (no extra Provider), WEB/APP display. No migration. Temporarily enable exact
scope only after approval and native initial-result check; close Pages then Worker OFF.
Unknown outcome: same-run checkpoints only, no fresh Provider retry; included attempt
failure recovery uses existing finish, no manual Ledger edits. Actual rewrite execution
awaits separate Owner approval. Public HOLD remains.


### Oct14 20:28 KST — approved free rewrite completed; native rewrite confirmation pending

Owner confirmed the initial result in Native APP and approved one free rewrite
(maximum 2 Provider calls, $2, 0 Credit, same-run recovery).
Run `414a207b-2c51-48e6-97ea-2ddf49b77c9e` completed and settled as
`included_revision`, parent `5b636cda-9915-42e1-b209-9934c7c0fcb1`.
Same Hanyang 2024 admission humanities afternoon2, question1, Package17.
The 1174-character revised test answer was submitted; evaluator and independent
review each ran once. Stored receipts: input26409/output6040 tokens total;
token-rate estimate $0.226436 (not a billing invoice), within approved $2.
No further Provider retry or evaluation was executed.

Operating DB: required credits0, rewrite Ledger rows0, balance10/reserved0/available10.
Original snapshot/result hashes unchanged. Actual reserve duplicate guard rejects
REEVALUATION_ALREADY_USED; one child remains, with no extra Provider call or debit.
WEB authenticated History shows both records; existing result and comparison UX
shows utilitarianism3→4, other four criteria unchanged4, one improvement/four same.
Prior improvement is recorded resolved. This is a QA answer, not proof of student outcomes.
Owner confirmed initial WEB/APP equality; rewrite Native display confirmation remains
pending the existing Owner question. Shared backend does not substitute for native UI QA.

Pages canonical deployment45c3935b-c8c8-4fd4-94fc-5c1e31bb51a8 and Worker
version6ff0ea08-ad10-4cb0-bffd-56313d470126 restored execution OFF.
Cloudflare API independently confirmed both live flags false. Public HOLD maintained.
No schema/Prompt/resultSchema/resultUX/Math/Payment/IAP changes.
Private comparison artifact: /private/tmp/essay-cycle-comparison.html (answers/results,
not committed). WEB screenshot: /private/tmp/essay-rewrite-result.png.
Next: Native rewrite display confirmation and Owner feedback-quality review.
Failure recovery was not invoked; no new failure-injection claim is made.


### 2026-10-14 — Owner iPhone 실기기 검증 및 UX 후속 과제

Owner가 iPhone 실기기에서 직접 확인한 결과: review 계정 로그인, Supabase 연결,
Credit 잔액 10, 논술 LAB 진입, 한양대 2024 수시 인문계열 시험 조회,
나의 첨삭 기록 조회, WEB에서 생성된 기존 실제 AI 첨삭 결과 표시 모두 PASS.
검증 출처는 Owner 실기기 보고이며 자동화 테스트 결과로 대체 표기하지 않는다.

UX 개선 과제 (기록만, 이번 작업에서는 구현하지 않음):
- 시계 아이콘만으로 접근하기 어려운 History에 '나의 첨삭 기록' 메뉴 명시.
- 결과 화면에 대학·학년도·시험 정보 표시.
- 평가 결과의 긴 텍스트와 과도한 자간 개선.
- History 목록의 대학·시험별 구분 개선.

무료 재첨삭은 기존 승인 범위에서 이미 완료: run
`414a207b-2c51-48e6-97ea-2ddf49b77c9e`, 추가 Credit 0, 잔액 10,
최초·재첨삭 History 보존, 중복 사용 차단, WEB 비교 표시 확인.
이번 실기기 보고는 기존 결과 조회 PASS이며 재첨삭 결과·3→4 비교 화면까지
명시적으로 확인한 보고는 아니므로 그 항목은 확인 대기로 구분한다.
다음 단계는 기존 저장된 재첨삭 결과의 APP 표시·비교 확인 및 Owner 품질 검토.
완료된 재첨삭을 재실행하거나 추가 Provider 호출·Credit 거래를 하지 않는다.
실행 OFF 및 일반 사용자 공개 HOLD 유지. 코드·UI·DB·배포 변경 없음.


## 2026-10-15 — Mobile entry-to-submit UX phase 1

Implemented Owner card/Hero/selection/writer/review simplification and reused official42
logos.15 focused tests/Analyze/iOS simulator build PASS; physical acceptance pending.
Server initial-cost quote missing; documented PARTIAL without changing backend.
Result/comparison/History detail, DB, Ledger, Math, Payment/IAP unchanged.
No Provider/Credit operation; HOLD. See essay-lab-ui-ux-v1.md for files and checks.

## 2026-10-15 — Four Owner iPhone follow-up fixes

White logo backgrounds/official color variants, shorter Hero, multi-question
checkbox→existing writer/Draft and navy CTAs completed.25 tests PASS/4 existing
private-fixture SKIP; Analyze/iOS simulator build PASS. Result structure and all
backend/payment contracts unchanged. Owner device check pending, public HOLD.
No Provider/Credit/DB operation. Details in essay-lab-ui-ux-v1.md.

## 2026-10-15 — APP/WEB consistency and continuous-cycle candidate

Owner GO implemented on existing branch: History groups/order, result hierarchy,
exact quote adapter, rewrite scoped Draft/import and OS speech. Existing stored
Hanyang first/free results read only.44 related Native tests PASS; full1059/6skip
with4 baseline deletion timeouts; Analyze/iOS PASS. WEB1131/1skip, final Lint/Typecheck/Build PASS (Node22). Local cycle SQL
concurrency/quote/recovery/Rollback PASS; no operating DDL/Provider/Credit/deploy.
Private Owner quality HTML prepared; no source/answers committed. Device/audio,
cycle activation and quality approval pending; cycle Draft cross-device sync gap
explicit. See [feature evidence](essay-lab-ui-ux-v1.md#appweb-result-consistency-and-paid-cycles--2026-10-15).

## 2026-10-15 — Owner SKKU/UOS assets

Replaced only SKKU/UOS logos; alpha-only UOS crop, original SKKU white pixels.
Unified100×52 centered boxes, zero internal padding for both. Related7tests and
Analyze PASS; iPhone visual approval pending. See essay-lab-ui-ux-v1.md.

## 2026-10-15 — Result badge and speech polish

Owner device PASS preserved. Registry track/session badges, factual delta prose,
spoken 단계 instead of fractions, visible section order. Native32/Web102 related
tests, Analyze/iOS/Lint/Typecheck/Build PASS. No operational calls or migrations.
Owner iPhone final speech/badge check pending; see essay-lab-ui-ux-v1.md.

## 2026-10-15 — Final two mobile UX corrections

Track/session/question share one wrapping badge row. First-result speech now
starts at its existing overview; rewrite order/controls preserved.11 related tests
and Analyze PASS. No operating changes; stop UX work and prioritize release.

## 2026-10-15 — Final cycle RPC application preparation

Existing install/rollback SQL unchanged. Production baseline function hashes checked
read-only; Registry234/runs2/revisions17. Added pre/postflight and preservation SQL.
Synthetic PostgreSQL async/cycles integration and14 Ledger regression groups PASS.
Distinct-key concurrency and quote/preservation checks strengthened; async review
test fixture repaired. No hosted TEST/production writes or real Provider/Credit.
Inactive DB installation requires Owner approval; see candidate README. HOLD.

## 2026-10-15 — Owner-approved inactive cycle RPC installation

Migration20261015121723 applied once. Two worker-only RPCs/columns/index/trigger
verified. Registry234/runs2/Ledger31/material revisions17 fingerprints unchanged.
New cycle rows0; flags unchanged, no Provider/Credit calls. Public HOLD.
Operating additional-paid E2E still requires separate approval. Candidate README
records exact preservation evidence and rollback boundary.

## 2026-10-15 — Google IAP TEST auth preparation / local only

Read Claude local b97e833 and TEST deployed v5; no branch merge/worktree edits.
Exact TEST host guard, TEST persisted-issuer filter and purchase JWT routing added.
SDK already project-scopes storage; actual prior mixing cause not proven. Connected
installed version1 has installer=null. TEST confirmed user1/no login/profiles0/
Ledger0.39 Mock/local tests and Analyze PASS; no actual login/grant/purchase/deploy.
See existing IAP preparation doc. Stop after handoff; public HOLD.

## 2026-10-16 — Google IAP signed TEST AAB prepared

Existing Codex85e6161 + ignored Claude TEST/signing config; no source merge.
Play internal version1 read-only verified; built signed com.legendstudy.app0.1.0+2.
Same upload certificate, BILLING and3-ABI TEST URL/key verified. Analyze/39 tests PASS.
See IAP preparation doc for artifact/hash. Upload and actual TEST login/purchase await
Owner. No Credit/Provider/DB/production/Claude changes; general release HOLD.

## 2026-10-16 — TEST AAB upload accepted, draft saved

Owner upload-only approval executed. Exact signed AAB hash rechecked; Play accepted
version2(0.1.0) in existing internal track. Draft saved confirmation observed.
Tester rollout not started; no purchase/Credit/DB/Production operation. Public HOLD.

## 2026-10-16 — TEST grant ACL correction blocked

Purchase reaches grant RPC but inner EXECUTE missing (42501). Approved direct GRANT
and SET ROLE denied; rollback/unchanged ACL+hash verified. postgres owner membership
SET=false. Additional temporary SET approval pending; no replay or manual grant.

## 2026-10-16 — TEST inner grant EXECUTE applied

Owner-approved temporary role switch completed target postgres EXECUTE grant.
Postflight removed newly created postgres-grantor membership; original role options
fully restored. Definition/other ACLs unchanged. Balance3/IAP0; recovery not executed.

## 2026-10-16 — Refunded TEST order; purchase history tab

Play Console confirms today's credit1 refunded/KRW0; recovery stopped, balance3/IAP0.
Owner-requested read-only purchase-history tab reuses ledger/RLS, excludes free
credits and explains unverified/refunded order omission.41 tests/Analyze PASS;
new app build/device confirmation pending. No purchase or DB change; public HOLD.

## 2026-10-16 — Final read-only refund analysis; stop

Console exact timeline12:50:05 processed→12:55:06 refunded; no reason code.
First failure grant42501, verifier503. Failed verification skips consumption by
existing code; license auto-refund causal inference separated from verified facts.
Post-fix real grant/dedup/consume remain unverified. No transaction or code change.
See existing IAP preparation wiki; public HOLD and work stopped.

## 2026-10-16 — Approved new TEST credit1 paid grant succeeds

13:35 purchase processed; auth/verifier/RPC200, +1 transaction/grant1, balance4.
Owner app charged confirmation. Restart/consume/duplicate replay acceptance still
pending; do not claim full E2E. No additional purchase/Production change; HOLD.

- Follow-up: Owner restart balance4 PASS; server13:37 grants1/transactions1,
  balance4/reserved0. Explicit consume/same-token replay remain unverified.

## 2026-10-16 — Final Google state / idempotence verification

Google GET confirms purchase0/ack1/consume1/test0. Existing deployed RPC duplicate
returns already_processed under guarded rollback; grant1/balance4/key unchanged.
13 verifier tests PASS. HTTP raw-token replay not run; no further purchase/consume.
Full evidence in IAP preparation wiki. Production unchanged, HOLD; stop work.

## 2026-10-16 — Essay launch preflight
Production read-only additional quote1/balance10, Registry234/runs2/Package17 preserved.
LAB bounded additional scope prepared; current operating gateway older, flagsOFF.
APP/Web related+real-result adapters/local DB concurrency+recovery/Analyze/iOS/build
PASS. No Provider/Credit/deploy/DB changes. IAP selective conflicts documented, Claude
unchanged. Owner approval and final quality/store acceptance pending; public HOLD.

### Oct16 approved bounded deployment — waiting for account login

Owner approved gateway-only promotion and one additional-paid E2E (max2 Provider
calls/USD2/1Credit plus this run recovery). Promoted only functions/api/essay/exam.ts
from LAB14e7612 over actual deployed source8518db6; no UI/Math/Payment delta.
Pages deployment3b99d254-692b-405d-bdf4-574e75178ab3 SUCCESS. Gateway SHA256
d0640668a83904f966d98dd1da584734c09cad0fe4f12c7b72d3dba83a9020ab.
Webpack build135 pages PASS (Turbopack staging symlink root restriction avoided).
Pages/continuous/Worker all OFF; public request503 EVALUATION_UNAVAILABLE.
Prior deployment rollback45c3935b-c8c8-4fd4-94fc-5c1e31bb51a8.

No Provider or Credit submission yet. The current live UI predates additional-cycle
controls. Owner terminal-login helper /private/tmp/legendstudy-additional-e2e.py
uses the actual review account, keeps password/JWT only in memory, waits for an
operator readiness marker and sends one exclusive local intent. Request key
a4d46895-ed93-4c67-a685-902b6d5368d7 pins the already approved predecessor.
No marker created; waiting for Owner login, no need to seek execution approval again.
If login times out, rerun helper before submission; never remove a sent intent to
retry. Reconcile same request from DB/checkpoints on unknown outcome. Public HOLD.

### Oct16 authenticated transport stop before submission (14:36–14:39 KST)

Owner login succeeded. Scoped activation deployment46122cd1 was verified for the
approved subject/exam/predecessor/request key only. The terminal Python request
stopped at quote with HTTP403; no submit intent was created and the fixed request
key has no run in Production. Unauthenticated reproduction identified Cloudflare
error1010 for urllib, while curl reaches the gateway normally. Terminal transport
now uses curl with credentials supplied through stdin only (not argv/files/logs);
syntax and expected OFF503 response verified. No application/auth policy changed.

Worker OFF and Pages runtime/continuous OFF restored; deployment
5869f421-93d0-460f-a341-2aa7f1796258 SUCCESS. All36 unrelated Pages bindings and10
unrelated Worker bindings preserved. Provider calls0, Credit reservations/charges0.
Readiness marker removed; request key unchanged. Owner terminal re-login is needed
because credentials were memory-only and the first script exited. Existing E2E
approval remains valid; do not request approval again or create a second request.
Public HOLD. This is a transport interruption, not a completed paid E2E.

- Oct16 14:48 KST: approved additional paid run346083f3 completed, Provider1+review1, Ledger1 consume, balance9/reserved0, History3. Next-free quote0. OFF deploy433141d6; old operating WEB additional label GAP and APP device acceptance pending. Actual-result local render1+1 PASS. No DB/Math/IAP changes. See essay-lab-ui-ux-v1.

- Oct16: Owner confirmed APP additional paid result (14:48 Hanyang) and balance9 match WEB. Device readback PASS; WEB type-label promotion and release approval remain pending. Documentation only; execution OFF/public HOLD.


## 2026-10-18 — Independent release candidate
Selective Claude Sandbox/refund/splash/iOS settings integration on Codex candidate; protected branches unchanged. Analyze/full1076 tests/Edge29/WEB1135 and unsigned iOS release pass; signed TEST Android release pass. Test-only native purge mock repaired. No DB/deploy/purchase/Provider/Credit. See production-integration Oct18 for provenance, build limits and remaining gates; essay Wiki for Owner22 materials. Public HOLD.


## Oct18 iPhone TEST-only essay gateway boundary

Owner approved minimal TEST Production-API block after discovering fixed operating LAB URLs. AppConfig.essayApiOrigin now rejects APP_ENV=test before transport/token transmission; Production remains https://lab.legendstudy.com. Catalog, exam quote/submit and existing Math gateway share this boundary. No TEST gateway URL is configured in this candidate; do not invent one or route TEST JWT to production. Native42-university catalog remains bundled; network-backed exam catalog cannot be certified until a TEST source endpoint is provided. Existing TEST Supabase History/results reads are unchanged; optional operating Catalog metadata enrichment is caught and stored metadata remains the fallback. Missing TEST evaluation rows must remain missing, not copied from Production or fabricated.

Analyze PASS;16 focused tests PASS (no-network TEST catalog guard, unchanged Production origin, TEST auth/session, source transport, shared History, Math gateway). No IAP/Ledger/DB/Provider logic changed. Existing account deletion build flag remains absent/OFF; no deletion request permitted during this device readback. Prior full suite evidence remains scoped to ae9296f; this patch has focused regression coverage. iPhone development build/install results recorded below.


### Preserved prior current-status evidence
## 2026-10-16 — Additional-paid operating E2E PASS; release PARTIAL

Approved single additional paid run completed14:48:27 KST. Provider1+review1,
settled1Credit, spendable9/reserved0, History submission3. Existing runs2 preserved.
Next free quote0 and old predecessor duplicate-cycle rejection verified read-only.
All execution flagsOFF; final gateway deployment433141d6. Public HOLD.
Live WEB result/balancePASS, but old operating UI mislabels additional as initial;
Owner confirmed APP same result and balance9 on Oct16; WEB UI promotion remains. Actual USD cost
not present in telemetry; token usage recorded. No DB/Math/Payment/IAP changes.
New actual-result APP/Web QA1+1 PASS; prior full build/analyze evidence retained.
[Detailed execution and remaining gates](essay-lab-ui-ux-v1.md#oct16-additional-paid-operating-e2e--completed-public-hold).


Device follow-up: iOS Debug and Profile development-signed builds PASS, Profile46.2MB/teamVUKFS69GB4/bundlecom.legendstudy.app. Compiled defines verified APP_ENV=test and kpqbedylxlyntrrfybpn; privileged codesign verification PASS. Installed and launched on paired iPhone12ProMax via CoreDevice (after Owner unlock). iPhone17ProMax unavailable. No uninstall/data reset. Device login/balance/purchase-history/UI readback still Owner-pending; do not claim screen or authenticated RPC PASS from process launch. No purchase/evaluation/deletion executed. TEST Catalog gateway unresolved; account deletion flagOFF. Actual production answers are not copied. Wiki handoff checkPASS.


## Oct18 Phase1 read-only Production preparation
Latest Owner phases recorded; server essay OFF and IAP disabled verified read-only; review prior3 results/balance9 intact. Claude be51e98 wordmark delta selected, Analyze+16 focusedPASS. Production+4 device builds prepared, actual device acceptance pending. No operating writes/Provider/Credit/purchase. See production-integration Phase1.

### Archived status checkpoint (Oct18 restore-budget maintenance)

## 2026-10-15 — Mobile UX phase 1 finishing fixes / LOCAL PASS

Owner accepted prior entry→writer flow on iPhone. Four follow-up fixes implemented:
white logo containers +9 official color variants (11 reviewed), Hero title removed,
checkbox multi-question selection/count and existing writers/Drafts connected,
navy CTAs using textPrimary (primaryInk was brown). Result layout unchanged.
25 tests PASS/4 private-fixture SKIP, Analyze and iOS simulator build PASS.
Owner device acceptance of these four fixes pending; previous server cost-quote
limitation remains out of scope. No Provider/Credit/DB action; public HOLD.
[Exact changes and device checklist](essay-lab-ui-ux-v1.md#mobile-ux-phase-1-finishing-fixes--2026-10-15).


- Oct18 Phase1: Production profile+4 installed/launched iPhone; Android release+4 built, Play signing mismatch blocks non-destructive update. Analyze/16tests PASS. Owner screens pending, Phase1 PARTIAL; no purchase/evaluation/DB/deploy.

- Oct18 Owner UI integration: brand already matches be51e98; c3ac6ec onboarding animations/guards selected with RC device intro preserved. Analyze+36 tests PASS incl360px/200%, Reduce Motion, retained grade/canonical save. Build outcomes in production-integration. No backend/transaction/deploy; Android QA deferred by Owner.

- Selective UI closeout: Android release APK+5 and iOS unsigned release+5 PASS; Wiki handoff PASS. No install/upload. Owner new-UI physical acceptance pending.

- Oct18 final directive prep: TEST refund RPC/ACL/RLS read-only preflight PASS;10handler tests/typecheck PASS; disabled Edge deployment scope prepared, NOT deployed. Unsigned iOS Archive1.0.0(6)204MB PASS; no Distribution identity/IPA/upload. Content-detail auto-recent write discovered: broad Production readonly QA withheld, no data writes. Owner iPhone existing-result/Credit confirmation retained; Android signing closed/deferred.

- Oct18 approved TEST refund OFF install: functionv1/JWTfalse, GET405/POST503 PASS. Purchase verifier JWTtrue/code hash retained (version now10). No Store/DB/Credit/Production action; notification activation and recovery E2E separate gate. See IAP preparation Wiki.

- Oct18 Owner final release continuation: deletion request display336시간→2주 only; pending server deadline retained. Analyze/10existing deletion tests PASS. No lifecycle/backend changes. Remote APP/LAB/DOCS heads checked; generated supabase/.temp preserved uncommitted. New installation needs Owner approval; Production auto-recent/onboarding writes remain excluded.

- Oct18 read-only device preparation: explicit guarded HTTP clients and native IAP start suppression, dedicated review config, Store tool rejects review flag. No installation or live write probe; detailed audit/limits in production-integration.

- Oct18 Owner-approved iPhone review install:0.1.0(4)→1.0.0(7), app data7files/preferences preserved. Locked device prevented launch. Read-only Catalog POST overblocking found and narrowed; build8/device checks in progress. No operating write.

- Oct18 functional RC: Owner confirms review account normal-user writes. RLS/owner-policy metadata read; baseline counts captured. IAP native controller separately gated; Analyze/39+5tests PASS. Profile1.0.0(9) installed/launched. Device actions/DB persistence pending Owner response; no operational SQL mutation/payment/evaluation.

- Functional RC Owner PASS: PDF/bookmark/timer save/restart persistence. Server bookmark2/recent1/study1 confirms writes on review account. Android AAB1.0.0(9) built/not uploaded; MY school/target and rest of screen acceptance pending.

- Oct18 Owner interested universities PASS; major save FAIL traced to upsert column ACL mismatch. Replaced with owner PATCH intended_major only; Analyze/11tests PASS, no DB mutation. Build10/device acceptance pending.

- Oct18 build10 Owner major save/navigation persistence PASS; Production readback 자유전공·융합 at22:29:43KST confirms save. No DB/ACL change; public HOLD.

- Oct18 Owner materials organizer correction: verified official2026 grade/calendar
  cells and KICE types; unknown hides, source/PDF/storage unchanged. Analyze28tests,
  iOSProfile11/AndroidRelease11 PASS; device label acceptance pending. Math/science,
  WEB/TTS READ-ONLY audit recorded in existing domain docs;51mock tests PASS. No
  DB/Provider/Credit/deployment; B–E implementation needs approval. Public HOLD.

## 2026-10-19 — v1 release preparation

Owner moved optional quality/UX work POST_LAUNCH. Fresh RC restored; no feature code change.
Analyze35tests/signed Android AAB12 PASS. ASC privacy/screenshots/build/price/manual-release
gaps found read-only; Distribution identity and Apple policy unresolved. Play account access
pending; no install/upload/Production transaction. See final-store-rc-1 Oct19 evidence. HOLD.

## 2026-10-19 — latest RC iPhone update

RC2f2eb2f built development13;installed over actual10 and launched.7data files/auth preserved;
read-onlyOFF,high-impact executionOFF. Owner changed-screen validation pending; no Store action.
See production-integration device13.

## 2026-10-19 — source button removal

Owner accepts Incheon organizer on device13. Removed detail 원문 보기 and obsolete prompt;
source data/PDF/listening/search/save retained. Next build physical confirmation pending.
See day-9-c-resource-detail Oct19. No DB/Provider/Credit/Store action.

## 2026-10-19 — RC device14 installed

Source62b7330 development14 built/signed/installed/launched;local7files/auth/settings
identical,Production/read-onlyOFF/high-impact gatesOFF. New detail physical checks pending.
See production-integration device14; no code/DB/Store action.


## 2026-10-19 — historical organizer recovery

Removed blanket pre2026 national exclusion using47existing verified identity cells.
Registered287:97displayable,190unverifiedhidden;noDBchange. Analyze91tests + amended
detail18 PASS. Device15 installed/launched;7files/preferences identical; Owner display QA pending.
Onboarding state preserved, safe preview limits documented.
Owner device14 source-button removal/2026 organizer PASS. Public HOLD.

## 2026-10-19 — Owner annual organizer confirmation

Owner2025schedule and annual continuity authorize common historical round mapping.
2025all15display;2000–2025total277/287,10exceptional identities hidden.55tests/Analyze
PASS. No DB/raw/source/PDF/save changes. iPhone16 build/sign PASS; connection4016
prevents install;existing app untouched. Public HOLD.

## 2026-10-19 — remaining organizer identities resolved

G3June/September legacy national classification→KICE;source1084Gyeonggi2008MayG2
and source123KICE2012MayG2 verified read-only.287/287registered historical rows mapped.
NoDB/source/PDF/save changes. Analyze56tests/build PASS;iPhone17 installed/launched
over15,7files/preferences identical;Owner display QA pending. Public HOLD.

## 2026-10-19 — device17 Owner PASS

Owner accepts2025SepG1/2008MayG2/2012MayG2organizers,source-button removal and PDF
on1.0.0(17). Historical organizer display closeout;287/287mapping coverage,not287PDF
manual checks. Code/tests unchanged;public HOLD.

## 2026-10-19 — Android Production AAB18 preparation

Sourceb18f6b5;Analyze45tests/release77.7MB/bundletool/signaturePASS.Production/read-onlyOFF,
existing upload key/BILLING/products/deletion preserved. Play0/11setup;missing metadata/assets/
privacy/contact/declarations. Public policy wording GAP. No upload/purchase/DB/Provider;HOLD.
See final-store-rc-1 AAB18 evidence for SHA/path and local-versus-release limitations.

## 2026-10-19 — service introduction QA accepted

Owner retains all3 existing slides/copy and accepts isolated iOS simulator QA.
Onboarding removed from release blockers;fresh physical check deferred to internal
testing. Existing iPhone untouched. Return to AAB18/Store gaps and iOS Distribution
signing preparation;read-only identity check still Development only. Public HOLD.

## 2026-10-19 — automatic iOS distribution preparation PASS

Owner re-login/keychain approval;new Apple Distribution cert+matching Xcode Store
profile ready;existing development assets retained.Production1.0.0(18)Archive/codesign
PASS;Organizer automatic distribution review reached,Export not clicked. No upload.
Source/settings unchanged;final-store-rc-1 has exact paths/proof/limits. Public HOLD.

## 2026-10-19 — Owner-approved local IPA Export PASS

Existing Archive reused;1.0.0(18)App Store IPA16,105,966bytes,Distribution signature/
entitlements/Production defines verified. No rebuild or TestFlight upload. Static TEST
host validator distinguished from active config;review guard OFF. Evidence/hash in
final-store-rc-1. No code/DB/Provider/Credit action. Public HOLD.

## 2026-10-19 — TestFlight upload and Apple processing PASS

Owner-authorized existing IPA hash matched;Transporter delivered1.0.0(18). ASC binary
Validated,Ready to Submit,correct bundle/team/entitlements;processing complete. No
tester group/distribution or Store submission. Next gate:Owner internal testers and
distribution approval. Apple IAP gate remains. No code/DB/Provider/Credit change.HOLD.

## 2026-10-19 — Owner internal TestFlight distribution

Existing account holder1 added to manual Owner Internal QA;build18 Testing. No external
testers/reupload/Store submission. iPhone17 remains installed;local backup blocked by
auto-review pending explicit sensitive-data-copy approval. Device install/QA not claimed.
Existing intro state preserved;new-install QA cannot be simulated by clearing it.HOLD.

## 2026-10-19 — Pre-TestFlight local backup PASS

Owner separately approved Application Support actual storage path.7support+1preferences
files copied to private local backup;manifest verified,contents not exposed. iPhone17
unchanged;Owner TestFlight18 update and data/session/feature verification pending.HOLD.

## 2026-10-19 — Owner confirms TestFlight18 on iPhone17ProMax

Different device from USB12ProMax(build17 unchanged). Owner-confirmed install PASS;
no data migration/reset on original device. Granular fresh-intro/feature QA not inferred.
No rebuild/upload/purchase/evaluation/Store submission.Public HOLD.

## 2026-10-19 — TestFlight18 routing/link/filter fixes

Owner startup/login deletion-form defect traced to loading/error lifecycle redirect.
Home fallback preserves restricted-route policy;manual deletion/server14days unchanged.
Removed redundant filter-more;Hanyang generic2025mock link replaced in display with
verified official archive. Production catalog GET77exams/237questions;42APP universities
preserved. Analyze/150tests PASS;candidate19 iOS Release no-codesign build PASS. No upload/DB/write.HOLD.


## 2026-10-19 — TestFlight19 internal distribution

Source2e32195 reused;Archive/IPA signature+Production/OFF checks PASS.
Official Transporter upload accepted;Apple processed19;existing Owner group1tester,
18+19 Testing. No iPhone12ProMax change. Owner17ProMax update/regression requested,
device result pending,overall PARTIAL. No DB/Credit/Provider/purchase/deletion/public.


## 2026-10-19 — Owner TestFlight19 device PASS

Owner iPhone17ProMax confirms all requested19 regressions PASS:startup/login home,
manual-only deletion entry,LAB queries/History/Credit,filter/search,Hanyang archive.
Closes device-pending gate for19 only. No code/build/DB/payment/evaluation/deletion.
Apple IAP and store release gates remain;public HOLD.

## 2026-10-19 — Apple Sandbox preparation, read-only

Owner contract/bank processing and tax status recorded. ASC four SKUs Ready to Submit,
two existing testers verified. TEST verifier v10/refund v1; refund POST503 disabled.
No purchase/DB/deploy. Production TestFlight is not a TEST settlement build.
ASC automatic-release selection differs from manual HOLD policy; unchanged.
See [readiness](iap-billing-preparation-2026-10-09.md#oct19-apple-agreement-processing-and-sandbox-readiness).

## 2026-10-19 20:28 KST — Owner iOS review submission

Owner submitted app1.0/build19 + four IAPs;all Waiting for Review;MANUAL release.
Contract/bank/Sandbox remain pending;public HOLD. Android next;AAB18 hash matches
but predates three RC fixes. No repeated submission/tests or external mutations.
[Handoff](final-store-rc-1.md#oct19-2028-kst-owner-submitted-ios-and-four-iaps).

- Oct19: official-home local20cf31b prepared/QA PASS; Gabia+new Pages approval pending; HTTPS not deployed. See final-store-rc-1.md.

- Oct19: homepage Pages HTTPS rendered; home domain awaits Gabia login/CNAME. Deployment4104f06d, no existing service changes.

- Oct21: Local metadata projection + canonical Math question mapping/frozen-input contract; 19 isolated PG17 checks PASS. Production unchanged. [Handoff](essay-service-contracts-20261021.md).

- Oct21: Production read-only preflight PASS for SQL/RLS/identity; backup recovery point unverified. Exact SQL/order/postflight/rollback plan recorded; no Production writes.


## 2026-10-21 — Conditional Production migration stopped at backup gate

Actual latest daily backup01:05:11KST predates80exams/216questions; PITR disabled.
Restore confirmation inspected and cancelled. Both migrations NOT_APPLIED; SQL unchanged.
Policy hash/private buckets/HOLD retained. No Production writes.
See [existing production plan](../supabase/verification/essay_service_contracts/production-plan.md#conditional-go-backup-gate--2026-10-21-1030-utc).

## 2026-10-21 — Backend recovery gate follow-up

Private logical DB/Storage backup and isolated service-data restore verified. Full recovery remains PARTIAL pending Vault/cron restoration; exact two Production migrations not applied. Existing contract tests reused, no app/code/Provider/Credit changes. See supabase/verification/essay_service_contracts/production-plan.md.

## 2026-10-21 residual recovery verification and Konkuk selection

Prior business-data/132-policy/157-object/152-PDF verification reused, not repeated.
Cron recovery PASS for definitions/configuration: both feedback notification and account
 deletion dispatch jobs restored locally with exact IDs, names, schedules and command
hashes; intentionally inactive in isolation. Live settings unchanged; no job executed.
Vault live metadata confirms two secrets and two decryptable values (values not read).
Ciphertext COPY restores two records locally, but decrypt-count query fails with
`pgsodium_crypto_aead_det_decrypt_by_id: invalid ciphertext`. Therefore portable Vault
recovery is NOT verified. Both scheduled services depend on Vault. Production Vault
works; this is a disaster-recovery gap, not an observed Production outage.
A verified key-preserving project restore or authorized recovery/re-provisioning source
for these secrets is required. Current logical ciphertext alone is insufficient in the
tested isolated environment. No root key extraction, credential reset or setting change.
Full recovery gate PARTIAL; migrations 20261021071701 and 20261021071702 NOT_APPLIED.
New metadata RPC/mapping postflight NOT_EXECUTED. Existing conditional approval remains
valid but its recovery condition is unmet; no duplicate approval is required.

Representative selected: Konkuk2026 수시 자연 Q1 (official maximum17).
Existing exam25dc068b-4672-56e1-b8df-08ee8800e2f6;
questioncea40cf3-dc05-507a-a6eb-fd5e1e1847bb. Live membership verified.
Original separate problem PDF p1 and solution PDF p5 visually checked; supplied official
2026 선행학습영향평가 report physical PDF pp91(problem),95(intent),97(explanation),
98(rubric),99(model solution) visually checked. Formula/diagram and answer correspondence
PASS for this one question. No full dataset recheck. Original references retained in
private 건국대/fast-load/question-evidence.csv; no source contents or images in Git.
Rubric supplies grade bands and total17, not numeric points per band: do not invent them.
External source/usage-rights follow-up remains separate. Extraction review HOLD retained;
original visual verification does not repair stored extracted text or activate evaluation.
Live Math set lookup for this exam returns zero rows. Existing same-exam hierarchy and
unique essay-question leaf contract can be used after migration and separately scoped
mapping preparation; mapping is not created or claimed complete. No new engine/schema.
Provider E2E, Credit and AI activation remain unexecuted/HOLD. No Production writes.

## Oct21 Owner correction: reuse proven paths before migrations

Latest Owner correction prohibits all Production DB writes and both migrations for this
step. Provider/Credit/public activation remain prohibited. No successful tests rerun.

Hanyang: Oct14 Production2024 admission humanities afternoon2 Q1,
question4cbe8b69-2ccc-5c4e-9e77-0644f90e2cde, reviewed Package17. Text-only QA initial
run5b636cda-9915-42e1-b209-9934c7c0fcb1 completed17:30:54KST; two real OpenAI calls
(evaluator+independent reviewer). POST /api/essay/exam -> essay_exam_submit -> existing
Worker/checkpoints/finalize. Exactly1Credit consumed. Included revision
414a207b-2c51-48e6-97ea-2ddf49b77c9e completed20:28KST, two calls,0additionalCredit.
WEB stored results/History/comparison verified; Owner initial Native result view verified.
Evidence: APP wiki/essay-runtime-completion.md, Oct14 paid/free E2E sections. No inference
that humanities text success proves Math or uploaded-image evaluation success.

Sookmyung:2025 mock humanities Q1-1. Sep28 private blind RunA at09:09:41KST used
ChatGPT-authenticated Codex CLI (requested gpt-6-astra), original image answer and three
image assets; raw output/hash receipt frozen locally. Not WEB submission API or DB History.
Sep30 OpenAI Responses gpt-5.6-sol original-answer/calibration structural and Owner
quality acceptance recorded (Contract1.3/scaffolding-1.3-v3). Private local result storage,
not Production Credit/History. Sep28 rewrite generation PASS is generated sample quality,
explicitly no re-evaluation: do not describe it as deployed free-reassessment success.
Evidence: APP wiki/essay-lab-evaluation-pilot-2025.md,
essay-lab-model-bakeoff-l2-b.md, essay-lab-rewrite-pilot-v1.md. No new calls.

Konkuk2026 admission natural Q1/17points original verification retained. Existing exam
25dc068b-4672-56e1-b8df-08ee8800e2f6 and question
cea40cf3-dc05-507a-a6eb-fd5e1e1847bb preserved. Live read confirms Math problem_sets0
for this exam. Humanities essay execution accepts humanities/business only, including
prepared migration71702; changing IDs or applying it does not create Math evaluation.
Existing Math path: math_input -> owned attempt/confirmed extraction -> math evaluation
worker via /api/math/evaluate -> math_learning/history and existing commercial journal.
Existing tables already support problem_set.essay_exam_id -> problems -> leaves,
source_artifacts, scoring_criteria, evaluation_profiles and canonical_solutions. Reuse
that hierarchy for a reviewed representative package; do not invent an engine or History.
Math-only route need not depend on the two new migrations. However an exact generic
essay_question FK/snapshot bridge is absent today; do not claim an existing FK or infer
leaf identity from display order/labels. Local explicit reviewed identity adapter and
content package need preparation before claiming selector-to-Math E2E. Any Production
content registration/activation remains separately approved. Official qualitative bands
must not be turned into invented numeric grade weights.

Verdict: existing services REUSABLE, direct humanities-path substitution NO; no new
migration justified solely to run Math. Konkuk-specific Mock E2E NOT_RUN: no reviewed
Math package/leaf binding yet. Existing generic mock tests and previous real Math path
evidence reused, not relabeled as Konkuk. No code/DB/Provider/Credit/History mutation.

In-progress content inventory preserved privately:36current PDFs,32new filenames and
4known files; previous report/admission-guide paths absent in current source folder.
Existing Production Konkuk6exams18questions all inactive/unpublished. No new registration.
Latest correction takes priority for contract comparison; expansion specification pending.


## Oct21 compact handoff — preserved earlier status blocks

## Oct21 existing-success-path correction

Hanyang Oct14 real Production humanities text initial/rewrite/History/Credit success
reused. Sookmyung Sep28–30 real private image/model-quality experiments are not deployed
WEB/History/re-evaluation success. Konkuk math Q1 needs existing Math content/leaf/profile
binding (live problem_sets0); no new engine/History. Math-only route can reuse existing
schema; generic essay-question bridge remains separate. Both migrations and all Production
writes prohibited by latest Owner correction. Konkuk Mock E2E not yet run; AI HOLD.

## Oct21 Essay service DB contracts — local only

Local tests PASS. Current business-data/Storage recovery verified; cron definitions restored
inactive locally. Vault ciphertext decryption fails in isolation; full recovery PARTIAL,
both migrations NOT_APPLIED. Konkuk2026naturalQ1 original package selected; Math mapping absent.
Production/Provider/public HOLD. [Contract and rollback](essay-service-contracts-20261021.md).

## Oct19 Owner annual organizer policy

Owner2025schedule/annual continuity replaces historical whitelist.2000–2025:287/287
mapped after resolving10legacy/special identities;2025all15mapped.
Analyze56tests/build PASS;iPhone17 installed,data preserved;Owner organizer/source-button/PDF QA PASS. HOLD.
[Evidence](day-9-c-resource-detail.md#oct19-owner-annual-organizer-authority-supersedes-historical-whitelist).

## Oct19 Android release preparation

Production AAB1.0.0(18)verified;Analyze45tests PASS. Intro QA Owner accepted/non-blocking;
copy unchanged;fresh iPhone check deferred to internal testing.
Play0/11setup;metadata/policy gaps remain. iOS Distribution cert/profile+Archive18
ready;19 Archive/IPA/Apple processing/Owner internal distribution PASS;Analyze150tests PASS.19 Owner device PASS.HOLD.
[Artifact and gates](final-store-rc-1.md#oct19-final-android-production-aab18-preparation).

## Phase1 functional Production RC

Owner PDF/bookmark/study/restart PASS;DB2/1/1. University and build10 major DEVICE+DB PASS. Review completed3/balance9/reserved0;essay/IAP OFF. Android Production QA deferred. Apple/WEB/public HOLD. Details: production-integration Oct18Phase1.

# Oct18 release candidate integration

Independent `codex/release-candidate-20261018`: selective Claude IAP/Sandbox/refund/splash/iOS settings integrated with Codex essay/session/history preserved. Local checks and release builds are recorded in [integration evidence](production-integration-2026-10-09.md#oct18-independent-release-candidate-integration). Apple Sandbox/operational refund/signing/device/public activation remain gates; public HOLD. No operating mutation. Material inventory: [existing essay Wiki](essay-lab-ui-ux-v1.md#oct18-release-candidate--material-expansion-inventory).

# Current Status


## 2026-10-15 — iPhone logos/History

Integrated; subsequent continuous-cycle work supersedes initial proposal.
[Evidence](essay-lab-ui-ux-v1.md). Public HOLD.

## 2026-10-14 — iPhone usability closeout; today stopped

Owner confirmed prior dc722315 iPhone Release, login, Credit10, first/rewrite results,
comparison/stars, Native PDF and photos. New15-item UX polish implemented: tab-scoped
PDF/CTA, writer identity, fit-width root PDF, one photo picker/confirmed × deletion,
truthful Draft status, collapsed/deduplicated feedback, N/5 labels, empty-evidence
hiding, changed-first comparison and consistent actions. Existing components reused.
41 local tests, Analyze and iOS simulator build PASS. No Provider/Credit/DB operation.
Physical recheck of these new changes remains for next workday; public HOLD retained.
WEB/APP photo sharing and AI quality excluded. Today ends after Git/Wiki handoff.
[Exact findings, changes, evidence and remaining device checks](essay-lab-ui-ux-v1.md#iphone-usability-closeout--2026-10-14).

## Shared MY foundation — 2026-10-08

[Shared MY/Application/Study/Student360](my-shared-foundation.md): LAB school flow 3c432cd Production deployed + Owner verified. Signup predecessor +3 closed separately. Application/Study/Admin006–008 are PRODUCTION_APPLIED; Owner postflight8 RPC hashes/ACLs and2 table RLS/direct-write denial match. LAB507ed7b deployed; authenticated runtime pending. Target unique replacement is held by Owner §74; APP Flutter regression is pending SDK access. Payment/IAP/deletion runtime/Manus visuals unchanged.

## APP Store RC — 2026-10-07

[Final Store RC closeout](final-store-rc-1.md): current APP authority includes completed
personalization, native LAB entry, notifications and account deletion. Owner full tests
+967 ~2 PASS; Flutter3.47.6 fresh analyze, unsigned Android AAB and iOS release PASS.
Owner has confirmed all three release flags true; tool/store-release preserves other
production defines for both platforms. Android local upload-key binding prepared.
Store submission remains blocked by signing, device smoke
and Console inputs. SDK wrapper aligned with verified3.47.6; no feature/Production change.
Oct06 Unified Daily supersedes older APP deletion/release pending statements below.

## 2026-10-21 — 건국대 실제 Provider 품질 검증 PARTIAL

기존 OpenAI/Reviewed Worker/Math 경로로 실제25회(인문15·수리10) 실행. 완료23건 usage요율 추산$2.0007006, timeout2건 최대예약$0.62034 별도; 청구총액 미확인. 승인35회/$30 안에서 인문15회 세부한도 도달로 중단. 키체인키는 메모리만 사용, 원문/답안/키/응답은 Git미포함.

인문: 우수답안 타당성 인정, 보통답안 수정후 독립검수8항목PASS. 미흡/논점이탈에서 사건순서·기억상실 과장 발견, 재작성은 이력계약PASS이나 분량불확실성 안내 검수FAIL. 전체품질PASS 아님. 실제 발견한 level0→기존1~5계약 불일치 및 Provider 답안해시 오복사에 대해 transport schema 범위/ID고정. 기존v3 보존, 로컬후보v6/독립검수2에 인용정확성·사건순서·resolved이력 연결 명시. Production미적용.

수리: 정상·정답만·계산오류·부분풀이·개념오류·재작성 구분. 개념미분오류 CALCULATION 오분류는 최소prompt보완 후 CONCEPT_SELECTION 확인. 40초timeout2건은5분lease안75초로 로컬조정 후 영향사례만 성공. 합성인쇄이미지8영역 판독은 확인했지만 실제손글씨/6장실측PASS 아님. 반환된 실제수리최초/재첨삭 결과의 격리PG17 기존SQL 재생25체크PASS(저장·조회·lineage·테스트Credit1/0·중복방지·타인차단). 온라인연속E2E와 구분. 초기구버전SQL harness실패 후 기존runtime/learning SQL을 격리에 포함해 해결.

Python34/WEB50 관련테스트·Typecheck·변경Lint PASS. Production쓰기·배포·Credit0, DRAFT/공개HOLD 유지. 남은BLOCKER: 인문사실정확성/분량안내, 실제손글씨·이미지확정연속흐름, 인문SQL History/WEB·APP 운영E2E, 운영package/policy 및 DRAFT제약. 유료서비스 준비PARTIAL/HOLD.

비공개근거: `essay-validation-2026-10/건국대/service-20261021/quality-20261021/quality-report.md`, `call-ledger.json`, `math-actual-output-history.json`. Provider대시보드 청구액 검증 전 실제총비용확정 주장 금지.

## 2026-10-22 — Owner 16개 대학 CTA

WEB/Native 서비스 준비중 disabled, 자료 조회 보존. 관련검사 WEB35/Flutter8 PASS. Production/DB/Provider 변경 없음. [상세 및 미실행 다음 계획](konkuk-service-20261021.md#owner-후순위-대학-cta--2026-10-22-실행--10-21-지시).


## 2026-10-22 — 자료 조회 연결

기존 RPC 소비·ID 검증·비공개 필드 제외·검수 작성 차단. 12테스트/analyze/Android debug PASS. Production 미적용/운영 E2E 미완료. [상세](material-service-connection-20261022.md).

## 2026-10-22 71701 적용 결과

Owner의 71701-only 조건부 승인에 따라 복구 게이트 확인 후 적용. 원문 SHA256 불변. 기존 단일 트랜잭션 executor 패턴(소유자/충돌 guard,5s lock/60s statement timeout,canonical ledger 기록,PostgREST schema reload) 재사용. Function1개/comment/ACL 및 migration ledger71701만 변경.71702 미적용.

사후: anon11대학128시험/468문항 메타데이터, 모두evaluationReady=false. 문항 없는 기존14시험은 함수의 기존 필터에 따라 반환되지 않음(경희8,성균관6); 시험 삭제 아님. 건국 비로그인 HTTP200,21시험58문항. authenticated 역할21시험,unknown ID빈배열. anon/authenticated privateStorage 조회0,private evidence schema접근불가. 함수 execute anon/auth=true,service_role=false.132RLS hash e0b124ac537d8b45f1ef523095176ffd 전후 동일.133테이블 중131지문 동일; 변경2개는 기존 예약작업 account_private.ops_log/dispatch_health. 기존ID·학생답안·History·Credit·결제·Storage 메타데이터 지문 유지.

DB계약 PASS. 실제 WEB/APP 전체화면 PASS는 아님; 별도 배포/앱 실측 필요. Provider/Credit거래/WEB배포/APP업로드/AI활성화 없음. 복구의 실제전체실행은 하지 않았으며 supported physical restore+추가논리백업/Storage 복구경로 확인과 구분한다.

- 2026-10-22: Reused 71701 consumer; canonical official web links override stale registry PDFs for 11 colleges. 13 source tests/analyze, Android debug19/iOS Simulator build PASS. Native E2E unverified; Production/store/Provider/Credit untouched.

- 2026-10-22 PHASE3: Owner APP acceptance→local existing Essay/Math reuse.512q readonly readiness audit, native local drafts/HOLD,100s status-only wait. Actual Provider bounded approval and criterion-ID rejection/fix; [evidence and gates](phase3-service-20261022.md). Production/realCredit/Store unchanged.

- PHASE3 승인된 격리검증 총7회/$0.6167 종료: 세 인문 실패사례 재검증PASS, 운영E2E와구분. 최종Android/iOS빌드 및로그인Simulator작성진입PASS. Production/Credit변경0.

- P0 실제연결: 기존Worker 배포prompt누락/정책버전충돌/정적Registry신규시험누락 보완 후보.21계약PASS, 실제Provider재실행0. 운영패키지·권리·배포·계정scope 준비중, 서비스PARTIAL.

- 운영연결 확대 승인: 건국 인문2번 검수패키지·Worker·scoped WEB 반영. 운영실패2건 독립검수 차단 및 Credit예약 반환. 척도 설명/공식분량 전달 최소 수정, 29계약PASS, 운영재검증 진행. [상세](phase3-service-20261022.md).

## 2026-10-23 — 실제 인문 운영 E2E

건국 인문2번 APP 최초→WEB 무료 재첨삭→APP 교차 History PASS(실제 Provider). Credit1/0·실패 순차감0. 운영10호출/보수비용USD0.972644. iOS Simulator 범위이며 Android/iPhone·Math·나머지 문항 미검증. 일반 공개HOLD. Math 전역OFF, 정확한 계정/leaf의 한시적 DB 예외와4행 ACTIVE 준비, Worker 인증 갱신 여부 확인 필요. [상세·복구·증거](phase3-service-20261022.md). 결제/IAP 변경 없음.

Math 인증 조사: 기존7일 전용역할 JWT 발급·갱신 경로와 Oct09 실제 성공 기록 발견. 두 운영Secret 존재; 현재 유효성은 미확인, 만료 장애로 단정 금지. 인증키/Secret/운영설정 변경 없이 상세 phase3 기록 정정.

## 2026-10-23 Math 인증 복구·실제 평가
두 전용 JWT의 실제 만료를 확인하고 기존 키로7일 갱신, 설치 후 역할 인증PASS. WEB 건국 자연1번 이미지판독·확정·실제평가·저장PASS, 최초1Credit/예약0, APP Simulator 같은결과조회PASS. Native History→Math 화면이 뒤에 열리는 문제 최소수정·회귀테스트PASS. APP 합성답안 입력 대기, 무료재첨삭/APP→WEB는 미완료이므로 전체PARTIAL. 대기 중 Math실행flagsOFF·한시DBgate/status예외원복, JWT/답안/결과보존. 기존 인문성공반복없음. [상세](phase3-service-20261022.md).

## 2026-10-23 수리 재첨삭 완료
Device Hub Send Clipboard로입력해결. 건국자연1번 APP무료재첨삭→실제Provider→결과/History→WEB교차조회PASS(iOS Simulator). 최초1/재첨삭0Credit·예약0보존. Math누적3호출/보수USD0.181868. 검증종료후Math flagsOFF·DB한시예외원복,일반공개HOLD. 실기기/다른대학전체PASS아님. 상세 phase3-service-20261022 기록참조.

## 2026-10-23 승인된 인문 문항 공개 경계
기존 Auth·DB 정책을 재사용한 시험별 공개 범위 추가. Math/진단 allowlist 보존, Worker11/WEB45 회귀 PASS. 운영 검증 전 전체 서비스 PASS 아님. [상세](phase3-service-20261022.md).

## 2026-10-23 이전 상태 보존

## 2026-10-22 PHASE 3 — 운영 검증 진행 / 일반 공개 HOLD

Owner iPhone 최신시험·PDF PASS 후 PHASE3 승인.157시험512문항/승인485문항153PDF 보존. Native 검수문항 기기초안 작성, 기존 Math leaf 고정·WEB 상태조회 연결. 평가자료430문항2772페이지 연결 확인; 검수된 운영 패키지·정책 미설정. Worker배포prompt/정책라우팅/Registry누락 로컬보완(21검사PASS). 운영패키지갱신은미완료. Provider 검증/실패 명세는 [PHASE3 기록](phase3-service-20261022.md). 운영 연결 승인 후 건국 인문2번 scoped Worker·WEB 배포 및 검증계정 실제 제출 진행. 실패2건 Credit예약 반환 확인. 운영 전체E2E/Math/APP 재첨삭은 미완료. Store·결제 변경 없음.

71701 적용 PASS·71702 미적용 보존. 자료/PDF 실기기 근거는 [Native 기록](native-material-pdf-20261022.md), 복구·SQL 근거는 [기존 계획](../supabase/verification/essay_service_contracts/production-plan.md). 이전 AI착수 금지는 최신 Owner PHASE3 승인으로 대체; 일반 활성화는 여전히 별도 승인.

## 후순위 대학 CTA 로컬 변경

Owner 지정16개 WEB/Native 서비스 준비중·진입 차단, 자료/42 Catalog 보존. Flutter8/WEB35 관련검사 PASS, 배포 미실행. 내일 작업은 계획만 기록. [상세](konkuk-service-20261021.md#owner-후순위-대학-cta--2026-10-22-실행--10-21-지시).

## 2026-10-21 — 실제 Provider 품질 PARTIAL

인문15·수리10 실제호출. 인문 일부 교정안 사실오류/분량안내 미해결, 공개HOLD. 실제발견한 출력범위·ID·resolved연결은 로컬최소수정. 수리 실제반환결과 격리SQL History/테스트Credit1·0/권한25체크PASS, 실제손글씨·운영E2E 미검증. Python34/WEB50테스트PASS. Production변경0. [상세](konkuk-service-20261021.md).


## 2026-10-21 — 건국대 기존 엔진 연결 / LOCAL PARTIAL

건국대 Production21시험58문항을 재사용. 인문2026수시2번(60점), 수리2026수시자연1번(17점)의 비공개 공식 입력을 기존 Worker/Math 계약에 연결했다. 운영 콘텐츠/권리 승인·일반 사용자 연결은 미완료, AI HOLD 유지.

Native Math는 지정 leaf 누락 시 다른 문항으로 대체하지 않으며 기존 다중 사진 컴포넌트로6장·순서·삭제·부분 업로드 재시도를 지원한다. 기존 인증/소유권/제출확정 및 History 경로 유지. WEB 물리 출력 CALCULATION→DB COMPUTATION 변환 오류는 LAB에서 수정했다.

Flutter8테스트·analyze PASS. Android debug APK/iOS simulator build PASS; 실기기·TestFlight·운영 교차 History 미검증. 기존 스토어 빌드 유지. 인문 공식입력 Worker Mock·WEB 합성 UI 흐름, Math 격리SQL27검증/WEB 합성 UI 흐름 PASS를 실제 Provider E2E와 구분한다.

Production 콘텐츠 등록 외 변경 없음. 두71701/71702 Migration 미적용. 기존 스키마 Math DRAFT14행은 후속 Owner 승인으로 Production 등록 PASS(2026-10-21). 기존31개 비교항목 해시동일·비공개·DRAFT/HOLD 유지. 실제서비스는 미완료. 상세/다음 단계: [대표 연결 검증](konkuk-service-20261021.md). 이전 상태는 [보존 로그](log.md#oct21-compact-handoff--preserved-earlier-status-blocks), 기존 계약/복구 제한은 [DB 계약](essay-service-contracts-20261021.md).


## 2026-10-23 공개 연결 체크포인트
건국 인문2/자연1만 서버 범위 연결. WEB·Simulator canonical 진입PASS. 다른10대학 HOLD. Provider/Credit 추가0. 상세 phase3-service-20261022 참조.

## 2026-10-23 대학별 프로필 PHASE1
Owner전략18d5b70확인, 기존Essay/Math/DB계약SELECT대조. Unified Wiki표준18항목·예시·11대학후보30+·버전/우선순위/파일계획완료. 코드/Production/Provider변경0, 기존활성2문항보존. PHASE2 Owner검수대기. [handoff](university-evaluation-profile-phase1.md).

## 2026-10-23 프로필 PHASE2 체크포인트
기존material loader에선택적조립연결,30후보/60private revision·3문항조립·41검사PASS. 27DRAFT/509문항검수미완료로PARTIAL. 기존활성2/Production보존,추가Provider0. [상세](university-evaluation-profile-phase2.md).

## 2026-10-23 프로필 PHASE2 공식근거·실제품질 후속
512전수대조/부분범위65/조립4. 숙명3최종사례 실제품질PASS,11호출·추정$4.117810. 조건부진술오독·±분량·경희PDF페이지불일치 수정. 43tests PASS,Production0. PARTIAL; [상세](university-evaluation-profile-phase2.md).

## 2026-10-23 Owner 평가 아키텍처 우선순위 수정
대학 기본체계→상속→예외 순서. 기존 resolver에 대학/유형/연도 상속 추가, 숙명 인문1기본/10문항 연결,47tests PASS. 512독립체계 제작 금지,상속≠평가준비. 추가Provider/Production0. [상세](university-evaluation-profile-phase2.md).

- 2026-10-23: 대학 기본체계19 검수, 2공통체계 병합(28관리단위),150/512상속. 9유형 부족원본/수정방안 명세. Essay3새입력 조립·48검사PASS, 기존Math/운영2보존. Provider/Production변경0. 상세 university-evaluation-profile-phase2.md.


## 2026-10-23 — PHASE2 최종 보완

기본 진단체계28개 검수(공식 파생 방향과 내부 가이드 분리), 기존150보존·237추가로387/512상속. 미상속125=평가자료 참조누락78+학년도/유형범위47. 문항별 전체 근거·조립5(기존4+서강경제경영1), 최신 기본체계 Essay4입력PASS. 49계약검사PASS, 새Provider/Production변경0. 기본체계 검수와 실제 문항평가 가능은 별개; 전체 PHASE2 PARTIAL. 기존 건국 운영2·UI/Credit/History보존. 상세는 [프로필 검수](university-evaluation-profile-phase2.md). 원본/프로필 revision 비공개 보존; 전체공개 없음.

## 2026-10-23 — PHASE3 프로필 운영 연결 착수

숙명2026수시·서강2026모의 selected-question 검수 revision2/기존 실행 정책 연결. 기존 공식 이미지 전달 누락·타학년도 공통근거 혼입 가능성 최소 수정. 계약57/Worker33검사PASS(중복 있음); 격리SQL 보존·재실행차단·롤백PASS. 신규 Provider/E2E 미실행, 공개 범위 유지. 숙명2025 원본 등록 메타데이터 대조 중. 비공개 실행 증거: materials/essay-validation-2026-10/profile-service-20261023/.


## 2026-10-23 — 프로필 대표3문항 운영 E2E
숙명2025모의 재첨삭 오류 최소수정 후 실제APP→WEB PASS, 숙명2026/서강 WEB→APP 결과·비교 PASS. Credit1/0·실패차감0. Worker6b7593a4. 전체11대학 PARTIAL, 일반공개 확대 없음. [실행/복구/미완료](university-profile-production-e2e-20261023.md).
# 2026-10-23 — 고려대 v12 운영 연결 사전 검토

Owner SQL 직접 적용 확정. 로더v12 explicit 지원·49검사, 한 문항SQL 격리8검사/입력조립 PASS, Production read-only10검사true. Worker6b7593a4 100% 확인·v12 미배포, DB/Provider/Credit 변경0. 423/89·기존5E2E 보존. [적용/검증/복구·독립검수 결과](korea-operating-owner-sql-20261023.md).

## 2026-10-23 — 고려 Worker v12 배포 확인
Worker2413fe3d 100%, 기존79Registry/설정 보존 및 고려 추가80 확인. SDK 누락 배포거부 후 pywrangler 패키징으로 해결. DB read-only10true, Owner SQL 대기·DB변경0. 서강A v12 평가/검수PASS이나 calibration 미완료; +2호출, 총59/USD4.854720. 숭실2022문제1/2 원문 기준 불일치 기록,423/89 유지. [근거](korea-operating-owner-sql-20261023.md).

## 2026-10-23 — 고려 대표 운영 E2E 완료
고려2025수시 인문2 Owner SQL 적용 후 DB전체사후검증 PASS(revision2·단일문항·v12·기존ID/다른정책/submit 보존). WEB 최초/무료재첨삭 completed·독립검수8항목PASS, Credit1/0·잔액97→96, Native iOS Simulator History/결과/4→5비교 PASS. 새실패0, Provider4회/추산USD0.292664(기존격리59회와별도). 기존423/89·공개2 유지, 운영E2E5→6. 문항명/상세근거 표시 잔여 및 실기기 미검증. [실행ID·Ledger·품질·증거](korea-operating-owner-sql-20261023.md).

## 2026-10-23 — SKKU v15 quality and bounded SQL candidate
Five isolated answer cases and eight independent checks PASS; prior failures retained. Scoped adapter/runtime50 tests PASS, SKKU local SQL10 checks PASS. No Production SQL or new public activation. Ledger106 calls/one unknown/USD8.588736 known usage. Galaxy S8 login/MY/Credit display verified; physical E2E pending. [Details](essay-p0-direct-execution-20261023.md).

## 2026-10-23 — SKKU v15 Worker deployed; Owner SQL ready
Worker fef5aefd100% verified; existing80 Registry, bindings and public scope preserved, SKKU metadata added81. Exact committed adapter/prompt verified. Post-deploy read-only precheck10 true. Local SQL11 checks PASS including postcheck query contract. Owner apply/verify15 checks pending; no DB mutation. [Bundle and rollback](essay-p0-direct-execution-20261023.md).

## 2026-10-23 — 성균관 Owner 적용 및 WEB 운영 검증

성균관대 Q1 Owner SQL 적용·DB사후15검사PASS. WEB 최초/무료재첨삭 완료·독립검수각8PASS·Credit1/0·History/5→5비교PASS, Provider4회 추산USD0.292412. 실기기 교차조회·문제PDF 노출 미완료, 공개2 유지. 동일계정 Native iOS Simulator History/결과/5→5비교도PASS: 기존6 보존+성균1=5대학7문항(실기기 제외). [상세·실행ID·잔여](essay-p0-direct-execution-20261023.md).

## 2026-10-23 — 성균 Q1 일반 사용자 연결 후보

Owner 실기기 차단 보고를 확인. 승인PDF map 및 public-exam 범위 누락; Q1시작쪽6→2 수정. [SQL·검증·배포대기](essay-p0-direct-execution-20261023.md#skku-ordinary-account-blockage-and-scoped-fix--2026-10-23). Owner SQL 미적용, 일반계정/실기기 PASS 주장 없음.

## 2026-10-23 — 성균 Q1 일반계정 연결 배포

Owner PDF SQL 사후검증PASS. Worker85a7a6a5/WEB29b85199 배포, 기존 binding/ID/Credit 보존. 초기 WEB 공개환경 누락 재배포 수정. 일반계정 로그인/화면 검증 대기, 실기기 아직 미진행. [상세](essay-p0-direct-execution-20261023.md#skku-public-connection-deployed--acceptance-pending).

- 2026-10-23: SKKU Q1 ordinary-account WEB PDF2/6 and 1Credit feedback availability PASS; Q2/Q3 held. GalaxyS8 build2026102302 update installed; mirrored touch remains unresponsive, Owner physical check pending. No new Provider/Credit consumption. [Evidence](essay-p0-direct-execution-20261023.md).

- 2026-10-23: Owner confirms GalaxyS8 SKKU Q1 problem visible and feedback button clickable. Scoped public PDF/entry blocker closed; ordinary-account Provider/rewrite/physical History remain separate unverified steps. [Evidence](essay-p0-direct-execution-20261023.md).

- 2026-10-23: SKKU Q1 ordinary-account initial/free rewrite completed; Ledger1/0Credit, balance1→0→0; WEB History/comparison and GalaxyS8 two-record History cross-query PASS. Four Provider calls, estimateUSD0.290560; policies/IDs/prior SKKU records preserved. [Evidence](essay-p0-direct-execution-20261023.md).

- 2026-10-23: History return/completion/focus/resume/visible periodic refresh and saved criterion-evidence presentation fixed. WEB Pagesa8796fb4 and GalaxyS8build2026102303 accepted; WEB4/Native26tests, builds PASS. Existing runs/IDs/policies/Ledger preserved, no new Provider/Credit. [Scope and evidence](essay-p0-direct-execution-20261023.md).

## 2026-10-23 — Remaining university P0 continuation

Reused SKKU success; no UI edits. SWU/Soongsil new rewrite+alternative PASS; Kyunghee rewritePASS/alternativev15FAIL→v16candidatePASS; KAU wrong offsetv15FAIL→v16candidatePASS.16calls/USD1.276760 estimate; cumulative isolated143/142completed/1unknown/USD11.763768. SWU Worker80e1badb deployed, existing modules/settings/public scope preserved; Owner SQL11local/10precheckPASS, awaiting Owner application. Existing E2E5universities7questions/public3 remain; new operating History/Credit/WEBAPP pending. [Details](essay-p0-direct-execution-20261023.md).

## 2026-10-23 — SWU Owner SQL accepted

Owner postcheck15true independently reproduced against Production; IDs/other policies/submit preserved. WEB account10Credit observed; initial operator-gate interpretation was later corrected (see incident checkpoint). Provider/Credit0; E2E pending. [Evidence](essay-p0-direct-execution-20261023.md).

## 2026-10-23 — General-account default, full inventory and deployment incident

Owner scope is all512questions, ordinary-account default, grouped activation. Read-only identity512/profile423 recheck PASS; seven Essay inputs validated, one prior Math success preserved separately. No new Provider/DB writes. Agent incorrectly replayed redacted Pages secret values; new deployment503, rolled back to a8796fb4 and SKKU CTA restored. Project9secret restoration pending Owner; no further Pages deploy. Five inventory/config regression checks PASS. [Incident](essay-p0-direct-execution-20261023.md#swu-public-configuration-incident-and-rollback--2026-10-23) · [Batch scope/results](essay-batch-service-20261023.md).

## 2026-10-23 — Current Production secrets conclusively diagnosed

Build-only Production0cc2b617 confirms all five Essay/Math secrets injected as empty values.
Expected exit73 prevented deployment; canonicala8796fb4 and originalpnpm build preserved.
No secret/DB change, no Provider call. Exact5 restoration requested from Owner; prior9-item
blanket restoration request corrected. Three sanitized probe tests PASS. [Evidence and recovery](essay-p0-direct-execution-20261023.md#current-project-secret-diagnosis--2026-10-23-2111-kst).

## 2026-10-23 — Owner JWT recovery preparation

Existing local issuer reused for Essay and exact Math roles; claims/signing contracts preserved. Four synthetic checks PASS; actual signing/secret registration0, DB/Credit/History/Provider0. [Owner procedure](../tool/cloudflare_essay/OWNER_JWT_RECOVERY.md). Existing service token reused; Provider key separate.

## 2026-10-23 — JWT30day review, no operational change

Success-log expiry/issuer/alg verified;30day override candidate preserves non-time claims,5synthetic testsPASS. Existing normal WEB/secrets unchanged; signing/DB/Provider0. Automation remains proposed, Owner registration retained. [Review and Owner actions](essay-jwt-lifecycle-review-20261023.md).

## 2026-10-23 — Owner registration and independent JWT authentication

Owner30day recovery approved, JWT3/Service Token registered, Provider unchanged.
Build-only7c06ee59: Registry200; Math400/22023 each; Service nonempty but auth pending;
Provider stillEMPTY_VALUE. Normal WEBa8796fb4 and pnpm build preserved, no deployment
promotion/Worker/DB/Credit/History changes or Provider generation. Probe3testsPASS.
[Evidence and remaining scope](essay-jwt-lifecycle-review-20261023.md#owner-registration-recheck).

## 2026-10-23 — Provider key registration independently verified

Owner registration followed by build-only82c2e39f: OpenAI models HTTP200; JWT3 auth PASS. Service-binding auth pending. Normala8796fb4/pnpm build preserved, no serving deployment/DB/Worker/Credit/History changes or generation calls. [Evidence](essay-jwt-lifecycle-review-20261023.md#provider-registration-recheck).

## 2026-10-23 — Service authentication recovered, SWU technical E2E

Same WEBca6022b deployed asff327e92 after Owner4Secret recovery; actual Worker Service Token PASS.
SWU first/free rewrite completed1/0settled; WEB PDF/evidence/growth/automatic History and GalaxyS8
two-record list observed. APP detail pending; first-partial omission is a qualityGAP, private fix being
verified. Sourceaudit512/182PDF/154groups;114extraction-onlyPASS;5testsPASS. No ProductionSQL or
existing policy/ID/payment code changes. [Evidence](essay-p0-direct-execution-20261023.md#service-token-recovery-and-swu-operating-runs).

서울여APP성장비교 직접확인·근거Owner확인. 소문항별 공식기준/v17후보6답안PASS.
Q1보완+Q2추가 묶음SQL pre7/post10·롤백·이전권한보존 격리PASS, 실제사전7true.
Worker3922d417 v17기능추가; 기존정책 선택유지. OwnerSQL대기. Private21calls USD2.009264estimate, operating4calls costNULL.

## 2026-10-23 — Owner revision3 application verified

READER_BASELINE_CHANGED reported, but actual DB alreadyrevision3; post10true, candidate reader
exact match, old Q1completed1/0settled and result hashes preserved. No SQL reapply/rollback needed.
Agent writes0. Q2operating E2E remains next; [evidence](essay-p0-direct-execution-20261023.md#revision3-owner-application-independently-confirmed).

## 2026-10-23 — 512문항 일괄 조립과 3대학 SQL 대기

154묶음 초안512/Essay입력22PASS, 기존Math1 보존. 건국·성균·숭실6시험7문항 pre11/post14 격리검증/운영read-only pre11true. Worker d1036134 준비배포, WEB보존, Owner SQL 대기. SWUQ2 pending key 충돌/서버제출0. [상세·비용·실패범위](essay-batch-service-20261023.md#일괄-조립다대학-적용-패키지--2026-10-23-2340-kst).

## 2026-10-24 — normal-batch-01 / 숭실 대표 학습주기

Owner SQL·독립14true, 신규7문항 공개 연결. 숭실 최초1/재첨삭0·WEB/APP 성장/근거/History PASS, 성균2교시PDF PASS. Worker 이전피드백 계약 명확화; WEB 공개 빌드설정 누락 복구. 운영Provider6회 비용미확정, 전체512 미완료. [상세·잔여](essay-batch-service-20261023.md#2026-10-24--normal-batch-01-적용-및-숭실-대표-운영-검증).

- 2026-10-24: Owner 대학단위/오류A·B·C/개별30분 목표 채택. 489자동원인분류·89미상속37묶음,17호환후보(미반영),PDF페이지격리12회복/500보존. SWUQ2키수정 최초1정산·무료재첨삭품질차단0해제. [상세·후속 건국 전체](essay-batch-service-20261023.md#2026-10-24--대학-단위-실행-및-오류-일괄-관리).

- 2026-10-24: 주간95%사용 확인, 신규개발/Provider 중단. WEB/Worker/공개12/기존1·0정산 READ-ONLY 확인. [Claude 최종 인수인계](essay-lab-claude-handoff-20261024.md) 작성.

- 2026-10-24: WEB Owner 검수 전체 수정 진행. 회차1Credit/무료재0 확정과 초기 미제출 문항 추가 미정 기록. Worker 단일문항/실패회차 종료 제약 확인, 운영 관리자 함수 정의는 Owner 읽기 전용 SQL 확인 요청. APP·Worker·DB·Secret 변경 없이 WEB 로컬 구현/검증. [실행 기록](https://github.com/LC3808/legendstudy-docs/blob/main/90_HISTORY/2026-10-24-web-release-codex.md).

### 2026-10-24 — Owner 회차 정책 및 서버 조회/재처리
Owner 미제출 문항 새회차1Credit·무료집합고정 확정. 회차 실행·재처리 범위 Worker 조정 허용. 운영 함수/컬럼 증거 확인 후 추가 관리자 보고 RPC와 실패문항 재처리 계약 작성·로컬PG 검증, Owner 운영 적용/권한 PASS. WEB261검사·빌드, Ledger18검사 PASS. Worker/WEB 새배포 전이며 전체작업 진행 중. [정책](decisions.md#2026-10-24--시험-회차-첨삭-단위-복원), [실행 증거](https://github.com/LC3808/legendstudy-lab/blob/codex/web-app-release-20261024/docs/owner-review-20261024/README.md).

- 2026-10-25: Owner Math 회차 SQL 설치 결과 수신·권한/정의/소유권/ACL/UNIQUE/RLS 일치 확인. WEB 회차 입력/이력 연결20검사 PASS; 새 배포·실사용 검증 미완료. [범위·근거](phase3-service-20261022.md#2026-10-25-web-math-회차-연결--설치-확인-화면-검증-진행).

- 2026-10-25: WEB73145355/8e3d3c8, Worker17b3bd65 운영 배포. Worker transport 회차 RPC 누락을 기존버전 복구 후42검사와 함께 수정. 일반계정 수리입력/History/기존결과 읽기 PASS, 신규Provider/차감0. 관리자권한·모바일잠금 검증 대기. [상세](phase3-service-20261022.md#2026-10-25-web-math-회차-연결--설치-확인-화면-검증-진행).

- 2026-10-25: 기존 관리자 조회 검수 완료 후 WEB MY 재설계 운영7f9defb7/source79040d6 반영. 400/500px·clipboard·PNG PASS, APP코드/DB/Worker/Secret 변경0. 기존catalog6FAIL/빈suite1 및 실제APP동기화·넓은PC 재검수 미완료. [상세](phase3-service-20261022.md#2026-10-25-web-my-재설계-운영-반영).

- 2026-10-25: Owner 후속 성장 비교 세로막대/정확한 평가명 WEB651479b·운영eba32637 반영. 관련90PASS/2skip, 타입·린트·빌드 및1752px 실제19항목/PNG 확인. DB/APP/Worker 변경0. [상세](phase3-service-20261022.md#2026-10-25-web-my-재설계-운영-반영).

## 2026-10-25 관리자 구매 정정 및 스토어 준비

WEB8261d17/7ff387f2 배포·운영5행/모바일3건5크레딧 확인. Owner 읽기RPC 적용, Ledger불변. 구매잔액4=지급5-사용1. WEB관련102/APP구매12PASS, 양플랫폼설정검사PASS. 스토어콘솔로그인대기·업로드미실행. [상세](payment-app-foundation.md#2026-10-25-관리자-모바일-구매-집계-정정스토어-준비).

## 2026-10-25 사용자 원장 표시 수정

Owner빌드중단후 APP/WEB reserve/release숨김·동일decision consume합산·논술첨삭 표기. APP15/WEB80PASS(2skip),분석·타입·Lint·경계PASS. 잔액/정산/관리자원장불변. 빌드·배포미실행,로컬commit. [정책](payment-app-foundation.md#2026-10-25-사용자-크레딧-내역-표시-정책).

## 2026-10-25 — Owner 실기기 검수 후 MY 복원

Android/iOS 새 Release 빌드·기존 데이터 보존 설치/실행. Owner iPhone12 Pro Max 확인 후 MY 기존 UI 복원 요청: 이번 MY 재설계 철회, Credit·회차·결과 개선 유지. 복원본 재검증/재빌드 중, 스토어 제출 없음. [결정·범위](app-release-20261025.md).

MY 복원본 Analyze/전체1123 PASS(7skip), Android AAB/APK1.0.1(2026102501)·iOS IPA1.0.1(20) 빌드 PASS, 양 기기 재설치·실행 PASS. 상세 실제 거래/전체 시나리오는 미확인, 스토어 미제출.

- 2026-10-25: APP MY복원코드/검증/양기기재설치이력확인후APP개발중단. 1-A READ-ONLY54시험131문항/전체회차승인0 확인,중앙기존139자료후보발견. [실행명세·APP UI보류](essay-group-1a-20261025.md). 신규SQL/배포/Provider0.

- 2026-10-25: Owner SQL직접실행 추가승인. 성균2026언어1·2교시 전체6문항 revision3 적용,사후13true·기존Q1/과거조회/다른정책보존. WEB 일반공개/E2E미확인,Provider0. [실행·복구](essay-group-1a-20261025.md).

- 2026-10-25 1-A 후속: 성균 두 회차 DB 전체연결·WEB PDF배포, 실제3문항 요청의 부분성공/품질차단/pending 발견. 문항별 큐 continuation13PASS 및 Worker e6ffbdb4 배포. 예약Credit/기존결과 보존, pending복구와 일반계정E2E 미완료. [상태·복구](essay-group-1a-20261025.md).

- 2026-10-25: Owner 승인 후 성균2교시 중단run 원본보존 복구, 최초3문항/1Credit 및 무료재첨삭3문항/0Credit 완료. WEB History·성장비교 확인(admin). 일반계정2교시 전체3문항·PDF·1Credit견적PASS, 실평가는 관리자범위. 중앙44PDF 재사용/경희9시험 초안조립. [증거·재개](essay-group-1a-20261025.md).

- 2026-10-25: Owner 승인 인문3회차(경희2/성균1) 및 중앙인문10회차 SQL적용·WEB/Worker연결. 신규3회차 일반WEB PASS, 중앙10회차 실제접근확인진행. 가상답안/Provider0, 기존Credit/History보존. [상태·복구·Native GAP](essay-group-1a-20261025.md#2026-10-25-최신--승인-묶음-적용회차-서비스-확대).

- 2026-10-25: Owner 승인 중앙10회차/30문항 SQL사전11·사후8PASS, PDF20원본연결·해설비공개. 1-A 일반WEB공개경로 중앙10/성균3/경희2 확인. Pyodide초기화장애 동일소스재배포·목록순차조회로 증상복구, 다중사용자 안정성 잔여. Provider0·Credit/History/ID보존. [현재근거](essay-group-1a-20261025.md#2026-10-25-최신--승인-묶음-적용회차-서비스-확대).

- 2026-10-25: 대학카드 조회를평가Worker와분리, 서버공개목록기준1회응답·로딩/오류구분·요청역전방지. 41tests/typecheck/build,일반계정새로고침3/페이지왕복2 PASS. WEBad522cdf, Provider/Credit/DB쓰기0. [원인·재발방지](essay-group-1a-20261025.md#2026-10-25-대학-카드-공개-상태-안정화).

- 2026-10-25: 중앙인문실서비스 우선. Cloudflare CPU설정요청100328으로Free플랜확정/운영배포변경0. Owner Paid전환요청. 중앙runs0/Provider0/Credit0. [장애·재개](essay-group-1a-20261025.md#2026-10-25-중앙대-인문사회-실서비스--실행-한도-장애-확인).

## 2026-10-25 — 중앙대 Paid Worker 실행 복구

Owner Paid전환후기존70소스/바인딩보존 CPU30초배포3e31db73. 중앙2026수시3문항실평가완료,1Credit정산·WEB결과/History·무료재작성진입확인. 신규무료재평가없음/기존성공계약재사용. APP빌드/SQL재실행0. [증거와잔여표시문제](essay-group-1a-20261025.md#중앙대-실제-회차-평가-완료--paid-반영-후).

## 2026-10-25 — 전체 대학 STANDBY Owner 정책 반영

기존 공통 연결 문서·decisions·라우팅을 갱신. 평가 품질/E2E 선행조건 폐기, 기본 연결 무결성과 승인 유지. 중앙인문10회차 WEB STANDBY / OWNER QA PENDING, 후속은 Owner확인 후. Provider/코드/DB/배포/빌드 변경0.

## 2026-10-25 — 중앙2026모의 계열 누락 확인

Owner지적대로인문사회·경영경제 resources4존재/시험Registry2부재. 등록SQL후보작성·운영readonly사전4true,미적용. 인문전체대상최소11/기존STANDBY10으로정정. Provider0. [상세](essay-group-1a-20261025.md#owner-지적--중앙2026모의-인문사회경영경제-registry-누락).

Owner승인후중앙2026모의누락2회차/6문항등록적용,사후4true. WEB3계열/두신규계열각3문항입력표시복구. PDF/Worker연결잔여,STANDBY아님.

- 2026-10-25: 연속 STANDBY 연결. Owner 승인 경희 Registry 신규16시험/기존무문항4시험·51문항 적용, 사전2/사후1 true. 5회차 입력 패키지 준비, 신규공개0; 중앙 혼합 단일예약 GAP 명시. Provider/빌드/배포0. [상세](essay-group-1a-20261025.md#연속-연결--중앙경영경제경희인문사회).

## 2026-10-25 — 경희 신규10회차 연결

인문9+사회모의1 DB/Worker/WEB반영, 일반계정PDF/입력/요청경로확인. 기존정책·ID·Credit·History보존, Provider0. 사회12/성균잔여진행중. [증거](essay-group-1a-20261025.md#경희-신규10회차-운영-연결).

## 2026-10-25 — 경희·성균33회차 신규 STANDBY

경희인문9/사회11·성균언어13 신규,기존5보존=38/40회차. 사회그래프2보류. DB4묶음적용/WEB011af05b/Workerfafe9380, 일반계정PDF/입력/요청경로확인. Provider0/APP빌드0, Credit·History보존. 공개목록42제한을64로맞추고중간장애버전복귀후최종반영. [최종범위·복구](essay-group-1a-20261025.md#연속-연결-최종-상태).

- 2026-10-25: 성균PDF manifest/버튼수정·한양인문13 STANDBY Production 반영. 상경8 혼합route·2025모의2 원본보류. Provider/차감0. [결과](essay-group-1a-20261025.md#2026-10-25-최종-범위--성균-pdf-수정한양-standby).

- 2026-10-25 마감: Production WEB/Worker read-only 재조회 및 구현 SHA 원격 일치 확인. [최종 인수인계](essay-handoff-20261025-final.md) 작성. 추가 개발/Provider/SQL/배포/Mac종료0.

- 2026-10-26 재개: 한양 상경8/16답안 단위 공식자료 조립, 기존 Math 입력·평가를 Essay 회차 예약에 연결하는 코드/SQL 준비. Provider0. 운영 반영/WEB 확인 전이며 STANDBY 추가 완료로 계산하지 않음. [작업 상태](essay-handoff-20261025-final.md#2026-10-26-재개--owner-추가-지시).

- 2026-10-26: 한양상경8+중앙11+경희2, 신규21회차55문항 WEB STANDBY. 혼합 child는 기존 단일예약·정산 재사용, Provider0/신규run0/잔액10. 최종82/한양2025모의2보류. WEB a8f3ba51·Worker5fe85e6c100%; APP변경0. [마감·Owner QA·SQL·복구](essay-handoff-20261025-final.md#2026-10-26-최종-추가-작업--standby-82회차).

- 2026-10-26: 인하 인문10/자연15/의예9 총34회차92문항 STANDBY, Registry32신규/2재사용. Owner승인SQL34사후PASS, 일반계정PDF/저장/서버1Credit확인창34 확인·최종제출0/Provider0/run0. WEB b62b123·Pages48b95117·Worker e85c587b100%. 기존정산함수5/타정책보존, 화이트브랜드히어로 PC/mobile400 확인. [범위·재실행금지·복구](inha-standby-20261026.md).

## 2026-10-26 — Math 기술 검토 (조사만)

[현행 코드·인하 G/H/I 미확정·4대안·수식 렌더링/CAS·출시 의견](math-technical-review-20261026.md). 기존 실패 응답 미보존으로 정확한 거절필드 확정 불가. 단기 기존 Worker 출력 계약 보완, 중기 원본 병행 권고. 코드/DB/Production 변경·Provider 호출·Credit 처리0. 출시 범위 변경 없음.

## 2026-10-26 — WEB 촬영 버튼 제거

[이미지 첨부 단일화](essay-web-studio-ui-20261026.md) c728eee / Pages8ce7a7fe 운영 성공. UI7·타입·Lint·Build PASS, 원격 일치. APP/평가/학생데이터 변경0.

2026-10-26 WEB 첨부 버튼 크기 보완: 5da2d0e, Build PASS·운영 화면 작은 왼쪽 버튼 확인. [상세](essay-web-studio-ui-20261026.md).

2026-10-26 21:19 KST: [인하 기존 Math 회차 복구](inha-photo-extraction-20261026.md#2026-10-26-2119-kst--기존-math-회차-운영-복구). Q1보존·Q2/Q3완료·History·원예약1Credit consume1건. Provider2호출, 코드/배포/직접SQL0. 과거 출력 거절조건 미확정; 재발 해결 완료로 보고하지 않음. 계약검사74PASS.

2026-10-26 WEB 성장·기록·결과 통합: 52fbe54 / Pages24c0341c production success. 24검사·타입·Lint·Build PASS, PC/400px 및 기존 결과 조회. Provider/DB/Credit쓰기0. [검증 제한·복구](essay-growth-history-ui-20261026.md).

2026-10-26 WEB 기록 상단5개/접기·전체너비 결과·인쇄/공유: 82fec56 / Pages50b64a7f, 운영표시 확인·8검사 PASS. [후속](essay-growth-history-ui-20261026.md#2226-후속--전체-너비-결과-및-내보내기).

2026-10-26 WEB e669cbc: 기록 버튼4개 한 줄·중복 검색창 제거·시험 목록 PC한 줄. 운영표시 및 UI5/Build PASS. [기록](essay-growth-history-ui-20261026.md).

2026-10-26 관리자 Credit P0: 승인 조회RPC 적용·사후7true, WEB584a914/Pages89246b7e production success. 서버목록/검색/정렬/상세/지급폼 운영확인, 지급0. 48검사·타입·Lint·Build PASS. [P1 검토·복구](admin-credit-directory-20261026.md).

2026-10-27 전체 대학 연결 감사: 42Catalog/공개조회후보126, WEB730d74a·Pages62435975 성공. Native 동적 PDF/API 통합·개발APK PASS, 실기기 미확인. 신규 대학 확대 미완료, Provider/SQL/Credit쓰기0. [상세](essay-all-university-standby-20261026.md).

## 2026-10-27 — 미완료 대학 실행 연결 및 로그인 복구
동국·숙명·숭실 신규9회차24문항, 기존 부분4회차8문항 확장 적용. Owner 승인 historical-reader 정확한4digest 호환 적용. WEB 공개 빌드 설정 누락 로그인 장애를 기존 설정 재빌드로 복구, 일반 계정 카드/PDF 확인. Provider/Credit0, 전체 STANDBY 미완료. [상태·재실행 금지 SQL·복구](essay-all-university-standby-20261026.md#2026-10-27--동국숙명숭실-미완료-연결-복구-진행-중).

- 2026-10-27: 일반계정 숙명2026수시 인문1회차의 전체2문항·PDF4페이지·입력저장·활성버튼·서버1Credit부분제출확인창 PASS. 최종제출 없이 취소하고 자체 UI 확인 문구만 원상복구. APP 기기미감지·광운/가천 등 미완료는 [전체대학 현황](essay-all-university-standby-20261026.md)에 보존.

### 2026-10-27 — 한국항공대 추가 P0 연결
사회4회차/8문항 기존ID로 운영 연결, 일반계정 PDF·저장·버튼·서버1Credit 확인창 PASS. 실제 제출/Provider/차감0. SQL정규화 전 digest로 인한 공개조회503을 운영 확정값 반영으로 복구. WEB91c19ea/Pagesd1249daa, Worker18813be0. 사회2023/수리10 보류, APP미확인, 광운 잔여. [근거·재실행금지·복구](essay-all-university-standby-20261026.md#2026-10-27--한국항공대-사회-4회차-web-standby).

2026-10-27 성장 공통 UI: 1/2회 막대·3회 이상 펼침 꺾은선/결과링크, 기준ID별133명명·537검수대기. WEBc1465e9/Pages1a61c3f7 success·remote일치. 기존14일1회 무료/최근50조회 유지. 일반계정 실화면 대기, Provider/DB쓰기0. [근거·제한·복구](essay-growth-history-ui-20261026.md#2026-10-27--공통-성장-그래프-이력표시명).

## 2026-10-27 — 베타 대학 범위 확대·자산 대조
Owner 추가 범위를 기존 전체 대학 문서에 반영. 운영 Registry 읽기와 materials 파일 대조: 이화/부산은 기존 자연만, 덕성/국민0, 경북 자연1. 추가 장문형 자료 미발견으로 대기. 광운 인문22PDF를16회차 후보로 중복·분할 정리(아직 미연결). 가천39파일·17Registry 실행0 유지. 신규 STANDBY/배포/SQL/Provider0; P0 마감 미완료. [범위·실측·재개](essay-all-university-standby-20261026.md#2026-10-27--베타-출시-전-범위-확대와-자료-대기).

### 2026-10-27 — 등록 자연계열 목록 노출·첨삭 보류
- WEB 공통 계열 바로가기 추가. 광운 자연2022모의1회차2문항 확인, 인문16회차 보존. 인하 자연 목록·문제보기·비활성 버튼 운영 확인.
- 관련22테스트/Typecheck/Lint/Build PASS. WEB `0edff64` push/remote 일치, Pages `db3fdb12` 배포. DB·Worker·APP·Credit 변경 없음.
- [정책·운영 증거·복구](essay-all-university-standby-20261026.md#2026-10-27--자연계열-시험-목록과-첨삭-공개-분리).

### 2026-10-27 — MY 프로필·관심 대학 최종 보정
- 학년 라디오5/학교 독립 저장/학년별 지원 노출, 관심5개 4초 안내, 카드·구분선·여백 개선. 기존 데이터 보존.
- 45 tests·Typecheck·Build PASS, Lint 오류0/기존 경고4. Production PC/400px 확인, 실제 학생 저장·차감0.
- WEB `a5ec76d` push/remote 일치, Pages `a68022fe`. [정책·검증·롤백](my-college-management-20261026.md#2026-10-27--프로필-라디오학교-독립관심-대학-제한-안내).

### 2026-10-27 — 수리 사진 입력 회귀 복구
- 공개 승인과 사진 입력 capability 분리, KAU 공학/이학 보류 정리, 상단 붉은 안내/하단 비활성 버튼, 대학 찾기 외곽선·그림자. WEB3b4cc9b / Pages808ef7c7 배포·remote일치.
- 관련23검사·Typecheck·Build PASS/Lint기존4경고. 운영 광운·KAU·인하·한양 입력 확인. Provider/차감/DB쓰기0. 숙명 전체 확장 미완료를 명시. [근거·롤백](essay-web-studio-ui-20261026.md#2026-10-27--첨삭-보류와-사진-입력-계약-분리).

- 2026-10-27: WEB 입력유형/공개상태 독립 공통 수정. Registry26대학363회차1,014문항(IMAGE483/TEXT531), 불일치241→0/미확정0. 기존928계약 재사용·잔여86대조. 관련26검사/Typecheck/Lint/Build 통과. WEB2f838c2/Pagesf9e0e83f 운영 확인. DB/Worker/APP/SQL/Provider 변경·실행0. [근거·검증 범위·롤백](essay-web-studio-ui-20261026.md#2026-10-27--전체-registry-입력-유형-전수-보완).


## 2026-10-28 — 건국 Worker claim 이후 장애 재현·수정 준비

운영 건국2024인문사회Ⅰ reserved/2문항/checkpoint0/1Credit예약 유지 확인. 배포202f8f62와 동일 코드+고정package에서 공식기준4576자가4000제한으로 Invalid TEXT 재현. 입력기준만 공식근거와같은100000상한, 원문/출력검증/정산불변. Mock65·격리Credit18 PASS, 실제Provider/운영쓰기0. 로그비활성으로당시예외/호출영수증미확인. Production배포/기존run복구/APP통합별도승인대기. [근거·제한·롤백](essay-worker-incident-20261028.md).


## 2026-10-28 — Owner 승인 Worker 입력검증 Production 배포

코드e934240 Push, 기존72모듈 중live_worker.py만 교체·71동일. Worker451b8cae/배포775f74de100% 확인, bindings14/Secret5상속/runtime설정보존. 회귀65PASS·재다운로드코드4576자2문항/답안hash/출력제한PASS. 기존run reserved/checkpoint0/1예약동일, DB쓰기·Provider·평가·APP변경0. rollback202f8f62조회가능, 미실행. [배포근거·다음승인](essay-worker-incident-20261028.md#production-적용--owner-승인-2026-10-28).
## 2026-10-28 — APP 인문논술 LAB UI/UX 개선 (BETA)
Claude APP 전용 worktree(`claude/essay-app-beta-uiux-20261028`, 기준 733bad7, Flutter 3.47.6/fvm). 11개 UI/UX 개선: 제출 확인창 간소화(제목+작성 문항 수+서버 확정 Credit 출처 1줄+[돌아가기]/[첨삭 시작]; quote/expectedGrant/409 재확인·예약·차감 계약 보존), 명시적 임시저장 버튼, 첨삭 진행 프로그레스바(제출→첨삭 중→결과), 전용 성장 분석 화면 `/lab/essay/growth`(기존 before→after 비교 계약 재사용·임의 수치/시험 간 평균 없음·최근 50회차 범위 고지), MY→성장 분석 이동, 차분한 네이비 BETA 배지(논술 LAB 진입·MY·성장 분석), 결과 화면 종합 평가 선두 재구성·중복 문구 제거·결과 오프너 공유, 베타 Credit 안내 축약.
수정 파일: `lib/shared/widgets/shell_widgets.dart`, `legendstudy_lab_entry.dart`, `lib/features/lab/score_summary.dart`, `lib/features/credits/{essay_credit_source,essay_beta_credit}.dart`, `lib/features/essay/{essay_pages,source_catalog_page,shared_history_page}.dart`, 신규 `lib/features/essay/essay_growth_page.dart`. 테스트: 신규 `test/essay_growth_ui_test.dart`, `test/essay_credit_source_test.dart` 보강.
검증: `fvm flutter analyze` 0건, `fvm flutter test` 1136 PASS/7 skip/0 fail. WEB·DB·Worker·Credit·History 변경0, Flutter Native UI 유지. Owner 실기기 검수 전 Codex 브랜치 미병합. 코드 커밋 4985818. [설계 맥락](essay-growth-history-ui-20261026.md) · [베타 Credit](essay-beta-credit-design-20261027.md).

### 2026-10-28 — APP 실기기 검수 1차 수정 (논술 LAB 메인·시험 선택)
Owner 실기기 검수 2번 항목 한정. (1) 시험 선택 후 문항 미선택 CTA를 '문제 선택'으로 표시 — REVIEW_REQUIRED 시험이 문항 선택 전 '서비스 준비중'으로 오표기되던 문제 수정. 문항 선택+첨삭 불가는 '첨삭 서비스 준비 중', 대학 전체 보류(isUniversityServicePreparing)는 기존 '서비스 준비중' 유지. 공개 판정은 기존 isUniversityServicePreparing+verification 계약 그대로, 특정 대학 수정 없음. (2) 논술 LAB 상단 메뉴에 '나의 논술랩'(→ `/lab/essay/growth`, 기존 성장 분석 화면 재사용) 추가. (3) Credit 표시 '사용 가능 크레딧 N개'→'현재 크레딧 N개'(조회·계산 로직 불변).
수정: `lib/features/essay/source_catalog_page.dart`, `lib/features/credits/credit_balance.dart`. 테스트 갱신: `test/{source_catalog_widget,essay_multi_selection,ux_cleanup}_test.dart`.
검증: `fvm flutter analyze` 0건, `fvm flutter test` 1136 PASS/7 skip/0 fail. WEB·DB·Worker·Credit·History 변경0, Flutter Native UI 유지. BETA 배지·대학 목록·답안 작성·임시저장·제출·정산·결과·성장 그래프 미변경. 코드 커밋 68d89ff. Owner 실기기 검수·승인 전 다음 단계(답안 작성 화면) 미진행, Codex 브랜치 미병합.

### 2026-10-28 — APP 2차 검수 step 1: 자연·수리논술 첨삭 준비 중 안내
- 발견 문제: 자연·수리논술(사진·수식 답안) 시험을 선택하면 답안 작성 화면까지 진입해 작성한 뒤에야 첨삭이 불가능함을 알게 됨(건국 Worker 장애와 별개의 APP UX 결함).
- 원인: 사진·수식 문항의 첨삭 공개 여부(Math 평가 공개)가 작성 영역에 안내되지 않음. WEB은 [공개 승인과 사진 입력 capability 분리·상단 붉은 안내](essay-web-studio-ui-20261026.md#2026-10-27--첨삭-보류와-사진-입력-계약-분리) 정책을 이미 적용. APP은 미반영.
- 수정: `_SourceWriter`(문항별 작성 위젯) 작성 영역 상단에 차분한 붉은 안내(연한 붉은 배경·붉은 테두리·진한 붉은 제목) 추가. 제목 "수리논술 첨삭 서비스 준비 중", 본문 "더 정확한 풀이 분석과 단계별 코칭을 위해 서비스를 개선하고 있습니다. 첨삭 서비스는 준비가 완료되면 제공됩니다."(사용자 화면 'AI' 문구 미사용 정책 준수). 노출 조건은 대학·계열명이 아니라 기존 공개 정책 — `mathEvaluationAvailableProvider`(gateway.available) + 해당 Registry 문항 ID의 published `leaf_id` — 로 판단하며, 사진·수식(`inputMode=='image'`) 문항이 공개 전일 때만 표시. 입력 유형과 첨삭 공개 상태를 분리하여 TEXT 문항·혼합(상경) 시험의 입력 계약·공개 정책은 불변. 제출 차단은 기존 서버/`_ExamSubmit`/`MathExamSession` 계약 그대로 두고 안내만 선제 노출.
- 수정 파일: `lib/features/essay/source_catalog_page.dart`(안내 위젯 `_ServicePreparingNotice` + 공개 정책 감지). 테스트: 신규 `test/essay_service_preparing_test.dart`(image 문항 안내 노출·text 문항 미노출), `test/source_catalog_widget_test.dart` image-first 재진입 복원 검증에 스크롤 보강(안내로 작성 영역이 길어진 레이아웃 대응).
- 검증: `fvm flutter analyze` 0건, `fvm flutter test` 1138 PASS/7 skip/0 fail. WEB·DB·Worker·Credit·History 변경0, Flutter Native UI 유지.
- Codex 통합 주의: `source_catalog_page.dart`는 Claude 담당 UI. Worker 장애(건국 등)와 APP 상태 관리 개선(지시서 §12: 100초 폴링·runId 복원·완료 후 결과 연결)은 후속 단계로, 이번 커밋에 미포함.
- 코드 커밋 0fc745e. 롤백: `git revert 0fc745e`. Owner 실기기 검수·승인 전 step 2(문항별 아코디언) 미진행, Codex 브랜치 미병합.

### 2026-10-28 — APP UI/UX 전체 구현 (단계별 승인 폐기, 일괄 구현)
Owner 최종 지시로 단계별 검수 절차를 폐기하고 전체 요구사항을 일괄 구현했다. Claude 전용 worktree(`claude/essay-app-beta-uiux-20261028`, 기준 5eca473)에서만 작업, Worker 장애는 Codex 담당이라 미수정. WEB·DB·Worker·Credit·History·Registry·인증 계약 변경 0, Flutter Native UI 유지.

**구현(§ = 지시서 항목):**
- **§3 자연·수리논술 준비 중 안내** — 작성 화면 내부 배너를 폐기하고, 시험·계열 선택 직후(문항 선택·작성 전) `_SourceSelection`에 붉은 안내를 노출. 판정은 대학·계열명이 아니라 기존 공개 정책(`mathEvaluationAvailableProvider` + 해당 Registry 문항 ID의 published `leaf_id`)으로, 사진·수식(`inputMode=='image'`) 문항이 공개 전일 때만. 입력유형↔공개상태 분리로 TEXT·혼합 시험 정상. 문구 'AI' 미사용.
- **§4 문항별 아코디언** — 작성 화면의 문항 드롭다운 폐기, 아코디언으로 교체(`_SelectedAnswerWriter`+`_AccordionItem`). 문제 1 기본 펼침·동시 하나만·전환 시 답안/드래프트/사진 보존(Offstage로 마운트 유지)·문항별 자동/수동 저장 유지·완료 체크 표시·헤더 52dp. 평가/제출 데이터 구조 불변.
- **§5 임시저장 UI** — 버튼이 먼저, 상태는 버튼 아래. 기본 회색 테두리→누르는 동안 네이비 채움, 성공/실패 피드백, 누르기 전 '저장됨' 미표시, 편집 시 갱신. 자동 저장·복원 계약 유지.
- **§6 제출 확인창** — 정보구조 유지(제목+작성 문항 수+Credit 출처 1줄), 제목 위계·아이콘·여백·버튼 크기/간격 개선. Credit 계약 불변.
- **§7 첨삭 진행 화면** — 상태를 핵심으로 재구성: 큰 제목 '첨삭을 진행하고 있어요', 단계바 [제출 완료]→[첨삭 중]→[결과 준비], '잠시 쉬어가세요', 문제별 상태+구분선, 시험명 중복 제거, [처리 상태 새로고침]/[나의 첨삭 기록]/(완료 시)[첨삭 결과 보기]. 실제 서버 상태만, 임의 진행률/완료시간 없음.
- **§8 APP 상태 관리** — 제출 시 runId를 제출키와 함께 보존, 재진입 시 `restoreInFlightRun`으로 동일 run 폴링 재개(재요청·재제출 없음). 100초 컷오프 제거→3s/10s/30s backoff, `WidgetsBindingObserver`로 백그라운드 일시중지·복귀 시 즉시 조회. 완료→결과 연결, 실패→기존 서버 계약.
- **§9 첨삭 기록 문항 번호** — Registry 라벨 우선, 없으면 run의 `question_ids` 실제 순번 '문항 N'(임의 번호 금지). 공용 헬퍼 `essayExamQuestionLabel`.
- **§10 사진 크롭** — 로컬 크롭 화면(`answer_image_crop.dart`, dart:ui만, 패키지/이미지 API 추가 없음): 촬영/선택→자유비율 크롭(코너 핸들)→미리보기→[다시 자르기]/[다시 촬영]/[첨부하기], 취소 시 기존 보존. 원본 해상도·방향 유지, PNG 출력. 기존 저장·업로드 계약·AnswerImagesInput 유지. 카메라/갤러리 모두 적용. OCR/Math 엔진 불변.
- **§11 논술 LAB 상단 메뉴 한 줄** — [나의 첨삭 기록][나의 논술랩] 왼쪽 + 현재 크레딧 오른쪽, FittedBox 균일 축소로 넘침·잘림 방지, 아주 큰 배율만 2행 폴백. 서버 잔액 사용(조회 전 숨김). 이동 경로·BETA 배지·대학 목록 유지.
- **§12 성장 분석 보존** — 기존 `/lab/essay/growth`·MY→성장·상단 '나의 논술랩'→성장 이동 유지(재생성 없음).

**수정 파일:** `lib/features/essay/source_catalog_page.dart`(§3·4·5·6·7·8·9·11), `shared_history.dart`·`shared_history_page.dart`·`round_history_actions.dart`(§9), `answer_image.dart`·신규 `answer_image_crop.dart`(§10). 테스트: 신규 `test/{essay_service_preparing,answer_image_crop}_test.dart`, 갱신 `test/{source_catalog_widget,essay_multi_selection}_test.dart`.

**검증:** `fvm flutter analyze` 0건, `fvm flutter test` 1141 PASS / 7 skip / 0 fail. 360/390/430 레이아웃·아코디언 전환·저장/복원·TEXT/IMAGE 분리·준비 중 안내 전체 흐름·문항 번호 회귀 포함.

**자동화 미검증(실기기 QA 필요):** (a) 시험 제출/상태조회 HTTP 경로(ExamSubmissionGateway)는 기존 모킹 하네스가 없어 §7 진행·§8 runId 복원은 코드리뷰/analyze로만 확인. (b) 크롭 래스터화(적용→미리보기→첨부 PNG 인코딩)는 headless 엔진 미지원으로 열림·컨트롤·다시 촬영·취소만 테스트. (c) Google·Apple 로그인 버튼 미노출은 별도 후속(인증 구조 미변경).

**Codex 통합 주의:** 모든 변경은 `claude/essay-app-beta-uiux-20261028` 한정, Codex 폴더/브랜치 미수정·미병합. Worker 복구와 충돌 가능 지점 없음(APP UI·상태조회·화면이동만, 기존 Gateway/RPC 계약 유지). 충돌 가능 파일: `source_catalog_page.dart`(Claude 담당 UI). 최종 통합은 Codex.

**Commit:** 0fc745e(§3 1차) → d6fdd6e(wiki) → ebdc058(§3 재배치·§5·§6·§9·§11) → aeea9a0(§4) → fcafb83(§7·§8) → c61a898(§10). **롤백:** 범위별 `git revert <sha>` 또는 `git reset --hard 5eca473`(이번 일괄 작업 전체 되돌림, 로컬 한정). Owner 실기기 검수 대기.

### 2026-10-28 — APP 실기기 검수 후속 수정 (2차 일괄)
Owner iPhone 실기기 검수에서 발견된 P0/P1을 일괄 수정. 기존 PASS 기능(상단 메뉴·아코디언·임시저장·간결 Credit 확인창·문항 번호·사진 크롭 등) 미변경. WEB·DB·Worker·Credit·History·Registry·인증 계약 변경 0.

- **§1 (P0) 자연·수리논술 준비 중 안내 전수 불일치** — 발견: 건국 모의 자연만 안내 표시되고 건국 수시 자연·동국·경희·고려 자연은 미표시. 원인: 1차 판정이 `inputMode=='image'`에 의존했으나 `inputMode`는 UI 선호값이며 **Registry browse 투영에 없어** 다수 시험에서 누락(WEB에서도 동일했던 버그). 수정: 판정을 서버 **서비스 가능 시험 집합(`serviceExamIdsProvider` = service-status)** 기준으로 변경 — 들어갈 수 있으나(대학 보류·REVIEW_REQUIRED 아님) 서비스 가능 집합에 없는 시험은 준비 중으로 안내. 집합 미수신(로딩/오류) 시 거짓양성 방지로 미표시. 대학·계열명·inputMode 비의존. 안내는 비차단(공개 TEXT 문항 작성/제출 유지).
- **§2 (P0) 첨삭 진행 화면 분리** — 첨삭 요청이 접수되면(run in-flight) 리뷰 Bottom Sheet를 **진행 전용 뷰로 전환**(답안 확인·시험명·답안 수정 숨김). Bottom Sheet 중첩 없음. runId 복원·backoff 폴링·생명주기(§8) 유지.
- **§3 (P0) 답안 확인 화면 정리** — 시험명 1회만(대학명 + "2025학년도 수시논술 · 인문사회Ⅰ" 한 줄), 문항 간 진회색 구분선, [답안 수정][첨삭 요청] 나란히(제출 라우터가 렌더; math 경로는 답안 수정 상단 배치).
- **§4 (P0) 다시 써보기·재첨삭 연결** — 결과 화면 라벨 '문항 정보 확인 중' → `essayExamQuestionLabel`(Registry 라벨/실제 문항 번호)로 수정(APP). **재작성 진입 '작성 자료 확인 못함'은 Backend 범위**: `essay_exam_history` run이 `sourceUniversityId`/universityId를 포함하지 않고 STANDBY/보류 시험이 기본 `/api/essay/catalog`에 없어 APP이 재작성용 시험을 해석할 수 없음. 필요한 Backend 변경(Codex): run 페이로드에 대학 식별자(또는 시험 메타/문항) 포함하거나 사용자 보유 이력 시험을 카탈로그에 포함. APP은 DB/Worker 미변경, 기존 답안·lineage·Credit 보존.
- **§5 (P1) 성장 분석 UI** — 시험별 접이식 카드(제목 "대학명 · 시험명"), 최신 시험 펼침·이전 접힘, 펼칠 때만 비교 리포트 지연 로드. 5개씩 렌더·하단 스크롤 시 +5(이력 조회는 기존 50 상한). 동일 시험 다회차 한 카드. 실제 평가만·시험 간 혼합 없음·빈 상태 정직.

**수정 파일:** `source_catalog_page.dart`(§1·§2·§3), `shared_history_page.dart`(§4 라벨), `essay_growth_page.dart`(§5). 테스트: `essay_service_preparing_test`(serviceExams 기반 재작성), `essay_growth_ui_test`(카드·페이지네이션) 갱신.
**검증:** `fvm flutter analyze` 0건, `fvm flutter test` 1142 PASS / 7 skip / 0 fail.
**자동화 미검증(실기기 QA):** 시험 제출/상태조회 HTTP(§2 전환·§8 폴링), 크롭 래스터화. §4 재작성 Backend 해결 전까지 STANDBY 시험 재작성은 안내 메시지로 graceful 유지.
**Codex 통합 주의:** `source_catalog_page.dart`는 Claude UI. §4 재작성은 Backend(run 페이로드/카탈로그 범위) 선행 필요 — Worker 복구와 함께 검토. 기존 Gateway/RPC 계약 유지.
**Commit:** 6a0f040(§1·§2·§3·§4 라벨) → 04ea3a5(§5). 롤백: 범위별 `git revert <sha>`. Owner 실기기 재검수 대기.

## 2026-10-30 — Analytics v1.0 (Claude, 독립 신규 과제)

베이스 `codex/essay-evaluation-stability-p0-20261029`(`21f1569`, 최신 안정). GA4=행동·퍼널 / PostgreSQL=공식 집계 역할 분리([P0 계약](analytics-p0-launch-contract.md) 준수, Owner 2026-10-30 확정). 상세: [구현 문서](analytics-v1-implementation-20261030.md).
**신규:** `lib/features/analytics/**`(추상 AnalyticsService·Noop·Firebase·providers·guard·events·대시보드 domain/data/providers/presentation), `supabase/candidates/analytics_admin_reporting_20261030/**`(관리자 전용 집계 RPC 8개+precheck/postcheck/rollback, pglast PASS, 미적용), `test/analytics_event_test.dart`·`test/analytics_dashboard_gate_test.dart`.
**수정(최소):** `main.dart`·`app_config.dart`(ANALYTICS_ENABLED 플래그·부트스트랩 override·app_open), `router.dart`(`/my/admin/analytics`), `admin_feedback_page.dart`(진입 카드), `lab_page.dart`·`essay_growth_page.dart`·`credit_purchase_page.dart`(이벤트 호출만), `pubspec`(firebase_core ^5.1.0·firebase_analytics ^13.0.1+transitive만, 기존 핀 불변).
**개인정보:** sanitizer allowlist+forbidden 제거·100자 cap, 답안/평가/인증/PII 미전송, fire-and-forget(제출 미차단), Noop 기본.
**검증:** `fvm flutter analyze` 0건, `fvm flutter test` 1241 PASS / 7 skip / 0 fail. GA4 실수신=미검증(Firebase 미연결).
**범위 준수:** 평가 엔진·Worker·Provider·Credit 정산·결제 계약·History 원장·기존 UI/UX·수리 엔진 불변. 운영 DB 미적용(Owner 적용 패키지). 새 평가 실행0. Codex 브랜치 직접 commit 없음.
**Codex 통합 주의:** 핫 파일(`pubspec*`,`router.dart`,`admin_feedback_page.dart`,`lab_page.dart`,`essay_growth_page.dart`,`credit_purchase_page.dart`)은 추가 위주 → 충돌 시 추가분만 재적용. 미완료 행동 이벤트는 1줄 패턴으로 보완(구현 문서 §2).

## 2026-10-30 — Codex Analytics v1 integration

Claude 0047186/ccae6bd를 최신 APP에 통합, UI 보존. 행동 이벤트/Noop/관리자 fail-closed 보강. 운영 SQL은 미적용 후보. [검토·검증·미검증·롤백](analytics-v1-implementation-20261030.md#codex-integration-review--2026-10-30).

- 2026-10-31 숭실 v3 최종 검증: PDF5행/가점 PASS; 현재 운영은 별도 v3 두 문항으로 로컬 v2 기반 후보 직접 적용 BLOCKED. run4/checkpoint40/Credit4 해시 불변. 전체 APP1267/WEB1395 PASS(SKIP 별도), 적용·역사본 보존·롤백 절차 기록. [상세](rubric-structure-fix-20261031.md#숭실-v3-최종-검증--2026-10-31).

## 2026-10-31 — TASK05 LAB feedback

기존 feedback 원장 재사용, APP/WEB 제출·관리자 처리·통계·Owner 검수 연결 및 SQL 승인 후보. [검증/제약/활성화](essay-feedback-reports.md). 운영 적용·Provider 호출 없음.

## 2026-11-01 — TASK06 비용·장애 모니터링
기존 관리자 운영 화면에 5탭·공식 관리자 RPC·Credit 원장 조회·불변 추정 단가·내부 경고 후보. 운영 source SELECT 확인, 로컬 권한/불변/동시 경고/롤백 검증. 운영 SQL·WEB 미적용. [상세/검증/잔여](essay-operations-monitoring.md).

## 2026-11-01 TASK08

Analytics exam/currency/refund/recovery contract corrected; isolated SQL19 groups and local Auth/admin/notice smoke verified. Signed TEST iOS33 prepared. Shared APP/WEB evaluation environment and Owner acceptance incomplete; HOLD. No production mutation. [Evidence and handoff](essay-beta-integration-task08-20261101.md).

## 2026-11-01 TASK09

Shared TEST notices/feedback/admin and restricted Cloudflare Preview verified; original TEST Credit rows unchanged, standard TEST signup +3 observed. Beta predecessor schema and TEST Gateway/E2E incomplete, HOLD. No production mutation. [Evidence](essay-shared-test-task09-20261101.md).

## 2026-11-01 TASK09-B

Math-only session dependency separated from TEST beta installation; canonical v2/retry/admin installed inactive after local owner-preserving clone validation. Real Auth found/fixed clock helper ACL omission; Owner200/student403/anon401, disabled claim verified, Credit fingerprint unchanged. Gateway/evaluation/build incomplete; HOLD. [Evidence](essay-shared-test-task09-20261101.md#task09-b--humanities-prerequisite-separation-2026-11-01).

- 2026-11-01 TASK09-B addendum: [공통 TEST 검수](essay-shared-test-task09-20261101.md)에 관리자6개 메뉴·권한 gate·오류 상태 구분 기록. WEB1cdcb3a TEST Preview2b56f66b,1478PASS/4SKIP; 운영 변경 없음. Analytics WEB/평가Gateway 미완료로 PARTIAL/HOLD.

## 2026-11-01 TASK10 — 단계별 통합 분석

WEB37850ec 기존 관리자/RPC 재사용·KST/원장 범위 명시·선택형 만족도 OFF. 전체1492PASS/4SKIP, lint0errors/5warnings, TS/build PASS. 만족도 SQL 격리 설치·ACL·rollback 회귀 PASS. Owner 두 GA4 조회 결정, 기존396674471 확인/LAB 및 서버인증 미확인. 품질6수치/APP 등 미완료, 운영 변경 없음. [상세·승인 후보·연결 안내](admin-integrated-analytics-task10.md).

### TASK10 restore budget: 이전 current-status 원문 보존

## 2026-10-24 P0 — 묶음 적용·숭실 WEB/APP PASS / 전체서비스 미완료

Owner normal-batch-01 적용·독립사후14true. 건국·성균·숭실6시험7문항 일반공개 연결, 정책상 공개5→12. 숭실2026Q1 최초1/무료재첨삭0 settled·실패0 released, WEB History 복귀갱신/근거/성장2→5 확인; GalaxyS8 build2026102401 동일항목 및 성균2교시PDF Owner PASS. 기존ID/정책/Credit/History 보존. Worker c3fb54be 계약 명확화 후 독립검수8PASS. WEB87abdd6/40c5085a는 공개 빌드설정 누락 중간배포를 복구하고 일반계정 로그인/PDF 재확인. Secret 변경0.

전체157시험512문항/154묶음 초안, profile423/미상속89, 공식매핑430/텍스트398, FULL23/DIAGNOSTIC0/REVIEW489 유지. 신규 대표E2E1이며 신규7개 개별E2E 아님. SWUQ2 제출키 충돌 수정·최초1Credit 완료, 무료재첨삭 품질차단/0Credit released. 대학단위 진행·다음 건국21시험58문항. 489원인 자동분류, 미상속89/37묶음 중17개 호환후보 확보(미반영), 고려12원문추출 회복(미승인). 숭실 제출화면 완료 전 대기 안내, 전체 연결 미완료. 이번 운영Provider6회·58,587/10,493tokens·비용NULL 미확정; private229회/추정USD22.987344/불명2 별도(프로필검토30회 추가). [현재 결과·실패명세](essay-batch-service-20261023.md#2026-10-24--normal-batch-01-적용-및-숭실-대표-운영-검증). 기존 성공SQL 재실행 금지.


## 2026-11-01 — TASK10 GA4 pre-build readiness

기존31/14 계약 재사용, WEB opt-in/host·PII guard/manual pageview 및 관리자 수집/조회 상태 분리. APP analyze0,1306PASS/7SKIP; WEB TS/build PASS,lint0errors/5기존warnings,1509PASS/4SKIP. 실제 GA/Firebase 수신 및 reporting 미연결: PARTIAL/HOLD. 운영/DB/Provider/결제/native최종빌드 없음. [설정·증거·Owner 체크리스트·롤백](admin-integrated-analytics-task10.md#task10-ga4-integration--pre-build-readiness--2026-11-01).

- 2026-11-01 TASK11: 관리자 메뉴·학습 읽기 집계·Student360 재사용, TEST 권한 검증. 운영 변경 없음. 전체 요구 PARTIAL/HOLD; [상세](admin-data-task11.md).

## 2026-11-01 — TASK11-F 관리자 실제 연결 검수
- TEST 기존 operations/analytics/release 보고 SQL 재사용; 30메뉴 PC/모바일·학생/비로그인 차단 확인, RPC48·격리DB45 PASS. Student360 legacy 실패 격리 및 모바일 grid 수정. APP1306/7SKIP, WEB1519/4SKIP.
- TEST 학생 로그인 profile bootstrap의 가입 +3 자동 지급 발견: 원장 불변 FAIL, 기록 보존. 운영 미변경. 검수 권한·legacy RPC·GA/실평가 대기로 HOLD. [상세 및 메뉴표](admin-data-task11.md#task11-f-final-integration--2026-11-01).

## 2026-11-01 — TASK12 공식 홈페이지 출시 전환
- 기존 정적 홈페이지·브랜드 재사용, 스토어 CTA/인문논술 안내/안전 Analytics 적용. WEB1523 PASS/4 SKIP, TS/lint/build 검증. 운영 배포 HOLD, GA4/실기기 미검증. [변경·URL·복구·Owner 검수](official-home-launch-task12.md).

## 2026-11-01 — TASK11-G 관리자 운영 배포
- Owner read-only 승인: 보고9RPC/기존 admin helper 연결, 원장/Worker/Credit 정책 보존. WEB 관리자만 overlay,30메뉴 실제 클릭 검증. legacy last_24h 호환·sticky 긴 메뉴 수정. WEB1525PASS/4SKIP, TS/build PASS, lint기존5warnings.
- 실제 운영 배포9c505258, WEB9f29bb8; 학생 페이지 hash/설정 불변. 베타·공지·피드백 쓰기SQL/GA/성적/인사이트 승인 미완료로 PARTIAL. [메뉴표·권한·증적·롤백](admin-data-task11.md#task11-g-production-integration--2026-11-01).

## 2026-11-01 — TASK12-B 공식 홈페이지 승인 운영 배포
- Owner 명시 승인으로 home만 배포: source442baf9 → production1b3063af-ea6f-4189-9ac5-7ad478004974. 기존4104f06d 보존, home설정/LAB배포 불변 대조. 정적 build/verify 및 운영 Chrome PC/모바일·스토어·LAB·정책 링크 PASS. GA4실수신/실기기 미검증. [배포·근거·롤백](official-home-launch-task12.md).

## 2026-11-01 — TASK14 beta store release
- source b4dea2f, iOS/Android1.0.1(34) signed builds/upload SUCCESS; 1306PASS/7SKIP/analyze PASS. Apple processing completed, existing Owner Internal QA group linked; Play internal draft with size warning. iPhone installation PASS, runtime pending.
- Production beta-v2/notices absent (read-only verified), beta candidate precheck PASS only. Review BLOCKED; no public release or operational policy mutation. [Artifacts, runtime evidence, blockers and rollback](final-store-rc-1.md#task14--beta-store-release-candidate-2026-11-01).

### TASK14 Owner iPhone acceptance follow-up — 2026-11-01
- Owner “조회 완료 pass”: iPhone1.0.1(34) 실행·기존 로그인·자료 검색/PDF·저장·학습 타이머·기존 첨삭 결과 조회를 Owner-reported PASS로 기록. 신규 평가/결제/Android/별도 Apple 인증·삭제·동기화 검증으로 확대하지 않음. 운영 beta-v2/공지 미설치로 REVIEW BLOCKED 유지. [범위·잔여 차단](final-store-rc-1.md#task14--beta-store-release-candidate-2026-11-01).

### 2026-11-01 — TASK14-B
Owner 승인 범위의 Production beta-v2/notices 후보 설치·postcheck PASS, private backup 확보·9원장 불변 검증, 공지2건 게시. 베타 campaign 미활성. Owner 기기 피드백: MY 희망대학 경로 혼선/학교 해제/LAB 서비스 구분 결함을 수정; 추가 기기 항목 PASS로 추정하지 않음. [근거·복구·잔여 차단](final-store-rc-1.md#task14-b--scoped-backend-installation-and-owner-ux-defects).

- 2026-11-01 TASK14-B: Owner MY/LAB 결함 수정,1310PASS/7SKIP/0FAIL·Analyze PASS.1.0.1(35) iOS/Android 빌드·업로드,34보존. 공지2건 게시/베타활성화 대기; 과거9원장 해시 보존과 동시 가입+3 분리. [최종 증적·남은 WEB/실기기 차단](final-store-rc-1.md#build35-and-final-invariant-follow-up).

## 2026-11-01 — TASK14-B beta onboarding

Entry/start changed to read-only status; existing claim moved to initial-submit quote flow. APP/WEB optional hide preference retains quota display. Additive status RPC isolated-tested and installed; no Provider or manual Credit writes. WEB1526PASS/4SKIP, APP1310PASS/7SKIP plus focused9PASS. [Canonical contract/rollback](essay-beta-daily-v2.md#task14-b-onboarding-addendum--2026-11-01). WEB scoped deployment and APP artifact follow-up recorded in final-store-rc-1.

- 2026-11-01 TASK14-B addendum: readonly-status RPC 설치, 승인된 humanities160scope·daily1 campaign 활성화, 공지 활성화 문구 갱신, WEB LAB-only 배포·시작/숨김/원장불변 확인. APP36 서명빌드·iOS 업로드. [검증·남은 gates·롤백](final-store-rc-1.md#task14-b-addendum--read-only-onboarding-and-daily-beta-activation).


## 2026-11-02 — Owner feedback, TASK11-H/12-B/13 live rollout

Reused supplied prototype and existing official assets. Admin30routes/mobile drawer/dated searchable notices deployed119ffdb7; homeofficialbadges37497d5b; Copasinglebanner37255312. Live desktop/mobile and actualstore/policy pages verified; scoped asset/config preservation. [Admin evidence/rollback](admin-data-task11.md#task11-h-production-design-follow-up--2026-11-02), [home/company](official-home-launch-task12.md#task12-b-official-badges-and-task13-company-banner--2026-11-02). No new DB/Provider/Credit/payment operation.

APP2298eac MYroot/noticeicon/KSTcreditdates/betacopy; AnalyzePASS,1312PASS/7SKIP; signed37bothplatforms. Android37existinginternaltrackpublished; iOS37upload+existingOwnergroup confirmed; deviceacceptance tracked in [build37](final-store-rc-1.md#owner-device-feedback-build37--2026-11-02). WEB1529PASS/4SKIP,TS/buildPASS,lint0errors/5existingwarnings. No Production store review claim.

## 2026-11-02 — TASK12-B badge follow-up

Fresh production already contained four official images; old text display not reproduced. Corrected lower inherited image margin/radius and versioned CSS, added four-image artifact assertion. WEB c492334 pushed, home production5442b621 deployed/PC+mobile verified; other services unchanged. [Evidence, limits and rollback](official-home-launch-task12.md#task12-b-badge-deployment-follow-up--2026-11-02).

## 2026-11-02 — TASK14-C profile safety / availability
Owner37four-case device PASS recorded. Existing profile/targets and service API reused; draft status, department/priority editing and truthful exam counts/refresh. Production metadata read-only, no schema/data/provider/credit mutation. [Evidence and release gates](final-store-rc-1.md#task14-c-my-profile-and-lab-availability--2026-11-02).


## 2026-11-02 — TASK14-C signed38 upload checkpoint

Both signed38 artifacts built from80d135a, iOS processed successfully in ASC; Android upload/internal rollout blocked by browser file access/attachment. No review submission. Play ad-ID declaration remains unresolved; new38 device QA pending, Owner37 PASS preserved. Artifacts/hashes, exact build ID, limitations and rollback recorded in [release handoff](final-store-rc-1.md#task14-c-build38--store-handoff--2026-11-02). No runtime code or production data change in this checkpoint.


## 2026-11-02 — TASK14-C refund navigation addenda

APP75495ee settings simplified and pre-purchase policy links retained/added; next final binary required. WEB843f3a8 footer-only Production9b7a63ba verified, previous119ffdb7 rollback preserved. Terms/refund/pricing/support bodies unchanged; Owner acceptance pending. Analyze/87APP regressions and1529WEB tests pass; no ledger/DB changes. [Evidence and rollback](final-store-rc-1.md#task14-c-refund-navigation-addenda--2026-11-02).


## 2026-11-02 — TASK14-F final candidate and November priorities

Source freeze for39 includes settings refund changes; removes unnecessary transitive advertising-ID permissions while collection remains disabled. Analyze0/full1317PASS7SKIP. Actual ASC38/Play37-emptydraft checked; final builds/uploads/device acceptance still pending. Owner November strategy preserves beta cutoff and separates type development from production paid activation. [Release evidence](final-store-rc-1.md#task14-f-final-candidate--2026-11-02).


## 2026-11-02 — TASK14-F signed39 internal distribution

Same a0aa618 source built/uploaded for both platforms; TestFlight39 associated with Owner Internal QA and Play internal release6 active39, existing testers unchanged. Production review remains pending physical acceptance. Android device available per Owner; checklist and internal opt-in sent. Existing37 PASS preserved, no production data/Provider/payment mutation. [Evidence and gates](final-store-rc-1.md#task14-f-internal-distribution-checkpoint).


## 2026-11-02 — Final APP UI freeze

Owner directs removal only of ready-university beta label, preserving counts/actions/status. Existing39 cannot contain this new source; new signed build required. iOS39 requested delta acceptance recorded; Android39 device verification blocked by Owner receiving18. [Scope and release gate](final-store-rc-1.md#final-app-ui-patch-and-freeze--2026-11-02).


## 2026-11-02 — Admin school names restored

Owner-approved five NEIS-verified display-cache inserts; Production unresolved5→0, cache2→7, school-set profiles9 preserved. No profile/Credit/code/deploy changes. [Evidence](admin-member-directory.md#2026-11-02--owner-approved-school-display-cache-refresh).


## 2026-11-02 — TASK18 build configuration diagnosis

39/40 binary comparison confirms local40 missing connection/OAuth defines; Apple review error matches null auth-service path. Matching native entitlements/schemes; config precheck PASS. No auth/code change;41 procedure recorded, device reproduction pending. [Evidence and procedure](final-store-rc-1.md#task18-build-configuration-diagnosis--2026-11-02).


## 2026-11-02 — TASK18 build41 internal delivery

Owner-authorized39 config recovery: signed41, boolean-only embedded config/signature verification, Analyze0/auth36PASS. Transporter13:06KST delivered; ASC Owner Internal QA41 “테스트 중” verified. No auth code/Production changes or review resubmission. [Evidence](final-store-rc-1.md#task18-build41-owner-internal-recovery--2026-11-02).


## 2026-11-02 — Build41 Owner login PASS

Owner confirms all four login methods PASS on41; email/Apple/Google/Kakao acceptance recorded, resolving reported login blocker. No additional device/feature PASS inferred and no review resubmission performed. [Acceptance](final-store-rc-1.md#task18-build41-owner-login-acceptance--2026-11-02).

## 2026-11-02 — Notice formatting and image editor

Existing notice contract extended with paragraph formatting/private image candidate; APP41 plain fallback preserved. WEB1546PASS/4SKIP, TS/build/lint and isolated RLS/rollback PASS. Production SQL/Storage E2E/mobile/deployment pending. [Contract and rollback](notices-system.md#notice-rich-editor-candidate--2026-11-02).

## 2026-11-02 — 공지 편집기 운영 적용 및 학교명 자동 해결

Owner 요청으로 rich notice SQL/Storage와 additive member RPC 적용, WEB8a3afe3/productionbd8f7da4 배포. 기존 공지2건/프로필/환경/Functions 보존. 실제 이미지 업로드·서식 저장/재조회/보관 및 신규3학교 자동조회PASS; WEB1572PASS/4SKIP. 모바일visual미검증·APP41텍스트호환. [공지/롤백](notices-system.md#production-rich-editor-rollout--2026-11-02), [학교명/보존검토](admin-member-directory.md#automatic-school-name-resolution--2026-11-02).


## Historical: 2026-10-21 — Backend recovery gate follow-up

Private logical DB/Storage backup and isolated service-data restore verified. Full recovery remains PARTIAL pending Vault/cron restoration; exact two Production migrations not applied. Existing contract tests reused, no app/code/Provider/Credit changes. See supabase/verification/essay_service_contracts/production-plan.md.

## 2026-11-03 — Onboarding profile integrity & school search V2

- 별도 `codex/onboarding-school-search-v2`, release367bfab 기반. APP41/운영/Auth/결제 보존.
- 상태·학년 수정분 단계/skip 저장, 학교 임시선택→명시확인, 고등학교 기본/중학교 접미 판별,
  공식학교급 필터/관련도/카드/동명 구분/Reduce Motion placeholder. MY 공통 적용.
- 전체1328PASS/7기존SKIP, 최종대상23PASS, 분석PASS, iOS simulator debug PASS,
  관리자7PASS, 실제NEIS8읽기PASS, 시각/위키/차이검사PASS. DB 쓰기/배포/push 없음.
- 실계정 신규가입·재실행·관리자 E2E 및 신규 Store 빌드 Owner 대기.
  [A–R·변경파일·복구](onboarding-school-search-v2-20261103.md). Claude d0fab09 진단 원문 보존.

## 2026-11-03 — Onboarding School Search V2 final review fix

- d00ec696 기반 별도 `codex/onboarding-school-search-v2-review-fix`.
- Skip의 optional 상태/학년 best-effort와 완료 기록을 분리. 완료 실패는 화면 유지,
  완료만 성공하면 미저장 안내·입력값 재시도/계속. 일반 finish는 기존 strict 저장 유지.
- MY 학교 미설정 확인·코드쌍 NULL 복원, 상태/학년/닉네임 보존. 학교명 CTA/긴 이름 줄바꿈.
- 전체1334PASS/기존7SKIP, 대상58PASS, analyzePASS, iOS simulator debugPASS. 운영 쓰기/APP41 변경/통합/배포/push 없음.
  [최신 계약·검증·Owner 검수](onboarding-school-search-v2-20261103.md#final-review-fix).


## 2026-11-03 — 온보딩 V2 최종 통합 준비·기존 회원 정보 보완

[후속 보고](onboarding-v2-final-integration-20261103.md): 74815f64 계승, MY 누락별 선택형 안내·상태 우선·비재학생 제외·완성 숨김. 운영 읽기 집계100계정/재학생43/학교설정18; 쓰기 없음. 별도 브랜치·APP41 보존, 수리14파일 dry merge 충돌·미통합. 로컬 빌드/자동 검사와 실기기 미검증 구분, Push/배포 없음.


## 2026-11-03 — Kakao iOS 시스템 인증 세션 후보

[후속 구현](kakao-ios-system-auth-20261103.md): APP41 감사의 externalApplication 확인 → ASWebAuthenticationSession, 기존 SDK PKCE/세션 유지. 취소/재시도/중복/계정·callback 가드 추가, 다른 Provider 보존. 별도 브랜치·APP41/운영 무변경. 실기기 NOT_RUN, Owner 검수/릴리스 통합/배포 대기.

## 2026-11-02 — TASK17 TEST 복구 재개 사전검증

[결제 복구](payment-app-foundation.md#task17--2026-11-02-test-결제-복구): 전용 WEB worktree/Cloudflare 배포 확인, runtime503 재현. Owner 직접키등록 위치 안내; TEST DB·Credit 비교기준 확보/123회귀PASS/심사URL200. 키등록·실제승인·재제출 미완료. DB쓰기·키교체·LIVE활성화0.

## 2026-11-02 — TASK17 환경 정정·기존 TEST 재사용

[결제 환경 재확인](payment-app-foundation.md#task17-기존-test-환경-재확인--2026-11-02): TEST프로젝트 runtime200/주문생성/카드인증창, LAB503 별도. 키재등록 보류, Owner 인증대기. 운영·TEST Credit해시 보존확인/승인은미완료. 설정·Secret·배포변경0.

## 2026-11-02 — TASK17 전용권한 배포·Finance 누락 확인

[심사권한](payment-app-foundation.md#task17-payment_review-전용-계정--2026-11-02): 기존 payment Auth UUID만 allowlist 설정, 운영ed3c8c8b/자산1178보존.140테스트/typecheck PASS. 진단상 finance token 비어있음; 키교체 없이 운영credential 복구대기. 원래원장해시보존, 신규signup+6별도. Owner로그인확인/실제승인미완료.

## 2026-11-02 — TASK17 Finance 빈 runtime 문자열 확정

[진단정정](payment-app-foundation.md#task17-finance-바인딩-진단-정정--2026-11-02):등록은존재하며runtime property/string/empty=true. 설정보존재배포88a28465로재현,141검사PASS. Supabase검증이전503; 저장/전달원인미확정·Secret변경금지준수·복구미완료.

## 2026-11-02 — TASK17 Finance 설정원인 구분

[최종진단·복원절차](payment-app-foundation.md#task17-finance-최종-원인-구분복구-절차--2026-11-02):빌드전부터빈값확인,코드기본값원인제외.10/23사고근거연결·Owner원본우선복구절차작성.운영배포/Secret/원장보존,E2E미완료.

## 2026-11-02 — TASK17 원본 Finance 토큰·키 발견

[원본확인](payment-app-foundation.md#task17-원본-finance-토큰서명키-발견--2026-11-02):홈의기존0600 JWT/ES256키확인.현재JWKS서명PASS·Oct14만료·기존gateway allowed.원격Oct07운영발급기찾음/합성회귀PASS.기존키재사용갱신가능,실제발급·설정변경0.

## 2026-11-02 — TASK17 이용권 표시·review 계정 TEST 복구

[최종심사 준비](payment-app-foundation.md#task17-toss-최종심사-준비--2026-11-02-오후):기존키24h갱신/운영9459776f·결제관련이용권명칭.실제review TEST창/취소PASS,승인인증대기.984비결제자산/원장50·139해시보존,LIVE0.

## 2026-11-02 — TASK17 TEST 승인 E2E PASS

[승인확정](payment-app-foundation.md#task17-test-성공-승인-확정--2026-11-02-1330-kst):Toss200/DONE·DB TEST_RECORDED/승인1/지급0,Owner완료화면확인.기존원장해시보존,동시가입+3별도.실거절/승인후환불미검증.

## 2026-11-02 — TASK17 AI 상품표기 정정

[명칭정정](payment-app-foundation.md#task17-상품-명칭-정정--2026-11-02):Owner합의위반인AI접두어제거.기존승인기록보존.

## 2026-11-02 — TASK17 결제 확인 대기 카드

[대기화면](payment-app-foundation.md#task17-결제-확인-대기-화면--2026-11-02):운영e081a02c,완료카드와통일·처리중중복버튼숨김,17테스트/build PASS.

## 2026-11-02 — TASK16-B 격리 TEST 통합 진행

Owner 격리환경 승인 후 기존 TEST sandbox·Essay/Math·Registry/Package 재사용. 한양2026상경 Q1/Q2 공식근거·TEST preflight/PDF·브라우저 작성 검증. LAB 결과 누락/중복차단·일부/전체·Math 과정/최종답안 분리. Provider키 미확보로 실제 E2E/재첨삭 미실행, 전용 TEST 실행비활성·운영 변경0. [보고·재개](task16b-commerce-social-integration-20261102.md).

## 2026-11-02 — TASK17 정책문서 이용권 통일

[약관·개인정보](payment-app-foundation.md#task17-약관개인정보-용어-통일--2026-11-02):Owner지정두문서용어만변경,조건불변.20테스트/build PASS.

## 2026-11-02 — TASK17 전체 WEB 잔여 용어 점검

[전체점검](payment-app-foundation.md#task17-web-전체-용어-점검--2026-11-02):155공개URL/56페이지소스.사용자공용23파일잔여확인,로그인분기는소스검사.변경/배포0.

- 2026-11-02 TASK17: Owner 후속지시로 관리자포함 WEB 표시용어 이용권통일.1552테스트/TS/build PASS,Functions·Secret·DB불변. [상세](payment-app-foundation.md#task17-web-전체-이용권-통일--2026-11-02).

## 2026-11-02 — TASK16-B Provider 설정 재확인

TEST Worker ESSAY_PROVIDER_KEY·Pages 양환경 MATH_PROVIDER_API_KEY 미등록 실측. 기존 math-test는 키가 있으나 운영 DB 연결이므로 재사용 금지. Owner 대시보드 직접 등록 선택·로그인 인계, 값노출/Provider호출/운영변경0. [실측·재개](task16b-commerce-social-integration-20261102.md#2026-11-02--provider-등록-상태-재확인).

## 2026-11-02 — TASK16-B 수학 Provider 실제 호출 PASS

전용 Pages 신규 수학 Secret으로 한양2026상경Q2 1회: HTTP200/기존검증PASS, 12,815+4,412tokens,33.47초,$0.1395추정. 마지막 덧셈오류 정확히 판별. 임시진단삭제·a09fe8de복원, DB/Credit/결제/APP변경0. 전체학생E2E 미실행. [결과·범위](task16b-commerce-social-integration-20261102.md#2026-11-02--수학-전용-provider-e2e-pass).

## 2026-11-02 — TASK16-C 수학 인식·스캐폴딩 PARTIAL

건국 합성사진/재첨삭·한양 계산오류 성공 재사용. WEB512e06f/Nativea9921bb 수식·원문·불확실확인·힌트/접힌참고풀이 연결, Previewa591fefb. 신규 정답·개념오류 Provider2회PASS/33,383tokens, 실제 손글씨·전체 학습E2E 미완료. WEB1550+영향24/Native29+신규2+최종영향24검사PASS, 운영/DB/Credit변경0. [범위·증거·차단](task16c-math-recognition-scaffolding-20261102.md).

## 2026-11-03 TASK16-G 진행

[TASK16-G](task16g-learning-loop-20261102.md): 격리 TEST 서버 공개 제어/반복 회차 설치. 한양2024 Q1/Q2 최초·무료 실제 AI 완료, 원장1→0·공개 History 확인. 3회차 저장결과 재생으로1차감, 다음 무료 견적 검증. 저장 계약/timeout 및 TEST Secret 설정 사고 복구. Native/WEB 화면 통합 검수 중, 운영 HOLD.

TASK16-G Owner 접속 코드 전달 누락 정정: 기존 TASK16-B 로컬 보관 코드/현재 gate 일치 검증, 안전한 파일 경로·2단계 접속 안내. 새 코드·인증 설정 변경 없음.

## 2026-11-03 — TASK16-H TEST WEB 구현

WEB6f5d726/Preview4aaecbbc: 3/2/1열·원본/전사·누적 힌트·명시 공개·기존 재작성기 연결. 전체1578PASS/4skip, 최종영향18PASS, 실제 브라우저/Simulator 교차조회PASS. WEB 입력2개 미평가 보존, 다음 견적1 확인 후 취소, Provider0/신규차감0. OCR·품질·혼합형·신규WEB평가E2E 미완료, 운영 HOLD. [상세](task16h-web-math-ux-20261103.md).

## 2026-11-03 — TASK16-I 실제 통합 검증

WEB e3efa29/Preview e22dd7a8. 자연계 사진→실제 최초2/무료2 완료, 혼합 Essay+Math 완료. TEST admin grant2→시험2소비/무료0/잔액0예약0, 동일키 원장불변. OCR raw 대비 normalized 결론 소실 수정, 판독 불명 차단/영역확인 재사용. WEB1586PASS/4skip·Native9·Simulator교차조회PASS. 품질PARTIAL/운영HOLD. [상세·미완료](task16i-integration-quality-20261103.md).

## 2026-11-03 — TASK16-I Owner 검수 준비

Owner 기능 PASS 인정/품질·운영 HOLD. 기존 TEST 결과6경로·로그인·신규 입력 준비 버튼 조회, 오류0/Provider0. 기존 관리자 RPC로 검수 TEST2개 지급, 잔액2/예약0. 로그인된 별도 검수 브라우저와 로컬 재접속 도우미, 화면별 기지 문제/판단표 제공. 운영/APP릴리스/기존 공개 이력 불변. [검수 안내](task16i-owner-review-20261103.md).

## 2026-11-03 — TASK16-J 베타 출시 준비 NOT_READY

기존 C–I 기능 PASS 재사용. TEST 기존 코드·계정 로그인/결과 조회와 로컬 자동·클립보드 접근 도우미 확인, 인증 해제0. LAB b2e85be/TEST9b47d9b8: TEST 상태503·자연 사진 metadata/HOLD 연결 보완, 중간 상경 목록 누락을 등록 목록 보존으로 수정. WEB1591PASS/4skip, 타입/lint/build PASS. 운영 읽기 전용: F/G 신규 RPC/loop 없음, 베타 활성160시험/수리0/대표2시험0·하루1·11/11 00KST 종료. 기존 ‘비활성’ Wiki 정정. Provider0/신규차감0/TEST잔액2예약0/운영·APP릴리스변경0. OCR·힌트/해설 품질·실기기·베타 연결/증분 migration은 미완료. [판정표·운영 적용 목록·Owner 검수](task16j-beta-release-readiness-20261103.md).


## 2026-11-03 — TASK16-K 수리·상경 베타 준비

[기존 DB/시험별 판정·수학 문서/사진 보정·신규 WEB E2E·실기기·운영 차단](task16k-beta-activation-20261103.md). 운영363시험/1014문항, Math50개 기존 연결 확인. WEB TEST e1e8095/c36d5cf1, 신규Q1/Q2 OCR2·평가4, 최초1/무료0/다음1·동일키 원장 불변, History/공개 제어 확인. iPhone12ProMax 저장 결과/공통 데이터 PASS, 정상 Profile 설치 후 Owner 로그인 실패 보고, SDK 세션 인계 추가 검증. WEB1599/Native13 PASS. 실제 촬영 전체·OCR/해설 품질·운영RPC/beta 연결은 남아 NOT_READY/HOLD. 운영 변경0, 기존1.0.1(41)보존. 수리scope0은 데이터 부재가 아닌 Owner 공개정책임을 J에 정정.

K Owner 로그인 후속: drive 기본 teardown의 TEST 앱 uninstall이 세션을 삭제했음. --keep-app-running·실제 AppBootstrap/SDK 검사 후 정상 Profile 설치/재실행에서도 TEST 세션 유지 확인. 사용자 암호·운영 Auth 변경0, Owner 홈/사진 확인 대기.


## 2026-11-03 — TASK16-K Owner 크롭 불편 개선

Owner iPhone 로그인 후 사진 자르기 완료 확인(전체 실기기 평가 PASS 아님). 기존 인문 APP c61a898 드래그 핸들/미리보기 재사용, Math 슬라이더 제거·회전/원본 복원 유지·원본 비교. 18테스트/analyze/Profile 빌드·별도 TEST 설치 PASS, Provider0/운영변경0. 새 사용성 Owner 확인 대기. [원인·재사용 출처·검증 범위](task16k-beta-activation-20261103.md#owner-실기기-사진-검수-후속--인문논술-자르기-방식-재사용). F 디자인 유지/K 실기기 검수 보완, 운영 HOLD.


## 2026-11-03 — TASK16-K 최종 베타 준비 후속

Owner WEB/이용권·History/크롭 PASS 인정. 실기기 Q1 25.6MB 업로드 후 OCR 합계20MiB 차단 확인, 기존 Provider 분할/단일 최종 결과와 앱 상태 복구 보완. 혼합형 실제 WEB 무료 재첨삭 두 문항 완료·0차감/History, Unicode prime 표시·미해결 분수 placeholder 방어. 운영 읽기 전용 차이 재확인, 신규 활성화0. [상세·실기기 후속·운영 순서](task16k-beta-activation-20261103.md#final-beta-readiness--11월-3일-실기기-차단-조사와-보완).


## 2026-11-03 — TASK16-K Owner OCR 비교 화면 PASS

Owner iPhone LS Math TEST의 저장 답안 인식 수식·원본 비교 화면 도달 확인. 복구된 OCR 결과 조회까지 PASS, 원문 정확도/수정·평가 이후 실기기 루프는 미완료. 영역6 숫자 수정 UX 확인을 이어간다. Provider/평가/차감/운영변경0. [검수 범위](task16k-beta-activation-20261103.md#owner-실기기-확인--인식-수식원본-비교-화면-pass).


## 2026-11-03 — TASK16-K Owner 전사 수정 UI PASS

Owner가 영역6 -1/5→-1/6 수정 후 수식 표시 반영 확인. 로컬 편집 UI PASS이며 서버 확정/사진 평가 이후 루프는 미완료. 원본의 나머지 오독·누락과52영역 확인 부담 P0 유지, Provider/평가/차감/운영 변경0. [검수 범위](task16k-beta-activation-20261103.md#owner-실기기-확인--전사-수정-표시-pass).


## 2026-11-03 — TASK16-K 전사 키보드 닫기 보완

Owner 키보드가 하단 확인을 가리는 문제 보고. 기존 Math 입력에 닫기/바깥 터치, 답안 확인 sheet·Math 목록에 드래그 해제 추가. 수정값 보존·자동 확정 없음 포함14검사/분석 PASS. Provider·운영 변경0, 설치/실기기 재검수는 별도 기록. [동작·미확정 편집 보존 한계](task16k-beta-activation-20261103.md#owner-전사-편집-후-키보드-가림--닫기-동작-보완).

키보드 후속 마감: 기존 catalog/답안19회귀 추가 PASS(총33), Profile 빌드 성공. 미확정 전사 로컬 편집이 앱 재시작 시 보존되지 않아 TEST 업데이트 설치 시점 Owner 확인. 사진/서버 기록 보존, 아직 설치/실기기 재검수 PASS 아님.


## 2026-11-03 — TASK16-K 키보드 수정 TEST 설치

Owner ‘지금 업데이트’ 승인 후 ff68fa6 Profile을 별도 LS Math TEST bundle에 업데이트 설치/실행 성공. 키보드 닫기 사용성 Owner 확인 대기, 앱 삭제/Provider/서버 기록/운영 변경0. [설치 범위](task16k-beta-activation-20261103.md#owner-승인-후-키보드-수정-test-설치).


## 2026-11-03 — TASK16-K 키보드 가림 실기기 마감

Owner ‘키보드가 닫히고 확인 버튼이 보임’ 확인. ff68fa6 전사 키보드 닫기/하단 확인 접근 실기기 PASS. 전체 전사 확정·평가 승인 아님, OCR 품질/전체 루프/운영 HOLD 유지. [검수 범위](task16k-beta-activation-20261103.md#owner-키보드-닫기하단-확인-접근-pass).


## 2026-11-03 — 후보 A Release 실기기 검수 시작

Owner 정식 빌드·실기기 지시에 따라 A1.0.1(42) Release 재빌드/서명 검증 후 iPhone12ProMax 업데이트 설치·실행 PASS. 앱 삭제/Store 업로드 없음. Kakao 취소·로그인·복귀·온보딩은 Owner 검수 대기. [산출물·검수 범위](app-release-integration-20261103.md#후보-a-release-재빌드실기기-설치--2026-11-03).


## 2026-11-03 — 후보 A Kakao Owner 실기기 PASS

iPhone12ProMax Release42에서 인증창→취소·재시도→로그인·홈 복귀 정상이라는 Owner 응답 기록. 재실행 세션·신규 가입·다른 인증/온보딩은 대기. 코드/운영 설정/Store 변경 없음. [검수 범위](app-release-integration-20261103.md#후보-a-kakao-실기기-owner-확인--2026-11-03).


## 2026-11-03 — 후보 A 앱 재실행 세션 Owner PASS

Release42/iPhone12ProMax 완전 종료·재실행 후 홈·MY 동일 계정 유지 확인. MY/온보딩 등 잔여 검수 계속. [근거](app-release-integration-20261103.md#후보-a-재실행-세션-owner-확인--2026-11-03). 코드·운영 설정·배포 변경 없음.


## 2026-11-03 — 후보 A MY 정보·누락 안내 Owner PASS

Release42/iPhone12ProMax에서 기존 정보 정상·빠진 정보만 안내 확인. 학교 검색/저장·완성 계정 카드 숨김·신규 온보딩은 별도 검수. [근거](app-release-integration-20261103.md#후보-a-my-누락-안내-owner-확인--2026-11-03). 코드·운영 설정·배포 변경 없음.


## 2026-11-03 — 후보 A 학교 검색 Owner PASS

Release42/iPhone12ProMax MY 학교 검색·카드·선택 확인 버튼 정상 응답 기록. 실제 프로필 저장/신규 온보딩은 미검증. [근거](app-release-integration-20261103.md#후보-a-학교-검색-owner-확인--2026-11-03). 코드·운영 설정·배포 변경 없음.


## 2026-11-03 — 후보 A 기존 PDF·인문논술 조회 Owner PASS

Release42/iPhone12ProMax PDF·인문논술 History·결과·뒤로 이동 정상 응답 기록. 신규 평가/차감 검증으로 확대하지 않음. [근거](app-release-integration-20261103.md#후보-a-기존-자료인문논술-조회-owner-확인--2026-11-03). 코드·운영 설정·배포 변경 없음.


## 2026-11-03 — 후보 A 이메일 로그인 Owner PASS

Release42/iPhone12ProMax 기존 이메일 로그인·홈·MY 정상 응답 기록. 재실행/오입력 재시도·다른 Provider는 별도 검수. [근거](app-release-integration-20261103.md#후보-a-이메일-로그인-owner-확인--2026-11-03). 코드·운영 설정·배포 변경 없음.


## 2026-11-03 — 후보 A 이메일 세션·오입력 재시도 Owner PASS

Release42/iPhone12ProMax 재실행 동일 계정·잘못된 비밀번호 차단/오류 안내·정상 비밀번호 재시도 확인. [근거](app-release-integration-20261103.md#후보-a-이메일-세션오입력-재시도-owner-확인--2026-11-03). Google/Apple 등 잔여 검수 및 Store HOLD 유지.


## 2026-11-03 — 신규 Apple 온보딩 학교 이탈 P0

Owner 신규 온보딩 학교 검색 후 화면 이동 보고. 검색어 미확정 상태의 다음 이동은 재현 후 차단; 검색 버튼 자체 이탈은 미재현. 전체1359PASS/7SKIP·집중30PASS·Analyze PASS. [범위·미해결](app-release-integration-20261103.md#apple-신규-온보딩-학교-단계-이탈-보고--2026-11-03). 운영 수정/Store 제출 없음.


## 2026-11-03 — Owner 사진 기반 온보딩 배치 수정

학년 세로 확장·검색 버튼 밀림·키보드 위 다음 오인을 확인. 학년3개 한 줄/inline검색/키보드 footer숨김 적용. 집중32PASS·mock렌더2PASS. 기존42 MY 저장/재실행/누락안내 해제 및 안내 계정유지 Owner PASS. [근거·검수](app-release-integration-20261103.md#owner-화면-근거배치-수정-및-후속-검수--2026-11-03). 새45 준비, Store HOLD.


## 2026-11-03 — 후보 A45 학교 입력 수정본 설치

A1362PASS/7SKIP·Analyze PASS, B집중47PASS. A45 signed IPA/AAB·설정/서명 PASS, iPhone12ProMax 업데이트 설치/실행. 기존 onboarding route 열기 요청, 실제 화면은 Owner 대기. [증거·산출물·HOLD](app-release-integration-20261103.md#release45-빌드설치-마감--2026-11-03). 운영/Store 변경 없음.


## 2026-11-03 — A45 학교 검색 PASS·관심 대학 검색 후속

Owner 학교 검색 정상 확인. 관심 대학도 inline 검색 요청 및 나중에 설정 오인 보고. 공용 검색 버튼/온보딩 keyboard footer숨김·미검색 이동 차단, 기존 저장·선택권 유지. 집중42PASS. [범위·보존](app-release-integration-20261103.md#관심-대학-검색-동선-후속--2026-11-03). 새46 준비, 운영/Store HOLD.


## 2026-11-03 — 후보 A46 관심 대학 검색 수정본 설치

A전체1365PASS/7SKIP·Analyze PASS·집중42/렌더2PASS, B집중42PASS. A46 signed IPA/AAB·설정/서명 PASS, iPhone 업데이트 설치/실행. [근거·산출물](app-release-integration-20261103.md#release46-관심-대학-수정본-설치--2026-11-03). Owner 전체 온보딩 저장/재실행 검수 대기, 운영/Store 변경 없음.


## 2026-11-03 — A46 온보딩 Owner PASS·닉네임 검토

대학 검색·선택→전공→완료·MY/재실행 정보 유지 Owner PASS. 마지막 닉네임 단계 추가 의견에 기존 선택형 display_name/MY/커뮤니티 정책 확인, 코드 추가 없이 권고안 검토. [근거](app-release-integration-20261103.md#a46-온보딩-전체-흐름-owner-pass닉네임-제안--2026-11-03). Store 승인 아님.

- 2026-11-03: Owner 승인으로 마지막 선택형 닉네임 온보딩 구현. 기존 MY 검증/저장 재사용·빈값/skip 기존값 보존·실패 재시도·owner guard, 집중63PASS. Release47 전체 검사·빌드·설치 진행, 운영 DB/Store 미변경. [상세](app-release-integration-20261103.md#마지막-선택형-닉네임-승인구현--2026-11-03).

- 2026-11-03: 닉네임 온보딩 A47 Release 빌드·iPhone12ProMax 설치/실행 완료. A전체1375PASS/7SKIP·Analyze PASS·B집중63PASS, iOS/AAB 서명·인증 설정 포함 PASS. Owner 닉네임 저장/MY/재실행 검수 요청. 운영/Store HOLD. [빌드·증거](app-release-integration-20261103.md#release47-닉네임-온보딩-빌드설치--2026-11-03).

- 2026-11-03: Owner A47 진행 문제·재빌드 요청. 실제 설치47 및 집중63PASS 재확인, 동일 기능 iOS48 재빌드. 계정 삭제 관련 의도/대상 불명확하여 확인 중; DB/Auth 변경 없음. 닉네임 실기기 검수 미완료. [상세](app-release-integration-20261103.md#a47-진행-문제-보고재빌드-요청--2026-11-03).

- 2026-11-03: Owner가 직접 계정을 삭제했다고 확인(에이전트 삭제 없음). 동일 코드 iOS48 signed Release 재빌드·iPhone12ProMax 설치/실행 및 설치 버전 확인, 로그인 화면 열기 요청. 신규 온보딩·닉네임 저장·재실행 실제 검수 대기. [결과](app-release-integration-20261103.md#release48-재빌드재로그인-검수--2026-11-03).

- 2026-11-03: Owner A48 iPhone12ProMax “온보딩·닉네임 저장·재실행 모두 정상” 확인. 해당 흐름 Owner PASS, Provider별 인증/기타기기 및 후보B·Store는 별도. 코드/재빌드/DB 변경 없이 검수 기록 갱신. [검수 범위](app-release-integration-20261103.md#a48-온보딩닉네임-실기기-owner-pass--2026-11-03).

- 2026-11-03: Owner가 A48 정상 온보딩의 로그인 방식을 선택지1(Apple)로 확인. Apple 로그인→온보딩·닉네임 저장→재실행 Owner PASS로 Provider 명시. Google 기존 검수 범위 구분 대기, 코드/환경 변경 없음. [상세](app-release-integration-20261103.md#a48-온보딩닉네임-실기기-owner-pass--2026-11-03).

- 2026-11-03: Google 기존 계정 인증 취소·재시도·홈/MY·재실행 세션에 Owner “Google도 모두 정상 확인함”. 해당 흐름 PASS·재검수 없음. 전체 릴리스/후보B/Store 승인은 별도. [검수 범위](app-release-integration-20261103.md#google-기존-계정-인증-검수-owner-pass--2026-11-03).


- 2026-11-03: Owner 요청으로 [ChatGPT 전달용 후보 A 검수 보고서](app-candidate-a-owner-qa-report-20261103.md) 작성. A48/Android47 산출물, Provider별 Owner PASS·자동 검사·미검증/Store HOLD를 종합. 코드/운영/제출 변경 없음.

- 2026-11-03: [후보 B 실기기·WEB 검수 시작](app-candidate-b-device-web-qa-20261103.md). 최신 전체1402PASS/7SKIP·Analyze PASS, TEST49 signed Release를 LS Math TEST에 설치·실행(A48 보존). WEB 저장 결과/상경 최초·무료/자연계 재작성 진입 확인, 원시 수식·일반 힌트·History 메타데이터·빈 입력 안내 PARTIAL. Provider/차감/운영/Store 변경 없음. iPhone 결과 화면 Owner 확인 대기.

- 2026-11-03: B49 저장 결과 화면 표시 Owner 확인·가독성 보완 요청. Academic Purple/구조 유지, Native 본문·소제목/공식 영역/카드/버튼 간격/History 표시 보완. 화면·입력/공개 방어11검사 PASS, 전체 회귀·TEST50 Release 진행. [범위·보존 검토](app-candidate-b-device-web-qa-20261103.md#b49-owner-화면-확인가독성-보완--2026-11-03). 운영/Provider/WEB 변경 없음.

- 2026-11-03: [B50 Native 가독성 수정본](app-candidate-b-device-web-qa-20261103.md#test50-빌드설치-결과) 전체1404PASS/7SKIP·집중15PASS·Analyze PASS. TEST50 Release 서명/AOT/TEST 설정·설치·launch 및 기기 버전 확인(A48 보존). Q2 결과 딥링크·Owner 간격/구분 재검수 요청. 운영/WEB/Provider/Store 변경 없음.

- 2026-11-03: Owner B50 제출 화면 버튼 외 가독성 수용. `결과·크레딧 다시 확인`의 읽기 전용 역할을 확인해 `첨삭 상태 새로고침`, `첨삭 결과 보기`, `접수한 첨삭 다시 처리`로 구분하고 버튼 간격12px 적용. handler/과금 불변, 관련16PASS·Analyze PASS. [범위·용어](app-candidate-b-device-web-qa-20261103.md#b50-가독성-수용제출-버튼-정리--2026-11-03). TEST51 준비·운영/Store HOLD.

- 2026-11-03: TEST51 signed Release의 별도 TEST bundle/서버 설정/AOT/새 버튼 문구·서명 확인, iPhone12ProMax 설치·실행 및 버전51 확인(A48 보존). [제출 버튼 간격·용어 후속](app-candidate-b-device-web-qa-20261103.md#b50-가독성-수용제출-버튼-정리--2026-11-03) Owner 확인 요청. 집중16PASS·Analyze/Wiki PASS, Provider/운영/WEB/Store 변경 없음.

- 2026-11-03: Owner B51 일반 LAB 한양대 `서비스 확인 중` 정체 신고. Native 두 상태조회가 TEST gate의 HTML401로 차단됨을 재현. TEST WEB8939034/Pages626fa92d에서 기존 JWT handler 연결·설정 보존, 실 API200·미인증 거절 확인. Native 두 provider 자동 재시도 중지·기존 오류/수동 재시도 유지. Flutter29/WEB31PASS·Analyze/type/build/Wiki PASS. TEST52 signed Release iPhone12ProMax 설치·실행(A48 보존), 일반 LAB→한양대→기존 결과 Owner 확인 대기. Provider/평가/차감/운영/Store 변경 없음. [근거·범위](app-candidate-b-device-web-qa-20261103.md#b51-lab-대학-진입-실패test-연결-수정--2026-11-03).

- 2026-11-03: Owner B52 iPhone12ProMax “한양대 진입·기존 결과 조회 정상” 확인. 일반 LAB→한양대 시험 선택→기존 Q2 결과 조회 실기기 PASS, B51 진입 차단 해소. 제출 버튼 간격·동작 및 신규 사진 전체 루프는 별도 미확인. Wiki만 갱신, 재빌드/운영/Provider/차감 없음. [확인 범위](app-candidate-b-device-web-qa-20261103.md#b52-일반-lab-진입기존-결과-조회-owner-pass).

- 2026-11-03: Owner B52 제출 화면 새로고침/결과 보기의 간격·역할·기존 결과 조회 “정상” 확인, 해당 실기기 PASS. 문제 텍스트 나열 질문에 MathWorkspace의 problem_statement/statement 직접 출력과 기존 PDF 뷰어 미연결 확인. 문제 원문 표시 GAP 기록, 코드/재빌드/운영/Provider/차감 변경 없음. [범위·원인](app-candidate-b-device-web-qa-20261103.md#b52-제출-버튼-owner-pass문제-본문-표시-gap).

- 2026-11-03: Owner 원본 대조 스크롤 부담·진한 테두리 요청. 고정230 대신 실제 렌더링 높이 기반96~320, 동일 탭 높이/스와이프·긴 내용 스크롤, 기존 원본 확대 재사용·Primary1.5px 카드 경계. 관련25PASS·Analyze PASS, TEST53 준비. 원본/전사/확인/평가/원장 불변·Provider0·운영/Store HOLD. [범위·보존 검토](app-candidate-b-device-web-qa-20261103.md#b53-원본-대조-높이테두리-보완--2026-11-03).

- 2026-11-03: 원본 대조 보완 TEST53 signed Release·서명/AOT/TEST 설정/신규 표시 코드 확인, iPhone12ProMax 별도 LS Math TEST 설치·실행/버전53 확인(A48 보존). 기존 답안의 높이·테두리·전체 원본 확대 복귀 Owner 검수 요청. 관련25PASS·Analyze/Wiki PASS, 신규 평가·차감·운영·Store 변경 없음. [상세](app-candidate-b-device-web-qa-20261103.md#b53-원본-대조-높이테두리-보완--2026-11-03).

- 2026-11-03: Owner B53 원본 대조 높이/테두리/확대 PASS 및 일괄 체크 요청. B54 인문 StepProgressBar 재사용·실제 OCR/Math read-only poll·버튼 정리/완료 결과 직접 조회·원문 보존 문단/수식/긴 근거 펼침·정상 영역 일괄 확인 구현. 집중32PASS, TEST54 Release 검증 진행. 평가/차감/원문 변경 없음. [상세·보존 검토](app-candidate-b-device-web-qa-20261103.md#b54-답안-확인진행-표시결과-근거-정리--2026-11-03).

- 2026-11-03: B54 전체1,418PASS/7SKIP·Analyze/Wiki PASS, 예제/저장 한양대 근거 렌더3PASS(Provider0). TEST54 signed Release·서명/AOT/TEST 설정 검증 및 iPhone12ProMax 설치·실행/버전54 확인, 정식 A48 보존. Owner 버튼/일괄 확인/근거 펼침 검수 요청. 운영·Store HOLD 유지. [최종 영수증](app-candidate-b-device-web-qa-20261103.md#b54-답안-확인진행-표시결과-근거-정리--2026-11-03).

- 2026-11-03: Owner B54 일괄 확인 무반응 신고. 저장 한양대 입력18개 모두 uncertain으로 버튼 비활성 원인 확인. B55 체크 가능 영역 추가 선택·0개 결과/필수 번호·미식별 수정/원본 대조 구분·영역 이동/복귀·체크 감소/반복 보존 구현. 관련24PASS(저장 자료 재현 포함)·Analyze PASS, TEST55 준비. Provider/운영/Store 변경 없음. [범위·검증](app-candidate-b-device-web-qa-20261103.md#b55-일괄-확인-동작필수-영역-번호--2026-11-03).

- 2026-11-03: B55 TEST signed Release1.0.1(55)·서명/AOT/격리 설정/새 UI 포함 검증 및 iPhone12ProMax 설치·실행 PASS, 설치 목록 A48 보존 확인. 관련24PASS·Analyze/Wiki PASS. 기존 한양대 일괄 확인 개수/필수 번호·이동/복귀 Owner 검수 요청, 결과 대기. 새 촬영/평가/차감·운영·Store 변경 없음. [영수증](app-candidate-b-device-web-qa-20261103.md#b55-일괄-확인-동작필수-영역-번호--2026-11-03).

- 2026-11-03: Owner B55 일괄 체크 범위 정정. `전체 내용 체크`로 읽힌 모든 항목과 완료 가능한 최종 체크를 선택하고 미인식 영역만 제외·번호 안내하도록 B56 수정. 일반 uncertain 플래그는 제외 사유 아님. 저장/평가 자동 실행 및 서버/원문 변경 없음. [범위·보존 검토](app-candidate-b-device-web-qa-20261103.md#b56-owner-정정전체-내용-체크--2026-11-03).

- 2026-11-03: B56 관련25PASS·Analyze/Wiki PASS, 저장 한양대18영역 중16체크/미인식3·7번 제외 및 모두 읽힌 예제의1회 클릭 완료 활성화 확인(Provider0). signed Release1.0.1(56) 서명/AOT/TEST 설정·iPhone 설치/버전56·정식A48 보존 확인. 자동 실행은 기기 Locked로 미확인, Owner 잠금 해제 후 검수 요청. [영수증](app-candidate-b-device-web-qa-20261103.md#b56-owner-정정전체-내용-체크--2026-11-03).

- 2026-11-03: Owner B56 `전체 내용 체크` 실기기 검수 “확인 완료 pass”. 읽힌 전체 영역 체크·미인식 번호·완료 활성화 요청 범위 PASS(소스6f31ac5, iPhone12ProMax/TEST56). 신규 평가/품질/출시 PASS 아님. 기록만 갱신, 코드·재빌드·Provider·운영 변경 없음. [확인 범위](app-candidate-b-device-web-qa-20261103.md#b56-전체-체크-owner-실기기-pass).

- 2026-11-03: Owner TEST56 Q1 긴 학생 답안 근거 펼침/접기·문단/수식 가독성·개선 과제 복귀 PASS, 추가 데이터 축적 시 점진 개선 방향 확정. 이 표시 범위 검수 마감, 코드/재빌드/Provider/운영 변경 없음. 전체 품질·학습 루프·출시 PASS 아님. [범위·결정](app-candidate-b-device-web-qa-20261103.md#b56-답안-근거-가독성-owner-pass점진-개선-확정).

- 2026-11-03: Owner 종합 보고·기존 서비스 통합·수리/상경 차단 해제·배포 빌드 지시. 운영 원문/설정 읽기 감사로 신규 공통RPC4개 미설치·단일 Math leaf 제한·베타 Math 제외 확인. 기존16시험46canonical문항 공식 Package runtime 조회 PASS, legacy1 보존47leaf 후보. APP 정확한 Catalog/서버 admission 및 Native 혼합 Math 확인→Essay 단일 회차 연결, 전체1431PASS/7SKIP·Analyze0·iOS57 1차 signed 빌드. 신규 이용권 출처 동의·일일 베타 연결 검증 중; 원격 적용/Provider 호출0. [종합 보고](app-math-commerce-integration-report-20261103.md).

- 2026-11-03: Owner 구매 안내/약관 하단 배치와 앱 모든 크레딧/Credit의 이용권 표시 통일 확정. 내부 IAP ID/가격/서버 계약 유지, 상품1/3/5/10개. 후속 최종 회귀·동일57 재빌드 대상. [결정·실행](app-math-commerce-integration-report-20261103.md).

- 2026-11-04: 이용권 표시/출처 연결 소스8542a49 signed iOS1.0.1(57) 완료·보존. WEB 코드c9fafea production artifact/1705PASS·4SKIP, SQL·TEST 영수증3ac8269. 별도 Math TEST 증분 적용·postflight6함수/기존 데이터10종 count 보존 PASS, 실제무료0견적/익명거절 PASS·유료잔액0 PARTIAL. 운영 적용0·Provider0. [통합 보고](app-math-commerce-integration-report-20261103.md).

- 2026-11-04: Owner 긴급 업데이트 확인을 Native 공통 root에 통합. 공개검증/플랫폼 숫자비교/OPTIONAL24시간/승인minimum REQUIRED/3초fail-open, 기존프로필 판정 재사용. 초기전체회귀에서 새조회deadline 종료누락을 발견해 gate/controller종료취소 보완, 집중68PASS. 비활성 SQL후보69PASS, 운영/TEST정책 미적용. 전체회귀/정식58 재빌드 진행. [상세](app-update-check-20261104.md).

- 2026-11-04: 업데이트 gate/controller 종료 deadline 정리 후 최종 전체1,480PASS/기존7SKIP·Analyze0·Wiki handoff PASS. 앱 표시 이용권 통일/혼합 사진/공통 출처 동의/업데이트 기능을 같은 소스에서 검증. 초기 실패50건은 같은 신규 timer 종료 누락을 수정하여 해소. 정식1.0.1(58) iOS/Android 빌드 준비, 스토어 제출/운영 활성화 미실행. [최종 보고](app-math-commerce-integration-report-20261103.md).

- 2026-11-04: source5b5e5a8 정식1.0.1(58) iOS Archive/IPA·Android AAB PASS, 실제서명·버전·운영AOT인증값/TEST opt-in off 확인. Android --no-pub 생성파일 잔재 실패는 기본release재생성으로 해결(소스/의존성변경0). 전체1480PASS/7SKIP·Analyze0·Wiki PASS. 종합보고/정책후보/산출물 SHA256 보존. 운영DB·WEB·Store·정책활성화0, 실기기58미설치. [최종 보고](app-math-commerce-integration-report-20261103.md).


## 2026-11-04 — 업데이트 정책 TEST 비활성 적용

Owner 승인 후 기존 SHA25660deffda SQL을 kpq 격리 TEST에 적용. migration20261103154005, 함수2개 정의/ACL/RLS·양 플랫폼 disabled/OPTIONAL·anon/auth 읽기·실제 HTTP200/null PASS. 기존11종 count 동일. 운영/정책 활성화/Provider/스토어 변경0, 앱 코드·signed58 동일. [상세·영수증·미검수](app-update-check-20261104.md#2026-11-04--owner-승인-후-격리-test-비활성-적용).


## 2026-11-04 — APP58 산출물 재검증·Store 역할 정정

실제5b5e5a8 빌드 IPA/AAB의 버전·서명·운영 인증 설정과 receipt hash PASS, 미활성 UI 집중33PASS. Store 업로드/제출/게시0. Owner 직접 실행 결정에 따라 [산출물·절차](app58-store-handoff-20261104.md)를 인계하며 Backend 전체 공개 범위 조사는 계속한다.


## 2026-11-04 — 수리·상경 전체 공개 범위 재검증 및 운영 증분

기존363시험/공식runtime213을 읽기 조사하여 기존160+신규42=202시험464문항 범위 확정. root가 검증된 core/scope/beta/혼합전체문항 guard를 운영 적용, 함수20/ACL·scope·기존보호13종hash 보존 PASS. 호환 WEB Math HOLD 선배포 및 기존인문 History 실조회 PASS. 최종 설정·실제 Provider/실기기 검수 진행 중, Store실행0. [실행 보고](app58-expanded-production-connection-20261104.md).


## 2026-11-04 — 최종 운영 연결·APP58 설치 및 실제 검수 착수

최종 WEB source45bd519/Pages2a794c31, Worker d03763e8 공개 scope212 연결 완료. expansion42·Math72·Math/cycles=true 및 기존 설정/Secret 보존 확인. 기존 Archive로 iPhone12ProMax 본앱58 설치·별도TEST56/Store산출물 유지, Owner 인하2027자연 답안 화면 “열림” PASS. 인하 공식 인쇄 답안 OCR10영역/uncertain9/좌표오류0, 원본 대조·표현4곳 수정 후 확정하여 beta1개 출처 최초 평가 요청. 서강 Essay도 다른 이용권1개 출처로 요청 중이며 완료·실제 차감/Provider 성공은 아직 미확인. 렌더러 후속 변경은 별도 배포 대기, Store실행0. [범위·증거·미완료](app58-expanded-production-connection-20261104.md).


## 2026-11-04 — 실제 사진 무료 재첨삭·혼합형 검수 마감

WEB0cc5350/Pages98c8e200에 확정 사진 입력 투영·모순 방어·동적 Registry History 연결 배포(설정/이전결과 보존). 인하2027 공식 인쇄답안 사진 무료 재첨삭은 prompt4 CORRECT/풀이8단계/오류0·included_revision settled0·추가Ledger0, WEB History 학교·연도/최초·재첨삭 연결 PASS. 최초 보류 결과는 유지했다. 해설 공개 기록1건이나 공식/생성 해설 payload 없어 PARTIAL. 서강 Essay 실제 완료/이용권1개 소비. 중앙 혼합형 Q1/Q3 성공·Q2독립검토 거절, 추가0 UI재시도1회도 grounding 거절. 전체reserved·최초reserve1/consume0/추가예약0·전체E2E PARTIAL, 추가 실행 종료. APP58 Owner History “제목만/본문 공백”은 계정·항목·응답 미대조 P0; 기존Widget3PASS를 실기기 해결로 보고하지 않으며 추정수정/APP59생성0. APP58 코드·IPA/AAB해시 보존·Store0. [최종 검수·재개 순서](app58-expanded-production-connection-20261104.md).


## 2026-11-04 — 최종 WEB 표시 배포·APP58 문서 마감

WEB9a8fb9f/Pagesbfb80aef 최종 표시 배포·실 asset/hash/홈200·보호API401·설정46binding보존 PASS. API는0cc5350과byte-identical, 집중25PASS/기존통합1734PASS·4SKIP 재사용. APP 코드5b5e5a8·버전58·IPA/AAB해시 동일, 새 빌드/Store0. APP Wiki 최신상태·실제영수증·잔여P0·재개순서 인계, 로컬 빌드/테스트 프로세스 종료 확인. 중앙 실패회차reserved1은 보존하며 자동재호출0. [최종 판정·인계](app58-expanded-production-connection-20261104.md).

- 2026-11-04 APP58 작업 종료: APP/WEB commit·push 및 실행 작업 종료 확인 완료. 정상 시스템 종료는 관리자 인증 요구·시스템 UI 제어 실패로 미완료이며 예약 없음. 자세한 내용은 [운영 연결 보고서](app58-expanded-production-connection-20261104.md#컴퓨터-종료-시도-결과).


## 2026-11-04 — P0 후속 및 학습용 5단계 승인

Owner 실제 화면에서 인하 재첨삭 본문·History 표시 확인(원래 빈 화면 원인 해결 아님). 문장/소문항·생성 해설/공개/History 표시 로컬30PASS, 중앙 Q2 독립 검토 실패의 내용/표현 구분·근거 기반 강점 진단 보완26PASS. 운영 반영·Provider 재검증 전. [학습 완성도 정책](learning-completeness-policy-20261104.md) 도입 승인과 7개 보존 검토 기록. 기존 평가/이용권 변경0.

## 2026-11-04 — TASK16 FINAL CLOSEOUT 운영 상태 교차 검증
중앙 q1/문제1 번호 혼동 및 오래된 reserved 상태를 정정; 기존 완료·독립 검토·차감1건 재사용. 인하 공식 해설 WEB 표시 확인, 과도한 인라인 개행 수정16검사+타입 PASS. 실제 Provider/운영쓰기0. APP 최초 공백·5단계 실제 연결·후속 빌드/실기기는 아직 미완료. [근거](task16-final-quality-20261104.md#final-closeout-운영-재확인--2026-11-04).

- 최초 보류 첨삭에도 해당 제출 답안을 독립 조회하도록 APP 보완. Owner 화면 기준 원인 구분, 관련 22개 Flutter 검사 PASS, 기존 결과·이용권 보존. 상세: [최종 품질](task16-final-quality-20261104.md).

- 2026-11-04 평가 품질: 최초 보류 원인 확인·TEST 정상/산술오류 대조군·독립 검산 7호출, 65,884토큰. 실제 오판 FAIL 및 수정 후 대조군 PASS를 구분. Math147/인문21 검사. 학습 저장·중앙Q2 새 검증 미완료. [보고서](task16-evaluation-quality-closeout-20261104.md).

- 2026-11-04 TASK16-L: 신규 학습 완성도 atomic save/동일 기준 재첨삭 비교/APP·WEB History 구현, 격리 TEST 적용·실제 E2E 진행. Owner 승인 TEST 이용권2개 지급, 기존/운영 보존. [상세](task16l-learning-persistence-history-20261104.md).

- 2026-11-04 TASK16-L 종료 판정 PARTIAL: 혼합 무료 재첨삭 학습4단계 저장/History·Native 공통 조회 PASS, 단독 Math 추가승인1회 INVALID_OUTPUT·실제 전후 비교 미완료. TEST 지급2/소비1/잔여1, 과거 해시 동일. TEST43aad34c, 운영·Store0. [상세](task16l-learning-persistence-history-20261104.md).

- 2026-11-04 TASK16-M: 수리5→4/혼합4→4 실제 저장·History·Simulator/WEB RPC PASS, 최초2개 소비·무료0·과거 해시 동일. 같은 표준화 식의 판정 불일치와 과거 INVALID_OUTPUT 원인 미확정으로 전체 PARTIAL. TEST만 배포, APP58/운영 보존. [보고서](task16m-evaluation-finalization-20261104.md).

## 2026-11-05 — TASK19-A

[베타 안내·standalone Math 상태](task19-lab-ux-grade-cutoff-20261105.md) 구현. 43개 로컬 회귀/analyze PASS. 운영 DB 읽기만, 실기기 미검증. B11시험 기존 Registry·출처 조사 진행.

- 2026-11-05 TASK19 Owner 후속: 자료 상태/보조 표준점수 삭제, 출처 접기, 원점수·표준점수 전용 표 분리. 추정 원점수 연결 미완료를 구분. 모든 대학 공통 Math 공개 판별 회귀 추가. [상세](task19-owner-ui-followup-20261105.md).

- 2026-11-05 TASK19-C: 소스9138593 별도 TEST60 iOS Release 설치·실행/Android APK PASS. TEST11시험2,457행 실제 HTTP 검증·보호5테이블 동일, 베타 문구 Owner PASS. 등급컷 실기기 조작 대기/건국 TEST scope PARTIAL. [보고서](task19c-device-verification-20261105.md).

- 2026-11-05 TASK19-C Owner 등급컷 2시험 표시 확인 후 비교 UX 수정: 국어/수학/절대평가/과탐Ⅰ·Ⅱ/사탐 묶음, 학습 화면 안 시험 선택·즉시 조회. DB 변경0, TEST61 검수 준비. [상세](task19c-device-verification-20261105.md).

- 2026-11-05 TASK19-C 비교 UI 소스6aa0b48: TEST61 iOS Xcode Release/codesign·iPhone 설치/실행, Android APK 서명/versionCode61 PASS. 새 비교 UI Owner 검수 대기, 운영/Store0.

### 2026-11-05 — TASK19-C TEST61 Owner PASS·추정 점수 한계
과목군 비교/인라인 조회 Owner 실기기 PASS. 자료 상세에는 공통 표 연결, PDF 내부 연결 없음. 표준점수 전용120행은 원점수 역산 필수 입력 부재로 임의 기입하지 않음. 출처 추정값 확보 미완료. 기존2,457행 검사 PASS, 운영/DB/빌드 변경0. [상세](task19c-device-verification-20261105.md).

### 2026-11-05 — TASK19 참고 범위 표시
Owner 승인에 따라 이전 동일시기·선택과목·등급의 최소~최대 원점수120행 생성·별도 표 연결. 대상시험 추정값/채점과 분리, 기준·출처 표시. Flutter9검사·analyze PASS. 새 빌드/실기기 전, 운영 변경0. [상세](task19-owner-ui-followup-20261105.md).

### 2026-11-05 — TEST62 iPhone 설치
6ea7055 소스 Xcode Release·서명·TEST ID/버전62 검증 PASS. iPhone12ProMax LS Math TEST62 설치/실행, 본앱58 보존. 참고 원점수 Owner 검수 대기, 운영DB/Store0. [영수증](task19c-device-verification-20261105.md#test62-참고-원점수-검수-빌드).

### 2026-11-05 — TEST62 참고 원점수 실기기 PASS
Owner 국어/수학 참고 범위·기준·출처 검수 “확인완료”. 실제iPhone 수학3과목 참고표 캡처 확보. 11시험 전수/Android는 별도 미검증, 운영 변경0. [기록](task19c-device-verification-20261105.md#test62-참고-원점수-실기기-pass).

### 2026-11-05 — TEST62 자료·학습 비교
Owner2026학년도9월 수학 참고표 “동일함”: 해당 비교 PASS. PDF 열기/복귀 별도 확인 대기. [기록](task19c-device-verification-20261105.md#test62-자료학습-동일-표시-확인).

### 2026-11-05 — TEST62 PDF 연결 복구
Owner PDF FAIL: TEST resource1건/source unknown/Resolver미배포 확인. 2026·9월 공개첨부49건 동일ID 연결·원문1건 검증 후 TEST상태복구·기존Resolver TESTv1배포. Deno38PASS/실제목록49/국어·수학PDF206 PASS. 실기기 재검수 대기, 운영 변경0. [상세](task19c-device-verification-20261105.md#test62-pdf-실패test-구성-복구).

### 2026-11-05 — TEST62 PDF 실기기 복구 확인
Owner 재실행 후2026·9월 목록/PDF 열기/뒤로 복귀 “완료”. 해당 범위 실기기PASS, 다른시험/Android/운영 검증은 별도. [상세](task19c-device-verification-20261105.md#test62-pdf-복구-후-실기기-pass).

- 2026-11-05: [APP GA4](app-ga4-usage-20261105.md) 유한 메뉴/Registry 이벤트 구현; Firebase 플랫폼 등록·맞춤 차원·승인된 Viewer 적용, 실제 iOS DebugView/GA API 확인. 기존 원장·APP58·Store 보존.

2026-11-05 [후속 앱 최종 통합 감사·1.0.2(63)](app-update-final-audit-20261105.md): APP58 보존, 누락 PDF/문의/이용권 통합, 운영·Store 변경 없음.

## 2026-11-05 APP63 출시 전 점검
Owner 승인 TASK18 기반 운영 적용/PENDING PASS, APP63 iPhone 설치·실행 완료. TASK19 invoker의 운영 Registry SELECT 부재로 적용 보류; scoped definer 수정안 격리2457행 PASS/재승인 대기. 기존16테이블 변경통계 동일(내용해시 검토차단),63/58 산출물 보존·소스9fb4ea3 불변. GA4 보고서 행없음/실기기 문의·History 확인대기, RELEASE_READY=NO. [근거·다음 단계](app63-prelaunch-readiness-20261105.md).

### APP63 TASK19 운영 후속
Owner 수정SQL 승인 후 scoped RPC 설치·2457행 등록/공개, 역할2종/11시험 및 실제HTTP2457행 원본대조 PASS. 기존16테이블 변경통계 동일. Owner 기존 조회 PASS, 자연계 모든 연결대학 준비중 배너 불일치 보고로 RELEASE_READY=NO 유지.9fb4ea3 제품코드 불변. [근거](app63-prelaunch-readiness-20261105.md).

## TASK21 시작
시험별 backend admission+서버필터 Math binding으로 APP 상태/제출일치 보완. 오류/미공개 구분, 부분공개·mixed hold 유지. 집중42PASS, 후속1.0.2(64) 준비. PDF18/846모두PENDING 읽기확인, 운영변경0. [상세](task21-final-release-readiness-20261105.md).


## 2026-11-06 — TASK21 APP64 빌드·Android 서명 경계
- 소스 b9f6e1a: 1,553 PASS/7 SKIP, analyze0; signed iOS IPA/Archive·Android AAB/APK 생성·백업.
- iPhone63→64 유지설치/실행. Android Play 서명58은 로컬 업로드키 APK64와 달라 설치 거절; 삭제0, Owner 내부 테스트 업로드 후 검수.
- 최종 실기기·GA4 및 TASK20 공개 범위 검증 대기, RELEASE_READY=NO. [근거·해시](task21-final-release-readiness-20261105.md).

- APP64 iOS Owner 주요기능 PASS, GA4 실수신(menu/screen/material·Registry ID) 지연 후 확인. 건국 복수문항/경희 제한 안내 후속 정정15검사PASS; 65로 분리, 64 보존.

- Owner는 Q1만 공개된 상태가 최종 의도와 다르다고 정정. 표시 PASS와 전체 문항 서비스 복구를 분리하고65 출시 확정 보류. TASK20의 자료/Package 연결 미완료를 재확인했다. 운영 변경0.

- APP65 전체1555PASS/7SKIP·Analyze0, iOS 설치/서명 및 Android AAB 서명 PASS. Android 별도 합성PDF 저장/열기 Owner PASS. 건국/경희 운영 SELECT로 실제 Math 연결 부족 재확인, RELEASE_READY=NO 유지.

- 2026-11-06 TASK20 Owner 운영 승인 후6문항96행·RPC2개 적용, Catalog72→78/기존72·보호11테이블 해시 보존. WEB8c05fd1/Pagesc6b969ee, 로그인7문항 작성/PDF PASS, APP65 실기기 확인 대기. [상세](task20-priority-natural-connection-20261106.md). 금융 실행·스토어0.

- 2026-11-06 Owner APP65 건국4·경희3 전체 진입/미제공 안내 해제 확인. [TASK20 7문항 진입 최종 PASS](task20-priority-natural-connection-20261106.md), 나머지 대학 연결 계속.

- 2026-11-06 숙명 일반3문항 승인 TEST6회 PASS·실제출력 격리저장/조회81검사 PASS, 운영미적용. [TASK20 후속](task20-priority-natural-connection-20261106.md).


## 2026-11-11 — APP67 학습 기능 통합

APP67 기준 별도 브랜치에서 학습 홈·서버 학교 순위·친구 초대 Native 통합을 구현했다.
기존 타이머/학교 검색/모의고사/출시 산출물을 보존했다. SQL은 격리 후보이며 운영 적용0.
[결과·검증·링크 수신 제한·후속](app67-learning-integration-20261111.md).

## 2026-11-11 — 작업02 SQL 승인 적용·작업03 감사
누적/지원중복 두 함수 적용 및 보존검사 PASS, APP 누적 표시29검사 PASS.
[작업02 결과](app67-learning-integration-20261111.md), [작업03 읽기 감사](task03-mock-five-year-audit-20261111.md).

## 2026-11-11 — 빌드68 기기 설치·추가6시험 수집
iPhone12 Pro Max 삭제 없는 빌드68 설치/실행 PASS, Owner 기능 검수 대기.
작업03 범위17시험 확정, 기존 수집기로 추가6게시글281첨부 확보. 공식정답 검수·운영 채점 공개는 미완료.

## 2026-11-11 — Owner 학습/초대 UX 피드백
공부시간 설명 삭제, 학습에서 바로 OS 공유, 앱 설치 링크 포함. 받은 초대 수동 화면 제거. 집중48 PASS.

## 2026-11-11 — 학습 중복 제거·공유창 Scene 수정
최근 기록 카드 제거,7일 차트 링크 통합, 저장 완료 라벨 숨김, 학교 순위 강조·총 시간 표시.
iOS 공유창의 Scene 접근 수정, 집중49 PASS. 운영 데이터/권한 변경 없음.

## 2026-11-11 — 학교 순위 카드 가독성
Owner 빌드70 확인 후 학교 순위 제목 통합·시간 글자/색상 강조·시간 탭 가입 인원 제거.
학습 통합28 PASS, analyze PASS, 밝은/어두운 테마·확대 글자 렌더링 확인.
[변경·검수 기록](app67-learning-integration-20261111.md). 운영 DB/스토어 변경 없음.
빌드71(source a15711f) 서명 검사·iPhone 삭제 없는 설치/실행 PASS, Owner 화면 재검수 대기.

## 2026-11-11 — 작업03 mixed-v2·5개년 검수 준비

APP71 학교 순위 Owner 확인 완료. 17시험819첨부·417Registry 과목 대조,
단답형/복수정답/전원정답·READY 차단·201건 목록 및2022조회 범위 구현.
Flutter92·analyze·격리PG17·Python7 PASS. 추가 등급컷114표909행은 OCR 검수 대기;
실제 채점 READY0, 신규 검수 완료 등급컷0. 운영 DB/RPC/스토어 변경0.
[상세·미완료·출처·오답노트 계약](task03-mixed-scoring-20261111.md).

## 2026-11-11 — 작업03-A 공식 정답·READY 후보

작업03의 기존 엔진 유지. 417Registry 과목을 READY372/PARTIAL36/NOT_READY9로 분류,
16시험412정답표10,340문항과 추가6시험 표준점수1,026등급행 검증 후보 기록.
전원정답 미응답 만점 제출의 카운터 제약 충돌을 격리RPC에서 재현하고 로컬SQL 후보 보완.
Flutter504/학습회귀112/analyze/Python14 PASS. 운영 변경·앱 배포·스토어 제출0.
[출처·검사·잔여 범위](task03a-official-ready-20261111.md). LegendStudy 자료 사용 Owner 결정은
기존 작업03 공식 검수·데이터 보존 계약에 연결했다.

## 2026-11-11 — 작업03-B 공식 자료·운영 후보 정리

기존READY372 보존,2025수능24과목31형/830문항 추가. 최종396/12/9,443표11,170문항.
12별칭1:N 확인·병합0,9외국어/한문 코드 미확정 유지. raw816/percentile304 검수,
참고1,029행 후보·미만/미배정117사실 별도보존. 운영읽기만 수행, 실제계정제한 보존후보 보완.
Flutter522/학습120/analyze/Python22/격리1,329저장·권한·중복·원복 PASS.
운영DB/RPC 쓰기·배포·스토어0. [승인 범위·증거·재개](task03b-ready-candidate-20261111.md).


## 2026-11-11 — 작업03-C 운영 SQL·검수자료 공개
Owner 승인 후 최신preflight/백업→엔진→draft적재→exact검사→READY공개→postflight.
443키/11,170문항/396과목/17시험, 참고1,029추가·기존2,457해시보존. 전송413은 값동일 compact SQL로 해결.
운영RPC1,329검사ROLLBACK, review검수11건만보존·동시중복/재제출/RLS PASS. Flutter운영Guest 연결PASS,
학습회귀100 PASS·analyze PASS. 신규security advisory0. APP72 서명/설치/실행 PASS, Owner 화면 검수 대기·스토어0.
[결과·후속](task03c-production-rollout-20261111.md).

## 2026-11-11 — APP72 Owner 확인·자동채점 결과 UX
Owner 기능 정상 보고 후 시험명/점수/정오 배너·별도 답안/번호 버튼/공부시간 구분 구현.
내부 출처·중복 이동 설명 숨김, 채점·저장·권한 원본 변경0. 회귀646+렌더3/analyze PASS.
예상 등급은 원점수 우선·같은 시험 환산 자료 기반의 대안 문서화. APP73(1.0.2/73, source b8b824d) 서명/삭제 없는 iPhone 설치/실행 PASS, Owner UI 검수 대기.
[상세·예상등급 대안](task03-result-ux-20261111.md).


## 2026-11-11 — APP74 학습·모의고사 UI와 참고 등급
APP73 Owner 후속: 공부시간 순서·공식 기출 기본·시험 제목 박스·검정 선택 답안.
검수 원점수 기반364키 예상/79키 추정(17시험396과목) 별도 표시, 원본 점수/grade/DB 불변.
회귀708개 중 이전 기본값 기대5개 정정 후 해당19개 재검증 PASS, 렌더4·analyze PASS.
[재현·경계·제한](task03-result-ux-20261111.md). 내부 APP74 빌드 검증 후 영수증 추가, 스토어0.

APP74 source b92d2b9: iOS 서명 빌드·삭제 없는 iPhone 설치/실행 PASS. APP73 hash 동일 보존.
선택 답안 일시정지 대비4검사·analyze·Wiki PASS. Owner UI/등급 확인 대기. 운영 변경·스토어0.


## 2026-11-11 — APP75 결과 제목·과목 통합
APP74 Owner 확인 완료. 결과 목록·상세·답안 확인 제목에 저장된 과목을 함께 표시하고 별도 과목 줄 제거.
[UI 후속](task03-result-ux-20261111.md#app75-과목명-표시-후속). 원본 데이터/채점/등급/운영 불변.

APP75 source c9b4830:55검사·렌더4·analyze PASS, iPhone 서명·설치·실행 PASS. 과목명 표시 Owner 확인 대기.


## 2026-11-11 — 작업04 실제 지원 대학 관리

[구현·검증·일정 후보](task04-applications-20261111.md). APP75 최신633f982 기반 별도 브랜치. MY 고3/N수·기존 WEB RPC·상태 append/정정·부분 저장 재시도. 운영 RPC 정의 SELECT만, 변경0. 공식 모집요강 전형별 일정 차이 확인·홈 일정 미구현. 실기기/릴리스/스토어 대기.


## 2026-11-11 — 작업04 홈 개인화·나의 대학 소식 확장

APP75 별도 브랜치의 지원 관리1a07b70에 홈 Registry/온보딩6단계/편집·드래그·계정 설정/공식 대학 소식 Native UI를 추가했다. 정확 매칭/KST/개정·철회/미확인·만료 분리, 운영 후보 SQL은 로컬 PostgreSQL17만 검증. 운영 DB·RPC·WEB·APP75 설치·스토어 변경0. [구현·25항 인계·테스트·잔여](task04-home-university-news-20261111.md), [후보 계약](../supabase/candidates/task04_home_20261111/README.md).

작업04 최종 검증: 관련93항목PASS, 전체2505PASS/8SKIP/APP75 동일5FAIL, Analyze/iOS profile/Android debug/Wiki PASS. Native360px1x·2x 렌더 확인. 실기기·실서버 동기화·공식 자료 운영 제공은 미검증/미적용. [완료 근거](task04-home-university-news-20261111.md).


## 2026-11-11 — 독립 이메일 인증 안정화
APP75 이후4489603 기반 별도worktree/브랜치. Dashboard 기본 SMTP2/h·OTP3600초 확인,21개 request ID를 edge와 연결: signup18/magiclink3·주소 식별값4개. 미인증5개 E 유지, 전달 로그 NOT TESTED. 재발송/60초 중복 방지/한도·링크 안내/가입 이메일 보존,143격리 PASS·analyze PASS. 운영 메일/설정/DB/LAB 변경0. [상세·승인안·원복·미완료](email-verification-audit-20261111.md#독립-안정화-조사--2026-11-11).


## 2026-11-11 — SMTP 도입 준비 승인·공급자 비교
Resend/SES/Brevo 공식 최신 요금·quota·인증·로그 비교, Resend 우선/Free 검증 추천. 기존 feedback Resend 검수·Gabia DNS(Google MX/SPF,DMARC,Resend DKIM,send CNAME) 확인. 고객지원 주소 소스 확인/공개페이지403 미검증. [설정표·비용·10단계 전환·원복·Owner 승인](email-smtp-provider-plan-20261111.md). 계정/키/DNS/Auth/실제 발송0, c5cd349 코드 보존.

## 2026-11-13 — 운영 안정화 PHASE1

운영 ACTIVE_HEALTHY/52225건/04:48 재기동/exporter temp오류18건 확인. 장애원인·IO/CPU/RAM 미확정, 재시작 후 통계는 장애 전 증거 아님. 원본보존 진단SQL 추가, 운영쓰기0. [증거·미완료](operations-commercial-20261113.md).

- 2026-11-13 운영 순차 PHASE3/4: 기존 Viewer 다운로드 연결·MY 계정별 기기 완료목록/탈퇴정리,846개 활성화/원복 SQL 격리PG 검증. Flutter109 PASS/1 SKIP; 운영SQL·실기기 대기. [상세](operations-commercial-20261113.md).

- 2026-11-13 PDF 활성화: Owner 첫SQL Registry mismatch/0건 보고. 운영846개 대조→비활성1개 제외845개 수정·격리PG PASS. 운영 재적용 대기. 학교 현행3/1 유지 재확정. [상세](operations-commercial-20261113.md).

- 2026-11-13 PHASE4/5: 학년도 구조검색54 PASS, 과목 선택·복원/겹침합계·일주목표 append revision 구현, 학습84 PASS/Analyze PASS. 운영 subject/학교함수 읽기검증, DB쓰기0. [상세](operations-commercial-20261113.md).

- 2026-11-13 PHASE6: 전체2609 PASS/8 SKIP/0 FAIL·Analyze·iOS simulator/Android debug 빌드 PASS,Python5/Deno29·격리PDF845 PASS. main/Store/LIVE 변경0,운영PDF0 재확인·수정SQL Owner대기. [전체 단계 인계](operations-commercial-20261113.md).

- 2026-11-13 PDF 수정SQL 재실패 신고: 정확한 운영 preflight845/845·권한0,현재 재현안됨. PDF845-R2 버전/실패수치/성공영수증 추가·격리844거절/845허용/원복 PASS. Owner 적용대기. [상세](operations-commercial-20261113.md).

- 2026-11-13 14:34KST PDF Success 회신 사후조회: 운영권한/허용0,비활성자료보존. 활성화 미완료·실행 프로젝트/본문 확인요청. [근거](operations-commercial-20261113.md).

- 2026-11-13 PDF Success 원인: 실제 SQL Editor에 주석1줄만 존재,정확한 운영프로젝트 확인. Git밖 전체SQL 텍스트 재전달·바이트일치. 운영실행0. [근거](operations-commercial-20261113.md).

- 2026-11-13 15:36KST PDF 운영활성화 확인: Owner42P01 보고와 별도로 권한845/정책845·R2 ID/key/파일명/SHA 전수일치 PASS,비활성제외·anon 대표92 PASS. 재실행 불필요,실파일 검수대기. [근거](operations-commercial-20261113.md).


## 모의고사 결과 UI 후속 — 2026-11-11
[구현·예상 등급 대안·검증](task03-result-ux-20261111.md).
Owner APP72 기능 정상 확인. 시험명 축약/점수 배너/별도 답안 화면/정오 색상·번호 버튼,
중복 액션·내부 설명 제거, 공부시간3항목 구분. 원본 결과/출처/엔진 보존.
APP73 Owner 화면 확인 후 APP74 후속 구현: 오늘→이번 주→누적, 공식 기출 기본,
시험명 주황 박스·선택 답안 검정/흰색. 443키 중364 예상/79 추정 등급을 원본 결과와 별도 표시.
추정은 같은 과목/선택과목·시험 종류/월 원점수 범위이며 난이도 보정 모델이 아니다.
회귀708개(이전 기본값 기대5개 정정 후 재검증), 렌더4개·analyze PASS.
운영 DB/RPC·WEB·스토어 변경0. 내부APP74(1.0.2/74, source b92d2b9) 서명·iPhone 삭제 없는 설치/실행 PASS.
Owner APP74 화면 확인 완료. APP75 후속으로 결과 목록·상세 제목에 과목명 통합 표시.
APP75(1.0.2/75, source c9b4830) 서명·iPhone 설치/실행 PASS, 과목명 후속 Owner 확인 대기.
관련55/렌더4·analyze PASS. APP74/73/72/71/67 보존, Android 검수 미실행.

2026-11-15: Owner iPhone12 85 사용자 데이터 보존/LAB 정상 확인. 대학 소식 UX 보류 요청으로 홈/편집/온보딩 비노출·저장 설정 보존, 86 재빌드. [QA](app-release-105-readiness-20261115.md).


## 2026-11-26 — P0 Finance/첨삭 인증 분리 검증
Finance11/23 갱신 성공·11/30 만료를 기존 로그로 확인. WEB discovery/exam availability503와 EXAM_WORKER_PREFLIGHT binding=true/credential=false 확인;Pages 첨삭 전용 credential 사전검사 실패,세부 만료 사유 미확인. APP88 공유API 영향,실기기 NOT TESTED. 격리5파일111 PASS,WEB test commit6e6cf2d. 학생 실행·원장·설정·배포 변경0. [근거/복구안](finance-auth-renewal-20261117.md).


## 2026-11-26 — Registry 설정 보존 Production 재배포
Owner 승인으로 기준5fd50a21의 기존 plan 검증 및 동일소스513e641f 재배포6ac93a1b success. 정적3207·라우팅·Production/Preview 설정 동일. 학생 인증 discovery/availability 및 APP88 복구 확인 NOT_TESTED. 실제 제출/DB/Worker 변경0. [상세](finance-auth-renewal-20261117.md#registry-secret-저장-후-보존-재배포--2026-11-26-2340-kst).


## 2026-11-26 — Registry 복구 Owner 확인
Owner가 배포6ac93a1b 후 “확인 완료, 정상 작동.” 확인. 장애 복구 DONE으로 마감; 개별 기기/API 계측/실제 첨삭 제출 PASS로 확대하지 않음. 추가 운영 변경0. [확인 기록](finance-auth-renewal-20261117.md#owner-정상-작동-확인--2026-11-26).


## 2026-11-28 — Mac 개발 환경 정리
Owner 승인 Phase A–I 실행. APFS 여유15.12→152.16GB(+137.05GB), 사용률84.70%. 캐시·중복 사본·미참조 SDK1개·종료 worktree3개·초기 동일 Simulator33개 정리. Git/고유 파일·APP89/DB/원본/Archive 보존 대조 불일치0. 최소150GB 확보 및 기본200GB 목표 PARTIAL; DeviceSupport·QA 상태·Claude VM·Docker 보류. 제품/운영 변경·재빌드0. [결과·삭제 목록·운영 정책](development-storage-cleanup-20261128.md).

## 2026-11-28 — Mac 환경 Phase 3
NDK26.3·초기 Simulator2개·미참조 Docker 공식 이미지4개 제거. Phase3 APFS +2.790GB, 누적+139.836GB. Git/보호파일/Archive/SDK 대조 불일치0, Docker9컨테이너·30볼륨 보존. SDK7/Simulator10/Runtime3 유지; 실기기OS·기기별 QA·런타임·SDK 참조 통합 판단 대기, 목표PARTIAL. [기존 보고서 Phase3](development-storage-cleanup-20261128.md#phase-3--잔여-환경-최적화-2026-11-28-partial).

## 2026-11-28 — Phase4 최종 통합·대규모 정리 종료
Simulator5·iOS27·구 DeviceSupport2 정리, Flutter3.47.7 중복2개 통합(플랫폼658파일 보존·FVM공식전환·로컬참조11파일). 고유 미추적SDK파일6개로3.32중복1개 보존. SDK5/Simulator5/Runtime2 유지. APFS 추가38.26GB·누적178.09GB·여유192.21GB, 보호대조 불일치0·제품/운영변경0. Docker재실행0, 이전PostgreSQL정상종료미확인 유지/다음기동검증. 목표PARTIAL이나 추가삭제 없이 종료. [최종 결과](development-storage-cleanup-20261128.md#phase-4--최종-통합-및-대규모-정리-종료-2026-11-28).

## 2026-11-28 — Flutter3.32 중복 최종 통합·CLOSED 유지
Owner 한정승인으로 development/flutter 실체→FVM3.32 호환링크 전환. 2,005미추적파일 복원성·Git25이력·플랫폼757/IDE64파일 보존, 삭제 전 기존경로/PATH3.32 실행PASS. 참조40파일·SDK36경로·개인checkout 불일치0. 실제 추가2.85GB·누적180.95GB·여유194.81GB, SDK실체4개. 제품/개인파일변경·재빌드·Docker실행0. [기존 보고서 최종 추가](development-storage-cleanup-20261128.md#flutter3320-중복-sdk-최종-통합--2026-11-28-closed).


## 2026-11-30 — P0 운영 검증 및 APP89 재개 준비

운영변경0. [Finance/Registry·첨삭2건](finance-auth-renewal-20261117.md#2026-11-30-개발-재개-읽기-검증): Finance11/29 01:00:35 갱신토큰→12/6 01:00:35 만료/오늘읽기성공, Registry12/26 23:26:04 만료/정상UI·RPC200, 복구후2건completed 일치. Cloudflare관리인증401로내부로그전수NOT_TESTED, 일반학생/양OS도미검수. [APP89](app-release-89-preparation-20261125.md#2026-11-30-재개-준비-재검증) 기존IPA/AAB해시·88ancestry·SDK경로PASS, 무료2미적용·실기기QA잔여. Owner고1/고2·운영비·PITR보류결정통합, Mac정리CLOSED유지. 신규문서/빌드/배포/결제/첨삭/인증갱신0.

## 2026-11-30 — 학생 활성화 읽기 조사
공식main/Wiki·APP88/89·운영DB/API를대조. 개인알림RPC미설치404/공지3건200,과거backend e2b9b61 복원. 소비SQL검토안·격리권한/원복PASS,Flutter46PASS. 기존배지문서에DESIGNED/미구현과Owner소급요구기록. 운영쓰기/배포/지급/Provider0,실학생재현NT. [기존문서](notification-loading-fix-20261111.md).

## 2026-11-30 — 학생 활성화 P0 ACK·비용 추가 진단
운영read-only로ACK terminal guard23514/ERASED8 pending확인,격리합성재현PASS.11/29 edge36,254중ACK8,744·앱개인/공지224,월100만비중외삽안함.기존문서에Cloudflare관리재인증Owner단계·Registry12/19·23·25경보안기록. DB쓰기/배포/자동화/지급0. [상세](notification-loading-fix-20261111.md).


## 2026-12-01 — PR #11 공식 Wiki 통합

Owner 승인으로 PR #11 문서·HTML을 main에 통합. 선행 A~F 및 후속 G·H 보존, add/add 충돌은 최신 HTML 유지. A~H Chrome 렌더 캡처 제출, JS오류0·390px 넘침0. CI NOT_CONFIGURED. Neon DESIGNED/OWNER_APPROVAL_PENDING/NOT_IMPLEMENTED, Catalog25 전체 리스타일 미실행. [상세](student-activation-ui-20261130.md#2026-12-01-pr-11-공식-통합-및-ah-렌더-검수).


## 2026-12-01 — Precision Neon PHASE 1 Native 후보

Owner최신방향·역할정정반영. 별도개발브랜치에Catalog25동일정의/오프라인BadgeView구현, 기존검수판을실제FlutterPNG52장으로갱신. 배지6·기존알림/학습/MY36 PASS, analyze무경고, HTML25카드/52이미지/390px검수. 개별아트·미확정조건승인대기, 엔진/통합센터후속, APP89/운영/ACK변경0. [결과](student-activation-ui-20261130.md#2026-12-01-precision-neon-phase-1-실제-구현).


## 2026-12-01 학생 활성화 PHASE 1~4 개발

대표7개 PrecisionNeon 개선, gateOFF 배지엔진/Native MY·홈/통합센터 구현. Flutter158·DB41격리PASS, analyze/Androiddebug/iOS SimulatorPASS. 실제렌더·정책대기·원복후보는 [UI결과](student-activation-ui-20261130.md#2026-12-01-phase-1-개선-및-phase-24-구현) 및 [엔진](study-badge-system-v1-design.md#2026-12-01-phase-2-구현). 실기기/운영dry-run미검증. 운영DB/ACK/APP89/지급/배포변경0. 공식Wiki만선택게시.


## 2026-12-02

- 학생 활성화 `5aea2f3`: 독립 다크 `/badges`, 홈 알림/배지/편집·MY요약·테마복원·알림읽음/배지ACK분리. Flutter187 PASS/analyze/양플랫폼debug빌드PASS, 실제fixture UI01–25게시. 차단계정queue기아 결함6검사·dry-run요약2검사PASS, 기존DB41재사용. [제품 증거](student-activation-ui-20261130.md#2026-12-02-독립-배지-페이지-및-출시-준비), [P01–18/SQL/실행자](study-badge-system-v1-design.md#2026-12-02-정책-비교-및-운영-준비). 실기기·운영dry-run NOT_TESTED; 디자인/정책/운영/출시대기PARTIAL. APP89/ACK/운영DB/지급/배포0.

- 12/2 최종 배지UX `369f573`: 문구/행간·HOLD학생숨김 후보·현실적100h fixture/A–I렌더. Flutter36·격리DB46·analyze PASS. ID/조건/엔진불변, 운영변경0. [근거](student-activation-ui-20261130.md#2026-12-02-최종-디자인-ux-개선).

- 12/2 출시준비: 전체Flutter2686PASS/9SKIP/0FAIL·전체analyzePASS·격리46+6PASS. 운영SELECT로배지미설치/알림계약일치확인. APP89산출물해시보존·10경로patch-checkPASS(미통합);무료2helper미설치/기존3지급은출시차단. 운영변경0. [근거](student-activation-ui-20261130.md#2026-12-02-전체-출시-준비-검증).

- 2026-12-02 V3/대학컬렉션: a87a8bc Native후보(대표6·상징8·2탭·혼합축하)·관련Flutter70/analyzePASS. 로그인LAB UI16서비스확인, 원문API/일반학생제출NT. Credit계정≠학생UUID 결함 미배포후보수정, DB51+queue6PASS; 운영변경0. 대학서버지급/나머지9원화/권리·정책·운영승인잔여. [기존UI문서](student-activation-ui-20261130.md#2026-12-02-v3-및-university-collection-동시-출시-후보).

## 2026-12-02 대학 심볼 배지 Owner HOLD

대표 시안 불만족으로 대학 심볼 배지 보류. 추가 개선/확대/출시 반영 중단, 개발 후보 이력 보존. 신규 시안 공식 게시는 자동 승인 검토 거절로 미실행; 보류 결정만 공식 상태에 통합. 학습 배지·알림센터 보존, 운영 변경0. [결정](student-activation-ui-20261130.md#2026-12-02-owner-대학-심볼-배지-보류).

## 2026-12-06 — 학습 배지·모의고사 성적 통합 개발

구현 `c9a1d5eef5afa526b366f5b3996cc1cca87e8b14`, 학습/HOLD·APP89선택통합 `10d78f9`. 45공식시험/41등록·655과목, 신규22수학 후보·최종정정 BLOCKED. 성적snapshot·동일시험357컷·계정격리LAB,Flutter2745PASS/9SKIP·DB51·자료539·배지51+6·Analyze/개발빌드PASS. 실기기NOT_TESTED·운영변경0. [실제 결과/다음 작업](task03-result-ux-20261111.md#2026-12-06-최근-3개년-자동채점과-수능-lab-성적-통합). 공식 게시와 제품 배포는 별개.


## 2026-12-06 검증 신규 모의고사 운영 연결

Owner 승인으로 B/C/D 및 후속27/18/2/41, 총174과목4860문항 공개. 고1 62/고2 60/고3 52, 기존성적·키·권한 보존. 격리2770/운영ROLLBACK696 PASS, 전체366/932 READY·잔여566. 소스117bedaa; 앱배포/Provider0. [실제 근거·원복·잔여](task03-result-ux-20261111.md#2026-12-06-고1고2-포함-정답등급-운영-연결).

- 2026-12-06 22:37KST 후속: 고2 탐구72·원문복구138·고3보완23 추가로 신규407과목9825문항 운영 연결. 격리6361/운영ROLLBACK1628 PASS,기존데이터·권한 보존. 전체599/932 READY·잔여333,소수18 QA비활성. 소스e4b4e50b,앱배포0. [출처·각batch·잔여](task03-result-ux-20261111.md#2026-12-06-고1고2-포함-정답등급-운영-연결).
- 2026-12-06 22:52KST 후속: 고2 기존ID5·평가원제2외국어9 추가로 신규421과목10195문항 운영 연결. 추가격리242/운영ROLLBACK56 PASS,기존데이터·함수·권한·RLS 보존. 전체613/932 READY·잔여319,소스03055717. 앱배포0. [운영근거·잔여](task03-result-ux-20261111.md#2026-12-06-고1고2-포함-정답등급-운영-연결).

### 2026-12-06 — 선택10·제2외국어63 추가 운영 연결

- Source `9800804061191afff07ea0785858ef11f4b79d15`: 누적494키/12445문항,45시험932단위 중686READY/246잔여. 신규63개는 기존7시험 ID 보존·과목63/자료126/source7 추가. KICE 공식 분할기준과 통계 관측값 구분.
- 격리7771·운영ROLLBACK1976·관련Flutter84 PASS,Analyze PASS. Migration14개 원문해시 일치, 기존10그룹 digest 보존. Registry 비파괴중지/정확원문 재개 검증. 확대 실기기 NOT_TESTED,앱배포0. [상세](task03-result-ux-20261111.md#2026-12-06-고1고2-포함-정답등급-운영-연결).

- 2026-12-06 승인 후속(최종 검증12/7 00:19 KST): 고1·고2 포함 채점932/932단위 운영 연결(신규740·18880문항, A165/C560/E15). 격리11668·운영ROLLBACK2960·Flutter89 PASS, 기존데이터/권한 보존. E15와 소수23 앱연결·실기기QA는 PARTIAL. [최종 결과](task03-result-ux-20261111.md#전-학년-정답배점-연결-최종-대조--12월6일-승인-후속), 구현 `88226aeb`. 앱배포/배지/ACK/Provider0.

- 2026-12-07: 통합출시 검증 진행. 전체Flutter2776PASS/9SKIP·Analyze PASS, 소수23 QA iOS설치 완료/실기기흐름 대기. 전체932 등급읽기분류 A181/C733/E18; 기존192 미연결3개 추가확인. [진행 기록](task03-result-ux-20261111.md#2026-12-07-통합-출시-검증-진행). 운영변경0.

- 2026-12-07: Android 소수배점 QA release 빌드 PASS, 성적/등급 DB161검사·경계1138 PASS. 실제 기기 E2E는 별도 대기.

- 2026-12-07: Owner 승인 무료2 Migration 운영 적용. 사전/사후·6테이블 hash 보존·롤백 신규지급2/중복방지 PASS. 검수잔존0. WEB3 안내 불일치 및 실제 UI NOT_TESTED 기록. 배지/ACK/배포0.

- 2026-12-07 21:11 KST: 무료2 WEB 배포224662a3, source dd71b63. 운영 요금·약관·환불2/기존지급보존 PASS, 81tests/타입/빌드 PASS, DB6테이블 hash동일, APP배포0.

- 2026-12-07: Owner 무료2 개발 CLOSED 확인. 로그인 안내창/APP 표시를 통합 실기기QA로 이관, SQL반복금지. 후속6범위와 기존 운영승인 경계를 정리.

- 2026-12-07: 배지24양상태 Flutter실렌더·미확정정책표·G/H 설치OFF→dry-run→활성 승인범위 및 삭제ACK10건/v38 전환준비를 기존문서에 통합. iPhoneQA1.0.8+90확인, Android없음. 운영변경/지급0.

- 2026-12-07 Android Galaxy S8 QA 1.0.8(90): 고1 통합사회4.5/고2 통합과학5점·예상9등급 저장 및 완전재실행 복원, 통합센터 공지/개인0건 PASS. 나머지 실기기 범위 NOT_TESTED. 기존 앱 보존; 상세 task03-result-ux 기록.

- 2026-12-08: Owner확정P01 5분 반영,G/H운영OFF설치·RLS/ACL/기존원본보존. 전체1,106명dry-run→30명82개, 실제지급/알림0. P04/P05반복달성이력최소GAP보고. 삭제tokenV2/v39전환·정상수신10건ACK/pending0, 시간대별관측분리. E18수학전체컷추가후보는원출처검증전미적용. Flutter범위50/G56/H26/AnalyzePASS.

- 2026-12-08 00:22 KST: 삭제ACK15분검증PASS(ACK149실패→10성공,23514=0,pending0),1h/24h미도래. Android실제QA1→QA2/완전재실행격리PASS, 원래QA1성적6건/QA2빈목록일치.

- 2026-12-08: Owner 지적에 LAB 서비스 설명 복원149bb773·후속import정리, Flutter13/analyze/양OS QA빌드설치PASS. Android 실제카드 확인·B→A 기존6건복원PASS. iPhone 새문구시각검수NT. [근거](task03-result-ux-20261111.md#2026-12-08-lab-설명-복원-및-계정-복귀-검수).

- 2026-12-08 00:38 KST: LAB개편DONE유지. 배지G/H OFF·awards/outbox/jobs/runs0 및ACKpending0/claim10/ACK10/max1 재확인. 기존1106명dry-run30명82개 재사용,실제지급결정표/P04·P05GAP/출시게이트를기존문서에통합. Android A→B→A격리PASS근거구분,1h/24h미도래NT. 운영쓰기/새배포0.

- 2026-12-08: 반복성취최소증분8b54e706·기존엔진재사용·격리93PASS. 최신동일snapshot1106명→30명82개/기간48행/묶음30건,버전/hash고정·승인/원천변경/실패원복검증. 운영추가설치·지급·알림·활성화0, iPhoneLAB문구OwnerPASS. [승인패키지](study-badge-system-v1-design.md#2026-12-08-p04p05-최소-보완-및-최종-소급-승인-패키지).

- 2026-12-08 01:08 KST: 삭제ACK1h PASS(tokenACK10/204·23514=0·pending0·max1·소진0,v39 HTTP59/200). 24h12/9 00:06:52미도래NT,재배포0. [관측근거](notification-loading-fix-20261111.md#2026-12-08-1시간-운영-관측-pass).

- 2026-12-08: 소급후알림→배지빈화면을피하도록승인후학생조회ON·자동실행OFF후보af572be4보완. 지급후보10PASS/합계94PASS. 실제운영쓰기0,최종승인범위에조회/queue ON을명시.


## 2026-12-08 학습 통계 가독성 후속

기간별 합계 행·색상·구분선 및 주간 비교 별도 카드로 보완. 계산/기록 불변, 집계·화면26 PASS/Analyze PASS. [실제 Flutter 렌더·검증 범위](student-activation-ui-20261130.md#2026-12-08-학습-통계-요약-가독성-보완). 양OS 신규빌드/실기기 NOT_TESTED.

## 2026-12-08 APP90 PHASE4·5

제품56348388/검수후보1b19415a — 하위화면·공통모달 최소 확대,18개 합성 actualFlutter렌더,전체2841PASS/9SKIP·AnalyzePASS·양OSQA BUILT. iPhone12설치PASS/Locked·Android미연결로실기기NOT_TESTED. 출시88→후보전체Claude2리뷰범위준비,리뷰실행미완료. 운영/지급/Store0. [상세](student-activation-ui-20261130.md#2026-12-08-app90-phase45-최종-통합-후보).

## 2026-12-08 고1영어자료복구

Owner승인:1707/1712 정답·해설2건운영추가,기존공식채점근거PDF재사용·hash/영어페이지검증PASS,anon/공개REST2건PASS. 기존자료24행보존·성적/앱배포0. [근거](materials-final-closeout-2026-09-27.md#2026-12-08-고1-영어-정답해설-복구).

## 2026-12-08 고1영어 합본 복구 반려 정정

Owner의영어단독자료요구에따라직전추가합본2건비공개원복확인. 복구DONE철회/PARTIAL. 원문PDF명칭의Boxhref는실제mp3로확인,단독정상주소미확인·Owner확인게시글주소요청. 기존자료/성적변경0. [기록](materials-final-closeout-2026-09-27.md#2026-12-08-owner-반려-영어-단독-자료-요구--합본-철회).

## 2026-12-08 1707·1712 영어 단독 PDF 최종 복구

Owner지정원문재조회로단독4페이지PDF확인,기존2ID유지교체. 운영resolver→다운로드→원문hash양쪽PASS. 합본URL/페이지안내제거·기존자료/성적보존. 이전부재판정정정. [근거](materials-final-closeout-2026-09-27.md#2026-12-08-최종-정정-17071712-영어-단독-pdf-연결-완료).


### 2026-12-08 APP90 최종 실행 점검
Claude리뷰종료/P2철회Owner수용. DBdecimalON·QAON/Store설정미확정 구분. Owner별도승인 P04/P05 OFF설치·검증PASS, 지급0; 원천변경으로v3 1109명/30명82개/기간48 재확정. Android최신QA설치/홈확인,계정격리중복요청중단. [상세](app-release-89-preparation-20261125.md#2026-12-08-최종-실행-점검-및-리뷰-종료). 실제지급/live/Store0.


### 2026-12-08 배지 v3 실제 소급 승인 실행
직전원천/manifest일치·기존SQL동일확인후30명82개/기간48·묶음축하/알림각30 COMMIT. 누락/추가/중복0,원천hash보존,조회ON/H·cronOFF. QA1/2비대상으로실제획득/읽음/ACK기기검증잔여. 정식release공통소수ON설정4PASS. [지급근거](study-badge-system-v1-design.md#2026-12-08-v3-승인-소급-지급-완료).


### 2026-12-08 review 실계정 QA 피드백
배지지급2개정상/이전QA조회flag누락확인,ON QA설치·정식wrapper재발방지. 홈액션오른쪽정렬1fdb05ed·18PASS/Analyze0. review운영읽음/ACK독립·멱등RPC검증PASS(rollback보존),실기기ACK는잔여. [상세](student-activation-ui-20261130.md#2026-12-08-지급-후-qa-배지-조회-및-홈-액션-수정).


### 2026-12-08 review 최종 검수 진행
Owner배지2개/홈정렬PASS,운영알림read저장·축하ACK미확인으로독립성확인. 기기확인/재실행결과대기,임의ACK0. H/cron/자동알림OFF·queue미처리0. [자동활성화최종범위·중단절차](study-badge-system-v1-design.md#2026-12-08-review-최종-실계정-검수-및-자동-활성화-승인-범위). Store0.


### 2026-12-08 자동 지급 활성화 승인·사전검사 일시중단
Owner H/cron/자동알림ON승인확인. review기기보고와서버ACK NULL불일치발견,원인확인전변경보류·재승인불필요. 기존82지급/기간48/모든자동OFF보존. [근거](study-badge-system-v1-design.md#2026-12-08-자동-활성화-승인-및-사전검사-불일치).


## 2026-12-08 — Owner 네온·MY·홈·알림 시각 보완

제품16690f2d,공통발광A/B/C·밝은MY배지·그룹경계·홈표면·센터radius. [실제Flutter10이미지/98PASS/Analyze/승인단계](student-activation-ui-20261130.md#2026-12-08-owner-실기기-시각-보완-검수-후보). 최신양OS빌드/실기기/전체회귀NOT_TESTED(디자인확인후). 20:26KST30명82개/기간48보존,실행기·cron·신규전달OFF,reviewACKNULL. 운영쓰기/Store0.


## 2026-12-08 — C안 기반 다층 네온

제품4c15d0c7,기존심볼Path/숫자/링네온·MY주변광분리. [104dp비교/24개/상세/축하](student-activation-ui-20261130.md#2026-12-08-c안-기반-다층-네온-튜브-검수). 회귀54/렌더2PASS·AnalyzePASS·미획득7PNG동일. 최종시각확인/전체회귀/새양OS빌드/실기기성능미완료. 운영쓰기/ACK소진/Store0.

## 2026-12-08 Precision Neon 최종 UI 및 성능 보완

Owner 최종 디자인을 확정하고 MY/상세/묶음 주변 UI만 정돈. 정지한 획득 메달 native DPR 캐시로 반복 GPU 비용 완화, 전체2842PASS/9SKIP·AnalyzePASS. Android drive 종료정리로 기존 APP88이 삭제되는 사고 발생, Play1.0.6(88) 재설치·기존 로컬 데이터 보존 미확인. 기존 앱 보존 FAILED/업데이트 NOT_TESTED로 기록하고 사전 QA ID 검사 및 keep-app-running을 필수화했다. [최종 근거·잔여](student-activation-ui-20261130.md#2026-12-08-precision-neon-최종-확정-및-출시-검증). 운영 추가지급/ACK쓰기/자동활성/스토어제출0.

## 2026-12-08 APP90 잔여 검증 및 기기 보호

제품59aa·디자인/전체회귀/서명산출물 보존. qa-profile-safe 보호도구3PASS/양OS ID검사·삭제옵션거부. Android APP88재설치확인·MY미로그인, Owner지정admin 서버학습6/성적4/잔액92/배지3/최근2/홈revision2 존재(기기복원과구분). 실제ACK는review가아닌admin21:43:34 저장/HTTP200 확인, 알림읽음과독립. 30명82개/기간48·대기0/중복0·H/cronOFF 유지. 최종AAB/IPA해시재확인·공식내부테스트업데이트경로검토, 업로드0. [상세 및 미완료](app-release-89-preparation-20261125.md#2026-12-08-최종-출시-잔여-검증--운영-데이터와-기기-복원-구분). 삭제ACK24h미도래/기존예약유지.


## 2026-12-08 배지 자동 지급 운영 ON

Owner OFF해제/명시승인 후 패키지9SHA·운영함수4MD5·권한/단일cron/기준지급수 대조PASS. 22:48:13KST H·cron3·G신규알림ON,22:50/22:52 실제cron성공(19.558/39.651ms). 30명82개/기간48·중복/대기/실패0·reviewACKNULL 보존,신규지급0. 15m/1h/24h 관측예약ACTIVE,미도래NOT_TESTED. 제품/빌드변경0·Store0. [근거](study-badge-system-v1-design.md#2026-12-08-자동-지급-및-신규-알림-운영-활성화).


## 2026-12-08 배지 자동 지급 15분 관측

23:04:54KST 확인:고정15분cron7/7성공·평균18.478ms/최대39.651ms,경계후1회성공별도. 30명82개/기간48·신규0·대기/실패/중복/미전달0·reviewACKNULL. 무처리안정성PASS/실제신규지급E2E NOT_TESTED. 15분예약종료,1h/24h유지. [근거](study-badge-system-v1-design.md#2026-12-08-자동-지급-15분-관측).


## 2026-12-08 현재 출시 요약 정합성 정리

current-status 본문/JSON의 현재후보를APP90 1.0.8(90)/59aaab2f BUILT·UNRELEASED로 일치. APP89/이전JSON은 history에보존, 완료된배지정책/소급/활성화를승인대기에서제거, WEB12/7근거반영. 기존3관측예약ACTIVE확인·중복예약0. 보호실행기check PASS 후 Android com.legendstudy.app1.0.6(88)/Play설치확인; 시스템UI만노출되어로그인후복원대조미완료. 재설치/초기화/재빌드/운영쓰기/Store0.


## 2026-12-08 APP90 Owner 출시 산출물 전달 및 개발 종료

기존59aa/1.0.8(90) AAB·IPA해시일치/서명확인, Archive및ZIP을 Downloads 정식전달폴더에보존하고Finder열기. QA구분·스토어별한국어설명 전달. 재빌드/운영변경0. Owner직접업로드/심사제출 예정,실제결과 RELEASE_CONFIRMATION_PENDING; 미검증기록/3관측예약유지. [산출물](app-release-89-preparation-20261125.md#2026-12-08-owner-직접-업로드용-최종-산출물-전달).


## 2026-12-08 배지 자동 지급 1시간 관측

23:49:49KST읽기:고정1시간cron30/30성공·평균17.026ms/최대39.651ms. 30명82개/기간48·신규0·실패/중복/대기/미전달0·reviewACKNULL. 무처리안정성PASS/실제신규지급E2E NOT_TESTED. 1h예약완료삭제,배지/삭제ACK24h예약유지·운영변경0. [근거](study-badge-system-v1-design.md#2026-12-08-자동-지급-1시간-관측).


## 2026-12-09 삭제 ACK 24시간 관측 완료

고정24h tokenACK11/11성공·sink11·pending/소진/중복/23514오류0. 최초10건후실제1건10:53KST1회정상처리. cron1440성공,Worker39/11파일manifest·DB4함수hash일치. 24h PASS,1회예약종료·운영쓰기0。[상세](notification-loading-fix-20261111.md#2026-12-09-삭제-ack-24시간-관측-pass).


## 2026-12-10 배지 24시간 지연 관측 완료

실행지연을명시하고고정24h별도집계:cron720/720성공·평균16.984ms/최대59.439ms. live1건처리/경계후1건추가,짧은학습으로신규지급0. 기존30명82개/기간48보존·오류/중복/현재대기/미전달0. 24h운영관측PASS·조건충족지급E2E NOT_TESTED. 1회예약종료·운영쓰기0. [상세](study-badge-system-v1-design.md#2026-12-10-배지-24시간-고정창-및-지연-관측-완료).

## 2026-12-10 — 오답노트·프리미엄 Phase1

공식main/운영DB/Flutter/WEB/Catalog 읽기대조. 45시험932단위·A181/C733/E18, 38attempt/1130답안·복원후보38·집계불일치0; 응답오답215/미응답오답246, 성적메타스냅샷8/미보존30. PDF좌표+캐시·계보/이력·구독권한 설계와 비용가정/권리미확인/Owner 결정 기록. 제품·DB·운영·산출물 변경0, 새기능E2E NOT_TESTED. [상세](task03-mixed-scoring-20261111.md#2026-12-10-오답노트-및-프리미엄-phase-1).

## 2026-12-10 — 오답 콘텐츠 원본 조사 1차

격리9890d47e: PDF1483/1.412GB/8389쪽 구조검사, 손상0·중복사본2·내용불일치1·원본변경0. 제외후45시험751단위765key19535행, 원본READY502/문항승인0. 10과목군20PDF Pilot·11테스트PASS, 공통부/해설/실고유문항검수잔여. source자료와운영읽기만, APP90/DB/공개/결제변경0. [공식 상세](task03-mixed-scoring-20261111.md#2026-12-10-owner-원본-전수-조사-및-콘텐츠-pilot-1차).


## 2026-12-10 — 콘텐츠 Pilot 고도화·무료 Phase2 격리 후보

격리5a7fd83b: 정밀READY662/765(+160), 추가PDF30/267쪽, Pilot289/290영역연결·승인0·전체확대HOLD. 로컬검수도구/복습RPC후보/Native목록,25Python·24로컬SQL·4Flutter PASS/Analyze PASS. 실제고유문항·정확도·host연결미완료,운영쓰기0·원본/APP90보존. [상세](task03-mixed-scoring-20261111.md#2026-12-10-콘텐츠-pilot-고도화-및-무료-phase2-격리-후보).


## 2026-12-10 오답노트 무료 Phase2 진입 및 Pilot 품질 검증

격리 dd72736c/959b79fa: 무료4진입·시험/과목/attempt필터·성적삭제 오답보존·개별숨김·계정guard. 31Python/48SQL/90Flutter·Analyze PASS, 합성 Flutter10화면. Pilot다단/다중페이지 수정290연결,최신승인0·전체확대HOLD. 외국어14PDF+합본추가,READY662유지/103미확정. [범위·실측·미완료](task03-mixed-scoring-20261111.md#2026-12-10-pilot-품질-검증-및-무료-phase2-진입-연결). 운영/원본/APP90변경0.


## 2026-12-10 오답 삭제 계약 승인 및 원본 대조 후속

격리2e3c11c9: Owner승인 숨김/복원/명시삭제 분리·old attempt 부활차단·원성적보존. 전체Flutter2869PASS/9SKIP·Analyze·76SQL/33Python PASS. 실제Flutter10화면 갱신, 운영읽기38응시/오답461발생339항목·적용0. 일본어30 원본대조/국어공통4블록 부분검수,승인0. 공통추출v3.4 전체290재처리,READY665/잔여100·고유물리문항미확정. [근거·한계·다음 작업](task03-mixed-scoring-20261111.md#2026-12-10-삭제-계약-승인-및-pilot-원본-대조-후속). APP90/원본/운영보존.


## 2026-12-11 오답 상세 버튼 간격 조정

59fb53e9: 버튼 사이12/20/8dp 적용, 집중28PASS·Analyze PASS·실제Flutter 화면 확인. [근거](task03-mixed-scoring-20261111.md#2026-12-11-오답-상세-버튼-간격). 운영/원본/APP90 변경0.


## 2026-12-11 수학 콘텐츠 대표 시험 검수

격리14441736: 수학30문항 원본·추출물 실제 대조/기술승인, layout-v3.5 공통경계 수정·37Python PASS. READY665보존·한국사 해설 오연결1격리·전체고유문항 미확정. 운영패키지6해시 일치/운영적용0. [범위·실측·잔여](task03-mixed-scoring-20261111.md#2026-12-11-수학-대표-시험-기술-검수-완료).


## 2026-12-11 — 한국사20 기술 검수 및 수학90 증분 추출

격리94c8b787: 기존수학30보존+한국사20기술승인(원본·수정본·EBS정답배점대조),공개0. 3단선택과목 경계/정답표/한국사 장식 공통수정41PythonPASS. 새수학90연결/시각미검수. 한국사누락해설1확보·원천hash일치/READY665유지. 최신38응시461발생339개fingerprint동일;실제삭제guard/열ACL을넣은로컬77SQL callsPASS,운영전체복제/E2E미검증. 원본·APP90·운영변경0. [상세](task03-mixed-scoring-20261111.md#2026-12-11-한국사-기술-검수-및-수학-증분-생산).


### 2026-12-11 — 과거 Taxonomy HOLD 및 오답노트 복귀

Owner 지시:15fe19c2/codex/day-7-school-neis와 검증 보존, 운영seed/재공개/main
제품병합/오답branch 통합 금지. 기존 taxonomy 문서에 후보HOLD 및projection 실패2건 기록.
최신 오답94c8b787·공식0b00d174 복원 후 e7a686aa에서 안내상자 crop 경계 수정;
43Python PASS, 새수학90 중3개 좌표 변경/원본 대조, 기존 승인수학30 불변.
추가승인/운영/공개0. 상세는 기존 task03-mixed-scoring 문서; 새 인수인계 문서 없음.

## 2026-12-12 — 오답 세션 통합·수학90 실제 검수

1b7476b9: 새 수학90 기술검수 완료·누적140, 분수 해설 경계/마침표 없는 출제의도 제목 보완·Python45PASS·승인140 좌표 영향0. 원천 SHA/상세해설 대조20키 READY 추가(685/765). 실제 고유문항/운영전체호환성 미검증 유지. 원본/운영/APP90 변경0. [근거와 잔여](task03-mixed-scoring-20261111.md#2026-12-12--세션-통합과-수학-90문항-기술-검수).

## 2026-12-12 — 오답노트 Claude 리뷰 보완

개발 `0d50ecb8`: WN1/4/5/6 수정, 운영 dependency 읽기 확인, 실제20테이블/38함수 격리28PASS. Flutter2876/9SKIP·Analyze·Python46·SQL98PASS. WN2/3/7 잔여 분리, 승인140·READY685 보존. [범위·근거·미완료](task03-mixed-scoring-20261111.md#2026-12-12--claude-wn-리뷰-보완-및-운영-의존-검증). 운영 변경0.

## 2026-12-12 — Claude 최종 리뷰 문서 선택 통합

리뷰 `7d462268`의 Wiki 차이만 공식 문서에 반영. 검토대상d4a63d3d/보완소스0d50ecb8·기존 최신 결과 보존. 로컬290 상태별 원시 집계 재확인·140 시각 대조와 Claude NOT_TESTED 구분. [최종 기록·정확한 재검토 범위·잔여](task03-mixed-scoring-20261111.md#2026-12-12--claude-최종-기록-통합과-재검토-범위-확정). 제품/운영 변경0, 전체 회귀 반복 없음.

## 2026-12-12 — 내신 LAB Phase 0 조사·설계

- [내신 LAB Phase 0](internal-lab-phase0-20261212.md) A–O·13화면·7보존질문·운영비 시나리오 작성. 공식 main22f2d9a9, APP90제품59aaab2f/읽기HEAD850032e4, 오답0d50ecb8 구분. 별도 codex/internal-lab-phase0-20261212 worktree.
- 코드 및 운영 information_schema/subjects SELECT 확인: 내신 준비화면, 과목v1 23개/curriculum NULL, 대학학과는 text 참조, 실제 수능 snapshot·Credit 재사용점 확인. APP90 전달 AAB/IPA hash 기존기록 일치.
- 셀티 초기 검색 후 Owner 결정으로 조사/복구만 HOLD; 개발 선행조건 해제, AWS 실행0. 기존 오답 Claude 후속은 독립 유지.
- Wiki만 변경, 제품/DB쓰기/배포/결제/AI실행0. 신규 서비스 E2E/실원가 NOT_TESTED. 다음 Owner 범위 검토→공식자료·격리 Pilot.
- 공식 게시: `8ad9b30e` 문서9파일 origin/main push 후 공식 main checker `--official` 전체 PASS(11,983 bytes/4,380 links). 제품 코드 병합0.

## 2026-12-12 — 오답 A/B/C 진행

Claude2차879ef5f8 선택통합, 내신Phase0보존. 신규한국사20검수→누적160, 기존685매핑유지. 운영read-only38응시/461발생/339고유, Worker격리53PASS. 외부E2E실행안·프리미엄Native/계보/entitlement계약초안, 운영미변경. [근거e0190f99·트랙별한계](task03-mixed-scoring-20261111.md#2026-12-12--리뷰-종료와-track-a-b-c-전환).

## 2026-12-12 — 내신 Phase 1 실제 격리 구현

- [기존 내신 명세 후속](internal-lab-phase0-20261212.md#phase-1-implementation--2026-12-12): APP90제품59aaab2f 기준 별도 codex/internal-lab-phase1-20261212, 공식 Wiki0a376f30 복원. A성적/RPC·Bprivate업로드/검색·C공식자료/DSL·DNative 구현, 운영0.
- 성적37·학교25 격리 SQL 검증, 입시22+필드provenance34 검증. 검수APK는 com.legendstudy.app.internallabqa, 실제 출시/설치 아님. 화면·정확 미완료·후속은 feature 본문 단일 참조.
- 독립 리뷰의 public whitelist/NULL CAS/분포/계정전환 P1 보완. 셀티/HOLD·오답브랜치·APP90 파일해시 보존. 본 작업은 전체 서비스 DONE이 아닌 PARTIAL, 운영/실원본/전체 대학 환산 별도.
- 구현 소스8e19da86; 최종 Flutter2861PASS/9SKIP·AnalyzePASS·Android 별도QA APK BUILT. 공식 main에는 Wiki/검수PNG만 게시하며 제품 미병합.


## 2026-12-12 — 내신 성적표 표 OCR·연구 Import 후속

- Owner의 완료된Phase0 `42ef2ae5` 기준을 유지하고 [표·셀 인식 후속](internal-lab-phase0-20261212.md#phase-1-transcript-tables--2026-12-12)을 실제 구현. source e4e9c417, 별도 내신 worktree/branch 유지.
- Native 좌표·PDF·복합셀/빈칸/미이수/다중페이지·원본 대조·가중평균 검산·확인 후 기존 입력, dataset별 다학기 연구 staging. 합성 actual Vision43/31tokens·3과목8필드·평균1.90 확인.
- 전체Flutter2909PASS/9SKIP·집중48PASS·전체Analyze clean. 실기기/다양한 실제양식·영속연구Import/Hosted lifecycle은 미검증/잔여. 운영DB/배포/유료AI0, APP90 hash·890a clean, 오답/셀티/AWS HOLD 보존.

## 2026-12-12 무료 오답노트 운영 적용 및 APP91 준비

Owner직접실행위임후Migration20261212050511적용,38응시/461발생/339고유및성적3해시불변. RLS/RPC admin/review·anon거부PASS_SCOPED,핵심Flutter34PASS. 양OS1.0.9(91)정식서명BUILT/미업로드,제품9d668c2d/증거919fe8a5. APP90양OS출시Owner확인. 외부E2E배포후·콘텐츠비차단·운영사용자삭제0. [근거](task03-mixed-scoring-20261111.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보).


## 2026-12-12 — 내신 Phase1A–C 상세 아키텍처·데이터 계약

- Owner 순서 변경을 [상세 명세](internal-lab-system-spec.md)에 반영. Phase0 조사 반복0·추가 제품구현0, 진접고4학기/고1-1미확보·원본보존/OCR·Import HOLD 명시.
- 5시스템/7Domain, 50테이블476컬럼·ERD/DDL·권한/생명주기, 42API/RPC116Schema, Rule AST, Worker·포인트/권한, 13화면A–F, 구현의존/검증/Owner정책 작성.
- LegendStudy 운영metadata SELECT만: 기존키/RLS/컬럼·계정gate 확인, 학생행조회0·DB쓰기0. 정적SQL/OpenAPI/FK/소량합성계약 검사; runtime/전체UI완성으로표시하지않음. 기존e4e9c417/APP90·오답·Taxonomy/셀티 보존.

- 최종 정적 검사: SQL314문장·105FK·50표RLS, OpenAPI42/116, 합성Schema11·Rule5 PASS. 런타임/DB 적용0. 재현 스크립트와검증결과는기존Wiki/design아래에보존.
- 공식 게시22b98714 push 후 official checker 전체PASS(current-status11,905bytes/links4,446). 설계소스d59e199b, Wiki만선택게시·APP90hash보존·기존e4e9c417제품미병합.

## 2026-12-12 사용자 확보 우선 사업 전략 확정

Owner결정을제품전략/수익화/장기데이터/수능오답/내신문서에연결. 무료단계출시·통합프리미엄공동출시/상품·구독HOLD·기존무료/논술/광고보존,공통서버entitlement 및KPI정의v1반영. 실제KPI수집/수치산출·제품코드/DB/빌드/배포변경0,진행개발중단0. [단일전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄).


## 2026-12-12 — 내신 2028 대입 Codex 독립 설계 보완

[공식근거·독립안](internal-lab-2028-design.md): 교육부훈령555/2026기재요령·평가원·대교협·연세서울/미래·한양 현행시행계획 대조. 기재프로필/이수연도·P/미이수·분포반올림 수정,50표494컬럼/42API125Schema·Rulev2·13화면 네분석영역. 정적기존16+추가31PASS, 실제학생/DB쓰기/제품변경0. Claude실행경로없음·결과PENDING/교차검증미착수; 진접고2027·셀티/TaxonomyHOLD 유지.
- 2028독립안 공식게시34df79ee 후 official checker PASS(11,931bytes/4,495links), 소스273e67eb. 최신사업전략d7016593 보존·Wiki만반영·제품/운영변경0.

## 2026-12-12 — APP91 출시 완료 및 내신 개발 집중

Owner 확인으로 [APP91 양OS1.0.9(91) RELEASED](app-release-89-preparation-20261125.md#2026-12-12-app91-정식-출시-완료), 소스9d668c2d 보존·AAB/IPA SHA 기존일치·Archive존재 확인. 잔여 E2E/실기기/업데이트/성능은 별도 운영 PARTIAL/NOT_TESTED. 신규 개발 최우선 내신 LAB·수능 콘텐츠 독립·사용자확보/통합프리미엄·HOLD 유지. 공식 main db7a2114 계승, 제품/DB/유료AI/결제/배포 변경0.

기존 Codex 독립안273e67eb·정적47PASS를 보존하고 [농어촌·특별전형 clause와10개 수용 사례](internal-lab-2028-design.md#10-app91-이후-개발-집중과-자격-조건-상세-보완)를 후속 명세로 추가. Claude 결과/교차검증은 미완료. 새 DB/API operation이나 실제 자격 판정 엔진을 구현하지 않았다. Wiki 검사기는 다음 Store 후보 미지정(null+사유)을 허용하도록 보완해 출시APP91을 계속 UNRELEASED로 표시해야 했던 제약을 제거했다. 기존 역사적APP88 소스 검사와 main ancestry 검사는 유지한다.

검증: Wiki 검사기18 tests PASS(미지정 후보 허용·사유 검증·기존 출시 소스 검사 유지), task Wiki 구조/링크/출시·Git 정합성 PASS, diff whitespace PASS. 기존 설계47건은 계약파일 변경이 없어 재실행하지 않았으며 위10사례는 명세 검토용으로만 기록했다. 공식 게시 후 원격 일치 검사는 별도 실행한다.

공식 게시 `6f2b4fc0`(전용 branch `1170ac4a`) push 후 공식 main checkout의 `python3 tool/check_wiki_handoff.py --official` 전체 PASS. current-status11,269bytes·내부링크4,508. 문서/검사도구만 게시했으며 제품 코드 병합·운영 변경0.

## 2026-12-12 — 내신 설계 종료 및 첫 실행 마일스톤

Owner가 실제 개발 승인·문서CROSS_REVIEW_PENDING gate 해제를 결정했다. [구현 `3ebc8c03` 및 실제 검수판](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12)을 전용 branch commit/push. 성적117SQL·기출25SQL·Rule61·HTTP7·Flutter전체2926PASS/10SKIP 및 서버별도2PASS·최종domain9PASS. 전체 DartAnalyze PASS; flutter analyze LSP도구오류는 구별. NativeQA APK/로컬SQL연결Flutterweb BUILT, 수동입력→저장→전체/교과/학기평균 확인.

NULL계정허용·재이수UUID/역방향연결·nested snapshot/늦은응답·Rule Schema중복not 결함 수정. source/data생명주기와7보존답변 계승. 코드범위별 Codex독립검토, Claude수행으로표시하지않음. 기존 APP91/운영데이터/서비스 변경0·유료AI0·학생반입0. Full50schema/42API·HostedJWT/탈퇴E2E·전체대학환산·APP91출시통합은 후속, 실제구현 계속. 공식 main에는 Wiki만 선택게시한다.

공식 게시 `b1862563` push 후 공식 main checkout의 `python3 -B tool/check_wiki_handoff.py --official` 전체 PASS. current-status11,319bytes/내부링크4,525, 공식원격·출시·Git정합성 확인. 제품 구현3ebc8c03은 main미병합, Wiki/검수이미지/정적설계결함 증거만 선택게시.


## 2026-12-12 — 내신 통합 M1–2·실제 Android OCR 검수

[통합 구현·실측](internal-lab-phase0-20261212.md#integrated-milestone-12--2026-12-12). Codex 단독 책임 전환, Claude c211e9a0 UI패턴/출시APP91 제품코드 선택통합. atomic8RPC·typed서버draft·촬영/PDF표 preview·다중행입력·기존study연결 구현. SQL215/HTTP10/FlutterSQL3/전체Flutter2999PASS·11SKIP 및 최종UI23PASS, Analyze/OpenAPI PASS. Android실제OCR 합성27칸중25칸 인식·누락2칸 저장차단 및 수정후1.90 확인; 일반정확도인증아님. NativeQA/WEB검수판 BUILT·운영/유료AI/학생자료/결제변경0. M3–7와Hosted/물리촬영/iOS/WEB사진Worker 남음, 별도인수문서0.

## 2026-12-12 — Meal community isolated implementation

[급식 무료 커뮤니티](roadmap-monetization-and-in-app-learning.md#meal-community-20261212)를 APP91 기반 별도 worktree에 구현. Native 피드/작성/상세/댓글/MY/신고·차단/관리자, server-authoritative RPC·private media·탈퇴 cleanup. SQL65/Flutter6/기존급식·탈퇴51/Deno26 PASS, Android debug·iOS simulator·Web 검수판 BUILT. 합성 로컬 DB 브라우저 댓글 저장1 확인·개별12렌더. [소스](https://github.com/LC3808/legendstudy-app/tree/e0fd604b). 운영 DB/Edge/Store 변경0, 실제기기·운영JWT/Storage·cleanup관측 NOT_TESTED, default OFF. 내신 병행·APP91보존.


## 2026-12-12 — 내신 홈·대학 배너 경계 보강

Owner 요청, 제품9b6f889f. 두 핵심 배너만 cardBorder1.4dp·shadowMd 적용. 렌더12/AnalyzePASS·WEB갱신, Backend/APP91/운영변경0. [개별 화면](internal-lab-phase0-20261212.md#banner-emphasis--2026-12-12).

## 2026-12-12 — Meal Muselry reuse validation

Muselry 공식 제품54e20f0 읽기 전용 확인. LikeController/State·원본6시험 이식, block invalidation·자기신고/개인정보 회귀 재사용, 양방향 서버차단·동시성·관리자 검토 우회방지 보완. SQL113/Flutter65·변경analyze·Edge typecheck PASS. [원본/적용/미완료](roadmap-monetization-and-in-app-learning.md#muselry-reuse--20261212). 운영변경0·APP91/내신보존.


## 2026-12-12 — 내신 홈 하단 메뉴 테두리 보강

Owner 요청, 제품8a1ede52. 목표대학/학교시험/학기관리 메뉴·분석/학습현황 버튼1.2dp경계. 렌더12/AnalyzePASS·WEB갱신, 운영변경0. [개별 화면](internal-lab-phase0-20261212.md#home-menu-outline--2026-12-12).

## 2026-12-12 — 내신 목표 저장·그래프·응용문제 검수

제품91d07f21/소스611b9651. 목표성적 서버revision 저장·복원, 현재/목표·개선효과·4주/도넛/모의그래프, 건국GLOCAL2028 교과 규칙, 기존Worker 기반 합성생성·분리PDF를 구현. Flutter3084/11SKIP·SQL37·입시Python113·HTTP13·Worker30·AnalyzePASS, WEB/QA APK BUILT. 실제WEB 저장/reload복원·86.50→88.00·원본불변·생성PDF렌더 확인. NULL lifecycle 차단 결함 수정. 운영/유료AI/실학생반입0, 급식별도브랜치 유지. [화면·시험·미완료](internal-lab-phase0-20261212.md#follow-up-runtime--2026-12-12).

## 2026-12-12 급식 출시 준비 — UI·알림·복구 패키지

bbb5d3d4 보존, [실제15화면·알림·운영절차](roadmap-monetization-and-in-app-learning.md#meal-release-preparation--20261212) 추가. SQL154+rollout7/Flutter120+flagOFF4/Analyze·양OS컴파일/Web PASS. 공통 알림센터·수신설정·서버중지·빈설치복구, 실제 v39와 다른 task worker를 발견해 storage.ts-only 오프라인 패키지/11해시 검증으로 운영ACK 보존; 조합후보Storage3 PASS. 운영쓰기/배포/Store0, APP91·LAB·Muselry 변경0. 공식 main 선택게시·checker로 마무리, 운영/실기기/Store는 잔여.

## 2026-12-12 급식 진입 위치 조정

Owner 요청: 제목 오른쪽에 급식 자랑 배치, 내일 날짜 명칭 반영. source7c7180ad·Flutter50/Analyze PASS. [실제 화면](assets/meal-community-20261212/01-meal-entry.png) 갱신, 운영·내신 보존.

## 2026-12-12 급식 최종 UI 및 출시 준비 종료

[최종 화면·운영패키지·잔여](roadmap-monetization-and-in-app-learning.md#final-ui-closeout--20261212). a348b7b5/7c7180ad 보존, UI·화면시험만 변경. Flutter123+OFF4/Analyze PASS·17렌더. SQL154/복구7 근거보존·서버변경0. 운영메타 preflight PASS_SCOPED, 실제Auth/Storage/HEIC/탈퇴/UGC운영 및 Store 잔여. Muselry client텍스트분류와 사진자동검사 차이 확인, 모든글·수정 수동승인 유지. OS푸시·확장기능 후속, APP91/내신/뮤즐리 운영 변경0.


## 2026-12-12 — 내신 LAB 공식 공개 자료·운영 준비

제품 `d1887f22`: 종합PDF/기관 조사→2028모집1070·3개년입결9435지표→공개입결 화면,5과목한글분리PDF와Worker수정,기본OFF실행SQL62checks. Flutter3091/11SKIP·AnalyzePASS. 실제Auth/Storage/유료AI/전체환산/운영배포미완. [실제 범위·출처·차단점](internal-lab-phase0-20261212.md#official-public-data--2026-12-12). 급식 별도진행·APP91/HOLD보존.

## 2026-12-12 — 급식 즉시 공개·P0/P2 수정

Owner 통합 지시로 사전승인 폐기, 완성사진 원자적 등록/수정 즉시공개·hidden 작성자수정 유지·관리자 사후 검색/학교필터/복구 구현. guest NULL fail-closed와 실제HTTP19, 배포guard8, SQL170/복구7, focusedFlutter53/최종UI12 PASS. [정책·리뷰 조치·패키지](roadmap-monetization-and-in-app-learning.md#immediate-publication-and-post-publication-management--20261212). 운영/스토어 변경0; main 후보 통합과 최종 승인 단계 분리.

- 후속 통합 검증: 최신 main fdf6046d에 APP91 소스+급식23de56ca를 선별 적용한 별도 후보, 전체Flutter2898/9SKIP·ON123 PASS. package manifest31 SHA591a080c…afa291, 생산DB metadata만 재확인·신규배포0. APP92 1.0.10(92)는 관리콘솔 최신build 확인 전 제안; signed build/main 반영/운영실계정 QA/Store 승인 단계 잔여.

- 최종 후보5957b94a push 및 [draft PR#12](https://github.com/LC3808/legendstudy-app/pull/12) 생성. 제품23de56ca·ZIP70,856bytes/SHA9e204d09…00f575. 실제병합/배포0, 최종승인 대기.

- 공식Wiki42e4ca4b 게시 후 후보 문서충돌3개를 canonical main으로 정리, 후보head96da348b push; 제품 파일은 검증5957b94a와 동일. main 제품 merge0.

## 2026-12-12 — 급식 소비자 UI/UX 보완

사진 중심 피드·간결한 탭/정렬·아바타·확대·작성/댓글·빈 화면·스크롤 복귀 보완. 제품cb0d634a/후보03246144 push, [실제 Flutter20화면·검증](roadmap-monetization-and-in-app-learning.md#consumer-photo-ui--20261212): 관련126/최종15/Analyze PASS. 합성 사진/학교 명시, backend·운영·APP91·내신 변경0.

- 2026-12-12 — 급식 누락 프로필 Bottom Sheet 완료: integration d94b0dc2/feature eb0c4dd5, Flutter29·SQL175·Analyze PASS, 실제 모달4장·패키지 SHA 갱신. 공통 금칙어 필터 부재 GAP 명시. 운영/main 제품 미적용. [근거](roadmap-monetization-and-in-app-learning.md#inline-account-profile--20261212).

- 2026-12-12 — 급식 학교 미설정 UX 완료: integration52cab1b9/featureca037153, 선택형 계정1회 안내·학교 탭·홈 즉시갱신. Flutter80/OFF41·SQL181·Analyze PASS, 실제화면11장·패키지 갱신. 운영/제품main 미적용. [근거](roadmap-monetization-and-in-app-learning.md#optional-school-welcome--20261212).


## 2026-12-12 내신 공식 데이터·환산·일정 확대

제품 `e782a722`: 모집10대학4204값·입결13551·신규가천2/단국1scope,비교그래프·공식일정6건·관심OFF연결. Flutter88/입시Python149/SQL62/달력20/AnalyzePASS. 승인AI첫1회401중단·품질미검증. 운영0. [근거·미완료](internal-lab-phase0-20261212.md#admissions-expansion--2026-12-12).


## 2026-12-12 내신 LAB 결과 중심 문구 정리

제품2d2b646d. 방어 문단→기존정보상세,공식입결·부분점수·예상성적라벨,핵심수치2열/큰글자1열. 변경분28/29·최종렌더6/AnalyzePASS,Backend변경0. [화면](internal-lab-ui-spec.md#2026-12-12-결과-중심-문구-정리).


## 2026-12-12 일반 입결 조회 UX

제품 `b887aed3`: 농어촌 독립 필터 제거, 전체 전형 기본값 및 접힌 계층형 선택. 기존 공식 데이터·Backend 보존. Flutter11/Analyze PASS, 실제 렌더9개. [범위·분류 미확인](internal-lab-ui-spec.md#2026-12-12-일반-수험생-중심-입결-조회).


## 2026-12-12 D-Day 탁상달력 수정

통합후보c542d464/기능fa86f2b0. 7열·날짜상단방점·선택일조회·학교고정·관심/지원/수능/모의고사 정책 반영. 기존LAB 입시후보 재사용, Flutter73/NEIS13/입시20/AnalyzePASS·실제렌더6. 운영변경0, neis/관심OFF/실기기·표시설정동기화 잔여. [상세](home-personalization-and-events.md#monthly-integrated-calendar--2026-12-12).


## 2026-12-12 달력 잔여 마무리

제품7f612dec. 학교고정 개인복제 제거·1회고정/해제·주요일정 날짜순4개/더보기. 변경6+개인UI7/AnalyzePASS,새렌더3. 기존DB/공식자료/검증보존·운영0. [상세](home-personalization-and-events.md#잔여-마무리--2026-12-12-owner-최종-지시).


## 2026-12-12 달력 계정 동기화

제품b99a5c6b. 기존Home revision/RPC 재사용, 학교·시험 선택 계정 저장·CAS·첫이관·재진입/복귀 갱신. 개인D-Day/입시계약보존. Flutter27/SQLdelta1/AnalyzePASS·운영0/적용대기. [적용순서·검증](home-personalization-and-events.md#계정-간-달력-표시-설정-동기화--2026-12-12).


## 2026-12-13 달력 동기화 운영 DB 적용

Owner 설치 후 [운영 검증](home-personalization-and-events.md#2026-12-13-운영-db-적용-확인) PASS. b99a5c6b 함수 본문·열·RLS·권한 확인. 실제 두 기기 NOT_TESTED, 앱 배포 대기.

## 2026-12-15 APP92 통합

[55d04e00](roadmap-monetization-and-in-app-learning.md#app92-20261215) 실패 6건 해소, 급식 진입과 공개 닉네임 보완. 전체 2939 PASS/9 SKIP/0 FAIL, ON111·SQL91·Analyze PASS. 급식 precheck 완료, 운영 적용·검수 승인 대기. 달력 DB 유지.

## 2026-12-15 NEIS 학사일정 배포

[NEIS v42](home-personalization-and-events.md#app92-20261215) 운영 배포 및 학사일정·학교·급식 조회 확인. 급식 자랑 DB 설치 승인, precheck PASS, Owner 실행 대기.

## 2026-12-15 급식 DB·알림 설치
[운영 설치 확인](roadmap-monetization-and-in-app-learning.md#app92-20261215). 두 기능 OFF. 800f75fd CLI 대상 지정 수정 후 guard PASS. 미디어·탈퇴 Worker 배포 승인 대기.

## 2026-12-15 급식 미디어·계정 삭제 Worker 운영 배포

[배포 근거](roadmap-monetization-and-in-app-learning.md#app92-20261215). meal-media v1·탈퇴 v40 ACTIVE, 배포본 해시·GET 거부 확인. 급식과 알림 OFF. 자동 정리 설정·실계정 검증 대기.

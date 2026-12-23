# 자동채점 결과·학습 요약 UI 정리 — 2026-11-11

Owner는 APP72 기능이 정상적으로 동작한다고 보고하고 결과·학습 UI 12항 수정을 지시했다.
[03-C 운영 적용](task03c-production-rollout-20261111.md)의 공개 데이터/서버 채점/저장 계약을 유지한다.
이번 작업은 학생 표시·이동 동선 수정과 예상 등급 대안 검토다. 운영 DB/RPC·WEB·스토어 변경 없음.

## 구현

- 시험 선택·답안 입력·결과·기록에서 `[시행일]`과 자료 나열 꼬리를 숨긴다.
  `2025학년도 수능 기출`까지 표시, 모의평가는 기존 자료 검색의 제목 정리 함수를 재사용.
  원본 제목/학년도/시험 ID/선택과목과 저장된 제목은 변경하지 않는다. 자유 연습 제목은 보존.
- 결과는 파란 점수 + 정답/오답/미응답 수를 한 테두리 배너에 담는다.
  계산 근거가 없는 등급의 안내는 화면에서 숨기며, 기존 근거 있는 등급/예상 등급은 유지한다.
  모델의 unavailable/null 상태는 그대로다. 존재하지 않는 등급을 생성하지 않는다.
- `답안 확인`은 FilledButton으로 별도 Native 화면을 연다. 결과에 전체 답안 중복 나열 제거.
  `틀린 문제`/`미응답 문제`는 48px 이상 테두리 번호 버튼(`28번`)이며 해당 답안 위치로 이동한다.
- 답안 카드: 정답 파랑/오답 빨강/미응답 중립, 18px 제목과 20px 답안, 내 답/정답/배점 분리.
  색 외에 정오 문구와 스크린리더 정보도 유지. 숫자 답안은 보기 번호로 오인하지 않는다.
- 출처·서버 채점 설명·공식 성적표 안내·다시 학습으로·홈으로 액션을 결과에서 제거.
  출처/version/snapshot은 내부 데이터에 그대로 보존한다. 뒤로 가기 사용.
- 오늘/누적/이번 주 공부시간은 파랑/갈색/초록과 3px 세로선으로 구분한다.
  좁은 화면·큰 글씨에서는 세로 배치. 계산·동기화·타이머를 변경하지 않는다.
- 답안 상세가 열린 상태에서도 계정 변경/결과 제거 시 내용을 즉시 가린다.

[결과 미리보기](assets/task03-result-ux/result.png) ·
[오답·단답형 미리보기](assets/task03-result-ux/numeric-answer.png) ·
[공부시간 미리보기](assets/task03-result-ux/study-metrics.png).
모두 합성 답안으로 만든 Flutter Widget 렌더이며 실기기 캡처가 아니다.

## 예상 등급 대안 — 구현 전 제안

기존 [TASK19 원점수 우선](task19-owner-ui-followup-20261105.md) 및
[03-B 원점수 검수](task03b-ready-candidate-20261111.md#원점수백분위등급컷)를 확인했다.
기존 승인은 다른 시험의 참고 원점수 표 표시까지이며 이를 해당 시험 등급으로 판정하지 않는다.
Owner 이번 요청은 학습자의 대략적 위치를 제공할 대안을 요구한다. 공식등급만 고집할 필요는 없지만
추정치의 재현 가능한 입력·구분은 필요하다. 새 등급 모델/운영 공개는 이번 UI 수정에 포함하지 않았다.

|자료|권장 결과|처리|
|---|---|---|
|해당 시험·선택과목의 검수 원점수 컷|`예상 2등급`|기존 조회 자료를 정확한 occurrence/elective에 연결. 범위 경계는 `예상 2~3등급` 등 가능한 범위 유지|
|영어·한국사 등 해당 연도 절대평가 기준 검수 완료|`2등급`|검수한 고정 원점수 구간 사용. 임의 수치 하드코딩 없이 기존 버전 계약 활용|
|원점수 컷 없음, 해당 시험 환산 대응표/분포·계수 확보|`예상 2~3등급` 및 선택적으로 `추정 표준점수 126~129`|동일 시험/선택과목 자료로 추정. 국어·수학은 공통/선택 점수까지 반영. 구간 밖 외삽 금지|
|표준점수 등급 경계만 확보|해당 시험 표준점수 컷 조회|학생 원점수와 표준점수를 직접 비교하지 않음. 대응 자료를 먼저 확보|
|해당 시험 자료 미확보, 이전 시험 자료만 존재|별도 `이전 시험 기준 참고`|기존 참고범위 정책 유지. 해당 시험 예상 등급으로 둔갑시키지 않음|

학생 기본 결과에는 원점수 + 짧은 `예상 n등급` 또는 범위만 우선 표시한다.
추정 표준점수는 반드시 거쳐야 하는 단계가 아니다. 원점수 컷이 있으면 직접 예상 등급을 제공한다.
표준점수 전용 자료에는 같은 시험의 환산 자료를 보강하는 것이 첫 대안이며,
그 자료도 없다면 이전 시험 기준 참고를 명시적으로 분리하는 것이 대안이다.

[평가원 2026 시행기본계획(교육청 배포본), 채점·성적 통지](https://www.pen.go.kr/upload/main/na/bbs_2282/ntt_1136083/doc_4b1dva58b=bav09=40vfa=92v27=0e28v8b05v538a_v992.pdf)는
국어/수학의 공통과목을 활용한 선택과목 점수 조정 후 표준점수 산출을 설명한다.
따라서 표준점수 경계만으로 총 원점수의 유일한 환산값을 얻을 수 없다는 것은 이 방식에 따른 판단이다.

현재 원점수 참고행은 기존 2,092행, 추가 813행(선택과목 연결 중복 포함)이다.
행 수는 자동등급 적용 가능한 과목 수가 아니다. 과목별 구간 완전성·선택과목·시기·누락/범위·
미만/해당 없음 의미를 점검하고, cutoff revision/estimated 방법을 고정한 뒤
경계±1·최대/최소·범위 교차·결측·재조회 테스트를 해야 한다.
국어/수학은 공통/선택 문항을 실제 정의로 분리하여 득점을 계산할 수 있지만
아직 환산 계수/검수 대응표가 없으므로 추정 표준점수 숫자를 생성하지 않았다.

예상값은 원점수/정오 원본을 덮어쓰지 않는다. `method/source/revision`, 점수·등급 범위와
관측/계산 시점을 분리해 재현 가능하게 설계한다. 현재 immutable 결과의 공식 grade 필드에
현재 참고표를 소급 기록하지 않는다. 기존 snapshot/결과 조회와 새 참고 estimate의 계약을
먼저 작성하고, SQL/RPC가 필요할 때 적용안·검증·원복을 별도로 보고한다.

## 일곱 보존 질문

1. 새 historical fact 생성 없음. 기존 응시/서버 제출 시점 유지.
2. 원본 제목·정답·답안·출처/version 그대로. UI만 재구성.
3. 원본 UPDATE 없음. 과거 결과 재채점/등급 소급 생성 없음.
4. 동일 사용자 결과. 별도 답안 화면도 기존 계정 epoch·결과 존재 검사.
5. Learning 연습결과의 표시. 공식 성적/입시 Outcome로 변경 없음.
6. 새 수집·전송·권한/보존 기간 변경 없음. 합성자료로 화면 검증.
7. grade 추정은 제안만. 저장된 원점수·표준점수·참고범위의 의미 유지.

## 검증·실행 경계

- 관련 회귀646 PASS: 공식 검수 자료 채점, 단답형/복수/전원정답, Guest/Auth 모델,
  저장·복구/타이머/학습/초대 및 기존 UI.
- 제목/숫자 답안/시간 구분 렌더3 PASS. 360/428px·1×/2× 큰 글씨,100문항,
  별도 페이지 이동·번호 점프·계정 변경 차단 확인. 총649검사 PASS.
- flutter analyze PASS. 기존 실제 JWT 통합 검사 스크립트의 UI 기대값은 새 동선에 맞췄으나
  운영 계정 제출/정리 스크립트는 이번에 실행하지 않았다.
- Owner APP72 기능 정상 보고와 첨부한 결과/숫자 답안은 이전 빌드의 실기기 확인 근거다.
  로그인 계정·프로세스 재시작·Android까지 검증됐다고 확대하지 않는다.
- APP73 내부 서명 빌드·설치는 후속 기록에 실제 결과를 추가한다. APP72/71/67 보존, 스토어 미제출.

## APP73 내부 설치 결과

- source commit: `b8b824d`, iOS1.0.2(73), com.legendstudy.app.
- release build PASS(57.6초), codesign deep/strict PASS.
- iPhone12 Pro Max에 기존 앱 삭제 없이 설치·실행 PASS. Owner 새 UI 확인 요청, 회신 대기.
- 동일 production define을 재사용했다. 원본 APP72 복사본의 Framework SHA256은
  `b4eeee7f19c38b9d8e87b67db951612bf1d6b869a0da42ca3b17a613410f417f`로 기존 기록과 일치한다.
- APP73 Framework SHA256: `1bd3ebce47d0d182656d49359dd5b3983600fdb90c45cdbc11e3eb5bcb94cc0a`.
- 산출물 `build/ios/iphoneos/Runner.app`, 설치/실행 영수증은 비공개 `.local/task03c/install73.json`, `launch73.json`.
- Android 빌드/실기기 검수·IPA/AAB·스토어 제출 미실행. 이번 변경의 실제 화면 최종 PASS는 Owner 회신 후 기록한다.


## APP74 후속 — 기본 선택·가독성·예상/추정 등급

Owner가 APP73 화면을 확인한 뒤 다음 후속을 지시했다. 앞의 “등급 제안만”은 당시 범위이며,
이번에는 참고 등급 계산·표시 구현을 승인했다. 운영 SQL/RPC·스토어 제출 승인은 아니다.

- 공부시간 순서: 오늘(파랑) → 이번 주(초록) → 누적(갈색).
- 모의고사 새 진입 기본은 공식 기출. 기존 실행/중단 세션과 자유 연습 설정은 보존.
- 선택 시험 및 결과 제목은 21px 굵은 글씨·가운데 정렬·주황 테두리 박스.
- 선택한 객관식 답안은 검정(#161616) 배경·흰 번호. 터치 크기/선택 취소/일시정지 유지.
- 점수 배너 안에 `예상 등급 · n등급` 또는 `추정 등급 · n~m등급` 표시.
  추정값에는 `유사 시험 원점수 기준`만 짧게 덧붙인다. 원래 서버 grade가 있으면 우선 유지.

### 참고 등급 계약

[기존 원점수 자료](../data/grade_cutoffs/task19/reviewed_rows.json)와
[운영 승인·적재 자료](../data/mock_expansion/task03b/load_data.json)의 검수 원점수만 사용한다.
원점수/표준점수/백분위 원본은 불변. 새 SQL/RPC/저장 필드를 만들지 않았다.

1. 정답키 ID/버전·시험 과목 ID·선택과목/홀짝형·만점·문항 수가 일치할 때만 연결한다.
2. 해당 시험 원점수 1~8등급 경계가 있으면 **예상 등급**. 범위가 있으면 양 끝의 가능한 등급을 표시한다.
3. 없는 경계는 동일 교육과정(2022학년도 이후), 정식 과목 코드, 선택과목, 시험 종류/월의
   검수 원점수를 사용해 최소 하한~최대 상한으로 추정한다. 이전 학년도를 우선한다.
   이전 자료가 없는 2022/2023 일부 과목은 현재 확보된 다른 학년도 같은 시험 자료를 사용한다.
   이는 현재 시점 기출 연습 참고이며 응시 당시 예측/공식 환산값이 아니다.
4. 하나라도 비교 자료를 썼으면 전체 결과를 **추정 등급**으로 표시한다. 해당 시험 자료처럼 격상하지 않는다.
5. 경계 순서 제약(상위 등급 컷 ≥ 하위 등급 컷)으로 범위를 좁힐 수 있지만 근거 밖으로 넓히지 않는다.
   교집합이 없거나 1~8등급 근거가 없으면 생성하지 않는다. 8등급 경계 미만은 9등급으로 분류한다.
6. 표준점수 역산·백분위 환산·임의 중간값/오차폭 생성 없음. 난이도 보정·예측 정확도 검증은 미실시.
   특히 넓은 비교 범위는 단일 등급으로 단정하지 않는다.
7. 기존 제출 결과/grade snapshot을 수정하지 않는 별도 현재 참고값이다. 정답키 버전으로 고정한
   APP 내 검수 참조표를 사용한다. 향후 참조표를 갱신하면 표시가 달라질 수 있으며 기존 결과는 그대로다.
   출처 URL·원본 해시·검수일·계산 방식·참조 revision과 비교 학년도를 기록한다.

전체 17시험/396READY과목/443정답키 연결: **364키 예상 / 79키 추정 / 미연결0**.
정답키 수와 과목 수는 다르며 홀짝형/선택과목 variant를 보존한다.
예:2026수능 국어78점은 언매 추정2~3등급, 화작 추정3~4등급(2024·2025수능 근거).
이는 해당 시험 확정 등급을 검증했다는 의미가 아니다.

[생성기](../tool/generate_scoring_grade_reference.py) ·
[재현 가능한 원본 연결·경계·방법](../data/mock_expansion/task03_grade_display/references.json) ·
[표시 계산](../lib/features/study/scoring/practice_grade.dart).
TASK19 기존 비교표는 그대로이며 “판정에 쓰지 않음”의 당시 정책은 이 별도 학습용 추정 표시 범위에서만 정정한다.

### 보존 검토 7항

1. 응시/제출/학습 시점 원본 불변. 현재 참고 계산 시점·방법을 별도로 정의한다.
2. 동일 키/과목/선택과목 매핑, 원본 URL/해시/검수일 및 방법 revision으로 재현한다.
3. 학생 결과/기존 grade/참고표 DB UPDATE 없음. 과거 답안을 다시 채점하지 않는다.
4. 동일 사용자·세션 접근 검사 유지. 다른 계정 기록 조회/복사 없음.
5. 연습용 참고 등급이며 실제 성적/입시 Outcome로 저장하지 않는다.
6. 새 개인정보 수집·외부 전송·권한/보존 기간 변경 없음.
7. derived grade는 원본 score와 별도 타입이며 원점수/표준점수/공식 grade 필드를 덮어쓰지 않는다.

### 검증

- 회귀 총708개 중 최초703 PASS/5개 이전 기본 탭 기대값 실패.
  기존 자유 연습 검사는 명시적으로 자유 연습을 선택하도록 정정 후 해당 파일+등급19개 모두 PASS.
- 443키 전체0~만점 경계·단조성·범위, 누락/잘못된 경계·과목 불일치 차단,
  기록 직렬화 전후 불변 및 등급 재조회 확인. 실제 Provider/사용자 제출 실행 없음.
- 추가 한글 렌더4 PASS, 360/428px·1×/2×에서 새 배너·등급·답안·공부시간 순서 검사.
- 정적 분석 PASS. 수치 검사는 계산/매핑 검증이며 추정 정확도의 경험적 검증과 구분한다.
- 새 내부 APP74 빌드·실기기 설치 결과는 아래 실제 영수증 확인 후 기록한다.


### APP74 내부 설치 결과

- 빌드 기준 `b92d2b9`, iOS1.0.2(74), com.legendstudy.app.
- release Xcode build60.9초/44.5MB, codesign deep/strict PASS.
- iPhone12 Pro Max에 삭제 없는 설치·실행 PASS. 설치/실행 영수증은 비공개
  `.local/task03c/install74.json`, `.local/task03c/launch74.json`에 보관.
- App.framework SHA256: `c71494a82d614075ce5b87e6024e4e930d5185847bb8b0dc1e59cad3cfa828bb`.
- APP73 보존 복사본 Framework SHA256은 기존 `1bd3ebce47d0d182656d49359dd5b3983600fdb90c45cdbc11e3eb5bcb94cc0a`와 동일.
- 선택 답안은 일시정지 상태에서도 검정/흰색 유지, 해당4검사 추가 재확인 PASS.
- 최종 analyze·Wiki 링크 검사 PASS. 검수 참조 재생성 두 파일 바이트 동일 PASS.
- [등급 배너 렌더](assets/task03-result-ux/estimated-grade.png)는 합성 만점 결과이며 실제 학생 점수가 아니다.
- Owner 실제 UI·기존 결과 재조회 확인 대기. Android 실기기/빌드·IPA/AAB·스토어 미실행.
- 운영 DB/RPC/WEB 변경0, 실제 채점 제출·결제·이용권 실행0.


## APP75 과목명 표시 후속

Owner가 APP74 실기기 화면 확인 완료를 보고했다. 결과 목록과 상세 제목에 과목명을 함께 표시하도록 후속 지시했다.
- 결과 목록: `2026학년도 수능 기출 · 국어 · 78 / 100점`.
- 결과 제목 박스·답안 확인 제목: `2026학년도 수능 기출 · 국어`.
- 제목 아래 별도 과목 줄은 제거하여 중복을 줄인다. 선택과목이 저장되어 있으면 그대로 표시한다.
- 기존 attempt.subject 사용. 과목이 없는 과거 기록은 추측하지 않고 제목만 유지.
- UI 표시만 변경, 앞의 7항 보존 검토 그대로 적용. 원본 제목/과목/답안/점수/등급·운영 DB/RPC 불변.
- 내부 APP75 검증·설치 영수증은 완료 후 아래 추가. APP74 보존, 스토어 미제출.


APP75 검증·설치 완료: 관련55검사/한글 렌더4검사·analyze·Wiki PASS.
소스 c9b4830, iOS1.0.2(75) Release62.4초/44.5MB·codesign deep/strict PASS.
iPhone12 Pro Max 삭제 없는 설치·실행 PASS, 영수증 `.local/task03c/install75.json`, `launch75.json`.
Framework SHA256 `69bd4e1fc4c917e9483c7476c839bc0a7dcbb9a7d5a9886e70751b8f2d3b9402`.
APP74 보존 해시 일치. 실제 학생 제출·운영 DB/RPC·WEB·스토어 변경0.
과목명 후속 실기기 Owner 확인 대기. Android 빌드/실기기 미실행.

## 2026-12-06 최근 3개년 자동채점과 수능 LAB 성적 통합

**PARTIAL / IMPLEMENTED + ISOLATED_TESTED / DEPLOYMENT_PENDING.** Owner는 시행연도 2024·2025·2026의 고1·고2·고3 전국연합·평가원 모의평가·수능을 대상으로 확대하도록 지시했다. 자료 일부를 전체 완료로 표시하지 않는다. 원점수와 해당 시험의 검증된 예상/절대평가 등급을 학생별 성적 기록에 연결한다. 다른 시험의 참고 컷을 이번 시험 등급으로 대입하던 이전 APP74 정책은 신규 표시에서 종료한다. 기존 제출 원본은 수정하지 않는다.

개발 브랜치 `codex/mock-three-year-lab-20261206`, 구현 `c9a1d5eef5afa526b366f5b3996cc1cca87e8b14`. 운영 DB/소급/배지 지급/ACK 전환/WEB 배포/스토어 제출 **0건**. 신규 릴리스 버전·빌드 미확정. 기존 APP88 및 APP89 원본 산출물을 보존했다.

### 지난 실제 출시 이후 작업과 이번 실행

|범위|검증된 상태|운영/출시와의 구분|
|---|---|---|
|APP88 1.0.6+88|iOS 11/18·Android 11/17 RELEASED, source `08345b69`|현재 실제 출시 기준, 기존 PDF·학습·MY 기능 유지|
|APP89 1.0.7+89|D-Day·무료2 안내 BUILT/UNRELEASED, source `76cc4050`|원본 IPA/AAB 보존, 신규 후보에 승인 기능 10경로만 선택 통합|
|개인 알림 B|12/1 Owner SQL 및 APP 정상 확인, 운영 소비 RPC4개 존재|조회 복구와 알림 생성은 별개|
|삭제 ACK A|토큰 계약·격리 테스트 준비|운영 전환 승인 대기, 이번 변경 없음|
|학습 성취 배지·통합알림센터|Native 페이지·홈/MY·개인/공지 독립 조회 구현, 테스트 완료|Catalog25/학생 목표24/essay_growth HOLD; 정책 최종 승인·설치·실행자·dry-run·지급·출시 잔여|
|대학 심볼/University Evolution|HOLD / DESIGN_REJECTED|이번 출시 후보의 탭·심볼·획득 표시에서 제외, 기존 후보 이력 보존|
|무료 첨삭권2|기존 패키지 precheck 읽기 PASS, 후보 안내2/실제 지급3|기존 잔액·원장 변경 없이 Owner SQL 적용 후 일치 필요|
|최근3개년 데이터·성적 DB·수능 LAB|이번 개발·격리 검증|아래 실제 분모 및 차단 항목 참조, 운영 적용 안 함|

기존 활성화 개발·정책·실행자 근거는 [학생 활성화](student-activation-ui-20261130.md#2026-12-06-학습-배지통합-알림센터-및-app89-선택-통합), [Catalog25/정책표](study-badge-system-v1-design.md#2026-12-02-정책-비교-및-운영-준비), [무료2 패키지](signup-credit-policy-two-20261125.md)를 재사용한다. 오늘 실행 순서는 출시 후보의 HOLD 범위 정리 → 데이터 확보·검수 → 성적 DB 후보 → Native 조회·동기화 상태 → 회귀·빌드다.

### 적용 분모와 데이터 검수

운영 읽기 기준 등록 **41시험·655과목 occurrence**. 시행연도/학년별 시험은 2024 고1/고2/고3 **4/4/7**, 2025 **4/4/7**, 2026 **3/3/5**다. 기존 자동채점 READY는 **186과목·206정답키(후속 재집계로254오기 정정)**. 기존 고3 전기간 전체 공개 17시험·396과목·443키와 이번 최근3개년 분모를 혼동하지 않는다.

기존 미준비469과목 중 고1·고2 수학 **22시험·22과목·660문항·같은 시험 예상 등급컷22세트**의 기술 검수를 완료했다. 두 정답 추출기·두 배점 추출기·실제 PDF 시각 검수·합계100점·객관식/단답형을 확인했다. **출제기관 최종 정정본 대조는 PENDING**, 따라서 신규 운영 공개0. SQL은 `FINAL_CORRECTION_REVIEW_PENDING` 가드로 실행을 막으며, 단순 수동 삭제 후 운영 실행하는 절차가 아니다. 원본 PDF896개/등급컷 이미지367개 확보가 모두 검수 완료라는 뜻은 아니다.

|등록 범위 상태|과목 수|
|---|---:|
|기존 운영 READY|186|
|기술 검수 후보, 최종 정정 대조 대기|22|
|문제지 미표시 배점의 해당 회차 공식 규칙 확인 필요|331|
|정답표 파서 미인식|48|
|복수 정답표 선택 검증|20|
|문제/정답 PDF 연결 누락·모호|18|
|공식 1.5/2.5점 등 소수 배점: 기존 정수 계약 미지원|18|
|기존 평가원 자료 연결 재검토|11|
|두 추출기 불일치|1|

등록 범위의 실제 준비율 **186/655(28.4%)**는 이번 작업 전후 동일하다. 22후보를 더한208/655를 운영 완료율로 사용하지 않는다. 331건은 텍스트 추출에서 규칙을 확인하지 못한 것이며 공식 문서에 없다는 단정이 아니다. 반점 배점18과목은 실제 자료가 존재하는 엔진 호환성 GAP으로 분리했다. 기존 앱을 보호하는 계약 버전·배점 타입·계산/결과 UI 확장 검증이 선행되어야 한다. [후보와 정확한 차단 사유](https://github.com/LC3808/legendstudy-app/blob/c9a1d5eef5afa526b366f5b3996cc1cca87e8b14/data/mock_expansion/three_year_20261206/README.md).

시험별·과목별 ID/정답/배점/컷/미완료 사유를 담은 [655과목 coverage.csv](https://github.com/LC3808/legendstudy-app/blob/c9a1d5eef5afa526b366f5b3996cc1cca87e8b14/data/mock_expansion/three_year_20261206/coverage.csv), [구조화된 coverage](https://github.com/LC3808/legendstudy-app/blob/c9a1d5eef5afa526b366f5b3996cc1cca87e8b14/data/mock_expansion/three_year_20261206/coverage.json)를 유지한다. 공식 EBS 목록과 교육청 정답 PDF·교육부 최종 정답 발표를 대조해 전체 **45시험**을 확인했다. 2026년 10월 고1/고2/고3 및 11월 수능4회는 Registry 미등록이다. 해당4회의 과목 분모는 아직 미확정이므로 655를 전체45시험의 과목 수로 확대하지 않는다. [공식 발표 근거](https://github.com/LC3808/legendstudy-app/blob/c9a1d5eef5afa526b366f5b3996cc1cca87e8b14/data/mock_expansion/three_year_20261206/official_exam_inventory.json).

기존 자료 재사용: 고3 기존 `task03b/load_data.json`, 같은 시험 등급컷 원본, 기존 자료와 Registry UUID. 신규 공식 정답의 사후 정정 여부 검수는 자동 파싱 성공과 별개다. PDF 제목의 연도/월/학년 확인을 정확한 시행일 확인으로 확대하지 않는다. 운영 41시험의 `exam_date`가 NULL인 상태를 확인했으며, 날짜가 확인되지 않으면 UI는 `시행일 미확인`을 표시한다. 기사 게시일·예정일을 실제 시험일로 넣지 않는다.

### 저장 및 조회 구현

- 기존 `submit_mock_attempt`·`fetch_own_mock_attempt`는 정의·권한 그대로 사용한다. 새 원점수 계산 엔진이나 개인 성적 원본을 중복 생성하지 않는다.
- 추가 테이블2: `mock_grade_reference_bindings`(기존 근거8행의 고정 버전 연결), `mock_exam_result_snapshots`(기존 attempt에서 파생된 읽기 모델). 원본 답안/배점/제출 시점/정오/정정 정답 이력은 불변이다.
- 목록 RPC `list_own_mock_results`와 필터 RPC `own_mock_result_filters`: 자신의 계정만, 기존 탈퇴 상태 검사, SECURITY DEFINER/빈 search_path, 직접 쓰기 권한 없음. 서버 전체 결과에 연도·학년·과목 필터를 적용한 뒤 `(submitted_at, attempt_id)` keyset 페이지를 조회한다.
- 같은 제출 UUID의 재시도는 동일 결과1건, 실제 재응시는 별도 회차. 동시 제출은 직렬화하고 이전 원본의 회차도 예약한다. 실패한 파생 저장은 트랜잭션을 실패 처리하여 기존 앱의 동일 UUID 재시도로 복구한다. 거짓 저장 완료를 표시하지 않는다.
- 절대 규칙으로 계산한 등급도 발급 성적표의 `actual_grade`와 다르다. 이번 자동 기록의 actual_grade는 NULL, 상대평가 예상/범위와 확정된 절대 규칙을 구분한다. 직접 입력 성적을 자동 기록으로 덮어쓰지 않는다.
- 기존 443키 중 **357키**에 같은 시험·같은 선택과목·단일 출처8경계 연결. 상대예상336/공식 절대21. 다른 시험 참고79와 절대 근거 상태 미확정7을 제외한다. 초기 개발 중 선택과목 분리 누락으로 산정한342는 정정됐으며 최종357이다. 같은 자료를 DB와 게스트용 Flutter 참조에 사용한다.
- Native 수능 LAB: 시험 단위 묶음, 시행일/학년/과목/원점수/등급, 서버 필터, 20개 기록 단위 페이지, 기존 결과/답안 상세 진입. 상세 조회는 기존 immutable RPC 재사용. 계정 전환·늦은 응답·재실행에서 이전 계정 데이터를 숨긴다.
- 결과 화면: 적용 등급컷, 서버 반영 확인/실패/연결 대기 구분, 수능 LAB 바로가기. 상태 재조회는 답안 재제출과 분리한다. 실패 시 동일 계정의 기존 로컬 기록을 보존한다. 불필요한 polling 없음.
- WEB 채점 화면은 이번에 새로 만들지 않았다. 동일 기존 Backend RPC 및 신규 파생 계약을 격리 검증했으며, WEB 로그인 실사용 제출을 PASS로 표시하지 않는다.

### 운영 패키지 및 소급

[성적 DB 패키지](https://github.com/LC3808/legendstudy-app/tree/c9a1d5eef5afa526b366f5b3996cc1cca87e8b14/supabase/candidates/mock_results_20261206), Migration `20261206072046_mock_result_snapshots.sql`은 **미적용**이다.

Owner 별도 승인 후 실행 순서: `00_preflight`(직전 계약·원본 digest) → `01_install`(capture OFF) → `02_bind_reviewed_cutoffs`(357세트 성공 시 capture ON) → `03_validate` → `06_backfill_dry_run`. 그 뒤 소급 별도 승인 시 `07_backfill_after_approval`. 01~02 사이 원본 제출은 보존되고 소급 dry-run으로 확인한다. 새 자료 seed는 독립된 패키지이며 최종 정정·날짜 검수 상태를 확인해야 한다.

운영 읽기 dry-run **30기록·6계정**, 기존 실제등급0. 정확한 기존 컷 연결19건, 원점수만11건. 기존11건이라는 이전 보고를 현재 분모로 사용하지 않는다. 사용자 UUID/답안 원문을 문서에 출력하지 않았다. 자동 소급 실행0. 과거 메타데이터로 검증되지 않은 제목/컷은 현재 Registry에서 소급했다는 `metadata_origin`을 명시한다.

비파괴 원복: `04_rollback`은 신규 capture 중단·새 RPC 권한 회수, 원본·파생 기록 보존. 재개는 `05_resume`의 보존 설치 검증 후 실행. 기존 DB 함수·공지·배지·권한·Credit 정책을 바꾸지 않는다. 설치/원복/재적용 파일의 존재가 운영 적용 증거는 아니다.

### 일곱 보존 질문

1. 원래 제출시각, 파생 capture 시각, 현재 Registry를 사용한 소급 시점을 분리한다.
2. 원본 답안·정답키·컷 버전은 보존하고 계산 근거를 snapshot에 고정한다.
3. 기존 성적 UPDATE/등급 덮어쓰기 없음. 명시적 원본 삭제에만 해당 파생 행 삭제를 따른다.
4. 기존 auth 사용자 ID를 사용하며 별도 학생 ID를 만들지 않는다.
5. 이번 결과는 학습 이력이다. 입시 결과·합격 예측·의사결정 데이터로 오인하지 않는다.
6. 자신의 계정·기존 lifecycle·삭제 정책을 유지한다. 신규 분석/공유 수집 없음.
7. 예상/절대 계산값은 파생 데이터이며 원점수·발급 실제 등급과 구분한다.

### 검증 및 실제 화면

- 최종 전체 Flutter **2,745 PASS / 9 SKIP / 0 FAIL**. 관련25검사 및 최종 DB 응답 Flutter 계약20검사 PASS. 중간 회귀에서 발견한 계정/온보딩 fixture 불일치와 Material 경고를 수정한 뒤 전체 재실행했다. 과거 APP75 FAIL5를 이번 결과로 대체하지 않는다.
- 전체 Analyze **PASS**. Android debug APK **PASS**, iOS simulator debug **PASS**. `flutter_tts` SPM 및 Kotlin 향후 지원 경고는 남지만 이번 빌드 실패는 없다. 서명 release 빌드/스토어 업로드와 구분한다.
- 성적 DB **51 PASS**: 기존443키·11,170문항·3,486컷 재사용,357binding·동시성·멱등·원복·재개, 신규22seed 결합, 대표2시험 실제 SQL 응답의 Flutter 파싱. 신규 자료 SQL **539 PASS**: 실제키 전체 정상/오답/미응답/부분답안/등급 경계, 권한·기존 함수 보존, 운영 차단 가드·비파괴 원복. 모두 일회용 로컬 PostgreSQL, 운영 적용 아님.
- 학습 배지 DB **51 PASS + queue6 PASS**, 관련 Flutter7파일 **93 PASS**. 배지 정책/운영 활성화와 별개.
- 실제 Flutter 390px/320px 큰 글씨 수능 LAB 렌더 **2 PASS**, 배지·홈 렌더 **3 PASS**. 큰 글씨 줄바꿈·스크롤 시각 확인.
- iPhone12ProMax 연결만 확인, 설치/실행/로그인 **NOT_TESTED**. Android 실기기/Emulator 연결0, 실기기 **NOT_TESTED**. APP88→신규 후보 업데이트, 운영 학생 성적 저장, WEB 로그인 제출/결과 **NOT_TESTED**.
- [실제 실행 기록 및 빌드/소스 해시](https://github.com/LC3808/legendstudy-app/blob/c9a1d5eef5afa526b366f5b3996cc1cca87e8b14/data/mock_expansion/three_year_20261206/client_verification.json). CI 구성/실행 결과를 주장하지 않는다.

[Native 수능 LAB 390px](assets/task03-result-ux/mock-lab-20261206.png) · [320px/2배 글씨](assets/task03-result-ux/mock-lab-large-text-20261206.png). 실제 Flutter 위젯/한글 폰트 렌더이며 **합성 fixture, 운영 학생·실기기 캡처 아님**. 계정·성적·배지 숫자를 운영 실적으로 사용하지 않는다.

### 남은 출시 차단과 다음 작업

1. 3개년 전체 실제 시행 Registry 보완과 남은 과목의 공식 정답·정정·배점·컷 검수. 동일시험의 근거가 없는 값을 생성하지 않는다. 반점 배점 과목은 버전별 호환 설계·검증 필요.
2. 준비된 DB/데이터 SQL의 Owner 승인·적용 후 실제 계정 저장/재시도/재로그인/조회 검증. 기존 APP88/89 API 보호를 실제 운영에서도 확인한다.
3. 배지 미확정 정책·5명/전체 dry-run·실행자·운영 지급/알림 활성화, 무료2 DB3↔표시2 불일치 해결. 기존 Owner 비교표를 재사용한다.
4. 새 릴리스 번호 확정 후 서명 빌드·iOS/Android 실기기·APP88 업데이트 QA·스토어 승인. 이번 디버그/시뮬레이터 빌드는 배포용 IPA/AAB가 아니다.


## 2026-12-06 등급 정책 보완 및 소수 배점

**정책/엔진/Native 구현·격리 검증 DONE, 전체 확대 PARTIAL / 운영 미적용.** 개발 브랜치 `codex/mock-grade-policy-20261206`, 구현 `b2a40c0f056b5d85a59b9f1760879a55583c0992`. 이번 Owner 수정 지시가 앞선 같은 날의 등급 미확보 처리 방식을 대체한다. **A 공식 절대 → B 공식 원점수 → C 동일시험 외부 예상 → D 검증된 자체 추정 → E 근거 부족** 순서다. 과거 참고 컷을 무조건 대입하는 방식으로 돌아가지 않는다. 운영 DB/기존30건 소급/배지 지급/ACK/배포/스토어 제출/Provider 호출0. 학습 Catalog25·essay_growth HOLD·통합알림·APP89 승인기능을 보존하며 대학 심볼은 HOLD다.

### 공식 정책과 과목별 분모

원본 전국연합36시험 통계(XLS/XLSX)와 KICE7시험 결과 원문(PDF/HWPX)을 대조했다. [정책111개·출처·행/페이지·해시](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/data/mock_expansion/grade_policy_20261206/policies.json): 절대93정책(변형별 행 포함), 상대 표준점수18정책. 표준점수 경계는 B 원점수 컷으로 사용하지 않는다. 2024 고1 탐구 및2025년3월 고1 탐구는 절대9등급, 2025년6월 이후 고1 통합탐구와2026 고1/2 탐구는 상대9등급이다. 학교 내신5등급제를 혼용하지 않았다. 과목명만으로 정책을 고르지 않고 정확한 시험/과목/선택/키버전/만점과 공식 근거를 고정한다. 실제 시행일·교육과정판이 확인되지 않은 값은 NULL/미확인으로 남기며, 검증된 날짜는 source assessment context에 보존한다.

**종전254키 표기는 집계 오류로 정정한다.** 같은 기존 Registry snapshot과 최신 읽기 전용 current키 대조는2024년79+2025년79+2026년48=**206키**다. 운영 키가 줄어든 것이 아니다. 전체443키/기존 C357참조와 최근3개년 분모를 혼동하지 않는다.

|등급 근거 분모|A 공식 절대|B 공식 원점수|C 외부 예상|D 자체 추정|E 산출 근거 부족|합계|
|---|---:|---:|---:|---:|---:|---:|
|등록 과목의 자료 근거만 분류|90|0|155|3|407|655|
|기존 READY 과목에 적용 가능한 후보 등급|15|0|155|3|13|186|
|기존 current 정답키에 적용 가능한 후보 등급|19|0|166|3|18|206|

서로 배타적인 우선순위 집계다. 등록과목 A90 중75는 채점키가 없는 과목의 공식 규칙 근거이며 자동채점 가능90이라는 뜻이 아니다. [시험·과목·키별 상세](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/supabase/candidates/grade_policy_20261206/coverage_by_tier.json). 새 정책의 운영 활성화는0이며 **실제 운영 자동채점 READY는186과목**이다.

|최근3개년 확대 상태|시험/과목 수|
|---|---:|
|공식 실제 시행 대상 / Registry 등록|45시험 / 41시험|
|등록 과목 / 미등록4시험 과목 분모|655 / 아직 미확정|
|기존 운영 READY|186과목|
|기존 수학 기술 후보·최종 정정 검수 대기|22과목·660문항|
|추가 소수 배점 추출·엔진 검증 후보|13과목·325문항|
|동일시험 공식 배점 조건의 유일해·추출 후보|3과목·110문항|
|나머지 미해결|431과목|

186+22+13+3+431=655. 신규38을 운영 READY로 합산하지 않는다. 소수18중13은 두 추출기 정답/배점 일치·정확한 합계50점, 나머지5는 답안표 미검출3/중복 문항번호2다. 2025년6월 고1 국어·영어·한국사3과목은 공식 해당 회차 안내의 배점 집합{2,3}, 문항수·총점·명시된 배점을 함께 사용하면 미표시 점수가 모두2인 유일해임을 증명했다. 다른 시험에 기본2점을 추정하는 규칙은 만들지 않았다. 이3개는 EXTRACTED_ONLY로 SQL seed 미연결이다. 신규16은 문항 페이지 시각/최종 정정 검수, 기존22는 최종 정정 검수가 남았다. [655개 상태·개별 사유](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/data/mock_expansion/grade_policy_20261206/coverage_summary.json), [미등록4시험 등록 준비](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/data/mock_expansion/grade_policy_20261206/unregistered_exams.json). 2024년9월 KICE 추가 원문 정책 연결과2025년9월 고1 한국사 Registry 누락도 분리했다.

### 자체 추정 모델과 한계

[결정론적 모델·원본 해시·모든 backtest](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/data/mock_expansion/grade_estimation_20261206/README.md). A/B/C가 있는 시험에는 D를 적용하지 않는다. 같은 학년/교육과정/평가종류/월/과목/선택과목/만점의 이전 연도 컷을 사용한다. 대상 시험·같은 연도·미래 컷을 입력하지 않는다. 모델 선택의 내부 검증은 동일 계열 다른 월까지 사전 정의한 범위로 허용하지만 최종 추정 입력은 같은 월만 사용한다. 정규분포·실학생 분포를 임의 생성하지 않는다.

내부2024년6·9월/외부2025년6월 분리 검증, 실제 대상2026년6월. 이 대상에 쓰는 컷은2023/24/25년6월이다. 엄격v1은 현재 미확보 대상0건 통과; 별도 고정한 월별 보정v2에서 수학3선택만 통과했다. 나머지17키는 검증 이력 부족15/오차 기준 미달2다.

|D 대상|외부 컷 MAE / 최대오차|동일가중 원점수격자 등급구간 일치율|1등급 이내|
|---|---|---|---|
|2026년6월 고3 수학 기하|2.97 / 5.5점|61.7%|100%|
|동 미적분|2.69 / 4.0점|64.7%|100%|
|동 확률과 통계|3.38 / 5.5점|63.2%|100%|

이는 **외부 원점수 참고 컷을 가린 재현 실험**이며 공식 성적표·실학생 정확도가 아니다. 실제 학생 등급 일치율 NOT_TESTED, 과거 당시 게시 revision의 as-of 보장 NOT_TESTED. 외부 검증 시험1회/선택과목으로 표본이 작다. 신뢰도 LIMITED_FAMILY_CALIBRATION, 근거 범위가 있으면 등급 범위를 유지하고 확정값으로 축약하지 않는다. 생성된 D3개만 연결했다.

### DB·Native 연결 및 운영 적용 후보

[Owner 적용 순서·정확한 SQL·비파괴 중단/재개](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/supabase/candidates/grade_policy_20261206/README.md), [검증 receipt](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/data/mock_expansion/grade_policy_20261206/client_verification.json).

- 기존 성적 snapshot 계약을 확장한다. 추가 private 객체는 `mock_grade_policies`, `mock_grade_derivations`, `mock_grade_policy_events`, `mock_grade_feature_control`이다. 정책버전/산출시각/모델/신뢰도/출처/활성변경 이력을 보존한다. 기존 원점수·답안·제출 원본·회차·실제등급은 덮어쓰지 않는다. 동일 정책 재계산은 멱등, 동시 실행은 직렬화한다. 원본/파생 구분과 기존 일곱 보존 질문을 그대로 적용한다.
- 기존 `list_own_mock_results`의 인자/계정격리를 유지하면서 최신 파생 등급을 투영한다. 페이지 진입마다 재계산하지 않는다. `fetch_own_mock_attempt`는 원래 제출 결과 그대로다. 수기 실제등급 입력 UI/RPC를 새로 만들지 않았다.
- 소수 배점은 PostgreSQL `numeric`, Flutter 정수1000단위 합산으로 처리한다. 반올림·배점 정수화 없이 최대3자리 정밀도, 초과 입력은 거절한다. 기존 정수 JSON/함수 결과를 보존했다. `mixed-v3-decimal`은 기존 v2 답안 검증을 재사용하며 기존 availability에서는 숨기고 `_v3` view에만 노출한다. 새 APP 옵트인 `MOCK_DECIMAL_SCORING=true`는 DB 설치/활성화 이후 사용해야 하며 기본값은false다.
- 운영 순서: 기존 base snapshot 패키지 별도 승인/검증 → `00_preflight` → `01_grade_policy`(OFF) → `02_decimal_scoring`(OFF) → `03_policy_seed`(A18/D3, 원문/키 신규공개 아님) → `04_validate` → 별도 활성화 승인 후 `06_enable_after_approval` → `07_dry_run`. 기존 base SQL을 재실행하지 않는다. 과거 기록 재산출은 다시 별도 승인받은 범위로 제한한다.
- `05_disable`은 신규 정책투영/계산·소수 제출을 중단하고 원본·이력·기존 소수 결과를 보존한다. 소수 기록을 정수형으로 되돌리지 않는다. 설치 트랜잭션 실패는 해당 단위 원복; 재개는 보존 객체 검증 후06 사용한다.
- 표시: 공식 `2등급`, 외부 `예상 2등급`, 자체 `추정 2등급`, 발급 입력 `실제 2등급`, 근거 부족 `등급 산출 준비 중`. 정확한 source와 경계를 상세에서 볼 수 있다. 선택 없는 과목의 공통표기를 숨겼다. MY/게스트 요약·수능 LAB도 동일 resolver를 쓴다.

### 기존30건 재검증·최종 QA

읽기 전용 집계/오프라인 dry-run **A1/B0/C19/D0/E10**, 기존 실제등급 필드30건 NULL 유지, 운영 UPDATE0. 이전11건 중2026년6월 영어1건이 공식 결과발표 원문으로 해결됐다. E10에는2022년 시험 등 현재 모델의 이전 연도 증거가 부족한 기록이 포함되며, [시험/선택·부족 근거·해결 조건](https://github.com/LC3808/legendstudy-app/blob/b2a40c0f056b5d85a59b9f1760879a55583c0992/supabase/candidates/grade_policy_20261206/production_grade_dry_run.json)에 기록했다. 학생ID·이메일은 수집/기록하지 않았다.

- 최종 전체 Flutter **2761 PASS / 9 SKIP / 0 FAIL**, Analyze PASS. 중간2건 실패는 등급 없음 fixture의 예전 문구 기대값이었으며 수정 후 전체 재실행했다.
- 격리 정책/소수 DB **161 PASS**(기존51 포함), 실제 SQL 경계와 Flutter **618경우 일치**, 수학 후보 SQL539 PASS. 기존 task03b 및 원점수 reference SQL 회귀 PASS. DB 함수 설치 파일의 존재를 운영 적용으로 판단하지 않는다.
- 공식정책/자료 **2755 assertions PASS**, 자체 모델25 tests PASS. 소수13과목 실제 배점 all/wrong/partial 검증 포함; 유일해3은 추출 검증과 SQL 연결 상태를 구분했다.
- Android debug APK / iOS simulator debug **PASS**, 소수 옵트인 포함. 기존 Kotlin/Flutter TTS SPM 향후 지원 경고는 남았다. APP89 원본 IPA/AAB/Archive 변경0, 신규 서명 release/스토어 제출0.
- 실제 Flutter390px/320px·2배 글씨 렌더2 PASS. 합성 응답의 등급은 실제 공유 정책에서 계산했다. 확인된2026년9월 한국사38/50→2, 영어87/100→2,2026년6월 수학 기하72/100→추정3. [일반 크기](assets/task03-result-ux/mock-grade-policy-20261206.png), [큰 글씨·스크롤](assets/task03-result-ux/mock-grade-policy-large-text-20261206.png). **실기기/운영 학생 캡처 아님**.
- iOS/Android 실기기, 실제 계정 신규성적 저장·새 DB 적용·APP88 업데이트, WEB 실제 제출 **NOT_TESTED**. 기존 배지 및 통합알림 출시 준비는 보존했으며 운영 지급·무료2정책 DB3불일치 해결·실기기·릴리스 번호/스토어 승인이 남는다.

다음 실행은431과목 자료·정답/배점 검수,38후보 최종정정/해당 시각 검수, 미등록4시험·누락과목 Registry 검증, 부족10기록/등급 E범위 근거 확보다. 준비된 정책/소수 SQL의 운영 적용·활성화·소급은 Owner 별도 승인 전 실행하지 않는다. **전체45시험 확대 완료로 종료하지 않는다.**


## 2026-12-06 APP90 자료 확대 및 통합 검증

**전체 PARTIAL / 구현·격리 검증 완료 범위와 운영 미적용을 구분한다.** 구현 `c8987580ef1a7e6af47b416aecfec985a8d2b405`, 개발 브랜치 `codex/app90-data-release-20261206`. 신규 자료 **86과목·2,210문항**과 등급 **A18/C68/E0** 연결 후보를 확정했다. 운영 변경·소급 반영·배지 지급·ACK 전환·배포·스토어 제출·Provider 호출은0. 아래가 앞선 같은 날38후보/655분모/30기록E10 보고를 갱신한다. 기존 자료·ID·사용자 원점수/실제등급·획득 이력·권한·Credit은 보존한다.

### APP88 이후 작업과 오늘의 실제 결과

| 범위 | 현재 구현·검증 | 운영 및 출시 상태 |
|---|---|---|
| APP89 승인 기능 | 자동 D-Day, 무료2 안내, 기존 학습·자료·논술·결제 기능 보존. 승인 경로10개 원본과 일치 | 기존1.0.7+89 BUILT / UNRELEASED, 원본 IPA/AAB hash 보존 |
| 학습 배지 | Catalog25/획득 가능24, Native 다크 페이지·홈/MY·상세·축하·확인 ACK·G 엔진, 이번 H 실행자 추가 | 최종 일부 정책·아트 및 설치/활성화/소급 승인 대기. 대학 심볼/essay_growth HOLD |
| 통합 알림 | 공지/개인 독립 조회·전체/서비스/개인·캐시·페이지·부분 실패·읽음 | 기존 개인 B4RPC 운영 유지. 새 앱 UI 미출시, 배지 알림 생성 미활성 |
| 자동채점·등급 | 기존 소수/정수 엔진, A>B>C>D>E 정책, 신규86키·자료 연결, 총124키127정책 Native 입력 | 후보 SQL 및 Flutter 구현. 신규 키·정책 운영 반영0 |
| 학생 성적·수능 LAB | 기존 snapshot/이력/필터·페이지·답안 상세 재사용. LAB의 남은 준비중 route 수정 | iPhone 필터 조회 실패 재현. 운영 A 저장 테이블/RPC 미설치 |
| 운영 안정화 | 무료2와 삭제 ACK 토큰 전환 SQL·원복 재사용 | 현재 signup3, token ACK 미설치/pending10. 운영 전환 승인 대기 |

검증·빌드·기기·제한의 [최종 영수증](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_release_20261206/final_integration_verification.json), [A–J SQL·정책 승인표](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_release_20261206/release_readiness.json). 이전 receipt의 source_head는 조사 시작점이며 최종 구현은 위 SHA다.

### 전체 대상과 적용률

EBS 원문 응답345개를 저장·해시 확인하고 기존 Registry와 대조했다. **45시험·932 실제 선택단위**(2024년327/2025년327/2026년278)다. 국어/수학 선택을 각각 세고 홀·짝 정답키/별칭/공통 부모행을 추가 과목으로 세지 않는다. EBS opaque ID를 시행일로 해석하지 않는다. [시험·과목별 정확 ID/근거](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_scope_20261206/scope_report.json).

| 지표 | 현재 운영/등록 기준 | 검증 후보를 승인 적용했을 때 |
|---|---:|---:|
| 시험 등록 | 41/45 =91.11% | 별도 비공개 Registry4 적용 시45/45; 채점 가능 의미 아님 |
| Registry 과목행 | 655행, 실제 선택641단위 대응 | 미등록4의96단위 별도 |
| 자동채점 READY | 186 Registry행/206키 =192/932 선택단위(20.60%) | +86 =278/932(29.83%) |
| 등급 근거 데이터 | 후보 포함 A91/B0/C269/D0/E572 =360/932(38.63%) | 운영 등급 활성화율이 아님 |
| 자동채점+후보 등급 동시 | 기존READY192 중189/932(20.28%) | +86 =275/932(29.51%) |
| 신규 실제 운영 적용 | 0/86 | DEPLOYMENT_PENDING |

현재 배포 앱 전체의 등급 표시율은 새 정책 후보 비율로 대체하지 않는다. 등록655행 기준 후보 근거는 A91/C263/E301, 기존206키 기준 A20/C183/E3이다. E3은2025년9월 고3 수학 선택3의 공식이 아닌 외부 원점수표8등급 경계가 비어 있는 문제다. 0이나 다른 시험 컷으로 채우지 않는다. [상호 배타적 상세](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/grade_policy_20261206/coverage_by_tier.json).

기존655행은 **운영186 + 검수완료후보86 + 추출후보 검수대기45 + 미추출338**로 분리한다. 최초38 중 최종 검수 통과15(수학10/소수5/유일해0), 미통과23. 그 외 신규 검수71을 더해86이며 중복 합산하지 않는다. 최종86에는 소수8개가 포함된다. A 우선75는 검수18/추출8/미추출49다. [각 문항·원문·정확한 잔여 사유](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_answers_20261206/README.md), [최신 상태표](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_answers_20261206/incremental_coverage.json).

### 자료 출처와 해결한 누락

- 기존41 LegendStudy 시험 게시글의 본문/하단/첨부·이미지523개 확인. 과거367이미지 범위에서 빠졌던 고3자료도 포함했다. **이미지523개 전체의 등급 경계 검수를 끝냈다는 뜻은 아니다.** 미등록4시험의 정확 LegendStudy 게시글 연결은 미완료이며 임의 URL을 만들지 않았다. 공식CBE/Korea.kr·EBS 원문으로 시험 존재/과목/자료를 먼저 대조했다.
- 기존C155는155/155 원본 게시글 이미지·SHA 일치. 수집 경로 LegendStudy/기존참조이고 원저작 입시기관 귀속은 확인되지 않은 경우 NOT_ATTRIBUTED. 임의로 EBS라 쓰지 않는다.
- 기존E407 원인 분류: 이미지 추출·검수 대기234, 검증자료 있으나 운영 미연결106, 시험/선택과목 매핑 검수39, 원점수공란·경계누락5, 정확 추가자료 확인23. 여기의 B/D 등은 **원인 분류 문자**이며 등급 근거 A–E와 별개다. 자료 미존재 확정0.
- 고1/2 국어22컷 직접 이미지 검수, 기존수학22 재사용, 사회/통합탐구·과학 추가검수. 원점수/표준점수 열과 작년컷을 구분하고 0.5점 경계 보존. 같은 시험 종로 HTML13과목/기존18키와2026년5월 과학8을 보완했다. 기관 간 경계를 혼합하지 않는다.
- 첫 고정46 + 추가40(2024년6월 고1·2 7,2026년5월 고3 19·7월 고3 14). 합본전체색인·PDF 열/문항번호·HWP 독립binary/HTML 추출을 개선했다. 배점은 해당 회차 공식요강의 정확 과목 행/문항수/허용값/만점과 인쇄 배점으로 유일해인 경우만 인정했다. 원래 HWP 페이지 배치의 네이티브 시각 검수는 NOT_TESTED; 독립 값 비교·파생 렌더와 구분한다.
- 45개 추출후보의 현행 공식정답/정정 대조 미완료와338개 파싱·배점근거·원문연결 미완료를 보존했다. 자료 자체가 없다는 판정으로 치환하지 않았다. 원문 URL/SHA/정정확인 범위는 [출처 검수](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_cutoffs_20261206/README.md), [정답 검수](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_answers_20261206/README.md)에 고정했다.

미등록4는2026년10월 고1 6/고2 14/고3 37,2026년11월 수능39의 총96선택단위다. 기존대학/학생자료를 건드리지 않는 **비공개110행** 후보(원문2/자료4/시험4/과목96/resource4)와 충돌·master고정·원복19검사를 준비했다. 기존master23 재사용, 미연결36은 임의 master 생성하지 않는다. 수능 링크는 정답 확정 공지로만 표시하며 실제 문제지로 위장하지 않는다. [Registry 전용 패키지](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/app90_registry_20261206/README.md). **등록 후보 생성과 채점 준비는 별개다.**

### 자체 추정·기존30건·성적 계약

기존 D3 모델/버전/검증 이력은 보존했다. 같은 시험 C근거가 확보돼 우선순위상 C로 계산되며 신규 D대상 확대0이다. 모델25검사 PASS를 신규 추정 정확도 개선으로 보고하지 않는다. 실학생 성적표 정확도 NOT_TESTED. E에 근거 없이 모델을 생성하지 않았다.

기존30기록 비식별 snapshot의 오프라인 dry-run은 **A1/C29/E0**로 기존E10을 해결했다. 2022년6월 미적분5건도 같은 시험 외부원점수 근거를 확보했으나 최근3개년 분모에 넣지 않는다. 원점수/실제등급/응시기록 변경0, 실제 소급 적용0. [30건 검증](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/grade_policy_20261206/production_grade_dry_run.json).

기존 성적 DB 후보의 사용자 ID/시험/과목/회차/snapshot/원점수·만점/출처·버전/산출이력 계약을 재사용한다. 실제등급은 예상으로 덮어쓰지 않는다. 같은 요청 재시도는 멱등, 재응시는 별도 UUID, 계정별 RLS와 전체조건 cursor pagination을 유지한다. 위 longitudinal 보존7문답 및 기존 정책을 다시 설계하지 않았다.

### 수능 LAB 실제 기기 피드백과 현재 차단 사항

Owner가 iPhone에서 ‘준비 중’을 확인한 원인은 `/lab/csat-mock`에 남은 placeholder였다. MY의 `/lab/scores`는 이미 `ScoreOverviewPage`를 사용했지만 LAB 카드 경로가 연결되지 않았다. 같은 Native 화면으로 연결하고 카드 문구를 ‘모의고사 자동 채점과 성적 기록’으로 수정했다. 내신LAB 준비중은 유지한다. route 직접 진입/뒤로가기·전체 회귀 PASS.

별도 **LS APP90 QA**(`com.legendstudy.app.app90qa`)를 iPhone12ProMax에 설치·실행했다. 기존 LS04C QA1.0.2(67) 보존, 기존 앱 삭제0. 실제APP88 설치 여부를 이 장치 inventory로 보장하지 않는다. QA는 이메일 로그인용 별도 identity이며 Google/Apple 검증이 아니다.

수정 후 Owner는 **‘필터를 불러오지 못했어요. 다시 시도’**를 보고했다. 이는 정상 완료가 아니다. **19:26 KST 운영 SELECT**: `public.own_mock_result_filters()`, `public.list_own_mock_results(...)`, `public.mock_exam_result_snapshots`, `public.mock_grade_reference_bindings` 모두 부재. 기존 `fetch_own_mock_attempt(uuid)`는 존재. 19:00–19:27 로그에는 관련 edge요청3건이 있었고 개인 식별자/토큰은 수집하지 않았다. 원인은 새 A계정조회 계약 미설치다. ‘연결 대기 전용 안내’가 아니라 일반 오류 UI임을 정정했다. **Owner 승인 A00→A01→A02→A03 적용 및 계정 재검증이 필요**하며 임의 SQL 실행0. 로그인된 iPhone 수능LAB E2E는 **BLOCKED_BY_UNDEPLOYED_SCHEMA**, 빈 상태 PASS나 조회 PASS로 확대하지 않는다.

Android 실기기 없음. **LS_phone Emulator** 별도 QA에서 게스트 홈→LAB→수능LAB→모의고사→기존공개2026년6월 고3 한국사20문항→답안1개/미응답19개→0/50·9등급→수능LAB 로컬 반영→완전종료·재실행 복원을 실제 확인했다. 이는 계정 서버 저장이나 신규86키 운영 공개 검증이 아니다. 기존 과목변경 시 타이머80분 선택이 유지된 동작은 관측됐고 공식 시험시간 자동기본값 검증으로 보고하지 않는다.

![Android 에뮬레이터 실제 로컬 성적 복원](assets/task03-result-ux/app90-android-lab-restored.png)

[실제 Android 채점 결과](assets/task03-result-ux/app90-android-local-result.png), [실제 Flutter390px 합성 성적 검수](assets/task03-result-ux/app90-grade-policy-390.png), [320px·글자2배 검수](assets/task03-result-ux/app90-grade-policy-320-2x.png). 합성 성적 이미지는 실제 학생 성적/운영 DB 조회 화면이 아니다.

### 최종 통합 검증 및 빌드

| 검사 | 이번 최종 소스 결과 | 한계 |
|---|---|---|
| 전체 Flutter | **2761 PASS / 9 SKIP / 0 FAIL** | 부분38검사 수치를 전체 결과로 쓰지 않음 |
| Analyze | PASS | 최신패키지 업데이트 안내/기존 플러그인 경고 별도 |
| 최종 C86/D86 격리 | **1322 PASS** | answer-only1055 포함, 중복합산 금지 |
| 기존 정책·소수 / 수학 | 161 PASS /539 PASS | 별도 suite, 과거값 복사 아님 |
| DB→Flutter 등급 경계 | **3362일치** =1138+2224 | 합성 경계 ±0.001, 실제 학생 입력 아님 |
| 원문 데이터 | 14211 +8144 assertions PASS | 단위테스트/SQL 검사와 합산하지 않음 |
| Registry inactive4 |19 PASS | 실제 운영 등록0 |
| 배지 G/H |51 PASS /26 고유검사 PASS | H actual pg_cron libpq/background-worker 모두 격리. 운영설치OFF |
| Android release |서명 AAB1.0.8+90 BUILT | 업로드0, 배지·소수 feature flag 기본OFF |
| iOS release |unsigned release compile PASS | 개발서명 별도QA 설치; 배포IPA/Archive BUILT 아님 |
| 실계정/업데이트 |iPhone 새필터 실패확인; Android 실기기·APP88업데이트 NOT_TESTED | 새DB 설치 후 재검증 필요 |

기존 APP89 IPA/AAB hash·승인기능은 보존했다. 신규 통합릴리스의 버전/빌드 사용 가능 여부는 비공개 Store콘솔 NOT_TESTED. 이번 빌드 기본 `BADGES_RELEASE_ENABLED=false`, `MOCK_DECIMAL_SCORING=false`; 설치/정책/활성화 승인 후 명시적으로 활성화한 최종 배포빌드가 필요하다. 기존 무료2안내/DB3 지급 불일치를 남긴 채 출시하지 않는다.

### Owner 운영 패키지와 정확한 의존 관계

**검토용이며 운영 실행0.** [전체 manifest·각 SQL/검증/원복](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_release_20261206/release_readiness.json). 종전46은 동결 증거이고 **최종86만 선택**한다. 46→86 순차 실행하지 않는다.

|패키지|사용할 기존/최종 파일|순서·원복·승인 경계|
|---|---|---|
|A 성적DB|[A README](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/mock_results_20261206/README.md)|00사전→01설치→02참조→03검증. capture OFF. 04비파괴중단/05재개. 소급F 별도|
|B 정책·소수|[B README](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/grade_policy_20261206/README.md)|A후00→01정책OFF→02소수OFF→03base41seed→04검증→07preview.06활성 별도승인/05중단|
|C 최종86|[C SQL manifest](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/app90_answers_final_20261206/package.json)|00→01draft→02검증→D86설치→B활성승인→03공개→04검증.05키철회·기록보존|
|C Registry4|[별도 inactive4](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/app90_registry_20261206/README.md)|00→01비공개→02검증,03비공개유지.96과목 채점완료 뜻 아님|
|D 원점수/절대|[D86 README](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/app90_cutoffs_final_20261206/README.md)|C draft후00→01seed→02검증;03정책철회·이력보존. 기존키C18/A2는Bbaseseed|
|E 모델|B03의 기존D3|새 C우선, 모델별도활성/원천조작0|
|F 소급|A06 dry-run/A07 승인반영|30건 preview와실제반영분리. 원점수·실제등급·원기록불변|
|G 학습배지|[기존 G](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/study_badges_v1/)|최종정책승인→preflight→candidate→verify→notification/event연결. 지급OFF|
|H 실행자|[H SQL manifest](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/study_badge_executor_20261206/package.json)|G후00→01OFF→02→5명/페이지20 dry-run.03활성 별도승인,04중단·이력보존|
|I 무료2|[기존 무료2 Wiki](signup-credit-policy-two-20261125.md)|precheck→install→postcheck. 기존잔액·원장보존. WEB문구반영별도승인|
|J 삭제ACK|[기존 전환 원문](notification-loading-fix-20261111.md#2026-12-01-b-운영-복구-종료-및-a-최종-전환-패키지)|실제SupabaseEdge v38→토큰후보. 스케줄정지/종료확인→gateOFF DB→Worker검증→복원→활성. pending10 정상수신후ACK|

G/H 남은 정책·5명/전체 dry-run·역사시각UNKNOWN·실행주기2분/batch10/45초·실패재처리는 [배지 최신 절](study-badge-system-v1-design.md#2026-12-06-app90-실행자-및-운영-준비)에 통합했다. G source어댑터가 다른Math/legacy첨삭을 모두포괄한다고 보고하지 않는다. 기존개인알림B는 재설치하지 않는다. J요청량15분/1h/24h 비교와비용절감은 운영전환후검증이다. PITR HOLD/유료추가0.

남은 실제 차단 사항: **A성적조회 미설치, 데이터 미검수/미추출 및932전체확대, B/C/D설치·활성승인, 배지미확정정책/GH운영검수, 무료2 DB일치, J별도전환, 로그인서버저장·양OS업데이트·기존기능실기기QA, 최종활성빌드/Store확인·제출승인**. 따라서 전체적용/출시 DONE으로 표시하지 않는다. 다음 작업은 Owner 승인 단위별 운영 사전조회·적용·비파괴원복 준비 상태를 확인하고 iPhone 필터부터 재검증하는 것이다.


## 2026-12-06 성적 DB A 운영 적용

**A 운영 설치·DB 검증 DONE / 같은 계정 iPhone 재실행 복원 Owner 확인. 집계 필터 조합·양OS 전수 검증은 미수행.** Owner가 이번 턴에 A 운영 적용과 같은 검수 계정의 필터·저장·조회·재실행 검증을 명시 승인했다. 승인 범위는 성적 DB A이며 B정책·C신규키·D등급컷·과거 소급·배지·무료2·삭제ACK·배포·스토어는 포함하지 않는다. 앞 절의 A RPC 미설치 차단 사항은 아래 시각에 해소했다.

- Migration **`20261206104542_app90_mock_result_snapshot_a`**, **2026-12-06 19:45:42 KST** 적용. [실제 SQL](https://github.com/LC3808/legendstudy-app/blob/f3fdb26d785d65ed48f32a5e8abfe9ef35b99d9f/supabase/migrations/20261206104542_app90_mock_result_snapshot_a.sql), [적용·보존·API 검증 영수증](https://github.com/LC3808/legendstudy-app/blob/f3fdb26d785d65ed48f32a5e8abfe9ef35b99d9f/data/mock_expansion/app90_release_20261206/score_a_production/verification.json).
- 승인된 A00/01/02/03 본문을 재사용하고, 외곽 BEGIN/COMMIT을 단일 트랜잭션으로 합쳤다. `lock_timeout=5s`, `statement_timeout=45s`, 대상 제출표 짧은 쓰기 잠금과 정답키/참조 읽기잠금 아래 사전/사후 검사를 포함했다. 중간 실패 시 설치·참조 연결이 함께 원복되도록 했다. 검증 실패0·비상 원복 실행0.
- 사전: 새 객체 부재, 기존 submit/detail/account guard MD5 일치, 기존 RLS 확인, **357 정답키·각8개 같은시험 원점수 참조**의 ID·배점·선택·버전·출처 hash 전수 일치. 새로운 등급값/정답키 생성0.
- 설치: `mock_grade_reference_bindings`, `mock_exam_result_snapshots` 2테이블·인덱스·RLS, 내부함수4개·트리거3개, `own_mock_result_filters()`/`list_own_mock_results(...)` 조회RPC2개. 01의 capture OFF에서 02의 참조 검증 완료 후 ON으로 전환했다. 신규 제출 시 동일 트랜잭션으로 snapshot을 저장한다.
- 사후: 기존 **347함수의 본문·실행권한 집계 hash 동일**, 기존 RLS정책 집계·기존 public테이블 RLS/ACL 동일. 성적30건·답안 전체 digest, 기존 정답키·등급참조 digest 동일. 기존 submit/detail 함수 MD5 `da570fe7c3e9614226671287fc2a1e6d` / `4b1db3b67740bfc2eb5273b3ad1a4bed` 불변. 기존 실제등급·학습기록·이용권 UPDATE/DELETE0.
- 권한: 새 테이블 RLS=true, anon/authenticated/service_role 직접 테이블 grant0. 조회RPC는 authenticated만 허용, anon/service_role 불가, SECURITY DEFINER/빈 search_path/기존 계정 lifecycle 가드. 내부 capture/guard 함수의 API 역할 EXECUTE0. 기존 의도된 authenticated SECURITY DEFINER advisor 경고를 권한 해제 사유로 삼지 않았다.
- 운영 계약 검사 **10개 PASS**: 기존 legendstudy1·2 검수 계정의 transaction-local identity와 실제 authenticated role을 사용해 새 제출→snapshot→목록/필터→detail 원점수/만점 일치, 동일UUID 재시도, 필터 교집합/빈 결과, 다른계정 차단, 무인증 차단을 확인했다. [검증 SQL](https://github.com/LC3808/legendstudy-app/blob/f3fdb26d785d65ed48f32a5e8abfe9ef35b99d9f/data/mock_expansion/app90_release_20261206/score_a_production/runtime_rollback_test.sql). **모든 테스트 INSERT는 ROLLBACK**, 남은 검사용행0. 실제 JWT·앱 조작 검증으로 보고하지 않는다.
- 운영 HTTP 확인: 새 RPC2개가 PGRST202가 아닌 **401/42501 권한차단**을 비로그인 요청에 반환했다. API schema cache 등록을 확인했다. 실제 로그인 앱의 정상200은 Owner 기기 결과/후속로그로 별도 확인한다.

과거30건 snapshot 소급은 **미실행**이다. 따라서 신규채점 전 새 성적목록/필터가 비어 있는 것은 가능하지만 조회 실패와는 구분해야 한다. 기존원본과 기기기록은 유지된다. B/C/D를 적용한 것으로 표시하거나 신규86키 공개·3362경계 운영 검증으로 확대하지 않는다.

### 동일 계정 iPhone 검수

2026-12-06 Owner가 같은 계정 검수 요청에 “재실행까지 확인함”으로 응답했다. **iPhone 성적 저장·조회·재실행 복원 OWNER_CONFIRMED**로 기록한다. 에이전트의 직접 터치 검증이나 필터 조합·양OS 전수 PASS로 확대하지 않는다. 기존 앱 삭제·새 배포·로그인 변경 없음. 에뮬레이터 게스트 검증과 별도 증거다.

비파괴 장애 대응은 기존 A04 그대로: 새 capture 중지·새RPC authenticated권한회수, 기존·신규 이력 보존. 실패한 기존기능에 영향을 주는 삭제/다운캐스트는 없다. 재개는 보존 객체를 검증한 뒤 A05이며 CREATE TABLE 재실행 금지. 19:48 추가 조회에서 원본30건·snapshot0·테스트행0 유지. 현재 원복 필요 사유 없음.

### 고1·고2 시험 미표시 운영 재확인

Owner의 고3만 표시된다는 제보 후 운영 SELECT와 `ScoringRepository.availablePapers()`를 대조했다. 앱은 학년을 고3으로 제한하지 않으며 `availability=scoring_available`인 문항만 시험 목록에 포함한다. 2024~2026 Registry에는 고1 11시험·65과목, 고2 11시험·157과목, 고3 19시험·433과목이 있다. 그러나 공개 자동채점 범위는 고3 8시험·186과목·206키뿐이다(2024:3시험/69과목/79키, 2025:3/69/79, 2026:2/48/48). 고1·고2 삭제나 A 적용에 의한 회귀가 아니라 정답·배점 운영 연결 미완료다.

기존 검증 완료 신규86과목 후보는 고1 20과목(5시험), 고2 31과목(5시험), 고3 35과목(2시험)이다. 이는 최근3개년 전체 완료가 아니며 운영 미적용이다. A는 성적 저장·조회만 설치했고 B정책/C정답/D등급컷 적용은 별도 범위다. 이 확인에서 운영 쓰기·배포0. 다음 단계는 기존 검증된 B/C/D 의존 순서에 따른 별도 승인 범위의 운영 연결이며, 정답 미확보 시험을 채점 가능으로 표시하지 않는다.


## 2026-12-06 고1·고2 포함 정답·등급 운영 연결

**최종: 채점932/932단위 연결, 신규740·18880문항 운영 검증. 등급E15·소수23개 앱연결·실기기QA는 PARTIAL.** 아래494개까지는 적용 중간 이력이며 마지막 최종 집계를 현재 기준으로 읽는다. Owner가 고1·고2 포함 검증된 신규 정답·배점·등급의 운영 적용과 나머지 자료 보완을 명시 승인했다. 앞 절의 B/C/D 미승인·고1/2 공개0은 당시 이력이며 아래 적용 후 현재 상태가 아니다. 앱·배지·삭제ACK·Credit·소급 성적은 이번 승인 대상이 아니다.

소스 [98008040](https://github.com/LC3808/legendstudy-app/commit/9800804061191afff07ea0785858ef11f4b79d15) (`codex/app90-data-release-20261206`), [실제 공개 범위와 잔여 목록](https://github.com/LC3808/legendstudy-app/blob/9800804061191afff07ea0785858ef11f4b79d15/data/mock_expansion/app90_release_20261206/scoring_live_summary/coverage.json), [운영 Migration 14개·원문해시](https://github.com/LC3808/legendstudy-app/blob/9800804061191afff07ea0785858ef11f4b79d15/data/mock_expansion/app90_release_20261206/scoring_live_summary/migration_history.json). 후보 파일의 CANDIDATE 플래그는 적용 전 동결 근거이며 실제 적용은 별도 receipt/운영 history로 판정한다. 이미 적용된 SQL을 재실행하지 않는다.

### 운영 적용과 집계

|독립 적용|신규 과목|문항|격리 검사|운영 ROLLBACK 사례|사후 보존 확인 KST|
|---|---:|---:|---:|---:|---|
|B 정책/소수 + C/D86|86|2210|1322 PASS|344 PASS|21:21:07|
|서울교육청 현재3월 정답 대조|27|705|437 PASS|108 PASS|21:29:29|
|EBS 현재 정답·추가 원점수 출처|18|535|302 PASS|72 PASS|21:41:23|
|2026년7월 화학Ⅰ·Ⅱ|2|40|62 PASS|8 PASS|21:54:37|
|EBS 전체 문항별 배점·PDF 대조|41|1370|647 PASS|164 PASS|22:03:59|
|고2 탐구 전체 배점·원점수 검수|72|1440|1112 PASS|288 PASS|22:16:40|
|현재 PDF 복구18 + 고3 검증120|138|3040|2102 PASS|552 PASS|22:30:52|
|고3 최신 원문·추출 보완|23|485|377 PASS|92 PASS|22:37:46|
|고2 별칭·원점수 보완5 + KICE 제2외국어9|14|370|242 PASS|56 PASS|22:52 운영 사후 검증|
|고3 공통·선택 결합 원점수 범위|10|360|182 PASS|40 PASS|23:02 운영 사후 검증|
|KICE 제2외국어 누락 Registry|63|1890|986 PASS|252 PASS|23:24:37|
|이번 승인 누적|494|12445|7771 PASS|1976 PASS|2026-12-06|

고1 **65**, 고2 **152**, 고3 **277** 신규 과목. 절대평가 근거A **147**, 동일 시험 원점수 참고C **347**이며 C를 공식 실제등급으로 표시하지 않는다. 새 D모델·실제 성적표 등급 생성0. 신규476개는 기존 integer view,18개는 decimal v3만 공개한다. 익명 HTTP200: 기존 공개 view919키 / v3 937키(전체 연도 포함, 선택단위 수와 다름). **현재 QA 앱은 MOCK_DECIMAL_SCORING=false**여서 고1 소수12·고2 소수6은 신규 앱의 별도 승인 출시 전 기존 목록에 표시하지 않는다. 기존 정수 목록으로 추가 이용 가능한 범위는 고1 53·고2 146·고3 277과목이다.

45시험·932선택단위 중 **686 READY /246 미완료**(기존192+신규494). 기존 READY 전부의 최신 등급 근거까지 재검증했다는 뜻은 아니다. Registry 행 수나 전역937키를932 선택단위 분모로 쓰지 않는다. 잔여246은 원점수 경계 불완전3, 선택별 원점수 근거15, 기존 공통 Registry의 선택별 매핑30, 기존시험의 과목 Registry102, 미등록4시험의96단위로 구분한다. 후자는2026년10월 고1/2/3 및2026년시행 수능이다. 자료 자체 미존재로 판정하지 않으며 현재 EBS 원문291단위는 별도 SHA 보관했다.

### 출처 확인과 추가 해결

- 현재 SEN3월 원본 ZIP·원문표·두 PDF 추출기·시각 검수로27개를 확정했다. 현재 EBS 시험/과목 ID별 정답 첨부를 기존 후보와 대조해18개를 추가했다. 소수 원점수 경계의 OCR 소수점 누락을 실제 이미지로 정정했고2025년10월 고1 사회/과학은 종로 원점수 역산 참고 표를 C로 연결했다. 기관의 표준점수 열을 원점수로 사용하지 않았다.
- 화학Ⅱ Q5의 HWP 수식글꼴 U+E036은 원본의 **[3점]**이다. 괄호 배점 표기에만 정규화를 제한하고 두 추출기의 배점·합계50을 대조했다. 화학Ⅰ Q16은 **EBS 현재 공식 정정 안내의 전원 정답**이므로 기존 all_credit로 처리했다. 빈칸을 임의 정답으로 만들지 않았다. 원본 PDF·Registry 수정0.
- EBS TOP15 표가 아닌 **전체 문항별 분석** API의 정확 irecord/paperId를 확인했다. 기존135개 고1/2 미연결 중131개를 새로 연결했다(41+72+18). 최신 정답 첨부를 확인해2025년6월 고2 국어의 보관 PDF 불일치를 해결했고, 표 경계·원문 글꼴 문제는 지정 영역의 두 독립 추출기로 검증했다. 원본은 덮어쓰지 않았다.
- 고3 전체 문항표178개 중120개+최신 원문 보완23개를 추가 연결했다. 2025년3월 지구과학Ⅰ Q3의 배점 충돌은 PDF 스트림이 오른쪽 Q4의 `[3점]`을 왼쪽 Q3에 붙인 추출 문제였다. 원문 렌더 및 좌/우 지정영역을 두 추출기로 대조했다. Q3 배점은 명시 EBS표2점, Q4는 원문3점이며 미표기 문항에 임의 기본배점을 적용하지 않았다.
- 공통/선택 결합25개 중10개는 연결됐고15개는 정확 선택별 원점수 경계가 남았다. 그 밖에  원점수 경계 불완전/이미지 과목명 추출 보완 등이 있다. 2025년10월 고3 지구과학Ⅱ 표의7등급행, 고2 일부8등급행 누락은 인접값으로 생성하지 않았다. 2024년10월 고3 물리Ⅱ·2025년10월 화학Ⅱ·2025년5월 지구과학Ⅱ의 이미지 제목 OCR누락은 실제 원문 제목 확인으로 해결했다. 국어/수학 선택과목에 공통표를 강제로 적용하지 않는다.
- 고2 5개는 기존 명시 I 과목 ID를 사용하고 별칭 Registry를 보존했다. 2025년3월·9월 물리I 이미지 제목 OCR 누락은 원문으로 정정했다. 평가원2026년9월 제2외국어/한문9개는 기존 Registry만 존재하고 정답키0건임을 운영 재조회했다. 앞선 “기존 KICE9키” 표현은 잘못된 축약이므로 정정한다. 기존 unmapped subject_id=NULL·시행일NULL을 수정하지 않고 시험/과목ID·원문으로 연결했다. 공식 평가원 채점결과 PDF15쪽 표II-7의 원점수45/40/35/30/25/20/15/10을 두 추출기와 시각검수로 확인해 A9 정책으로 연결했다. 격리fixture의 exam_type/nullable taxonomy를 실제 계약에 맞추고242 PASS 후 적용했다.
- 2025·2026년7월 고3 선택10개는 공통/선택 정답표를 두 추출기로 결합하고 전체 문항별 배점과 대조했다. 원점수 하한·상한을 함께 보존하고 표준점수·N수생 보정 열은 제외했다.
- 제2외국어63개는 기존7시험에 source_posts7·exam_subjects63·resources126을 추가했다. 기존 시험/사용자 참조와 taxonomy는 변경하지 않았으며 미등록 master를 이름으로 추측하지 않고 subject_id=NULL 계약을 유지했다. 정답표 두 독립 추출기·전체1890개 명시 배점·PDF 인쇄 배점540개 및 모든63개 원문 머리말/표 시각검수를 통과했다. 2025/2026/2027학년도 공식 KICE Q&A31쪽의 절대평가 분할45/40/35/30/25/20/15/10을 적용했다. 채점결과 통계의 실제 관측 최저점(2025년9월 아랍어41/37) 및 응시자 없는 구간의 대시(2024년9월 베트남어4등급)는 등급 분할점으로 사용하지 않았다.
- 교육청2024 전체/2025년3월 공식 통계 XLS·HWP는 평균·표준편차·등급분포 자료이고 문항별 배점 자료가 아니다. 이 자료만으로 배점 또는 원점수 컷을 생성하지 않았다.

### 보존·권한·실제 검증 한계

[각 적용 receipt](https://github.com/LC3808/legendstudy-app/blob/9800804061191afff07ea0785858ef11f4b79d15/data/mock_expansion/app90_release_20261206/)에 사전/사후 MD5, 함수 정의/ACL, RLS정책, 정확 payload, rollback test를 보존했다. 기존 키443·문항11170·성적31·답안925·snapshot1·기존등급참조3486의 기존 행 digest 동일. B는 의도한 기존함수5개(guard2/dispatch/submit/list)를 수정하고353개 중348개와 권한을 보존했다. 이후27/18/2/41/72/138/23/14/10/63 batch는 함수·RLS·권한 전체 불변. 동시 자료 변경/충돌 또는 보존 검사 실패 시 단일 트랜잭션 원복을 강제했다. 검증 실패0·비상 운영 원복0.

1976건은 실제 운영 함수에 검수계정 transaction-local identity/authenticated role로 정상·오답·빈답·부분답 제출, 같은UUID 멱등성, 원점수·등급 projection·목록/detail·다른계정 차단·제약을 검증한 결과다. **모든 테스트 쓰기 ROLLBACK, 잔존 테스트 행0**. 실제 JWT·iPhone 직접 터치·로그인 E2E로 확대하지 않는다. A 이후 iPhone 저장/조회/재실행은 앞 절의 OWNER_CONFIRMED이며 이번 데이터 확대 후 새 실기기 검수는 **NOT_TESTED**다.

기존46/86 SQL·payload는 새 generator에서 바이트 동일 회귀 PASS. 새 소스별 격리 검사와 원복·기록보존 재적용 PASS. 63개 batch는 실제 전체Migration의 격리 적용/원복과 Registry 비활성·기록보존 재개까지986 PASS. 기존10그룹(데이터·함수·RLS·정책·Registry·기존정책) 전후 digest 동일. Flutter4개 관련파일84 PASS·해당파일Analyze PASS(실제 SQL 결과 fixture를 Native 모델에 연결). 기존 Flutter2761PASS/9SKIP·Analyze·빌드는 직전 소스 결과이며 이번 데이터 적용에서 재실행한 것으로 보고하지 않는다. APP 코드·IPA/AAB·APP89·배포·Store·Provider 호출0. Supabase advisor 기존 경고와 비교해 신규 관련 문제0; 기존 의도된 SECURITY DEFINER 경고를 권한 변경 사유로 삼지 않았다.

### 실행 방식과 비파괴 복구

MCP Migration 확인창은 Owner에게 표시되지 않았고 expired2회는 DB 변경0이었다. 이미 승인된 정확 SQL을 기존 인증 Supabase CLI로 적용했다. 추가 인증 갱신·권한 우회 없이 SQL 본문과 migration history를 같은 트랜잭션으로 저장했고14개 history MD5가 파일과 일치한다. 138개 및63개 전송은 원문 중복으로 HTTP413(실행 전 거절)이 발생해 무변경을 확인했다. 원문을 한 번만 전달하고 동일 트랜잭션에서 실행/이력 기록하는 래퍼를 격리 검증 후 사용했다. 정상 다중SQL·중첩DO·lock·임시테이블·실패 원복·원문 동일 보존 PASS. 제품 RPC 추가0.

B중지는 기존 `grade_policy_20261206/05_disable.sql`; 각 추가자료는 해당 `app90_answers_{batch}_20261206/05_withdraw_preserve.sql`와 `app90_cutoffs_{batch}_20261206/03_withdraw_preserve.sql`로 새 공개/정책만 중지한다. 기존·신규 이력 삭제/타입 다운캐스트 금지. seed의 중복 방지 때문에 그대로 재실행하지 않으며, 보존한 key/policy가 일치할 때 기존 publish/resume 절차로 복구한다. 신규 Registry는 같은 candidate의03_disable_preserve/04_resume_exact_rows로 새행만 중지·정확원문 대조 후 복구한다. 과거 성적 소급 F·배지 G/H·무료2·ACK 전환은 실행하지 않았다.

보존질문7개: 원문/확인/정정 시각 분리, URL/SHA·원본/추출 이력 보존, 기존행 UPDATE/DELETE 금지, auth.uid 계정 격리, 학습 원점수와 파생등급 분리, 학생 개인정보 신규 수집0·기존 권한 유지, C예상값을 실제등급으로 취급하지 않음. 다음은 나머지 자료 연결·출처 불일치 해소·선택별 Registry 정확 매핑이며, 실제 수행 전까지 전 학년 전체 완료나 앱 출시 DONE으로 쓰지 않는다.


### 전 학년 정답·배점 연결 최종 대조 — 12월6일 승인 후속

**운영 채점 데이터 45시험·932/932단위 연결 DONE / 등급 완결·앱 출시 PARTIAL.** 위 494·686/932 수치는23:24 KST의 중간 기록이다. 최종 운영 사후 검증은 **2026-12-07 00:19:32 KST**이며 원문·적용 SQL·기존 ID를 유지했다. 새 source [88226aeb](https://github.com/LC3808/legendstudy-app/commit/88226aeb5dc46790363b1f79b7f8f90096ac746d), [최종 집계](https://github.com/LC3808/legendstudy-app/blob/88226aeb5dc46790363b1f79b7f8f90096ac746d/data/mock_expansion/app90_release_20261206/scoring_live_summary/coverage.json), [19개 확장 Migration 원문 대조](https://github.com/LC3808/legendstudy-app/blob/88226aeb5dc46790363b1f79b7f8f90096ac746d/data/mock_expansion/app90_release_20261206/scoring_live_summary/migration_history.json). 성적 A Migration은 별도 기존 기록이며19개에 중복 집계하지 않는다. **이미 적용된 SQL 재실행 금지.**

|추가 적용 묶음|신규 채점단위|문항|등급|격리 검사|운영 ROLLBACK 사례|
|---|---:|---:|---|---:|---:|
|공통 Registry 선택25 재사용|25|900|C25|409|100|
|기존시험 누락 과목97|97|2220|A1/C96|1497|388|
|기존 계획 ID의 신규4시험84|84|2115|A17/C67|1302|336|
|종로 정확 시험·선택 원점수25|25|900|C25|417|100|
|경계 불완전15 원점수 연결|15|300|E15, 새 등급정책0|272|60|
|이번 승인 누적|**740**|**18880**|**A165/C560/E15**|**11668**|**2960**|

- 새740개는 **고1 72 /고2 194 /고3 474**. 기존192단위를 보존해932단위 전체에 정답·배점을 연결했다. A/C725개는 정확 key/version/학년/시행연도/선택/교육과정/만점 scope의 등급 정책을 운영 검증했다. E15는 원점수만 채점하며 **등급 산출 준비 중**이다. 기존192개 전체의 최신 등급근거까지 재검증했다는 뜻이 아니다. **932개 등급완료로 표현 금지.**
- 기존 미등록4시험(2026년10월 고1·2·3,2026년시행 수능)은 원래 계획된 content/exam UUID를 재사용했다. 새 대학·과목 taxonomy 생성0. 기존 과목 master에 없는 항목은 NULL 계약을 유지했다. 중복 과목·시험0, 기존행 수정/삭제0. 공통 Registry 아래 선택별 key는 `(exam_subject_id,paper_variant)`로 구분한다.
- EBS exact `irecord`·과목별 원점수 열을 두 HTML 파서로 대조해 C로 연결했다. 표준점수·백분위·작년컷은 제외했다. EBS의 confirmed 표기도 공식 실제등급A로 승격하지 않았다. EBS 경계가 비어 있던 선택25개는 **종로 같은 시행일·같은 선택과목의 전체1–8등급 원점수표**로 검증했다. 기관끼리 일부 경계를 혼합하거나 빈칸을 보간하지 않았다.
- 신규176개 일반과목 및 공통/선택5개는 두 PDF 판독기와 전체 문항별 정답·배점을 대조했다. PDF 표 경계·글꼴 추출 예외는 실제 렌더로 해결했다. 2026년시행 수능 선택5개는 원문의 **홀수형**을 `paper_variant`에 보존했다. 원본 PDF 변경0. 신규 절대평가17개는 기존 공식 근거 및2027학년도 KICE Q&A30·31쪽을 확인했다.

#### 등급이 남은15개 — 채점은 공개, 등급은 E

Owner 기존 정책의 A→B→C→검증된D→E 순서를 적용한다. 아래15개는 원문에 빈 경계가 있고 동일 cohort의 승인된 검증D 모델도 없다. 공식 배점300개는 검증됐으므로 채점 자체를 막지 않는다. **새 숫자등급정책을 생성하지 않고** 기존 `list_own_mock_results`의 E/unavailable 경로를 사용한다. 해결 조건은 같은 시험의 완전한 검증 원점수표 또는 기존 정책의 독립 검증을 통과한 D모델이다. 근거 없이9등급이나 이전 연도 수치를 대입하지 않는다.

|시험·과목|기존/계획 Registry ID|남은 정확 근거|
|---|---|---|
|2024-10 고2 수산·해운 산업 기초|`ca13b993-2ea8-56a1-84ff-c9d3555e2e49`|7등급 원점수 경계 없음|
|2024-10 고3 수산·해운 산업 기초|`39623d27-681d-59f5-82e8-cf17b83d8242`|7등급 원점수 경계 없음|
|2024-09 고3 공업 일반|`ed9ec669-b3af-574f-97a3-3f60e51fd348`|8등급 원점수 경계 없음|
|2024-09 고3 수산·해운 산업 기초|`09597024-9c3b-5d5e-8657-a9072eca0eb5`|5등급 원점수 경계 없음|
|2025-11 고3 수산·해운 산업 기초|`17127cb3-a651-5693-825b-b891771c4d15`|2,8등급 원점수 경계 없음|
|2026-10 고3 세계사|`7fc57cb0-befb-5596-b2e5-1997d025dbd4`|2등급 원점수 경계 없음|
|2026-10 고3 정치와 법|`80fae0b4-40a5-54c1-81d0-a91fc5472b3b`|7등급 원점수 경계 없음|
|2026-10 고3 물리학Ⅱ|`c68e50df-8198-52cc-b7fb-5e260fba5192`|7등급 원점수 경계 없음|
|2026-10 고3 지구과학Ⅱ|`7932b4f4-f688-5159-84c9-e93ffa57d48c`|7등급 원점수 경계 없음|
|2026-10 고3 농업 기초 기술|`45a45cae-ab53-56db-b742-48301053dfa1`|7등급 원점수 경계 없음|
|2026-10 고3 공업 일반|`4f23b1a2-fd07-587a-9625-21926e68f9de`|2등급 원점수 경계 없음|
|2026-10 고3 상업 경제|`2d843090-eb0b-5e77-af89-4a8f143b599d`|2등급 원점수 경계 없음|
|2025-10 고3 지구과학2|`774feea3-93d2-596f-990d-43a58168f497`|7등급 원점수 경계 없음|
|2024-10 고2 세계지리|`fd249f23-ac0c-5bbf-9e00-f83daf57845f`|8등급 원점수 경계 없음|
|2025-10 고2 물리학1|`fd93adc8-a62b-50d2-833f-71d5ba7a7a82`|8등급 원점수 경계 없음|

[15개 원문·빈 경계·해결 조건](https://github.com/LC3808/legendstudy-app/blob/88226aeb5dc46790363b1f79b7f8f90096ac746d/data/mock_expansion/app90_cutoffs_20261206/gradepending15_unavailable.json), [두 파서 및 추가 출처 조사 증거](https://github.com/LC3808/legendstudy-app/blob/88226aeb5dc46790363b1f79b7f8f90096ac746d/data/mock_expansion/app90_cutoffs_20261206/source_audit_final/). E 예외는 별도 manifest의 정확15개 key에만 허용하며 다른 키·중복·비E·완전근거를 예외로 주는 경우4개 모두 차단 검증했다. 운영 RPC/스키마를 추가해 우회하지 않았다.

#### 운영 보존·실제 앱 조회 범위

- 각 새 batch 적용 전후 **10그룹**(기존 행,함수/ACL,RLS,정책,출처,시험,과목,자료,기존등급정책 등)의 digest 동일. 기존 키443·문항11170·성적31·답안925·snapshot1·원점수참조3486 유지. 신규4시험84·기존97·추가25·E15는 기존 함수/권한 변경0. 검증 실패에 의한 운영 원복0; 격리 중 발생한 fixture 누락은 운영 적용 전에 수정·재검증했다.
- 정상·오답·빈답·부분답 **2960사례**는 실제 운영 RPC에 기존 검수 계정의 transaction-local authenticated 역할로 제출/목록/상세/멱등성/계정격리를 확인했다. **전부 ROLLBACK, 테스트행0**. E15의60사례는 원점수·등급NULL·E근거를 검증했다. 실제 JWT 로그인이나 기기 조작 PASS로 확대하지 않는다.
- 공개 REST를1000행 제한 너머까지 페이지 조회했다. 전역 기존 view **1160키**, v3 **1183키**(전체연도·여러형 포함). Native와 동일한 metadata join1118과목도 모두 조회 성공. 최근3년 기존view923형 중 **고1 58/고2 185/고3 680**, v3는946형이다. 932 canonical 단위와 전역키·시험지형 수를 혼용하지 않는다.
- 신규 정수717개는 기존 앱 조회 계약으로 제공된다. **소수23개(고1 14/고2 9)는 QA `MOCK_DECIMAL_SCORING=false`로 숨김 유지**. 소수채점은 별도 승인 활성빌드가 필요하고 이번에는 APP 코드/빌드/설치/배포/APP89 변경0. 따라서 서버932연결을 현재 설치본의 전과목 사용완료로 보고하지 않는다.
- 관련 Flutter4파일 **89 PASS**, scoped Analyze PASS. 격리11668·E manifest 부정사례4 PASS. 기존86개 정답SQL6파일·등급SQL4파일 byte-identical. 전체Flutter2761/9SKIP·빌드는 이전 결과이며 이번 재실행 아님. 확대 후 실기기·로그인 E2E **NOT_TESTED**. 성적A의 기존 iPhone 재실행 OWNER_CONFIRMED는 보존한다.
- 각 migration history 원문 MD5와 파일 일치19개. [최종 검사](https://github.com/LC3808/legendstudy-app/blob/88226aeb5dc46790363b1f79b7f8f90096ac746d/data/mock_expansion/app90_release_20261206/scoring_live_summary/final_checks.json), [Native 실제 조회](https://github.com/LC3808/legendstudy-app/blob/88226aeb5dc46790363b1f79b7f8f90096ac746d/data/mock_expansion/app90_release_20261206/scoring_live_summary/native_metadata_query.json). 각 batch receipt의 적용 전/후·정확 SQL·runtime rollback을 보존했다. B/정답/정책/Registry의 비파괴 withdraw/resume은 기존 절차를 사용하며 원본 이력 삭제0. E15는 정책이 없으므로 정책 원복SQL 대상이 아니다.

남은 일: **등급E15 근거 보완, 소수23개 별도 출시 연결, 확대 후 iOS/Android 실기기 QA**. 이전 배지·무료2·ACK 승인 범위는 그대로이며 이번에 지급·Provider·타운영배포0. 실제 원점수와 파생등급 분리, 기존 계정/성적·출처·이력 보존이라는 seven preservation review는 유지한다. 전체 사용자 성적 소급은 실행하지 않았다.


### 2026-12-07 통합 출시 검증 진행

Owner 최종 지시로 전체932 등급 분류를 운영 읽기 대조. 공식절대181/공식원점수0/외부예상733/자체추정0/근거부족18, 합계932. 가능914/932(98.07%)는 연결 분류이며 전체경계 E2E 완료 아님. 기존192에 미연결3개(2025년9월 고3 기하·미적분·확률과통계)가 추가 발견됐다. legacy published cutoff version0도 확인. 기존 신규15개만을 전체 잔여로 보지 않는다. 기존 성적 수정0.

44ac6d44 전체Flutter2776PASS/9SKIP·전체Analyze PASS. 별도LS APP90 QA 동일Dart소스·MOCK_DECIMAL_SCORING=true로 iOS release 빌드/서명/12ProMax 설치 PASS. 운영앱배포0·스토어0·APP89보존. 원격실행은CoreDevice4000/XPC실패; Owner 직접 열기 요청, 실제선택/채점/저장/재실행은 NOT_TESTED. 기존 QA소스 일치와 bundle com.legendstudy.app.app90qa를 확인했다.

배지 schema 운영미설치 재확인; 정책/활성화 승인 경계 유지. 남은18근거 및 기존192 경계검사, Android최종빌드/양OS검수, 배지G/H·무료2·ACK상태와 필요한 승인, 공식Store버전확인이 남아 통합출시 PARTIAL. 기존932정답자료는 재구축하지 않는다.

후속 검증: 별도 Android QA release APK **BUILT**(1.0.8+90, com.legendstudy.app.app90qa, 소수배점 활성), 성적/등급 격리 DB **161 PASS**(경계1138 포함). 빌드 성공과 기기 검증을 구분한다. Android 연결은 emulator만 확인, 실기기 NOT_TESTED. iPhone 수동 QA 응답 대기. fixture 재생성 시각/임의ID만 복원해 제품 변경 없음.

### 2026-12-07 무료2 종료 후 출시 잔여 작업

무료2 DB·WEB·보존·중복방지 Owner 확인으로 개발 CLOSED. SQL/Migration 재실행 금지. 실제 로그인 안내창·APP 신규2 안내 및 기존 잔액표시를 최종 QA에 추가한다. 이 검수는 신규 지급 정책 재개가 아니다.

| 우선 작업 | 현재 근거와 이어갈 범위 | 운영 경계 |
|---|---|---|
| 학습 배지 | Catalog25/활성24·G51/H26 검증 재사용; 기존 P01–P18 중 미확정 조건·실행자·5명/전체 dry-run 정리 | 최종 정책·설치·지급 활성화 별도 승인; 대학 심볼/essay_growth HOLD |
| 통합 알림센터 | 독립 조회·부분실패·읽음·배지 확인 ACK 기존 구현 보존; 실제 계정·재실행·이동 QA | 생성기능/배지 운영 지급 완료로 확대하지 않음 |
| 삭제 ACK | 토큰A 및 전환 패키지 재사용; 정지→DB OFF→Worker→복원→활성·관측 순서 | 유지보수/DB/Worker/스케줄 운영 전환은 기존 별도 승인 필요; 강제ACK 금지 |
| 등급 E18 | 신규15와 기존2025년9월 고3 수학3을 함께 관리; 이미 확보한 출처의 누락 경계부터 검증 | 검증된 근거 연결 범위 승인 유지; 원점수 컷/배점 임의 생성 금지 |
| 실기기 | 소수23 QA 활성·iOS설치·양OS빌드 근거 재사용; 고1/2/3 채점→저장→수능LAB→재실행·재로그인 | 실제 수행 전 NOT_TESTED; Android emulator와 실기기 구분 |
| 신규 후보 | 기존 APP89 승인기능 보존·APP90/1.0.8 후보, 전체Flutter2776/9SKIP·Analyze PASS 유지 | Store 번호 확인 및 제출·출시 승인 별도 |

전체 릴리스는 PARTIAL. 이번 종료 확인을 배지 일괄 지급·삭제 ACK 운영 전환 또는 스토어 제출의 포괄 승인으로 해석하지 않는다. 기존 feature 문서가 상세 근거를 소유하며 신규 인수인계 문서를 만들지 않는다.

### 2026-12-07 Owner 실기기 체크리스트 E

기기조회로 **iPhone12ProMax LS APP90 QA / com.legendstudy.app.app90qa / 1.0.8 / build90** 설치확인. 이는Store번호확정이나실제학생흐름PASS가아님. Android 실기기/에뮬레이터 현재 연결0. Owner가 Android 실기기 연결 예정이라고 응답했으며, 연결 전 검증은 NOT_TESTED. 모두 수행전 NOT_TESTED. 기존 APP89 IPA/AAB/Archive 보존.

| 지정 시험·과목 또는 화면 | Owner 검수 절차·기대 결과 |
|---|---|
| 2026년6월 고1 전국연합학력평가 통합사회 | 선택목록에노출, 소수배점채점·원점수소수표시·예상등급. Q1=5/Q2=3/Q3=5만입력시4.5점(각1.5), 나머지빈답. 실제저장후LAB동일점수 확인 |
| 2026년6월 고2 전국연합학력평가 통합과학 | Q1=1/Q2=2/Q3=4만입력시5.0점(1.5+2+1.5). 소수정확합산·예상등급·저장확인 |
| 2026년6월 고1 통합과학 / 고2 통합사회 | 시험별C근거의예상등급표시, 임의절대평가로표시하지않음 |
| 2026년6월 고1 국어 | 정수배점·예상등급, 시험/학년/과목필터및성적묶음 |
| 2026년6월 시행 2027학년도6월모의평가 고3 영어·한국사 | 공식절대등급(‘예상’접두사없음),원점수·만점·등급근거 저장/상세일치 |
| 2025년9월 시행2026학년도9월모평 고3 미적분 | 현재E: 원점수저장가능·등급준비중; 외부컷검증연결전가짜등급금지 |
| 추정등급D | 현재운영D0. 기존합성계약검증과구분하여실제기기D시험은NOT_AVAILABLE, 다른시험으로대체PASS금지 |
| 위각성적 | 채점→자동저장→수능LAB목록/상세→완전종료/재실행→로그아웃/동일계정재로그인복원. 저장재시도중복0, 실제재응시별도회차 |
| 배지 | 홈→배지/ MY요약·24개·HOLD숨김·다크3열·상세/진행률. 현재서버미설치라실제획득·축하·확인ACK는설치/활성후검수;검수판은합성 |
| 통합센터 | 첫진입공지직접표시,전체/서비스/나의필터,0건/부분실패구분,개인읽음·계정전환잔상없음. 배지알림은연동활성후 |
| 무료2 최종표시 | 로그인후안내와APP2개문구,기존계정실제잔액/원장그대로. 개발CLOSED, SQL재실행/테스트추가지급금지 |
| 기존보존 | 공부타이머/기록·논술LAB기존결과·이용권잔액·자동D-Day·APP89승인기능. 비교전후화면기록;운영학생기록임의수정금지 |

E18은신규15+기존2025/9고3수학3으로유지,914/932. 기존source_inventory로18의시험ID/학년도/원문연결을대조했고2026/10고3 7개는해당인벤토리에닷컴원문매핑없음(공식자료전체부재라는뜻아님). [닷컴1686](https://legendstudy.com/1686)의2025/9수학문제/등급컷하단이미지출처를추가확인했으나이미지내용과선택별8경계검증은완료하지않아신규공개0. 기존정답932·정책914재구축0,근거없는D생성0.

### 2026-12-07 Android 실기기 로그인 후 검증

Galaxy S8(SM-G950N), Android9, LS APP90 QA 1.0.8(90), 별도 ID `com.legendstudy.app.app90qa`. 기존 운영 `com.legendstudy.app` 및 다른 QA 설치본 보존. 준비 release APK가 무서명이어서 최초 설치 NO_CERTIFICATES 실패 후 원본은 그대로 두고 `/private/tmp/ls-app90-qa-device-signed.apk`에 개발용 서명(v2/v3 검증 PASS)을 적용해 설치·실행 PASS. 스토어용 서명/운영 배포가 아니다.

Owner 직접 로그인 후 22:41–22:52 KST 실제 UI 검증:

| 항목 | 결과 |
|---|---|
| 로그인·홈·수능 LAB 최초 조회 | PASS. 필터 오류 없음, 성적0건 정상 빈 상태 |
| 학년 선택 | 고1/고2/고3 실제 목록 노출 PASS; 고3 채점까지 검증한 것은 아님 |
| 2026년6월 고1 통합사회 | Q1=5,Q2=3,Q3=5, 나머지22개 빈답 → 4.5/50점·예상9등급·정답3개 PASS |
| 2026년6월 고2 통합과학 | Q1=1,Q2=2,Q3=4, 나머지22개 빈답 → 5/50점·예상9등급·정답3개 PASS |
| 성적 저장·재실행 | 두 시험 각각 ‘수능 LAB 저장 확인’ 표시. 각각 force-stop/재실행 후 서버 목록에서 같은 점수·등급·1회차 복원 PASS; 최종 목록 두 시험, 중복 표시 없음 |
| 공부시간 보존 | 두 시험 모두 ‘공부시간에 포함’ OFF로 검수. 기존 기록 수정·삭제 없음; 원장 전체 DB 비교를 수행한 것은 아님 |
| 통합 알림센터 | 최초 진입 공지 직접 노출 PASS. 나의 알림 정상0건·무한로딩/오류없음 PASS. 실제 읽음 대상이 없어 읽음 쓰기는 NOT_TESTED |
| 배지 | 현 QA 홈에 배지 진입 없음; 기존 release flag 및 운영 엔진 OFF 범위와 구분. 실기기 획득/ACK NOT_TESTED |
| 잔여 | 고3 영어/한국사 절대평가, D추정(현재운영D0), 계정전환, 네트워크실패, 무료2 안내창, 배지 활성 후 흐름 NOT_TESTED |

검수 계정의 성적2건은 사용자 승인된 정상 앱 제출로 생성했다. 임의 삭제하지 않았다. DB schema/정책·잔액·배지 지급·ACK전환·운영배포 변경0. 실제 UI 저장·복원 검증이며 DB 관리자 SELECT를 이번 검증에 추가하지 않았다.

증거: [고1 결과](assets/student-activation-20261130/android-g1-result-20261207.png), [고2 결과](assets/student-activation-20261130/android-g2-result-20261207.png), [재실행 후 두 성적](assets/student-activation-20261130/android-restored-20261207.png), [공지 직접노출](assets/student-activation-20261130/android-notifications-20261207.png), [개인 알림0건](assets/student-activation-20261130/android-notifications-empty-20261207.png).


### 2026-12-07 — Owner iPhone QA: 시간 설정·성적 이동 및 LAB 간소화

Owner가 고1 통합사회 선택 후 시간 preset이 국어로 남는 문제와 결과 화면의 성적 기록 버튼 무반응을 보고했다. 기존 Android 소수 채점/저장/재실행 PASS를 취소하지 않으며, 이번 UI 오류를 별도 회귀 범위로 관리한다.

- 원인/수정: `choosePaper`는 채점 데이터·제목만 바꾸고 시간 preset을 갱신하지 않았다. 기존 Registry 과목 group으로 국어80/수학100/영어70/한국사30/탐구30분을 선택하며, FormField도 갱신한다. 통합사회·통합과학은 기존 탐구 preset 사용. 과목명으로 등급 정책을 결정하지 않는다.
- 결과 화면은 root Navigator에 올려졌는데 버튼은 뒤쪽 LAB branch에 push했다. root 결과 overlay를 닫은 뒤 `/lab/scores`로 이동한다. 저장/재제출 로직은 변경하지 않는다.
- Owner UX: LAB 순서 논술 → 수능 → 내신. 수능의 이용 가능 뱃지 제거, 내신 준비 중 유지. 논술 시작 CTA 글자·여백 축소(48dp 터치 유지), 웹 버튼 제거, “논술 LAB은 웹페이지에서 보면 더 편해요.” 안내.
- 실제 자동 테스트: LAB/UI31, 과목별 실제시간·root overlay 이동3, 성적 조회/격리16 = 50 PASS. Analyze PASS. 전체 Flutter 검증으로 확대하지 않는다.
- 운영 DB·등급 정책·기존 성적·사용자 기록·배지/삭제ACK·스토어 변경 없음. 데이터 계층 변경이 없는 UI/탐색 수정이다.
- 별도 QA `com.legendstudy.app.app90qa` 1.0.8(90) 수정 빌드/설치와 Owner 재확인은 아래 최신 증거를 따른다. 운영 앱 및 APP89 산출물을 보존한다.

이번 잔여 QA의 근거 확인: 2026년6월 고1 통합사회 원본 `legendstudy.com/1707` 등급표의 8등급 하한9.5, 고2 통합과학 `legendstudy.com/1709` 하한6.5. 원점수·표준점수의 9등급 구간을 직접 확인했다. 기존 4.5/50 및5/50은 C 예상9등급과 일치하며 절대평가로 바꾸지 않는다. 2025년9월 고3 수학 `legendstudy.com/1686` 원본은 표준점수만 있고 확통/미적/기하 원점수 칸이 '-'이다. 표준점수를 원점수로 대입하지 않는다. E18 해결 완료로 집계하지 않는다.

Android 고3 영어 2026년6월(2027학년도6월모의평가) Q1~10 정답·나머지빈답으로20/100·8등급을 실기기 확인했다. 공부시간합산OFF. 19점 경계/한국사/계정전환/운영앱 업데이트 보존은 아직 해당 실기기 PASS가 아니다. iOS Owner의 시간/이동 오류 보고는 채점·복원 전수 PASS를 의미하지 않는다.


수정본 검증 업데이트: 구현 `b6a3afb3`, iOS release build60.5초/Android release APK58.0초 PASS. 별도 QA 번들1.0.8(90)를 양 기기에 데이터 유지 업데이트했다. iPhone12ProMax 원격 설치·실행 성공 후 Owner가 “정상작동”으로 **통합사회 선택→탐구30분**, **기존 시험 결과→수능 LAB 성적 목록** 두 항목을 직접 확인했다(OWNER_CONFIRMED/PASS). 계정전환·운영앱 업데이트·배지 활성화 검증까지 확대하지 않는다. Android 기존20점 영어 결과와 소수 결과는 보존하며 수정 후 잔여 경계 검수는 별도 진행한다. 운영 앱 배포/스토어 제출0.


### 2026-12-07 — 잔여 절대평가 및 저장·복원 QA

APP90 QA 1.0.8(90), Android Galaxy S8 실제 검수. 이전 PASS(고1/고2 소수)를 반복하지 않고 고3 경계를 추가했다. 모든 신규 응시는 공부시간 합산 OFF. 검수 계정의 새 응시 성적만 정상 앱 제출로 저장했고 기존 성적/공부시간/이용권은 수정하지 않았다.

| 시험 | 답안 (나머지 빈답) | 실제 결과 | 상태 |
|---|---|---|---|
| 2026년6월 시행 2027학년도6월모의평가 영어 | Q1~10 정답(기존 검수) |20/100·8등급 | 기존PASS 유지 |
| 같은 영어 새회차 | Q1=2,Q2=1,Q3=3,Q4=5,Q5=3,Q6=1,Q7=1,Q8=4,Q11=4 |19/100·9등급,9정답36빈답 | PASS |
| 같은 모의평가 한국사 | Q1=2,Q2=5,Q3=2,Q5=4 |10/50·7등급 | PASS |
| 같은 한국사 새회차 | Q1=2,Q2=5,Q3=2,Q4=1 |9/50·8등급 | PASS |

‘예상’ 접두사 없이 절대등급 표시. QA 앱 force-stop→재실행→수능LAB에서 **영어20점1회차/19점2회차, 한국사10점1회차/9점2회차**가 별도로 조회됨. 실제 서버저장/복원/재응시회차 PASS이며 단순UI이동 확인과 구분한다. [영어19](assets/student-activation-20261130/android-english19-20261207.png) · [한국사10](assets/student-activation-20261130/android-history10-20261207.png) · [한국사9](assets/student-activation-20261130/android-history9-20261207.png) · [재실행4결과](assets/student-activation-20261130/android-absolute-restored-20261207.png).

iPhone: Owner에게 기존고1통합사회4.5/50·예상9등급의LAB표시 및 완전종료/재실행 복원을 요청했고, “앱 다시 실행해도 데이터는 남아 있음” 응답. 해당 기존성적 저장·복원 **OWNER_CONFIRMED/PASS**. 이번에iOS새답안 제출을 다시 실행한 것은 아니며, 고3절대경계/계정전환을 PASS로 확대하지 않는다.

E18: [EBS 2025-09-03 원문](https://about.ebs.co.kr/board/bbs?boardId=31&boardTypeId=1&cmd=view&postId=30004428752)에서2026학년도9월모평 선택별원점수1~3등급 확인: 확통85/81/71, 미적81/78/68, 기하84/80/70(당일20시 예상치). 기존닷컴자료의원점수'-'와구분하여 출처일시보존. 4~8등급 경계 미확보이므로 완성된C곡선으로 운영연결하지 않음. 다른연도 또는UNION사설시험 결과를 섞지 않는다. **914/932, E18 유지**, 자료부재가아닌부분근거확보3으로정리. D엄격모델 후보0, pooled후보3은historical publication vintage/실학생일치 검증미완료이므로운영D0유지.

운영 버전 업데이트 호환성: 별도bundle+개발서명 QA의데이터유지 설치와 공식com.legendstudy.app의Store업데이트는 다르다. 후자는 **NOT_TESTED**이며 동일bundle/배포서명의최종후보 및실제기존설치본 업데이트 검수가 필요하다. 기존APP89·운영설치본보존. 현재출시후보1.0.8(90)는QA후보이며신규Store번호/제출확정아님.

Owner 최신UI추가지시: 기존LAB수정CLOSED이후 논술·수능·내신 배너통일 요청을 좁은후속으로반영. 논술전용FilledButton제거, 세카드같은ListTile/최소104dp/좌측아이콘/우측chevron, 카드전체내부진입. 큰글씨는내용높이에맞춰확장하여잘리지않음. 기존웹안내유지·외부버튼없음. 관련LAB/논술진입35PASS(전체Flutter결과와구분), 정적분석/빌드/기기최신증거는후속기록.


카드통일 최종검증: Analyze PASS, iOS QA build60.1초/Android47.7초 PASS, 양기기별도QA업데이트·실행성공. Android실제접근성bounds의세ListTile 높이 모두312px(3x=104dp), 큰논술버튼없음·공통화살표진입·웹안내유지 확인. [실제Android화면](assets/student-activation-20261130/android-lab-unified-20261207.png). iPhone최신카드외관Owner확인은NOT_TESTED이며, 그전버전의성적복원OwnerPASS와분리한다. 계정2 직접로그인을 요청했고 응답전계정전환QA는NOT_TESTED. 운영기존앱업데이트·E18전등급근거·배지활성화후검수는남은출시차단/승인사항이다.


### 2026-12-08 E18 추가 근거 및 잔여 QA

수학3의 추가 [전체1–8등급 표 후보](https://jwmath.tistory.com/666)를 확인했다. 2025-09-03 시행2026학년도임을 원문과 대조: 확통86/81/71/58/43/25/17/13, 미적83/78/68/54/39/21/13/10, 기하85/80/70/57/42/23/16/12. 단, 원출처·산출/수정 시점 및 하위경계 독립 확인이 남았다. 게시자의 “확정” 표현을 KICE 공식 원점수로 전환하지 않는다. [EBS 역대조회](https://www.ebsi.co.kr/ebs/xip/xipa/retrievePastGrdCutWrongAnswerRate.ebs)는 공개 접속 WAF 차단으로 실제 하위경계 확인불가, 우회하지 않았다. 기존당일20시1–3등급과 섞지 않는다. source_audit_final/math_202509_followup_20261208.json에 후보를 보존, 운영 추가연결0·914/932/E18 유지.

양실기기 설치 앱 확인: iPhone12ProMax 및 AndroidSM-G950N 모두 별도 `com.legendstudy.app.app90qa` 1.0.8(90). 운영 앱 업데이트 호환성과는 별개이다. 계정 전환은 실제 두 계정 로그인 완료 근거가 있어야 PASS이며 기존 단일계정 재실행 보존결과를 확대하지 않는다. 배지 OFF 설치 후 실제획득·알림·신규확인ACK는 활성화 전 NOT_TESTED다.

Android 잔여계정검수(2026-12-08): Owner가QA1→QA2로직접로그인, 설정이메일QA2확인. QA2수능LAB정상빈목록, 서버QA1=6/QA2=0과일치. 별도QA앱force-stop→재실행→LAB재진입후에도빈목록·조회오류0·QA1성적노출0. [실제재실행화면](assets/student-activation-20261130/android-account2-restored-20261208.png). **A→B 및B재실행PASS**, B→A는Owner재로그인확인대기. 기존QA2잔액3개는과거이력그대로표시하며무료2신규가입정책오류로오인하지않는다. 가입/지급/원장수정0.


### 2026-12-08 LAB 설명 복원 및 계정 복귀 검수

Owner가 설명 삭제를 지적하여 카드 통일의 범위를 정정했다. 논술에는 대학별 평가 기준·답안 점검/고쳐쓰기 설명과 긴 답안/상세 결과는 웹에서 편리하다는 안내를 복원했다. 수능에는 영역별 강점/보완점 및 모의고사·수능 학습 저장소, 내신에는 관심 대학 기준 강점/보완점 및 학습 저장소를 표시한다. 내신 준비중/최하단 순서, 기존 내부 진입을 유지한다. 큰 파란 버튼·외부 웹 링크 버튼은 추가하지 않았다. 공통 카드의 고정 최소높이를 제거하고 제목/설명/보조설명을 같은 구성으로 배치했다.

구현149bb773 및 후속 unused import 정리. 관련 Flutter13PASS, 두 구현파일 analyze PASS, Android debug/iOS release QA 빌드 PASS. 별도QA com.legendstudy.app.app90qa 1.0.8(90)에 삭제 없이 설치·실행했다. Android 실제 세 카드 설명/준비중 표시·잘림 없음 확인([화면](assets/student-activation-20261130/android-lab-purpose-20261208.png)). iPhone 설치/실행 PASS, 새 설명의 Owner 시각 검수 NOT_TESTED. 최초 빌드는 pubspec 기본88이어서 Android downgrade 거절·데이터변경 없음; 90 명시 재빌드로 해결했다. iOS 최초 서명 완료 전 설치 실패도 순차 서명/설치로 해결했다. 운영앱/APP89/Store 변경0.

Owner가 legendstudy1로 재로그인한 후 기존6건 모두 실제 화면 확인: 한국사9/10점, 영어19/20점, 고2통합과학5점, 고1통합사회4.5점. [복귀화면 하단](assets/student-activation-20261130/android-account1-restored-20261208.png). **A→B→A 계정격리 PASS**. 기존QA2는0건, QA1은6건; 이번 검사에서 신규 성적 생성/삭제 없음. 공식 운영앱의 Store 업데이트 호환성으로 확대하지 않는다.


2026-12-08 Owner가iPhone LAB세카드문구에“잘 보여”확인: 새설명시각검수OWNER_CONFIRMED/PASS. Android계정격리A→B→A기존PASS보존. iPhone계정전환질문은Owner가중복검수를원하지않아추가요청중단; iPhone별도격리를수행했다고확대하지않고NOT_TESTED유지. 새성적제출/기존성적수정0.

## APP92 수능 LAB 결과와 오답 복습

2026-12-15 [통합 후보 284021de](https://github.com/LC3808/legendstudy-app/commit/284021de62b0a64b6df5af865d8dbe04222d8e7a). Owner 실기기 IMG_9677~9683 기준. 회원 저장 결과와 비회원 연습 결과에서 원점수·등급을 나란히 강조하고 정답·오답·미응답 다음에 기본 접힘 등급컷을 둔다. 기준 점수와 범위만 렌더링한다. 원본 출처·URL·검증 메모와 계산식은 보존한다. 답안 확인 아래 오답노트 확인은 기존 플래그와 응시 필터를 유지한다. 답안은 한 번의 열 제목과 문항별 상태 텍스트·내 답·정답·배점으로 표시한다.

오답 목록·필터·상세는 학교급 시험의 시행 연도와 평가원 모의평가의 학년도를 구분한다. 카탈로그 조회 실패 시 결과·답안·학습 기록과 같은 시험명 정리 함수를 사용한다. 과목은 저장된 값을 유지한다. 자료 검색·상세는 그대로 둔다. [무료 원본 PDF 경로와 검증 범위](task03-mixed-scoring-20261111.md#app92-수능-lab-결과와-오답-복습).

Flutter 검수용 합성 응시 기록. 실제 학생 계정·운영 성적을 사용하지 않았다.

- 360dp [결과](assets/task03-result-ux/app92-360-score.png) · [등급컷](assets/task03-result-ux/app92-360-expanded.png) · [통합사회](assets/task03-result-ux/app92-360-decimal.png) · [답안](assets/task03-result-ux/app92-360-answers.png) · [오답](assets/task03-result-ux/app92-360-03-main.png) · [상세](assets/task03-result-ux/app92-360-07-detail.png)
- 390dp [결과](assets/task03-result-ux/app92-390-score.png) · [등급컷](assets/task03-result-ux/app92-390-expanded.png) · [통합사회](assets/task03-result-ux/app92-390-decimal.png) · [답안](assets/task03-result-ux/app92-390-answers.png) · [오답](assets/task03-result-ux/app92-390-03-main.png) · [상세](assets/task03-result-ux/app92-390-07-detail.png)

## APP92 답안에서 오답 상세로

2026-12-15 [후보 31cc93b1](https://github.com/LC3808/legendstudy-app/commit/31cc93b1825b799ccac9754621410a361f1403da) · [원본 연결 범위](task03-mixed-scoring-20261111.md#app92-원본-문항-연결-확대). IMG_9685의 반복 카드 대신 기존 표에 이번 응시 요약·전체/오답/미응답 필터를 붙였다. 문항 번호를 유지하고 회원 오답·미응답에만 무료 오답노트 버튼을 둔다. 기본 글꼴에서 첫 화면에 완전한 행 약 9~10개. 320dp 큰 글자에서 등급컷 넘침도 수정했다.

기존 list_own_wrong_notes를 응시로 한정해 계정·시험(저장 시)·정답키 버전·과목·선택 유형·원래 번호·해당 응시 답을 대조한다. RPC가 별도 문항 UUID를 주지 않아 키와 번호로 문항을 식별한다. 숨김·삭제·불일치 시 다른 응시로 대체하지 않는다. 조회만으로 기록을 쓰지 않는다. 복습 완료 후 필터와 35번 위치 및 채점 결과 유지를 확인했다.

Flutter 합성 응시 45문항(정답 4, 오답 40, 미응답 1). 실제 학생 답안 미사용.

- 360dp [전체](assets/task03-result-ux/app92-link-360-all.png) · [오답](assets/task03-result-ux/app92-link-360-wrong.png) · [미응답](assets/task03-result-ux/app92-link-360-blank.png) · [35번 상세](assets/task03-result-ux/app92-link-360-detail.png) · [복습 후 복귀](assets/task03-result-ux/app92-link-360-return.png)
- 390dp [전체](assets/task03-result-ux/app92-link-390-all.png) · [오답](assets/task03-result-ux/app92-link-390-wrong.png) · [미응답](assets/task03-result-ux/app92-link-390-blank.png) · [35번 상세](assets/task03-result-ux/app92-link-390-detail.png) · [복습 후 복귀](assets/task03-result-ux/app92-link-390-return.png)

## APP93 수능 LAB 통합

[직접 입력·등급 우선순위·자동채점 회차 보존·운영 절차](suneung-lab-manual-score-input-ui-2026-12-16.md) · 2026-12-16 PARTIAL.

## 6개년 20261218

초기 적용 이력 PARTIAL. [운영 적용 소스와 동결 근거](https://github.com/LC3808/legendstudy-app/tree/9ab4b2fd1559e08dae935a56ebdb427843c4ab19/data/six_year) · [시험별](https://github.com/LC3808/legendstudy-app/blob/9ab4b2fd1559e08dae935a56ebdb427843c4ab19/data/six_year/exams.csv) · [과목별 및 결측](https://github.com/LC3808/legendstudy-app/blob/9ab4b2fd1559e08dae935a56ebdb427843c4ab19/data/six_year/coverage.csv).

EBSi 공개 시행·과목 목록을 Registry와 대조했다. 시행년별 고1·고2 각 4회, 고3 7회로 총 90회. 2022년 8월→9월, 2023년 5월→4월·12월→11월은 시행월과 회차월 분리. 수능 학년도는 시행년+1. 시험별 국수 선택을 묶으면 1787과목, 국수 선택 210개를 풀면 1913조합이다. 운영 과목 ID 1883개, 기존 짝수형 35개 포함 시험지 유형 1948개. [홀수형 기준](decisions.md#수능-시험지-20261218) 채점/등급은 2021부터 순서대로 327/320, 327/319, 327/317, 327/322, 327/321, 278/271. 원점수 경계 미완 43개(최근 18개 포함)는 표준점수 대입 없이 보류. 2025년 9월 고3 수학 세 선택은 종로학원도 8등급 값이 없다.

운영 APPLIED. 기존 1148조합 재사용. 과목 연결 258개 추가, EBSi 문항표 765개 19230문항(단답 540, 모두정답 3)과 정책 781개 + 8등급 경계 0점 명시 3개. 0점 결측 대체 없음. 절대 207, 외부 예상 577(EBSi·종로). 공통문항·순번·범위·만점 검사, 기존 mixed-v2 사용, 새 소수 배점 없음. 기존 소수 채점 유지. 각 원본의 독립 PDF 재대조는 NOT_TESTED. build.py는 동결된 prepared/pol/refs에서 dry·apply·zero·withdraw SQL 재생성. 운영 재실행 금지. 중단 시 withdraw로 추가 키·정책만 회수하고 응시 원장은 유지. report.py는 사후 final.json과 대조한다.

APP93 공개 REST 20페이지·과목 48묶음 전부 확인. 2000유형 도달 전 앱 페이지 상한 개선 필요. 운영 smoke.sql QA 역할 53개 만점·재시도·상세·저장·목록과 짝수형 직접 1개 PASS 후 ROLLBACK. 사후 응시40·답안1205·Snapshot10·직접0·공부146·활성내신0. 실기기 E2E 미검증. 오답 콘텐츠·결제·APP94 변경 없음.

### 후속 등급 보완 20261218

[자체 원본 우선 결정](decisions.md#등급컷-조사-20261218) · [43개별 누락 경계·게시물·첨부·대조처](https://github.com/LC3808/legendstudy-app/blob/732eecd5dfca9fe310bc767c4dc193a6b59453bc/data/six_year/recovery/audit.csv) · [검증 소스](https://github.com/LC3808/legendstudy-app/tree/732eecd5dfca9fe310bc767c4dc193a6b59453bc/data/six_year/recovery). 게시물 22개 이미지 415개(썸네일 포함), 첨부명 964개 목록화. 자체 원점수표 6건 채택(평가원 대조 3 포함), 표준점수 충돌 6건은 배제. 직탐 표 부재 19, 등급 행 미수록 9, 상위 경계 중복 6, 충돌 6, 수학 공란 3. 미배정 등급은 같은 경계로 건너뛴다. 나머지 경계를 임의 보간하지 않는다.

[2025년 9월 수학](https://legendstudy.com/1686) 선택별 문제·해설 PDF 6개에 등급표 없음. 종로도 8등급 공란, 평가원 표준 70은 원점수가 아님. [크럭스 N2509](https://orbi.kr/00074869045) III-2와 IV-3~5 대조 후 원점수 최저와 다음 등급 최고+1로 범위 제공. 3건 APPLIED, APP93 제출·조회 RPC 예상 범위 PASS 후 QA ROLLBACK.

DONE. generate.py --smoke 만점·재시도·조회 PASS 후 ROLLBACK. Owner 추가 승인 후 검증본과 동일한 SQL로 40건 신규 등록 APPLIED. postflight.sql 공개·채점·유효 40/40. 재실행 금지. 필요 시 insert.sql의 six-year-ties-v1 한정 회수문 사용. 보완분 43건 전부 외부 예상 C.

[최종 과목별](https://github.com/LC3808/legendstudy-app/blob/5fdbbe0690d46ab05968974ae9c5416217b1ad5a/data/six_year/coverage.csv) · [시험별](https://github.com/LC3808/legendstudy-app/blob/5fdbbe0690d46ab05968974ae9c5416217b1ad5a/data/six_year/exams.csv). 운영 v3 채점키 1948개 대조. 기존 짝수형 35개 보존·분모 제외. 90회 채점 및 등급 각 1913/1913, 2021~2025 각 327개, 2026년 278개. 최초 대비 조사 대상 43개만 tier 변경. 미완료 0.

APP93 74326bb0 scoring_repository.dart의 submit_mock_attempt 및 list_own_mock_results 경로로 verify43.sql 운영 authenticated QA 실행. 보완 43개 모두 부분 응답 원점수, 예상 구분, 등급 상하한 일치. QA ROLLBACK 후 응시 40·답안 1205·Snapshot 10 유지. 실기기 화면 NOT_TESTED. 신규 빌드 없음.

## 과거 시험 20261223

PARTIAL. [연도·학년 집계와 시험·과목별 증거](https://github.com/LC3808/legendstudy-app/tree/90d59c9c706ca34774cb523ff9993c957a4d2dba/data/historical) · registry.sql/csv는 운영 활성 시험과 과목 및 연결 키, papers.csv는 EBSi 시험·과목 코드, legacy.csv는 과거 수능·모평 보조 출처, raw_candidates.csv는 원점수 후보. summary.csv에서 2000~2020 각 학년의 0은 해당 출처에서 확보하지 못했다는 뜻이다. 실제 시행 전체 분모 UNKNOWN. Registry 묶음 과목과 선택과목별 원자료는 서로 더해 지원율을 계산할 수 없다.

|시행|Registry 회/과목|EBSi 회/자료/정답/배점|보조 회/자료/정답/배점|원점수표 후보|신규 공개 채점/등급|
|---|---|---|---|---|---|
|2016~20|75/1277|74/1689/1688/1688|—|1587|0/0|
|2011~15|74/1416|63/1495/1316/1316|2/96/96/96|1117|0/0|
|2006~10|60/965|—|15/718/716/718|0|0/0|
|2000~05|0/0|—|12/371/343/354|0|0/0|

운영 Registry 209회·3658과목에 연결된 과거 정답키 버전과 현행 등급컷 0. 기존 2021~26 [90회 1913조합](#6개년-20261218) 보존. 6개년 fetch.py 및 cuts/collect.py 경로 재사용, EBSi 2010 이전 해당 목록 0. 보조 자료는 [2001학년도 사례](https://koreancsat.com/exam/2001-math-ja/) 등이며 시행일과 학년도 별도. 2000년 11월 시행은 2001학년도, [2002학년도 9등급 도입](https://www.mk.co.kr/news/all/2481218) 이전이라 해당 수능에 9등급 생성 금지. 다른 시험의 등급제 미적용 여부는 개별 확인 필요. 수리 가·나와 소수 배점, 복수 정답 원문 보존. 선택 묶음의 배점 합은 실제 만점으로 간주하지 않는다.

다음은 2016~20부터 원본 대조. EBSi 표 미추출 180건, 별도 보조 정답 30·배점 17건 미추출. 2017 고1 국어 5761482는 28문항 61점, 동일 답 반복 등 이상치 검수 필요. 시행월 지연·회차명, 홀수/공통 여부, 2017 시행 수능 전 영어 상대평가, 원점수표 조회연도·과목별 오매칭과 확정/예상 구분 검증 전 공개 금지. 2000~10 학평과 초기 모평 전수 목록·교육청 원본 미완. 2000년대 보조 출처에는 형 정보 불충분. 검증 후 공통 카탈로그·채점키 및 등급 정책을 각각 연결하고 APP/WEB 동일 계정 확인. 채점·오답·직접입력 기록 변경 0. 유료 AI 호출 0.

## 2015 20261223

최종 Owner 지시로 직전 2000+ 계획 종료. 2014 이전 자료·이력 보존, 추가 수집·검증 중단. 2015~20 시행분 [과목별 근거](https://github.com/LC3808/legendstudy-app/tree/ed83b645fd1e3af9cca62a8fa99d2ee2fbfb1d75/data/historical/verification.csv) · [EBSi 형별 목록](https://github.com/LC3808/legendstudy-app/tree/ed83b645fd1e3af9cca62a8fa99d2ee2fbfb1d75/data/historical/catalog.csv) · [2015~26 과목별](https://github.com/LC3808/legendstudy-app/tree/ed83b645fd1e3af9cca62a8fa99d2ee2fbfb1d75/data/historical/coverage.csv) · [연도·학년·시험별 분모와 집계](https://github.com/LC3808/legendstudy-app/tree/ed83b645fd1e3af9cca62a8fa99d2ee2fbfb1d75/data/historical/totals.csv). exam은 출처 코드, date는 시행일 기준, 회차명과 학년도는 별도. 자료 내 answers/points는 과목별 문항 수, totals에서는 조합 수. 신규는 격리 검증 후보, live만 운영 공개.

|시행|시험|대상|정답|배점|검증·채점 가능|확정|예상|원점수만|채점 보류|운영|
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|2015~20|90|2039|2039|2039|2039|155|1741|143|0|0|
|2021~26|90|1913|1913|1913|1913|394|1519|0|0|1913|
|전체|180|3952|3952|3952|3952|549|3260|143|0|1913|

기준 분모는 EBSi 기출 목록과 Registry 대조 범위. EBSi previousPaperListAjax 146페이지의 2069개 ID에서 수능 짝수형 30은 직접입력용으로 유지, 자동채점 홀수 30·공통 2009. 이전 추출 5761482(국어 28문항), 5122602·5122603(동일 답 반복)은 현행 목록 밖이며 원자료 보존. 전 기관의 별도 미등재 시험까지 보장하지 않음. 2021~26은 [기존 검증](https://github.com/LC3808/legendstudy-app/tree/5d29a6e0beea30ecd352eb0a15bd9b734b6a70c8/data/six_year)과 운영 키·정책·참조표 대조. v3 현행 1948 중 짝수 35 보존, 2015~20 운영 0. 정책 A 388과 확정 절대평가 참조 6, 나머지 예상(기존 D 3 포함). 기존 채점·등급·성적·오답 변경 0.

2015~20 정답·배점 49975문항. 1444 기존 과목 연결, 묶음과 구분한 595 신규 과목 후보. 국어·수학 A/B와 가·나 원명 유지. 2015 직탐 ①② 각 20문항 50점 검증. 학평 1313은 EBSi 문항표 또는 원본 PDF·구조 검사, 평가원·수능 726은 [보조 출처](https://koreancsat.com/)와 답·배점 일치. 2020 3월 고3 18개 추가. pdf_evidence.csv의 12개는 직탐 10개와 2016 9월 스페인어Ⅰ 문항표 어긋남, 2018 6월 고2 국어 42번 배점 0 오류를 정답표·해설 및 문제지 배점 표시로 보완. 복수 정답 2건과 전원 정답 2건 포함. [2017 11월](https://www.kyeonggi.com/article/201711290956677), 2020년 [6월](https://www.knnews.co.kr/news/bodoarticle.php?gubun=&idxno=1110274)·[9월](https://www.knnews.co.kr/news/articleView.php?gubun=life&idxno=1333911) 분산 시행 반영. 2020년 4월 학평 5/21, 2021학년도 수능 2020년 12/3. 운영 시험 날짜 필드는 덮어쓰지 않음.

[절대평가 경계](https://www.moe.go.kr/upload/brochureBoard/1/2016/12/1482217319111_334195690741060.pdf)와 회차 EBSi 8개 원점수 일치 시만 고정 기준. 영어 고3 2017 시행 전 상대평가 구분. 상대 원점수표는 C 예상. 표준점수 환산 없음. 미지원 143은 완전한 원점수표 없음 96, 경계 재확인 4, 사회·과학 합본 2, [2020년 3월 원격](https://www.imaeil.com/page/view/2020042216125461165) 41(전국 공동 처리 부재, EBSi 4/24 기준일, 지역별 고1·2 4/27 등 차이). 가상 등급 없음.

[ed83b645](https://github.com/LC3808/legendstudy-app/tree/ed83b645fd1e3af9cca62a8fa99d2ee2fbfb1d75/data/historical) PARTIAL. schema.sql 읽기 전용 추출과 축소한 주변 테이블로 PG17 test_backend.py PASS. 기존 v3·mixed-v2·mock_grade_policies 사용. 전체 키 만점·빈답·복수정답·중복·철회, 직접 입력 352건(짝수 22, 0/미입력·학생 등급 우선·저장·조회·철회 후 보존) PASS. 일부 구과목은 기존 분류상 기타로 보일 수 있어 기기 확인 필요. APP95 v3 3987행 모의 응답 PASS. WEB d492001 catalog 함수 모의 응답 8페이지→180회 3952개, 학년도 우선 표시 유지. 실제 계정 교차 저장·오답노트·등급 표시·신규 연도 UI NOT_TESTED. 기존 WEB 배포 유지.

운영 APPROVAL_PENDING / DEPLOYMENT_PENDING. APP93·94는 100행×20 상한 때문에 데이터만 추가하면 기존 목록도 실패 가능. APP95는 100페이지. 구버전 보호 또는 전환 확인 전 실행 금지. Owner 승인 후 data/historical에서 python3 render.py trial 출력 전체를 검증 DB에서 실행(rollback). 운영 직전 현행 키·중복·권한·구버전 확인 후 동일 세션에서 SET legendstudy.legacy_catalog_ready='yes' 후 python3 render.py apply 출력 실행. postcheck.sql 합계 90회·2039키·A155·C1741, 기존 1913 유지 확인. 장애 시 동일 커밋 python3 render.py withdraw 출력 실행 후 신규 공개 0 확인. 키·정책 철회만 수행, 과목과 사용자 기록 삭제 없음. 템플릿 install.sql 직접 실행 금지.

## 카탈로그 v4 20261223

[APP 저장소 450da223](https://github.com/LC3808/legendstudy-app/tree/450da2231351396a3ec69920fdd0a4d4e6015cf2/data/historical) · [WEB fa96a06](https://github.com/LC3808/legendstudy-lab/commit/fa96a06d2349a117a1085e60e0dd373a858d2923) codex/expanded-catalog-20261223. APP93·94는 명시적 버전 헤더 없이 100행씩 20번 조회한다. 2000행이면 끝을 확인하기 전에 실패한다. APP95 초기본도 같은 v3를 사용했다. 최종 351d08d1은 성적·직접 입력 목록 및 오답 시험지 조회를 v4로 전환했다. WEB도 기존 500행 단위 catalog만 v4로 변경했다. WEB 공개 d492001 유지.

v4는 기존 v3와 동일한 테이블·열·권한 검사(security_invoker)를 사용한다. v1·v3에는 신규 90개 시험 ID의 채점키만 조인하지 않는다. 기존 timer_only와 기존 시험·짝수형은 유지한다. 동일 save_own_manual_scores 내부 조회만 v4로 바꾼다. 별도 채점기·플랫폼별 데이터 없음. 강제 업데이트 불필요. 이후 신규 시행 시험이 추가될 때도 구버전은 2000행 미만인지 반드시 재확인한다.

운영 읽기 결과 v1 1925, v3 1948(자동 1913), v4 미설치. PG17 운영 DDL과 같은 규모의 합성 기존 키로 검증. 적용 전·후·철회 v1 1925 및 v3 1948 전 행 동일, v4 1948 → 3987 → 1948, 자동 1913 → 3952 → 1913 PASS. 정의 변경, 기준 행수 불일치, 중복, 기존 결과 변경 시 중단. 직접 입력 344건(짝수 22)·철회 후 보존 PASS. Flutter 27, WEB Vitest 10 PASS. 실제 WEB catalog 함수 모의 응답 8페이지·180회·3952개 PASS. 운영 계정 APP↔WEB 성적·오답 조회와 구버전 휴대폰은 NOT_TESTED.

### 등급 보완 결과

[143건별 조회 근거](https://github.com/LC3808/legendstudy-app/blob/450da223/data/historical/gap_review.csv) · [연도·학년·시험 집계](https://github.com/LC3808/legendstudy-app/blob/450da223/data/historical/totals.csv) · [과목별 상태](https://github.com/LC3808/legendstudy-app/blob/450da223/data/historical/coverage.csv). 3809개 기존 기준 유지. 원격 제외 102개만 EBSi 과목 코드로 재조회. 26개는 회차별 EBSi 표에서 과목명·경계 대조(2015 고2 단일 국어 및 [수학 A=나·B=가](https://www.namuacademy.com/bbs/board.php?bo_table=4004&wr_id=13), 고1 도덕·생활과 윤리, 2016년 3월 한국사, 2018년 3월 통합사회·통합과학, 2020년 5월 정치와 법). [2015년 고1 영어](https://www.namuacademy.com/bbs/board.php?bo_table=4003&device=mobile&wr_id=20) 3·6·9월은 보조 원점수표. 모두 C 예상으로만 추가. 2015년 18, 2016년 5, 2017년 3, 2018년 2, 2020년 1.

|시행|시험|채점|확정|예상|원점수만|운영 채점|
|---|---:|---:|---:|---:|---:|---:|
|2015~20|90|2039|155|1770|114|2039|
|2021~26|90|1913|394|1519|0|1913|
|전체|180|3952|549|3289|114|3952|

원점수만 114 중 [2020년 3월 원격](https://www.imaeil.com/page/view/2020042216125461165) 41개는 전국 공동 성적 처리 비대상. 나머지 73개는 1~8등급 표 누락·빈칸 62, 1등급 0점 역전 3, 8등급 0점으로 9등급과 중복 6, 50점씩 두 영역이 하나의 100점 시험지인 합본 2. 0점 보정·등급 임의 채움 없이 조사 종료. 시험 체계·공개 형 정책 유지.

### 승인 후 적용 순서

1. 운영 전 승인 필수. data/historical의 python3 render.py catalog 출력 전체를 먼저 실행한다. 원본 템플릿 직접 실행 금지. catalog_check.sql로 v1/v3/v4/자동 1925/1948/1948/1913 및 권한 확인. REST 스키마 반영과 APP93·94 목록 확인 전 데이터 적용 금지. v4 설치만으로 과거 채점 공개 없음.
2. APP95·WEB은 v4가 필요하다. WEB 승인 후 fa96a06 배포. python3 render.py trial 출력은 검증 DB에서 rollback. 구버전과 v4 검증 후 별도 데이터 승인 시 동일 DB 세션에서 SET legendstudy.legacy_catalog_ready='yes' 후 python3 render.py apply 출력 실행. catalog_check.sql 1925/1948/3987/3952 및 postcheck.sql 90회·2039키·A155·C1770 확인.
3. 문제 시 동일 커밋 python3 render.py withdraw 출력 실행, catalog_check.sql 초기 수치 복귀 확인. 데이터 삭제 없이 신규 키와 정책만 철회하고 v4는 기존 목록을 계속 제공한다. 실제 QA는 2015 A/B, 가·나형, 단답·복수·등급 없음·직접 입력·오답과 기존 시험 양방향 저장 확인. QA 생성분만 정리. 운영 쓰기 및 QA 기록 생성 0.

### 12/23 운영 결과

Owner 승인으로 450da223 패키지 v4 설치, 기존 계약 대조, trial ROLLBACK 및 PDF 반영 후 historical/apply.sql COMMIT. catalog_check·postcheck PASS. 기존 APP 호출과 동일하게 REST 100행 단위로 전체 조회. v1 1,925행과 v3 1,948행은 설치 전·설치 직후·신규 공개 후 값과 순서 모두 동일. v4는 1,948→3,987행, 짝수형 제외 자동채점 3,952개. 기존 1,913개 보존. 신규 2,039개 중 현재 정책 A 155, C 1,770, 원점수 114. 전체 등급 수는 앞서 검증한 기존 6개년 결과 포함. 등급 조사 종료.

운영 scoring_dispatch 읽기 전용 만점 표본 2015·2017·2020·2026년 10건 PASS. 객관식 및 단답형 포함. 정책 경계를 전달한 확정 3·예상 4는 1등급, 미지원 3은 등급 NULL. 저장 후 등급 파생 및 모바일 표시 검증은 별도.

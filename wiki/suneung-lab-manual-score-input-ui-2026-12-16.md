# APP93 수능 LAB 직접 입력과 통합 성적 기록

2026-12-16 · PARTIAL · 제품 후보 IMPLEMENTED · Flutter/격리 PostgreSQL TESTED · 운영 DEPLOYMENT_PENDING · 실기기 NOT_TESTED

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

## 검증 및 운영 순서

- Flutter 360·390 논리 픽셀에서 테스트 계정 대역과 예시 자료로 카드·필터·오답노트 진입·선택과목·92.5점·0점·등급 단독·일괄 전송·수정·삭제를 확인했다. 실제 키보드·기기·운영 저장은 검증하지 않았다.
- 신규 테스트 3건과 기존 성적 기록·내신 입시 UI 29건 통과. 기존 화면 스타일과 내신 검수 자료 누락을 수정했다. APP/WEB Analytics 계약 66개 이벤트·23개 매개변수 통과. 원본 Dart analyze lib test 통과. 긴 경로에서 Flutter 분석 서버 응답 파싱이 실패해 같은 소스를 짧은 임시 경로로 복사한 뒤 flutter analyze --no-pub lib test 통과.
- 기존 자동채점은 문항·답안에 연결되므로 독립적인 직접 입력 이력만 기존 계정 DB에 추가하는 후보를 준비했다. 운영에는 미적용이다. 격리 DB에서 저장·재시도·직접 등급 우선·확정·예상·근거 없음·정정·삭제·타 계정 접근 차단·탈퇴 정리·권한 회수를 확인했다.
- 제품 후보의 supabase/candidates/app93_manual_scores/에서 run_isolated.sh는 폐기용 PostgreSQL 전용이다. 운영 승인 후 Owner가 install.sql을 한 번 적용하고 verify.sql로 RLS true, direct_access false, 세 함수 모두 prosecdef true, anonymous false, member true를 확인한다. 장애 시 rollback.sql로 실행권만 회수하고 이력은 보존한다.
- 출시 전 운영 계정 저장·재조회와 양 OS 검수가 남았다. 제품 main 병합·정식 빌드·스토어 제출·출시는 진행하지 않았다.

## 제품 및 렌더링 증거

[제품 01d0c0dd](https://github.com/LC3808/legendstudy-app/tree/01d0c0dd) · [운영 후보 SQL과 검증](https://github.com/LC3808/legendstudy-app/tree/01d0c0dd/supabase/candidates/app93_manual_scores)

[메인 360](assets/app93-csat/app93-main-360.png) · [메인 390](assets/app93-csat/app93-main-390.png) · [입력 360](assets/app93-csat/app93-input-360.png) · [입력 390](assets/app93-csat/app93-input-390.png)

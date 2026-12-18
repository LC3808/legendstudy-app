# 작업03 — 5개년 확장·단답형·검수 계약

> 아래는 작업03 기준 이력이다. 현재 READY/검수 상태는 [작업03-A 후속](task03a-official-ready-20261111.md)을 우선한다.

2026-11-11. **PARTIAL: 코드·격리 검증 완료, 공식 전체 정답/배점·추가 등급컷 원본 검수 미완료.**
운영 DB/RPC/WEB 변경·앱 설치·스토어 제출0. 현재 iPhone APP71과 APP67 원본 보존.
이 문서는 [기존 커버리지 감사](task03-mock-five-year-audit-20261111.md)의 후속이다.
이전 객관식 계약은 [scoring v1](mock-exam-scoring-v1.md), 저장·재시도는
[scoring storage](day-8-scoring-storage-proposal.md)를 계속 사용한다.

## Owner 추가 결정과 범위

2022~2026학년도6·9월·수능15시험 + 기존2027학년도6·9월2시험 유지.
기존 객관식 엔진을 유지하면서 수학 단답형, 복수정답/정정, 문항별 배점 검증을 추가한다.
READY만 채점 제공; PARTIAL/NOT_READY는 비활성화한다. 없는 점수·영역은 추정하지 않는다.
오답노트는 데이터 계약 검토까지이며 UI/구독 구현은 제외한다.
학교 순위 화면은 Owner가 APP71 검수 완료로 회신했다. 그 UI는 이번 채점 작업에서 바꾸지 않는다.

## 실제 자료와 검수 현황

운영 읽기 감사: answer_key_versions0 / exam_questions0 / grade_cutoff_versions0,
참고 grade_cutoff_references2457행(11시험). **운영 실제 채점 가능0시험.**
17시험417개 활성 Registry 과목을 다시 대조했다. 이는 선택과목·홀짝형별 완전한 시험지 수가 아니다.
[과목별 검수표](../data/mock_expansion/task03/verification_coverage.json)에 417개 원본 ID를 보존했다.
현재 READY0 / PARTIAL1 / NOT_READY416. PARTIAL1은 2022수능 생명과학Ⅱ의 정정 근거만
확인한 상태이며, 그 과목 전체 정답/배점을 검수했다는 뜻이 아니다.
모든 과목의 답안·배점·선택과목 매핑 검수 완료는 false이며, 전체 시험의 채점은 비활성 상태다.

|학년도|시험 월|Registry 과목|첨부 링크|정답·해설 명칭 링크|기존 참고 등급컷 행|READY 시험|
|---|---:|---:|---:|---:|---:|---:|
|2022|6|26|47|21|0|0|
|2022|9|21|44|21|0|0|
|2022|11|26|47|21|0|0|
|2023|6|26|46|24|0|0|
|2023|9|26|47|24|0|0|
|2023|11|24|50|24|0|0|
|2024|6|26|47|24|216|0|
|2024|9|21|44|21|216|0|
|2024|11|24|50|24|216|0|
|2025|6|21|44|21|216|0|
|2025|9|26|47|21|216|0|
|2025|11|24|50|24|216|0|
|2026|6|21|43|21|216|0|
|2026|9|24|49|24|216|0|
|2026|11|24|49|24|216|0|
|2027|6|24|48|23|216|0|
|2027|9|33|67|33|297|0|

[17게시글 첨부 목록](../data/mock_expansion/task03/source_inventory_all.json)819개는 링크 확보이며
PDF 내용·공식 정답·배점 검수 완료 수가 아니다. 기존 PoliteFetcher/parser를 재사용했다.
2022/2023 영어 문제·해설 대표 PDF를 로컬 추출했으나 해설 제공자 자료만으로 KICE 공식
정답 대조 완료를 주장하지 않는다. 운영 자료나 학생 답안은 새로 생성하지 않았다.

2022수능 생명과학Ⅱ 정답 취소·재산출은 [평가원 공식 입장](https://www.korea.kr/news/policyNewsView.do?newsId=156486634),
20번 식별은 [국가법령정보센터 판결문](https://www.law.go.kr/LSW/precInfoP.do?precSeq=219611)으로 확인했다.
[정정 검수 목록](../data/mock_expansion/task03/correction_watchlist.json)에 이전5번 정답표 사용 금지를 기록.
해당 문항 배점·다른19문항·정정 후 등급컷은 아직 검수 대기다. 다른 시험의 정정 없음도 추정하지 않는다.

## 등급컷 추가 준비

2022·2023의6게시글에서 이미지121개 확보: 표114개, 표지6개, 동일 해시 중복1개(1487사회문화).
[검수 대기 후보](../data/grade_cutoffs/task03_pending/ocr_candidates.json)는 OCR로 읽힌909등급 행이다.
완성 등급컷 행 수가 아니다. 24표에 숫자·행 누락·Registry 매핑·정정 후 값 확인 등의 검토 표시가 있다.
모든 표 `PENDING / publishable=false / verified_at=null`, 신규 검수 완료 등급컷0행.
원점수/원점수 범위/표준점수/백분위를 개별 셀로 분리하고 원문 토큰·원본 해시/URL을 남겼다.
원본이 빈칸인 국어·수학 원점수나 없는9등급, 이미지에 없는 영어·한국사는 값을 채우지 않았다.
확정/추정이 아직 대조되지 않은 값은 unspecified이며 확정으로 승격하지 않는다.
[출처 해시](../data/grade_cutoffs/task03_pending/image_sources.json),
[오프라인 추출 도구](../tool/extract_task03_cutoff_candidates.py).
로컬 원본/Apple Vision OCR은 `.local/task03/assets`, `.local/task03/ocr`에 있다(미커밋).

APP `supportsGradeCutoff`와 시험 조회 하한은2022로 넓혔다. 기존 RPC가 반환한 공개 행만
표시하며 없음은 기존 빈 상태로 표시한다. 기존2024~2026 및2027 corpus를 수정하지 않았다.
조회용 references를 자동채점 minimum_scores로 복사하지 않는다. 표준점수/백분위를
원점수와 비교하거나 표준점수에서 원점수를 역산하지 않는다.

## 구현

- 기존 `scoreMcq5` 계산은 그대로 보존. `mixed-v2`만 타입별 정답을 처리한다.
- 객관식 학생 입력은 단일1~5, 공식 허용 정답은 복수 배열 지원.
- 단답형은 정수0~999, 빈칸null과0 구분, 음수·소수·문자·4자리 붙여넣기 거절.
  각 실제 시험의 허용 입력 범위는 공식 시험지와 다시 대조한 뒤 READY 처리한다.
- `all_credit=true`는 빈 답안에도 배점을 부여하되 실제 빈 답안 자체는 보존.
- 기존 타이머, 일시정지/마감, 로컬 직렬 저장, Guest/회원 제출/복구 흐름을 재사용.
  저장 실패 시 잘못된 숫자 표시를 복구한다. 시험 중 모델에는 정답을 넣지 않는다.
- 채점 결과에는 숫자/복수정답/전원정답을 타입에 맞게 표시한다.
- 기존100건 채점 목록 제한을 페이지 조회로 고침. 과목 메타데이터40개씩 조회,
  페이지 실패·중복·누락은 부분 목록으로 성공 처리하지 않는다(상한2000개는 명시적 실패).
- `READY/PARTIAL/NOT_READY` 캐시 왕복 보존. 새 계약은 READY만 답안 시작 허용.
  기존v1은 원래 publication verification guard를 유지한다.
- [SQL 후보](../supabase/candidates/task03_scoring_v2/README.md)는 추가 컬럼·분기 엔진·기존 RPC
  확장안이며 운영 미적용. 실제 시험 데이터/공개 SQL은 없다.

## 오답노트 확장 계약 검토

|정보|기존/후보 연결|제한|
|---|---|---|
|사용자·시도·시험|mock_exam_attempts.user_id/id/exam_subject_id → immutable answer_key_version → content_item_id|본인 RLS 유지, Guest는 로컬 기록|
|학년도·시험 종류|현재 Registry exams 연결|미래 notebook 출시 전 당시 academic_year/exam_type/elective/교육과정 snapshot 계약 추가 검토 필요|
|과목·선택과목·형|exam_subject_id + paper_variant + answer_key_version_id|변경 가능한 표시명 대신 검수된 ID/형을 기준으로 연결|
|문항|question_number + 새 question_id UUID|검수된 같은 문항은 정답 버전이 바뀌어도 ID 유지, legacy에 임의 backfill 없음|
|학생/공식 답|submitted_answer + accepted_answers_snapshot + all_credit_snapshot|정답 정정은 새 key version, 과거 결과 재채점 금지|
|정오·점수|is_correct / points_snapshot / awarded_points|저장 당시 검증·계산 결과|
|단원/영역/유형|unit/domain/item_type nullable snapshot|출처가 없으면null, 자동 추정하지 않음|
|출처·시각|key/cutoff version, digest, source_url, verified_at, submitted_at|단순 OCR 확보와 공식 검수 구분|

기존 본인 attempt 상세 조회로 문항 단위 결과를 복원할 수 있다. 여러 attempt의 틀린 문제를
페이지로 묶는 조회, 해설 자산 연결, 재풀이 계보, 당시 학년도 맥락 snapshot은 후속 계약이다.
이번 단계에서 해당 API/UI가 구현됐다고 하지 않는다. 현재 결과는 연습 결과이며 공식 수능 성적이 아니다.

### 보존 설계 7문항

1. 사실: 학생의 특정 시점 답안 제출/빈 답안과 당시 정답 버전. 제출·검수·정정 시각을 구분한다.
2. 복원: immutable key/cutoff/attempt와 문항 snapshot으로 결과 복원. 당시 학년도/교육과정 전체
   snapshot은 위 표의 후속 GAP이며 mutable Registry만으로 완전 복원을 주장하지 않는다.
3. UPDATE 손실: 기존 답안/정답 결과를 덮어쓰지 않는다. 수정은 새 key version, 공개 상태만 변경.
4. 학생 identity: 기존 auth user_id/RLS를 재사용, 학교/학년 변경이 기존 시도 주체를 바꾸지 않는다.
5. 층위: Learning 연습 행동과 파생 평가 결과. 입시 Decision/공식 Outcome과 섞지 않는다.
6. 권한: 기존 본인 조회/삭제 계약 유지, 추가 외부 학생 데이터 전송·수집 없음. 실제 학생으로 시험하지 않는다.
7. 파생: 원점수·정오·등급은 버전과 출처를 동반한다. 미확보 표준점수/백분위/단원을 생성하지 않는다.

## 검증 증거

- Flutter 집중92개 PASS: 기존 객관식/결과/등급컷 UI 포함, 신규18개(공유SQL/Dart5벡터,
  숫자0/999·빈칸·복수정답·전원정답, 미검수 차단,201건목록, 저장실패, Guest/회원 복구·마감).
- Flutter analyze: No issues found.
- PostgreSQL17 일회용 DB PASS: 기존v1 시도 적용 전후 보존, 신규READY/권한/불변성/오류/
  재시도/소유자 검사. 실제 운영 전체 migration clone 검증은 미수행.
- 공개 전 package/Registry/OCR 후보 검사 Python7개 PASS. 검증 도구는 근거의 완전성을 검사하며
  실제 원문 대조를 대신하지 않는다.
- 실제 학생 채점/운영 DB·RPC 수정/새 앱 빌드·스토어 제출 없음. 단답형 실기기는 미검증.

## 다음 단계와 완료 조건

1. 17시험 과목별 문제·공식 정답 PDF와 최종 정정 공지를 대조하여 문항 수/배점 합/형/선택과목 확정.
   현재417Registry 과목과 정확한 시험지 집합은 다를 수 있어 자료 수로 READY 수를 추정하지 않는다.
2. 추가6시험 등급컷114표 원본 대조, OCR24표 문제 해결, 영어/한국사 근거 확보 및 정정 후 생명Ⅱ 검수.
   raw/std/percentile·확정/추정·없는 값 유지. 검수 완료 행만 별도 reviewed 파일로 승격.
3. 불변 key/question ID/출처 package를 만들어 오프라인 validator + 기존 publication guard로 검사.
4. 운영 전체 schema clone에서 후속 migration/ACL/PG버전과 후보 호환 검증. 운영 변경은 Owner 별도 승인.
5. 합성/검수 TEST 데이터만 연결한 iOS·Android 입력/마감/복구/결과 검수 후 릴리스 판단.

공식 전체 자료 검수와 공개 가능한 데이터 세트가 아직 없어 **확장 완료/RELEASE_READY로 보고하지 않는다.**

## 2026-12-10 오답노트 및 프리미엄 Phase 1

**분석·설계 DONE / 구현·콘텐츠 구축·운영 적용 미착수.** Owner의 12/10 지시로 기존 오답 확장 계약을 구체화했다. 아래 신규 테이블·RPC 명칭은 설계안이며 운영에 존재한다는 뜻이 아니다. APP90 제품 `59aaab2f`와 1.0.8(90) 정식 산출물, 배지 운영은 변경하지 않았다. 원래 이 문서의 11월 미완료 목록은 당시 이력이다. 최신 채점 운영 범위는 [성적 문서](task03-result-ux-20261111.md), 이번 오답 범위는 본 절을 따른다.

### 근거와 검증 범위

- 공식 `origin/main`을 fetch하여 `219f975a`의 AGENTS → index → current-status → decisions → product-scope 및 라우팅 문서를 확인했다. 작업 브랜치 `codex/app90-data-release-20261206`의 HEAD는 `850032e4`였다. 제품 변경 없이 공식 main Wiki에 기록한다.
- 기존 계약: 본 문서의 오답노트 확장 계약, [성적 저장·재응시](task03-result-ux-20261111.md), [자료 상세/resolver](day-9-c-resource-detail.md), [자료 서비스 최신 복구](materials-final-closeout-2026-09-27.md), [구독과 Credit 분리](roadmap-monetization-and-in-app-learning.md), [개인정보·삭제](account-deletion-privacy.md), [상위 데이터 전략](longitudinal-learning-admissions-data-strategy.md).
- 운영 Supabase `stlhijzpjfgwwdgunlsd`에 2026-12-10 KST 읽기 전용 SELECT: information_schema/제약/RLS/함수 계약, 채점·성적 aggregate, 자료 연결 및 Storage bucket 목록. 사용자 이메일·답안 원문은 문서에 수록하지 않는다. DB 변경·채점 제출·소급 저장·강제 ACK·운영 배포 0건.
- Flutter: `lib/features/study/scoring/{scoring_repository.dart,scoring_models.dart,scoring_result_view.dart,exact_score.dart,mock_result_history.dart}`, `lib/features/lab/mock_results_panel.dart`, billing의 `credit_product.dart`/`purchase_verification.dart`; 관련 scoring/result migrations를 교차 확인했다.
- WEB 개발 checkout HEAD `513e641`: `src/lib/my/contract.ts`는 `periodEntitlement:null`, `src/lib/pricing.ts`는 일회성 Credit/구독 아님, `src/lib/payment-runtime.ts`와 `cloudflare/payments.ts`는 주문·검증·정산 계약. Wiki의 운영 WEB source `dd71b63`와 구분한다. 개발 checkout 내용만으로 운영 배포를 추정하지 않았다. 현재 공통 오답/기간 구독 API는 확인되지 않았다.
- 이번 PASS는 데이터 구조·집계 대조 범위이다. 새 오답 UI, PDF crop 정확도, 부하·기기 성능, 구독 결제 E2E는 **NOT_TESTED**. 기존 전체 회귀/빌드/코드 리뷰를 반복하지 않았다.

### A. 기존 채점·성적 구조와 실제 범위

| 계층 | 기존 권위 데이터와 의미 |
| --- | --- |
| 시험 | `exams.content_item_id`가 시험 ID. 시행 연도와 학년도, 학년, 시험일, 교육과정을 구분한다. |
| 시험·과목 | `exam_subjects.id`는 시험 안 과목, `subject_id`는 공통 과목 분류. 과목명 문자열은 식별키가 아니다. |
| 정답 버전 | `answer_key_versions.id`, exam_subject, paper_variant, version, scoring_version, 원문/배점 출처·digest·검수 상태. READY published/current 조회와 과거 attempt 참조 버전을 구분한다. |
| 문항 | `exam_questions` PK `(answer_key_version_id, question_number)`. question_id는 nullable UUID; accepted_answers, all_credit, NUMERIC points. 문항 번호만으로 시험/선택과목을 합치지 않는다. |
| 응시 | `mock_exam_attempts.id`, user_id, 시험·과목/variant/key/cutoff/scoring version, submitted_at, request_payload, 원점수·만점·정답·미응답·등급. 새 시험 재응시는 새 attempt이다. |
| 문항 답안 | `mock_exam_answers`의 제출값, 정답/복수정답/all_credit/배점 스냅샷, is_correct, awarded_points, question_id, 선택적인 분류. 결과를 최신 정답으로 덮어쓰지 않는다. |
| 성적 설명 | `mock_exam_result_snapshots`는 시험명·과목명·연도·학년·grade_kind/basis/revision·attempt_number를 고정하고 UPDATE guard가 있다. metadata_origin으로 제출 당시 캡처와 현재 Registry 소급을 구분한다. |
| 삭제 | 기존 attempt 소유자 DELETE 정책과 답안/결과 FK cascade가 존재한다. DB 허용과 현재 앱의 삭제 메뉴 제공 여부는 별개이다. 새로운 삭제 동작은 Owner 결정 후 명시적 RPC로 계약화한다. |

회원 채점은 `submit_mock_attempt` → `fetch_own_mock_attempt`, 성적 목록은 `list_own_mock_results`/`own_mock_result_filters`를 재사용한다. 동일 attempt/동일 payload 재요청은 기존 결과를 반환하고 다른 payload는 충돌이다. Guest 채점은 로컬 계산이며 서버 저장 attempt로 간주하지 않는다. NUMERIC/ExactScore 규칙과 복수정답·전원정답을 그대로 따른다.

운영 재대조 결과:

- **45시험·932 canonical 선택 단위**: 기존 `data/mock_expansion/app90_release_20261206/scoring_live_summary/coverage.json`의 932행을 각각 운영 key 배열에 대조하여 READY current published 키가 없는 단위 **0**.
- 해당 배열의 고유 key는 **946**개, 문항은 **24,050행**. 선택 단위 932와 variant/key 행 946은 분모가 다르다. 946을 추가 시험으로 세지 않는다.
- 동일 canonical 단위별 current published A 정책/ C 정책 또는 current reference binding을 대조: **A181 + C733 = 914**, A/C 근거 없음 **18**. 기존 `decimal_qa/all932_readonly_classification.json`과 일치. 이번 검사는 정책 존재·연결 집계이며 모든 점수 경계 재채점이 아니다. E18을 임의 등급 생성하지 않는다.
- 전 기간 current published READY key는 1,183개(2021~2023 등 포함)로 최신 3개년 범위와 구분한다. legacy availability view의 grade_status만 보고 실제 등급 정책이 없다고 판정하지 않는다.

### B. 오답 재사용 범위와 보존 검토

[상위 전략](longitudinal-learning-admissions-data-strategy.md)의 7개 질문에 대한 이번 설계 답변:

1. 원 응시 submitted_at(학습 발생), 새 occurrence recorded_at(연동), review occurred_at/received_at, 정정 corrected_at을 각각 보존한다. 소급 시각을 과거 응시 시각으로 위조하지 않는다.
2. attempt와 정답/배점/등급 근거 스냅샷으로 당시 결과를 재현한다. 새 정답 정정은 별도 revision/설명이며 원 시험 점수를 수정하지 않는다.
3. 반복 오답·복습·재풀이를 append-only 사건으로 남기고 현재 복습 상태는 projection으로 둔다. 마지막 상태 UPDATE만으로 과거를 잃지 않는다.
4. 사용자 키는 기존 `auth.users.id`; 이메일/표시명이나 Credit account ID로 새 학생 ID를 만들지 않는다.
5. Learning: 응시/오답/복습, Decision: 학생의 복습 선택, Outcome: 실제 재풀이 결과를 분리한다. 추천 모델 판단은 파생 분석이며 합격·성취 사실로 바꾸지 않는다.
6. 개인 학습 목적의 owner-only 접근. 학생 간 공유/학교·B2B export는 범위 밖. 최소 보존·계정 삭제를 기존 정책과 연동하고 결제 법정 보존과 학습 원문을 분리한다. 로그에 답안/토큰을 남기지 않는다.
7. unit/domain/item_type, 취약 유형, 숙련도 등 추정치는 분류 버전·근거·신뢰도를 분리한다. 현재 24,050문항의 해당 분류가 모두 NULL인 상태에서 유형을 추측해 채우지 않는다.

`is_correct=false`를 잘못 푼 결과의 권위로 삼되, **응답 오답과 미응답은 별도 표시/집계**한다. `submitted_answer IS NULL`만으로 오답을 판정하면 all_credit 문항을 오분류한다. 정정으로 정답이 달라진 경우 당시 채점 결과와 현재 정정 안내를 나란히 제공하는 설계이며 자동 재채점은 범위 밖이다.

### C. 기존 성적 소급 가능성 — 실제 저장은 하지 않음

2026-12-10 읽기 결과, 회원 **7명/38attempt/1,130답안행**. 응시 기간은 2026-11-11 13:38:33~12-07 23:32:33 KST이다.

| 검증 | 결과 / 제한 |
| --- | --- |
| 답안 수 = question_count, 정답·배점·판정 스냅샷 존재 | 완전 38 / 불완전 0 |
| 답안 합계·정답 수·미응답 수와 attempt 집계 비교 | 불일치 0; 참조 key 불일치 0 |
| 응답한 오답 | 215발생, `(user_id,question_id)`로 211개. 실제 문항 개념 병합 전의 현 ID 기준이다. |
| 미응답 | 248행 중 all_credit 정답 2행 제외 → 미응답 오답 246발생 |
| is_correct=false 전체 | 461발생 = 215 + 246. 미응답 포함 여부는 Owner 결정 대상. |
| question_id NULL / 소수 배점 | 저장 답안 NULL 0 / 소수 배점 48행 |
| 성적 설명 스냅샷 | submission 8attempt; 나머지 30은 문항 근거가 있으나 과거 설명 메타데이터 스냅샷 없음 |

따라서 **현재 보존된 38attempt는 문항 오답 재구성 후보**, 문항 근거 부족으로 복원 불가능한 저장 attempt는 이번 집계에서 0이다. 이는 삭제된 기록·Guest 로컬 답안·동기화되지 않은 기록까지 복원 가능하다는 뜻이 아니다. 그 범위/건수는 **UNKNOWN/NOT_TESTED**, 0으로 보고하지 않는다. 30건의 시험명·당시 등급 설명은 현재 Registry로 보완할 경우 반드시 `backfill_current_registry` 출처를 표시하고 당시 사실로 확정하지 않는다.

후속 승인 시: 동일 aggregate dry-run → 원천 digest/범위 고정 → 소유자·정답스냅샷 검증 → unique occurrence 기준 멱등 연동 → 숫자/표본 대조. 삭제와 연동이 경합하면 source FK/트랜잭션으로 삭제가 우선하며 삭제된 attempt를 재생성하지 않는다. 소급 연동 자체로 배지/알림/시험점수/학습시간을 새로 발생시키지 않는다. 이번 Phase에서 실행하지 않았다.

### D. 신규 데이터 및 API 설계안

**식별:** 기존 question_id를 우선 재사용하되 현재 DB의 unique 범위는 `(key_version,question_id)`이다. 전역 좌표 충돌은 관측 0이지만 모든 정정 버전에서 같은 물리 문항 ID가 유지됨을 보증하지 않는다. 실제 `tool/build_app90_answer_sql.py`는 `uid(answer_key_version_id + ":q:" + number)`로 ID를 생성하므로 새 정답 버전에서 ID가 달라질 수 있다. 기존 ID를 소급 교체하지 말고 명시적 계보 매핑으로 연결한다. 초기 안전키는 `exam_subject_id + paper_variant + question_number`의 문항 계보와 `answer_key_version_id + question_number`의 불변 출제/채점 revision이다. 원본 PDF SHA256/revision은 별도 콘텐츠 revision으로 연결한다. 새 시험은 같은 번호여도 새 문항; 단순 정답 정정은 검수된 계보 유지, 문제 본문 변경은 새 item revision. 공통 문항을 다른 선택과목 간 합칠 때는 원문 검수 관계가 있어야 한다. 자동 문자열/번호 병합 금지.

| 영역 | 재사용 / 최소 신규 책임 |
| --- | --- |
| A 원 시험 | attempts/answers/result snapshots 유지. 별도 시험·성적 복사본 금지. |
| B 사용자 오답 | `wrong_note_items` 가칭: owner + 검증된 item lineage unique, 현재 복습 상태/revision. 제목/정답/점수/오답 횟수는 원천 JOIN/집계. 필요해진 캐시는 재계산 가능한 projection으로 표시. |
| C 발생 이력 | `wrong_note_occurrences` 가칭: item + `(attempt_id,question_number)` UNIQUE, FK 원 답안, 연동시각/정책버전. 답안·점수 재복사 대신 기존 불변 스냅샷 참조. 동일 attempt replay는 0추가, 새 attempt의 오답은 1추가. |
| D 복습/재풀이 | `wrong_note_review_events`와 `wrong_note_retry_attempts` 가칭. 명시적 review/reopen과 실제 재풀이 결과를 구분. retry ID/질문 revision/제출 답/채점 근거/결과/시각 보존, idempotency unique. 원 시험 submit RPC를 호출하지 않음. |
| E 콘텐츠 | `question_content_revisions`, `question_content_regions`, `question_shared_blocks` 가칭. 원 resources ID + 파일hash/page/rect/role/order/검수/권리 근거. 공통 지문·도표는 여러 문항에서 참조하고 중복 파일로 만들지 않음. |

무료 오답 조회는 기존 답안에서 파생할 수 있다. 초기에는 owner/attempt 인덱스 기반 JOIN이 우선이며 전체 답안의 두 번째 저장소를 만들지 않는다. C를 물리 저장할지 view로 둘지는 격리 DB explain/성능 결과로 확정한다. B는 상태가 있는 경우만 생성할 수 있다. 문항 계보가 미검수라면 version별로 분리하여 잘못 합치는 것보다 정확성을 우선한다.

후속 RPC 계약(가칭):

- `list_own_wrong_notes(filters,cursor,limit)` / `get_own_wrong_note(item_id)`: auth.uid 강제, 시험/과목/응답오답/미응답/복습상태, 안정 cursor 및 상한. 원답·정답·정확한 배점·원문 연결은 무료.
- `set_wrong_note_review_state(item_id,event_id,expected_revision,state)`: 무료, optimistic conflict 반환. 다른 기기 갱신으로 조용히 이력을 덮어쓰지 않음.
- `get_question_learning_package(item_revision)`: 서버 인증+구독+권리+검수 published 여부 확인 후 해당 문제/공통지문/해설 manifest와 짧은 유효기간의 접근권 반환. 미구축은 CONTENT_NOT_READY, 구독없음은 ENTITLEMENT_REQUIRED, 조회실패는 빈 오답으로 위장하지 않음.
- `submit_wrong_note_retry(retry_id,item_revision,answer)`: premium 권한 서버 확인, 검증된 정답 버전으로 서버 채점. 반복 wrong 시험횟수와 retry 오답횟수 분리. 원 grade/score 및 study session을 수정하지 않음.
- 서버 연동은 기존 성공 attempt만 읽는다. 향후 트리거/queue가 필요해도 원 채점 성공을 오답 처리 실패로 취소하지 않는 outbox+재시도 설계를 격리 검증 후 별도 승인한다. 현재 배지 queue를 재활용하여 지급 의미를 바꾸지 않는다.

모든 개인 테이블 RLS owner-only, 클라이언트 INSERT로 is_correct/owner/entitlement 조작 불가. security definer 사용 시 고정 search_path·명시 auth·최소 EXECUTE, public/anon 차단. 범용 service-role 응답으로 다른 사용자 데이터가 섞이지 않도록 한다. 복습 상태 revision·occurrence unique·retry unique와 계정 전환 캐시 폐기까지 검증한다.

성적 삭제 제안: 해당 attempt occurrence 삭제, 다른 attempt 발생은 보존, 마지막 발생이 사라지면 문항 및 종속 복습/재풀이 삭제를 기본값으로 Owner에게 제안한다. 독립 재풀이 보존을 원한다면 별도 동의·원천 모델이 필요하다. 구독 만료는 삭제 사유가 아니다. 계정 삭제는 기존 삭제 계약에 신규 관계를 포함한다.

### E. 문제·해설 구축과 제공 방식

현 resources는 시험/시험과목에 파일·landing link를 연결한다. 문제 페이지·문항 영역·공통지문·해설 좌표는 없다. 기존 `resource_id`와 resolver를 유지하며 만료 URL을 영구 키로 쓰지 않는다. Supabase에는 profile-avatars/math-private/essay-material-originals/notice-media bucket이 있고 **수능 문항 이미지 전용 저장소는 확인되지 않았다**. 기존 논술/수학 private 자산을 수능 premium 자산으로 오인하거나 권한을 변경하지 않는다.

946개 key/variant의 과목 ID에 active resources가 연결되어 있는지 검사: 문제 있음944/없음2, explanation 또는 answer_explanation 있음932/없음14. 이것은 **Catalog 관계 검사**이지 PDF 내용·문항별 준비율이 아니다. 해당 시험 전체에는 해설 링크가 있더라도 정확한 과목/선택과목 연결은 별도 검수한다. 누락군에는 탐구·국어/수학 선택과목·영어가 있어 일괄 통합 해설 대체를 금지한다. `answer`만 있는 정답표를 상세 해설로 표시하지 않는다.

[1712](https://legendstudy.com/1712)와 [1707](https://legendstudy.com/1707)의 영어 별도 문제·정답해설·듣기 링크를 재확인했다. 1707의 웹 추출 결과는 듣기/해설 링크가 동일하게 표시되어 원문 HTML·실제 반환파일 검증이 필요하다. 링크 라벨만 신뢰하거나 이전 복구 자료를 다시 덮어쓰지 않는다. 기존 영어 독립 자료 복구 계약을 보존한다.

| 방식 | 정확성·가독성 | 저장/전송·속도 | 구축/유지 비용 |
| --- | --- | --- | --- |
| A PDF + 영역좌표 | 벡터 확대 유리; 회전/CropBox/다단·다중페이지·공통지문을 정확히 다뤄야 함 | 원본 1회 캐시 후 유리; 첫 PDF 전체 전송/모바일 렌더 비용 큼 | 좌표 검수 필요, 원본 교체 시 hash 불일치로 즉시 차단/재검수 |
| B 문항별 이미지 | 검수된 고해상도에서 안정, 저해상도 수식·그래프 확대 한계 | 작은 최초 요청, 반복/공통지문/해상도별 중복 저장 증가 | 모든 crop 생성·검수·재생성 비용, 원본 추적 없으면 정정에 취약 |
| C 원본 + 좌표 + 이미지 캐시 | 좌표/원본이 권위, 모바일은 검수 이미지, 확대는 고해상도/원본 연결 | 최초 체감 속도와 캐시 재사용 균형, 저장·캐시 운영 필요 | 파이프라인 초기 비용 높지만 hash/revision 기반 무효화·재생성이 가능 |

**C 권고(아직 구현 승인 아님).** 원본으로 재현 가능한 정규화 좌표를 저장하고 원본파일 hash + page geometry + 영역/출력규격/renderer version으로 cache key를 만든다. 좌표는 페이지 회전 적용 후 명시된 CropBox 기준 [0,1], 다중영역 배열과 reading_order를 사용한다. page_index는 0-based와 학생용 인쇄 쪽수를 별도 보관한다. 캐시 변경은 원 채점 revision 변경이 아니다.

구축 순서: exact 시험/과목/variant 원본 확보 → 파일 hash/페이지 수/권리 기록 → 문제 번호와 공통 블록 후보 추출 → 해설 번호·정답 대조 → 각 문항과 필요한 모든 블록 원본 시각 검수 → draft/reviewed/published 승격 → 오류 신고 시 해당 mapping만 비공개. OCR/자동 분할은 후보 작성 보조이며 자동 공개 근거가 아니다. 실패/미구축 시 무료 원본 시험지 링크와 오답 목록을 유지한다. 실시간 AI 해설 생성 없음.

### F. 과목별 예외와 품질 게이트

| 과목/구조 | 필수 처리 |
| --- | --- |
| 국어 | 지문 하나에 여러 번호, 보기·각주·문학 작품·다중 페이지를 shared block으로 순서 보존. 화작/언매 공통부와 선택부 구분. |
| 수학 | 수식/그래프/축/범례/조건·선택지 잘림 방지, 단답 0 포함, 소수 배점은 정확 수치. 공통/확통/미적/기하 혼합 파일은 문항 범위 검수. |
| 영어 | 장문/순서/삽입 등 공통 지문 연계. 듣기는 음원 resource ID·원본hash·검수된 start/end를 별도 관리; mp3 landing URL은 재생 URL 아님. 음원 분할/재제공 권리와 segment 정확성 미확보 시 전체 기존 음원만 연결. |
| 탐구/통합사회·과학 | 자료 (가)(나), 표·지도·컬러 범례·단위와 문제 조건 함께 제공. 과목·교육과정·연도별 번호 충돌 금지. |
| 공통 | 홀짝형/선택과목/정정본 확인, 정답표≠해설, 이미지 스캔PDF/페이지 회전/비표준 폰트/두단 편집/해설 여러쪽 허용. |

premium 공개 단위마다 문제번호·원정답·배점·공통지문·해설번호·페이지/좌표·원본hash·권리 검수 100%를 요구한다. 전체 24,050행의 crop 시각 검수나 음원 segment 검수는 이번에 수행하지 않았으며 **NOT_TESTED**이다. 초기 구축은 과목별 대표 사례 pilot 후 범위를 승인받는다.

자료 출처 공개는 복제·가공·유료 재제공 권한의 증거가 아니다. 시행기관/저작권자, 원문 URL, 이용조건 원문·확인일, 상업 이용/추출/재배포/음원 허용 범위, 승인 문서, 철회/만료를 resource revision별 기록한다. 현재 본 분석으로 premium 전용 재호스팅/유료 제공 허가를 확인하지 못했다: **RIGHTS_NOT_VERIFIED**. [한국저작권보호원 안내](https://www.kcopa.or.kr/lay1/bbs/S1T233C496/A/88/view.do?article_seq=7495)는 시험 후 온라인 이용이 시험 목적 예외와 동일하지 않음을 다룬다. 출시 전 권리 확인 필요; 기존 무료 원본 접근은 제한하지 않는다.

### G. Storage·운영 비용 — 견적 아닌 용량 모델

현재 resources의 file_size가 대부분 NULL이고 전량 PDF를 수집하지 않았으므로 실제 전체 원본 용량/월 청구액은 **NOT_TESTED**다. 아래는 24,050개 문항행을 중복 제거하지 않은 보수적 산정 기준이며 완성 콘텐츠 수가 아니다.

- 이미지 문제+해설 평균 합 0.6MB 가정 → 14.43GB. 두 출력 해상도를 같은 용량으로 가정하면 28.86GB. 공통 지문 별도 용량·새 revision·원본·복제본은 추가, shared block 중복 제거는 절감 요인이다.
- 원본 946세트 × 문제+해설 합 평균5MB 가정 → 4.73GB. 혼합 방식 1출력본 합 약19.16GB(실측 아님).
- 월1,000명 × 200문항열람 × 평균0.6MB = 120GB egress. 10,000명이면 1,200GB. 캐시 hit가 원본 재생성을 줄여도 사용자 전송량 자체는 사라지지 않는다. 전체 PDF5MB를 매회 받으면 같은 20만회에 1,000GB이므로 세션별 PDF 캐시가 중요하다.
- 12/10 조회 [Storage 가격](https://supabase.com/docs/guides/storage/pricing): Pro 포함100GB 초과분 $0.0213/GB·월. [Egress](https://supabase.com/docs/guides/platform/manage-your-usage/egress): 초과 uncached $0.09/GB, cached $0.03/GB, 각 포함량 별도. 포함량을 이미 다른 기능이 소진했다고 가정한 120GB 전송의 한계비용은 전부 cached $3.60~전부 uncached $10.80. 실제 청구는 각 잔여 quota 차감 후 계산한다.
- Storage 한계비용 식: `max(0, 전체프로젝트사용량-포함량) × 단가`; 전송은 cached/uncached 각각 계산. 기존 요금제·잔여 quota·DB/Edge/원본 호스팅·백업·결제수수료·세금·환율·인건비를 위 숫자에 포함하지 않았다.
- 구축 검수는 1문항당 t분이면 `24,050×t/60`시간. 3분 가정만으로도 1,202.5시간이며 실제 복잡도/재검수/공통지문 중복 절감에 따라 달라진다. 따라서 전체 즉시 구축 대신 과목별 pilot에서 실제 평균 bytes·검수시간·캐시비율·p95로 예산을 확정한다.
- 운영 지표: mapping 실패율/원본hash 변경, cache hit, p95·bytes/열람, 권한 거절·만료 URL, 원천 대비 occurrence 지연·중복, 삭제 누락. 사용자 답안 내용은 지표 로그에서 제외한다.

### H. 구독 권한과 UI 계약

기존 논술 Credit의 consumable 상품(1/3/5/10), 서버 purchase verification 및 환불 흐름은 횟수형이다. 기존 ledger/잔액을 기간 구독으로 바꾸거나 새 논술 wallet을 만들지 않는다. WEB 기간권 반환은 현재 null이며 Apple/Google/Toss의 구독 lifecycle 통합은 신규 범위이다.

설계: `subscription_provider_events`(provider/environment/event ID unique, 수신/발생시각·검증·처리 이력) → `subscriptions`(provider 원거래·계정 귀속·기간·취소/환불) → 재계산 가능한 `user_entitlements`(capability, starts_at, expires_at, revoked_at, source/revision). product/가격/주기 미정; capability 예시는 `wrong_note_integrated_content`, `wrong_note_retry`이다. 클라이언트가 만료일이나 구매 성공 flag를 기록해 권한을 얻을 수 없다.

Apple/Google 서버 검증·알림, WEB 검증된 결제 계약을 같은 auth user에 귀속한다. store 거래의 중복·다른 계정 재귀속·순서가 뒤집힌 webhook·중복 수신·재시도·환불/취소·만료/복구·sandbox/production 혼입을 막는다. 취소 예약은 유효기간까지, revoke/환불은 provider 사실과 승인 정책에 따라 반영한다. billing retry/grace의 추가 사용기간은 Owner 결정 전 임의 제공하지 않는다. 조회 장애를 권한 있음으로 처리하지 않고 기존 무료 기록은 계속 읽을 수 있게 한다.

premium manifest 및 이미지/API 모두 서버에서 권한 검증한다. private asset의 임의 전체 bucket 접근은 금지, 짧은 URL 수명과 계정별 로컬 캐시 분리/로그아웃 삭제. 다운로드된 화면의 완전 회수나 screenshot 방지를 보장하지 않는다. 초기 오프라인 premium은 제안 범위에서 제외하며 별도 만료 lease 정책 없이는 영구 캐시 접근을 허용하지 않는다. 무료 원본 공개 링크에 구독 장벽을 추가하지 않는다.

[Apple 지침](https://developer.apple.com/app-store/review/guidelines/)과 [Google Play 결제 정책](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)의 디지털 콘텐츠/구독 및 플랫폼 간 접근 조건을 출시 시 다시 확인한다. WEB 구매 권한 동기화 가능성과 모바일 내 외부 결제 유도 허용은 별개다. 이번에는 상품 등록·결제 활성화·스토어 제출 없음.

UI는 Light & Refined/Flutter Native/기존5탭 유지. 수능 LAB의 오답노트, 결과의 오답 확인, 성적 상세의 당시 오답, 학습 탭의 복습 진입을 같은 목록/필터로 연결한다. 무료 목록은 시험·과목·문항번호·내답/정답·배점·응답오답/미응답·오답횟수·복습 상태·원문 링크를 충분히 제공한다. premium 화면은 지문→문제→답 제출→해설 순서, 답 보기 전 자동 노출 방지. 구독 유도는 premium 동작 진입 시 한 번 명확히 표시하고 매 목록/행에 반복 팝업을 띄우지 않는다. 구독 만료 후 오답/복습 이력과 무료 원문은 유지한다. 빈 목록·오류·미구축·권한 만료를 구분하고 200% 글자·작은 화면·확대/스크린리더 대안을 후속 검증한다.

### I. 단계별 실행 계획과 완료 조건

1. **Phase1 본 분석 DONE**: 기존 재사용/실제 집계/한계/모델/권리·비용/Owner 결정 기록. 운영 변경 없음.
2. **Phase2 무료 오답 기반**(별도 구현 승인): 결정 확정 후 격리 DB 모델/RPC/RLS·Flutter 목록/상태·삭제. 원점수/등급 불변, 동일 attempt 재처리0추가, 실제 재응시1추가, 빈칸/all_credit/복수정답/소수/버전정정/계정전환/삭제경합 검증. 소급은 dry-run 숫자 제시 후 별도 실행 승인.
3. **Phase3 콘텐츠 pilot**: 권리 승인된 과목별 대표 범위, 공유지문/수식/도표/듣기 포함. 좌표/정답·해설 매칭 전량 검수와 실측비용·실기기 확대/성능 확인. 미완성 범위는 준비 상태로 유지.
4. **Phase4 premium 권한/재풀이**: 구독 상품·만료/환불·계정 귀속 승인 후 sandbox Apple/Google/WEB 검증. 서버 권한, 복원, webhook 순서/중복, 만료 후 기록보존, retry가 원 성적/배지에 영향0 확인. 상품 운영 활성화 별도 승인.
5. **Phase5 확대/출시**: 검수 완료한 콘텐츠만 확대, 무료 회귀·접근성·호환성·삭제·운영비 관측 및 Owner 승인. APP90 산출물은 보존하고 차기 버전으로 분리. 취약 유형/추천은 분류 체계·근거가 준비된 후 별도 단계.

### J. 실제 구현 전 Owner 결정 필요

| 결정 | 권고안 / 미결 시 제한 |
| --- | --- |
| 미응답 포함 | 기본 오답 탭은 응답 오답215, 미응답246은 별도 필터. 모두461을 동일 오답횟수로 섞지 않음. |
| 반복횟수·복습완료 의미 | 시험 오답 횟수와 premium 재풀이 오답 횟수 분리, 무료 수동 복습완료와 실제 재풀이 정답 이력 구분. 자동 숙련 판정 미도입. |
| 성적 삭제 시 오답 이력 | 해당 occurrence 삭제·다른 시험 발생 보존, 마지막 source 삭제 시 종속 개인학습 데이터 삭제 권고. 독립 보존을 원하면 별도 계약. |
| 콘텐츠 pilot/권리 | 과목별 소규모 대표세트 먼저; 이용허락 주체/상업 추출·호스팅·음원 범위 승인 필요. 미확인 자산 premium 공개 금지. |
| 구독 정책 | 상품/가격/기간은 미정 유지. 계정 귀속/복원, grace·환불·중복구독·오프라인 제공 여부를 sandbox 구현 전 확정. |
| 과거 연동 범위 | 현재38attempt 후보, 30건 메타데이터 한계 표시 승인. 실제 저장은 별도 승인 후; 삭제/Guest 기록 임의 복원 금지. |

새 구현의 차단 조건은 위 정책 결정과 콘텐츠 권리·정확성이다. APP90 출시 차단 항목으로 새 기능을 역산하지 않는다. 신규 테이블/RPC/상품은 모두 **DESIGN_ONLY**, 콘텐츠 및 구독의 실제 E2E는 **NOT_TESTED**로 유지한다.

#### 읽기 검증 재현 근거

932 단위는 `coverage.json.units[].operational_key_ids`를 펼친 고유946키와 운영 READY/current/published를 JOIN했다. A/C 집계는 단위별 A 정책 우선, 이후 C 정책 또는 current `mock_grade_reference_bindings.reference_ids`가 비어 있지 않은 경우이며, 저장된 914분류와 일치했다. live RPC 정의 MD5: submit `0398ce64ce9b320cf870af751c6873be`, fetch `4b1db3b67740bfc2eb5273b3ad1a4bed`, list `85419362124c6f025ffcccce7e5bf990`, filters `366bc035f76eae3e5b63288ccf215c3d`. authenticated attempt DELETE grant와 owner DELETE 정책 존재도 읽기로 확인했다. hash는 12/10 비교 근거이며 후속 변경을 금지하는 영구 상수가 아니다.

38건 집계 일치 검사는 아래 SELECT이며 재실행 시 신규 응시로 수치가 달라질 수 있다. 과거 결과를 현재 상태로 재사용하지 않는다.

```sql
select count(*) attempts,
 count(*) filter (where a.raw_score<>s.total or a.correct_count<>s.correct
   or a.unanswered_count<>s.blank or a.question_count<>s.n) inconsistent_totals,
 count(*) filter (where s.mismatched_keys>0) key_mismatch
from public.mock_exam_attempts a cross join lateral (
 select count(*) n, sum(awarded_points) total,
  count(*) filter(where is_correct) correct,
  count(*) filter(where submitted_answer is null) blank,
  count(*) filter(where answer_key_version_id<>a.answer_key_version_id) mismatched_keys
 from public.mock_exam_answers where attempt_id=a.id
) s;
```

운영에 완전한 구조가 있다는 사실과 실제 타 계정으로 호출했을 때 접근 차단되는 런타임 E2E는 구분한다. 이번 새 오답 RPC는 미구현이므로 신규 권한 E2E는 수행하지 않았다.

## 2026-12-10 Owner 원본 전수 조사 및 콘텐츠 Pilot 1차

**전수 기계 조사 DONE / Catalog 정밀 매핑·문항 Pilot PARTIAL / 운영 공개 0.** Owner가 제공한 `~/development/legendstudy-source-materials/`를 읽기 전용으로 조사했다. 연도별 하위 폴더를 가정하지 않고 재귀 탐색했다. 현재 PDF는 학년 폴더에 혼재하며 macOS NFD 파일명은 표시·매칭에서만 정규화했다. 원본 파일명/경로/내용은 바꾸지 않았다.

격리 개발: `codex/wrong-note-content-20261210`, 구현·메타데이터 commit **9890d47e**. APP90 제품·DB·자료 서비스·배지·구독 운영 변경 0. 무료 오답 Phase2는 기존 성적/답안 조회를 사용하므로 이 콘텐츠 구축의 완료를 기다리지 않는다. 이번에는 무료 앱 UI/새 DB를 구현하거나 과거 성적을 연동하지 않았다. 원본 제공을 premium 유료 재배포 권리 승인으로 간주하지 않는다.

### 확정 범위와 원본 보호

- 시행연도 2024~2026, 고1/2/3, 학력평가/평가원 모의평가/수능. 직업탐구 전체 제외, 제2외국어·한문은 실제 수능만 포함. 이 제외는 새 오답 콘텐츠에만 적용한다. 기존 채점/Catalog/resource 삭제·비활성화 없음.
- 수능·평가원 파일의 `2027학년도`는 2026년 시행으로 변환하되 전국연합의 `2026학년도` 표기는 2026년으로 유지한다. 파일명은 후보 키이며 PDF 내부 제목/연도/월/학년/과목/자료 역할 또는 기존 검수 원천 hash로 확인한다. 홀짝·선택과목은 추가 검사한다. 불명확한 파일을 자동 승인하지 않는다.
- 원본 확보/수정 시각과 조사 시각 분리, SHA256 원본 재현, 파생 revision append, 사용자 데이터 미수집, 콘텐츠와 학습/추천 분리, 권리·ACL 별도, 자동 추출=후보라는 원칙으로 위 7개 보존 질문을 적용한다.
- 별도 작업 경로: `/Users/woojinchang/development/legendstudy-content-work/20261210/`. `text/`는 추출 텍스트, `pilot/`은 좌표 후보/검수 이미지, `inventory.json`/`manifest.json`은 로컬 근거다. 원본 전체 SHA256·mtime 재대조 **변경0**. 원본 삭제/수정/rename/이동/압축해제 0.
- 압축 파일은 이번 원천에 **0개**여서 해제하지 않았다. 현재 도구는 압축 해제를 구현하지 않았고 향후 압축 입력은 별도 안전해제 단계가 필요하다. archive traversal·symlink·용량 한도 검증 없이 일반 extractall을 추가하지 않는다. 대용량 PDF·음원·파생 이미지·추출 전문은 Git에 넣지 않았다.

### 전수 파일 집계

관리 파일 `.DS_Store` 1개 포함 **1,484파일 / 1,412,452,015 bytes**. 실제 자료는 **PDF 1,483개 / 1,412,445,867 bytes (약1.412GB, 1,347.01MiB)**, 총 **8,389페이지**다.

| 학년 | PDF 수 | bytes |
| --- | ---: | ---: |
| 고1 | 151 | 150,647,320 |
| 고2 | 336 | 283,650,689 |
| 고3 | 996 | 978,147,858 |

시행연도 분류: 2024 **493**, 2025 **543**, 2026 **447**. 이것은 전체 원본의 분류 집계이며 내부 근거 부족 파일의 확정 여부는 별도 상태를 따른다. 원본에는 수능 외 외국어32파일도 있어 콘텐츠 제외 처리했다.

자료 역할 초기 분류: 문제 **738**, 정답·해설 **707**, 별도 정답표 **21**, 별도 듣기 대본 **17**. 음원 **0**, 압축 **0**. 해설에 포함된 듣기 대본은 별도 대본 파일 수에 중복 계산하지 않았다. 정답표21개는 모두 2025년 시행 6월 평가원의 1페이지 정답표로 내부 제목과 내용을 확인했으며 해설로 계산하지 않았다.

과목별 원본 파일 분류(잘못 이름 붙은 원본도 원본 관측 분류에 남기고 INVALID로 별도 격리):

| 과목 | 파일 수 |
| --- | ---: |
| 국어 / 수학 / 영어 / 한국사 | 116 / 138 / 107 / 88 |
| 생활과윤리 / 윤리와사상 / 한국지리 / 세계지리 | 59 / 58 / 58 / 56 |
| 동아시아사 / 세계사 / 경제 / 정치와법 / 사회문화 | 각58 |
| 물리학Ⅰ / 화학Ⅰ / 생명과학Ⅰ / 지구과학Ⅰ | 각58 |
| 물리학Ⅱ / 화학Ⅱ / 생명과학Ⅱ / 지구과학Ⅱ | 각36 |
| 통합사회 / 통합과학 | 20 / 18 |
| 사회 / 과학 / 사회탐구 합본 / 과학탐구 합본 | 10 / 12 / 2 / 2 |
| 독일어 / 프랑스어 / 스페인어 / 중국어 / 일본어 / 러시아어 / 한문 | 각8 |
| 아랍어 / 베트남어 | 각6 |
| 과목 미확정 합본 | 5 |

시험별 전체 파일 수는 [summary.json](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/summary.json)의 `by_exam`(45개 시험), 대상 key별 시험 확보율은 [exam_coverage.csv](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/exam_coverage.csv)에 보존한다. 파일 수·시험과목 수·key 수를 혼용하지 않는다.

### 손상·중복·내용 불일치

- 전 PDF 모든 페이지를 파싱하고 저해상도 렌더링했다. 열기/페이지 스트림 오류 **0**, parser 자동복구 **0**. 구조적으로 열림을 통과한 것이 수식·글꼴·조건의 완전한 시각 검수 PASS는 아니다.
- 텍스트 100자 미만 PDF **19개**(2024년 시행 수능 문제18·듣기대본1)는 OCR/원본 시각 검수 대상. 초기 진행 메시지의 20은 관리파일을 포함한 값이며 실제 PDF는19다. 이번 OCR/외부 AI 호출 0.
- SHA256 고유 PDF **1,481개**, 중복 그룹 **2**, 추가 사본 **2**, 중복 bytes **2,140,177**. 원본은 삭제하지 않는다.
- 정상 중복: 2026년10월 고3 `국어 문제`와 `국어(화작) 문제`가 동일 bytes.
- **INVALID 내용 불일치 1:** `3학년/2026년 10월 고3 사탐_생활과윤리 문제.pdf`는 `윤리와사상 문제.pdf`와 같은 SHA256이고 내부 제목도 `사회탐구영역(윤리와사상)`이다. 생활과윤리 원본으로 연결하지 않는다. 파일은 손상된 것이 아니라 이름과 실제 과목이 다르다.
- 이미지/좌표 확대 전 텍스트 페이지 중복 후보는 **285그룹/추가380페이지**. 서로 다른 SHA의 페이지에서 추출 텍스트가 완전히 같다는 뜻일 뿐, 도표·수식·렌더링 동일성이나 고유 문항 병합을 승인한 수치가 아니다.

### 제외 후 운영 Catalog 대상과 Manifest

운영 SELECT만 사용하여 기존 45시험/932선택단위/946key를 대조했다. 제외 **181key = 직업85 + 수능 외 외국어·한문96**, 해당 문항행4,515. 기존 운영 행은 그대로 유지한다.

| 단위 | 콘텐츠 대상 |
| --- | ---: |
| 시험 | 45 |
| canonical 선택 단위 | 751 |
| exam_subject ID | 727 |
| 정답 key/variant | 765 |
| 문항행 / 고유 DB question_id | 19,535 / 19,535 |
| 실제 물리적 고유 문항(공통부 병합 후) | **NOT_VERIFIED** |

question_id는 key version을 포함해 생성된 경로가 있어 DB UUID 고유 수가 실제 문제 고유 수를 의미하지 않는다. 공통 지문/선택과목 합본의 검수된 연결 없이는 19,535를 ‘중복 제거된 실제 문항’으로 보고하지 않는다. 파일 bytes 중복과 텍스트페이지 후보까지만 산출했으며 문항·공통지문 단위 최종 중복 절감률은 Pilot 후 확정한다.

대상765key의 원본 후보: 문제 **753/765 (98.43%)**, 해설 **731/765 (95.56%)**, 양쪽 후보 **730/765 (95.42%)**. 제목에서 후보를 찾았다는 확보율이고 정밀 매핑 READY 비율과 구분한다.

| Manifest 상태 | 전체946key | 의미 |
| --- | ---: | --- |
| READY | 502 | 문제/해설 내부 식별 또는 원천hash 근거, 자료 역할, 선택형 검사 및 단일 resource 연결 충족. 원본·Catalog 단계의 READY이며 문항 공개 승인이 아님. |
| PARTIAL | 218 | 한쪽 원본/정밀 연결만 충족. 다른 쪽 파일 후보가 있어도 내부 표기·resource/형 구분 미확정이면 남김. |
| UNMATCHED | 45 | 양쪽의 확정 연결 부족. 원본 후보 없음과 존재하지만 연결이 불명확함을 필드로 구분. |
| INVALID | 0 | key 자체를 invalid 처리하지 않음. 잘못된 로컬 원본1개는 file Manifest INVALID이며 대체 원본 부족으로 key는 PARTIAL. |
| EXCLUDED | 181 | 이번 콘텐츠 정책만 적용. |

대상 기준 READY **65.62%**, 운영 공개 가능한 검수 완료 문항 **0개**. 원본 확보율을 문항 구축률로 보고하지 않는다. 파일 Manifest 자체 상태는 READY987/PARTIAL233/UNMATCHED230/INVALID1/EXCLUDED32이며 개별 파일 하나가 여러 key에 쓰일 수 있어 key 상태 수와 다르다.

[Catalog Manifest](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/catalog_manifest.jsonl)는 exam/exam_subject/subject ID, 시행연도/학년도/월/일, 시험 종류, paper variant, key ID/revision, 문제·해설 resource ID 후보, 실제 로컬 상대경로·SHA256, 원천revision 대조 상태를 담는다. [파일 Manifest](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/source_manifest.jsonl)에는 PDF 내부 검증 항목·시행일 표기 후보·페이지 수·상태·권리/시각 미검수 상태가 있다.

운영 `exam_date` 미기록 값은 NULL 그대로 보존했다. 정렬용 월1일을 실제 시행일로 만들지 않는다. 수능 외국어·한문 **27key의 공통 subject_id가 NULL**인 기존 Catalog 공백도 그대로 기록했다. exam_subject ID는 존재하며 신규 과목/시험 DB를 만들지 않았다. source hash가 기존 key 원천과 다르면 정확한 정답 revision 대조는 NOT_TESTED로 남긴다.

### 실제 추가 원본 필요와 매핑 후속 구분

[누락 후보 상세](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/missing_candidates.csv)는35key이며 동일 원본을 공유하는 선택과목 때문에 요청 파일35개라는 뜻은 아니다.

현재 제공 폴더에서 필요한 원본:

1. **2024년 시행/2025학년도 수능** 제2외국어8과목 및 한문: 문제와 해설. 제공된 2025년/2026년 시행 수능 외국어 파일과 혼동하지 않는다.
2. **2025년 시행/2026학년도 6월 모의평가**: 생활과윤리 외20개 물리 과목의 상세 해설. 현재 정답표가 있으나 상세 해설은 찾지 못했다. 국어/수학 선택과목에 따라23key에 영향. 생활과윤리는 정답표와 별도 해설이 모두 있다.
3. **2026년7월 고3 세계지리**, **2025년3월 고2 한국사**: 문제·해설 원본.
4. **2026년10월 고3 생활과윤리**: 실제 생활과윤리 문제지. 현재 잘못 이름 붙은 윤리와사상 사본을 대체 원본으로 쓰지 않음.
5. **영어 듣기 음원**: 제공 폴더 내 음원0. 별도 대본17개 및 해설 내 대본과 구분한다. 원문 음원 링크를 기존 서비스에서 재사용할 수 있는지는 후속 resolver/권리·구간 검수 대상이다.

위 파일들의 웹 재취득이나 Owner 재제공은 별도 후속이다. Owner에게 파일명 변경·수동 재분류를 요청하지 않았다. 내부 제목/글꼴 때문에 확인이 안 된 자료, 합본 과목·resource 다중 후보, 스캔PDF는 **이미 원본이 있는 매핑 검수 대상**으로 따로 남겼고 전부 신규 파일 누락으로 부풀리지 않았다.

### 자동 추출 Pilot 실제 결과와 다음 게이트

C안(PDF+좌표+이미지 cache)을 격리 구현했다. `tool/wrong_note_content/`의 inventory/map_catalog/pilot/report는 DB writer나 공개 경로를 갖지 않는다. 모든 Pilot manifest는 `publication_allowed=false`, 항목은 `NOT_REVIEWED`. Python/PyMuPDF2.2로 텍스트·벡터를 사용했고 실시간 학생 열람 AI 호출 경로는 없다.

Pilot10과목군/문제10+해설10 PDF: 국어, 수학, 영어, 한국사, 한국지리, 지구과학Ⅰ, 통합사회, 통합과학, 수능 한문, 수능 일본어. [Pilot 집계](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/pilot_summary.json), 좌표/렌더는 로컬 `pilot/`에 보존한다.

| 단계 | 실제 상태 |
| --- | --- |
| A PDF 검증 | 전수1,483 PDF·8,389페이지 파싱/썸네일 렌더 완료, 구조 손상0 |
| B 텍스트 레이어 | 전수 추출, 스캔19/수식 PUA·일부 제목 글꼴 등 예외 확인 |
| C 문항 번호 | 10문제 PDF의 DB 기대번호 모두 검출. 국어·수학·통합사회에 중복/본문 숫자 오검출 있어 완료 아님 |
| D 공통 지문 | 범위표기 `[1~3]` 등 shared block 후보 검출. 다중페이지/문학/보기 완전성·관련 문항 연결은 미승인 |
| E 문제 좌표 | 문항 시작점·열 순서로 다중영역 후보 생성. 통합과학 조건문 잘림을 시각 발견 → 고정 반폭 대신 열 시작점 기준으로 수정·재렌더 확인 |
| F 해설 좌표 | 후보 생성. 정답표 번호와 본문 해설 번호가 중복 검출되어 분리 규칙 필요. 자동 번호 존재만으로 해설 정확 연결 PASS 금지 |
| G DB 대조 | Pilot10key/290문항 DB 번호 존재 대조. 해설6개의 원천SHA 및 통합과학 문제1개 원천SHA 일치. 전체 답/배점 벡터 대조와 다른 파일 revision 판정은 NOT_TESTED |
| H 검수 이미지 | 56 PNG, 3,836,285 bytes. 원본 첫 페이지와 최초 문항 후보 샘플이며 전체 문항 cache 아님 |
| I 자동 QA | 누락/중복 번호·variant·원천hash 미대조·권리 미확인 표시. 공개 차단. 11개 격리 테스트 PASS |
| J 시각 검수 | 과목군 대표 페이지/일부 crop 확인. 문제/해설 쌍 전체 및 공통지문·모든 페이지·음원 검수는 미완료, 승인0 |

예외 분리 계획: 국어 공통/화작/언매 섹션, 수학 공통22+선택23~30와 홀짝형, 해설 앞 정답표와 본문 문항, 다단 텍스트 내부 숫자, 스캔OCR를 각각 독립 adapter/검수 규칙으로 분리한다. 숫자만 같다고 합치지 않는다. 국어 문학·다중페이지, 영어 장문/공통지문·듣기, 과탐 실험/단위, 사회 지도/범례, 통합 교육과정, 수능 외국어/한문 각 필수 사례가 모두 통과한 뒤 동일 형식 확장을 승인한다. 현재는 **전체 자동 crop 확대 안 함**.

Pilot의 해설6개 원천hash 일치는 기존 검수 원천 파일과 동일하다는 근거이며, 현재 crop가 해당 번호의 해설 전체를 담았다는 증거는 아니다. 무료 오답의 문항 답안/배점은 기존 DB 권위를 그대로 사용한다.

### 시간·용량 추정과 재사용

- 실측 전수 hash/페이지 분석·썸네일 렌더 약**29초**, Pilot20 PDF의 번호/좌표 후보·56이미지 생성 약**2.36초**(로컬 4프로세스 inventory, 해당 Mac/캐시 조건). OCR·전체 고해상도 렌더·수동 검수·권리 처리·원본 추가 수집을 포함하지 않으며 전체 콘텐츠 구축 ETA로 환산하지 않는다.
- 현 원본 전체1.412GB(제외 포함), Pilot56 PNG3.84MB. 전체 대상19,535행에 문제+해설 합 평균0.6MB를 가정하면 cache약**11.72GB**, 동일 크기의 두 출력본은23.44GB, 원본 전체까지 합하면 약13.13~24.86GB. 실제 공통부 dedup/다중페이지/고해상도/새revision으로 달라지는 가정이며 실측 견적은 아니다.
- 자동 분할은 수작업 자르기를 대체하지만 검수를 생략하지 않는다. 최종 검수가 문항당 평균1~3분이라면 단순 계획값은 약326~977시간이며 이 역시 pilot 예외 해결 전 예산 범위일 뿐 일정 약속이 아니다. 다음 Pilot에서 과목별 정확도·실제 검수시간·문항bytes를 측정해 조정한다.
- 새 입력은 `--source`/`--output`, 범위는 `--years`로 재사용한다. 2027 이후 학년도 전환 테스트 포함. 새 시험은 기존 Catalog/채점 ingestion이 별도 승인으로 만든 ID/key 스냅샷에 연결하며 새 시험 DB를 중복 생성하지 않는다. 새 원본 hash는 새 조사/파생 revision, 기존 캐시는 보존한다. 현재 명령은 같은 출력경로를 갱신하므로 향후 입력/버전마다 새 출력 디렉터리를 사용한다.
- 실행 순서: 읽기 전용 Catalog snapshot → `inventory.py` → `map_catalog.py --canonical <기존 canonical coverage>` → 대표 `pilot.py` → `report.py --observed-at <검증일>`. canonical 파일과 DB snapshot의 시각·범위를 대조해야 하며 지난 snapshot을 최신 운영 상태로 재사용하지 않는다. 신규 형식/압축은 명시적 unsupported/review로 처리 후 adapter를 보완한다.

### 검증·게시·남은 작업

[11개 테스트](https://github.com/LC3808/legendstudy-app/blob/9890d47e/data/wrong_note_content/20261210/test-results.txt): 학년도/시행연도, 미래2027, 제2외국어/직업 제외, 로마숫자 별칭, 다른 과목/연도 차단, 정답표≠해설, 손상PDF, 원본 hash/mtime 보존 및 crop 열 경계. source 전체 재대조 변화0, 946→765/19,535 집계와 공개 flag 불변 검증 PASS. 기존 Flutter 전체 회귀/APP90 rebuild는 수행하지 않았다.

후속은 원본 공백 확보, 27개 subject_id NULL 및 metadata/resource 다중 후보의 읽기 검수, shared/elective/해설 template 정밀화, 스캔OCR, 전체 답·배점 벡터 비교, 물리 문항 dedup, 문항별 시각 승인이다. 실제 고유 문항 수와 전체 구축 소요일은 아직 **NOT_VERIFIED**이며 억지로 확정하지 않는다. 기술 검수와 자료별 상업적 이용 권리는 별도 게이트다. 운영 DB 변경/소급/콘텐츠 공개/구독 활성화는 여전히 별도 승인이다.


## 2026-12-10 콘텐츠 Pilot 고도화 및 무료 Phase2 격리 후보

**PARTIAL.** 공식 main 5a90757a를 재확인하고 격리 9890d47e를 확장했다. 구현·테스트·메타데이터는 [5a7fd83b](https://github.com/LC3808/legendstudy-app/commit/5a7fd83b) (`codex/wrong-note-content-20261210`), 공식 main에는 이 기록만 게시한다. APP90 제품 59aaab2f·출시 파일·배지 운영은 변경하지 않았다. 원본 전수 조사 반복/운영 DB 쓰기/실제 소급 저장/결제/콘텐츠 공개 0.

### 매핑과 추가 원본

- 기존 READY 502 보존. 공개 resource 240개에 대한 제한 조회에서 199개 PDF bytes 확보, 41개는 landing 링크만 확인. 처음 실패한 156 URL은 원 게시글의 동일 첨부 basename 링크를 새로 읽어 해결했다. scoped resource ID + 실제 PDF SHA256 일치로 **141 key** 추가 확인; 새 원본 내부 표기·정확한 resource title scope로 **19 key** 추가 연결.
- **READY 662/765 (86.54%), PARTIAL 62, UNMATCHED 41**, 제외 181 보존. 미확정 103개 중 27개는 기존 foreign `subject_id=NULL`. 이 작업에서 Catalog 보정이나 DB 변경을 하지 않았다. READY는 원본 매핑 상태이며 answer key revision 일치나 문항별 검수 승인을 뜻하지 않는다.
- 추가 PDF **30개/267쪽/15,636,608 bytes**를 `~/development/legendstudy-content-work/20261210-v2/acquired/`에 확보했다. 2025 시행 6월 모의평가 상세 해설 21개, 2025년 3월 고2 한국사 문제·해설, 2026년 7월 고3 세계지리 문제·해설, 2024 시행 수능 한문 문제 및 한문·독일어·일본어 해설, 2026년 10월 고3 생활과윤리 문제이다. 같은 원본과 중복일 수 있으며 모두 새 고유 자료라는 뜻은 아니다.
- 생활과윤리 정상 문제는 EBS 원본 social ZIP의 해당 member를 별도 hash 파일로 읽었다. Owner 제공 잘못된 PDF는 INVALID 격리 그대로 유지했다. 신규 자료 일부는 원본 확보만 되었고 정밀 매핑 게이트를 아직 통과하지 못했다.
- 출처: [LegendStudy 고2 3월](https://legendstudy.com/1662), [6월 모의평가](https://legendstudy.com/1665), EBS 공개 첨부, [7월 세계지리 원문 연결](https://naltam.com/archive/2026/g3/07/세계지리), [10월 원문 연결](https://naltam.com/archive/2026/g3/10), 동아일보 수능 공개 원본. 출처별 이용권리는 **NOT_VERIFIED**, 유료 재제공 허가로 해석하지 않는다.
- 남은 자체 확보: 2024 시행 수능 외국어 문제 8과목·해설 6과목, 영어 음원 실파일 및 문항 시간구간. Box landing 링크 발견을 음원 확보로 처리하지 않았다. Owner 수동 분류/파일명 변경은 요구하지 않는다. 아직 자체 확보 불가능으로 확정하지 않았으므로 Owner 추가 요청 목록을 확정하지 않는다.

### Pilot와 정확도 게이트

기존 10과목군·20PDF·290문항 범위만 재처리했다. 텍스트/좌표 우선, 선택과목 구역 구분, 동일 baseline 정답표 제외, 소수 숫자 제외, 다중 페이지/열 segment와 공통 지문 참조, 정답/배점 대조, SHA256·content revision 기반 캐시를 구현했다. 브라우저에서 원본/추출 표시와 NEEDS_FIX 저장을 확인했으며, 국어 1번의 다음 열 머리말 포함 오류를 발견해 공통 header 경계를 수정했다. 마지막 좌표의 전체 시각 재검수는 미완료다.

| 실측 | 결과 / 의미 |
| --- | --- |
| 문제·해설 영역 후보 연결 | 289/290 = 99.66%; **정확도가 아님** |
| 해설 텍스트 정답 대조 MATCH | 180/290; 나머지는 오류/문자 인코딩/근거 미확정 분리 필요 |
| 명시 배점 대조 MATCH | 149/290; 표시 없는 배점을 임의 2점으로 확정하지 않음 |
| 자동 좌표 처리 | 9.93초, 이 Pilot/현 로컬 환경 |
| PNG 생성 | 15.04초, 863파일, 63,614,386 bytes |
| 공통 segment 참조 | 237참조→동일 source+좌표 후보 65개; 캐시 재사용이며 물리 문항 동일성 승인이 아님 |
| 시각 정확도·공통 지문/해설 정확도·수정률 | NOT_TESTED; 전체 모집단 비율을 주장하지 않음 |
| 승인 문항 / 운영 공개 | 0 / 0 |

수학 8번 해설 heading은 텍스트 추출만으로 잡히지 않았다. OCR/시각 좌표 보정, 다중 페이지·선택과목·그래프/범례·공통 블록의 표본 전체 대조가 남는다. **전체 19,535행 추출 확대 HOLD**. 이 수를 실제 고유 문항 수로 보고하지 않는다. 물리 문항/본문 revision/정답 revision 계보와 검수된 공통 블록 병합은 미완료이며 **실제 고유 문항 NOT_VERIFIED**이다.

단순 동일 mix 선형 추정은 전체 PNG 약 **4.29GB** (PDF/음원/중간 파일 제외), 자동 처리 약 **28분**이다. 실제 구축 소요시간 예측이 아니라 현재 290개 표본의 기계 처리 외삽이다. 사람 검수·좌표 수정 시간이 측정되지 않아 전체 완료 일정은 NOT_TESTED. 검수 1~3분/문항을 가정하면 약326~977인시이나 **실측 추정이 아니다**. 검수 전 물리 중복 제거 절감량은 0으로 가정한다. 동일 source·좌표 캐시만 멱등 재사용한다.

### 로컬 검수 도구

격리 checkout의 `tool/wrong_note_content/review.py`와 `review.html`: 시험·과목/문항 선택, 원본 PDF, 문제/공통 지문/해설, DB 정답/배점, normalized 좌표 JSON 편집, 해당 segment 재생성, APPROVED/NEEDS_FIX/HOLD, SQLite append-only 검수 이력·진행률. 원본 SHA 변경 및 좌표 변경 후 승인 재사용 차단, CAS 충돌·event replay 검증. 127.0.0.1 전용·임시 token·Origin 검사. 기술 승인에도 publication_allowed=false를 유지한다. Owner 원본과 검수 state 경로를 분리한다.

로컬 실행 (출력된 token URL을 연다):

```sh
cd /Users/woojinchang/.codex/worktrees/wrong-note-content-20261210/legendstudy-app
/private/tmp/ls-content-venv/bin/python tool/wrong_note_content/review.py --manifest /Users/woojinchang/development/legendstudy-content-work/20261210-v2/pilot/review-input.json --state /Users/woojinchang/development/legendstudy-content-work/20261210-v2/review-state --port 8766
```

현재 venv는 로컬 임시 경로이므로 장기 사용 시 PyMuPDF 설치 환경을 유지해야 한다. 자동 pipeline은 `refine.py`, `refresh_resources.py`, `refine_mapping.py`, `map_acquired.py`, `measure_pilot.py`로 분리했다. 2027 입력에서도 catalog/manifest가 바뀌면 재사용 가능하나 모든 신규 판형 자동 지원을 보증하지 않는다. 이번 공개 원본 탐색 목록은 시험별 adapter이며 추출 공통 로직과 분리한다.

### 무료 오답노트 Phase2 — 콘텐츠와 독립, 운영 미적용

`lib/features/wrong_notes/wrong_notes.dart`에 Native 목록·응답 오답/미응답/전체·소수 배점·반복 횟수·복습 상태·원본 연결 callback·pagination·오류 재시도를 구현했다. 프리미엄 PDF/이미지 없이 동작하는 후보이다. `supabase/candidates/wrong_note_phase2/candidate.sql`은 기존 불변 답안/응시에서 파생 조회하고 복습 event만 새로 저장하는 **로컬 검증 후보**이며 자동 적용 migration이 아니다.

`is_correct=false` 기준·all-credit 정답 제외, 실제 재응시별 발생 집계, 동일 event 멱등성, revision CAS, auth.uid owner RLS, 권한 최소화, 계정 전환 후 늦은 응답 폐기, 원 점수 불변을 검증했다. 성적 삭제 시 다른 응시가 남으면 복습 이력 보존, 마지막 근거 소멸 시 orphan 복습 이력 삭제를 후보 정책으로 구현했다. 기존 7개 보존 질문 답변을 계승하며 새로운 운영 수집/배포 승인으로 해석하지 않는다.

**Phase2 전체 완료 아님:** 앱 수능LAB/채점결과/성적상세/학습 진입 경로, 시험·과목별 필터, host 인증 lifecycle 연결, 실제 서버 RPC 적용 및 실기기 E2E는 미완료. 현재 RPC가 운영에 없으므로 이 화면을 운영 route에 노출하지 않았다. 별도 배포 승인 전 production 실행 금지. APP90 코드를 재빌드/병합하지 않았다.

### 검증 및 다음 단계

Python pipeline/review **25 PASS**; 폐기 가능한 로컬 PostgreSQL17 **24 assertion PASS**; Flutter 새 모듈 **4 PASS** (320px·200%, 소수 배점, 계정 전환 지연응답, 같은 event 재시도); 해당 모듈/test Analyze PASS. 전체 앱 회귀나 실기기 PASS로 확대하지 않는다. 첫 실행의 구형 Dart3.8 환경 오류는 Flutter3.47 도구로 수정해 검증했다.

다음 순서: (1) 103개 unresolved mapping 근거 보완 및 외국어/음원 자체 확보 (2) 수학 OCR/좌표 및 대표 유형 시각 검수·오류수정 (3) 검수 소요시간/정확도 표본 기록 (4) 승인된 동일 물리 문항/공통 블록 계보와 저장량 산출 (5) 확대 게이트 재판정 (6) 무료 Phase2 host 연결·시험/과목 필터·계정 lifecycle 검증. 권리 검토와 운영 배포/소급/결제는 각각 별도 승인이다.


## 2026-12-10 Pilot 품질 검증 및 무료 Phase2 진입 연결

**전체 PARTIAL / 무료 Phase2 격리 구현 IMPLEMENTED·TESTED / 운영 DEPLOYMENT_PENDING.** 공식 main 6c4e95c1을 fetch 재확인했다. 격리 구현 [dd72736c](https://github.com/LC3808/legendstudy-app/commit/dd72736c), 추가 원본 근거 [959b79fa](https://github.com/LC3808/legendstudy-app/commit/959b79fa), branch `codex/wrong-note-phase2-quality`. APP90 59aaab2f, 원본 폴더, 배지/채점 운영, 출시 산출물 변경0. 이 절은 직전 후보의 미완료 진입 경로와 성적 삭제 정책을 갱신하며 과거 기록을 삭제하지 않는다.

### 무료 Phase2 구현·보존 계약

수능 LAB `나의 오답노트`, 실제 채점 결과 `이번 시험 오답 확인`, 성적 기록 상세 `해당 시험 오답 확인`, 학습 탭 `누적 오답 및 복습`을 같은 Native `/wrong-notes` host·repository·화면으로 연결했다. 결과/상세는 attempt 필터, 메인은 시험·과목·응답 오답/미응답 필터를 사용한다. 5개 하단 탭과 기존 디자인을 유지한다. `WRONG_NOTE_ENABLED` 기본 OFF이므로 미설치 RPC를 운영에 노출하지 않는다. 기존 무료 원본 자료 route를 재사용하며 계정 전환·만료 후 늦은 응답과 navigation을 폐기한다.

Owner 최신 요구 **성적 삭제 후 오답 보존**에 맞춰, 마지막 attempt 삭제 시 orphan 복습 삭제라는 이전 후보 정책을 교체했다. 기존 답안을 평소 중복 저장하지 않고 삭제 직전에 오답 근거만 별도 불변 archive에 보존한다. accepted answers 미보존은 NULL 그대로 보존하고 UI에 `정답 근거 미보존`으로 표시한다. 원 점수·등급은 변경하지 않는다. 개별 오답 삭제는 append-only `deleted` event로 목록에서 숨기고, 이후 새 실제 응시에서 다시 틀리면 다시 나타난다. 이는 개인정보 완전 삭제가 아니며 auth 계정 삭제는 archive/review 이력을 cascade 삭제한다. 삭제 진행 계정의 source purge에서는 archive를 새로 생성하지 않는다.

보존 전략 일곱 질문 적용: (1) attempt 제출 시점·복습/삭제 event 기록 시점·revision 분리, (2) immutable 답안 snapshot과 삭제 전 최소 archive로 근거 보존, 없는 답안은 생성하지 않음, (3) 복습·숨김 event append-only/CAS, 원점수 UPDATE 없음, (4) auth.uid owner 및 lifecycle/RLS 유지, (5) Learning 사실이며 입시 Decision/Outcome으로 전용하지 않음, (6) 본인 조회만 허용·계정 삭제 cascade·운영 적용 전 retention/고지 검토, (7) 반복 횟수·현재 복습 상태는 source/event 파생 조회. 과거 제목 snapshot이 없으면 현재 Catalog 제목 fallback이며 과거 명칭까지 복원했다는 뜻은 아니다.

`supabase/candidates/wrong_note_phase2/candidate.sql`은 **폐기 가능한 로컬 DB 후보**다. 3개 조회/상태 RPC 및 source/archive/event 권한을 검증했다. 운영 적용·기존 기록 소급·실기기 서버 E2E는 미실행이다. 후보 SQL 파일 존재를 DB 배포로 해석하지 않는다.

### 실제 Flutter 검수판·테스트

- Flutter **90 PASS**: 오답 모듈·실제 host 진입/attempt 필터·기존 채점/성적 회귀. 10개 화면을 390px 및 320px/200%에서 검증했다. 실제 Flutter native widget renderer이며 실기기 검수는 아니다.
- 로컬 PostgreSQL17 **48 assertion PASS**: 응답/미응답, all-credit 제외, 복수정답·소수점, 재응시·동일 attempt 파생 중복 방지, review CAS·동일 event 재시도, 복습 이후 다시 오답, 계정 격리/lifecycle, 성적 삭제 archive, 개별 숨김/재응시 재노출, 65개를 50+15 pagination, 원점수 보존.
- Python **31 PASS**: 기존 테스트 보존, 전각 문항번호, 다단 공통지문, 수식 시작, elective 경계, 마지막 문항 다음 페이지 및 첫 페이지 다음 단 이어짐 회귀 추가.
- 변경 Dart 7개 대상 **Analyze PASS**, git diff 공백 검사 PASS. 앱 전체 테스트/실기기/운영 원본 링크 E2E는 이번 PASS에 포함하지 않는다.
- [테스트·이미지 해시 메타데이터](https://github.com/LC3808/legendstudy-app/tree/959b79fa/data/wrong_note_content/20261210-quality). 로컬 검수판 `~/development/legendstudy-content-work/20261210-v3/flutter/review-board.png`; 같은 폴더의 `01-lab-entry.png`~`10-history-entry.png` 개별 이미지. 모든 화면 **합성 데이터** 표시. 원본 PDF/대용량 이미지는 Git 미포함.

### Pilot 시각 발견과 공통 추출 수정

290개 전체의 문제·해설 crop를 v3.2/v3.3 이력에 걸쳐 실제 보았으나, **290개 전체 원본+공통지문+최신 revision 승인 완료가 아니다**. v3.2 280개 crop 검수 기록, v3.3 국어1~10 및 오류 수정9개 재확인19개 기록을 revision별 저장했다. 변경된 좌표에 과거 승인을 자동 이식하지 않았다. 최신 승인 **0**, 공개0. 순수 문항당 검수 시간은 미측정이며 SQLite seconds=0을 0초 검수 실적으로 해석하지 않는다.

실제 발견: 국어 공통지문의 다음 열 시작 누락, 수학 전각8번 heading 미검출/분수·지수 상단 경계, 다른 선택과목 정답표 혼입, 통합사회5·11/통합과학8·17의 다음 단 해설 누락, 한국지리20·지구과학20·통합과학25·일본어30의 마지막 다음 페이지 해설 누락, 수학28 해설 우측 수식 경계. 공통 anchor/열/section/페이지 경계를 수정하고 **Pilot 전체를 재처리**했다. 수정9개를 다시 열어 복원된 내용 확인. 지구과학2·13 그래프 상단은 원본과 대조해 경계 의심을 확인했으나 해설 원본 전체 승인으로 확대하지 않는다.

머리말·꼬리말/과도한 빈 공간 혼입, 모든 공통 블록·선택과목·정답/배점의 최종 원본 대조는 남는다. 과목별 정확도·공통지문 연결 정확도·수정률은 **NOT_VERIFIED**, 영역 연결률을 대신 쓰지 않는다. 기존 국어/수학 과거 일부 승인 기록도 새 revision의 승인 수에 넣지 않는다.

| 최신 layout-v3.3 실측 | 값 |
| --- | --- |
| 문제·해설 영역 연결 | 290/290 (100%; 정확도 아님) |
| 해설 텍스트 정답 MATCH / 명시 배점 MATCH | 186/290 / 149/290 |
| 자동 좌표 처리 | 22.81초, 약0.079초/문항 |
| 최초 PNG cache 생성 | 16.96초, 약0.058초/문항 |
| segment 참조 / 고유 캐시 key | 1,108 / 908 |
| 공통 segment 참조 / 고유 좌표 후보 | 274 / 74 |
| 참조별 중복 저장 가정 / 실제 캐시 | 90,653,534 / 67,418,247 bytes |
| 좌표 캐시 재사용 절감 | 23,235,287 bytes (약25.63%) |
| 고유 물리 문항 / 검수 승인 공통 블록 병합 | NOT_VERIFIED / 0 |

캐시 절감은 source SHA+정확 좌표+렌더 설정 일치로만 계산했다. 다른 PDF의 문항을 번호/파일명/hash만으로 병합하지 않았다. 19,535행을 실제 고유 문항이라고 보고하지 않는다. 현재 mix 선형 외삽 PNG 약4.54GB, 좌표+렌더 약45분이나 오류/여백 포함 기계 추정이며 PDF/음원/검수/재수정 제외다. 실제 전체 구축 완료 시간·문항당 검수 시간은 미확정. **전체 확대 HOLD**, 최신 원본·공통블록·답/배점 검수 완료 유형부터 단계 확대한다. 권리 확인은 기술 승인과 별도다.

### 잔여 매핑·원본 확보

READY **662/765 (86.54%) 유지**, PARTIAL62/UNMATCHED41. 기존 READY 재조사 없이103개만 원인 분류했다. 중복 사유 포함: 해설 내부 식별/variant63, 문제 내부 식별/variant19, 해설resource binding14, 문제resource binding3, Catalog subject_id NULL27. 후보를 확보했다고 검수 게이트를 완화하거나 운영 Catalog를 수정하지 않았다.

추가로 2024 시행/2025학년도 수능 제2외국어·한문 합본45쪽31,327,456bytes를 [Daum 공개 원본](https://search1.daumcdn.net/search/suneung_2025/2025_8_A_0.pdf)에서 확보했다. 9과목 첫 페이지 내부 제목을 시각 확인했으며 문제+정답표이지 상세 해설이 아니다. 이어 [공개 첨부 페이지](https://dreamtory.tistory.com/245?category=1386530)에서 누락 문제8개와 상세 해설6개(러시아·베트남·스페인·아랍·중국·프랑스)를 확보: **14PDF/83쪽/27,041,572bytes**. 문제8개는 합본의 해당4쪽 전체 렌더 픽셀과 일치, 해설6개는 내부2025학년도/과목/상세해설을 직접 확인. 기존 key/exam_subject/resource ID에 로컬 후보로 연결했지만 subject_id NULL 및 revision 근거가 남아 READY 승격 안 함. 다른 경로의 HTTP403 실패를 성공으로 덮어쓰지 않았다.

직전30개 추가PDF는 보존한다. 이번15개 추가 확보와 합쳐 **45개 다운로드 파일**이며 내용 중복을 제외한 고유 원본 수는 아니다. 새 후보 반영 후765개 key 모두 문제/해설 후보가 있으나 **정밀 확보율100%라는 뜻은 아니다**. 원본 파일 추가 요청은 현재 확정0; 기존 후보 식별/매핑 작업을 Owner 수동 분류로 전가하지 않는다. 잘못된 생활과윤리 Owner 원본 격리 유지.

영어 음원은 여전히 실파일/문항 시간구간 미확보. 기존 Catalog listening_audio41개와 대본10개 metadata를 재사용할 수 있으나 landing URL을 음원 확보로 처리하지 않는다. Pilot 수능 audio/script resource 직접 연결 조회는0행, 2027학년도6·9월 audio는 Box landing만 확인. 읽기 문항은 독립 구축 유지. 제2외국어 수능만/직업탐구 제외 유지.

### 미완료와 다음 승인 경계

1. 최신290문항 전체 원본·공통블록·답/배점 시각 승인과 시간 측정, 잔여 머리말/꼬리말 정돈. 과목별 실제 정확도를 확보하기 전 전체 구축 금지.
2. 103개 정밀 매핑, Catalog27개 NULL 보정 설계 및 revision 대조. 운영 Catalog 수정은 별도 승인.
3. 고유 물리 문항/본문·정답 revision 계보와 검수된 블록 중복 제거. 숫자 임의 확정 금지.
4. 무료 후보의 운영 SQL/RPC 적용, retention/개별 숨김 정책 고지, feature flag 활성화 및 실기기 E2E는 별도 승인. 기존 성적 소급도 별도 승인.
5. 콘텐츠 권리 확인·프리미엄 공개·결제 활성화는 별도 승인. 이번 작업은 운영 쓰기/소급/결제/출시 파일 변경0.


## 2026-12-10 삭제 계약 승인 및 Pilot 원본 대조 후속

**PARTIAL.** Owner가 복습 완료/숨김·복원/명시적 삭제 구분을 승인했다. 격리 후보 [2e3c11c9](https://github.com/LC3808/legendstudy-app/commit/2e3c11c9)에 구현·검증했으며 운영 미적용이다. 위 959b79fa의 `deleted`=숨김 설명은 당시 후보 이력이고, 현재 계약은 이 절로 대체한다. 4개 진입 경로와 APP90·원본·운영 성적/배지는 보존한다.

### 승인된 삭제 계약과 무료 Phase2 회귀

- 복습 완료는 상태 변경, 숨김은 가역적인 기본 목록 제외다. 숨긴 목록/복원 기능을 분리했고 새 실제 응시에서 다시 틀리면 자동 재표시한다.
- 명시적 삭제는 해당 사용자·key revision·문항의 오답 archive와 복습 이력을 제거한다. 원래 성적/답안은 변경하지 않는다. 이전 attempt 재처리·원천 성적 삭제로 부활하지 않도록 최소 suppression marker(삭제시각·차단 attempt ID·revision·멱등 event ID)를 유지한다. 새 실제 응시만 새 발생 이력으로 시작한다. 이는 원래 시험 기록 전체 삭제가 아니다.
- 계정 소유권/lifecycle, RLS, CAS·event 재시도·삭제 후 replay 차단, 성적 불변, 계정 삭제 cascade를 보존한다. 문항 동일성은 검증 전까지 기존 key revision+문항 번호 단위이며 다른 revision을 임의 병합하지 않는다.
- 최신 제품 변경 기준 Flutter 전체 **2,869 PASS / 9 SKIP**, 전체 Analyze PASS. 이후 테스트만 추가해 숨김→복원→삭제 UI 집중 **8 PASS**(중복 포함), 실제 Flutter render **20 PASS/10화면**. 전체 2,870 실행으로 합산 보고하지 않는다. 최초 전체 회귀의 ProviderScope 누락 fixture 2건은 실제 host와 같은 scope로 수정했고 기존 assertion을 약화하지 않았다.
- 폐기 가능한 PostgreSQL17 **76 assertion PASS**: 명시적 삭제 실제 이력 제거, 오래된 attempt replay 차단, 새 응시만 발생1부터 재생성, 권한 격리 및 정확한 packaged stop/resume 실행 포함. Python **33 PASS**, diff 검사 PASS.
- [검증·이미지 SHA 증거](https://github.com/LC3808/legendstudy-app/tree/2e3c11c9/data/wrong_note_content/20261210-quality). 기존 Flutter 통합판은 보존. 최신 개별 합성 Native 화면은 `~/development/legendstudy-content-work/20261210-v3/flutter-contract-approved/01-lab-entry.png`~`10-history-entry.png`이며 상세에 숨김/삭제가 각각 표시된다. 실제 기기 검증과 구분한다.

### 운영 적용 준비와 최신 읽기 전용 소급 후보

[SQL 승인 패키지](https://github.com/LC3808/legendstudy-app/tree/2e3c11c9/supabase/candidates/wrong_note_phase2): preflight/dry_run → 별도 승인 → candidate 트랜잭션 → verify 및 원천 fingerprint 재대조. package.json에 각 SQL SHA256, 중단/재개, 미검증 gate를 기록했다. stop은 RPC EXECUTE를 끄고 archive trigger/기존 기록을 보존한다. 재개는 원인·함수 해시·승인 범위를 확인한 뒤 수행한다. 삭제 계약 승인은 운영 Migration/소급 노출 승인이 아니다.

2026-12-10 **23:20:15 KST** 운영 SELECT 집계: 38응시/7사용자/답안1,130행, 완전 답안38응시. 응답 오답215+미응답246=**발생461건**, 사용자/key revision/문항별 **339개**. 오답 question ID/accepted snapshot 누락0, 시험 메타 snapshot 없는 응시30개는 현재 Catalog fallback 한계다. 운영 candidate table 미설치. `production-dry-run.json`과 `dry_run.sql`에 counts 및 SHA256을 보존한다. 개인정보·실제 답안은 반출하지 않았다.

원천 fingerprints: attempts `8b92cdb4eda7ebad52990a7e21a59b314a23d6eb855d1118da3425557c30d99e`, answers `4c03282f3656ead30f41768716378f8e46bdd8620b33b8f1c7f3617073afa324`, snapshots `6da1b845181be0690ed6362bbdad147936079b5d5422393f7d01e1177fb251c1`. 적용 직전 신규 정상 응시로 달라질 수 있으므로 다시 산출한다. 339는 개인 오답 항목 수이며 콘텐츠 전체의 고유 물리 문항 수가 아니다. 파생 조회 방식이므로 과거 오답을 INSERT하는 소급 작업은 필요 없지만 기존 38응시가 노출되는 운영 적용 자체는 별도 승인이다. **운영 전체 schema clone/실기기 서버 E2E NOT_TESTED**, 패키지를 배포 준비 완료로 확대하지 않는다.

### Pilot 실제 원본 대조와 공통 로직 개선

일본어 v3.3 원본 문제4쪽/해설12쪽과30개 crop 대조: 본문·선택지·그림/해설 완전성30/30, 정답30/30 일치. 명시1점10개 일치, 미표기 기본배점20개와 문제 원본 revision 증거가 남아 **최종 승인0**. 비교 batch67.352초는 원본 문제 사전 열람·기록·revision 검증을 제외하므로 문항당 전체 검수 시간으로 쓰지 않는다. 7문항(5/8/11/14/18/22/26)의 다음 열 머리말 혼입을 발견했다.

공통 로직을 `layout-v3.4`로 개선: 열에 걸친 머리말 bbox, 상단 가로 rule 및 양 열 첫 anchor 정렬을 이용해 잘못 추가된 빈 continuation segment를 제외했다. 해설 continuation에는 이 생략 규칙을 적용하지 않는다. 290개 전체 재처리 및 합성 회귀2건 추가. 바뀐 revision에 과거 승인을 자동 이식하지 않았다. 개별 수정 재확인은 제한된 범위이며 전체290 최신 원본 검수 완료가 아니다.

v3.4 국어 공통 지문 **4블록(1–3,4–9,10–13,18–21)**을 실제 원본과 비교했다. 17문항에 연결되는 단일/두 단/두 페이지 지문 본문과 마지막 문장·주석은 보존되어 있다. 일부 머리말·쪽번호·꼬리말 혼입은 잔여 오류로 기록했다. 이는 공통 문제 블록 부분 검수이며 연결된17문항의 문제·해설·정답 전체 승인으로 계산하지 않는다. 근거 `shared-visual-v34.json`; 순수 검수 시간은 미측정이다.

| layout-v3.4 실측 | 결과 |
| --- | --- |
| 영역 연결 / 최종 승인 | 290/290 / 0 |
| 텍스트 정답 / 명시 배점 MATCH | 186/290 / 149/290 (시각 정확도 아님) |
| 자동 좌표 / PNG cache 생성 | 22.93초 / 15.67초 |
| 참조 segment / 고유 cache | 1,012 / 815 |
| 중복 참조별 저장 가정 / 실제 cache | 90,168,424 / 66,935,039 bytes |
| 공통 segment 참조 / 좌표 cache 후보 | 270 / 73 |
| 실제 고유 물리 문항 / 과목별 전체 정확도 | NOT_VERIFIED / NOT_VERIFIED |

동일 source SHA+좌표+렌더설정 캐시 절감23,233,385bytes는 검수된 문항 병합이 아니다. 19,535행 전체 선형 외삽 약4.51GB/기계 처리43.3분은 PDF·음원·시각 검수·수정 시간을 제외한 잠정치이며 전체 완료 ETA가 아니다. 실제 고유 문항/본문 revision/공통 해설 병합 증거는 아직 미확정이다. 정확도 검증 부족으로 전체 확대 HOLD 및 공개0을 유지한다.

### 정밀 매핑 증분과 실제 미완료

기존662개는 보존. 2025 시행/2026학년도 6월 모의평가 **경제·정치와법·사회문화** 해설 첫 페이지 내부 연도·월·과목·상세해설을 실제 확인하고 기존 resource binding에 연결해 **665/765 READY(86.93%)**, PARTIAL59/UNMATCHED41, 잔여100개로 갱신했다. 파일명 추정에 의한 승격이 아니다. 화법과작문 후보에 연결된 언어와매체 전용26쪽 해설은 선택과목 불일치 gate를 유지했다. 외국어 추가8문제/6해설의 기존 로컬 연결과 Catalog subject_id NULL27개·revision 미확정은 그대로이며 운영 Catalog 보정0.

Owner 추가 제공 확정 요청0은 자료가 모두 검증됐다는 뜻이 아니다. 남은100개 내부 식별/variant/resource/Catalog 근거 대조를 계속해야 한다. 전체290 최신 시각 검수·과목별 정확도·문항당 실제 검수 시간·실제 물리 고유 문항 수·영어 음원 문항 연결은 미완료다. 무료 Phase2 운영 Migration/역사 기록 노출/feature flag 및 실기기 E2E, 유료 콘텐츠 권리·공개·결제는 각각 별도 승인 경계를 유지한다. 운영 DB 쓰기·원본 수정·APP90 산출물 변경0.


## 2026-12-11 오답 상세 버튼 간격

Owner 피드백에 따라 격리 [59fb53e9](https://github.com/LC3808/legendstudy-app/commit/59fb53e9)에서 원본 보기→복습 완료12dp, 복습 완료→숨김20dp, 숨김→삭제8dp 여백을 추가했다. 동작·삭제 계약·터치 영역은 유지한다. 기존 집중28테스트 PASS(320px/200% 포함), 변경 파일 Analyze PASS, 실제 Flutter 합성 상세 화면 시각 확인. 새 렌더 `~/development/legendstudy-content-work/20261211-button-spacing/07-detail.png`; 기존 검수판 보존. 이번 간격 수정에 전체 회귀 재실행/운영 DB/APP90 변경 없음. Pilot 잔여와 운영 미적용 상태 유지.


## 2026-12-11 수학 대표 시험 기술 검수 완료

**전체 작업 PARTIAL / 대표 수학 시험 기술 검수 DONE.** 격리 [14441736](https://github.com/LC3808/legendstudy-app/commit/14441736), 공통 추출 수정 [e5c9ff7b](https://github.com/LC3808/legendstudy-app/commit/e5c9ff7b). 무료 Phase2 제품 코드·기존 PASS·버튼 간격을 보존했다. 이번 변경은 로컬 콘텐츠 처리/검수 근거이며 운영 DB·소급·APP90 산출물 변경0이다.

### 실제 원본 대조 범위와 결과

2026 시행/2027학년도 수능 수학 미적분 홀수형 key `1f46111f-cec4-5ec3-9463-16aedefc06c3`의 공통1–22·미적분23–30 전체30문항을 원본과 v3.4/v3.5 추출물로 대조했다. 원본 문제14쪽(다음 선택과목 경계2쪽 포함), 상세 해설21쪽을 실제 열람했다. 문제 조건·선택지·수식·그래프·내부 조건상자·다중 열/페이지 해설·정답/명시배점30/30을 확인했다. 독립 공통 지문은 해당 수학 표본에 없다. 30개 기술 APPROVED를 기존 ReviewStore의 revision별 이벤트로 저장했으며 **publication_allowed=false, 권리 NOT_VERIFIED, Owner 공개 승인 없음**이다. 나머지260문항은 승인하지 않았다.

최초 결과에서 의미 내용의 누락은 발견하지 않았지만 여백·쪽 장식·다음 선택과목 안내가 남았다. 최초 의미 완전성30/30은 정돈된 최종 콘텐츠 정확도와 다르다. 최초 엄격한 장식/레이아웃 무결점률은 별도 정량화하지 않았으므로 NOT_QUANTIFIED로 남긴다. 수정 후 이 대표 시험의 기술 검수30/30이며 다른 시험/과목 정확도로 확대하지 않는다.

`layout-v3.5`: 수학 두 단 문서에서 실제 glyph/vector/image 범위와 페이지 가로선을 사용해 빈 continuation·머리말·꼬리말을 제거하고 다음 선택과목 경계를 차단했다. 해설의 왼쪽 수식은 페이지 중앙보다 오른쪽까지 이어질 수 있어 다음 열 시작점을 기준으로 보존했다. 검수 중 Q9의 dt가 잘리는 중간안을 발견·수정 후 재확인했으며 해당 회귀 테스트를 추가했다. 개별 좌표 수동 수정0, 공통 로직에 따른30문항 좌표 변경. 전체290 재처리에서 다른260문항 좌표/공통블록 불변을 확인했다. Python **37 PASS**, diff 검사 PASS. Flutter/SQL 제품 변경이 없어 전체 회귀/빌드는 반복하지 않았다.

### 실측과 제한

| 항목 | 실측 |
| --- | --- |
| 원본+최초 추출 비교 batch | 279.455초 |
| 수정본 비교 batch(재생성 포함) | 241.140초 |
| 합계/문항당 batch 환산 | 520.595초 / 17.35초 |
| 전체290 좌표 재추출 | 26.055초 |
| 수학30 cold cache 생성 | 0.997초 |
| 최종 참조 PNG / 실제 bytes | 92 / 4,229,898 |
| 자동 텍스트 정답 MATCH / 실제 시각 정답 일치 | 21/30 / 30/30 |
| 최종 기술 승인 / 운영 공개 | 30 / 0 |

시간은 에이전트 도구 호출 사이의 batch 경과 시간이며 인간 개별 문항 노동시간·공통 로직 수정 전체 시간으로 해석하지 않는다. 최종92 PNG만 집계했고 이전 중간안33개 stale cache는 합산하지 않았다. 수학 표본을19,535행에 단순 적용하면 cache약2.75GB, 비교batch약94.2시간이나 **과목 구성·실제 고유 문항·수정/권리 작업이 달라 전체 구축 ETA가 아니다**. 기존 혼합 Pilot4.51GB 추정도 실측 전체치가 아니다. 전체 구축 소요시간은 미확정이다.

검증된 이 표본 내 물리 문항은30개다. 전체19,535행의 고유 물리 문항 및 revision 간 병합은 아직 NOT_VERIFIED이며 숫자/파일명만으로 병합0. 같은 수학 레이아웃의 다음 표본부터 단계적 검증 가능하며, 다른 유형의 일괄 확대는 보류한다. 한국사·영어·국어·탐구 전체 기술 승인과 공통 지문 검수는 후속이다.

[문항별 좌표·revision·검수 체크·이미지 SHA 및 테스트 근거](https://github.com/LC3808/legendstudy-app/tree/14441736/data/wrong_note_content/20261211-math). 실제 로컬 검수물 `~/development/legendstudy-content-work/20261211-math/compact/01.png`~`30.png`, `cache-final/review.sqlite`, `technical-review.json`에 보존. 대용량 이미지/PDF는 Git 미등록.

### 잔여 매핑과 무료 운영 적용 준비

READY665/765 보존, 신규 READY0, 잔여100. 중복 가능한 원인 집계: 해설 내부 식별/variant60, 문제 식별/variant19, 해설 resource 연결14, 문제 resource 연결3, Catalog subject_id NULL27. 모두 원본 후보는 있으나 후보 존재를 확보 완료로 처리하지 않는다. 2026년10월 다수 해설은 내부 시행 식별이 부족하며 파일명만으로 승격하지 않았다.

2025년3월 고2 한국사 해설 후보 SHA `0fa73bce7776b533b144f23230ea273cccc224a8ab9aa7bbe564417420816645`를 실제 열람하니 생활과윤리/윤리와사상 해설 한 쪽(인쇄17쪽)이며 한국사 내용이 없었다. 파생 `mapping-manifest.json`에서 해당 연결만 quarantine·variant=false로 기록했다. 원본/다운로드 파일 삭제·이동·수정0, 기존 잘못된 생활과윤리 원본 격리도 유지. Owner 추가 자료 확정 요청0이나 이는 누락 해결이 아니다. 정확한 대체 한국사 해설 확보 및 나머지 근거 대조는 미완료다.

무료 Phase2 preflight/candidate/verify/dry_run/stop/resume 6개 SQL SHA256이 승인 패키지와 일치한다. 이전76 SQL assertion·계정 삭제 cascade·기존 성적 보존/old attempt suppression 근거 유지. **운영 전체 schema clone·APP90 사용자 서버 E2E NOT_TESTED**, Migration/과거 오답 노출/flag 적용 APPROVAL_PENDING. 마지막 live dry-run은12/10 23:20:15 KST의38응시/461발생/339개이며 이번에는 새 운영 조회로 갱신하지 않았다. 실제 적용 직전 fingerprint 재산출 필수. 운영 적용 준비 전체 완료로 보고하지 않는다.


## 2026-12-11 한국사 기술 검수 및 수학 증분 생산

**전체 PARTIAL.** 격리 [94c8b787](https://github.com/LC3808/legendstudy-app/commit/94c8b787). 무료 Phase2 제품 구현·기존 Flutter2,869PASS/9SKIP·Analyze·76SQL, APP90 산출물 및 운영 상태 보존. 이번 수정은 콘텐츠 추출기와 검수 증거이며 운영 DB 쓰기/소급/공개/결제0이다. [문항별 검수·원천·테스트 증거](https://github.com/LC3808/legendstudy-app/tree/94c8b787/data/wrong_note_content/20261211-expansion).

### 한국사 대표 시험 전체 검수

2026 시행/2027학년도 수능 한국사 key `033cd045-f812-5337-a409-12f51c19912e`의 문제4쪽·해설8쪽, 기존20개 crop 및 수정20개 crop을 실제 열람·대조했다. 사료·사진·지도·연표·5개 선택지 및 Q3/6/9/14/17의 다중 페이지 해설을 확인했다. 정답20/20 일치. 명시3점10문항은 PDF와 대조했으며, 미표기2점10문항도 기존 [EBS 배점 원천](https://www.ebsi.co.kr/ebs/xip/xipa/retrieveWrongAnswerNoteList.ajax?irecord=202611193&paperId=27903605&isCorrect=)을 재취득해 검증했다. SHA256 `a9dee627d602d69f55583e9d6d95c6e8609f1e01ae33762504f5e6d986ca3977`이 기존 points_source_digest와 동일하고 정답·배점20개 모두 DB와 일치한다.

원본 SHA·content revision별 **20문항 기술 APPROVED**를 기존 ReviewStore에 기록했다. 실제 검수는 제공된 홀수형 원본에 한정하며 다른 인쇄 variant의 동등성을 승인한 것이 아니다. 권리 NOT_VERIFIED/공개 승인 없음/publication_allowed=false. 기존 수학30과 합쳐 기술 승인50이며 나머지 기존 Pilot240 및 새 수학90의 기술 승인은 미완료다.

최초 의미 완전성20/20이지만 쪽번호·구분선·빈 continuation·마지막 확인사항을 공통 정리 로직으로 제거했다. 최초 엄격한 레이아웃 무결점률은 NOT_QUANTIFIED. 수정 후 내용/해설/정답·배점20/20, 개별 좌표 수동 수정0, 공통 로직 영향20개. 기존 승인 수학30은 기계적 좌표 대조에서 변경0이므로 기존 revision/승인을 보존하고 불필요한 시각 재검수는 하지 않았다.

실제 로컬 검수물: `~/development/legendstudy-content-work/20261211-expansion/history/compact/01.png`~`20.png`, `cache-approved/review.sqlite`. 최종45PNG **4,370,231bytes**, cold render **0.981초**, 좌표 추출 **1.628초**. 수정본 검수 batch **60.351초**는 렌더와 꼬리말 수정이 포함되며 최초 원본 대조/배점 원천 취득을 제외한다. 순수 문항별 시각 노동시간 및 전체 수정시간은 미측정이므로 이를 전체 구축 ETA로 외삽하지 않는다. 기존 수학520.595초도 원본+최초/수정본 batch 합계이며 순수 검수/수정 시간으로 분해할 수 없다.

### 수학 확대와 공통 오류 수정

고1 2025년10월 공통30, 고2 2025년9월 공통30, 고3 2025년3월 공통+확률과통계30을 별도 격리 추출했다. 최초 연결82/90에서 고3 선택8문항의 해설이 중복/미확정이었다. `layout-v3.6`은 `[확률과통계]` 등 대괄호 제목과 3단 문서의 열→세로 읽기 순서를 반영하며, 동일 높이의 실제 세 열 제목을 정답표로 오인하지 않도록 구분한다. 분리된 `③12.` 정답표의 회귀도 테스트했다. 한국사는 기존 glyph/vector/image 정리 함수를 검증한 2단 문제/1단 해설에 재사용했다.

수정 후 연결90/90·명시 배점90/90. **연결 오류율8/90→0/90은 시각 정확도가 아니다. 새90문항 전체 시각 검수/기술 승인0**이며 자동 텍스트 정답 확인도0/90이다. 좌표 추출9.685초, cold render2.202초,211PNG **7,000,722bytes**. 최종 코드 재대조에서 추가 좌표 변경0. Python **41 PASS**, diff PASS. 새 유형 대표 시각 대조 전 대량 확대/승인 금지. 영어·국어·탐구·통합·수능 외국어의 추가 전체 시험 검수는 이번에 완료하지 않았다.

### 누락 원본과 정밀 매핑

[레전드스터디1662](https://legendstudy.com/1662)의 현재 한국사 해설 첨부도 기존 오연결 SHA `0fa73bce…1645`와 동일하여 격리를 유지했다. 별도 [공개 자료 페이지](https://tong.ddonitong.com/40)에서 실제 한국사 상세 해설1쪽126,714bytes를 확보·시각 확인했다. 새 SHA `2669ed53c365563cfdd8ed13662bd27d5db02a98513e4966a3615a8e69661d2f`가 기존2025년3월고2 한국사 key `e6a2fa8e-ec3a-557b-9508-7dff35787637`의 source_digest와 정확히 일치한다. 새 파일은 별도 acquired 경로에 저장하고 원본은 수정하지 않았다.

해당 key의 원천 revision 연결1건을 해결했지만 기존 잘못된 resource ID에 새 파일을 임의 덮어 연결하지 않았다. resource 등록/연결은 미완료로 UNMATCHED→PARTIAL. **READY665/765 유지, 신규READY0, PARTIAL60/UNMATCHED40, 잔여100**. PDF에 무단 전재/재배포 금지가 명시되어 이용권한 확인 및 운영 공개는 별도 승인 상태다. Owner 추가 제공 확정 요청0은 나머지 누락 해결을 의미하지 않는다.

전체19,535문항행 중 현재 검수된 두 시험 내부 물리 문항50, 나머지19,485행은 물리 동일성 검증 미완료다. key 간 병합/공통 지문 병합0, **전체 고유 문항 수 NOT_VERIFIED**. source SHA/본문 content revision/정답 revision을 분리 보존한다. 전 과목의 실제 검수·수정 시간과 고유 문항 수가 없어 전체 ETA/전체 저장량은 확정하지 않는다.

### 무료 Phase2 운영 호환성 증분 검증

12/11 **13:13:44 KST** 읽기 전용 최신 dry-run:38응시/7사용자/답안1,130행, 응답오답215+미응답246=461발생/339개 개인 항목, 누락 오답 근거0, 메타 snapshot 없는30응시의 Catalog fallback 한계 유지. attempts/answers/snapshots fingerprint는 앞 절12/10 값과 모두 동일하다. 운영 후보 namespace 미설치,PG17.6/lifecycle 함수 존재 확인. 승인 패키지6개 SQL SHA256 일치.

운영6개 관련 테이블101열·제약·11정책·9트리거·기존 RPC/ACL 및 실제 트리거 함수 정의를 SELECT로 수집했다. 실제 `scoring_answer_guard()`(MD5 `bd1763a58680d8b7ee0cb3adbf320809`)와 사용 열의 운영 SELECT ACL을 기존 폐기형 PostgreSQL 테스트에 적용했다. 기존76검증을 보존하고 추가 설치 SQL을 포함한 **77 SQL calls PASS**: 실제 답안 불변/성적 삭제 cascade와 오답 보존, 중복·삭제 suppression·계정 격리·비파괴 stop/resume. 합성 원천이며 운영 사용자 데이터 반출/변경0.

이는 운영 전체 스키마 복제가 아니다. 입력 시 scoring/capture/account lifecycle 의존 그래프 전체, 실제 회원탈퇴 Worker 및 APP90 사용자 서버 E2E는 **NOT_TESTED**. 운영 전체 호환성/승인 패키지 완성은 아직 PARTIAL이며 Migration/과거 기록 노출/feature flag는 별도 Owner 승인 전 미적용을 유지한다. 추가 무료 기능 개발·불필요한 Flutter 전체 회귀/빌드 없음.


## 2026-12-11 — 작업 복귀 및 안내 상자 crop 후속

Owner 지시로 최신 공식 main을 복원했다. 이전 확인14441736 이후 실제 격리
branch `codex/wrong-note-phase2-quality`는94c8b787까지 진행됐고, 공식 Wiki는
7b4a65f2 이후6422b2d0/0b00d174에서 한국사 검수와 수학 증분을 기록했다.
그 결과를 되돌리거나 재구현하지 않았다. 과거 Taxonomy15fe19c2는
[HOLD](day-9-subjects-taxonomy.md#2026-12-11--과거-taxonomy-확장-후보-hold)이며
오답노트 코드/운영에 통합하지 않는다.

재개 commit **e7a686aa**: 고3 2025년3월 확률과통계23/29/30 원본·추출물의
문제/해설 경계를 spot-check했다. Q30은 내용이 보존됐지만 하단 ‘확인 사항’
상자의 윗선이 남아 큰 빈 여백을 유지했다. 공통 trim 함수가 명시적 하단
안내 제목을 감싼 사각형 또는 네 개 분리 선분을 식별하여 그 위에서 자르도록
수정했다. 내부 실제 조건상자/수식/도형은 보존하며 문항ID별 예외는 없다.

새 수학90 좌표 대조에서 고3 Q22/Q30, 고1 2025년10월 Q30 문제crop만 변경,
나머지 문제/해설 좌표 불변. 변경3개는 원본과 수정crop을 시각 대조했고
실제 조건/수식을 보존했다. 기존 승인 수학30 좌표 변경0. 기존 원본·manifest·
ReviewStore 승인 이력은 덮어쓰지 않았다. 새 후보좌표/원본revision/이미지SHA
근거는 해당 branch의 `data/wrong_note_content/20261211-expansion/notice-boundary-followup.json`.
이 부분 검수는90개 전체 기술승인이 아니다. **추가 승인0/공개0**, 기존 기술승인50,
READY665/765와 잔여100 유지. 변경 좌표를 이후 생성물에 사용할 때 새 revision으로
검수하며 과거 승인을 복사하지 않는다.

Python43 PASS(안내상자 단일/분리선분 회귀 포함), diff PASS. Flutter/SQL 제품
변경이 없어 전체 회귀·빌드 반복 없음. 운영 SQL/seed/소급/배포0, APP90 변경0.
다음은 같은 격리branch에서 새 수학90의 남은 실제 시각 검수, 잔여100 원천/매핑
대조와 기존 운영 호환성 잔여 검증이다. 운영 적용·콘텐츠 권리·유료 공개는
기존 별도 승인 gate를 유지한다.

## 2026-12-12 — 세션 통합과 수학 90문항 기술 검수

Owner 지시로 현재 대화에서만 `codex/wrong-note-phase2-quality`를 이어간다. 시작 시 원격 main `2054caf4`와 개발 `e7a686aa`를 fetch하여 확인했고, 다른 세션의 완료 결과·로컬 untracked를 보존했다. 과거 Taxonomy `15fe19c2`는 HOLD이며 병합/seed/재공개하지 않는다.

구현·근거 commit **1b7476b9**. 고2 2025년9월 수학, 고3 2025년3월 공통+확률과통계, 고1 2025년10월 수학을 각 1~30번 모두 원본 문제/해설 페이지와 추출 이미지로 대조했다. 문제 본문·조건·선택지·수식·그래프·단답형·단/페이지 연속성을 확인하고 원본 정답표/인쇄 배점을 기존 DB 값과 대조했다. 이 90문항에는 별도 공통 지문이 없으며 국어/영어 공통 지문 검증으로 확대하지 않는다.

- 신규 **90/90 기술 검수 완료**. 기존 수학30+한국사20을 합해 **수학120/한국사20, 누적140**. 운영 공개0, 이용권한 NOT_VERIFIED.
- 최초 추출 내용 완전성: 고2 26/30, 고3 30/30, 고1 30/30, 합계 **86/90(95.56%)**. 고2 6/7 및15/16의 해설 경계에서 앞 문항의 분수 일부가 다음 제목으로 넘어갔다. `[출제의도]` 제목에 앞 수식의 superscript 보정을 적용하지 않도록 공통 로직 수정. 좌표 변경은6/7/8/15/16, 내용 결함은4문항이며 수동 개별 좌표 수정0.
- 수정 후 실제 대조 **90/90(100%)**, 해당 표본 한정. 기존 승인50 좌표 변경0. 뒤이어 세계지리 원본의 `13 [출제의도]` 마침표 누락을 실제 페이지에서 확인하여 명시적 출제의도 제목에 한해서 공통 인식 보완. 최종 로직으로 승인140의 영역/공통 블록 비교 변경0.
- 자동 추출90건 **9.733초**. 캐시211PNG **6,982,228bytes**(수정 전7,000,722bytes). 검수용 합성 비교 이미지/원본 렌더링은 별도이며 이 캐시 용량에 포함하지 않는다. 시각 검수·수정 시간을 분리 계측하지 못했으므로 문항당 시간/전체 ETA는 NOT_MEASURED. 일부 쪽번호·단 구분선·여백이 남지만 학습 내용은 보존됨.
- **Python45 PASS**, diff PASS. 무료 Phase2/Flutter/SQL 제품 변경이 없어 기존2869PASS/9SKIP·Analyze·SQL 증거는 보존하고 재실행하지 않았다.

### 원천 revision 기반 정밀 매핑 증분

이미 다운로드한 Catalog 해설 PDF를 재사용했다. 해당 시험/과목 resource ID, 실제 파일 SHA256, 채점 key의 source_digest, 선택과목 표기 및1~N 상세 해설 제목을 대조하여 **20개 READY 추가, 685/765(89.54%)**. 잔여 **80(PARTIAL41/UNMATCHED39)**. 후보 파일명이나 번호만으로 동일성을 인정하지 않았다. 기존 로컬 PDF를 덮어쓰지 않고 검증된 원천 PDF를 별도 후보로 추가했다. 생활과윤리는 해설 원천을 확인했지만 문제지 미확정으로 READY 승격하지 않았다. 매핑 검증은 전체 문항 시각 검수/공개 승인이 아니다.

격리 근거: branch의 `data/wrong_note_content/20261212-audit90/`에 technical-review/approved-impact/mapping-delta/remaining-mapping/lineage-status/package-check 및 재현 스크립트. 로컬 검수 상태·이미지·최신 Manifest는 `/Users/woojinchang/development/legendstudy-content-work/20261212-audit90/`에 보존했다. 큰 PDF/이미지는 Git에 포함하지 않았다.

### 실제 잔여와 운영 경계

19,535행 중 검수된 시험 내부 물리 문항140, 나머지19,395행의 물리 동일성 미확정. 검증된 cross-key 병합0이며 **전체 실제 고유 문항 수 NOT_VERIFIED**. 전체 저장량/전 과목 정확도/ETA를 이 수학 표본에서 추정 확정하지 않는다. 잔여80을 원본 부재와 identity/variant/resource/Catalog 미확정으로 구분한 목록을 저장했으나, 자체 확보 불가능 판정이 끝나지 않아 Owner 추가 제공 확정 목록은 아직 미완료다.

운영 패키지6개 SQL 해시 일치 재확인. 기존12/11 읽기 전용 snapshot/dry-run 및77 SQL calls 증거를 보존하되 이번 배치의 최신 운영 조회로 바꾸어 보고하지 않는다. **운영 전체 scoring/capture/lifecycle 의존 그래프와 APP90 서버 E2E는 NOT_TESTED**, 승인 패키지는 PARTIAL. 운영 Migration/소급/feature flag 변경0. 다음은 검증 수학 유형 증분 생산, 한국사 확대 및 다른 과목 전체 Pilot, 잔여80 정밀 매핑, 고유 문항 계보, 운영 전체 호환성 검증이다. 무료 Phase2 재개발·APP90 변경·원본 변경·배지/채점 운영 변경·구독 활성화·콘텐츠 공개 없음.

## 2026-12-12 — Claude 독립 코드 리뷰 오답노트 Phase2

Claude가 독립 Reviewer로 Codex 구현을 재신뢰 없이 검증했다. 격리 worktree 사용, **제품 코드·운영 DB·소급·공개·구독 변경0**. 아래는 Claude 검토 결과이며 위 Codex 구현 기록과 구분한다.

**범위 commit.** 공식 main `6ac3f2d7`. 오답 개발 시작 직전 기준 `59aaab2f`(최초 오답 `4aa2e0fc`의 부모, main merge-base `4b6e8dd7`). 검토 범위 `4aa2e0fc..d4a63d3d`. 종료 원격 HEAD **`d4a63d3d`**=`origin/codex/wrong-note-phase2-quality`. charter의 `e7a686aa`는 `d4a63d3d`의 ancestor(이후 3커밋 `1b7476b9`/`1c17c5a4`/`d4a63d3d`). 원격 freshness 검증됨; 운영 DB 실제 적용 상태 조회 불가=NOT_TESTED.

**독립 테스트(Claude 직접 실행).**
- SQL 후보 하니스 무수정 재실행 **76/76 PASS**(Codex 수치 일치).
- `candidate.sql`을 **운영 컬럼 타입(`accepted_answers_snapshot smallint[]`/`points_snapshot smallint`)으로 직접 설치·`list_own_wrong_notes` 실행 PASS** — 축소 스키마(int[]/numeric)와의 괴리로 인한 운영 전용 실패 가설을 반증. 디스포저블 PG17에서 `smallint[] UNION ALL integer[]`→`integer[]` 정상 해소 확인.
- Flutter(fvm 3.47.7): 오답 관련 파일 `analyze` 이슈0, 타깃 테스트 **41/41 PASS**(320/390dp·scale1.0/2.0 네이티브 플로우 포함).
- Python `test_refinement` **4/4 OK**. `test_pipeline`/`test_review`는 pymupdf+원본 PDF 부재로 **NOT_TESTED**. 전체 Flutter2869/로컬 전체 SQL/운영 스키마 클론=NOT_TESTED. 신규 오답 테스트에 SKIP·약화 assertion 없음.

**데이터·보안·삭제 계약.** `(answer_key_version_id,question_number)`+revision 식별, answer_key_versions가 시험·선택과목·변형을 고정→혼입 구조적 차단. 뷰 `security_invoker=true`로 기존 소유자 RLS 위임, 쓰기는 전부 SECURITY DEFINER(클라이언트 테이블 쓰기 grant 없음)·`search_path=''`. 타 사용자 `[]`·anon/무JWT/차단계정 `AUTH_REQUIRED` 재현. 성적 삭제=attempt 직접 DELETE+신규 BEFORE DELETE 트리거 보존(기존 트리거는 INSERT/UPDATE guard뿐→충돌0). 명시 삭제 비가역·replay 부활 차단(`submitted_at<=deleted_at OR attempt=ANY(blocked)`), 신규 응시는 새 오답 정상 등록. 회원 탈퇴 cascade 시 guard로 보존 재생성 차단·개인데이터 삭제. 삭제 전후 attempt 해시/원점수 불변(채점 비훼손).

**결함.** P0·P1 **0건**.
- **P2 WN-1(migration 순서):** `candidate.sql`이 `public.mock_exam_result_snapshots`(별도 후보 `supabase/migrations/20261206072046_mock_result_snapshots.sql`, 자체 `APPROVAL_PENDING_NOT_DEPLOYED`)에 하드 의존하나 preflight/steps가 하드 게이트가 아니다→순서가 어긋나면 컬럼 grant/뷰 생성에서 트랜잭션 abort. preflight에 `to_regclass('public.mock_exam_result_snapshots') is not null` 단정+package.json steps에 선행 후보(`mock_results_20261206`) 명시 권장.
- **P2 WN-2(검증 범위):** `full_production_schema_clone: NOT_TESTED`(package 자체 선언). Claude가 컬럼 타입 설치는 확인했으나 전체 운영 스키마(모든 restrictive 정책+실제 snapshots 테이블) 클론 dry-run 미실행. 배포 전 1회 수행 권장.
- **P2 WN-3(콘텐츠 정확도):** `answer_match 186/290`·`points_match 149/290`는 **MATCH 개수이지 불일치율이 아니다**(`refine.py:226`: MATCH=추출∧DB일치, MISMATCH=추출됐으나 상이, NOT_VERIFIED=미추출). 비-MATCH 104/141은 MISMATCH와 미추출(NOT_VERIFIED)의 합이며 **커밋 증거엔 MATCH 수만 있어 분해 불가**(분해는 로컬 전용 `review-input.json`). points는 `[n점]` 토큰 미추출 시 NOT_VERIFIED이므로 낮은 수치는 주로 **미추출**에 기인(오배점 아님). `accuracy NOT_VERIFIED`·시각 정확도 독립검증 불가→대량 구축 선결, 현재 `publication_allowed:false`/HOLD로 **올바르게** 차단됨.
- **P3 WN-4** `wrong_note_deletions.blocked_attempts` 반복 삭제 시 attempt_id 중복 누적(논리상 무해·배열 증가, distinct 병합 권장). **WN-5** `WrongNote.points=j['points'].toString()` null 시 "null" 렌더(현재 NOT NULL이라 잠재적). **WN-6** 상세화면 액션 버튼 저장중 disabled/busy 시각 피드백 부재(기능적 이중제출은 부모 `busy`로 방지). **WN-7** 추출 휴리스틱(`확인 사항` 공지·국어34/수학22 경계)은 구조적이나 비정형 레이아웃 오작동 여지, 대량 구축 전 재점검.

**콘텐츠 독립 검수=NOT_TESTED(근거).** 원본 PDF·908 크롭 PNG(67MB)가 리포지토리에 없고 pymupdf 부재→수학/한국사 시각 정확도·정답/배점 대조 독립 검증 불가. `measure_pilot.py`의 `visual_accuracy=NOT_TESTED`·`physical_unique_questions=NOT_VERIFIED`와 일치. 영역 연결률을 시각 정확도로 승격하지 않는다. `refine.py`는 시험 UUID 하드코딩0의 **일반화 로직**(공지상자 제외/선택과목 컬럼/경계)이며 특정 시험 임시예외가 아니다.

**영역별 판정.** ① 무료 오답노트 운영 적용=**PASS WITH FIXES**(P0/P1 없음; 배포 전 WN-1·WN-2 해소, `account_private.allowed(uuid)` 운영 시그니처 확인; 플래그 dark 유지). ② 전체 콘텐츠 대량 구축=**BLOCKED**(WN-3; Codex 자체 HOLD 정확). ③ 프리미엄 착수=**PASS**(무료/프리미엄 권한 분리·서버 검증형 게이팅 지원). 한 영역 미완료가 타 영역을 일괄 차단하지 않으며, 실제 위험·영향 범위 기준으로 판단했다.

근거: 본 범위 diff 및 `supabase/candidates/wrong_note_phase2/`, `tool/test_wrong_note_phase2_sql.py`, `lib/features/wrong_notes/`, `tool/wrong_note_content/`. Claude 검토는 제품 코드·운영 변경을 포함하지 않는다.

### Owner 확정 — 명확 구분 5건

1. **운영 Migration 파일 ≠ 운영 DB 적용.** `candidate.sql` 등 파일 존재·해시와 실제 운영 DB 반영은 별개다. 본 리뷰는 파일·격리 실행만 검증했고 운영 적용 상태는 조회 불가=NOT_TESTED(AGENTS §4: 파일 존재로 배포 단정 금지).
2. **`answer_match`/`points_match` = MATCH 개수.** 실제 불일치(MISMATCH)와 미추출·미검증(NOT_VERIFIED)을 반드시 구분해야 한다. 커밋 증거엔 MATCH 수만 있어 비-MATCH를 오류율(예: 36%)로 읽어서는 안 된다. points 저수치는 주로 `[n점]` 미추출(NOT_VERIFIED).
3. **Codex 기술 검수 ≠ Claude 독립 시각 검수.** Codex의 기술 검수 기록(영역 연결·페어링·좌표 커버리지, 누적140)과 Claude의 독립 시각 검수 **NOT_TESTED**(원본 PDF·908 크롭 부재)는 별개다. 기술 검수는 시각 정확도·운영 공개 승인이 아니다.
4. **CAS 이벤트 동시성 ≠ 문항 계보.** `set_wrong_note_review_state`의 revision CAS + advisory lock(이벤트 동시성)은 독립 검증됨. 정답 key `revision` 간 동일 물리 문항 식별(문항 계보, `unique_physical_questions`)은 별개 축이며 **NOT_VERIFIED**.
5. **`WRONG_NOTE_ENABLED` ≠ 프리미엄 권한 검증.** 기능 노출(dark launch) 컴파일 플래그이며, 향후 프리미엄의 서버측 권한 검증(SECURITY DEFINER RPC/RLS)을 **대체하지 않는다**. 프리미엄 권한은 서버에서 별도 검증 설계가 필요하다.

본 기록은 리뷰 브랜치 `claude/legendstudy-wrong-note-review-7f2377`에 commit/push하며, main 직접 병합·운영 변경·콘텐츠 공개·구독 활성화는 하지 않는다.

## 2026-12-12 — Claude WN 리뷰 보완 및 운영 의존 검증

구현·검증 commit `0d50ecb8` (재검토 범위 `d4a63d3d..0d50ecb8`). 독립 리뷰 원본 `eefc2d7a`의 문서 기록을 위에 보존했다. 리뷰 대상 `d4a63d3d` 이후의 최소 수정이며 전체 리뷰를 다시 수행하거나 Claude에게 전송하지 않았다. 운영 DB 쓰기/소급/공개/결제/APP90 산출물 변경0, Taxonomy HOLD 유지.

- **WN-1 수정·실제 확인:** 12/12 12:20 KST 운영 읽기 전용 조회에서 snapshots 8행과 실제 배포 migration `20261206104542 app90_mock_result_snapshot_a` 확인. 과거 파일의 미적용 표기를 현재 DB 상태로 사용하지 않는다. 필수 NOT NULL 컬럼·타입·PK·attempt/user CASCADE·own SELECT RLS·불필요한 쓰기/anon ACL·boolean SECURITY DEFINER 계정 게이트를 preflight 하드 게이트로 추가했고 실제 운영 preflight PASS. 기존 snapshots 재설치 불필요. `account_private.allowed(uuid)` MD5 `5bb28e0026f17746239e4369a772a5ce`, wrapper `4bc4e4ef8067186bbfb20e6460070cd7`. package에 의존 증거와 새 SQL SHA256 저장.
- **WN-2 범위 확대/PARTIAL:** 실제 메타데이터 20테이블·38함수·관련 constraints/index/RLS/ACL/triggers를 PG17에 재현, 합성 계정/시험으로 28검증 PASS. 실제 APP90 submit/scoring/snapshot/capture/grade 체인, candidate 전후 retry 동일, 응답/미응답 decimal 1.5/2.5, 타 계정, stop/resume, 점수 삭제 후 보존, pending 차단, ERASING 중 archive 재생성 방지, Auth cascade 확인. attempts+answers+snapshots fingerprint 불변. candidate 재실행은 안전한 transaction 거절이며 migration 자체의 성공적 멱등 실행으로 보고하지 않는다. Hosted Auth/JWT·Worker HTTP·study trigger의 외부 badge queue 연동 NOT_TESTED. 전체 플랫폼 clone 완료 아님. 운영 적용 승인 패키지 PARTIAL 유지.
- **WN-3 정확도 구분:** 구 Pilot290의 answer186 MATCH/104 NOT_EXTRACTED, points149 MATCH/140 NOT_EXTRACTED/1 기존 MISMATCH. 미추출은 불일치가 아니다. 기존 MISMATCH는 통합사회 2026년10월 고2 22번: 원본 실제 `[2점]`과 DB2 일치, 문제 안 형성평가 `[1점]` 혼입 오탐. 실제 원본 페이지 시각 확인했으나 해설 포함 신규 기술 승인으로 확대하지 않는다. 여러 배점 후보는 NOT_VERIFIED로 보수 분류. 기존 수학120+한국사20 승인 이벤트140의 manifest revision 일치·공개false 확인; 새 승인0, 원본/크롭 변경0. 구290 자동 수치와 최근140 시각 대조를 합쳐 정확도로 사용하지 않는다.
- **WN-4 수정:** 삭제 suppression attempt 배열 DISTINCT+정렬. 기존 삭제 CAS/lock/새 응시 정책 보존. replay·재삭제·동시삭제·새 attempt·회원삭제 검사 포함 SQL98 PASS. 새 key revision 동일 번호는 별도 오답/복습 상태임을 검증. 물리 문항 동일성은 key/CAS 테스트로 증명되지 않으며 전체19,535행 고유 문항 수 NOT_VERIFIED, 검증되지 않은 병합0.
- **WN-5 수정:** null/비정상/음수/비유한 배점은 `배점 확인 필요`; null문자/가짜0 없음, 유효0/소수 보존.
- **WN-6 수정:** 상세 저장 중 진행 표시, 복습/숨김/복원/삭제 및 자료 버튼 비활성화·중복 실행 방지, 실패 시 재시도, 계정 전환 중 응답으로 다른 계정 화면을 닫지 않는 검사. 기존 삭제 확인·owner guard 유지.
- **WN-7 증분/PARTIAL:** 기존 공통 추출 회귀와 실제 embedded score 오탐을 일반 규칙/테스트로 처리. 특정 시험 ID 예외 없음. 비정형 전체 layout 정확도·국어/영어 공통 지문 전수 검수는 미완료이며 무검수 대량 확대하지 않음. 좌표 로직 변경이 없어 기존 승인140 재생성/재승인하지 않음.

**최종 검증:** Flutter **2,876 PASS / 기존9 SKIP**, Analyze PASS, Python **46 PASS**, 축소 SQL 하니스 **98 checks PASS**, 실제 의존 그래프 **28 checks PASS**. PDF 회귀는 전체 Flutter 및 Python pipeline/review/refinement에 포함. 9 SKIP는 기존 optional live search/API/Auth JWT·operating fixture/Native 결과 비교 조건 부재이며 신규 skip/assertion 약화 없음. 별도 실기기 빌드/운영 적용 없음.

**보존 검토 7항:** 원천 시험/성적 불변; 삭제 suppression은 동일 membership 중복만 제거; 반복 학습 발생 이력 의미 보존; 사용자 ID/분리 유지; 오답은 파생 학습 projection; 소유권 RLS 및 탈퇴 제거 유지; key revision 독립 보존·문제 본문 revision 물리 동일성 미확정. rollout feature flag는 구독 entitlement가 아니며 프리미엄 권한 구현/활성화 없음.

근거는 개발 브랜치 `data/wrong_note_content/20261212-review-followup/`의 읽기 전용 schema/functions, 재현 runner, validation/quality/approval-preservation/clone-result JSON. SQL 해시는 `supabase/candidates/wrong_note_phase2/package.json`. 기존 미확정 매핑80·전체 고유 문항·전 과목 시각 검수·실제 검수 시간/전체 ETA 미확정 상태 유지. 다음은 외부 lifecycle/Worker 연동 검증과 운영 승인 준비, 검증된 유형 콘텐츠 증분 검수. 운영 DB 적용/소급/콘텐츠 공개/구독은 별도 승인.

## 2026-12-12 — Claude 최종 기록 통합과 재검토 범위 확정

독립 리뷰 CLOSED. 리뷰 브랜치 `claude/legendstudy-wrong-note-review-7f2377`의 최초 `eefc2d7a` → 최종 **`7d462268`** Wiki 차이만 위 독립 리뷰 절에 통합했다. 검토 대상은 **`d4a63d3d`**이며 보완 코드 **`0d50ecb824fa9a787d59c0c808f5874022f57b6a`**에 대한 Claude 재검토 완료를 뜻하지 않는다. 브랜치 전체 병합/제품 코드 main 병합 없음. 후속 실제 DB 조회·검증·수정 기록은 보존했다.

### 다섯 구분의 최신 근거

1. **Migration 파일/실제 적용:** Claude의 운영 조회 NOT_TESTED는 당시 독립 리뷰 범위다. 이후 Codex의 읽기 전용 확인으로 snapshots의 실제 배포 migration과 RLS/ACL/함수 계약을 확인했다(WN-1). 무료 오답노트 candidate 자체는 여전히 **APPROVAL_PENDING_NOT_DEPLOYED**.
2. **MATCH/불일치/미추출:** 이번에 기존 로컬 Manifest를 읽어 다시 집계했다. 아래는 저장된 원시 상태로, 파일을 재작성하거나 기존 승인 revision을 바꾸지 않았다. 당시 NOT_VERIFIED는 미추출을 뜻하며 최신 refine는 미추출을 NOT_EXTRACTED, 상충 배점/비교 근거 부족을 NOT_VERIFIED로 구분한다.
3. **Codex/Claude 시각 검수:** 위 Claude 최종 기록의 '영역 연결·페어링·좌표 커버리지' 설명만으로 Codex140의 범위를 축소하지 않는다. Codex 기록은 해당 원본·문제·해설·정답·배점의 실제 시각 대조까지 포함하며 승인 이벤트/revision140건 일치를 확인했다. 반면 **Claude 독립 시각 검수 NOT_TESTED**, 전 과목 정확도 미확정, 이용권한/운영 공개 승인 없음은 그대로다.
4. **CAS/문항 계보:** CAS·advisory lock 테스트는 동시성 근거다. 새 key revision의 동일 번호를 분리하는 SQL 검증은 key별 독립성 근거이며 동일 물리 문항 판정이 아니다. 전체 고유 문항 수 **NOT_VERIFIED**; 확인되지 않은 병합0.
5. **노출 플래그/구독 권한:** WRONG_NOTE_ENABLED는 노출 설정이다. 구독 entitlement 서버 검증을 대체하지 않으며 기존 own RLS도 유료 권한 구현 완료의 증거가 아니다. 상품/결제/프리미엄 권한 활성화0.

### 실제 Manifest 상태별 재집계

| 저장 Manifest | 문항 | 정답 MATCH / MISMATCH / NOT_VERIFIED | 배점 MATCH / MISMATCH / NOT_VERIFIED |
|---|---:|---|---|
| `20261210-v3/pilot-v34/review-input.json` | 290 | 186 / 0 / 104 | 149 / 1 / 140 |
| `20261211-math/math-review-input.json` | 30 | 21 / 0 / 9 | 30 / 0 / 0 |
| `20261211-expansion/history/v36/review-input.json` | 20 | 20 / 0 / 0 | 10 / 0 / 10 |
| `20261212-audit90/refined/review-input.json` | 90 | 0 / 0 / 90 | 90 / 0 / 0 |

로컬 기준 경로 `/Users/woojinchang/development/legendstudy-content-work/`. 네 집계는 서로 다른 배치/검증 축이므로 합산 정확도로 사용하지 않는다. 구290의 실제 MISMATCH 표시1건은 2026년10월 고2 통합사회22번의 외부 `[2점]`과 내부 형성평가 `[1점]` 혼입 오탐이었다. 원본/DB2 일치 확인 및 다중 후보를 NOT_VERIFIED로 분류한 수정은 `0d50ecb8`에 이미 반영됐다. 이번 신규 불일치/추가 기술 승인0.

### 변경분 재검토와 남은 검증

정확한 제품·테스트·근거 재검토 범위 **`d4a63d3d..0d50ecb8`**. `git diff d4a63d3d 0d50ecb8 -- lib/features/wrong_notes/ test/wrong_notes_phase2_test.dart supabase/candidates/wrong_note_phase2/ tool/test_wrong_note_phase2_sql.py tool/wrong_note_content/ data/wrong_note_content/20261212-review-followup/`로 확인한다. 이번 작업은 Wiki만 변경하므로 최신 구현 소스는 `0d50ecb8` 유지. 승인 SQL 해시 전부 일치 확인, 재빌드/전체 회귀 반복 없음. 기존 Flutter2876/9SKIP·Analyze·Python46·SQL98·실제 의존 그래프28PASS 유지.

WN-1/4/5/6 수정·검증 완료. WN-2 핵심20테이블/38함수 격리검증 PASS이나 Hosted Auth/Worker HTTP·외부 배지 큐 전체 연동 **NOT_TESTED**. WN-3/7 전체 콘텐츠 정확도 및 미검수 유형 확대 **BLOCKED**(기술검수 부족); 검증된 유형의 격리 증분 검수는 허용 범위 유지. 권리/공개/구독 승인과 별개다. 운영 전체 호환성 완료 또는 전체 WN 해결 완료로 보고하지 않는다. 운영 DB 적용·소급·콘텐츠 공개·결제·APP90/기존 운영 변경0.

## 2026-12-12 — Claude 2차 독립 코드 리뷰 (변경분 d4a63d3d..0d50ecb8)

1차 리뷰(`7d462268`) 후속. **변경분만** 독립 검토. 기준: 수정 HEAD `0d50ecb8`, 1차 기준 `d4a63d3d`, 공식 main `22f2d9a9`. 단일 수정 commit `0d50ecb8`. 제품 코드·운영 DB 변경0.

**독립 재실행(Claude 직접).**
- `data/wrong_note_content/20261212-review-followup/verify_actual_schema.py` 재실행 — 라이브 캡처 **20테이블/38함수 그래프** 복원 후 실제 `submit_mock_attempt`(decimal 1.5/2.5), preflight 게이트, candidate/verify/dry_run, fingerprint 불변, 소유자 격리, stop/resume, candidate 재실행 안전 거절, 성적 삭제 후 보존, 회원 탈퇴 lifecycle(DELETION_PENDING→AUTH_REQUIRED, ERASING→archive 재생성 0, auth cascade→0): **28/28 PASS**.
- `tool/test_wrong_note_phase2_sql.py` 재실행 **98/98 PASS**(1차 76→98): preflight 음성 경로(테이블 부재·컬럼 개명/타입·RLS off·불안전 ACL→정확한 `WRONG_NOTE_PREREQUISITE` 예외) + WN-4 중복 정규화 포함.
- Flutter(fvm 3.47.7): `analyze` 이슈0, 타깃 테스트 **47/47 PASS**(1차 41→47, parsePoints·상세 busy·계정전환 추가).
- `refine.py`/`test_review.py`는 pymupdf+원본 PDF 부재로 실행 **NOT_TESTED**(로직만 검토).

**WN 판정.**
- **WN-1 FIXED/VERIFIED** — preflight에 snapshots 테이블·컬럼명/타입/NOT NULL·PK·attempt/user CASCADE·owner/lifecycle SELECT RLS·client ACL·boolean SECURITY DEFINER 하드 fail-fast 게이트. 음성 경로 독립 재현. 운영 라이브(12/12 12:20 KST) 실제 배포 migration `20261206104542`·snapshots 8행 확인 → 파일 상태≠DB 적용 구분 해소.
- **WN-2 PARTIAL(개선)** — 실제 캡처 20/38 그래프 + 실제 채점 체인 28검증 PASS. 잔여 NOT_TESTED: 호스티드 Auth/JWT·Worker HTTP E2E, study-event 배지 큐 연동, 전체 플랫폼 clone. 운영 활성화 전 수행 권장(코드 결함 아님).
- **WN-3 FIXED/VERIFIED(분류)** — 구290: answer MATCH186/**MISMATCH0**/NOT_EXTRACTED104, points MATCH149/MISMATCH1/NOT_EXTRACTED140. `refine.py`가 `NOT_EXTRACTED`≠`MISMATCH` 분리, 다중 `[점]` 마커→`NOT_VERIFIED`. 기존 points MISMATCH 1건=통합사회 고2 22번 embedded `[1점]` 오탐(원본 `[2점]`=DB 일치) 확인·해소. **실제 내용 불일치≈0**, 공백은 미추출. 전체 정확도는 `whole_pilot_accuracy NOT_VERIFIED`·`publication_allowed:false` 유지. 시각 정확도는 원본 부재로 **NOT_TESTED** 유지.
- **WN-4 FIXED/VERIFIED** — `blocked_attempts` DISTINCT+정렬. replay·재삭제·동시·신규응시·탈퇴 포함 98 PASS.
- **WN-5 FIXED/VERIFIED** — `parsePoints` null/음수/비유한→`배점 확인 필요`; "null"문자·가짜0 없음, 0·소수 보존.
- **WN-6 FIXED/VERIFIED** — 상세 저장중 진행 표시·버튼 비활성·중복 방지·실패 재시도·계정전환 중 타계정 화면 미닫힘 가드.
- **WN-7 PARTIAL** — embedded 배점 오탐을 일반 규칙/테스트로 처리(시험 ID 예외 0). 검증 유형 구축 가능, 비정형 전체 레이아웃·국어/영어 공통 지문 전수 검수 미완→미검수 대량 확대 BLOCKED.

**§9 문항 계보 — NOT_VERIFIED(설계상, 기록됨).** `validation.json`: 서로 다른 key(answer_key_version) 동일 번호는 **별도 오답/복습 상태 유지, 물리 동일성 미추론**; `physical_unique_questions NOT_VERIFIED`. CAS 이벤트 동시성(검증됨)과 문항 계보는 별개 축. 답지 revision 변경·문제 본문 revision 간 동일 물리 문항 연결은 미확정이나 현재 결함 아님. 향후 프리미엄 문제·해설 연결 시 "revision 교차 동일 문항" 매핑 + 서버측 entitlement 검증은 **별도 설계 항목**이며, 현재 아키텍처에 구조적 차단 요소는 없음.

**신규 결함:** 없음(P0/P1/P2/P3 추가 0). 잔여 위험은 위 NOT_TESTED 범위.

**영역별 진행 판정.**
- **A. 무료 오답노트 운영 적용 = PASS WITH FIXES(코드 결함 해소 완료).** WN-1/4/5/6 FIXED·독립 검증. 운영 활성화 전 선행: WN-2 잔여 외부 E2E(호스티드 Auth/Worker HTTP·study 배지 큐) 실행, Owner 승인·feature flag. 코드 추가 수정 불요.
- **B. 검증 유형(수학120·한국사20) 콘텐츠 구축 확대 = PASS(조건부).** 미검수 유형 번들 금지, 배치별 시각 검수 필요.
- **C. 미검수 유형 대량 구축 = BLOCKED.** `whole_pilot_accuracy NOT_VERIFIED`·공개 false. 올바르게 유지.
- **D. 프리미엄 착수 = PASS.** 플래그≠entitlement, 계보 매핑은 설계 항목. 구조적 차단 없음.

한 영역(C) 미완료가 A/B/D를 일괄 차단하지 않는다. 근거: 변경분 diff 및 `data/wrong_note_content/20261212-review-followup/`. Claude 2차 검토는 제품 코드·운영 변경을 포함하지 않는다.

## 2026-12-12 — 리뷰 종료와 Track A B C 전환

Owner 새 지시서를 적용. 공식 main `42ef2ae5`의 내신 Phase0를 보존하고 Claude2차 `879ef5f8` Wiki 변경만 통합했다. 추가 P0/P1/P2/P3=0, 독립28/98/47 및 대상Analyze PASS. 전체3차 리뷰·무료제품 리팩터링 없음. 제품 소스 `0d50ecb8` 보존; 새 검증/콘텐츠 근거 `e0190f99`, 누적 ReviewStore160 및 해시 대조 `9d668c2d`(현재 개발 브랜치 HEAD), `data/wrong_note_content/20261212-trackabc/`. 기술승인과 운영공개를 구분한다.

### Track A — 출시 준비 PARTIAL

**최신 읽기 전용 dry-run 12/12 13:06:42 KST:** 38응시/7사용자/답안1130행, 완전성38/38. 응답오답215+미응답246=발생461건, `(user,key,question_number)` 고유339건(기존question_id 기준도339). 오답 근거누락0. 메타데이터snapshot부재30응시는 별도 표시하며 원본 답안 부재로 오인하지 않는다. 현재 snapshot8행이고 wrong-note candidate 미설치. 운영 원천을 갱신하거나 소급하지 않았다.

원천 SHA256: attempts `8b92cdb4eda7ebad52990a7e21a59b314a23d6eb855d1118da3425557c30d99e`; answers `4c03282f3656ead30f41768716378f8e46bdd8620b33b8f1c7f3617073afa324`; snapshots `6da1b845181be0690ed6362bbdad147936079b5d5422393f7d01e1177fb251c1`. 실제 적용 직전 재조회하여 변하면 예상치를 재산출한다. 예상339는 최초 노출 후보이며 실제 운영 생성/소급 성공 수치가 아니다.

| 검증 대상 | 실제 근거와 상태 |
|---|---|
| Hosted Auth/JWT | 실제 호스티드 인증→candidate 연동 NOT_TESTED. 기존 로컬 JWT shim/계정전환 Flutter PASS와 구분 |
| 회원 탈퇴 Worker HTTP | 이번 기존 Deno 테스트 **53 PASS/0FAIL**: HTTP dispatcher 권한 거절, 개인/저장소/Auth 순서, timeout reconciliation, retry/erase gate. 합성 ports이며 실제 Worker HTTP→호스티드 Auth 삭제 E2E NOT_TESTED |
| 학습 기록/배지 큐 | 기존 운영 ON 상태 보존. wrong-note candidate 포함 외부 학습 trigger/queue E2E NOT_TESTED. 강제 학습/지급 없음 |
| APP90 서버 채점·저장·삭제 | 실제 캡처20테이블/38함수의28 PASS 및 Claude독립28PASS 재사용. 운영 스키마 전체/기기 업데이트 PASS로 확대하지 않음 |
| 사용자 격리/계정 전환 | 기존SQL98/Flutter 전체2876·대상독립47 PASS 보존. 기존 사용자 라이브새기기검수 NOT_TESTED |
| feature flag | `wrong_note_host.dart`의 WRONG_NOTE_ENABLED 기본false; 기존 전용 렌더 테스트override와 구분. 운영 ON/구독권한 아님 |

제품·SQL 변경이 없어 **동일 제품 소스의 기존 Flutter2876PASS/9SKIP·Analyze·SQL98/graph28** 증거를 재사용했다. 이번 HEAD에서 전체를 재실행한 수치로 보고하지 않는다. 9SKIP는 기존 live public search(1), local Auth JWT fixture(1), live grading(1), 운영API응답 fixture(1), 추가유료결과 fixture(1), native 저장결과 비교 2조건×2글자크기(4). 필요한환경/fixture 부재이며 새skip0. 신규 검증은 Deno53 및 운영 read-only dry-run이다.

승인 패키지는 기존 `supabase/candidates/wrong_note_phase2/{preflight,candidate,verify,dry_run,stop,resume}.sql`와 `package.json`의6개SHA를 재사용하며 일치 확인. 실제 snapshots 선행배포/PK/FK/RLS/ACL/lifecycle 게이트 보존. 적용 절차: (1) 계정·배포대상·소스/함수/6SQL해시 확인 (2) 최신 preflight+dry-run+fingerprint 검토 (3) 별도 Owner 승인 (4) candidate 단일transaction (5) verify+원천fingerprint/개인별분리/339후보와 발생461대조 (6) snapshot부재30의 fallback 표기·성적삭제 시보존 별도검증 (7) QA rollout flag만 승인범위 내 단계 적용. 실패 시 stop으로 신규 진입/쓰기를 멈추고 archive·정상기록 보존, 원인수정 후 resume; 테이블drop/기존성적원복/소급반복 금지. 재실행은 안전거절이며 성공적 migration멱등으로 오인하지 않는다.

**외부 E2E 실행안 — 미실행/별도 승인 필요:** 현재 운영 candidate 미설치여서 실제 계정에 오답RPC를 검증할 수 없다. 우선 별도 hosted QA 환경에 검증된20/38+실제 Auth+배지queue 의존 및 동일 Worker 소스를 설치하고 합성계정A/B만 사용한다. Auth로그인→A decimal응시1건 저장→B조회격리→A점수삭제/오답보존→실제5분 QA 학습→queue 1회처리/재시도중복0→A탈퇴요청→동일유예정책 이후 Worker HTTP→Auth/Storage/학습/오답제거·B보존을 확인한다. 유예기간을 운영에서 단축하거나 실제학생 삭제를 시험하지 않는다. hosted QA credentials/프로젝트가 확보되지 않아 현재 NOT_TESTED. 운영에서만 가능하다면 이 단계의 운영 candidate 설치, 전용 QA계정·기록 생성/삭제, 정상 발생 배지·알림까지 영향 범위를 별도 승인받은 뒤 실행한다. 현재 승인요청에 자동 운영 적용은 포함하지 않는다.

### Track B — 실제 증분 콘텐츠

신규 **2026년9월 고1 한국사 20/20 기술검수**. 문제4쪽/해설1쪽을 실제 열람하고20개문제·42개분할crop을 모두 대조: 사료·지도·이미지·선택지·정답표/DB·인쇄3점 및2점기본항목. 7/14해설은3단 사이를 이어읽어 완전성확인. 독립문항이며 별도공통지문없음. 일부해설에쪽번호/단구분선/여백 잔존, 내용누락/번호혼입없음. 자동정답미추출20은 실제오류가 아니고 실제정답표20/20 DB일치. 배점자동MATCH10/NOT_EXTRACTED10. 해설sourceSHA와기존key source_digest불일치 자체로본문revision동일성을주장하지않고 제공원본·실제정답표·문항의미를직접대조했다.

기술승인 누적 **수학120/한국사40=160**, 공개0·rights NOT_VERIFIED. 최초표본완전성20/20,수동좌표수정0,자동추출3.171초·렌더0.938초·42PNG **3,228,778 bytes**. 실제시각검수시간은별도계측하지못해NOT_MEASURED; 전체과목시간/저장량에선형확대하지않음. 원본hash/문항revision/검수판hash와ReviewStore 이벤트보존. 새파일은기존원본과분리된 `.../legendstudy-content-work/20261212-trackabc/history/`.

매핑 최신 **685/765·잔여80** 보존(지시서665/잔여100은과거값),이번신규READY0. 전체19,535문항행의고유물리문항수NOT_VERIFIED; 이번20은서로다른key의신규검수문항이며cross-key병합0. 미검수19,375행을고유문항수로단정하지않음. 잔여80목록은기존 `20261212-audit90/remaining-mapping.json` 유지; 자체확보불가까지판정된Owner요청목록은미완료. 국어/영어/탐구/통합/수능제2외국어·한문 대표시험전체검수와 추가수학확대는진행잔여. 직업탐구및비수능제2외국어제외유지.

### Track C — 프리미엄 오답 학습 계약 초안

**DESIGNED / NOT_IMPLEMENTED.** 기존 Phase1 C안(PDF+좌표+캐시), 무료Phase2 삭제계약 및 [내신Phase0 공통권한 설계](internal-lab-phase0-20261212.md#j-기여-포인트체험구독-권한)를 재사용한다. 내신구현·가격·상품·포인트정책을 이번트랙에서 확정하지 않는다.

보존검토7항: (1) 재풀이 시작/제출/기록시각을 분리 (2) 원본PDF SHA와문제/정답revision 불변참조 (3) 재풀이시도append-only, 복습상태는별도projection (4) auth.users 동일사용자ID·클라이언트user_id불신 (5) 재풀이는Learning이며공식시험Outcome아님 (6) ownRLS·삭제대기차단·명시삭제/회원탈퇴전파, 불필요한개인정보수집없음 (7) 반복오답집계는이력에서파생, 추정정답/자동성장등급없음.

**사용자 흐름:** 기존4진입→무료오답상세(내답/정답/배점/복습/원본)→콘텐츠가준비된권한보유회원만 `문제 다시 풀기`→공통지문/문제확대/답입력→제출→결과+공식해설→다음오답/복습관리. 정답확인과다시풀기는모드분리하여답안입력전에정답을노출하지않음. 무료사용자는기존기록/원본열람그대로, 콘텐츠미구축시 `원본 시험지에서 보기` 유지. 반복구독팝업없음. 구독만료시재풀이신규세션/유료본문조회만차단하며기존오답·복습·재풀이이력은삭제하지않고무료요약/원본접근유지.

**Native UI:** 기존하단5탭/Light&Refined유지. 상세상단시험·과목·문항번호, 본문공통지문접기(필요시기본펼침)/문제이미지확대, 하단답안입력/제출. 제출중중복버튼비활성·실패재시도·계정전환캐시정리. 결과는내답/정답/근거해설/기존시험점수변경없음명시. 재풀이이력은날짜·시도정오·복습상태를구분, 단순해설열람을정답시도로만들지않음. 200%글자·작은화면에서세로흐름, 고정높이문제이미지잘림금지, PDF원본fallback. 이초안은새UI개발/시각승인완료가아님.

**문항 계보와 콘텐츠 논리 모델(신규DDL아님):**
- `source_document_revision`: 기존resource ID + SHA256 + rights/출처/원본쪽수. 원본revision은문제본문revision과별개.
- `content_item_revision`: 기존exam/subject/key/question refs + question-body hash/검수revision; question/shared/explanation 영역을순서있는segment로연결. 좌표는page+정규화rect+회전/크롭좌표계버전. shared block은별도ID/revision을참조하며같은번호만으로공유하지않음.
- `verified_question_lineage`: from/to key/question/body revision, relation(same_body/answer_corrected/changed_body), 검수자·증거·승인시각. answer수정과body수정을분리. same_body만검증된공통콘텐츠재사용에사용하며기존무료노트ID/복습상태를합치지않음. relation미확정은별도item유지.
- `practice_attempt`: user, note key, immutable content+answer revision, client_request_id, started/submitted/recorded_at, status. `practice_response`에원본입력/정규화답/정오/채점근거버전. 공식mock_attempt에INSERT/UPDATE없음. 동일요청재전송은같은결과,실제새시도는새id. 이미제출된답안정정은새시도로기록. 다음출제순서는반복오답/미복습파생조회이며새공식성적/배지지급원천으로자동연결하지않음.

**제안 Backend 계약:** `get_wrong_note_content(note_key,mode)`는auth+activeaccount+note ownership+server entitlement+검수/권리/공개상태를서버에서검증하여불변manifest/단기URL/지원입력형식을반환. `start_practice(note_key,request_id)`가content/answer revision을서버고정, `submit_practice(attempt_id,request_id,response)`는동일계정·허용상태·서버정답으로채점후원자저장, `list_practice_history(note_key,cursor)`는own소유권만으로기존이력조회. `mark_reviewed`는기존review CAS계약을별도명시액션으로사용하며정답한번으로복습완료를자동덮어쓰지않음. 다른사용자요청/변조manifest/이미삭제된note/삭제대기/만료권한/미승인콘텐츠를각각검증한다. 답안객관식/복수정답/단답·decimal/all-credit는기존결정론적채점규칙재사용,원래시험점수/등급불변.

**서버 entitlement:** 공통논리 `entitlement_grant(user,feature_scope,starts_at,ends_at,source,status,revision)`를내신Phase0와공동확정후한서비스로구현할후보. 논술credit/무료체험/내신point원장과별개. `wrong_note.content`/`wrong_note.practice` 등scope후보만제안하며통합상품범위미확정. 서버시각으로유효기간/회수/삭제대기/검수권리/지역·콘텐츠범위판정;clientflag/JWT내캐시권한만으로허용하지않음. 영수증검증·webhook event멱등·환불/만료/restore는추후공통인프라, 가격/자동갱신/무료체험/내신번들확정없음.

**캐시·보안·예외:** 기존무료PDF는접근유지하고프리미엄캐시는private storage/key+revision별로분리. 본문다운로드권한은서버검증후짧은TTL URL, 사용자/세션전환시로컬private cache제거. 서버프록시또는서명URL만료후재검증;다운로드된내용의완전회수는보장하지않음. 네트워크단절시정답확정성공을연출하지않고같은request_id로제출재시도. 오프라인유료본문허용/세션중만료유예는Owner정책미확정이므로기본fail-closed를제안. 콘텐츠revision교체시기존practice는원본참조유지,철회권리본문은노출중단하되이력의최소정오사실은보존. 명시적오답삭제시연결practice이력도삭제대상으로설계하되개인학습삭제와최소replay suppression을분리하고기존mock성적은보존;회원탈퇴때개인cache/attempt/response모두삭제전파.

**다음 구현 전 Owner 결정:** 수능/내신공통상품feature범위·기간/환불/만료중세션정책·오프라인허용·소유자가삭제한노트의재풀이이력삭제범위확정·콘텐츠별이용권리. 가격및결제활성화는미정. 완료된무료기능이나전체콘텐츠생산을이결정의선행조건으로묶지않는다. 설계검증예정:권한없음/만료/회수/다른계정/직접URL/누락공통지문/새본문revision/동일요청재전송/성적불변/명시삭제replay·탈퇴·small/200% 및계정전환.


## 2026-12-12 무료 오답노트 운영 적용과 APP91 출시 후보

**운영 APPLIED / 양OS BUILT / Store 업로드 전.** Owner가 무료 출시를 우선하고 외부 E2E·실사용 검증을 배포 후로 이관했다. 뒤이은 “니가 직접해”로 이번 패키지 SQL 실행을 Codex에 명시 위임했다. 이전 운영 미적용/Owner 직접 SQL/외부 E2E 선행 게이트의 현재 상태는 본 절로 대체하고 당시 기록은 보존한다. 제품 소스 `9d668c2d96519557ddcdd44b52c1f12d69a75b27`, 증거 commit `919fe8a5`(제품 변경0). [실행·빌드 증거](https://github.com/LC3808/legendstudy-app/tree/919fe8a5/data/wrong_note_content/20261212-free-release).

**운영 순서와 결과:** 기존 패키지의 preflight + dry-run → candidate transaction 1회 → verify + dry-run → RLS/RPC 읽기 확인. 6개 SQL 해시 모두 기존 승인값과 일치. Migration `20261212050511_free_wrong_note_phase2_launch`, 12/12 14:05:11 KST 적용. 기존 snapshot dependency 재설치0. 14:00:43 사전/14:05:22 사후 모두 38응시·7계정·답안1,130행, 응답오답215+미응답246=461발생, 개인별 고유 key/문항339. attempts/answers/snapshots SHA256 3종 불변. 기존 성적·채점 데이터 UPDATE0, 별도 역사 backfill INSERT0: 원천 view를 통해 기존 오답이 즉시 조회된다.

운영 3테이블 RLS ON·anon SELECT OFF·authenticated 직접 INSERT/UPDATE/DELETE OFF, source view security_invoker=true. 학생RPC3은 authenticated 허용/anon 차단, 보존 trigger는 실행ON/직접호출권한OFF. 실제 운영 SQL의 authenticated role·본인 claim 읽기에서 admin61고유/62발생, review132고유/201발생(첫페이지100), 양쪽 타인 source/타인 attempt 결과0. 필터 RPC 정상. review/삭제/보존 테이블 모두0행: 테스트용 학습/복습/삭제 조작0. 비로그인 실제 REST 조회는401/42501, 함수 존재·접근차단 확인. 이는 hosted Auth 토큰 E2E PASS가 아니다.

[Supabase advisor](https://supabase.com/docs/guides/database/database-linter?lint=0029_authenticated_security_definer_function_executable)의 `set_wrong_note_review_state` authenticated SECURITY DEFINER 알림은 승인된 append-only mutation RPC 구조다. auth.uid/활성계정/자기원천 검사·고정search_path·anon권한차단 및 기존SQL98검증 보존. 신규 범위 밖 운영 전체 security 무결성 선언은 하지 않는다.

**최소 회귀:** 현 제품9d668c2d에서 wrong_notes_phase2 + wrong_note_flow_render 34 PASS,11.807초,SDK3.47.7. 기존 전체 Flutter 2,876PASS/9SKIP 및 Analyze PASS는 `0d50ecb8` 제품 변경분 기준(그 뒤 제품 변경0)이며 이번 재실행 아님. 더 이전2,869결과도 보존. Claude scoped47·SQL98·실운영의존graph28·Worker격리53 및6/6SQL해시 재사용. 정식 빌드 SDK3.47.6. 실제 release 기기 실행/hosted Auth/탈퇴 Worker HTTP/study-badge queue E2E는 NOT_TESTED, Owner 결정에 따라 배포 후. 기본 UI 실행은 Flutter 합성 flow render 수준이며 실기기 PASS로 확대하지 않는다.

**출시 범위:** 기존4진입·시험/과목필터·오답/미응답·반복오답·복습·숨김/복원·명시삭제·replay 부활방지·성적삭제후보존·원본연결. APP90→후보의 runtime 변경은 Dart6파일/823추가행, Android/iOS네이티브·pubspec/lock변경0. 내신 LAB/Taxonomy HOLD/프리미엄 미완성 코드 통합0. 코드의 flag 기본OFF는 보존하고 새 production artifact만 WRONG_NOTE_ENABLED=true. 서버는 준비완료, 기존APP90은 새UI를 노출하지 않는다. 소수채점/배지/계정삭제/기존논술release flags ON. 프리미엄/콘텐츠 운영 공개/구독결제0.

**비파괴 중단:** 기존 stop.sql로 신규RPC3 EXECUTE를 차단하고 데이터·성적삭제보존 trigger는 유지한다. 앱 flag는 compile-time이므로 배포 후 원격 토글처럼 보고하지 않는다. OFF 앱이 필요하면 후속 빌드. 원인/함수해시/Owner범위 확인 후 기존resume.sql로 권한복원. 이번 stop/resume 실행0.

**후속:** Owner Store 업로드/심사/공개 확인, dedicated 테스트계정으로 hosted Auth·회원탈퇴HTTP·학습/배지queue·다양한 시험조회/복습/삭제·성능/오류·기존APP업데이트 추가검증. 실제 사용자 삭제 금지. 콘텐츠160기술검수·READY685/765·잔여80/고유물리문항미확정 및Track C설계는 보존, 이번 새생산/공개0. 콘텐츠 완성은 무료 출시 게이트가 아니다. [정식 파일·해시·업데이트 설명](app-release-89-preparation-20261125.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보).


## 2026-12-12 사용자 확보 전략 적용

[최신 Owner 전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)에 따라 무료 오답노트 출시를 최우선으로 유지한다. 기존 무료 Phase2/운영 적용/APP91 BUILT 결과는 보존하며 콘텐츠 전체 구축·Track C 완성은 무료 출시 선행 조건이 아니다. 문제·해설 콘텐츠는 검증된 유형부터 지속 구축한다. Track C 문제·해설 통합/재풀이/계보/서버entitlement 설계·개발 결과를 보존하되 **프리미엄 오답 기능 단독 출시는 HOLD**. 내신과 공통 entitlement를 사용하며 전체 통합 프리미엄 완성 후 함께 출시한다. 기존 무료 오답·원본 자료 접근과 구독 만료 후 학습 이력 보존은 유지한다. 이번 문서 반영은 제품/운영/콘텐츠 공개 변경0, [현재 출시 근거](#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보)와 [KPI](admin-integrated-analytics-task10.md#2026-12-12-사용자-확보-kpi-정의)를 연결한다.

## 2026-12-12 APP91 출시 확인과 독립 콘텐츠 운영

Owner가 APP91 1.0.9(91) 정식 출시 완료를 확인했다. [양OS RELEASED·소스·산출물·후속 운영](app-release-89-preparation-20261125.md#2026-12-12-app91-정식-출시-완료)을 현재 기준으로 한다. 위 BUILT/UNRELEASED·업로드대기는 당시 기록이다. 무료 오답 출시 DONE, 배포 후 외부 E2E/실사용/성능/업데이트 검증은 별도 운영 PARTIAL/NOT_TESTED. 기존 코드·콘텐츠160/READY685·프리미엄 설계를 보존한다. 신규 개발 최우선 내신 LAB과 별개로 수능 문항 콘텐츠 구축은 계속하며 프리미엄 단독 출시·실제 구독 활성화 HOLD를 유지한다.

## APP92 수능 LAB 결과와 오답 복습

2026-12-15 [제품 284021de](https://github.com/LC3808/legendstudy-app/commit/284021de62b0a64b6df5af865d8dbe04222d8e7a) · [실제 Flutter UI](task03-result-ux-20261111.md#app92-수능-lab-결과와-오답-복습). APP92 PARTIAL. 기존 openOriginal이 게시글 slug까지만 열던 문제를 수정했다. 목록·상세에서 1회 터치로 기존 PdfViewerPage를 연다. 계정·정답키 버전·문항 범위·시험·과목 occurrence·선택 유형을 검사하고 활성 question 단일 파일만 허용한다. 모호하면 시험지 준비 중, 전송 실패는 재시도 안내. 공개 원본 전체와 확대 기능을 유지한다. 미매핑 또는 파일 SHA256 변경 시 문항 번호와 원본 첫 화면을 표시한다.

운영 읽기 전용 표본 기준은 활성 게시글의 current published 1,183키 30,050문항이다. 카탈로그상 직접 6,645 + resolver 20,350 = 26,995문항 후보. 유형 표기 불일치·미확인 2,450 및 문제 파일 미연결 605 제외. 전수 다운로드·학생 계정 검증 수치가 아니다. 과거 비현행 키는 집계 밖이다. 기존 READY 685/765는 콘텐츠 키 집계이며 160개 검수 자산과 별개다. 무료 crop 추가 공개 0, 프리미엄 HOLD 유지.

검증된 원본 5종의 42문항에 1부터 시작하는 PDF 페이지를 연결했다. 경제 1~5, 통합사회 1~4, 언매 38~42, 미적분 홀수형 1~4·23·24·29·30, 한국사 1~20이다. 한국사는 기존 검수 영역의 페이지와 동일 SHA256을 대조했다. 미적분은 검수본과 공개본의 페이지 구성이 달라 공개본에서 직접 확인한 위치를 사용했다. 나머지 후보 26,953문항은 페이지 미지정이다.

공개 API 식별자 대조 5종, 실제 공개 파일을 주입한 Flutter PDFium 7 PASS. 경제 1·2번 첫 장, 12번 미매핑 첫 장, 통합사회 4번 첫 장, 언매 40번 15쪽(공통 지문 14~15), 미적분 23번 9쪽, 한국사 12번 3쪽. 연속 문서 테스트의 로딩 지연과 빈 캡처를 확인하여 APP92_PAPER_DIR 및 APP92_PAPER(eco/kor/soc/math/history)로 문서별 프로세스를 분리하고 본문 렌더 후 확인했다. 원본 및 시험지 캡처는 저장소에 포함하지 않는다.

변경부 Dart analyze clean, APP92 회귀 264 PASS(채점·등급·오답·PDF·달력·학교·급식·닉네임 포함), 버튼 글꼴 보완 후 관련 58 PASS 별도. 계정 격리·삭제 후 기록·복습 상태·기존 SQL 보존. 신규 운영 쓰기 0. 실제 로그인 기기에서 연속 PDF 전환·계정 변경·네트워크 재시도는 NOT_TESTED. main 제품 병합·서명 빌드·Store 제출 대기, APP91 RELEASED 유지.

## APP92 원본 문항 연결 확대

2026-12-15 [31cc93b1 및 답안 화면](task03-result-ux-20261111.md#app92-답안에서-오답-상세로). 운영 조회만 수행했다. 아래 수량은 현행 공개 정답키와 문항 번호의 조합이다. 선택과목 간 공통 문항과 파일 간 중복 때문에 전체 고유 원문·고유 PDF 수는 미확정이다.

- 1,183키 30,050건 중 연결 후보 26,995 → 28,780건(1,147키, 리소스 ID 1,108개). 유형 미확인 2,450건 중 수능 35개 파일의 홀수형 1,225건 확인. 미연결 605건 중 국어·수학 합본 6개 540건과 사회문화 20건 확인. 짝수형 1,225건과 2026년 5월 고3 언매 45건은 정확한 파일 미확보로 제외했다.
- 공개 PDF 51종(기존 5, 추가 46) SHA256 대조. 기존 5종 42 → 140건, 기존 검수 좌표 4종 110건, 신규 연결 42종 1,785건으로 60키 2,035건 페이지 확인(+1,993). 공개본 텍스트와 번호·선택 영역, 텍스트 없는 한국사는 육안 검수. 미지정 후보 26,745건은 정확한 단일 과목 파일만 첫 장으로 연다. 이번 버전부터 검증 목록 파일의 해시가 바뀌면 잘못된 유형 노출을 막기 위해 열람을 중단하고 재확인을 기다린다.
- 기존 콘텐츠 READY 685키와 현행 17,930건을 대조했고 페이지 인덱스와 겹치는 범위는 6키 155건이다. 기존 이미지 검수 160건 중 공개본과 일치하는 130건의 위치를 활용했다. 다른 판본 미적분 30건은 공개본 위치를 사용했다. 개별 이미지 신규 공개 0, 프리미엄 HOLD.
- 변경 9파일 Dart analyze clean. 직접 연결 6, 회귀 97, PDF 선택·다운로드 11 PASS. 실제 파일을 주입한 Flutter PDFium 360·390dp 각 국어 언매 35번 13쪽, 경제 12번 3쪽, 통합사회 22번 6쪽 본문 확인(6 PASS). 운영 로그인 기기에서 상세부터 전송 실패·재시도 및 계정 전환까지는 NOT_TESTED. 채점·DB 변경 없음. 제품 main 병합·정식 빌드·제출 대기.

## 2026-12-18 운영 범위

[6개년 운영 결과](task03-result-ux-20261111.md#6개년-20261218) 및 [수능 홀수형 결정](decisions.md#수능-시험지-20261218)이 이전 지원 분모와 수집 계획보다 우선한다.

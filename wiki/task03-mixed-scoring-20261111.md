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
- **P2 WN-3(콘텐츠 정확도):** answer_match186/290(64%)·points_match149/290(51%)·`accuracy NOT_VERIFIED`·시각 정확도 독립검증 불가→대량 구축 선결. 현재 `publication_allowed:false`/HOLD로 **올바르게** 차단됨.
- **P3:** blocked_attempts 중복 누적(무해·배열 증가), `WrongNote.points` null-safe 렌더, 상세 버튼 저장중 busy 피드백, 추출 휴리스틱(`확인 사항`·국어34/수학22 경계) 비정형 레이아웃 재점검.

**콘텐츠 독립 검수=NOT_TESTED(근거).** 원본 PDF·908 크롭 PNG(67MB)가 리포지토리에 없고 pymupdf 부재→수학/한국사 시각 정확도·정답/배점 대조 독립 검증 불가. `measure_pilot.py`의 `visual_accuracy=NOT_TESTED`·`physical_unique_questions=NOT_VERIFIED`와 일치. 영역 연결률을 시각 정확도로 승격하지 않는다. `refine.py`는 시험 UUID 하드코딩0의 **일반화 로직**(공지상자 제외/선택과목 컬럼/경계)이며 특정 시험 임시예외가 아니다.

**영역별 판정.** ① 무료 오답노트 운영 적용=**PASS WITH FIXES**(P0/P1 없음; 배포 전 WN-1·WN-2 해소, `account_private.allowed(uuid)` 운영 시그니처 확인; 플래그 dark 유지). ② 전체 콘텐츠 대량 구축=**BLOCKED**(WN-3; Codex 자체 HOLD 정확). ③ 프리미엄 착수=**PASS**(무료/프리미엄 권한 분리·서버 검증형 게이팅 지원). 한 영역 미완료가 타 영역을 일괄 차단하지 않으며, 실제 위험·영향 범위 기준으로 판단했다.

근거: 본 범위 diff 및 `supabase/candidates/wrong_note_phase2/`, `tool/test_wrong_note_phase2_sql.py`, `lib/features/wrong_notes/`, `tool/wrong_note_content/`. Claude 검토는 제품 코드·운영 변경을 포함하지 않는다.

## 2026-12-12 — Claude WN 리뷰 보완 및 운영 의존 검증

독립 리뷰 원본 `eefc2d7a`의 문서 기록을 위에 보존했다. 리뷰 대상 `d4a63d3d` 이후의 최소 수정이며 전체 리뷰를 다시 수행하거나 Claude에게 전송하지 않았다. 운영 DB 쓰기/소급/공개/결제/APP90 산출물 변경0, Taxonomy HOLD 유지.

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

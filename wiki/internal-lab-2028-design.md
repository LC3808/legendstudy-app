# 내신 LAB — 2028 대입 중심 Codex 독립 설계

**현재: 2026-12-12 Owner 설계 종료·실제 개발 승인.** [첫 실행 마일스톤](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12)의 SQL/RPC/Flutter/Rule v2를 구현·격리 검증했다. 아래 문서 중심 CROSS_REVIEW_PENDING 및 구현 전 gate는 설계 동결 당시 이력이며 전체 개발 차단 조건으로 사용하지 않는다. 운영 Migration/실데이터 HOLD는 유지한다.

**기준일 2026-12-12 / CODEX_DESIGN_COMPLETE · CROSS_REVIEW_PENDING · NOT_IMPLEMENTED.** [기존 전체 명세](internal-lab-system-spec.md)를 계승한 추가 설계다. 핵심 대상은 2025학년도 고교 입학생을 중심으로 하는 2028 대입·첫 내신 5등급 cohort이며, 기존 9등급 기록·분석도 유지한다. 입학연도만으로 적용 규정을 확정하지 않는다. 2028 지원자 안에도 졸업생·다른 교육과정 이수자가 있으므로 대입연도, 고교 입학연도, 교육과정, 학기별 기재 규정, 대학 지원자 유형을 각각 보존한다.

이번 변경은 Wiki 및 설계 계약·합성 검증뿐이다. Claude의 별도 독립 조사·아키텍처·UI/UX 결과를 기다리지 않고 Codex안을 완료한다. 두 독립안 고정→교차 검증→통합안→Owner 검토 순으로 진행한다. 교차 검증 전 대규모 제품 구현·실제 데이터 구축·운영 Migration은 금지하며, 앞선 Owner의 추가 Backend/제품 구현 보류도 유지한다. 유료 AI·결제·콘텐츠 공개는 계속 금지한다.

## 1. 공식 자료와 확인 수준

공개 자료를 직접 조회하고, 내려받은 공식 PDF 5건은 SHA256과 페이지를 [근거 목록](design/internal-lab-2028-evidence.json)에 기록했다. 성적 기재 표와 대학 점수표는 PDF 화면도 대조했다. 원본은 임시 조사 폴더에만 있으며 Git에는 원문 전체·학생 자료를 넣지 않는다. 이 조사는 설계에 필요한 대표 규칙 확인이지 대학 전체 데이터 구축이 아니다. `checked_on`은 열람일이며 발행일·효력일·대입연도를 대신하지 않는다.

| ID | 공식 자료 | 확인 범위 및 한계 |
|---|---|---|
| R1 | [교육부훈령 제555호, 시행 2026-03-01](https://star.moe.go.kr/web/contents/m20103.do?id=108056&schM=view) | 제15조 및 적용례: 과목별 기재, 소인수·공동교육과정, 비고. 해설보다 본문 우선 |
| R2 | [2026 고등학교 기재요령 공식 PDF](https://star.moe.go.kr/afile/fileDownload/HtLmn?menuName=m21100&bdId=107752) | 인쇄93–95쪽/PDF99–101: 기재표·예외, 103–104쪽/PDF109–110: 성취·반올림, 116쪽/PDF122: 미이수·대체이수. 2026 고1·2 규정과 고3 규정을 구분 |
| R3 | [평가원 고교학점제: 졸업·이수 기준](https://www.hscredit.kr/about/graduation) | 2026 선택과목 이수 기준 변경 설명. 2025 기록에 소급 적용하지 않음 |
| R4 | [평가원: 2022 교육과정](https://www.hscredit.kr/curriculum/intro) · [성적 기재 안내](https://www.hscredit.kr/about/grade) | 과목 체계·학점제·5등급 도입. 요약의 P/F·성취 설명은 R1/R2의 실제 기재 계약으로 재확인 |
| R5 | [교육부·평가원 2028 수능 안내](https://www.moe.go.kr/boardCnts/viewRenew.do?boardID=294&boardSeq=103113&lev=0&m=020402) | 첨부 예시문항 안내 PDF 인쇄1–6쪽: 영역/선택/평가 구조. 예시문항은 실제 입결이 아님 |
| R6 | [대교협 2028 시행계획 발표, 2026-04-30](https://kcue.or.kr/news/sub02/sub01.php?at=view&idx=2765091) | 대학 시행계획 공개 확인. 최종 수시·정시 모집요강과 동일시하지 않음 |
| U1 | [연세대 서울 2028 시행계획](https://www2.yonsei.ac.kr/entrance/plan/2028_plan.pdf) | 인쇄11쪽/PDF15, 추천형: 단계·등급/성취 반영·감점. 상세는 추후 모집요강이라는 각주 포함 |
| U2 | [연세대 미래 2028 시행계획](https://admission.yonsei.ac.kr/mirae/admission/data/2028_M_Plan.pdf) | 인쇄11–13쪽/PDF13–15: 5등급·9등급 분기, 상위과목·성취분포·필수이수·출결 |
| U3 | [한양대 현재 공지, 2026-06-18](https://go.hanyang.ac.kr/web/notice/notice_view.do?bn=20977&m_type=IPSI) | 현 첨부 인쇄10·31–32쪽/PDF13·34–35: 추천형·정량/정성·최저. 검색의 4월판 대신 현재 공지 첨부 사용 |
| U4 | [서울대 2028 시행계획 공지](https://admission.snu.ac.kr/undergraduate/notice?bbsidx=168854&md=v) | 공지 확인, 첨부 URL 404로 이번 원문 취득 실패. 서울대 구체 산식 검증 완료로 취급하지 않음 |

공식 포털의 [2026-07-18 상담 답변](https://star.moe.go.kr/web/contents/m30103.do?id=124752&schM=view)에는 과학탐구실험·체육예술을 ‘이수여부’로 옮긴 부분이 있으나 R1 제15조④2 및 R2 원문은 ‘성취도’다. 이 충돌은 원 지침/PDF를 우선하여 A–C로 설계했다. 단일 검색 요약이나 상담 인용만으로 필드 정의를 덮어쓰지 않는 사례로 보존한다.

## 2. 성적 기재 프로필과 시간 축

다음 표는 R1 제15조와 R2 인쇄93–95쪽의 재구성이다. `○`는 그 프로필의 기재 대상, `—`는 미기재이며 0이 아니다. 과목명·교과·학점은 공통으로 보존한다. 원점수는 학교 내부 성적일람표에 존재해도 학생부에 기재되는 값과 구분한다.

| 프로필 | 원점수/평균 | 성취도 | 분포 | 석차 | 수강자수 |
|---|---|---|---|---|---|
| 2022 공통(과학탐구실험 제외), 일반·진로·그 밖의 융합선택, 전문교과 | ○ | A–E | ○ | 1–5 | ○ |
| 지정 사회·과학 융합선택 9과목, 특수교육 전문교과 | ○ | A–E | ○ | 미산출 | ○ |
| 과학탐구실험·체육예술(특목 선택과목 예외 제외) | — | A–C | — | — | — |
| 교양 | — | — | — | — | — |
| 공동교육과정·온라인학교 | 해당 기본 프로필 | 해당 기본 프로필 | 해당 기본 프로필 | 미산출 | 해당 기본 프로필 |
| 석차 산출 대상의 수강자수≤5 | ○ | A–E | ○ | 학교의 일관된 기재방식에 따라 1–5 또는 미산출 | ○ |
| 학교 밖 교육 | 미기재 표식 | 미기재 표식 | 미기재 표식 | 미기재 표식 | 미기재 표식 |

교양의 P는 `completion_mark`에 저장하며 achievement=A나 rank=1로 변환하지 않는다. 특목 체육·예술 선택은 학교 명칭만으로 A–C 처리하지 않고 실제 편제에 따른다. ‘융합’이라는 단어가 있다는 이유로 모든 과목의 석차를 제거하지 않는다. 지정9과목과 공식 교육과정/편제 key를 검증하며 HOLD taxonomy를 배포하지 않는다.

2022 프로필에는 표준편차를 요구하지 않는다. 2015 일반·진로 및 과거 예외 프로필은 기존 원척도와 표준편차 허용 여부를 보존한다. 과목 내부 평가계획의 분할점수와 학생의 성취도는 다른 사실이다. 학교별 분할점수를 모르는 상태에서 원점수로 성취도를 재생성하지 않는다.

R3에 따르면 2026학년도 선택과목은 출석 기준을 적용하며 공통과목과 구분한다. 같은 2025 입학 cohort라도 2025 학기와 2026 학기의 이수 규정이 달라질 수 있다. 따라서 `assessment_scheme_revisions`는 curriculum뿐 아니라 규정 효력기간·과목 편제·개설방식·이수정책을 가진다. 제도 적용은 `(record academic_year, semester, actual curriculum, course profile, delivery, exception evidence)`로 판정한다. 시스템 오늘 날짜를 과거 학기에 적용하지 않는다.

R2 인쇄116쪽의 학생부 미이수 행은 학점·성적란이 미기재 표식이다. `document_kind=student_record`와 `not_completed`가 확인되면 해당 숫자/성취도는 NULL이며, 내부 평가에서 얻은 점수를 그 빈칸에 끼워 넣지 않는다. 보충지도 후 이수와 미이수도 다르므로 낮은 원점수만으로 미이수를 판정하지 않는다.

### 기존 계약에서 바로잡은 의미

- `not_taken`은 미수강이다. 수강했으나 학점을 취득하지 못한 `not_completed`, 재이수 `retaken`, 대체이수 `substituted`, 아직 불명인 `unknown`을 구분한다. 원문 비고의 상태가 확인되기 전 자동 추정하지 않는다.
- 편성/분석 가중치 `weight`와 실제 취득 `earned_credits`를 구분한다. 후자는 실제 0을 허용한다. 교과 합만으로 창체까지 포함한 졸업 가능 판정을 내리지 않는다.
- 성적 미기재(`not_recorded`), 적용대상 아님(`not_applicable`), 빈 셀(`blank`), 판독불가(`unreadable`), 미확인(`unknown`)은 서로 다르다. raw OCR는 여전히 확정값으로 저장하지 않는다.
- R2의 분포는 소수 첫째 자리 반올림이므로 기존 ‘합계 정확히100’ 검사를 수정한다. 모든 구간이 있을 때 Decimal로 `abs(sum−100) ≤ category_count×0.05`를 확인한다. 99.9/100.1을 자동 오탈자로 판정하거나 재정규화하지 않는다. 허용 오차는 이 반올림 프로필에만 적용한다. 구간 누락은 합계 검증 불가다.
- `replaces_course_key`는 재/대체이수 관계를 추적한다. 같은 학생·목적·curriculum 안에서 확인하고 cycle·자기참조를 거부한다. R2 인쇄116쪽은 나이스의 이전 미이수 성적처리 결과 삭제를 설명한다. 앱의 과거 확인 snapshot은 감사/정정 이력으로 보존하되 현재 학생부 projection과 대학 입력에는 대체된 이전행을 중복 포함하지 않는다. 데이터 삭제 요청은 별도 기존 erasure 계약을 따른다. 대학의 추가 중복/재이수 반영 규칙이 불명하면 `RULE_INCOMPLETE`다.

## 3. 대표 대학 규칙이 요구하는 엔진 표현력

아래는 공식 원문에서 확인한 차이만 요약한 것이며 운영용 대학 Rule seed가 아니다. 시행계획의 점수표를 읽었다는 사실과 전형 전체 계산 검증은 구분한다.

| 출처·범위 | 확인한 규칙 | 설계 영향 / 미확정 |
|---|---|---|
| U1 서울 추천형 | 1단계 교과, 2단계 교과80/서류20. A그룹 등급70/성취30; B그룹 하위 성취 감점 상한10 | 그룹별 변환 후 학점 가중, 상한, 단계별 결과, 정성평가 분리. B 감점 세부계수·예외는 최종요강 필요 |
| U2 미래 5등급 | 상위16개 또는 전과목, 등급75/성취25, 성취분포 조건에 따른 조정. 자연·의예 이수과목 조건 | 변환 후 선택 순서, 분포 predicate, 이수 조건. A→B와 B→C의 연속 적용 여부·상위16 동률 처리 등 불명 세부는 검증 전 차단 |
| U2 미래 9등급 | 같은 책자에 별도 산식·과목선택·결측 대체 규정 | 2028이라는 이유로 9등급을5등급으로 바꾸지 않음. 공식 지원자 분기 선택 후 그 분기만 계산 |
| U3 한양 추천형 | 교과60/종합평가40, 석차 있는 과목의 정량평가, 조건별 수능최저. 인쇄10쪽의 최저는 영역별 기준 | 정성40을 성적으로 추정 금지. 각3등급 조건을 등급합9로 치환 금지. 정량 환산표 등 미공개 세부는 보류 |

### Rule DSL v2 — 분기, 과목 변환, 부분 결과

[DSL v2 JSON Schema](design/internal-lab-rule-v2.schema.json)는 v1을 보존하면서 과목 행별 계산을 추가한다. 기존 v1만으로 위 사례를 모두 처리한다고 주장하지 않는다. 식별자·숫자 타입·연산 arity·행 scope·DAG·횟수 상한을 compile 단계에서 검증한다. 숫자는 Decimal, 코드/eval/SQL/외부 URL 실행은 금지한다.

1. **문서 선택:** 대학/캠퍼스/모집단위/대입연도/전형/지원자유형→정확 revision. 예고·시행계획·최종·정정·철회 상태를 분리한다. 정정은 supersedes 관계와 바뀐 clause를 지정하며 최근 수정일만으로 다른 전형의 전체 규칙을 치환하지 않는다.
2. **입력 분기:** `applicant_scope`가 5등급·9등급·검정고시 등 공식 분기를 선택한다. `scheme_revision_id`는 대표 척도 anchor이고 전체 과목을 그 값 하나로 필터링하지 않는다. 같은 2022 transcript의 rank5/A–C/P 프로필을 `accepted_profile_revisions`로 명시한다. 혼합 학적의 적용법이 미확정이면 unsupported다.
3. **정규화/선택:** 학기 cutoff→실제 편제/이수조건→공식 반영그룹→행별 점수변환→공식 순서의 상위N/가중집계. 선택 전후 변환 순서를 trace에 남긴다. 명칭·학교 선호도를 통해 대상과목을 임의 보충하지 않는다.
4. **행 연산:** `row_field`, `map_rows`, `filter_where`로 분포합·성취 변환·공식표 lookup을 조합한다. `map_rows`는 immutable 입력을 받아 계산열을 가진 파생행을 만든다. 원래 성취도는 불변이다. `count`, `all`, `any`, `not`으로 필수이수/수능최저를 나타낸다. 다른 행/tenant 접근과 무제한 반복을 금지한다.
5. **단계/조건:** grade conversion, eligibility, CSAT minimum, attendance, qualitative/document/interview는 독립 component다. 공통 `coverage`가 각 component의 source clause, 지원 상태, 필수입력, 공식예제 검증, scalar/qualitative, 연결 stage를 지정한다. 문서의 ‘미정’과 입력 누락을 다른 reason으로 반환한다.
6. **결과:** 완료한 component는 부분 결과로 표시할 수 있지만 전형 총점은 모든 필요 component가 공식적으로 계산/관측될 때만 산출한다. 대학 내부 정성평가값을 예측하거나0으로 채워 총점을 만들지 않는다. 신뢰도 LLM 점수로 unknown을 PASS 처리하지 않는다.

v2의 map expression은 명시적인 `scope=row` DAG만 참조한다. `ref`는 dataset scope에서만, `row_field`는 row scope에서만 허용한다. `map_rows/filter_where`만 두 scope를 연결한다. compile은 모든 node(출력에서 미참조인 node 포함)의 cycle·참조·scope·출력 타입을 검사한다. `map_rows`의 결과 필드는 allowlisted `calc_*`이며 한 map 안의 다른 계산열을 참조하지 않는다. 연속 변환은 별도 map node로 명시한다. 최대500과목, 전체node≤10,000, depth≤32, 평가 node-budget을 제한한다.

동률 처리 미상은 랜덤/UUID 정렬로 우열을 만들지 않고 `TIE_POLICY_UNRESOLVED`. 분모0·lookup key 누락·표준편차0은 unknown. 대학의 명시적 결측 대체만 clause 근거와 함께 허용하며 원본값을 채워 넣지는 않는다. 반올림 단계·방법·scale은 node별 명시하고 최종 반올림으로 중간 절사를 대체하지 않는다.

### 수능 입력 계약

R5의 2028 수능은 통합사회와 통합과학 점수를 각각 가진다. 내신5등급을 수능등급 상한5로 재사용하지 않는다. 기존 수능 LAB의 source snapshot을 adapter로 읽되 `exam_regime=csat2028`, 실제/모의/가정, 시험 occurrence, 영역별 응시여부·등급·표준점수·백분위·출처를 고정한다. 수능최저에서 두 탐구의 평균/상위1/각각/영역수를 어떻게 처리하는지는 대학 clause가 결정한다. ‘3개 영역 각3 이내’와 ‘3개 합9 이내’는 별개 predicate다. 실제 결과 이전에는 목표 시뮬레이션임을 표시하고 수능최저 충족 확정으로 표현하지 않는다.

## 4. DB·API 변경 계약

새 DB를 추가하지 않고 기존 50테이블 초안을 수정한다. [Dictionary](internal-lab-data-dictionary.md)·[비적용 DDL](design/internal-lab-schema.draft.sql)·[OpenAPI](design/internal-lab-openapi.json)가 같은 정의를 가진다. 아직 배포하지 않은 계약이므로 이번 수정에 운영 migration/backfill은 없다. 이전 후보 fixture도 새 의미로 조용히 재해석하지 않고 버전을 확인한다.

| 대상 | 수정 | 보존·권한 |
|---|---|---|
| assessment_scheme_revisions | scheme_key, 효력기간, credit_policy. rank5/rank9/achievement/pass/ungraded. unique(curriculum_id,scheme_key,revision) | 공식 source·불변 revision, 공개 projection 검수 필수 |
| course_results/research_course_results | recording_context, completion_mark, earned_credits, replaces_course_key; completion 세분화·분포 반올림 의미 수정 | 동일 CourseFacts; 앱 owner와 dataset 권한은 계속 분리 |
| admission_rule_revisions | applicant_scope, dsl_version, coverage, supersedes_id, published_on | source+validity와 발표일 분리; branch/지원 프로필 완전성검사 |
| official_outcome_statistics | comparison_contract | 학년도·척도·전형·metric·모집단·분모·환산revision·지원자유형을 묶어 비교 gate |
| admission_evaluations | kind에 conditions/comparison 추가; Conversion에 component/availability/비교 gate | input manifest와 파생결과 불변; 삭제·RLS 기존 계약 |

`RecordingContext`는 실제 편제 유형, 개설방식, 기록 학년도, 원문 비고, source document kind를 담는다. scheme 자체의 효력/공식source는 서버 catalog를 읽어 결정하며 클라이언트가 임의 profile을 만들어 확정할 수 없다. 교육과정 일치·대체과목 연결·원문 대조는 schema 검사를 통과해도 RPC에서 추가 검사한다.

`Conversion`은 `source_stage`, `calculation_status`, `components`, `comparison`을 추가한다. 상태는 complete/partial/unavailable/unsupported, 각 component는 calculated/needs_input/rule_incomplete/qualitative_only/not_applicable. 조건 tri-state는 유지한다. `score`는 전체 총점이 정의되고 완결된 경우만 값이 있으며 부분점수는 component에 있다. `ComparisonGate`가 차단이면 delta·percentile·probability 생성0. 기존 prediction operation은 검증자료 없을 때 MODEL_NOT_READY로 종료한다.

요청의 `as_of`는 과거 재현 목적에 한정하며 server 현재 권한·삭제·철회를 무시하는 수단이 아니다. 이전 규칙 재현 결과는 당시 규정임을 표시하고 현재 지원 가능 판단으로 제시하지 않는다. APP/WEB은 같은 availability를 사용한다. public API의 자유문자열 error는 SCHEME_CONTEXT, RECORDING_PROFILE_MISMATCH, RULE_INCOMPLETE, TIE_POLICY_UNRESOLVED, OUTCOME_NOT_AVAILABLE, INCOMPARABLE_REGIME, MODEL_NOT_READY를 구분한다.

## 5. 실제 2028 입결 전 제공 가능한 분석

| 기능 | 허용 출력 | 금지/차단 |
|---|---|---|
| 개인 성적 | 5등급 내 학기/누적/교과조합 평균, A–E/A–C 별도 분포, 이수 coverage, 정정/가정 비교 | 서로 다른 원척도의 단일 평균, 전국 석차 추정 |
| 공식 환산 | 검증된 공식 clause 범위의 점수·산식 trace·반영/제외 과목·정책일 | 불명 감점·지원자 분기·동률을 임의 보정한 총점 |
| 지원 조건 | 졸업/추천/필수이수/농어촌 등 조건별 충족·미충족·확인필요 | 단순 학교 선택만으로 농어촌 자격 인증, 정성 합격 판정 |
| 수능최저 | 주어진 실제 시험 또는 가정값의 조건 판정; 가정표시 | 모의값을 실제 충족으로 표시 |
| 입결 열람 | 과거9등급 공식 입결은 해당 연도·척도의 역사 자료로 별도 열람 | 2028 5등급 성적과 차이·안정권 산출,9→5환산 |
| 2028 입결 비교 | 현재 unavailable, 정확한 이유와 후속 공개자료 필요 표시 | 0점·가상 입결·전년도 환산값 채우기 |
| 통계적 합격 예측 | 현재 미제공. 실제 outcome과 검증된 모델 확보 후 별도 심사 | 합격확률·상향/적정/안정 표시, 근거 없는 AI 예측 |
| 진로/과목 계획 | 공식 필수·권장·평가참고 과목을 구분하고 이수 예정 계획과 대조 | 권장 미이수를 지원불가로 단정, 계획을 실제이수로 저장 |

`comparison_contract`는 admission_year, curriculum/grade_regime, applicant_scope, route/campus/unit, 모집단(지원/합격/최종등록), metric 정의·단위·분모·공식rule revision, 발표상태를 가진다. 불명 하나라도 자동 비교 차단. 공식 대학이 5/9 지원자별 서로 다른 환산식을 제공하더라도 이는 해당 전형 산출일 뿐 모집단의 입결 분포나 합격확률이 동등해졌다는 근거가 아니다. 데이터가 확보되어도 모델은 학교·연도 holdout, 동일학생 누출 방지, 시점별 feature cutoff, 표본/보정/불확실성·privacy 검증을 별도 통과해야 한다.

## 6. 기존 13화면에 적용할 UI/UX

하단 탭·LAB 구조와 Flutter Native, Light & Refined는 그대로다. 새 홈/경쟁 탭을 만들지 않는다. [13화면 명세](internal-lab-ui-spec.md)에 아래를 연결한다.

- 홈/입력: 목표 대입연도는 기본 제안만 하고 사용자 확인을 받는다. ‘2028 대입 / 2022 교육과정 / 내신5등급’은 서로 다른 표시다. 졸업생·편입 예외는 직접 수정 가능한 context 확인 경로를 제공한다.
- 사진 확인: 원본의 `·`, P, 빈칸,0,미이수·재이수를 구별한다. 성적란 없는 정상 과목에 오류 배지를 붙이지 않는다. 표준편차 입력을 불필요하게 요구하지 않는다. 모든 자동 추출은 원문 대조 후 확정한다.
- 분석: 5등급과9등급은 별도 요약, 성취도·학점취득은 별도 영역이다. 미확보학기와 미수강·미이수의 안내를 다르게 한다. 99.9% 분포를 사용자에게 억지 수정시키지 않는다.
- 대학 분석: 상단은 대학·캠퍼스·전형·2028·자료 단계/발표일. 본문은 `공식 환산`, `지원 조건`, `공식 입결`, `합격 예측` 네 영역이다. ‘공식’은 근거가 공식이라는 뜻이며 대학 인증/합격보장이 아니다.
- 부분 계산: ‘확인된 교과 부분 점수’와 ‘최종요강 확인 필요’를 함께 보여준다. 정성평가·미정 감점을0으로 채운 총점 게이지를 표시하지 않는다. 확인 필요 항목에는 해당 근거 페이지와 보완 행동을 붙인다.
- 입결 없음: ‘2028학년도 실제 입결이 아직 없습니다.’를 표시한다. 과거 자료는 별도 역사 목록으로 이동하며 5등급 그래프에 겹치지 않는다. 예측 영역은 미제공 이유를 설명하고 유료 업그레이드로 해제되는 것처럼 보이지 않게 한다.
- 접근성: 점수 유무·조건 상태·가정은 색 외 텍스트,360px/200% 세로 카드, screenreader 읽기 순서. WEB 비교표와 APP 카드가 같은 component/status를 표시한다.

## 7. 보존 검토와 진접고 연구 경계

일곱 보존 질문의 이번 적용: (1) 학기 발생/기록/규정발표/정정·효력을 분리, (2) input/source/rule revision과 hash로 재현, (3) 새규정으로 기존행 UPDATE 금지, (4) 앱 auth.users와 dataset별 연구ID 분리, (5) 성적사실·지원판단·합불/등록 outcome 분리, (6) 목적·접근권한·보관/삭제 승인 없으면 수집0, (7) 환산/모델/가정은 파생이며 원성적을 대체하지 않음.

진접고 **2027 대입 cohort**는 2015/9등급 계열의 향후 연구 후보로 보존한다. 2024 고1-2,2025 고2-1·2,2026 고3-1 네 학기와 고1-1 미확보를 유지한다. 현재 원본보존만, 실제 DB 반입·전수 OCR·엑셀 재작업 HOLD. 2028 5등급 outcome의 대체 학습자료로 자동 pooling하지 않는다. 이번 합성 fixture에 실제 학생값을 사용하지 않았다.

## 8. Claude 독립 설계와 교차 검증 계약

현재 세션의 실행 가능한 모델/CLI에서 Claude 실행 경로를 확인하지 못했다. 다른 모델을 Claude로 대체하거나 Claude가 검토했다고 기록하지 않는다. Owner가 지시한 별도 Claude 작업의 실제 결과·source SHA·원문 근거를 받기 전 상태는 **CLAUDE_RESULT_PENDING / CROSS_REVIEW_NOT_STARTED**다. Codex 설계 완료와 이를 구분한다.

1. Claude는 같은 Owner 요구사항·공식 Phase0·공식자료를 출발점으로 독립 조사/아키텍처/UI안을 고정한다. 독립안 확정 전 Codex안을 정답으로 제시하지 않는다.
2. 양측 완료 시 각 작성자·기준일·commit·출처별 hash/page·확인/미확인 범위를 남긴다. 동일 자료 사용 자체는 문제없으나 동일 오류 복제를 독립확인으로 인정하지 않는다.
3. 아래 비교표에 양측 결론·근거·불일치·최종결정·담당·회귀 fixture를 기록한다. 현재 Claude 열을 임의 채우지 않는다.
4. 사실 충돌은 공식 원문/적용례/최신 정정으로 해결한다. 정책 선택은 Owner에게 구체 선택지와 영향을 제시한다. 기술 선택은 데이터 손실·재현성·비용·UI 접근성으로 비교한다.
5. P0(척도혼합,잘못된자격,원본변조,개인정보,거짓예측)·P1(적용연도,분모,계산순서,누락/완결 오표시) 미해결0이 통합안 조건이다. source 미확정 항목은 비활성 명세로 합의할 수 있지만 검증완료로 승격하지 않는다.
6. 합의한 통합안을 기존 공식 Wiki에 선택 반영하고 Owner 검토 후 구현 순서를 정한다. Claude 단순 동의나 Codex 자체 테스트만으로 교차 검증 PASS 처리하지 않는다.

| 검토 ID | Codex 독립 결론 | Claude | 수용 증거 |
|---|---|---|---|
| X01 | 2028 중심+9등급 지속, 지원자 분기 | PENDING | cohort/과거재현 fixture |
| X02 | 기재 프로필·2026 이수정책·P/미이수 구분 | PENDING | R1/R2 대조·필드별 fixture |
| X03 | 분포 반올림·missing/0·학점 의미 | PENDING | 경계/분모 fixture |
| X04 | map/필터/선택순서·공식 source revision | PENDING | U1–U3 clause→DSL trace |
| X05 | 조건·환산·입결·예측 분리 | PENDING | 미발표·타척도 차단 fixture |
| X06 | 부분 결과·정성평가·입결없음 UX | PENDING | APP/WEB 네 영역·실패 흐름 |
| X07 | 개인/연구·공통인프라·삭제/RLS | PENDING | 범위별 위협검토·추후 JWT E2E |
| X08 | 비용·points·콘텐츠·기존13화면 회귀 | PENDING | 기존 정책과 인터페이스 대조 |

완료 기준: Codex 상세 설계와 정적 계약 검증은 이번 수행 범위, Claude 독립안·교차검증·통합승인은 후속 미완료다. 모든 대학의 최종요강이나 2028 실제 입결이 확보됐다는 주장은 하지 않는다. 100% 목표는 확인 가능한 근거와 미해결 경계를 누락 없이 설계하는 기준이며 미검증 수치를 채우는 근거가 아니다.

## 9. 정적 검증 결과

[기존 계약 검사](design/internal-lab-design-validation.json): 50테이블494컬럼, SQL315문장 파싱·106FK 참조대상, 전표default-deny RLS, OpenAPI42/125, 합성11+기존Rule5 PASS. [2028 추가 검사](design/internal-lab-2028-validation.json): schema·참조graph/scope·분포경계·미수강/미이수·수능9등급·부분점수 등31건 PASS. [재현 스크립트](design/validate_internal_lab_2028.py)와 [합성입력](design/internal-lab-2028-synthetic.json)을 보존했다. v2 schema는28연산이며 엔진 구현/전체 type compiler/실제 대학 계산/RLS 실행·부하·UI 실기기 검증은 NOT_TESTED다. 이 결과는 Claude 교차 검증을 대체하지 않는다.

Codex 독립안 고정 source: `273e67ebc12547f81345a7172515026edd277c1b`. 게시 직전 추가된 main `d7016593`의 [사용자 확보·무료 단계 출시·수능/내신 통합 프리미엄 전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)을 보존했다. 이 정책 연결은 Claude 설계와의 교차 검증이 아니다. 무료 기능별 단계 출시와 통합 프리미엄 공동 출시를 분리하며 기존 상세 명세 검토·교차 검증·Owner 승인 순서를 유지한다.

공식 게시 `34df79ee` push 후 공식 main checkout의 `python3 tool/check_wiki_handoff.py --official` PASS를 확인했다. current-status11,931bytes·내부링크4,495, Wiki/출시기록/Git 정합성 PASS. Codex 정적 설계 검증47건(기존16+2028추가31)과 문서 게시 완료이며, Claude/실제 엔진/운영 검증의 완료를 뜻하지 않는다.

## 10. APP91 이후 개발 집중과 자격 조건 상세 보완

[2026-12-12 Owner 결정](decisions.md#2026-12-12-app91-출시와-내신-lab-최우선)에 따라 APP91은 출시 완료, 신규 개발 최우선은 내신 LAB이다. 위 Codex 독립안 고정본을 덮어쓰지 않고 다음 보완을 후속 delta로 남긴다. 기존 50테이블/494컬럼·42API/125schema·47건 정적검증 결과는 그대로이며 이번에는 정책·조건 명세만 보완했다. Claude 결과 미수령/교차검증 미시작 상태는 유지한다. 설계 우선·HOLD·후속 Owner 검토 순서도 동일하다.

### 농어촌·특별전형 조건 분기

기존 공식 U1 PDF의 인쇄15쪽/PDF19(수시 기회균형), 인쇄23쪽/PDF27(정시 고른기회)을 추가 대조했다. 이는 한 대학의 대표 clause이며 전국 공통 지원자격이나 최종 모집요강으로 일반화하지 않는다. 일반/농어촌/기타 기회균형은 `admission_rule_revisions`의 공식 전형·대상·revision으로 분리한다. 이름이 같아도 캠퍼스·전형·학년도·모집단위 적용범위가 다르면 별도 규칙이다.

| 대표 clause | 조건 모델의 요구사항 | 금지되는 단축 판정 |
|---|---|---|
| 농어촌 중·고 전 교육과정 경로 | 학교 소재지 및 전 교육과정 이수, 같은 재학기간의 학생·부·모 거주, 졸업일까지 유지 조건을 각각 평가 | 현재 학교 코드나 주소 하나로 6년 자격을 확정 |
| 농어촌 초·중·고 전 교육과정 경로 | 학교/학생 거주 전 기간 조건; 부모 거주 조건은 앞 경로와 구별 | 두 경로의 조건을 합치거나 부모 조건을 자동 추가 |
| 제외 학교 이력 | 해당 대학이 명시한 학교 유형의 재학 사실을 별도 predicate로 판단 | 현재 일반고라는 이유로 이전 학교 이력을 무시 |
| 졸업예정자 | 현재까지의 조건과 미래 졸업일까지 유지 의무를 분리 | 미래 기간을 이미 충족했다고 표시 |
| 특성화고 정시 분기 | U1은 2028.2 졸업예정자의 동일 계열 교과군/24학점과 이전 졸업자의 기준학과/30단위를 구별 | 24학점과30단위를 동일 수치로 환산하거나 이름만으로 동일계열 추측 |
| 기타 기회균형 | 대학이 요구하는 법정 자격/증빙 종류와 효력기준일을 clause로 고정 | 성적·학교·지역으로 소득/장애/보훈 자격 추론 |

조건식은 전형 공통조건 AND 허용된 자격 경로 중 하나(OR) AND 대학별 제외조건의 조합이다. 3값 논리에서 AND는 false가 하나면 false, 전부 true면 true, 그 외 unknown; OR는 true가 하나면 true, 전부 false면 false, 그 외 unknown; NOT unknown은 unknown이다. 다만 사실 판정값과 신뢰도는 별개다. 자가신고 true만으로 verified가 되지 않는다. 상세 예외(행정구역 변경, 부모 관계 변동, 재학 공백 등)가 원문에 없으면 임의 보정하지 않고 `SOURCE_INCOMPLETE`와 대학 확인을 표시한다.

기존 input manifest의 자격 facts와 조건 결과는 clause ID·공식 revision·평가기준일·대상기간·출처 reference·verified/self_reported/unknown을 함께 고정한다. 미확보 기간과 명시적인 불충족을 구분한다. 원본 주민번호·가족 전체 주소 이력을 MVP DB에 추가 수집하지 않는다. 향후 적법한 확인 절차가 승인되면 최소한의 조건별 사실/검증 reference만 기존 계약으로 연결하며, 연구 대상 ID를 개인 사용자와 자동 연결하지 않는다. 이번 보완은 자료 수집·증빙 업로드·새 테이블 승인이나 API 런타임 구현이 아니다.

APP/WEB 지원조건 영역은 ‘충족(확인 범위) / 불충족 / 추가 확인 필요’와 자가신고 표식을 함께 보여 준다. 졸업일까지 유지해야 하는 조건·미공개 세칙·미제공 정보는 각각 따로 표시한다. 조건 통과는 공식 환산점수·수능최저·합격 가능성 결과를 대신하지 않는다. 원문 clause와 사용자가 입력한 사실을 펼쳐 대조할 수 있도록 기존 13화면 중 대학 분석 화면에 연결한다.

### 추가 교차검증 수용 사례

아래는 후속 구현 및 Claude X05/X06 검토용 명세 사례다. 이번 실행 테스트47건에 포함하지 않는다.

| 입력 상황 | 요구 결과 |
|---|---|
| 현재 농어촌 학교만 확인, 과거 이력 없음 | 추가 확인 필요; 자격 확정 금지 |
| 중·고 경로의 부모 거주기간 한쪽 미확인 | 해당 경로 unknown; 다른 경로 독립 평가 |
| 초·중·고 경로 확인, 부모 거주자료 없음 | 해당 경로에 없는 부모 조건을 새로 요구하지 않음 |
| 한 경로 false, 다른 경로 unknown | 전체 자격 unknown |
| 일반고 전학 전 제외 학교 재학 확인 | 해당 대학 제외 clause에 따라 false; 원문 근거 제시 |
| 졸업예정자의 현재 조건 true | 현재 범위와 미래 유지조건 표시; 최종 자격 확정 금지 |
| 특성화고 2028.2와2027.2 졸업 이력 | 각각 해당 교과군/학점 또는 기준학과/단위 branch 적용 |
| 조건 true 전부 자가신고 | 자가신고 기반 결과; verified 표시 금지 |
| 성적이 높지만 특별전형 증빙 미확인 | 환산 결과와 자격 unknown을 동시에 유지 |
| 대학 세칙 수정 | 새 revision 재평가; 이전 결과/입력/근거는 불변 보존 |

다음 진행은 Claude 독립안 고정 후 X01–X08 및 위 사례 대조→불일치 근거 해결→통합 명세→Owner 검토다. 수능 콘텐츠 구축과 출시 후 운영 검증은 별도 진행하며 이를 이유로 내신 설계를 다시 시작하지 않는다.

## 11. 실제 구현 전환과 발견된 계약 결함

Owner가 상세 설계 완료를 수용하여 실제 개발을 승인했다. [구현 `3ebc8c03`·실행 검증](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12)에서 성적117SQL·기출25SQL·실행Rule61·Flutter2926PASS를 확인했다. v2 Schema의 중복not은 제거해 **27개 고유 연산**으로 고쳤다. 기존 §9의28개와 NOT_IMPLEMENTED는 당시 설계 검증 이력이다. [기존 정적검사](design/internal-lab-2028-validation.json)는 엔진을 실행하지 않아 `NOT_EVALUATED_BY_THIS_SCRIPT`로 범위를 명확히 했고 실행 결과는 별도 코드 증거를 따른다. 원본설계·이전검증을 삭제하거나 전면 조사하지 않았다.

Claude 독립 문서검토 미완료는 전체 구현 gate가 아니다. 이제 실제 SQL/코드/UI 연결을 교차 검토하며 중대한 정책/운영영향만 Owner에게 요청한다. 실제 대학 전체 계산기·2028입결·합격확률·운영 배포는 제공하지 않는다.

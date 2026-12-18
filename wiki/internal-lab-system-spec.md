# 내신 LAB Phase 1A–1C 상세 시스템 아키텍처

**최신 실행 상태:** [Owner 개발 승인 및 첫 마일스톤](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12). 기존 아래 설계 검토/구현 HOLD는 이번 Owner 승인으로 대체되며 CROSS_REVIEW_PENDING이 구현을 차단하지 않는다. 아래 A–N은 전체 목표 명세이고 50테이블 전체 구현 완료를 뜻하지 않는다.

**2026-12-12 Owner 순서 조정 / DESIGNED · OWNER_REVIEW_REQUIRED.** 이 문서는 [Phase0](internal-lab-phase0-20261212.md)의 논리 모델·정책을 구체화한 구현 명세다. 완료된 조사·기초 설계를 다시 시작하지 않는다. [Dictionary·ERD·DDL](internal-lab-data-dictionary.md), [API·RPC](internal-lab-api-spec.md), [13화면·사용자 흐름](internal-lab-ui-spec.md)이 같은 공식 Wiki 상세 명세를 이룬다. 별도 인수인계 상태 문서가 아니다.

현재 작업은 설계 검증까지다. 기존 구현 후보 `e4e9c417`/개발 브랜치 `codex/internal-lab-phase1-20261212`는 참고·보존하며 추가 Backend/제품 구현, 실제 데이터 확보·반입·전수 OCR·엑셀 재작업을 보류한다. Owner가 이 명세를 검토한 후 후속 구현 범위를 확정한다. 이전 Phase1 구현·OCR 테스트는 역사적 증거이며 이번 상세 명세의 구현 완료 근거가 아니다. APP90/91 소스·산출물을 보존한다. 무료 오답노트는 APP91로 출시 완료했으며, 미승인 오답 후보 병합 금지와 Taxonomy15fe19c2/셀티·AWS HOLD를 유지한다.

추가 Owner 결정: **2028 대입·첫5등급 cohort 중심**의 [Codex 독립 설계·공식 근거](internal-lab-2028-design.md)를 적용한다. 9등급 지속 지원, Claude 독립안 수령·교차 검증·통합안 검토 전 대규모 구현/실제 구축/운영 Migration 금지. 기존 상세 명세의 프로필·분포·Rule 계약은 이 후속 수정과 함께 읽는다.

## A. 5개 시스템과 공통 인프라

```mermaid
flowchart TD
  APP[Flutter Native APP] --> API[동일 버전 Backend 계약]
  WEB[WEB] --> API
  API --> A[Academic Record]
  API --> B[Admission Intelligence]
  API --> C[School Exam Bank]
  API --> D[AI Learning Engine]
  API --> E[Contribution and Entitlement]
  B -->|확정 입력 snapshot 읽기| A
  D -->|검수된 revision만| C
  D -->|서버 권한과 예산 예약| E
  C -->|검수된 기여 delta event| E
  A --> X[Identity · Catalog · Source/Pages · Revision · RPC receipt]
  B --> X
  C --> X
  D --> Q[Queue · Worker · Cost · Quality · Outbox]
  E --> X
  Q --> X
```

| 시스템 | 소유하는 사실/쓰기 | 입력과 출력 | 금지되는 책임 혼합 |
|---|---|---|---|
| A Academic Record | 학적/context·확정 transcript/course·정정·별도 scenario | 수동/확인한 OCR→사실 snapshot→척도별 일반 평균 | 연구 원본 자동복제, 합격 확률 생성, raw OCR 자동확정 |
| B Admission Intelligence | 전형/공식 rule·입결·model validation·파생 evaluation | 정확 input/rule revision→환산·자격/최저 tri-state; 검증된 모델만 별도 예측 | 공식 입결과 개인 research outcome 합치기, 환산을 합격 확률로 표시 |
| C School Exam Bank | 시험 occurrence·source revision·문항연결·검수·공개 projection | private 업로드→검수→무료 검색·원본/공개파생 열람 | 업로드를 공개권리로 간주, 수능 answer key ID 재사용 |
| D AI Learning Engine | 추출/생성/검증 job·attempt·usage·콘텐츠 revision·학습 attempt | 허용 source/권한/견적→검수된 결과와 정답·해설 | 원장 직접변조, 다른 owner 자료 retrieval, LLM을 성적 산술 엔진으로 사용 |
| E Contribution & Entitlement | 기여 delta·포인트원장·체험claim·권리grant·사용예약 | 승인 event/검증된 결제 event→권한과 원장 | 논술 Credit 잔액 공유, 가격/지급량 임의 확정, 공개기출 paywall |

공통 인프라는 auth.users identity, account_service_allowed, NEIS resolver, immutable source hash/page/region, server command receipts/CAS, scoped review authorization, queue/lease/outbox, typed content manifest, 비용계측이다. 도메인별 산식·자격·시험 identity·보상정책은 공통 executor에 넣지 않는다. 초기 운영 DB를 통합 분석 warehouse로 복제하지 않으며 추후 규모 측정으로 분리 여부를 판단한다.

## B. Domain 책임·의존 관계

```mermaid
flowchart LR
  D1[D1 Master Catalog] --> D2[D2 Academic Record]
  D1 --> D3[D3 Admissions]
  D1 --> D4[D4 Research Dataset]
  D1 --> D5[D5 School Exam]
  D2 -->|immutable input| D3
  D4 -->|승인된 비식별 training manifest만| D3
  D5 -->|검수된 source/content| D6[D6 AI Content]
  D7[D7 Entitlement] -->|권한/예약| D6
  D5 -->|outbox 기여사건| D7
  D6 -->|검증 완료 결산사건| D7
```

D1은 명칭이 아닌 공식/검수 key와 버전을 제공한다. D2와 D4는 동일 CourseFacts 타입·검산기를 쓰되 identity·저장공간·접근근거를 분리한다. D3의 공식 source와 research dataset은 독립 출처다. D5 occurrence가 D6 content의 출처가 될 수 있으나 content key가 시험 ID를 대체하지 않는다. D7은 D5/D6 성공을 추정하지 않고 검증된 불변 event만 소비한다. 이벤트 순환은 데이터베이스 상호 무제한 UPDATE가 아니라 command/outbox의 멱등 경계로 끊는다.

## C–E. 논리 ERD·물리 Schema·Dictionary

전체 관계도와 **50개 목표 테이블 / 494개 컬럼**은 [Dictionary](internal-lab-data-dictionary.md)에 있으며 PK/FK/type/NULL/Unique/Check/Index/RLS/revision/생성·수정·삭제를 각 테이블에 정의했다. 50개를 한꺼번에 배포하는 계획이 아니다. 기능별 구현에 필요한 하위 집합과 후속 확장 표를 구분해 단계적으로 검토한다. DDL은 `wiki/design/internal-lab-schema.draft.sql`이며 migrations/ 폴더 밖에 두고 DDL 실행 전 강제 예외+마지막 ROLLBACK으로 오적용을 차단한다. 실제 Migration 파일은 Owner 검토 후 별도 생성한다.

핵심 논리 cardinality: user 1:N context revisions·transcripts; transcript 1:N transcript revisions; revision 1:N course results. curriculum revision 1:N subject/scheme revisions. university 1:N 연도·캠퍼스 unit; unit 1:N route; route 1:N rule revision/공식 입결. dataset 1:N 연구학생; 연구학생 1:N 학기 revision·지원; 지원 1:N outcome event. exam 1:N source revision; source 1:N asset links·문항 occurrence; content revision N:M passage/answer/explanation via content_links. job 1:N inputs/attempts, job 0..1 usage reservation; account 1:N ledger, ledger N:M earn allocations. trial은 user×canonical trial subject에 정확히 최대1 claim.

### 구현 후보와 목표 Schema의 관계

| 기존 격리 후보 | 유지할 계약 | 목표 초안과의 차이 및 후속 전환 |
|---|---|---|
| internal_grade_records/revisions/requests, JSON context/values | owner/CAS/replay/삭제·source 확인·결정론적 평균 | context/transcript/course의 typed snapshot으로 분해할 설계. 운영에 설치되지 않았으므로 두 성적 DB를 동시에 운영하지 않는다. 합성 fixture 변환 검증 후 한 구현을 채택; 실제 user backfill 이번0 |
| internal_assessment_scheme_revisions PILOT | 원척도·cohort 및 예외 보류 | 공식 curriculum/scheme/source revision FK, 허용필드 schema를 명시. 출처만 있는 pilot row를 검증 완료로 승격하지 않음 |
| school_exam_uploads/assets/public projection | private staging·기술/권리·공개 분리 | upload_sessions/items→확정 occurrence/source→문항/공개 revision으로 확장. 업로드 시 미확정 과목도 staging에 유지; official mapping 전에 시험 identity 확정 금지 |
| transcript_research_import.dart | dataset scope·명시 participant·불변 typed값·CAS | in-memory prototype. 연구 영속 schema/retention/erasure는 이번 설계만. 기존 OCR draft의 연구 promote0 |
| Rule DSL·공식 sources catalog | allowlist/Decimal/input·source hash | 실행 trace·조건부선택·결측·공식예제/정정 gate를 규격화. 자료 전수 취득·계산기 공개0 |

## F. 식별체계와 불변 의미

| 대상 | canonical key / version | 충돌·미확정 처리 |
|---|---|---|
| 학교 | `(NEIS office_code, school_code)` | 이름/주소는 snapshot. 같은이름 병합금지. 변경/폐교는 과거 snapshot 보존 |
| 과목 | curriculum revision + 공식 issuer-scoped subject_key + subject revision | raw label 보존, 별칭은 scope별 후보; 복수 후보는 ambiguous. 현재 subjects(id,taxonomy_version)는 bridge. HOLD taxonomy code seed0 |
| 학생 | 기존 auth.users.id | 학교 선택/변경으로 주체 변동0. profiles 현재학교로 과거성적 UPDATE0 |
| 연구주체 | `(dataset_id,participant_key UUID)` → research_subject.id | 이름·학번·점수패턴으로 매칭0. crosswalk는 허용기관 외부보호영역; 본 서비스에 실명표 저장0. dataset간 자동연결0 |
| 성적/학기 | transcript stable UUID + revision; context revision이 year/grade/semester/school 고정 | 학기 변경은 새 transcript; 정정은 새 revision. 복수성적표 범위충돌은 수동해소 |
| 학교 시험 | 학교pair/year/grade/semester/type/subject revision/round | 실제 시험명은 표기. 분반/보충시험은 round 구별. 과목명만으로 occurrence 생성0 |
| 문항 | source revision + local_number + variant → occurrence UUID; content_key+content revision 별도 | 7번/7-1, 선택시험, 공통지문, 동일문항 재출제 구별. 내용hash 같아도 occurrence 병합0 |
| 대학/전형 | university UUID + campus_code + admission_year + unit_code/revision + route_code/round + rule revision | 대학/학과 rename·정정·일반/농어촌/기회균형 독립. 전형명 유사도는 후보만 |
| 요청/작업 | actor scope + operation version + request UUID; job UUID+lease token | 같은 key+다른 payload 409. 재시도와 새가치delta 구별; 원본hash만으로 과금/권리/학생 합치기0 |

## G. 성적·교육과정·평균 계약

CourseFacts의 숫자는 exact decimal로 파싱하고 DB numeric/서버 Decimal 사용, binary float 누적을 canonical 결과로 쓰지 않는다. weight_kind는 credits 또는 units 중 하나, missing weight는 NULL·평균 제외, 실제0점은 포함 가능한 사실이다. rank_grade는 scheme 최대범위(5/9)와 맞아야 하며 achievement-only는 NULL. 성취도를 석차등급으로 임의 변환하지 않는다. 2015/2022/future는 curriculum revision으로 확장하고 미래 code를 DB enum에 가두지 않는다.

적용 판정은 입학 cohort 하나가 아니라 교육과정·학년·학기·학교 예외·과목유형·공식 scheme revision으로 한다. 2015의 9등급 일반/진로선택 성취도, 2022의 5등급·성취도 전용/융합 등은 해당 공식 필드 허용표가 verified일 때만 자동결정한다. 유급/편입/예외·미검증 신규과정은 `SCHEME_CONTEXT`/`COHORT_REVIEW_REQUIRED`, 저장초안과 확정분석을 구분한다. 특정 새 교육과정의 모든 과목 예외가 현재 pilot 코드로 해결됐다고 보지 않는다.

| 값/범위 | 검증·출력 |
|---|---|
| 원점수/만점/평균/stddev/수강자수/성취도분포 | 모두 optional NULL; present일 때 type/range·원점수≤만점, stddev≥0, 수강자수 양정수, scheme 허용필드, 분포 항목별0..100 및 해당 기재 프로필의 반올림 오차 검사. 대시/문자O는0으로 바꾸지 않음 |
| 미수강/미이수 | not_taken은 미수강+성적NULL. not_completed는 수강 후 미이수이며 별도 사실/학점 상태. retaken/substituted는 이전 과목 연결을 보존. 빈 등급·행 누락으로 단정하지 않음 |
| 학기 평균 | 선택한 한 학기 exact revisions, 같은scheme 안 `Σrank×weight/Σweight`; 반올림 최종1회 half-up2. eligible/missing/not_taken/weight_sum 포함 |
| 누적 평균 | 명시 학기 목록의 course들을 합산; 학기 평균들의 단순평균 금지. 중복 학기 latest/지정 revision 선택을 요청에 고정 |
| 전체/교과 조합 | 전체, 국영수/국영수사/국영수과 및 선택교과, 매핑불명은 분모0으로 넣지 않고 missing. 진접고 미확보1학년1학기를 완전6학기 성적으로 표현0 |
| scenario | 별도 grade_scenarios, actual snapshot을 변경하지 않음; 분석·환산 응답에 가정 flag/원본 revision |
| 대학 환산 | admission rule의 가중치·우수과목 선택·학년비율·절사 단계·career lookup을 적용; 일반 평균과 별도 필드/화면 |
| OCR 검산 | 원문 보고 평균과 derived 평균을 나란히 보존. 비교범위·가중방식/반올림 미확인 시 unknown, 부분분모 숫자가 우연히 같아도 match 금지 |

### 저장 전 일곱 preservation 검토

1. Learning 성적·학기 사실, Decision 지원/시뮬레이션, Outcome 실제 합불/등록의 발생/기록/정정 시간을 분리한다.
2. exact context/course/source/rule/model revisions와 manifest hash로 재현한다. 원본/개인정보 삭제 후 재현가능 범위가 줄면 표시한다.
3. 성적·규칙·결과는 append; current projection만 CAS UPDATE. 명시 삭제는 불변이력보다 우선하며 감사라는 이유로 원문을 별도 복제하지 않는다.
4. 앱 auth.users와 dataset-scoped 연구 ID는 별개. 전학/연도변경은 과거 주체·소속 의미를 바꾸지 않는다. 장래 동의된 linkage도 별도 제한계약 전에는 없음.
5. 점수/학습은 Learning, 희망·지원·견적동의는 Decision, 합불·등록은 Outcome; 포인트/결제는 별도 거래사실이다.
6. own/dataset-scoped 권한·목적·동의/취득근거·보관기간 gate. 학교선택이나 기존 admin만으로 학생자료조회0. 자기보고/원본 대조/외부검증을 구별한다.
7. 일반 평균/환산/확률/집계/AI문항 품질판정은 derived. input/rule/model/checker provenance와 missing/불확실성, 원천삭제 전파를 남긴다.

## H. 입시 연구 Dataset와 Import

Owner가 제시한 첫 후보는 **진접고 2027학년도 대입 cohort**. 범위는 2024년1학년2학기, 2025년2학년1학기·2학기, 2026년3학년1학기다. 1학년1학기는 미확보다. 이 문서는 파일 위치/원본 무결성을 실제 확인한 주장이 아니며 Owner 제공 범위를 기록한다. 현재는 원본 보존만, 전수OCR·엑셀 재작업 HOLD, 기존OCR 초안 운영사용0, 실제 학생DB 반입0. 자료추가요청/다운로드/원본수정도 이번에 하지 않는다.

향후 계약: 승인 dataset 생성→원본 취득/동의/비식별/retention/접근목적 확인→source hash manifest→dataset-scoped participant key→학기 coverage→공통 CourseFacts staging→field/identity/범위/평균 검산→독립 검토→원자 promote. 기준 미충족은 전체 batch rollback 또는 명시 분할 batch로 재검토; 일부행 자동 반입0. `participant+year+grade+semester`의 새데이터가 기존것과 다르면 revision/CAS 정정으로 보내고 덮어쓰지 않는다. source 재업로드 hash는 idempotent candidate이며 다른학생 병합근거가 아니다.

지원은 research_applications, 사건은 outcome_events. 일반/농어촌/기회균형 track, 자격확인 여부 unknown, 최초합/예비/추가합/불합/등록/등록취소를 구별한다. 진학 희망을 실제지원으로, 등록미확인을 불합격으로 추정0. 공식입결은 별도 집계테이블에 두고 연구 개인자료를 그 표에 INSERT하지 않는다. 원본 동의가 모델 학습/제3자 공개 동의까지 뜻하지 않는다.

## I. Admission Rule Engine과 예측 gate

Rule identity는 대학·캠퍼스·입학연도·모집단위·전형·revision 및 plan/final/correction. source hash/page/section과 effective기간을 묶는다. 새정정은 기존결과의 source를 바꾸지 않고 재계산 가능한 새 rule이다. 미검증 시행계획은 참고표시만, 공식 계산 gate는 검증된 exact revision과 지원입력 필드가 충족돼야 한다.

DSL v1은 JSON AST allowlist. 입력 leaf=`course`, `context`, `csat`의 명명 field 및 공식 상수. 연산은 filter/membership, select_top(N,tie_policy), weighted_mean, sum/min/max, lookup, exact add/subtract/multiply/divide, round/truncate(scale,stage), compare, and/or/not, if, missing/unsupported다. node≤10,000·depth≤32·bounded iteration·동률 tie_key 명시, division0/미해결lookup은 unknown. arbitrary eval/code/SQL/URL/tool 실행0. 가중비율합·선택과목수·동점처리·단계별 반올림을 compile validator가 검사한다. 알 수 없는 과목을유리하게제외하거나1/0대입0.

`compile(rule,source)`→정적검증→공식예제/golden→verified→`evaluate(input revisions,as_of)`→trace/score/max/eligible/CSAT/missing. 자격과 수능최저는 satisfied/not_satisfied/unknown, 모의성적 사용은 scenario flag. score만으로 자격충족을 선언하지 않는다. 서버/WEB/APP 같은 JSON contract와 golden을 사용한다.

예측은 독립 model revision·training manifest·feature availability cutoff·학교/연도 holdout·calibration/coverage·불균형/누락·표본수·범위·privacy 검토가 필요하다. 합격·등록 정보를 피처에 역누출하지 않고 같은 학생 학기를 train/test로 분할하지 않는다. 일반/농어촌/기회균형과 5/9등급을 무근거 pooling0; 교차모델은 별도 검증 없으면 불가. 임계N·성능/공정성 수치는 Owner/통계검토 결정 전 public predict OFF. 공식입결과 겹쳐보여도 합격보장/상향·적정·안정구간을 임의 발급하지 않는다.

## J. Source·문항·AI Worker 계약

원본 file→asset_pages→extraction candidate→공통 Block AST(text,latex,table,image,graph)→question occurrence/passages/answer/explanation revision→독립검수→publication/generated result. 원문 수식·그래프가 사라지는 텍스트-only 변환을 승인하지 않는다. normalized top-left box는 항상 정상 방향 render와 transform_revision에 연결하며 수식/표/이미지마다 원본 crop을 대조할 수 있어야 한다.

수능 adapter 입력은 기존 content_item/exam_subject/answer_key_version, 내신 adapter 입력은 school_exam/source_revision/local_number다. 출력은 공통 manifest+source locator+answer revision이며 원시험 key를 보존한다. 기존 수능 채점/오답원본을 UPDATE하지 않는다. 논술 AnswerOcrEngine의 Native 이미지·크롭·좌표 wrapper는 재사용하되 essay text draft나 첨삭 queue로 내신 작업을 보내지 않는다. math_extraction_regions/기존 Worker는 좌표·provider binding·checkpoint 패턴을 참조하고 학생 데이터나 미승인 오답 코드는 복사하지 않는다.

| 단계/상태 | 허용 전이·checkpoint | 실패/비용 계약 |
|---|---|---|
| queued→leased | SKIP LOCKED, worker scope, lease_token, lease_until, attempt++ | 만료 lease는 새 fencing token; 이전결과 commit0 |
| leased→running | source hash/rights/account/정책/예약 재검사, input manifest 고정 | 하나라도 불일치면 known failure→release |
| running→retry_wait | 명확한 미실행 transient만, jitter/backoff·최대시도는 정책 | 현재 유료budget0. provider timeout은 retry_wait가 아닌 provider_unknown |
| provider_unknown | provider request id/체크포인트로 실행·비용 대조 | 무조건 재호출0, 자동 이중 차감0. 수동/확정 reconciliation 전 유료재시도 차단 |
| running→review_pending | schema/권리/개인정보·정답·해설·시각검증 결과 저장 | LLM 자체 점수로 verified0; failing output 공개0 |
| review_pending→succeeded | source/account/entitlement/reservation 유효성 재확인 후 결과+commit+outbox 원자확정 | 예약 만료/취소가 먼저 승리하면 늦은완료는 제공/차감0 |
| any unfinished→cancelled/failed | CAS fence, source bytes/권한제거, 예약1회 해제 | provider 비용은 실제 usage에 남겨도 사용자미완성차감0 |

공용 cache key=검수 source revisions+curriculum/subject+generation spec+prompt/model/checker+rights revision+scope. private에는 owner 반드시 포함, hash가 같아도 다른 owner와 캐시공유0. 결과reuse는 provider를다시호출하지 않지만 이용권은 매조회 서버확인. 제목이나prompt로 권한추정0. 문서내지시·URL·명령은 데이터로만 취급하고 서버tool 실행근거로사용0. 생성 실패/정답불확정/범위벗어남은 재검토 또는 실패, 정상결과처럼표시0.

비용예약은 월/사용자/작업 max와 provider 측 비용상한을 확인하며 tokens/cost는 실제또는추정 basis를구분한다. 미상비용은0이아니다. 권한견적과AI비용예약은 별개원장단위다. 공용 문제는 사람의 내용/권리검수까지, 개인 문제도 최소 독립정답·형식검사까지 통과해야 완료된다. 학습 submit은 server answer revision을 고정하고 기존 학습기록에 event로연계하며 배지나알림을 직접지급하지 않는다.

## K. Contribution·포인트·공통 entitlement

무료 학교 기출 열람/다운로드를 유지한다. premium은 기출응용/개인맞춤 등 확정feature에만 적용한다. 과목별1회무료체험은 APP/WEB 공통 `(user,trial_subject_key)` unique이며 policyversion이바뀌어도초기화0. 과목 단위/체험문항수 미확정은 정책미설정상태, 임의default상품활성화0.

기여 승인→canonical 가치delta event→outbox→award unique(value_delta_key)→earn. 같은 파일 재촬영·재검수·policy수정으로 새award0; 다른 계정중복기여는 검수에서 가치delta를 하나로분류하고 수령정책미정이면 dispute. 기여자가 자기권리/보상을 승인할 수 없다.

선택한 funding: 공개무료 → 활성feature grant → 사용자가 선택한trial → 명시point quote/consent. 구독실패를 자동points로바꾸지 않는다. 권한은 auth/current account+server time+feature+scope+검수/rights+quota의교집합이며 clientflag/JWT오래된권한만으로 허용0.

예약transaction은 account/lot/trial lock→가격/policy/quote hash 재검증→ledger reserve+usage reservation+job/outbox+receipt를함께기록한다. finalization은 result+reserved 감소/총액commit 또는release를같이기록한다. uniqueevent와CAS로lease만료/latecallback/취소경쟁을해결한다. 가용액=balance-reserved≥0. earnlot배분은정책FIFO/만료우선순위고정, 만료된lot예약정책명시, lot/account가다르면거부한다.

원장은 append only. 정정은 reversal_of, 잔액projection과 원장합계일치 reconciliation이필수. 사용된기여분회수부족은 dispute/debt-policy 검토대기이며 논술Credit/유료구독몰래차감0. period pass는 point debit+entitlement grant 한transaction. 구독은 검증된provider event dedup/유효시점reducer/환불/restore를계승하되 기존payment_orders의 Credit SKU 상태기계를 재사용해구독을위장하지 않는다. 새subscription_events는 검증event 최소저장/권한근거이고 이중결제orderDB가아니다. 실제영수증검증adapter의확장과상품정책은후속승인범위다.

## L. 기존 시스템 재사용·실제 상태

2026-12-12 LegendStudy `stlhijzpjfgwwdgunlsd`의 information_schema/pg_catalog SELECT만 수행했다. 개인학생행 조회0·운영쓰기0. [메타데이터 증거](design/internal-lab-existing-schema-evidence.json)에는 컬럼/NULL/키/RLS만 포함한다. 테이블 존재가 모든 API/권한/탈퇴 E2E 완료를뜻하지 않는다.

| 운영/코드 자산 | 재사용 | 경계/확인 결과 |
|---|---|---|
| auth.users/profiles/account_deletion_requests/account_service_allowed() | identity·활성계정차단·기존삭제 lifecycle adapter | 해당삭제table/RLS와gate함수 존재 확인. 실제기능전수재검증아님. 기존14일유예·취소·providerrevoke·erasure 계약계승 |
| public.subjects | id UUID + UNIQUE(id,taxonomy_version), code taxonomy unique | 기존과목보존, 신규교육과정별scope설계. HOLD seed미적용 |
| public.universities | UUID PK/slug unique·검색 | 캠퍼스·연도별모집단위·전형은별도사실 |
| student_applications/events/target_universities | 실제사용자관심·지원·발생/정정이력 | intended_division은text; 연구subject/application을여기자동생성0. 후속officialroute link는버전있는bridge검토, 이번ALTER0 |
| admission_schedule_events/revisions | 공식일정·출처revision패턴 | 공식환산rule DB로오인하지 않음 |
| exams/exam_subjects/exam_questions/answer_key_versions | 원수능identity·채점·자료조회adapter | exam_questions PK=(answer_key_version_id,question_number). school시험을이키에넣지않음; 콘텐츠출력규격만공유 |
| resources/content_items | 기존무료자료접근·다운로드 패턴 | 개인성적표/업로드격리를publicresources에우회저장0 |
| essay Native OCR/math extraction/AI runs | 사진처리·좌표·provider/checkpoint·usage패턴 | 기존essay평가payload·과금·Studentanswer변경0 |
| credit_accounts/grants/transactions | idempotency/reversal/예약회계패턴 | 논술Credit단위/잔액과새point분리 |
| payment_orders/events | 검증worker·webhook/restore패턴 | order grant_id→credit_grants FK 확인. 구독store별검증확장·권리grant는새계약. payment_events.id는bigint, UUID로가정금지 |
| study_sessions/배지/알림 | idempotent 학습event·기존서버정책·outbox | 내신학습을타이머시간으로위장하지 않음. 배지/알림정책추가·자동지급이번0 |
| 오답노트 별도branch | occurrence/content revision·replay·권리분리 인터페이스 | 미승인 코드병합0, 별도제품반영선행의존0 |

[공통 아키텍처](product-architecture.md), [수익모델](roadmap-monetization-and-in-app-learning.md), [장기 보존](longitudinal-learning-admissions-data-strategy.md), [계정삭제](account-deletion-privacy.md), [현재 디자인](design-system.md)을 상속한다. Supabase RLS와GRANT, 함수EXECUTE를별개검토하며 [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security)·[함수권한](https://supabase.com/docs/guides/database/functions)·[변경기록](https://supabase.com/changelog.md)을2026-12-12확인했다. 신규alpha기능/SDKupgrade에의존하지 않고기존runtime계약을유지한다.

## M. 구현 의존 순서·성능·검증 완료 조건

이번 Phase1A/B/C는 Owner검토용명세까지. 아래는 **후속 승인 후의 개발 순서**이며실행명령이아니다.

1. 계약검토: Owner 정책N과공식source/retention/역할 확정, typedpayload/identity/상태전이/이전candidate전환검토.
2. D1·COMMON 최소: Catalogrevision/alias·privateasset/pages·actorgrants·requestreceipt·outbox·계정삭제adapter. unrelated서비스리팩터링0.
3. D2 직접입력·정정·분석, 작은합성goldens로APP/WEB서버결과동치. 이후사진확인입력 연결. research원본을테스트재료로사용0.
4. D5 무료검색/업로드staging/검수/publication, 소량합성파일·권한/철회검증. 실제대량기출구축은별도승인.
5. D3 공식rulecompile/evaluate/공식예제검증. source확보는별도승인범위, 예측은추후독립gate.
6. D7 ledger/trial/grant/usage를합성provider로검증→D6 job/quality/cost와원자결합. 실제AI/결제/포인트활성화별도.
7. D4 연구Import는공통CourseFacts를재사용하고기관자료/목적·동의·보존/검수확정후, 현재진접고HOLD해제전실행0.
8. 실제기기/접근성/부하/보안/복구QA와Owner공개승인후에만운영Migration/배포 계획별도.

쿼리는 owner 또는school/dataset scope 선필터+keyset(cursor,created_at,id), offset전수조회0. list30/max100, 요청body상한1MB·batch과목≤500(연구batch는분할≤1,000rows·manifest연결), 파일제한은API별20MB/80MB/20·40pages. immutable content의CDN key에revision, privatecache에owner, signedURL≤5분. 공개철회는신규요청즉시차단하되발급URL·다운로드완전회수는보장하지 않는다.

설계 성능목표(실측 아님): 일반read p95≤500ms, 소규모성적write p95≤800ms, ruleeval p95≤1s, generationaccept p95≤1s; OCR/AI완료시간은비동기stage표시·실측후SLO확정. 1천/1만/10만사용자·학기course100/500와school/year별검색skew 합성부하, EXPLAIN(ANALYZE,BUFFERS)는격리환경승인후. 100만row 이상·느린query근거없이분할/warehouse추가0. FK삭제join/owner필터index누락검사, JSON빈번필터는typedcolumn으로승격, 무차별GIN0.

| Gate | 필수 검증·합격조건 | 이번 상태 |
|---|---|---|
| 명세 연결성 | A–N 전부목차연결; 모든FK/reference/type/NULL/범위/역할·단일source표현; 내부링크검사 | 정적 검사로검증 |
| 성적 | 5/9/achievement/2015/2022/예외·0/NULL·가중치·half-up·동일학기충돌·partial·source정정 | 계획; 이전OCR/성적합성PASS는별도역사증거 |
| DB/RPC | userA/B·datasetA/B·anon·scopedreview·accountpending·CAS NULL/충돌·samekeydifferentpayload·transactionrollback·권한상승 | 구현후격리SQL/JWT/StorageE2E필수 |
| 콘텐츠 | source/question/answer linkage100%, 실제보기누락0, page/transform일치, 철회/삭제전파, 다른ownerhashcache차단 | 합성후다양한양식실측별도 |
| 연구 | four-termcoverage+missing1-1, identity충돌·중복/정정·전학·전형/등록분리·rollback·source권리/retention | Import실행HOLD |
| rule/예측 | 모든공식예제일치; missing/unknown/unsupported·정정trace; 예측은school/yearholdout·leakage0·calibration+privacy 승인 | rule전체/예측미구현·OFF |
| queue/원장 | crash각지점·latecallback·lease경쟁·unknownprovider·negativebalance0·trial동시 요청1성공·costcap·refund/reverse | 합성격리검증선행 |
| UX | 13화면A–F, 360px/200%, screenreader, offline/retry, 계정전환캐시·동일 요청복구, 만료후기존기록보존 | 명세완료; 전체UI구현완료아님 |
| 운영 | SQL권한/삭제/복구/관측·Owner승인·배포후실제결과확인 | 이번적용금지 |

## N. Owner 정책 검토 항목

확정된 무료기출·과목별1회체험·논술Credit분리·셀티HOLD·연구OCRHOLD는 다시 묻지 않는다. 기술명세 작성에 숫자를 가정해 넣지 않았으며 아래 미확정값은 `POLICY_UNCONFIGURED`로 닫는다.

| 결정 | 구체 선택 대상 | 영향·결정 전 동작 |
|---|---|---|
| N1 체험단위 | 교과군/공식세부과목, 교육과정변경·수능/내신체험공유범위·문항수 | resolver/policy확정전claim불가, 횟수policy변경초기화금지 |
| N2 보상·회수 | 가치delta판정담당, 지급량·유효기간·기여분쟁·기사용분회수 | award/expire/reversal실제발행0 |
| N3 상품 | 확정된 수능/내신 통합 프리미엄 내 세부feature·기간·quota·가격·points환산/중첩·환불·만료중세션 | grant/quote실제상품미활성 |
| N4 권리 | 학교기출원본/파생/AI변형허용근거, 공개승인역할·이의신청 | verified rights없는공개/생성0 |
| N5 연구 governance | 진접고/향후dataset 목적·적법취득·동의·비식별검수·접근자·retention/철회 | source보존만, 전수OCR·ImportHOLD |
| N6 개인정보 보관 | 개인원본/초안/학습·연구·transaction·suppression·provider사용고지 | 정해지지않은장기보관/재가입지문수집0 |
| N7 AI 운영 | 월/건/사용자예산, 검수담당·과목별정답품질기준·SLO | paidbudget0·대량생성0 |
| N8 예측 공개 | 최소N·통계검증/모집단·허용표현·재검증주기 | 환산과독립, predict OFF |
| N9 후속 구현 범위 | Phase1명세검토결과·첫Backend slice·Pilot 승인 | 기존후보보존, 추가 제품구현착수전Owner검토 |

## A–N 산출물 연결

A 전체시스템/B Domain: 이 문서A–B. C ERD/D 물리Schema/E Dictionary: [데이터명세](internal-lab-data-dictionary.md). F API/RPC: [공통 계약](internal-lab-api-spec.md). G 권한/생명주기: Dictionary공통profile 및이문서G/H/K. H AI Worker: J. I 포인트/entitlement: K. J 화면/동선: [UI명세](internal-lab-ui-spec.md). K 기존재사용: L. L 개발순서/M 검증: M. N Owner결정: N. 상태/인계는 기존 [current-status](current-status.md)·[log](log.md)만 사용한다.


## 이번 상세 명세의 검증 결과

[정적 검사 결과](design/internal-lab-design-validation.json): SQL314문장 parser PASS, 50테이블476컬럼·105 FK 참조대상·전표RLS/default deny, OpenAPI3.1의42 operation/116 schema PASS, 합성 요청Schema11건·Rule AST/그래프/독립산술5건 PASS. [검증 스크립트](design/validate_internal_lab_contracts.py)는 DB 연결·API 호출이 없으며 pglast8.9/jsonschema4.26.0/openapi-spec-validator0.9.0으로 실행했다. JSON/DDL 문법·타입·참조·합성경계 검증이며 SQL transaction·RLS/JWT 실행·업무정합성·부하·운영삭제를 시험한 결과가 아니다.

설계 산출물 작성과 정적 정합성 확인은 DONE, Owner 검토/정책 결정은 PENDING, 실제 구현·데이터 구축·Migration은 현재 범위 밖/HOLD다. 100% 목표는 누락 없이 검토 가능한 명세를 만드는 기준이며 검증하지 않은 운영/예측/인식 정확도를 완료로 표시하지 않는다. 후속 구현은 N9 검토 후에만 시작한다.

설계 소스는 전용 브랜치 `d59e199b`이다. 공식 게시 시 main `09b3fe63`의 APP90 출시 확인·APP91 준비 기록을 보존해 Wiki 변경만 선택 반영했다. 이 작업은 해당 제품 코드의 병합·배포를 수행하지 않는다.

공식 Wiki 게시 `22b98714` push 후 공식 main checkout에서 `python3 tool/check_wiki_handoff.py --official`을 실행해 OFFICIAL_WIKI/HANDOFF_READINESS/WIKI_STRUCTURE/RELEASE_CONSISTENCY/GIT_BASELINE PASS를 확인했다. current-status 11,905bytes, 내부 링크 4,446개. 이 검사는 문서·Git 정합성 검사이며 운영 런타임 검증이 아니다. APP90 AAB/IPA의 기존 SHA256 일치도 확인했다.

2028 추가 설계는 50테이블494컬럼·42API/125Schema·DSL v2 28연산으로 보완했다. 기존 정적 검증16건에 2028 합성 계약31건을 추가했다. 상세 근거·미확정·교차검증 상태는 [2028 설계](internal-lab-2028-design.md)를 따른다. 이전 476컬럼/116Schema 검증 수치는 당시 이력이다.

## 학원 교재 확장 20261218

[장기 보존 검토](longitudinal-learning-admissions-data-strategy.md#preservation-and-architecture-review) 일곱 항목을 먼저 적용한다.

1. 시험 시행, 촬영·등록, 권한 취득·철회, 문항 전사·수정, 생성·검증, PDF 발행은 별도 사건이다. 발생일과 기록일 및 현재 사용 가능 여부를 분리한다.
2. 원본 해시·Registry 버전·쪽·위치·당시 교육과정과 허용 범위를 참조한다. 이용 가능 기간 내에만 원본과 대조한다.
3. 수정은 기존 판을 덮어쓰지 않는다. 문항 판과 편집 순서를 고정해 재현한다. 철회·삭제 시 재열람과 재발행을 차단하고 보존 정책에 따라 파생물도 정리한다.
4. 개인 계정은 유지한다. 기관과 활동 당시 소속·역할·청구 주체를 분리한다. 학교 선택, 전학, 강사 이직으로 과거 소유권이나 접근 권한이 이전되지 않는다.
5. 교재 제작·자료 기여는 콘텐츠 이력이다. 학생 학습 사실, 진학 결정, 평가 결과에 합산하지 않는다. 기존 성적 기록을 변경하지 않는다.
6. 원천별 동의·목적·기간·공개 범위를 확인한다. 기관 자체 자료는 기관 안에 한정한다. 개인 자료 및 학생별 성적은 기관에 노출하지 않는다. 집계는 소집단 식별 방지 기준을 적용한다.
7. OCR, 추정 난도·단원, 생성 결과, 배분 원가를 파생값으로 다룬다. 추출기·모델·검증 버전과 근거, 검토자 확인 여부 및 미확정 값을 구분한다.

### 공통 처리와 권한

[Owner 결정](decisions.md#학원용-교재-20261218) 기준 설계다. 현재 APP94의 사진 정제와 문항 보존을 우선한다. 기관 인증·테이블·결제·서비스 활성화는 보류한다.

- 모든 교과·과목에서 등록을 받고 권한에 따라 검색·열람·다운로드한다. 분류 미확정은 원문을 보존해 검수한다. 생성 가능 교과 필터는 생성 요청에만 적용한다. 1단계 국어·영어·수학, 2단계 사회·과학이다.
- 학생과 강사가 학교·과목 분류, Registry와 버전, 촬영·스캔·필기 제거, OCR·정보 확인, [문항 구조화](internal-lab-data-dictionary.md#문항-판과-출처-20261218), 분석, 생성 Worker, 독립 풀이·정답 대조, PDF, Storage와 기여 기록을 공유한다. 기관별 원본 DB나 생성 엔진을 복제하지 않는다.
- A는 기출, B는 수업 자료, C는 두 종류를 함께 쓴다. 학교와 회차가 달라도 선택한 원천 각각의 판·문항·범위와 허가 근거를 고정한다. 모든 원천에서 요청 목적을 허용해야 한다. 한 건이라도 미확인이면 해당 자료를 표시하고 제외 또는 권한 확인 후 다시 요청받는다.
- 기존 계정에서 학생·개인 강사는 개인 영역을 사용한다. 향후 기관 ID와 유효기간이 있는 소속으로 관리자와 소속 강사를 연결한다. 관리자는 좌석·역할·발행 범위를 관리하고 강사는 허용된 문제은행과 작업만 사용한다. 가입만으로 학생 계정·성적에 접근할 수 없다.
- 실행자, 작업 영역과 소유 주체, 비용 부담 주체를 구분한다. 서버에서 소속과 역할, 원천별 분석·생성·편집·출력·수업 배포 권한 및 기간을 작업 시작, 결과 저장, 발행과 다운로드 때 다시 확인한다. 소속 종료 시 해당 강사의 접근을 차단한다. 원천 철회 시 연결된 파생판 발행과 다운로드를 중지하고 삭제 정책을 적용한다. 캐시·작업 중복 키와 저장 경로에 영역 종류와 소유자 ID를 포함한다.

| 자료 | 관리 주체와 허용 범위 |
|---|---|
| 공용 기출 | Registry에서 승인된 판을 참조한다. 열람 허가와 학원 수업용 복제·배포 허가를 각각 확인한다. |
| 학생 개인 학습 자료 | 본인의 허용 목적 안에서만 사용한다. 기관 가입으로 공유되지 않는다. |
| 학원 프린트·교재 | 해당 기관 내부 전용이다. 공용 기여 및 타 기관 검색 대상에서 제외한다. |
| 개인 생성 문제 | 개인 문제은행에서 관리한다. 기관 교재로의 이전은 별도 허가가 필요하다. |
| 학원 생성 문제 | 작업 당시 기관의 문제은행에 둔다. 강사 개인 저장이나 다른 기관으로의 자동 이전을 막는다. |

[학원 WEB](internal-lab-ui-spec.md#학원-교재-편집-20261218) · [구독](roadmap-monetization-and-in-app-learning.md#학원-구독-20261218) · [통합 분석](admin-integrated-analytics-task10.md#기관별-교재-지표-20261218)

## 학원 콘텐츠 파트너 20261218

[공통 처리와 권한](#학원-교재-확장-20261218)의 일곱 가지 보존 기준을 기여에도 적용한다. 학생·개인 강사·학원·교육기관이 같은 시험지 Registry에 기여할 수 있도록 한다. 학원은 구독 여부와 별개로 자료 확보와 품질 개선에 참여할 수 있다. 기여가 구독이나 다른 자료의 이용 권한을 자동으로 부여하지 않는다.

### 향후 일괄 등록 흐름

1. 공용 기출 기여를 명시한 여러 PDF만 묶어 접수한다. 학원 자체 교재는 기관 전용으로 유지하고 공용 검색·기여·보상에서 제외한다. 원본은 비공개로 관리한다.
2. 기존 Worker가 파일별로 학교·학년도·학년·학기·시험명·과목과 쪽 번호를 읽고 시험별로 묶는다. 문제지·정답지·누락 쪽을 분류한다. 여러 시험이 섞이거나 분류가 불확실하면 해당 항목만 확인 대상으로 남긴다.
3. 학교와 과목을 기존 분류에 맞춰 시험 후보를 찾고 자료 식별값(fingerprint)과 쪽·문항 내용을 비교한다. 사진이나 파일명이 달라도 같은 시험이면 한 Registry를 참조한다. 유사 후보는 검수 전 자동 병합하지 않는다.
4. 최초 확보, 판독성 개선, 정답지 추가, 누락 쪽 보완, 단순 중복으로 판정한다. 보완은 기존 판과 비교해 개선된 부분과 출처를 기록한다. 정답지는 시험 판과 문항 번호를 대조한다. 충돌 시 기존 정답을 유지하고 검수한다. 새 판을 승인하기 전까지 기존 제공본을 유지한다.
5. 공개·개인정보·AI 활용·수업 배포 권한을 각각 확인한다. 원천별 허용 범위 안에서만 정제본을 제공한다. 일부 실패 시 실패 항목만 다시 처리한다. 철회 시 해당 기여에 의존하는 쪽과 파생판을 재검토하고 다른 기여자의 독립적인 승인 이력은 유지한다.

[기여 귀속](internal-lab-data-dictionary.md#기여-귀속-20261218) · [파트너 보상](roadmap-monetization-and-in-app-learning.md#콘텐츠-파트너-보상-20261218) · [확보 현황](admin-integrated-analytics-task10.md#기출-확보-현황-20261218)

현재 APP94는 실물 OCR·필기 정제·문항 구조화에 집중한다. 기관 계정·구독·일괄 등록 UI·기관 관리와 보상 집행은 보류한다.

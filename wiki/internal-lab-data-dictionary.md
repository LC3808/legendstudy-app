# 내신 LAB 데이터 Dictionary와 물리 Schema 초안

**현재 실행 범위:** [통합 M1–2](internal-lab-phase0-20261212.md#integrated-milestone-12--2026-12-12)는 기존 course revision/학교 시험 후보를 재사용한다. 이번 추가는 owner draft current projection과 command receipt 2개 표 및8RPC이며 학습/관심대학 DB를 복제하지 않는다. 아래50테이블은 목표 초안, 운영 적용/전체 구현 기록이 아니다.
상태: **DESIGNED / OWNER_REVIEW_REQUIRED / NOT_APPLIED**. [상세 아키텍처](internal-lab-system-spec.md) · [API](internal-lab-api-spec.md) · [DDL 초안](design/internal-lab-schema.draft.sql) · [기계 판독 Dictionary](design/internal-lab-schema.json).
전체50테이블/494컬럼은 최종 목표 시스템의 물리 초안이며 일괄 신규 Migration 제안이 아니다. Domain별 구현 순서에 따라 분리하고, 기존 격리 후보와 대체 관계를 확인한 후 승인된 범위만 후속 구현한다. 운영 기존 테이블을 ALTER/복제하지 않는다. SQL은 DDL 실행 전에 강제 중단하고 끝에 ROLLBACK을 둔 비적용 검토본이다. 함수·trigger·GRANT 구현이 아니며 적용 가능 Migration으로 인증하지 않는다.
## 공통 타입·생성·정정·권한 규약
- PK id는 서버 UUID. `NOT NULL` 또는 PK인 컬럼만 필수이며 나머지는 SQL NULL 허용. NULL은 미상/미수집; 0과 다르다. 빈문자열을 날짜/숫자로 허용하지 않는다. UUID는 object access 권한이 아니다.
- created_at은 UTC timestamptz 서버 기록시각; academic_year/semester는 KST 학적 의미, admission_year는 대학 입학연도. occurred_at/confirmed_at/published_on을 별도 유지. valid_until/ends_at은 exclusive.
- immutable 사실/콘텐츠/규칙은 append. 같은 stable key에서 revision=이전+1, expected_revision NULL 거부, 부모/owner 불변. projection만 transaction 안에서 UPDATE. metadata의 state도 허용 전이/CAS로 갱신한다. immutable 컬럼 UPDATE 방지 trigger는 후속 Migration의 필수 수용조건이다.
- 모든 아래 테이블은 private schema+ENABLE/FORCE RLS, anon/authenticated 직접 GRANT0, 정책 없음=default deny. 다음 profile은 후속 좁은 RPC/조회 projection이 반드시 강제할 권한 명세다. 이 초안의 REVOKE만으로 작동하는 서비스가 완성됐다고 보지 않는다.
- user identity·account_service_allowed()·소유권을 RPC가 매번 검증. SECURITY DEFINER는 승인된 command만, empty search_path, qualified names, PUBLIC EXECUTE revoke, 명시 역할 grant. 조회 view는 security_invoker 또는 private+grant0. Worker claim/complete는 client가 호출할 수 없다.
- FK는 존재성만 보장한다. 동일 owner/dataset, reviewer scope, kind, source relation, scheme 필드허용, 값범위, cycle 검사는 아래 표와 API transaction invariant로 추가 강제한다. 미구현 invariant가 있으면 migration gate FAIL.
- 모든 FK의 참조대상은 PK/UNIQUE이며 nullable FK는 0..1, NOT NULL FK는 정확1 부모. 반대는 기본0..N; UNIQUE FK는0..1. 복합FK는 같은 tenant를 보장한다. 파생 결과 JSON에 다른 사용자 ID를 넣어 권한을 우회할 수 없도록 manifest 전체를 검증한다.
| Profile | 읽기/쓰기/삭제 계약 |
|---|---|
| CAT | verified/approved 자료만 공개 projection; draft는 scoped 검수자. append/retire server only, 참조중 물리삭제 RESTRICT. 공식근거 삭제 시 공개중단·재검수. |
| OWN | active auth owner만 조회·command, parent FK를 따라 ownership 확인. 연구권한으로 앱 개인값을 읽지 못함. 명시삭제·탈퇴 erasure; projection/derived/cache 같이 삭제. |
| RES | dataset별 승인된 access_grants+목적+유효기간 필요. 일반학생/학교선택/기존admin 자동접근0. dataset 취소·기간만료 시 source/subjects/outcome/모델 의존성 삭제·재검토. |
| CONTENT | private owner 또는 dataset 범위; public은 검수+권리+publication의 정확 revision을 모두 충족한 projection만. raw source 공개0. contribution owner≠publisher. |
| JOB | owner는 sanitized 상태/결과만; worker는 lease+scope가 일치하는 job input만. provider raw·secret·타인 자료 반환0. 삭제대기·권리회수 시 finalize 차단. |
| FIN | 자기 계정의 잔액/원장/권리 projection만, 직접write0. 잠금+원장 transaction, 반대거래. 탈퇴 식별자 분리/보관은 별도 확정 policy가 없으면 활성화0. |
| OPS | server-scoped executor only; 사용자 내용/PII 로그 저장금지. TTL·retry·fencing·event dedup. 보안감사도 목적별 최소조회. |
## 전체 FK 관계와 Cardinality
아래는 물리 FK 전체다. cross-domain 순환 FK는 파일 끝의 후행 ALTER로 선언한다. 공개 REST에서 private schema를 expose하지 않는다.
```mermaid
erDiagram
  policy_revisions {
    uuid id PK
  }
  access_grants {
    uuid id PK
  }
  users ||--o{ access_grants : "user_id"
  assets {
    uuid id PK
  }
  users |o--o{ assets : "owner_id"
  assets |o--o{ assets : "parent_asset_id"
  asset_pages {
    uuid id PK
  }
  assets ||--o{ asset_pages : "asset_id"
  assets |o--o{ asset_pages : "render_asset_id"
  curriculum_revisions {
    uuid id PK
  }
  assets ||--o{ curriculum_revisions : "source_asset_id"
  subject_revisions {
    uuid id PK
  }
  curriculum_revisions ||--o{ subject_revisions : "curriculum_id"
  subjects |o--o{ subject_revisions : "legacy_subject_id"
  subject_aliases {
    uuid id PK
  }
  subject_revisions ||--o{ subject_aliases : "subject_revision_id"
  assessment_scheme_revisions {
    uuid id PK
  }
  curriculum_revisions ||--o{ assessment_scheme_revisions : "curriculum_id"
  assets ||--o{ assessment_scheme_revisions : "source_asset_id"
  academic_context_revisions {
    uuid id PK
  }
  users ||--o{ academic_context_revisions : "user_id"
  curriculum_revisions ||--o{ academic_context_revisions : "curriculum_id"
  transcripts {
    uuid id PK
  }
  users ||--o{ transcripts : "user_id"
  transcript_revisions {
    uuid id PK
  }
  users ||--o{ transcript_revisions : "user_id"
  assets |o--o{ transcript_revisions : "source_asset_id"
  transcripts ||--o{ transcript_revisions : "transcript_id,user_id"
  academic_context_revisions ||--o{ transcript_revisions : "context_id,user_id"
  course_results {
    uuid id PK
  }
  transcript_revisions ||--o{ course_results : "transcript_revision_id"
  subject_revisions |o--o{ course_results : "subject_revision_id"
  assessment_scheme_revisions ||--o{ course_results : "scheme_revision_id"
  grade_scenarios {
    uuid id PK
  }
  users ||--o{ grade_scenarios : "user_id"
  transcript_revisions ||--o{ grade_scenarios : "base_transcript_revision_id"
  admission_units {
    uuid id PK
  }
  universities ||--o{ admission_units : "university_id"
  assets ||--o{ admission_units : "source_asset_id"
  admission_routes {
    uuid id PK
  }
  admission_units ||--o{ admission_routes : "unit_id"
  admission_rule_revisions |o--o{ admission_rule_revisions : "supersedes_id"
  admission_rule_revisions {
    uuid id PK
  }
  admission_routes ||--o{ admission_rule_revisions : "route_id"
  assets ||--o{ admission_rule_revisions : "source_asset_id"
  assessment_scheme_revisions ||--o{ admission_rule_revisions : "scheme_revision_id"
  official_outcome_statistics {
    uuid id PK
  }
  admission_routes ||--o{ official_outcome_statistics : "route_id"
  admission_rule_revisions |o--o{ official_outcome_statistics : "rule_revision_id"
  assets ||--o{ official_outcome_statistics : "source_asset_id"
  assessment_scheme_revisions |o--o{ official_outcome_statistics : "scheme_revision_id"
  prediction_model_revisions {
    uuid id PK
  }
  admission_evaluations {
    uuid id PK
  }
  users ||--o{ admission_evaluations : "user_id"
  admission_rule_revisions ||--o{ admission_evaluations : "rule_revision_id"
  prediction_model_revisions |o--o{ admission_evaluations : "model_revision_id"
  research_datasets {
    uuid id PK
  }
  policy_revisions ||--o{ research_datasets : "retention_policy_id"
  research_subjects {
    uuid id PK
  }
  research_datasets ||--o{ research_subjects : "dataset_id"
  research_import_batches {
    uuid id PK
  }
  research_datasets ||--o{ research_import_batches : "dataset_id"
  assets ||--o{ research_import_batches : "source_asset_id"
  research_transcript_revisions {
    uuid id PK
  }
  research_import_batches ||--o{ research_transcript_revisions : "batch_id"
  curriculum_revisions ||--o{ research_transcript_revisions : "curriculum_id"
  research_subjects ||--o{ research_transcript_revisions : "subject_id,dataset_id"
  research_course_results {
    uuid id PK
  }
  research_transcript_revisions ||--o{ research_course_results : "transcript_revision_id"
  subject_revisions |o--o{ research_course_results : "subject_revision_id"
  assessment_scheme_revisions ||--o{ research_course_results : "scheme_revision_id"
  research_applications {
    uuid id PK
  }
  research_subjects ||--o{ research_applications : "subject_id"
  admission_routes |o--o{ research_applications : "route_id"
  research_outcome_events {
    uuid id PK
  }
  research_applications ||--o{ research_outcome_events : "application_id"
  research_outcome_events |o--o{ research_outcome_events : "supersedes_id"
  assets ||--o{ research_outcome_events : "source_asset_id"
  school_exam_occurrences {
    uuid id PK
  }
  subject_revisions ||--o{ school_exam_occurrences : "subject_revision_id"
  exam_source_revisions {
    uuid id PK
  }
  school_exam_occurrences ||--o{ exam_source_revisions : "exam_id"
  users |o--o{ exam_source_revisions : "contributor_id"
  exam_source_assets {
    uuid id PK
  }
  exam_source_revisions ||--o{ exam_source_assets : "source_revision_id"
  assets ||--o{ exam_source_assets : "asset_id"
  content_revisions {
    uuid id PK
  }
  users |o--o{ content_revisions : "owner_id"
  assets |o--o{ content_revisions : "source_asset_id"
  content_links {
    uuid id PK
  }
  content_revisions ||--o{ content_links : "from_revision_id"
  content_revisions ||--o{ content_links : "to_revision_id"
  exam_question_occurrences {
    uuid id PK
  }
  exam_source_revisions ||--o{ exam_question_occurrences : "source_revision_id"
  content_revisions ||--o{ exam_question_occurrences : "question_revision_id"
  review_events {
    uuid id PK
  }
  exam_source_revisions |o--o{ review_events : "source_revision_id"
  content_revisions |o--o{ review_events : "content_revision_id"
  users |o--o{ review_events : "reviewer_id"
  publication_revisions {
    uuid id PK
  }
  exam_source_revisions ||--o{ publication_revisions : "source_revision_id"
  assets ||--o{ publication_revisions : "public_asset_id"
  review_events ||--o{ publication_revisions : "rights_review_id"
  review_events ||--o{ publication_revisions : "privacy_review_id"
  jobs {
    uuid id PK
  }
  users |o--o{ jobs : "owner_id"
  research_datasets |o--o{ jobs : "research_dataset_id"
  job_inputs {
    uuid id PK
  }
  jobs ||--o{ job_inputs : "job_id"
  assets |o--o{ job_inputs : "asset_id"
  content_revisions |o--o{ job_inputs : "content_revision_id"
  job_attempts {
    uuid id PK
  }
  jobs ||--o{ job_attempts : "job_id"
  practice_attempts {
    uuid id PK
  }
  users ||--o{ practice_attempts : "user_id"
  content_revisions ||--o{ practice_attempts : "question_revision_id"
  content_revisions ||--o{ practice_attempts : "answer_revision_id"
  point_accounts {
    uuid id PK
  }
  users |o--o| point_accounts : "user_id"
  point_ledger {
    uuid id PK
  }
  point_accounts ||--o{ point_ledger : "account_id"
  point_ledger |o--o{ point_ledger : "reversal_of"
  policy_revisions ||--o{ point_ledger : "policy_id"
  point_allocations {
    uuid id PK
  }
  point_ledger ||--o{ point_allocations : "debit_entry_id"
  point_ledger ||--o{ point_allocations : "credit_entry_id"
  contribution_awards {
    uuid id PK
  }
  exam_source_revisions ||--o{ contribution_awards : "source_revision_id"
  point_accounts ||--o{ contribution_awards : "account_id"
  policy_revisions ||--o{ contribution_awards : "policy_id"
  point_ledger |o--o| contribution_awards : "earn_entry_id"
  entitlement_grants {
    uuid id PK
  }
  users ||--o{ entitlement_grants : "user_id"
  policy_revisions ||--o{ entitlement_grants : "policy_id"
  trial_claims {
    uuid id PK
  }
  users ||--o{ trial_claims : "user_id"
  policy_revisions ||--o{ trial_claims : "policy_id"
  usage_reservations {
    uuid id PK
  }
  users ||--o{ usage_reservations : "user_id"
  jobs |o--o| usage_reservations : "job_id"
  trial_claims |o--o{ usage_reservations : "trial_claim_id"
  entitlement_grants |o--o{ usage_reservations : "entitlement_id"
  point_ledger |o--o{ usage_reservations : "point_reserve_id"
  policy_revisions ||--o{ usage_reservations : "policy_id"
  subscription_events {
    uuid id PK
  }
  users |o--o{ subscription_events : "user_id"
  request_receipts {
    uuid id PK
  }
  outbox_events {
    uuid id PK
  }
  research_datasets |o--o{ assets : "research_dataset_id"
  jobs |o--o{ content_revisions : "job_id"
  upload_sessions ||--o{ upload_items : session_id
  assets ||--o{ upload_items : asset_id
  users ||--o{ upload_sessions : user_id
  exam_source_revisions |o--o{ upload_sessions : source_revision_id
```
## 테이블별 명세

### 1. policy_revisions

**COMMON / 신규 목표 초안.** 보상/가격/체험/권한/보관 정책의 승인된 버전. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `kind` | `text not null` | reward,price,trial,entitlement,retention |
| `policy_key` | `text not null` | 정책 논리 키 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `definition` | `jsonb not null` | 종류별 JSON Schema, 미확정 숫자를 임의 입력하지 않음 |
| `approval_state` | `text not null default 'draft'` | draft,approved,retired |
| `effective_from` | `timestamptz` | 적용 시작; draft는 NULL |
| `effective_until` | `timestamptz` | 종료 exclusive; 무기한 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(kind,policy_key,revision)` ; `check(kind in ('reward','price','trial','entitlement','retention'))` ; `check(approval_state in ('draft','approved','retired'))` ; `check(approval_state <> 'approved' or effective_from is not null)` ; `check(effective_until is null or effective_until > effective_from)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(kind,policy_key,effective_from)`.

### 2. access_grants

**COMMON / 신규 목표 초안.** 역할·dataset/검수 범위의 최소권한; 기존 admin 자동승격 금지. RLS/권한 **OPS**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: grant/revoke events; 기존행 revoked_at CAS만 허용. 삭제/보존: OPS.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `role` | `text not null` | research_reader,research_importer,technical_reviewer,rights_reviewer,publisher,worker |
| `scope_id` | `uuid` | dataset/source scope; NULL은 별도 승인된 전역 범위 |
| `expires_at` | `timestamptz not null` | 권한 종료 |
| `revoked_at` | `timestamptz` | 회수 시각 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `check(role in ('research_reader','research_importer','technical_reviewer','rights_reviewer','publisher','worker'))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,role,scope_id,expires_at)`.

### 3. assets

**COMMON / 신규 목표 초안.** 공식 근거·private 개인/연구 원본·공개 파생 파일의 불변 버전. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: immutable bytes; state/revocation CAS. 삭제/보존: 원본 삭제는 파생·job·캐시·권리 연결을 따라 outbox 전파; 연구별 retention, public 권리철회 즉시 read 차단.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `owner_id` | `uuid references auth.users(id) on delete cascade` | 개인 파일이면 필수 |
| `research_dataset_id` | `uuid` | 연구 소유권; FK는 후행 선언 |
| `scope` | `text not null` | official,personal,research,public_derivative |
| `parent_asset_id` | `uuid references lab_private.assets(id) on delete restrict` | 파생 원본 |
| `sha256` | `text not null check(sha256 ~ '^[0-9a-f]{64}$')` | 파일 무결성; 다른 owner dedup 권한 아님 |
| `storage_key` | `text unique` | immutable private object key; 공식 URL만이면 NULL |
| `source_url` | `text` | 공식 근거 URL; SSRF allowlist 서버검증 |
| `mime` | `text not null` | 실제 검증된 MIME |
| `byte_size` | `bigint not null check(byte_size > 0)` | 인코딩 파일 크기 |
| `rights` | `jsonb not null` | basis, permitted_actions, expires_at, evidence_asset_id |
| `state` | `text not null default 'quarantined'` | quarantined,verified,revoked,erase_pending |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `check(scope in ('official','personal','research','public_derivative'))` ; `check(state in ('quarantined','verified','revoked','erase_pending'))` ; `check((scope='personal' and owner_id is not null and research_dataset_id is null) or (scope='research' and owner_id is null and research_dataset_id is not null) or (scope in ('official','public_derivative') and owner_id is null and research_dataset_id is null))` ; `check(storage_key is not null or source_url is not null)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(owner_id,created_at,id)` ; `(research_dataset_id,created_at,id)` ; `(parent_asset_id)`.

### 4. asset_pages

**COMMON / 신규 목표 초안.** 원본 페이지 순서·좌표계 및 렌더 변환. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `asset_id` | `uuid not null references lab_private.assets(id) on delete cascade` | 원본 파일 |
| `ordinal` | `integer not null check(ordinal >= 1)` | 문서 1-based 페이지 |
| `width` | `integer not null check(width > 0)` | 정상 방향 픽셀 폭 |
| `height` | `integer not null check(height > 0)` | 정상 방향 픽셀 높이 |
| `transform` | `jsonb not null` | original_to_upright 3x3, unit normalized_top_left, transform_revision |
| `render_asset_id` | `uuid references lab_private.assets(id) on delete restrict` | 페이지 렌더 이미지 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(asset_id,ordinal)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(asset_id,ordinal)` ; `(render_asset_id)`.

### 5. curriculum_revisions

**D1 / 신규 목표 초안.** 2015/2022/미래 교육과정의 공식 적용 조건. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `code` | `text not null` | 교육과정 코드; 미래 문자열 허용 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `applicability` | `jsonb not null` | cohort/year/subject exceptions; 모르면 unknown |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 공식 고시 근거 |
| `state` | `text not null check(state in ('draft','verified','retired'))` | 검수 상태 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(code,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(code,state,revision)` ; `(source_asset_id)`.

### 6. subject_revisions

**D1 / 신규 목표 초안.** 교육과정별 공식 과목·교과군; 기존 taxonomy와 별도 bridge. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `curriculum_id` | `uuid not null references lab_private.curriculum_revisions(id) on delete restrict` | 교육과정 정확 버전 |
| `subject_key` | `text not null` | 발급기관 official code 또는 수동 검수 stable code |
| `name` | `text not null` | 표시명; identity 아님 |
| `group_code` | `text not null` | 국어/수학 등 공식 교과군 코드 |
| `category` | `text not null` | common,general,career,convergence,other |
| `legacy_subject_id` | `uuid references public.subjects(id) on delete restrict` | 확인된 기존 subject bridge; 미확정 NULL |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `state` | `text not null check(state in ('draft','verified','retired'))` | 활성 매핑 검수 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(curriculum_id,subject_key,revision)` ; `check(category in ('common','general','career','convergence','other'))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(curriculum_id,group_code,state)` ; `(legacy_subject_id)`.

### 7. subject_aliases

**D1 / 신규 목표 초안.** 별칭을 단일 과목으로 성급히 병합하지 않는 scoped 후보. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; 여러 후보면 ambiguous, 최초1행 선택 금지. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `subject_revision_id` | `uuid not null references lab_private.subject_revisions(id) on delete restrict` | 공식 과목 정확 버전 |
| `alias_normalized` | `text not null` | 공백/유니코드 정규화 별칭 |
| `scope_key` | `text not null` | 교육과정/학교/기간에 대한 명시 scope |
| `verified` | `boolean not null default false` | 사람이 확인한 mapping만 자동 추천 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(subject_revision_id,alias_normalized,scope_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(alias_normalized,scope_key)`.

### 8. assessment_scheme_revisions

**D2 / 신규 목표 초안.** 평가체계의 허용필드·적용 조건·근거. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `curriculum_id` | `uuid not null references lab_private.curriculum_revisions(id) on delete restrict` | 교육과정 버전 |
| `scheme` | `text not null check(scheme in ('rank9','rank5','achievement','pass','ungraded'))` | 원척도 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `definition` | `jsonb not null` | allowed_fields,achievement_labels,category applicability,missing codes |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 공식 근거 |
| `state` | `text not null check(state in ('draft','verified','retired'))` | 검수 상태 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |
| `scheme_key` | `text not null` | issuer-scoped 과목 기재 프로필 key; 같은 척도 내 과목 유형 구별 |
| `effective_from` | `date not null` | 기록 대상 학기의 적용 규정 시작 |
| `effective_until` | `date` | 규정 끝 exclusive; 과거 snapshot 소급 변경 금지 |
| `credit_policy` | `jsonb not null` | 공통/선택 및 학년도별 이수기준·source locator; 자동 학점취득 판정 아님 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(curriculum_id,scheme_key,revision)` ; `check(effective_until is null or effective_until > effective_from)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(curriculum_id,scheme,state)` ; `(source_asset_id)`.

### 9. academic_context_revisions

**D2 / 신규 목표 초안.** 학생의 당시 학교·입학 cohort·학기 맥락. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: OWN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `context_key` | `uuid not null` | 같은 학적 사실의 stable key |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `office_code` | `text not null` | NEIS 교육청 코드 |
| `school_code` | `text not null` | NEIS 학교 코드 |
| `school_name_snapshot` | `text not null` | 당시 표시명; 식별은 code pair |
| `entry_year` | `smallint not null check(entry_year between 1900 and 2200)` | 입학연도 |
| `academic_year` | `smallint not null check(academic_year between 1900 and 2200)` | 성적 발생 학년도 |
| `grade` | `smallint not null check(grade between 1 and 3)` | 학년 |
| `semester` | `smallint not null check(semester in (1,2))` | 학기 |
| `curriculum_id` | `uuid not null references lab_private.curriculum_revisions(id) on delete restrict` | 당시 교육과정 |
| `exception_basis` | `jsonb` | 전학/유급/편입 등 검수 근거; 없으면 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(user_id,context_key,revision)` ; `unique(id,user_id)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,academic_year,semester,created_at,id)` ; `(curriculum_id)`.

### 10. transcripts

**D2 / 신규 목표 초안.** 한 학생의 학기 성적표 stable container; source가 여러 장이어도 하나. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: CAS head projection; 값 이력은 하위 revision. 삭제/보존: 개인 삭제 시 revisions/courses 제거, 최소 tombstone만 승인된 기간; 탈퇴 시 cascade.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `head_revision` | `integer not null default 0 check(head_revision >= 0)` | 현재 projection; append transaction에서만 증가 |
| `deleted_at` | `timestamptz` | 명시 삭제 suppression; 과목내용은 삭제 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(id,user_id)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,created_at,id)`.

### 11. transcript_revisions

**D2 / 신규 목표 초안.** 사용자 확인 성적표 snapshot; OCR draft와 분리. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: OWN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `transcript_id` | `uuid not null` | stable 성적표 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `context_id` | `uuid not null` | 같은 user의 학적 snapshot |
| `source_asset_id` | `uuid references lab_private.assets(id) on delete restrict` | 보관 동의한 사진/PDF; 직접입력 NULL |
| `source_kind` | `text not null check(source_kind in ('manual','photo','pdf'))` | 입력 경로 |
| `verification` | `text not null check(verification in ('self_reported','user_compared','externally_verified'))` | 사용자 대조는 진위 인증 아님 |
| `confirmed_at` | `timestamptz not null` | 확정 시각 |
| `published_on` | `date` | 성적 발표일, 모르면 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(transcript_id,revision)` ; `unique(id,user_id)` ; `foreign key(transcript_id,user_id) references lab_private.transcripts(id,user_id) on delete cascade` ; `foreign key(context_id,user_id) references lab_private.academic_context_revisions(id,user_id) on delete restrict`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,created_at,id)` ; `(source_asset_id)` ; `(context_id)`.

### 12. course_results

**D2 / 신규 목표 초안.** 확정 성적표 안의 불변 과목 사실. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 부모 revision 새로 append; 같은 학기 과목만 수정해도 새 snapshot. 삭제/보존: OWN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `transcript_revision_id` | `uuid not null references lab_private.transcript_revisions(id) on delete cascade` | 학기 snapshot |
| `course_key` | `uuid not null` | 같은 학기의 과목 occurrence key; 이름으로 합치지 않음 |
| `subject_revision_id` | `uuid references lab_private.subject_revisions(id) on delete restrict` | 매핑 미확정이면 NULL |
| `subject_label` | `text not null` | 원문 과목명 보존 |
| `subject_group_label` | `text` | 원문 교과군; 공식 매핑 미확정에도 보존, 미상 NULL |
| `category_label` | `text` | 원문 일반/진로/융합 구분; 검증된 category와 별도, 미상 NULL |
| `scheme_revision_id` | `uuid not null references lab_private.assessment_scheme_revisions(id) on delete restrict` | 원 평가척도 정확 버전 |
| `weight_kind` | `text check(weight_kind in ('credits','units'))` | 학점/이수단위, 결측 NULL |
| `weight` | `numeric(9,2) check(weight > 0)` | 분석용 원문 학점/단위 가중치; 실제 취득학점과 별도 |
| `raw_score` | `numeric(9,2) check(raw_score >= 0)` | 0은 실제점수, 결측 NULL |
| `maximum_score` | `numeric(9,2) check(maximum_score > 0)` | 원점수 만점, 모르면 NULL |
| `rank_grade` | `smallint check(rank_grade between 1 and 9)` | scheme별 max는 확정 RPC 추가검증 |
| `achievement` | `text` | 정의된 성취도, rank 임의생성 금지 |
| `course_mean` | `numeric(9,2)` | 원문 과목 평균 |
| `standard_deviation` | `numeric(9,2) check(standard_deviation >= 0)` | scheme 허용 여부 추가 검증 |
| `enrollment_count` | `integer check(enrollment_count > 0)` | 수강자수 |
| `achievement_distribution` | `jsonb` | 보고된 분포 원값; profile의 반올림 오차 허용, 합100 강제 재정규화 금지 |
| `completion` | `text not null check(completion in ('completed','not_taken','not_completed','retaken','substituted','unknown'))` | 미수강과 수강 후 미이수·재/대체이수 구분; 원문 확인 필요 |
| `field_states` | `jsonb not null` | present/blank/not_applicable/not_recorded/unreadable/unknown; raw OCR 없음 |
| `source_regions` | `jsonb` | asset_page_id와 normalized box, 확인 근거; manual NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |
| `recording_context` | `jsonb not null` | RecordingContext: 편제·개설방식·기록연도·원문비고·문서유형 |
| `completion_mark` | `text check(completion_mark in ('P','F','I'))` | 원문 이수 표식만; 미확보 NULL, 해당 규정에서 허용 여부 추가 검증 |
| `earned_credits` | `numeric(9,2) check(earned_credits >= 0)` | 실제 취득 학점,0 유효; 미상 NULL |
| `replaces_course_key` | `uuid` | 재/대체이수의 이전 course_key; 범위/cycle command 검사, 이름 자동매칭 금지 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(transcript_revision_id,course_key)` ; `check((weight is null) = (weight_kind is null))` ; `check(maximum_score is null or raw_score is null or raw_score <= maximum_score)` ; `check(completion <> 'not_taken' or (rank_grade is null and raw_score is null and achievement is null))` ; `check(completion <> 'not_taken' or (earned_credits is null and completion_mark is null))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(transcript_revision_id,subject_revision_id)` ; `(subject_revision_id)` ; `(scheme_revision_id)`.

### 13. grade_scenarios

**D2 / 신규 목표 초안.** 목표/가정값 별도 저장; actual 평균에서 제외. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 새 시뮬레이션 revision append. 삭제/보존: OWN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `base_transcript_revision_id` | `uuid not null references lab_private.transcript_revisions(id) on delete cascade` | 원본 불변 snapshot |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `assumptions` | `jsonb not null` | typed course override; actual 변경 아님 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** 컬럼내 제약 외 추가 없음.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,created_at,id)` ; `(base_transcript_revision_id)`.

### 14. admission_units

**D1 / 신규 목표 초안.** 대학·캠퍼스·연도별 모집단위 snapshot. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `university_id` | `uuid not null references public.universities(id) on delete restrict` | 기존 대학 master |
| `campus_code` | `text not null` | 공식 캠퍼스 code; unknown은 승인 불가 |
| `admission_year` | `smallint not null check(admission_year between 2000 and 2200)` | 입학 학년도 |
| `unit_code` | `text not null` | 공식 모집단위 code 또는 source-scoped 검수 key |
| `name` | `text not null` | 당시 표시명 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 공식 모집요강 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(university_id,campus_code,admission_year,unit_code,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(university_id,admission_year,campus_code)` ; `(source_asset_id)`.

### 15. admission_routes

**D3 / 신규 목표 초안.** 모집단위별 전형 occurrence; 일반/농어촌/기회균형 분리. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `unit_id` | `uuid not null references lab_private.admission_units(id) on delete restrict` | 대학/캠퍼스/입학연도 포함 |
| `route_code` | `text not null` | 공식 전형 code |
| `route_name` | `text not null` | 당시 명칭 |
| `track` | `text not null check(track in ('general','rural','opportunity','other'))` | 대상집단 분리 |
| `round` | `text not null` | 수시/정시/추가모집 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(unit_id,route_code,round)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(unit_id,track)`.

### 16. admission_rule_revisions

**D3 / 신규 목표 초안.** 공식 환산·자격·수능최저의 검증된 DSL. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `route_id` | `uuid not null references lab_private.admission_routes(id) on delete restrict` | 정확 전형 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 공식 PDF/정정공고 hash |
| `source_kind` | `text not null check(source_kind in ('advance_notice','plan','final','correction'))` | 시행계획과 최종 분리 |
| `source_locator` | `jsonb not null` | page/section/cell별 근거 |
| `valid_from` | `date not null` | 문서 적용 시작 |
| `valid_until` | `date` | 끝 exclusive |
| `scheme_revision_id` | `uuid not null references lab_private.assessment_scheme_revisions(id) on delete restrict` | 대표 척도 anchor; accepted_profile_revisions의 성취/P 과목을 배제하는 단일필터 아님 |
| `rule_ast` | `jsonb not null` | dsl_version의 allowlist schema; v1 또는 행별변환 v2 |
| `verification` | `text not null check(verification in ('draft','verified','superseded','withdrawn'))` | 공식 예제 검증 완료 여부 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |
| `applicant_scope` | `jsonb not null` | 공식 지원자 분기·교육과정·accepted_profile_revisions·적용 조건 |
| `dsl_version` | `text not null check(dsl_version in ('1','2'))` | AST 버전; 조용한 재해석 금지 |
| `coverage` | `jsonb not null` | component/stage별 source·입력·정량/정성·미확정·검증 상태 |
| `supersedes_id` | `uuid references lab_private.admission_rule_revisions(id) on delete restrict` | 같은 전형 revision의 정정 관계; cycle 금지 |
| `published_on` | `date not null` | 원문 발표일, valid_from/취득일과 별도 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(route_id,revision)` ; `check(valid_until is null or valid_until > valid_from)` ; `check(supersedes_id is null or supersedes_id <> id)`.

**Index:** `(supersedes_id)`; PK·UNIQUE의 자동 B-tree; `(route_id,verification,valid_from)` ; `(source_asset_id)` ; `(scheme_revision_id)`.

### 17. official_outcome_statistics

**D3 / 신규 목표 초안.** 공식 입결 집계; 연구 개인 outcome과 별개. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `route_id` | `uuid not null references lab_private.admission_routes(id) on delete restrict` | 동일 전형 occurrence |
| `rule_revision_id` | `uuid references lab_private.admission_rule_revisions(id) on delete restrict` | 공식 수치의 산식 대응, 모르면 NULL |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 공식 발표 |
| `metric_key` | `text not null` | 등록자70cut/평균/충원 등 분모 포함 key |
| `value` | `numeric(18,6)` | 미발표/비공개 NULL |
| `unit` | `text not null` | 등급,점수,명,% 등 |
| `population` | `jsonb not null` | 합격자/등록자/최초·최종, N, 누락/범위 |
| `scheme_revision_id` | `uuid references lab_private.assessment_scheme_revisions(id) on delete restrict` | 불명 척도 NULL, 비교 차단 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |
| `comparison_contract` | `jsonb not null` | 학년도/척도/지원자/전형/모집단/metric/분모/산식revision/공개상태; 비교 gate |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(route_id,metric_key,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(route_id,metric_key)` ; `(rule_revision_id)` ; `(source_asset_id)` ; `(scheme_revision_id)`.

### 18. prediction_model_revisions

**D3 / 신규 목표 초안.** 예측 모델 검증과 적용범위; 미승인 모델 서비스 OFF. RLS/권한 **CAT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CAT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `model_key` | `text not null` | 모델 논리 키 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `training_manifest_hash` | `text not null` | deidentified training source revision manifest hash |
| `feature_contract` | `jsonb not null` | 시점/척도/누락/전형 eligibility 포함 |
| `validation_report` | `jsonb not null` | 학교/연도 holdout, leakage, calibration, 불확실성, bias |
| `allowed_population` | `jsonb not null` | cohort/scheme/track/기간 allowlist |
| `approval` | `text not null check(approval in ('draft','validated','approved','retired'))` | 통계+privacy+Owner gate |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(model_key,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(model_key,approval)`.

### 19. admission_evaluations

**D3 / 신규 목표 초안.** 환산 또는 예측의 불변 파생 결과, 입력 revision 고정. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; 원본 삭제 시 결과 삭제/재현불가 표시 정책; raw 개인정보 로그 금지. 삭제/보존: OWN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `rule_revision_id` | `uuid not null references lab_private.admission_rule_revisions(id) on delete restrict` | 공식 전형 버전 |
| `model_revision_id` | `uuid references lab_private.prediction_model_revisions(id) on delete restrict` | 예측만 필수 |
| `kind` | `text not null check(kind in ('conversion','conditions','comparison','prediction'))` | 계산과 예측 구분 |
| `input_manifest` | `jsonb not null` | own transcript/scenario/mock revisions+hash, as_of |
| `result` | `jsonb not null` | score or probability interval, eligibility/CSAT tri-state, trace, missing |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `check((kind='prediction') = (model_revision_id is not null))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,created_at,id)` ; `(rule_revision_id)` ; `(model_revision_id)`.

### 20. research_datasets

**D4 / 신규 목표 초안.** 연구 목적·출처·허용범위·retention 계약. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: governance 상태 CAS. 삭제/보존: withdrawn 즉시 query/학습차단; expiry 원본/과목/outcome/model재검토 전파.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `name` | `text not null` | dataset 표시명; 학생 이름 금지 |
| `purpose` | `text not null` | 승인된 연구 목적 |
| `provenance` | `jsonb not null` | 제공기관/취득근거/동의/비식별 절차/담당/제한 |
| `retention_policy_id` | `uuid not null references lab_private.policy_revisions(id) on delete restrict` | retention-kind 승인 정책 |
| `status` | `text not null check(status in ('hold','approved_for_import','withdrawn','erased'))` | 지금 진접고 후보 HOLD |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** 컬럼내 제약 외 추가 없음.

**Index:** PK·UNIQUE의 자동 B-tree; `(status,created_at,id)` ; `(retention_policy_id)`.

### 21. research_subjects

**D4 / 신규 목표 초안.** dataset 범위 안정적인 연구 ID; auth.users 연결 없음. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: RES.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `dataset_id` | `uuid not null references lab_private.research_datasets(id) on delete cascade` | 연구 범위 |
| `participant_key` | `uuid not null` | 외부 보호된 crosswalk가 제공하는 opaque key |
| `cohort` | `smallint not null` | 입학/대입 cohort 의미는 metadata로 고정 |
| `office_code` | `text not null` | 당시 후보 학교 NEIS pair |
| `school_code` | `text not null` | 학교명 매칭 금지 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(dataset_id,participant_key)` ; `unique(id,dataset_id)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(dataset_id,cohort,id)`.

### 22. research_import_batches

**D4 / 신규 목표 초안.** 합법성 승인 후 staging/검수/원자 promote; 현재 실행 금지. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: CAS 상태; promoted 재적용 멱등. 삭제/보존: RES.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `dataset_id` | `uuid not null references lab_private.research_datasets(id) on delete cascade` | 승인된 dataset |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 권한 있는 원본 |
| `manifest_hash` | `text not null` | 정렬된 source+participant+term+schema manifest |
| `schema_version` | `text not null` | 공통 CourseFacts schema revision |
| `status` | `text not null check(status in ('staged','validated','reviewed','promoted','rejected','erased'))` | 전이마다 expected revision |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `validation_report` | `jsonb not null` | missing terms/identity conflict/cell checks; 원문PII 금지 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(dataset_id,manifest_hash)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(dataset_id,status,created_at,id)` ; `(source_asset_id)`.

### 23. research_transcript_revisions

**D4 / 신규 목표 초안.** 연구 학생의 학기별 불변 성적; 개인 성적과 분리. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: RES.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `dataset_id` | `uuid not null` | dataset ownership 복합 FK |
| `subject_id` | `uuid not null` | 연구용 학생; 앱 계정 아님 |
| `batch_id` | `uuid not null references lab_private.research_import_batches(id) on delete restrict` | 검수 배치 |
| `entry_year` | `smallint check(entry_year between 1900 and 2200)` | 입학연도; 미확보 NULL, 대입cohort에서 임의 역산하지 않음 |
| `academic_year` | `smallint not null check(academic_year between 1900 and 2200)` | 발생연도 |
| `grade` | `smallint not null check(grade between 1 and 3)` | 당시 학년 |
| `semester` | `smallint not null check(semester in (1,2))` | 학기 |
| `office_code` | `text not null` | 당시 학교 |
| `school_code` | `text not null` | 당시 학교 |
| `curriculum_id` | `uuid not null references lab_private.curriculum_revisions(id) on delete restrict` | 공통 표준 재사용 |
| `coverage` | `text not null check(coverage in ('complete','partial','missing'))` | 미확보 학기는 missing; 0점 생성 금지 |
| `confirmed_at` | `timestamptz not null` | 검수 시각 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `foreign key(subject_id,dataset_id) references lab_private.research_subjects(id,dataset_id) on delete cascade` ; `unique(subject_id,academic_year,grade,semester,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(dataset_id,academic_year,semester,id)` ; `(batch_id)` ; `(curriculum_id)`.

### 24. research_course_results

**D4 / 신규 목표 초안.** 공통 CourseFacts 구조 재사용, own DB와 물리 분리. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: RES.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `transcript_revision_id` | `uuid not null references lab_private.research_transcript_revisions(id) on delete cascade` | 연구 학기 snapshot |
| `course_key` | `uuid not null` | 같은 학기의 과목 occurrence key; 이름으로 합치지 않음 |
| `subject_revision_id` | `uuid references lab_private.subject_revisions(id) on delete restrict` | 매핑 미확정이면 NULL |
| `subject_label` | `text not null` | 원문 과목명 보존 |
| `subject_group_label` | `text` | 원문 교과군; 공식 매핑 미확정에도 보존, 미상 NULL |
| `category_label` | `text` | 원문 일반/진로/융합 구분; 검증된 category와 별도, 미상 NULL |
| `scheme_revision_id` | `uuid not null references lab_private.assessment_scheme_revisions(id) on delete restrict` | 원 평가척도 정확 버전 |
| `weight_kind` | `text check(weight_kind in ('credits','units'))` | 학점/이수단위, 결측 NULL |
| `weight` | `numeric(9,2) check(weight > 0)` | 분석용 원문 학점/단위 가중치; 실제 취득학점과 별도 |
| `raw_score` | `numeric(9,2) check(raw_score >= 0)` | 0은 실제점수, 결측 NULL |
| `maximum_score` | `numeric(9,2) check(maximum_score > 0)` | 원점수 만점, 모르면 NULL |
| `rank_grade` | `smallint check(rank_grade between 1 and 9)` | scheme별 max는 확정 RPC 추가검증 |
| `achievement` | `text` | 정의된 성취도, rank 임의생성 금지 |
| `course_mean` | `numeric(9,2)` | 원문 과목 평균 |
| `standard_deviation` | `numeric(9,2) check(standard_deviation >= 0)` | scheme 허용 여부 추가 검증 |
| `enrollment_count` | `integer check(enrollment_count > 0)` | 수강자수 |
| `achievement_distribution` | `jsonb` | 보고된 분포 원값; profile의 반올림 오차 허용, 합100 강제 재정규화 금지 |
| `completion` | `text not null check(completion in ('completed','not_taken','not_completed','retaken','substituted','unknown'))` | 미수강과 수강 후 미이수·재/대체이수 구분; 원문 확인 필요 |
| `field_states` | `jsonb not null` | present/blank/not_applicable/not_recorded/unreadable/unknown; raw OCR 없음 |
| `source_regions` | `jsonb` | asset_page_id와 normalized box, 확인 근거; manual NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |
| `recording_context` | `jsonb not null` | RecordingContext: 편제·개설방식·기록연도·원문비고·문서유형 |
| `completion_mark` | `text check(completion_mark in ('P','F','I'))` | 원문 이수 표식만; 미확보 NULL, 해당 규정에서 허용 여부 추가 검증 |
| `earned_credits` | `numeric(9,2) check(earned_credits >= 0)` | 실제 취득 학점,0 유효; 미상 NULL |
| `replaces_course_key` | `uuid` | 재/대체이수의 이전 course_key; 범위/cycle command 검사, 이름 자동매칭 금지 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(transcript_revision_id,course_key)` ; `check((weight is null) = (weight_kind is null))` ; `check(maximum_score is null or raw_score is null or raw_score <= maximum_score)` ; `check(completion <> 'not_taken' or (rank_grade is null and raw_score is null and achievement is null))` ; `check(completion <> 'not_taken' or (earned_credits is null and completion_mark is null))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(transcript_revision_id,subject_revision_id)` ; `(subject_revision_id)` ; `(scheme_revision_id)`.

### 25. research_applications

**D4 / 신규 목표 초안.** 연구 지원 occurrence; 실제 지원과 가상 희망 분리. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: RES.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `subject_id` | `uuid not null references lab_private.research_subjects(id) on delete cascade` | 연구 주체 |
| `route_id` | `uuid references lab_private.admission_routes(id) on delete restrict` | 공식매핑미확정 NULL |
| `route_snapshot` | `jsonb not null` | 대학/캠퍼스/학년도/전형/track 원문 최소확인값 |
| `application_key` | `text not null` | dataset 범위 외부 opaque occurrence |
| `eligibility` | `text not null check(eligibility in ('eligible','ineligible','unknown'))` | 농어촌 등 자격 증명은 별도 제한자료 |
| `applied_on` | `date` | 모르면 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(subject_id,application_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(subject_id,created_at,id)` ; `(route_id)`.

### 26. research_outcome_events

**D4 / 신규 목표 초안.** 최초합/추가합/불합/등록·철회의 시간순 사실과 정정. RLS/권한 **RES**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: RES.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `application_id` | `uuid not null references lab_private.research_applications(id) on delete cascade` | 지원 occurrence |
| `kind` | `text not null check(kind in ('first_admit','waitlisted','additional_admit','rejected','registered','withdrawn','correction'))` | Outcome 사건 |
| `occurred_at` | `timestamptz` | 실제 발표/등록 시각 미상 NULL |
| `supersedes_id` | `uuid references lab_private.research_outcome_events(id) on delete restrict` | 정정 대상; 동일application 검증 |
| `source_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 합법적 확인근거 |
| `payload` | `jsonb not null` | 대기번호/확인수준 등 최소 타입값; 실제합불과추정구별 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** 컬럼내 제약 외 추가 없음.

**Index:** PK·UNIQUE의 자동 B-tree; `(application_id,created_at,id)` ; `(supersedes_id)` ; `(source_asset_id)`.

### 27. school_exam_occurrences

**D5 / 신규 목표 초안.** 학교/학기/과목/회차별 시험 ID; 수능 ID와 별개. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `office_code` | `text not null` | NEIS pair |
| `school_code` | `text not null` | NEIS pair |
| `academic_year` | `smallint not null check(academic_year between 2000 and 2200)` | 시행 학년도 |
| `grade` | `smallint not null check(grade between 1 and 3)` | 학년 |
| `semester` | `smallint not null check(semester in (1,2))` | 학기 |
| `exam_type` | `text not null check(exam_type in ('midterm','final','performance','other'))` | 표준 유형 |
| `exam_name` | `text not null` | 학교 실제 명칭 |
| `subject_revision_id` | `uuid not null references lab_private.subject_revisions(id) on delete restrict` | 공식 매핑 확인 전 upload staging만 허용 |
| `round` | `text not null` | 학교 내 회차/분반시험 구별자 |
| `exam_date` | `date` | 모르면 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(office_code,school_code,academic_year,grade,semester,exam_type,subject_revision_id,round)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(office_code,school_code,academic_year,grade,semester,id)` ; `(subject_revision_id,academic_year,id)`.

### 28. exam_source_revisions

**D5 / 신규 목표 초안.** 시험별 문제지/정답/해설 묶음 revision. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; transient status CAS. 삭제/보존: private 미승인원본은 소유자 삭제, 공개 승인 파생은 권리근거별 철회; 익명화만으로 권리 생기지 않음.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `exam_id` | `uuid not null references lab_private.school_exam_occurrences(id) on delete restrict` | 학교 시험 |
| `contributor_id` | `uuid references auth.users(id) on delete set null` | 공개권리승인 뒤 삭제시 개인기여자 분리 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `state` | `text not null check(state in ('uploading','quarantined','review_pending','approved','rejected','withdrawn'))` | 기술/권리/공개 상태와 구분 |
| `metadata` | `jsonb not null` | 교재/출판사/범위/검증된 원문메타 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(exam_id,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(contributor_id,created_at,id)` ; `(exam_id,state,revision)`.

### 29. exam_source_assets

**D5 / 신규 목표 초안.** 문제지·정답표·해설·페이지 구성의 연결. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `source_revision_id` | `uuid not null references lab_private.exam_source_revisions(id) on delete cascade` | 원본 묶음 |
| `asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 각 파일 불변 버전 |
| `role` | `text not null check(role in ('question','answer','explanation'))` | 자료 종류 |
| `ordinal` | `integer not null check(ordinal >= 1)` | 파일 순서 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(source_revision_id,role,ordinal)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(asset_id)`.

### 30. content_revisions

**D5/D6 / 신규 목표 초안.** 문항·지문·정답·해설 block manifest 공통계층. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; 불변manifest 교체는 새revision. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `content_key` | `uuid not null` | stable 콘텐츠 identity; 원본문항occurrence와 별개 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `owner_id` | `uuid references auth.users(id) on delete cascade` | private 맞춤/개인자료 결과 |
| `scope` | `text not null check(scope in ('public_pool','private'))` | 공용 검수 pool/private |
| `access_class` | `text not null check(access_class in ('free_original','premium_generated','private_owner'))` | 원본 무료/응용 premium/개인 전용 접근 분류; scope와 별도 |
| `kind` | `text not null check(kind in ('question','passage','answer','explanation','material'))` | 콘텐츠 종류 |
| `manifest` | `jsonb not null` | Block AST v1 text/latex/table/image/graph, resources와 regions |
| `source_asset_id` | `uuid references lab_private.assets(id) on delete restrict` | 추출 원본 |
| `job_id` | `uuid` | 생성 job FK 후행 |
| `quality_state` | `text not null check(quality_state in ('draft','checking','verified','rejected','revoked'))` | 공개 승인과 별개 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(content_key,revision)` ; `check((scope='private') = (owner_id is not null))` ; `check((scope='private') = (access_class='private_owner'))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(owner_id,created_at,id)` ; `(content_key,revision)` ; `(source_asset_id)` ; `(job_id)`.

### 31. content_links

**D5/D6 / 신규 목표 초안.** 문항-공통지문-정답-해설 revision 그래프. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; 순환/owner 불일치 검증 RPC. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `from_revision_id` | `uuid not null references lab_private.content_revisions(id) on delete cascade` | 문항/부모 |
| `relation` | `text not null check(relation in ('passage','answer','explanation','asset_dependency','derived_from'))` | 의미 관계 |
| `to_revision_id` | `uuid not null references lab_private.content_revisions(id) on delete restrict` | 정확 버전 의존 |
| `ordinal` | `integer not null check(ordinal >= 0)` | 표시 순서 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(from_revision_id,relation,ordinal)` ; `check(from_revision_id <> to_revision_id)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(to_revision_id)`.

### 32. exam_question_occurrences

**D5 / 신규 목표 초안.** 원본 시험 문항번호와 콘텐츠를 묶는 occurrence. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `source_revision_id` | `uuid not null references lab_private.exam_source_revisions(id) on delete restrict` | 원본 revision |
| `local_number` | `text not null` | 7,7-1 등 표기 보존; 숫자만 식별금지 |
| `variant` | `text not null default ''` | 선택지형/분반/소문항 구별 |
| `question_revision_id` | `uuid not null references lab_private.content_revisions(id) on delete restrict` | 문항 콘텐츠 revision |
| `regions` | `jsonb not null` | asset_page_id + boxes, 여러 페이지 가능 |
| `points` | `numeric(9,2) check(points >= 0)` | 배점 모르면 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(source_revision_id,local_number,variant)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(question_revision_id)`.

### 33. review_events

**D5/D6 / 신규 목표 초안.** 기술/정답/개인정보/권리의 독립 검수 기록. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `source_revision_id` | `uuid references lab_private.exam_source_revisions(id) on delete cascade` | 시험 묶음 검수 |
| `content_revision_id` | `uuid references lab_private.content_revisions(id) on delete cascade` | 문항/생성물 검수 |
| `reviewer_id` | `uuid references auth.users(id) on delete set null` | 검수자; 자기기여 승인금지 서버검증 |
| `kind` | `text not null check(kind in ('technical','answer','privacy','rights','publication'))` | 검수 차원 |
| `verdict` | `text not null check(verdict in ('approved','rejected','needs_fix','revoked'))` | 차원별 결론 |
| `evidence` | `jsonb not null` | 근거/항목/검사기version; 개인원문 복사금지 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `check(num_nonnulls(source_revision_id,content_revision_id)=1)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(source_revision_id,kind,created_at,id)` ; `(content_revision_id,kind,created_at,id)` ; `(reviewer_id)`.

### 34. publication_revisions

**D5 / 신규 목표 초안.** 무료 공개 가능한 redacted revision pointer; 권리검수 후만. RLS/권한 **CONTENT**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: CONTENT.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `source_revision_id` | `uuid not null references lab_private.exam_source_revisions(id) on delete restrict` | 원본 묶음 |
| `public_asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | public_derivative 파일 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `state` | `text not null check(state in ('draft','published','withdrawn'))` | 공개 별도 승인 |
| `rights_review_id` | `uuid not null references lab_private.review_events(id) on delete restrict` | 동일 source rights 승인 검증 |
| `privacy_review_id` | `uuid not null references lab_private.review_events(id) on delete restrict` | 동일 source privacy 승인 검증 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(source_revision_id,revision)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(state,created_at,id)` ; `(public_asset_id)` ; `(rights_review_id)` ; `(privacy_review_id)`.

### 35. jobs

**D6 / 신규 목표 초안.** 작업 queue 단일 권위; 추출/생성/검산 종류별 handler. RLS/권한 **JOB**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: CAS state + lease fencing. 삭제/보존: 삭제대기 취소→provider결과 차단→입력/산출 삭제; 비용사실만 별도 최소retention.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `owner_id` | `uuid references auth.users(id) on delete cascade` | private 작업 소유자 |
| `kind` | `text not null check(kind in ('transcript_ocr','exam_extract','generate_public','generate_private','validate','erase'))` | 논술 payload와 분리 |
| `scope` | `text not null check(scope in ('private','public_pool','research'))` | 권한 범위 |
| `research_dataset_id` | `uuid references lab_private.research_datasets(id) on delete cascade` | 연구 범위 |
| `request_key` | `uuid not null` | 논리 작업 키 |
| `input_hash` | `text not null` | 권한 scope+canonical inputs+version hash |
| `spec` | `jsonb not null` | typed job spec; source raw text 대신 참조 |
| `state` | `text not null check(state in ('queued','leased','running','retry_wait','provider_unknown','review_pending','succeeded','failed','cancelled'))` | 명시 상태 |
| `version` | `integer not null default 1` | 작업 CAS |
| `lease_token` | `uuid` | worker fencing token |
| `lease_until` | `timestamptz` | 서버 lease 만료 |
| `attempt_count` | `integer not null default 0 check(attempt_count >= 0)` | 시도 횟수 |
| `next_attempt_at` | `timestamptz not null default now()` | 재시도 시각 |
| `budget_micro_usd` | `bigint not null check(budget_micro_usd >= 0)` | 예약 최대비용; 현재 paid cap0 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(request_key)` ; `check((scope='private' and owner_id is not null and research_dataset_id is null) or (scope='research' and owner_id is null and research_dataset_id is not null) or (scope='public_pool' and owner_id is null and research_dataset_id is null))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(state,next_attempt_at,id)` ; `(owner_id,created_at,id)` ; `(research_dataset_id)`.

### 36. job_inputs

**D6 / 신규 목표 초안.** job 입력 exact source/content revision 연결. RLS/권한 **JOB**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: JOB.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `job_id` | `uuid not null references lab_private.jobs(id) on delete cascade` | 작업 |
| `asset_id` | `uuid references lab_private.assets(id) on delete restrict` | 문서 입력 |
| `content_revision_id` | `uuid references lab_private.content_revisions(id) on delete restrict` | 콘텐츠 입력 |
| `ordinal` | `integer not null check(ordinal >= 0)` | 정렬 순서 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `check(num_nonnulls(asset_id,content_revision_id)=1)` ; `unique(job_id,ordinal)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(asset_id)` ; `(content_revision_id)`.

### 37. job_attempts

**D6 / 신규 목표 초안.** provider request와 실제 사용량/불명 결제/실패 이력. RLS/권한 **JOB**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append. 삭제/보존: JOB.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `job_id` | `uuid not null references lab_private.jobs(id) on delete cascade` | 작업 |
| `attempt` | `integer not null check(attempt > 0)` | 시도 번호 |
| `lease_token` | `uuid not null` | 결과 finalize fencing |
| `provider_request_id` | `text` | 불명 시 NULL; plaintext API key/receipt 아님 |
| `model_revision` | `text not null` | provider/model version |
| `prompt_revision` | `text not null` | prompt/version |
| `checker_revision` | `text not null` | 출력검사 version |
| `state` | `text not null check(state in ('started','known_success','known_failure','unknown'))` | timeout은 unknown |
| `input_tokens` | `bigint check(input_tokens >= 0)` | 미상 NULL |
| `output_tokens` | `bigint check(output_tokens >= 0)` | 미상 NULL |
| `cost_micro_usd` | `bigint check(cost_micro_usd >= 0)` | 실측/추정 구분; 미상 NULL |
| `cost_basis` | `text check(cost_basis in ('provider_reported','estimated'))` | 미상 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(job_id,attempt)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(job_id,created_at,id)` ; `(state,created_at,id)`.

### 38. practice_attempts

**D6 / 신규 목표 초안.** 내신 콘텐츠 학습 occurrence; 기존 수능 점수 불변. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 응답 1회 CAS; 재학습은 새attempt. 삭제/보존: 개인 학습 삭제대상; 원본 콘텐츠 공개권리와 별도.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `question_revision_id` | `uuid not null references lab_private.content_revisions(id) on delete restrict` | 시작 때 고정 |
| `answer_revision_id` | `uuid not null references lab_private.content_revisions(id) on delete restrict` | 서버만 조회; 시작응답 미포함 |
| `request_key` | `uuid not null` | 중복 시작 방지 |
| `state` | `text not null check(state in ('started','submitted','cancelled'))` | 내신 학습 상태 |
| `response` | `jsonb` | 제출 전 NULL; 입력형식별 JSON Schema |
| `result` | `jsonb` | 결정론적 정오/점수; 서술형은 검수수준 표시 |
| `submitted_at` | `timestamptz` | 미제출 NULL |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(user_id,request_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,created_at,id)` ; `(question_revision_id)` ; `(answer_revision_id)`.

### 39. point_accounts

**D7 / 신규 목표 초안.** 기여포인트 projection; 논술 Credit와 완전 분리. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: ledger transaction에서만 변경. 삭제/보존: 개인 식별자 detach/거래 최소보관은 미확정 policy 승인 전 활성화 금지.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid unique references auth.users(id) on delete set null` | 탈퇴시 finance 정책에 따라 detach |
| `balance` | `bigint not null default 0 check(balance >= 0)` | 총 미사용 포인트 |
| `reserved` | `bigint not null default 0 check(reserved >= 0)` | 예약액 |
| `version` | `integer not null default 1` | row lock+CAS projection |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `check(reserved <= balance)`.

**Index:** PK·UNIQUE의 자동 B-tree; 별도 조회 index 없음; 최초 사용 query plan으로 확인.

### 40. point_ledger

**D7 / 신규 목표 초안.** append-only 적립/예약/사용/해제/반대거래. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append only; 잘못된 거래는 반대 거래. 삭제/보존: policy별 최소보관; 법정기간 수치 임의확정 금지.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `account_id` | `uuid not null references lab_private.point_accounts(id) on delete restrict` | 포인트 계정 |
| `kind` | `text not null check(kind in ('earn','reserve','commit','release','reverse','expire'))` | 거래 종류 |
| `balance_delta` | `bigint not null` | 총액 증감 |
| `reserved_delta` | `bigint not null` | 예약 증감 |
| `idempotency_key` | `text not null` | business event identity |
| `reversal_of` | `uuid references lab_private.point_ledger(id) on delete restrict` | 원 거래; 재수정 금지 |
| `policy_id` | `uuid not null references lab_private.policy_revisions(id) on delete restrict` | 승인 정책 고정 |
| `expires_at` | `timestamptz` | earn lot 만료; 미정정책 활성화 금지 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(account_id,idempotency_key)` ; `check(balance_delta <> 0 or reserved_delta <> 0)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(account_id,created_at,id)` ; `(reversal_of)` ; `(policy_id)`.

### 41. point_allocations

**D7 / 신규 목표 초안.** 사용·예약·회수를 earn lot에 배분; 만료 이중사용 방지. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 동일account/earn종류/잔량/기간을 잠금 transaction에서 검증. 삭제/보존: FIN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `debit_entry_id` | `uuid not null references lab_private.point_ledger(id) on delete restrict` | 예약/사용 거래 |
| `credit_entry_id` | `uuid not null references lab_private.point_ledger(id) on delete restrict` | earn lot |
| `amount` | `bigint not null check(amount > 0)` | 해당 lot 사용액 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(debit_entry_id,credit_entry_id)` ; `check(debit_entry_id <> credit_entry_id)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(credit_entry_id)`.

### 42. contribution_awards

**D7 / 신규 목표 초안.** 유효한 자료 기여의 가치delta와 보상 중복방지. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 상태 CAS; policy변경으로 기존delta 재지급 금지. 삭제/보존: FIN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `source_revision_id` | `uuid not null references lab_private.exam_source_revisions(id) on delete restrict` | 자료기여 |
| `account_id` | `uuid not null references lab_private.point_accounts(id) on delete restrict` | 수령 계정 |
| `value_delta_key` | `text not null` | 같은자료 재촬영/재승인에도 보상 동일키 |
| `policy_id` | `uuid not null references lab_private.policy_revisions(id) on delete restrict` | reward 정책 |
| `earn_entry_id` | `uuid unique references lab_private.point_ledger(id) on delete restrict` | 실제 지급 없으면 NULL |
| `status` | `text not null check(status in ('eligible','awarded','reversed','disputed'))` | 지급/회수 상태 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(value_delta_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(account_id,created_at,id)` ; `(source_revision_id)` ; `(policy_id)`.

### 43. entitlement_grants

**D7 / 신규 목표 초안.** 수능/내신 공통 서버권한; 첨삭 Credit 차감과 별개. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 기존기간 변조대신 새grant/회수; refund webhook 멱등. 삭제/보존: FIN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `feature` | `text not null` | school.generated.read/custom.generate/wrong_note.content/practice 등 |
| `subject_scope` | `uuid` | policy definition 안의 opaque scope UUID; 서버 resolver가 검증, 직접 subject FK 아님; NULL 전체범위는 정책 명시 |
| `starts_at` | `timestamptz not null` | 포함 시작 |
| `ends_at` | `timestamptz not null` | 미포함 종료 |
| `source_kind` | `text not null check(source_kind in ('subscription','point_pass','admin_adjustment'))` | 발생 근거 |
| `source_reference` | `text not null` | 검증된 외부/내부 event key; rawreceipt 금지 |
| `policy_id` | `uuid not null references lab_private.policy_revisions(id) on delete restrict` | 권리 정책 |
| `revoked_at` | `timestamptz` | 취소/환불 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(source_kind,source_reference,feature)` ; `check(ends_at > starts_at)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,feature,starts_at,ends_at)` ; `(policy_id)`.

### 44. trial_claims

**D7 / 신규 목표 초안.** APP/WEB 과목별 생애1회 체험; policy버전으로 초기화 금지. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: row lock CAS; 완료 consume once. 삭제/보존: 탈퇴/rejoin 억제 보관정책 미정; 이메일hash 영구보관 금지.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `trial_subject_key` | `text not null` | Owner가 확정할 과목 단위; 공통 resolver |
| `state` | `text not null check(state in ('available','reserved','consumed'))` | 실패 해제는 available |
| `request_key` | `uuid` | 현재 예약 요청 |
| `lease_until` | `timestamptz` | 예약 종료 |
| `policy_id` | `uuid not null references lab_private.policy_revisions(id) on delete restrict` | 체험 문항수/조건 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(user_id,trial_subject_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,state)` ; `(policy_id)`.

### 45. usage_reservations

**D7 / 신규 목표 초안.** 명시적 견적동의·권한예약·작업 결산의 원자 경계. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 권한·예약·queue INSERT 한 transaction; 완료도 ledger+result 한 transaction. 삭제/보존: FIN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `request_key` | `uuid not null` | 예약 멱등키 |
| `job_id` | `uuid unique references lab_private.jobs(id) on delete restrict` | 생성 작업 |
| `feature` | `text not null` | 사용 feature |
| `funding` | `text not null check(funding in ('free','trial','subscription','points'))` | 자동 포인트 대체 금지 |
| `trial_claim_id` | `uuid references lab_private.trial_claims(id) on delete restrict` | trial만 |
| `entitlement_id` | `uuid references lab_private.entitlement_grants(id) on delete restrict` | subscription만 |
| `point_reserve_id` | `uuid references lab_private.point_ledger(id) on delete restrict` | points만 |
| `policy_id` | `uuid not null references lab_private.policy_revisions(id) on delete restrict` | 견적 정책 |
| `quote_hash` | `text not null` | 입력/금액/기간/범위/policy hash |
| `expires_at` | `timestamptz not null` | 예약 만료 |
| `state` | `text not null check(state in ('reserved','committed','released','expired'))` | fenced 결산 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(user_id,request_key)` ; `check((funding='free' and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=0) or (funding='trial' and trial_claim_id is not null and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=1) or (funding='subscription' and entitlement_id is not null and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=1) or (funding='points' and point_reserve_id is not null and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=1))`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,state,created_at,id)` ; `(trial_claim_id)` ; `(entitlement_id)` ; `(point_reserve_id)` ; `(policy_id)`.

### 46. subscription_events

**D7 / 신규 목표 초안.** 검증된 스토어 구독 사건; 기존 첨삭권 orders에 억지기록 금지. RLS/권한 **FIN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; 늦게 도착한 webhook도 effective time reducer로 재계산. 삭제/보존: FIN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid references auth.users(id) on delete set null` | 계정연결 확인된 주체 |
| `provider` | `text not null` | apple/google 등 |
| `provider_event_key` | `text not null` | 검증된 provider event id |
| `original_transaction_key` | `text not null` | 구독 family identity, rawreceipt/secret 아님 |
| `event_type` | `text not null` | renewal/refund/revoke/expire/restore |
| `occurred_at` | `timestamptz not null` | provider 시각 |
| `verified_payload` | `jsonb not null` | 검증된 SKU/기간/상태 allowlist만 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(provider,provider_event_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(provider,original_transaction_key,occurred_at)` ; `(user_id)`.

### 47. request_receipts

**COMMON / 신규 목표 초안.** mutation별 멱등성/삭제재시도 억제; 원문 payload 저장금지. RLS/권한 **OPS**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: append; tombstone 포함 원문 학생값/이름 금지. 삭제/보존: TTL 정책 승인 전 운영금지; 개인삭제 시 최소 suppression 의 근거 별도.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `actor_key` | `text not null` | user/dataset worker scope; 서버 파생 |
| `operation` | `text not null` | 버전있는 command 이름 |
| `request_key` | `uuid not null` | 클라이언트 UUID |
| `input_hash` | `text not null` | 정규화 입력 hash |
| `result_ref` | `jsonb not null` | result id/revision만 |
| `expires_at` | `timestamptz not null` | operation별 승인 retention |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(actor_key,operation,request_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(expires_at)`.

### 48. outbox_events

**COMMON / 신규 목표 초안.** DB commit 이후 파일삭제·알림·보상 전달; 중복 소비 허용. RLS/권한 **OPS**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: CAS lease; consumer event_key unique inbox 또는 idempotent command. 삭제/보존: OPS.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `event_key` | `text not null unique` | aggregate/version/event kind |
| `kind` | `text not null` | publication_changed/reward_due/erase/learning_event 등 |
| `aggregate_ref` | `jsonb not null` | 불변 id/revision; 학생 원문 복사금지 |
| `state` | `text not null check(state in ('pending','leased','delivered','dead'))` | 전달상태 |
| `lease_token` | `uuid` | fencing |
| `lease_until` | `timestamptz` | lease expiry |
| `attempts` | `integer not null default 0 check(attempts >= 0)` | 재시도 |
| `available_at` | `timestamptz not null default now()` | 다음시도 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** 컬럼내 제약 외 추가 없음.

**Index:** PK·UNIQUE의 자동 B-tree; `(state,available_at,id)`.

### 49. upload_sessions

**D5 / 신규 목표 초안.** 미확정 학교/과목도 담는 private 업로드 staging; occurrence 생성과 분리. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: CAS; immutable source 연결은 검수 command. 삭제/보존: 미완료/철회/계정삭제 시 assets outbox 정리; 원문 자동공개0.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `user_id` | `uuid not null references auth.users(id) on delete cascade` | 앱 계정 소유자 |
| `request_key` | `uuid not null` | begin 요청 멱등키 |
| `metadata` | `jsonb not null` | 학교/학기/원문과목/시험유형/회차; 미매핑 표시 |
| `state` | `text not null check(state in ('receiving','quarantined','mapped','rejected','withdrawn','expired'))` | 파일완료와 공식매핑 분리 |
| `source_revision_id` | `uuid references lab_private.exam_source_revisions(id) on delete restrict` | 검수후 occurrence에 결합, 전에는 NULL |
| `expires_at` | `timestamptz not null` | 임시객체 정리 기한 |
| `revision` | `integer not null check(revision > 0)` | 1부터 증가하는 CAS revision |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(user_id,request_key)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(user_id,created_at,id)` ; `(state,expires_at)` ; `(source_revision_id)`.

### 50. upload_items

**D5 / 신규 목표 초안.** 파일순서/자료역할/원본 asset FK; JSON만으로 고아원본 생성 방지. RLS/권한 **OWN**(공통 규약 적용). 생성은 승인 command transaction, revision/수정: 세션 receiving 중 CAS 재정렬; finish 이후 immutable. 삭제/보존: OWN.

| 컬럼 | SQL 타입·NULL·FK·기본값 | 의미 |
|---|---|---|
| `id` | `uuid primary key default gen_random_uuid()` | 불변 식별자 |
| `session_id` | `uuid not null references lab_private.upload_sessions(id) on delete cascade` | 업로드 세션 |
| `asset_id` | `uuid not null references lab_private.assets(id) on delete restrict` | 같은 owner의 private asset |
| `role` | `text not null check(role in ('question','answer','explanation','personal_material','transcript'))` | 파일 용도 |
| `ordinal` | `integer not null check(ordinal >= 1)` | 등록 순서 |
| `page_selection` | `jsonb not null` | 선택된 원본 page ordinal과 transform; JSON Schema 검증 |
| `created_at` | `timestamptz not null default now()` | 서버 기록 시각 |

**PK:** `id`. **Unique/Check/복합 FK:** `unique(session_id,ordinal)` ; `unique(session_id,asset_id)`.

**Index:** PK·UNIQUE의 자동 B-tree; `(asset_id)`.

## FK 추가와 삭제 순서

`assets.research_dataset_id → research_datasets.id ON DELETE CASCADE`; `content_revisions.job_id → jobs.id ON DELETE RESTRICT`. 개인 원본은 immediate account cascade에만 의존하지 않는다. deletion executor는 access freeze→queue cancel→동일계정 finalization fence→private 학습/파생/content_links/job_inputs/reviews 제거→content/attempt→job→asset_pages/object cleanup outbox→transcript/scenario/evaluation→context→auth 순서를 원자 DB단계+재시도 가능한 파일단계로 수행한다. FIN은 별도 승인된 detach/minimal retention이며 법정기간을 이 설계에서 단정하지 않는다. RESTRICT 의존성 실패는 완료 ACK를 막는다. 연구 삭제는 subject→outcome/application/course/transcript 순서, dataset/source 삭제는 batch FK를 포함해 별도 위상순서로 삭제한다. 물리 SQL의 RESTRICT는 이 순서 누락을 조용히 무시하지 않도록 둔다.

## 논리 중복을 만들지 않는 기준

학교 master는 새 테이블 대신 기존 NEIS API와 당시 code pair snapshot. 대학은 public.universities. 입시 학년도는 smallint 차원이며 사실 없는 연도 table을 만들지 않는다. 기존 subjects는 보존하고 공식 교육과정별 revision/alias bridge만 제안, HOLD15fe19c2 병합0. 개인/연구 course는 공통 CourseFacts schema를 사용하지만 ownership·수집근거가 달라 별도 물리table이다. 일반 평균은 RPC projection이며 metric_snapshot 무조건 신설0; admission_evaluations는 공식rule/model·입력revision 재현이 필요한 결과만 저장한다. 공용/개인 생성 결과는 scope가 다른 content_revisions를 공유하되 owner/권한을 섞지 않는다. point reservation은 usage_reservations와 ledger로 해결하며 별도 중복wallet DB를 만들지 않는다.

## 2028 중심 추가 계약

[2028 독립 설계](internal-lab-2028-design.md)의 프로필·공식 근거·조건 분기를 따른다. 모든 추가 컬럼은 각 표의 기존 RLS/revision/삭제 계약을 상속한다. recording_context/credit_policy/applicant_scope/coverage/comparison_contract는 API JSON Schema 및 2028 명세의 semantic invariant를 적용한다. replaces_course_key는 과거 snapshot의 stable key이므로 단일 row FK가 아니라 같은 owner/dataset 이력 그래프를 command에서 검증한다. 참조한 입력 revision은 evaluation manifest로 고정한다.

## Follow-up scenario storage — 2026-12-12

실행 SQL `supabase/candidates/internal_admissions_phase1/scenario.sql`은 기존 비활성 `public.internal_grade_scenarios` head를 재사용한다. 새로운 중복 scenario head DB는 만들지 않는다. 예상 밖 기존 행이 있으면 `SCENARIO_LEGACY_ROWS_REQUIRE_MAPPING`으로 중단하여 임의 재해석·삭제를 막는다.

- head: 기존 UUID PK/user FK/created_at/revision을 유지하고 `catalog_id UUID NOT NULL`(rule catalog FK), `deleted boolean NOT NULL DEFAULT false`를 추가한다. 활성 `(user_id,catalog_id)` partial UNIQUE와 catalog 인덱스. 기존 `assumptions` placeholder는 `{}`로 고정하며 계획 본문을 중복 저장하지 않는다.
- `internal_admissions_scenario_revisions`: `(id,revision)` PK, scenario/auth user CASCADE FK, `catalog_snapshot`, typed `payload`, `baseline_revisions` JSONB NOT NULL, 서버 `recorded_at timestamptz NOT NULL`. owner/id 인덱스. 수정은 새 revision INSERT이며 실제 성적 행/점수를 복제하거나 덮어쓰지 않는다.
- `internal_admissions_scenario_requests`: `(user_id,request_id)` PK, scenario/auth user CASCADE FK, SHA256 signature·operation save/remove·result_revision. 같은 요청의 결과를 고정하며 삭제 후 과거 payload를 복원하지 않는다.
- 모든 본인 조회는 RLS+계정 lifecycle, 클라이언트 직접 DML은 없음. SECURITY DEFINER RPC는 빈 search_path·명시 grant·서버 owner·CAS·동일 owner transaction 잠금을 사용한다. explicit 삭제/목표 대학 삭제는 계획 본문 이력을 지우고 tombstone을 남긴다. 탈퇴는 기존 auth cascade를 계승하며 Hosted deletion worker 검증은 미완료다.

장기 보존 검토7항목: 생성/정정 시각 분리, catalog·기준 성적 revision 유지, 확정 이력 append 및 명시 삭제, 기존 auth UUID 재사용, Decision과 Learning/실제 Outcome 분리, 본인 RLS·탈퇴·raw 개인정보 배제, 파생 환산 재계산. 연구 데이터 반입·새 수집 범위는 추가하지 않는다.


## 2026-12-12 공개 자료 구현 매핑

[실제 구축 결과](internal-lab-phase0-20261212.md#official-public-data--2026-12-12)의 public_data_mapping.json은 기존 master대학ID·캠퍼스·전형/공식통계 논리 계약과 구조화 artifact를 연결한다. 원문 파일은 기존 외부 SHA archive, 서비스의 공개 입결은 versioned JSON으로 읽으며 중복 운영 table을 신설하지 않았다. 원본/파생/운영 반입을 구분한다. 원문 대학·캠퍼스·모집단위·전형·입학연도와 공시 페이지연도/발표/개정/수집시점을 따로 보존한다.

`official_outcomes`는 공개집계지표9435개(개인 합격자 레코드 아님), 숫자8448/null987이다. 누락 사유 not_disclosed/unparsed를 유지하고 최초합격/최종등록자, 모집인원/충원순위/평균/50·70·90cut/환산점수·등급을 혼합하지 않는다. 수시·정시가 원문에서 확정되지 않은 행과 가천의 캠퍼스는 unknown. 2028모집1070건은 기관 제출 계획 집계이며 입결이 아니다. 대학 원문 대조 전 rule catalog로 승격하지 않는다. 원문 locator는 sourceSHA+PDF쪽/HTML표·행·열로 재현된다. 기존 개인/연구DB·학생ID는 전혀 반입하거나 변경하지 않았다.


## 2026-12-12 입시 확대 연결

원본공개입결과개인성적은분리유지,comparison_contract의population/grade_regime/rule_revision과PDFpage를DTO에보존한다. 캠퍼스null은확정identity가아니다. 일정은기존event/revision/preferences/day_targets를재사용한다. [구현·검증·미완료](internal-lab-phase0-20261212.md#admissions-expansion--2026-12-12).

## 문항 판과 출처 20261218

[공통 설계](internal-lab-system-spec.md#학원-교재-확장-20261218)를 위한 매핑이다. 운영 스키마 변경은 없다.

후보 SQL의 school_exam_registry.id가 시험을 식별한다. school_exam_versions의 registry_id와 upload_id, version, fingerprint로 원본 판을 찾는다. pages·analysis와 ai_allowed·privacy_checked를 활용한다. 철회 시 내용이 지워지는 필드이므로 문제은행에 원문을 복사해 우회하지 않는다. school_exam_jobs의 upload_id·lesson_id·options, questions·solutions는 현재 개인 작업 기준이다. 학생·업로드·옵션 중복 키만으로 복수 원천과 기관을 구별할 수 없다. 향후 영역·원천 판 목록·옵션·요청 식별자로 재시도를 구분한다.

| 논리 단위 | 보존할 값과 처리 |
|---|---|
| 식별과 계보 | 문항 ID와 판 ID, 원본 기출 또는 생성 응용 구분, 원본 시험 ID·판·쪽·번호·좌표계와 영역, 생성 시 입력 문항 판 및 수업 자료 목록, 수정 전 판 |
| 분류 | 교육과정과 교과·과목, 단원·핵심 개념, 유형, 난이도, 평가 요소. 원문·추정·확인 상태와 근거를 구분 |
| 내용 | 공통 지문 ID, 발문과 조건, 순서 있는 텍스트·수식·그래프·표 블록, 자산 참조와 해시, 선지 ID·표시 순서·내용, 배점 원문과 정확한 십진값 |
| 풀이 | 정답 선지 ID 또는 서술형 기준, 해설, 근거, 생성 모델·버전, 독립 풀이와 대조 결과, 검수 상태. 미확인은 비워 둔다. 학생 체크를 정답으로 채우지 않는다. |
| 사용 | 자료 출처와 권한 근거·범위·만료, 관리 주체와 접근 영역, 철회 상태. 개인 및 기관 문제은행은 검색 가능한 문항 판 참조와 순서만 관리 |

tool/essay_lab/school_content_v2.py의 SchoolQuestion은 id·number·source_id·subject·objective·passage_id·stem·choices·points·answer·explanation·evidence를 제공한다. 현행 검증기는 정수 1~10점과 정답·근거를 요구한다. 원문 추출 단계에서 소수 배점을 반올림하거나 정답을 만들어 통과시키지 않는다. 변환 가능한 검증 문항만 현행 생성 경로에 연결한다.

school_pdf_v2.py의 render_paper와 answers 분리, A4 지문·수식·표 배치를 재사용한다. 현재 승인 도식과 검수용 표기는 임의 그래프·기관 브랜딩을 지원하지 않는다. 발행 시 문항 판·순서·선지 배열·자산·서식 판을 고정하고 같은 목록에서 문제지와 해설지를 만든다. 편집·교체 시 영향받는 지문과 문항의 검증을 무효화하고 제시 답을 가린 독립 풀이와 대조를 다시 통과해야 발행한다. 순서만 바뀌면 번호와 해설 대응 및 쪽 나눔을 재검사한다.

## 기여 귀속 20261218

[일괄 등록 구상](internal-lab-system-spec.md#학원-콘텐츠-파트너-20261218)에 대한 논리 매핑이다. 공통 school_exam_registry와 school_exam_versions의 upload_id·registry_id·fingerprint 및 기존 기여 기록을 재사용한다. 기여 주체별 시험지 DB는 만들지 않는다.

- 제출 묶음과 개별 파일, 시험 ID와 판, 실제 등록 계정과 당시 기여 명의(학생·개인 강사·학원·교육기관)를 구별한다. 소속 강사의 기관 제출은 기관 한 곳에 귀속한다. 소속 변경으로 과거 기여를 재분류하지 않는다.
- 이전 판과 승인 판, 기여 종류와 대상 쪽·문항, 권한 근거, 접수·승인·철회 시점과 판정 사유를 연결한다. 시행 연도와 기여 시점을 구별한다. 개인 성적·학습 이력은 변경하지 않는다.
- 제출 재시도와 동일 개선분 재접수를 구별한다. 같은 시험의 동일 자료 또는 동일 보완분은 제출 경로와 무관하게 한 번만 인정한다. 후보 SQL의 reward 값 pending·test·void는 실제 지급 내역과 분리한다. 유사 중복 판별·보완본 병합과 기관 귀속은 향후 범위다.

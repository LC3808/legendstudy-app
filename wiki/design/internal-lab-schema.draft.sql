-- DESIGN ONLY / OWNER REVIEW REQUIRED / DO NOT APPLY. 2026-12-12.
BEGIN;
DO $$ BEGIN RAISE EXCEPTION 'DESIGN_ONLY_NOT_AUTHORIZED'; END $$;
CREATE SCHEMA lab_private;
REVOKE ALL ON SCHEMA lab_private FROM PUBLIC, anon, authenticated;

-- COMMON | 보상/가격/체험/권한/보관 정책의 승인된 버전 | RLS profile CAT
CREATE TABLE lab_private.policy_revisions (
  id uuid primary key default gen_random_uuid(),
  kind text not null,
  policy_key text not null,
  revision integer not null check(revision > 0),
  definition jsonb not null,
  approval_state text not null default 'draft',
  effective_from timestamptz,
  effective_until timestamptz,
  created_at timestamptz not null default now(),
  unique(kind,policy_key,revision),
  check(kind in ('reward','price','trial','entitlement','retention')),
  check(approval_state in ('draft','approved','retired')),
  check(approval_state <> 'approved' or effective_from is not null),
  check(effective_until is null or effective_until > effective_from)
);
CREATE INDEX policy_revisions_q0 ON lab_private.policy_revisions (kind,policy_key,effective_from);
ALTER TABLE lab_private.policy_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.policy_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.policy_revisions FROM PUBLIC, anon, authenticated;

-- COMMON | 역할·dataset/검수 범위의 최소권한; 기존 admin 자동승격 금지 | RLS profile OPS
CREATE TABLE lab_private.access_grants (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null,
  scope_id uuid,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  check(role in ('research_reader','research_importer','technical_reviewer','rights_reviewer','publisher','worker'))
);
CREATE INDEX access_grants_q0 ON lab_private.access_grants (user_id,role,scope_id,expires_at);
ALTER TABLE lab_private.access_grants ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.access_grants FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.access_grants FROM PUBLIC, anon, authenticated;

-- COMMON | 공식 근거·private 개인/연구 원본·공개 파생 파일의 불변 버전 | RLS profile CONTENT
CREATE TABLE lab_private.assets (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references auth.users(id) on delete cascade,
  research_dataset_id uuid,
  scope text not null,
  parent_asset_id uuid references lab_private.assets(id) on delete restrict,
  sha256 text not null check(sha256 ~ '^[0-9a-f]{64}$'),
  storage_key text unique,
  source_url text,
  mime text not null,
  byte_size bigint not null check(byte_size > 0),
  rights jsonb not null,
  state text not null default 'quarantined',
  created_at timestamptz not null default now(),
  check(scope in ('official','personal','research','public_derivative')),
  check(state in ('quarantined','verified','revoked','erase_pending')),
  check((scope='personal' and owner_id is not null and research_dataset_id is null) or (scope='research' and owner_id is null and research_dataset_id is not null) or (scope in ('official','public_derivative') and owner_id is null and research_dataset_id is null)),
  check(storage_key is not null or source_url is not null)
);
CREATE INDEX assets_q0 ON lab_private.assets (owner_id,created_at,id);
CREATE INDEX assets_q1 ON lab_private.assets (research_dataset_id,created_at,id);
CREATE INDEX assets_q2 ON lab_private.assets (parent_asset_id);
ALTER TABLE lab_private.assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.assets FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.assets FROM PUBLIC, anon, authenticated;

-- COMMON | 원본 페이지 순서·좌표계 및 렌더 변환 | RLS profile CONTENT
CREATE TABLE lab_private.asset_pages (
  id uuid primary key default gen_random_uuid(),
  asset_id uuid not null references lab_private.assets(id) on delete cascade,
  ordinal integer not null check(ordinal >= 1),
  width integer not null check(width > 0),
  height integer not null check(height > 0),
  transform jsonb not null,
  render_asset_id uuid references lab_private.assets(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(asset_id,ordinal)
);
CREATE INDEX asset_pages_q0 ON lab_private.asset_pages (asset_id,ordinal);
CREATE INDEX asset_pages_q1 ON lab_private.asset_pages (render_asset_id);
ALTER TABLE lab_private.asset_pages ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.asset_pages FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.asset_pages FROM PUBLIC, anon, authenticated;

-- D1 | 2015/2022/미래 교육과정의 공식 적용 조건 | RLS profile CAT
CREATE TABLE lab_private.curriculum_revisions (
  id uuid primary key default gen_random_uuid(),
  code text not null,
  revision integer not null check(revision > 0),
  applicability jsonb not null,
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  state text not null check(state in ('draft','verified','retired')),
  created_at timestamptz not null default now(),
  unique(code,revision)
);
CREATE INDEX curriculum_revisions_q0 ON lab_private.curriculum_revisions (code,state,revision);
CREATE INDEX curriculum_revisions_q1 ON lab_private.curriculum_revisions (source_asset_id);
ALTER TABLE lab_private.curriculum_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.curriculum_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.curriculum_revisions FROM PUBLIC, anon, authenticated;

-- D1 | 교육과정별 공식 과목·교과군; 기존 taxonomy와 별도 bridge | RLS profile CAT
CREATE TABLE lab_private.subject_revisions (
  id uuid primary key default gen_random_uuid(),
  curriculum_id uuid not null references lab_private.curriculum_revisions(id) on delete restrict,
  subject_key text not null,
  name text not null,
  group_code text not null,
  category text not null,
  legacy_subject_id uuid references public.subjects(id) on delete restrict,
  revision integer not null check(revision > 0),
  state text not null check(state in ('draft','verified','retired')),
  created_at timestamptz not null default now(),
  unique(curriculum_id,subject_key,revision),
  check(category in ('common','general','career','convergence','other'))
);
CREATE INDEX subject_revisions_q0 ON lab_private.subject_revisions (curriculum_id,group_code,state);
CREATE INDEX subject_revisions_q1 ON lab_private.subject_revisions (legacy_subject_id);
ALTER TABLE lab_private.subject_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.subject_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.subject_revisions FROM PUBLIC, anon, authenticated;

-- D1 | 별칭을 단일 과목으로 성급히 병합하지 않는 scoped 후보 | RLS profile CAT
CREATE TABLE lab_private.subject_aliases (
  id uuid primary key default gen_random_uuid(),
  subject_revision_id uuid not null references lab_private.subject_revisions(id) on delete restrict,
  alias_normalized text not null,
  scope_key text not null,
  verified boolean not null default false,
  created_at timestamptz not null default now(),
  unique(subject_revision_id,alias_normalized,scope_key)
);
CREATE INDEX subject_aliases_q0 ON lab_private.subject_aliases (alias_normalized,scope_key);
ALTER TABLE lab_private.subject_aliases ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.subject_aliases FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.subject_aliases FROM PUBLIC, anon, authenticated;

-- D2 | 평가체계의 허용필드·적용 조건·근거 | RLS profile CAT
CREATE TABLE lab_private.assessment_scheme_revisions (
  id uuid primary key default gen_random_uuid(),
  curriculum_id uuid not null references lab_private.curriculum_revisions(id) on delete restrict,
  scheme text not null check(scheme in ('rank9','rank5','achievement','pass','ungraded')),
  revision integer not null check(revision > 0),
  definition jsonb not null,
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  state text not null check(state in ('draft','verified','retired')),
  created_at timestamptz not null default now(),
  scheme_key text not null,
  effective_from date not null,
  effective_until date,
  credit_policy jsonb not null,
  unique(curriculum_id,scheme_key,revision),
  check(effective_until is null or effective_until > effective_from)
);
CREATE INDEX assessment_scheme_revisions_q0 ON lab_private.assessment_scheme_revisions (curriculum_id,scheme,state);
CREATE INDEX assessment_scheme_revisions_q1 ON lab_private.assessment_scheme_revisions (source_asset_id);
ALTER TABLE lab_private.assessment_scheme_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.assessment_scheme_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.assessment_scheme_revisions FROM PUBLIC, anon, authenticated;

-- D2 | 학생의 당시 학교·입학 cohort·학기 맥락 | RLS profile OWN
CREATE TABLE lab_private.academic_context_revisions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  context_key uuid not null,
  revision integer not null check(revision > 0),
  office_code text not null,
  school_code text not null,
  school_name_snapshot text not null,
  entry_year smallint not null check(entry_year between 1900 and 2200),
  academic_year smallint not null check(academic_year between 1900 and 2200),
  grade smallint not null check(grade between 1 and 3),
  semester smallint not null check(semester in (1,2)),
  curriculum_id uuid not null references lab_private.curriculum_revisions(id) on delete restrict,
  exception_basis jsonb,
  created_at timestamptz not null default now(),
  unique(user_id,context_key,revision),
  unique(id,user_id)
);
CREATE INDEX academic_context_revisions_q0 ON lab_private.academic_context_revisions (user_id,academic_year,semester,created_at,id);
CREATE INDEX academic_context_revisions_q1 ON lab_private.academic_context_revisions (curriculum_id);
ALTER TABLE lab_private.academic_context_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.academic_context_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.academic_context_revisions FROM PUBLIC, anon, authenticated;

-- D2 | 한 학생의 학기 성적표 stable container; source가 여러 장이어도 하나 | RLS profile OWN
CREATE TABLE lab_private.transcripts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  head_revision integer not null default 0 check(head_revision >= 0),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  unique(id,user_id)
);
CREATE INDEX transcripts_q0 ON lab_private.transcripts (user_id,created_at,id);
ALTER TABLE lab_private.transcripts ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.transcripts FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.transcripts FROM PUBLIC, anon, authenticated;

-- D2 | 사용자 확인 성적표 snapshot; OCR draft와 분리 | RLS profile OWN
CREATE TABLE lab_private.transcript_revisions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  transcript_id uuid not null,
  revision integer not null check(revision > 0),
  context_id uuid not null,
  source_asset_id uuid references lab_private.assets(id) on delete restrict,
  source_kind text not null check(source_kind in ('manual','photo','pdf')),
  verification text not null check(verification in ('self_reported','user_compared','externally_verified')),
  confirmed_at timestamptz not null,
  published_on date,
  created_at timestamptz not null default now(),
  unique(transcript_id,revision),
  unique(id,user_id),
  foreign key(transcript_id,user_id) references lab_private.transcripts(id,user_id) on delete cascade,
  foreign key(context_id,user_id) references lab_private.academic_context_revisions(id,user_id) on delete restrict
);
CREATE INDEX transcript_revisions_q0 ON lab_private.transcript_revisions (user_id,created_at,id);
CREATE INDEX transcript_revisions_q1 ON lab_private.transcript_revisions (source_asset_id);
CREATE INDEX transcript_revisions_q2 ON lab_private.transcript_revisions (context_id);
ALTER TABLE lab_private.transcript_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.transcript_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.transcript_revisions FROM PUBLIC, anon, authenticated;

-- D2 | 확정 성적표 안의 불변 과목 사실 | RLS profile OWN
CREATE TABLE lab_private.course_results (
  id uuid primary key default gen_random_uuid(),
  transcript_revision_id uuid not null references lab_private.transcript_revisions(id) on delete cascade,
  course_key uuid not null,
  subject_revision_id uuid references lab_private.subject_revisions(id) on delete restrict,
  subject_label text not null,
  subject_group_label text,
  category_label text,
  scheme_revision_id uuid not null references lab_private.assessment_scheme_revisions(id) on delete restrict,
  weight_kind text check(weight_kind in ('credits','units')),
  weight numeric(9,2) check(weight > 0),
  raw_score numeric(9,2) check(raw_score >= 0),
  maximum_score numeric(9,2) check(maximum_score > 0),
  rank_grade smallint check(rank_grade between 1 and 9),
  achievement text,
  course_mean numeric(9,2),
  standard_deviation numeric(9,2) check(standard_deviation >= 0),
  enrollment_count integer check(enrollment_count > 0),
  achievement_distribution jsonb,
  completion text not null check(completion in ('completed','not_taken','not_completed','retaken','substituted','unknown')),
  field_states jsonb not null,
  source_regions jsonb,
  created_at timestamptz not null default now(),
  recording_context jsonb not null,
  completion_mark text check(completion_mark in ('P','F','I')),
  earned_credits numeric(9,2) check(earned_credits >= 0),
  replaces_course_key uuid,
  unique(transcript_revision_id,course_key),
  check((weight is null) = (weight_kind is null)),
  check(maximum_score is null or raw_score is null or raw_score <= maximum_score),
  check(completion <> 'not_taken' or (rank_grade is null and raw_score is null and achievement is null)),
  check(completion <> 'not_taken' or (earned_credits is null and completion_mark is null))
);
CREATE INDEX course_results_q0 ON lab_private.course_results (transcript_revision_id,subject_revision_id);
CREATE INDEX course_results_q1 ON lab_private.course_results (subject_revision_id);
CREATE INDEX course_results_q2 ON lab_private.course_results (scheme_revision_id);
ALTER TABLE lab_private.course_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.course_results FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.course_results FROM PUBLIC, anon, authenticated;

-- D2 | 목표/가정값 별도 저장; actual 평균에서 제외 | RLS profile OWN
CREATE TABLE lab_private.grade_scenarios (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  base_transcript_revision_id uuid not null references lab_private.transcript_revisions(id) on delete cascade,
  revision integer not null check(revision > 0),
  assumptions jsonb not null,
  created_at timestamptz not null default now()
);
CREATE INDEX grade_scenarios_q0 ON lab_private.grade_scenarios (user_id,created_at,id);
CREATE INDEX grade_scenarios_q1 ON lab_private.grade_scenarios (base_transcript_revision_id);
ALTER TABLE lab_private.grade_scenarios ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.grade_scenarios FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.grade_scenarios FROM PUBLIC, anon, authenticated;

-- D1 | 대학·캠퍼스·연도별 모집단위 snapshot | RLS profile CAT
CREATE TABLE lab_private.admission_units (
  id uuid primary key default gen_random_uuid(),
  university_id uuid not null references public.universities(id) on delete restrict,
  campus_code text not null,
  admission_year smallint not null check(admission_year between 2000 and 2200),
  unit_code text not null,
  name text not null,
  revision integer not null check(revision > 0),
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(university_id,campus_code,admission_year,unit_code,revision)
);
CREATE INDEX admission_units_q0 ON lab_private.admission_units (university_id,admission_year,campus_code);
CREATE INDEX admission_units_q1 ON lab_private.admission_units (source_asset_id);
ALTER TABLE lab_private.admission_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.admission_units FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.admission_units FROM PUBLIC, anon, authenticated;

-- D3 | 모집단위별 전형 occurrence; 일반/농어촌/기회균형 분리 | RLS profile CAT
CREATE TABLE lab_private.admission_routes (
  id uuid primary key default gen_random_uuid(),
  unit_id uuid not null references lab_private.admission_units(id) on delete restrict,
  route_code text not null,
  route_name text not null,
  track text not null check(track in ('general','rural','opportunity','other')),
  round text not null,
  created_at timestamptz not null default now(),
  unique(unit_id,route_code,round)
);
CREATE INDEX admission_routes_q0 ON lab_private.admission_routes (unit_id,track);
ALTER TABLE lab_private.admission_routes ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.admission_routes FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.admission_routes FROM PUBLIC, anon, authenticated;

-- D3 | 공식 환산·자격·수능최저의 검증된 DSL | RLS profile CAT
CREATE TABLE lab_private.admission_rule_revisions (
  id uuid primary key default gen_random_uuid(),
  route_id uuid not null references lab_private.admission_routes(id) on delete restrict,
  revision integer not null check(revision > 0),
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  source_kind text not null check(source_kind in ('advance_notice','plan','final','correction')),
  source_locator jsonb not null,
  valid_from date not null,
  valid_until date,
  scheme_revision_id uuid not null references lab_private.assessment_scheme_revisions(id) on delete restrict,
  rule_ast jsonb not null,
  verification text not null check(verification in ('draft','verified','superseded','withdrawn')),
  created_at timestamptz not null default now(),
  applicant_scope jsonb not null,
  dsl_version text not null check(dsl_version in ('1','2')),
  coverage jsonb not null,
  supersedes_id uuid references lab_private.admission_rule_revisions(id) on delete restrict,
  published_on date not null,
  unique(route_id,revision),
  check(valid_until is null or valid_until > valid_from),
  check(supersedes_id is null or supersedes_id <> id)
);
CREATE INDEX admission_rule_revisions_q0 ON lab_private.admission_rule_revisions (route_id,verification,valid_from);
CREATE INDEX admission_rule_revisions_q1 ON lab_private.admission_rule_revisions (source_asset_id);
CREATE INDEX admission_rule_revisions_q2 ON lab_private.admission_rule_revisions (scheme_revision_id);
CREATE INDEX admission_rule_revisions_supersedes ON lab_private.admission_rule_revisions (supersedes_id);
ALTER TABLE lab_private.admission_rule_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.admission_rule_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.admission_rule_revisions FROM PUBLIC, anon, authenticated;

-- D3 | 공식 입결 집계; 연구 개인 outcome과 별개 | RLS profile CAT
CREATE TABLE lab_private.official_outcome_statistics (
  id uuid primary key default gen_random_uuid(),
  route_id uuid not null references lab_private.admission_routes(id) on delete restrict,
  rule_revision_id uuid references lab_private.admission_rule_revisions(id) on delete restrict,
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  metric_key text not null,
  value numeric(18,6),
  unit text not null,
  population jsonb not null,
  scheme_revision_id uuid references lab_private.assessment_scheme_revisions(id) on delete restrict,
  revision integer not null check(revision > 0),
  created_at timestamptz not null default now(),
  comparison_contract jsonb not null,
  unique(route_id,metric_key,revision)
);
CREATE INDEX official_outcome_statistics_q0 ON lab_private.official_outcome_statistics (route_id,metric_key);
CREATE INDEX official_outcome_statistics_q1 ON lab_private.official_outcome_statistics (rule_revision_id);
CREATE INDEX official_outcome_statistics_q2 ON lab_private.official_outcome_statistics (source_asset_id);
CREATE INDEX official_outcome_statistics_q3 ON lab_private.official_outcome_statistics (scheme_revision_id);
ALTER TABLE lab_private.official_outcome_statistics ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.official_outcome_statistics FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.official_outcome_statistics FROM PUBLIC, anon, authenticated;

-- D3 | 예측 모델 검증과 적용범위; 미승인 모델 서비스 OFF | RLS profile CAT
CREATE TABLE lab_private.prediction_model_revisions (
  id uuid primary key default gen_random_uuid(),
  model_key text not null,
  revision integer not null check(revision > 0),
  training_manifest_hash text not null,
  feature_contract jsonb not null,
  validation_report jsonb not null,
  allowed_population jsonb not null,
  approval text not null check(approval in ('draft','validated','approved','retired')),
  created_at timestamptz not null default now(),
  unique(model_key,revision)
);
CREATE INDEX prediction_model_revisions_q0 ON lab_private.prediction_model_revisions (model_key,approval);
ALTER TABLE lab_private.prediction_model_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.prediction_model_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.prediction_model_revisions FROM PUBLIC, anon, authenticated;

-- D3 | 환산 또는 예측의 불변 파생 결과, 입력 revision 고정 | RLS profile OWN
CREATE TABLE lab_private.admission_evaluations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  rule_revision_id uuid not null references lab_private.admission_rule_revisions(id) on delete restrict,
  model_revision_id uuid references lab_private.prediction_model_revisions(id) on delete restrict,
  kind text not null check(kind in ('conversion','conditions','comparison','prediction')),
  input_manifest jsonb not null,
  result jsonb not null,
  created_at timestamptz not null default now(),
  check((kind='prediction') = (model_revision_id is not null))
);
CREATE INDEX admission_evaluations_q0 ON lab_private.admission_evaluations (user_id,created_at,id);
CREATE INDEX admission_evaluations_q1 ON lab_private.admission_evaluations (rule_revision_id);
CREATE INDEX admission_evaluations_q2 ON lab_private.admission_evaluations (model_revision_id);
ALTER TABLE lab_private.admission_evaluations ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.admission_evaluations FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.admission_evaluations FROM PUBLIC, anon, authenticated;

-- D4 | 연구 목적·출처·허용범위·retention 계약 | RLS profile RES
CREATE TABLE lab_private.research_datasets (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  purpose text not null,
  provenance jsonb not null,
  retention_policy_id uuid not null references lab_private.policy_revisions(id) on delete restrict,
  status text not null check(status in ('hold','approved_for_import','withdrawn','erased')),
  created_at timestamptz not null default now()
);
CREATE INDEX research_datasets_q0 ON lab_private.research_datasets (status,created_at,id);
CREATE INDEX research_datasets_q1 ON lab_private.research_datasets (retention_policy_id);
ALTER TABLE lab_private.research_datasets ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_datasets FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_datasets FROM PUBLIC, anon, authenticated;

-- D4 | dataset 범위 안정적인 연구 ID; auth.users 연결 없음 | RLS profile RES
CREATE TABLE lab_private.research_subjects (
  id uuid primary key default gen_random_uuid(),
  dataset_id uuid not null references lab_private.research_datasets(id) on delete cascade,
  participant_key uuid not null,
  cohort smallint not null,
  office_code text not null,
  school_code text not null,
  created_at timestamptz not null default now(),
  unique(dataset_id,participant_key),
  unique(id,dataset_id)
);
CREATE INDEX research_subjects_q0 ON lab_private.research_subjects (dataset_id,cohort,id);
ALTER TABLE lab_private.research_subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_subjects FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_subjects FROM PUBLIC, anon, authenticated;

-- D4 | 합법성 승인 후 staging/검수/원자 promote; 현재 실행 금지 | RLS profile RES
CREATE TABLE lab_private.research_import_batches (
  id uuid primary key default gen_random_uuid(),
  dataset_id uuid not null references lab_private.research_datasets(id) on delete cascade,
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  manifest_hash text not null,
  schema_version text not null,
  status text not null check(status in ('staged','validated','reviewed','promoted','rejected','erased')),
  revision integer not null check(revision > 0),
  validation_report jsonb not null,
  created_at timestamptz not null default now(),
  unique(dataset_id,manifest_hash)
);
CREATE INDEX research_import_batches_q0 ON lab_private.research_import_batches (dataset_id,status,created_at,id);
CREATE INDEX research_import_batches_q1 ON lab_private.research_import_batches (source_asset_id);
ALTER TABLE lab_private.research_import_batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_import_batches FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_import_batches FROM PUBLIC, anon, authenticated;

-- D4 | 연구 학생의 학기별 불변 성적; 개인 성적과 분리 | RLS profile RES
CREATE TABLE lab_private.research_transcript_revisions (
  id uuid primary key default gen_random_uuid(),
  dataset_id uuid not null,
  subject_id uuid not null,
  batch_id uuid not null references lab_private.research_import_batches(id) on delete restrict,
  entry_year smallint check(entry_year between 1900 and 2200),
  academic_year smallint not null check(academic_year between 1900 and 2200),
  grade smallint not null check(grade between 1 and 3),
  semester smallint not null check(semester in (1,2)),
  office_code text not null,
  school_code text not null,
  curriculum_id uuid not null references lab_private.curriculum_revisions(id) on delete restrict,
  coverage text not null check(coverage in ('complete','partial','missing')),
  confirmed_at timestamptz not null,
  revision integer not null check(revision > 0),
  created_at timestamptz not null default now(),
  foreign key(subject_id,dataset_id) references lab_private.research_subjects(id,dataset_id) on delete cascade,
  unique(subject_id,academic_year,grade,semester,revision)
);
CREATE INDEX research_transcript_revisions_q0 ON lab_private.research_transcript_revisions (dataset_id,academic_year,semester,id);
CREATE INDEX research_transcript_revisions_q1 ON lab_private.research_transcript_revisions (batch_id);
CREATE INDEX research_transcript_revisions_q2 ON lab_private.research_transcript_revisions (curriculum_id);
ALTER TABLE lab_private.research_transcript_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_transcript_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_transcript_revisions FROM PUBLIC, anon, authenticated;

-- D4 | 공통 CourseFacts 구조 재사용, own DB와 물리 분리 | RLS profile RES
CREATE TABLE lab_private.research_course_results (
  id uuid primary key default gen_random_uuid(),
  transcript_revision_id uuid not null references lab_private.research_transcript_revisions(id) on delete cascade,
  course_key uuid not null,
  subject_revision_id uuid references lab_private.subject_revisions(id) on delete restrict,
  subject_label text not null,
  subject_group_label text,
  category_label text,
  scheme_revision_id uuid not null references lab_private.assessment_scheme_revisions(id) on delete restrict,
  weight_kind text check(weight_kind in ('credits','units')),
  weight numeric(9,2) check(weight > 0),
  raw_score numeric(9,2) check(raw_score >= 0),
  maximum_score numeric(9,2) check(maximum_score > 0),
  rank_grade smallint check(rank_grade between 1 and 9),
  achievement text,
  course_mean numeric(9,2),
  standard_deviation numeric(9,2) check(standard_deviation >= 0),
  enrollment_count integer check(enrollment_count > 0),
  achievement_distribution jsonb,
  completion text not null check(completion in ('completed','not_taken','not_completed','retaken','substituted','unknown')),
  field_states jsonb not null,
  source_regions jsonb,
  created_at timestamptz not null default now(),
  recording_context jsonb not null,
  completion_mark text check(completion_mark in ('P','F','I')),
  earned_credits numeric(9,2) check(earned_credits >= 0),
  replaces_course_key uuid,
  unique(transcript_revision_id,course_key),
  check((weight is null) = (weight_kind is null)),
  check(maximum_score is null or raw_score is null or raw_score <= maximum_score),
  check(completion <> 'not_taken' or (rank_grade is null and raw_score is null and achievement is null)),
  check(completion <> 'not_taken' or (earned_credits is null and completion_mark is null))
);
CREATE INDEX research_course_results_q0 ON lab_private.research_course_results (transcript_revision_id,subject_revision_id);
CREATE INDEX research_course_results_q1 ON lab_private.research_course_results (subject_revision_id);
CREATE INDEX research_course_results_q2 ON lab_private.research_course_results (scheme_revision_id);
ALTER TABLE lab_private.research_course_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_course_results FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_course_results FROM PUBLIC, anon, authenticated;

-- D4 | 연구 지원 occurrence; 실제 지원과 가상 희망 분리 | RLS profile RES
CREATE TABLE lab_private.research_applications (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references lab_private.research_subjects(id) on delete cascade,
  route_id uuid references lab_private.admission_routes(id) on delete restrict,
  route_snapshot jsonb not null,
  application_key text not null,
  eligibility text not null check(eligibility in ('eligible','ineligible','unknown')),
  applied_on date,
  created_at timestamptz not null default now(),
  unique(subject_id,application_key)
);
CREATE INDEX research_applications_q0 ON lab_private.research_applications (subject_id,created_at,id);
CREATE INDEX research_applications_q1 ON lab_private.research_applications (route_id);
ALTER TABLE lab_private.research_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_applications FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_applications FROM PUBLIC, anon, authenticated;

-- D4 | 최초합/추가합/불합/등록·철회의 시간순 사실과 정정 | RLS profile RES
CREATE TABLE lab_private.research_outcome_events (
  id uuid primary key default gen_random_uuid(),
  application_id uuid not null references lab_private.research_applications(id) on delete cascade,
  kind text not null check(kind in ('first_admit','waitlisted','additional_admit','rejected','registered','withdrawn','correction')),
  occurred_at timestamptz,
  supersedes_id uuid references lab_private.research_outcome_events(id) on delete restrict,
  source_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  payload jsonb not null,
  created_at timestamptz not null default now()
);
CREATE INDEX research_outcome_events_q0 ON lab_private.research_outcome_events (application_id,created_at,id);
CREATE INDEX research_outcome_events_q1 ON lab_private.research_outcome_events (supersedes_id);
CREATE INDEX research_outcome_events_q2 ON lab_private.research_outcome_events (source_asset_id);
ALTER TABLE lab_private.research_outcome_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.research_outcome_events FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.research_outcome_events FROM PUBLIC, anon, authenticated;

-- D5 | 학교/학기/과목/회차별 시험 ID; 수능 ID와 별개 | RLS profile CONTENT
CREATE TABLE lab_private.school_exam_occurrences (
  id uuid primary key default gen_random_uuid(),
  office_code text not null,
  school_code text not null,
  academic_year smallint not null check(academic_year between 2000 and 2200),
  grade smallint not null check(grade between 1 and 3),
  semester smallint not null check(semester in (1,2)),
  exam_type text not null check(exam_type in ('midterm','final','performance','other')),
  exam_name text not null,
  subject_revision_id uuid not null references lab_private.subject_revisions(id) on delete restrict,
  round text not null,
  exam_date date,
  created_at timestamptz not null default now(),
  unique(office_code,school_code,academic_year,grade,semester,exam_type,subject_revision_id,round)
);
CREATE INDEX school_exam_occurrences_q0 ON lab_private.school_exam_occurrences (office_code,school_code,academic_year,grade,semester,id);
CREATE INDEX school_exam_occurrences_q1 ON lab_private.school_exam_occurrences (subject_revision_id,academic_year,id);
ALTER TABLE lab_private.school_exam_occurrences ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.school_exam_occurrences FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.school_exam_occurrences FROM PUBLIC, anon, authenticated;

-- D5 | 시험별 문제지/정답/해설 묶음 revision | RLS profile CONTENT
CREATE TABLE lab_private.exam_source_revisions (
  id uuid primary key default gen_random_uuid(),
  exam_id uuid not null references lab_private.school_exam_occurrences(id) on delete restrict,
  contributor_id uuid references auth.users(id) on delete set null,
  revision integer not null check(revision > 0),
  state text not null check(state in ('uploading','quarantined','review_pending','approved','rejected','withdrawn')),
  metadata jsonb not null,
  created_at timestamptz not null default now(),
  unique(exam_id,revision)
);
CREATE INDEX exam_source_revisions_q0 ON lab_private.exam_source_revisions (contributor_id,created_at,id);
CREATE INDEX exam_source_revisions_q1 ON lab_private.exam_source_revisions (exam_id,state,revision);
ALTER TABLE lab_private.exam_source_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.exam_source_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.exam_source_revisions FROM PUBLIC, anon, authenticated;

-- D5 | 문제지·정답표·해설·페이지 구성의 연결 | RLS profile CONTENT
CREATE TABLE lab_private.exam_source_assets (
  id uuid primary key default gen_random_uuid(),
  source_revision_id uuid not null references lab_private.exam_source_revisions(id) on delete cascade,
  asset_id uuid not null references lab_private.assets(id) on delete restrict,
  role text not null check(role in ('question','answer','explanation')),
  ordinal integer not null check(ordinal >= 1),
  created_at timestamptz not null default now(),
  unique(source_revision_id,role,ordinal)
);
CREATE INDEX exam_source_assets_q0 ON lab_private.exam_source_assets (asset_id);
ALTER TABLE lab_private.exam_source_assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.exam_source_assets FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.exam_source_assets FROM PUBLIC, anon, authenticated;

-- D5/D6 | 문항·지문·정답·해설 block manifest 공통계층 | RLS profile CONTENT
CREATE TABLE lab_private.content_revisions (
  id uuid primary key default gen_random_uuid(),
  content_key uuid not null,
  revision integer not null check(revision > 0),
  owner_id uuid references auth.users(id) on delete cascade,
  scope text not null check(scope in ('public_pool','private')),
  access_class text not null check(access_class in ('free_original','premium_generated','private_owner')),
  kind text not null check(kind in ('question','passage','answer','explanation','material')),
  manifest jsonb not null,
  source_asset_id uuid references lab_private.assets(id) on delete restrict,
  job_id uuid,
  quality_state text not null check(quality_state in ('draft','checking','verified','rejected','revoked')),
  created_at timestamptz not null default now(),
  unique(content_key,revision),
  check((scope='private') = (owner_id is not null)),
  check((scope='private') = (access_class='private_owner'))
);
CREATE INDEX content_revisions_q0 ON lab_private.content_revisions (owner_id,created_at,id);
CREATE INDEX content_revisions_q1 ON lab_private.content_revisions (content_key,revision);
CREATE INDEX content_revisions_q2 ON lab_private.content_revisions (source_asset_id);
CREATE INDEX content_revisions_q3 ON lab_private.content_revisions (job_id);
ALTER TABLE lab_private.content_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.content_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.content_revisions FROM PUBLIC, anon, authenticated;

-- D5/D6 | 문항-공통지문-정답-해설 revision 그래프 | RLS profile CONTENT
CREATE TABLE lab_private.content_links (
  id uuid primary key default gen_random_uuid(),
  from_revision_id uuid not null references lab_private.content_revisions(id) on delete cascade,
  relation text not null check(relation in ('passage','answer','explanation','asset_dependency','derived_from')),
  to_revision_id uuid not null references lab_private.content_revisions(id) on delete restrict,
  ordinal integer not null check(ordinal >= 0),
  created_at timestamptz not null default now(),
  unique(from_revision_id,relation,ordinal),
  check(from_revision_id <> to_revision_id)
);
CREATE INDEX content_links_q0 ON lab_private.content_links (to_revision_id);
ALTER TABLE lab_private.content_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.content_links FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.content_links FROM PUBLIC, anon, authenticated;

-- D5 | 원본 시험 문항번호와 콘텐츠를 묶는 occurrence | RLS profile CONTENT
CREATE TABLE lab_private.exam_question_occurrences (
  id uuid primary key default gen_random_uuid(),
  source_revision_id uuid not null references lab_private.exam_source_revisions(id) on delete restrict,
  local_number text not null,
  variant text not null default '',
  question_revision_id uuid not null references lab_private.content_revisions(id) on delete restrict,
  regions jsonb not null,
  points numeric(9,2) check(points >= 0),
  created_at timestamptz not null default now(),
  unique(source_revision_id,local_number,variant)
);
CREATE INDEX exam_question_occurrences_q0 ON lab_private.exam_question_occurrences (question_revision_id);
ALTER TABLE lab_private.exam_question_occurrences ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.exam_question_occurrences FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.exam_question_occurrences FROM PUBLIC, anon, authenticated;

-- D5/D6 | 기술/정답/개인정보/권리의 독립 검수 기록 | RLS profile CONTENT
CREATE TABLE lab_private.review_events (
  id uuid primary key default gen_random_uuid(),
  source_revision_id uuid references lab_private.exam_source_revisions(id) on delete cascade,
  content_revision_id uuid references lab_private.content_revisions(id) on delete cascade,
  reviewer_id uuid references auth.users(id) on delete set null,
  kind text not null check(kind in ('technical','answer','privacy','rights','publication')),
  verdict text not null check(verdict in ('approved','rejected','needs_fix','revoked')),
  evidence jsonb not null,
  created_at timestamptz not null default now(),
  check(num_nonnulls(source_revision_id,content_revision_id)=1)
);
CREATE INDEX review_events_q0 ON lab_private.review_events (source_revision_id,kind,created_at,id);
CREATE INDEX review_events_q1 ON lab_private.review_events (content_revision_id,kind,created_at,id);
CREATE INDEX review_events_q2 ON lab_private.review_events (reviewer_id);
ALTER TABLE lab_private.review_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.review_events FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.review_events FROM PUBLIC, anon, authenticated;

-- D5 | 무료 공개 가능한 redacted revision pointer; 권리검수 후만 | RLS profile CONTENT
CREATE TABLE lab_private.publication_revisions (
  id uuid primary key default gen_random_uuid(),
  source_revision_id uuid not null references lab_private.exam_source_revisions(id) on delete restrict,
  public_asset_id uuid not null references lab_private.assets(id) on delete restrict,
  revision integer not null check(revision > 0),
  state text not null check(state in ('draft','published','withdrawn')),
  rights_review_id uuid not null references lab_private.review_events(id) on delete restrict,
  privacy_review_id uuid not null references lab_private.review_events(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(source_revision_id,revision)
);
CREATE INDEX publication_revisions_q0 ON lab_private.publication_revisions (state,created_at,id);
CREATE INDEX publication_revisions_q1 ON lab_private.publication_revisions (public_asset_id);
CREATE INDEX publication_revisions_q2 ON lab_private.publication_revisions (rights_review_id);
CREATE INDEX publication_revisions_q3 ON lab_private.publication_revisions (privacy_review_id);
ALTER TABLE lab_private.publication_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.publication_revisions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.publication_revisions FROM PUBLIC, anon, authenticated;

-- D6 | 작업 queue 단일 권위; 추출/생성/검산 종류별 handler | RLS profile JOB
CREATE TABLE lab_private.jobs (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references auth.users(id) on delete cascade,
  kind text not null check(kind in ('transcript_ocr','exam_extract','generate_public','generate_private','validate','erase')),
  scope text not null check(scope in ('private','public_pool','research')),
  research_dataset_id uuid references lab_private.research_datasets(id) on delete cascade,
  request_key uuid not null,
  input_hash text not null,
  spec jsonb not null,
  state text not null check(state in ('queued','leased','running','retry_wait','provider_unknown','review_pending','succeeded','failed','cancelled')),
  version integer not null default 1,
  lease_token uuid,
  lease_until timestamptz,
  attempt_count integer not null default 0 check(attempt_count >= 0),
  next_attempt_at timestamptz not null default now(),
  budget_micro_usd bigint not null check(budget_micro_usd >= 0),
  created_at timestamptz not null default now(),
  unique(request_key),
  check((scope='private' and owner_id is not null and research_dataset_id is null) or (scope='research' and owner_id is null and research_dataset_id is not null) or (scope='public_pool' and owner_id is null and research_dataset_id is null))
);
CREATE INDEX jobs_q0 ON lab_private.jobs (state,next_attempt_at,id);
CREATE INDEX jobs_q1 ON lab_private.jobs (owner_id,created_at,id);
CREATE INDEX jobs_q2 ON lab_private.jobs (research_dataset_id);
ALTER TABLE lab_private.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.jobs FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.jobs FROM PUBLIC, anon, authenticated;

-- D6 | job 입력 exact source/content revision 연결 | RLS profile JOB
CREATE TABLE lab_private.job_inputs (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references lab_private.jobs(id) on delete cascade,
  asset_id uuid references lab_private.assets(id) on delete restrict,
  content_revision_id uuid references lab_private.content_revisions(id) on delete restrict,
  ordinal integer not null check(ordinal >= 0),
  created_at timestamptz not null default now(),
  check(num_nonnulls(asset_id,content_revision_id)=1),
  unique(job_id,ordinal)
);
CREATE INDEX job_inputs_q0 ON lab_private.job_inputs (asset_id);
CREATE INDEX job_inputs_q1 ON lab_private.job_inputs (content_revision_id);
ALTER TABLE lab_private.job_inputs ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.job_inputs FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.job_inputs FROM PUBLIC, anon, authenticated;

-- D6 | provider request와 실제 사용량/불명 결제/실패 이력 | RLS profile JOB
CREATE TABLE lab_private.job_attempts (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references lab_private.jobs(id) on delete cascade,
  attempt integer not null check(attempt > 0),
  lease_token uuid not null,
  provider_request_id text,
  model_revision text not null,
  prompt_revision text not null,
  checker_revision text not null,
  state text not null check(state in ('started','known_success','known_failure','unknown')),
  input_tokens bigint check(input_tokens >= 0),
  output_tokens bigint check(output_tokens >= 0),
  cost_micro_usd bigint check(cost_micro_usd >= 0),
  cost_basis text check(cost_basis in ('provider_reported','estimated')),
  created_at timestamptz not null default now(),
  unique(job_id,attempt)
);
CREATE INDEX job_attempts_q0 ON lab_private.job_attempts (job_id,created_at,id);
CREATE INDEX job_attempts_q1 ON lab_private.job_attempts (state,created_at,id);
ALTER TABLE lab_private.job_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.job_attempts FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.job_attempts FROM PUBLIC, anon, authenticated;

-- D6 | 내신 콘텐츠 학습 occurrence; 기존 수능 점수 불변 | RLS profile OWN
CREATE TABLE lab_private.practice_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  question_revision_id uuid not null references lab_private.content_revisions(id) on delete restrict,
  answer_revision_id uuid not null references lab_private.content_revisions(id) on delete restrict,
  request_key uuid not null,
  state text not null check(state in ('started','submitted','cancelled')),
  response jsonb,
  result jsonb,
  submitted_at timestamptz,
  created_at timestamptz not null default now(),
  unique(user_id,request_key)
);
CREATE INDEX practice_attempts_q0 ON lab_private.practice_attempts (user_id,created_at,id);
CREATE INDEX practice_attempts_q1 ON lab_private.practice_attempts (question_revision_id);
CREATE INDEX practice_attempts_q2 ON lab_private.practice_attempts (answer_revision_id);
ALTER TABLE lab_private.practice_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.practice_attempts FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.practice_attempts FROM PUBLIC, anon, authenticated;

-- D7 | 기여포인트 projection; 논술 Credit와 완전 분리 | RLS profile FIN
CREATE TABLE lab_private.point_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references auth.users(id) on delete set null,
  balance bigint not null default 0 check(balance >= 0),
  reserved bigint not null default 0 check(reserved >= 0),
  version integer not null default 1,
  created_at timestamptz not null default now(),
  check(reserved <= balance)
);
ALTER TABLE lab_private.point_accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.point_accounts FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.point_accounts FROM PUBLIC, anon, authenticated;

-- D7 | append-only 적립/예약/사용/해제/반대거래 | RLS profile FIN
CREATE TABLE lab_private.point_ledger (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references lab_private.point_accounts(id) on delete restrict,
  kind text not null check(kind in ('earn','reserve','commit','release','reverse','expire')),
  balance_delta bigint not null,
  reserved_delta bigint not null,
  idempotency_key text not null,
  reversal_of uuid references lab_private.point_ledger(id) on delete restrict,
  policy_id uuid not null references lab_private.policy_revisions(id) on delete restrict,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  unique(account_id,idempotency_key),
  check(balance_delta <> 0 or reserved_delta <> 0)
);
CREATE INDEX point_ledger_q0 ON lab_private.point_ledger (account_id,created_at,id);
CREATE INDEX point_ledger_q1 ON lab_private.point_ledger (reversal_of);
CREATE INDEX point_ledger_q2 ON lab_private.point_ledger (policy_id);
ALTER TABLE lab_private.point_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.point_ledger FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.point_ledger FROM PUBLIC, anon, authenticated;

-- D7 | 사용·예약·회수를 earn lot에 배분; 만료 이중사용 방지 | RLS profile FIN
CREATE TABLE lab_private.point_allocations (
  id uuid primary key default gen_random_uuid(),
  debit_entry_id uuid not null references lab_private.point_ledger(id) on delete restrict,
  credit_entry_id uuid not null references lab_private.point_ledger(id) on delete restrict,
  amount bigint not null check(amount > 0),
  created_at timestamptz not null default now(),
  unique(debit_entry_id,credit_entry_id),
  check(debit_entry_id <> credit_entry_id)
);
CREATE INDEX point_allocations_q0 ON lab_private.point_allocations (credit_entry_id);
ALTER TABLE lab_private.point_allocations ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.point_allocations FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.point_allocations FROM PUBLIC, anon, authenticated;

-- D7 | 유효한 자료 기여의 가치delta와 보상 중복방지 | RLS profile FIN
CREATE TABLE lab_private.contribution_awards (
  id uuid primary key default gen_random_uuid(),
  source_revision_id uuid not null references lab_private.exam_source_revisions(id) on delete restrict,
  account_id uuid not null references lab_private.point_accounts(id) on delete restrict,
  value_delta_key text not null,
  policy_id uuid not null references lab_private.policy_revisions(id) on delete restrict,
  earn_entry_id uuid unique references lab_private.point_ledger(id) on delete restrict,
  status text not null check(status in ('eligible','awarded','reversed','disputed')),
  created_at timestamptz not null default now(),
  unique(value_delta_key)
);
CREATE INDEX contribution_awards_q0 ON lab_private.contribution_awards (account_id,created_at,id);
CREATE INDEX contribution_awards_q1 ON lab_private.contribution_awards (source_revision_id);
CREATE INDEX contribution_awards_q2 ON lab_private.contribution_awards (policy_id);
ALTER TABLE lab_private.contribution_awards ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.contribution_awards FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.contribution_awards FROM PUBLIC, anon, authenticated;

-- D7 | 수능/내신 공통 서버권한; 첨삭 Credit 차감과 별개 | RLS profile FIN
CREATE TABLE lab_private.entitlement_grants (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  feature text not null,
  subject_scope uuid,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  source_kind text not null check(source_kind in ('subscription','point_pass','admin_adjustment')),
  source_reference text not null,
  policy_id uuid not null references lab_private.policy_revisions(id) on delete restrict,
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  unique(source_kind,source_reference,feature),
  check(ends_at > starts_at)
);
CREATE INDEX entitlement_grants_q0 ON lab_private.entitlement_grants (user_id,feature,starts_at,ends_at);
CREATE INDEX entitlement_grants_q1 ON lab_private.entitlement_grants (policy_id);
ALTER TABLE lab_private.entitlement_grants ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.entitlement_grants FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.entitlement_grants FROM PUBLIC, anon, authenticated;

-- D7 | APP/WEB 과목별 생애1회 체험; policy버전으로 초기화 금지 | RLS profile FIN
CREATE TABLE lab_private.trial_claims (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  trial_subject_key text not null,
  state text not null check(state in ('available','reserved','consumed')),
  request_key uuid,
  lease_until timestamptz,
  policy_id uuid not null references lab_private.policy_revisions(id) on delete restrict,
  created_at timestamptz not null default now(),
  unique(user_id,trial_subject_key)
);
CREATE INDEX trial_claims_q0 ON lab_private.trial_claims (user_id,state);
CREATE INDEX trial_claims_q1 ON lab_private.trial_claims (policy_id);
ALTER TABLE lab_private.trial_claims ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.trial_claims FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.trial_claims FROM PUBLIC, anon, authenticated;

-- D7 | 명시적 견적동의·권한예약·작업 결산의 원자 경계 | RLS profile FIN
CREATE TABLE lab_private.usage_reservations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  request_key uuid not null,
  job_id uuid unique references lab_private.jobs(id) on delete restrict,
  feature text not null,
  funding text not null check(funding in ('free','trial','subscription','points')),
  trial_claim_id uuid references lab_private.trial_claims(id) on delete restrict,
  entitlement_id uuid references lab_private.entitlement_grants(id) on delete restrict,
  point_reserve_id uuid references lab_private.point_ledger(id) on delete restrict,
  policy_id uuid not null references lab_private.policy_revisions(id) on delete restrict,
  quote_hash text not null,
  expires_at timestamptz not null,
  state text not null check(state in ('reserved','committed','released','expired')),
  created_at timestamptz not null default now(),
  unique(user_id,request_key),
  check((funding='free' and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=0) or (funding='trial' and trial_claim_id is not null and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=1) or (funding='subscription' and entitlement_id is not null and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=1) or (funding='points' and point_reserve_id is not null and num_nonnulls(trial_claim_id,entitlement_id,point_reserve_id)=1))
);
CREATE INDEX usage_reservations_q0 ON lab_private.usage_reservations (user_id,state,created_at,id);
CREATE INDEX usage_reservations_q1 ON lab_private.usage_reservations (trial_claim_id);
CREATE INDEX usage_reservations_q2 ON lab_private.usage_reservations (entitlement_id);
CREATE INDEX usage_reservations_q3 ON lab_private.usage_reservations (point_reserve_id);
CREATE INDEX usage_reservations_q4 ON lab_private.usage_reservations (policy_id);
ALTER TABLE lab_private.usage_reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.usage_reservations FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.usage_reservations FROM PUBLIC, anon, authenticated;

-- D7 | 검증된 스토어 구독 사건; 기존 첨삭권 orders에 억지기록 금지 | RLS profile FIN
CREATE TABLE lab_private.subscription_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  provider text not null,
  provider_event_key text not null,
  original_transaction_key text not null,
  event_type text not null,
  occurred_at timestamptz not null,
  verified_payload jsonb not null,
  created_at timestamptz not null default now(),
  unique(provider,provider_event_key)
);
CREATE INDEX subscription_events_q0 ON lab_private.subscription_events (provider,original_transaction_key,occurred_at);
CREATE INDEX subscription_events_q1 ON lab_private.subscription_events (user_id);
ALTER TABLE lab_private.subscription_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.subscription_events FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.subscription_events FROM PUBLIC, anon, authenticated;

-- COMMON | mutation별 멱등성/삭제재시도 억제; 원문 payload 저장금지 | RLS profile OPS
CREATE TABLE lab_private.request_receipts (
  id uuid primary key default gen_random_uuid(),
  actor_key text not null,
  operation text not null,
  request_key uuid not null,
  input_hash text not null,
  result_ref jsonb not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique(actor_key,operation,request_key)
);
CREATE INDEX request_receipts_q0 ON lab_private.request_receipts (expires_at);
ALTER TABLE lab_private.request_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.request_receipts FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.request_receipts FROM PUBLIC, anon, authenticated;

-- COMMON | DB commit 이후 파일삭제·알림·보상 전달; 중복 소비 허용 | RLS profile OPS
CREATE TABLE lab_private.outbox_events (
  id uuid primary key default gen_random_uuid(),
  event_key text not null unique,
  kind text not null,
  aggregate_ref jsonb not null,
  state text not null check(state in ('pending','leased','delivered','dead')),
  lease_token uuid,
  lease_until timestamptz,
  attempts integer not null default 0 check(attempts >= 0),
  available_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
CREATE INDEX outbox_events_q0 ON lab_private.outbox_events (state,available_at,id);
ALTER TABLE lab_private.outbox_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.outbox_events FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.outbox_events FROM PUBLIC, anon, authenticated;

-- D5 | 미확정 학교/과목도 담는 private 업로드 staging; occurrence 생성과 분리 | RLS profile OWN
CREATE TABLE lab_private.upload_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  request_key uuid not null,
  metadata jsonb not null,
  state text not null check(state in ('receiving','quarantined','mapped','rejected','withdrawn','expired')),
  source_revision_id uuid references lab_private.exam_source_revisions(id) on delete restrict,
  expires_at timestamptz not null,
  revision integer not null check(revision > 0),
  created_at timestamptz not null default now(),
  unique(user_id,request_key)
);
CREATE INDEX upload_sessions_q0 ON lab_private.upload_sessions (user_id,created_at,id);
CREATE INDEX upload_sessions_q1 ON lab_private.upload_sessions (state,expires_at);
CREATE INDEX upload_sessions_q2 ON lab_private.upload_sessions (source_revision_id);
ALTER TABLE lab_private.upload_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.upload_sessions FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.upload_sessions FROM PUBLIC, anon, authenticated;

-- D5 | 파일순서/자료역할/원본 asset FK; JSON만으로 고아원본 생성 방지 | RLS profile OWN
CREATE TABLE lab_private.upload_items (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references lab_private.upload_sessions(id) on delete cascade,
  asset_id uuid not null references lab_private.assets(id) on delete restrict,
  role text not null check(role in ('question','answer','explanation','personal_material','transcript')),
  ordinal integer not null check(ordinal >= 1),
  page_selection jsonb not null,
  created_at timestamptz not null default now(),
  unique(session_id,ordinal),
  unique(session_id,asset_id)
);
CREATE INDEX upload_items_q0 ON lab_private.upload_items (asset_id);
ALTER TABLE lab_private.upload_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE lab_private.upload_items FORCE ROW LEVEL SECURITY;
REVOKE ALL ON lab_private.upload_items FROM PUBLIC, anon, authenticated;

ALTER TABLE lab_private.assets ADD FOREIGN KEY(research_dataset_id) REFERENCES lab_private.research_datasets(id) ON DELETE CASCADE;
ALTER TABLE lab_private.content_revisions ADD FOREIGN KEY(job_id) REFERENCES lab_private.jobs(id) ON DELETE RESTRICT;
ROLLBACK;

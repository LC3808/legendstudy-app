-- Synthetic source table shapes only; no hosted queries or copied student rows.
alter table auth.users add column allowed boolean not null default true;
create schema account_private;
create function account_private.allowed(u uuid) returns boolean language sql stable security definer set search_path='' as $$select coalesce((select allowed from auth.users where id=u),false)$$;
create or replace function public.account_service_allowed() returns boolean language sql stable security definer set search_path='' as $$select account_private.allowed(auth.uid())$$;
create table public.study_sessions (
 id uuid primary key,user_id uuid not null references auth.users on delete cascade,
 mode text not null default 'study',subject text,
 started_at timestamptz not null,ended_at timestamptz not null,active_segments jsonb not null,
 created_at timestamptz not null default now(),include_in_study_total boolean not null default true
);
create index study_sessions_owner_started_idx on public.study_sessions(user_id,started_at);
create table public.mock_exam_result_snapshots (
 attempt_id uuid primary key,user_id uuid not null references auth.users on delete cascade,
 subject_id uuid,subject_label text not null,grade_level smallint,grade_best smallint,grade_worst smallint,
 grade_kind text,grade_basis jsonb,input_method text,attempt_number integer,metadata_origin text,
 exam_date date,submitted_at timestamptz,captured_at timestamptz
);
alter table public.study_sessions enable row level security;
alter table public.mock_exam_result_snapshots enable row level security;

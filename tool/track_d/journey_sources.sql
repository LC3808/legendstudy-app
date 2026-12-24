-- For journey_fixture.py only. External source tables are minimal synthetic contracts.
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only'; end if;
end$$;
create schema admissions_private;
create table admissions_private.track_c_review_20261223(
 kind text not null,university_id uuid not null,payload jsonb not null,public_release boolean default false,
 fingerprint text not null,primary key(kind,university_id,fingerprint));
create table public.universities(id uuid primary key,name text,is_active boolean);
create table public.admission_units(id uuid primary key,university_id uuid,campus_id uuid,year int,name text,is_active boolean);
create table public.admission_tracks(id uuid primary key,unit_id uuid,name text,is_active boolean);
create table public.admission_campuses(id uuid primary key,university_id uuid,name text);
create schema account_private;
create function account_private.lock_subject(uuid) returns void language sql as $$select 1$$;
create table public.internal_grade_records(user_id uuid,id uuid primary key,revision int,deleted boolean default false);
create table public.internal_grade_revisions(user_id uuid,id uuid,revision int,context jsonb,"values" jsonb,recorded_at timestamptz default clock_timestamp(),primary key(id,revision));
create table public.manual_mock_scores(user_id uuid,id uuid,revision int,exam_id uuid,subject_label text,
 student_grade int,system_grade int,system_grade_worst int,grade_kind text,submitted_at timestamptz,year int);
create function public.list_own_mock_results(p_limit int default 20,p_before_at timestamptz default null,p_before_id uuid default null,
 p_year int default null,p_grade_level int default null,p_subject_id uuid default null,p_attempt_id uuid default null)
 returns jsonb language sql as $$select '[]'::jsonb$$;

alter table public.admission_campuses add unique(university_id,id);
create table public.mock_exam_result_snapshots(user_id uuid,attempt_id uuid,exam_id uuid,subject_label text,submitted_at timestamptz,actual_grade int,grade_best int,grade_worst int,grade_kind text);

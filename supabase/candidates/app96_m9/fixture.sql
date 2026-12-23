-- Synthetic fixture only, executed by verify.py on an isolated socket.
do $$begin
 if session_user <> 'localqa' or inet_server_addr() is not null
    or current_setting('listen_addresses') <> '' then
   raise exception 'Disposable local cluster required';
 end if;
end$$;
create role authenticated;
create role anon;
create schema auth;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql as $$select current_setting('qa.owner')::uuid$$;
create function public.account_service_allowed() returns boolean language sql as $$select current_setting('qa.allowed')::boolean$$;
create table public.account_deletion_requests(subject_id uuid, phase text);
create table public.exam_questions(question_id uuid primary key,answer_key_version_id uuid,question_number int,points numeric,accepted_answers smallint[],answer_type text,all_credit boolean);
create table public.mock_exam_scoring_availability_v4(answer_key_version_id uuid,exam_subject_id uuid,paper_variant text,availability text);
create table public.exam_subjects(id uuid,content_item_id uuid,is_active boolean);
create table public.content_items(id uuid primary key,slug text,title text,is_active boolean);
create table public.resources(id uuid,content_item_id uuid,exam_subject_id uuid,is_active boolean,resource_type text);
create table public.mock_exam_attempts(id uuid primary key,user_id uuid,exam_subject_id uuid,submitted_at timestamptz,answer_key_version_id uuid,question_count int);
create table public.mock_exam_answers(attempt_id uuid,question_id uuid,submitted_answer int,is_correct boolean,points_snapshot numeric,awarded_points numeric);

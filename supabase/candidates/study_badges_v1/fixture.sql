-- ISOLATED TEST DATABASE ONLY. No production credentials.
do $$begin if not exists(select 1 from pg_roles where rolname='anon')then create role anon nologin;end if;end$$;
do $$begin if not exists(select 1 from pg_roles where rolname='authenticated')then create role authenticated nologin;end if;end$$;
do $$begin if not exists(select 1 from pg_roles where rolname='service_role')then create role service_role nologin;end if;end$$;
create schema auth;
create table auth.users(id uuid primary key);
create function auth.uid()returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
create schema account_private;
create table account_private.blocked(id uuid primary key);
create function account_private.allowed(p_user uuid)returns boolean language sql stable as $$select exists(select 1 from auth.users where id=p_user)and not exists(select 1 from account_private.blocked where id=p_user)$$;
create table public.study_sessions(id uuid primary key,user_id uuid not null references auth.users,mode text default 'study',started_at timestamptz not null,ended_at timestamptz,active_segments jsonb not null,duration_seconds integer,include_in_study_total boolean default true);
create index study_owner_start on public.study_sessions(user_id,started_at);
create table public.credit_accounts(id uuid primary key,user_id uuid unique references auth.users);
create schema essay_exam_private;
create table essay_exam_private.runs(id uuid primary key,account_id uuid not null references public.credit_accounts,exam_id uuid not null,parent_id uuid,state text not null,result jsonb,created_at timestamptz not null,completed_at timestamptz);
create index essay_owner_completed on essay_exam_private.runs(account_id,completed_at);

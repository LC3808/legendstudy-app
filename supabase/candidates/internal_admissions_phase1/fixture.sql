-- Local SYNTHETIC dependencies only. Never run this file on production.
-- Run after internal_grades_phase1 fixture.sql.
create table public.universities(id uuid primary key,name text not null);
insert into public.universities values('9076637b-d827-5bb6-8e4e-954bd2a05805','연세대학교'),('ffad67a6-107f-47b7-a1cb-ab61687ffb9f','중앙대학교'),('77fe30b2-f693-4612-a6d3-50e8be5c8f6c','건국대학교'),('a9e38cdc-9593-4c60-b8a6-698133f48518','가천대학교'),('bdae801b-e46e-449f-9211-0a440f8eb78d','단국대학교');
create table public.student_target_universities (
 id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,
 university_id uuid not null references public.universities(id),admission_year smallint,admission_type text,intended_division text,priority smallint,
 status text not null default 'interested',source text not null,created_at timestamptz not null default now(),updated_at timestamptz not null default now()
);
-- Actual existing application identity is richer than university alone.
create unique index student_target_division_identity on public.student_target_universities(user_id,university_id,admission_year,(lower(btrim(coalesce(intended_division,''))))) nulls not distinct;
alter table public.student_target_universities enable row level security;
create policy own on public.student_target_universities for all to authenticated using(user_id=auth.uid() and public.account_service_allowed()) with check(user_id=auth.uid() and public.account_service_allowed());
grant select,insert,update,delete on public.student_target_universities to authenticated;

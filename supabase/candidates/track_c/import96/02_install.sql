-- After separate production authorization only. All checks repeat atomically.
-- 53,357 cells in private review. Only 53 verified groups (201 annual
-- projections) become queryable through the existing QA-only contract.
-- Conditional allocations and unverified campuses must remain private.
-- Check SHA256SUMS before using psql -X -f 02_install.sql in a fresh session.
\ir start.sql
\ir check.sql
create table admissions_private.track_c_review_20261223(
 kind text not null, university_id uuid not null references public.universities(id),
 payload jsonb not null, public_release boolean not null default false check(not public_release),
 fingerprint text not null, primary key(kind,university_id,fingerprint)
);
revoke all on admissions_private.track_c_review_20261223 from public,anon,authenticated,service_role;
alter table admissions_private.track_c_review_20261223 enable row level security;
insert into admissions_private.track_c_review_20261223(kind,university_id,payload,fingerprint)
 select kind,university_id,payload,fingerprint from tmp_review96;
insert into public.admission_campuses(id,university_id,name)
 select distinct campus_id,university_id,campus from tmp_annual96;
insert into public.admission_units(id,university_id,campus_id,campus_state,year,name,history_group)
 select id,university_id,campus_id,'verified',year,name,history_group from tmp_annual96;
insert into public.admissions_history(id,unit_id,year,dto)
 select history_id,id,year,dto from tmp_annual96;
\ir verify.sql
commit;

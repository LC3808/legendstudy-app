-- Read-only metadata and public university IDs only.
-- Read-only catalogue checks. No student/auth rows are read.
do $$
begin
 if to_regnamespace('internal_lab_release') is not null then raise exception 'RELEASE_ALREADY_INSTALLED_USE_POSTFLIGHT'; end if;
 if exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and (c.relname like 'internal_grade_%' or c.relname like 'internal_admissions_%' or c.relname like 'school_exam_%' or c.relname='internal_assessment_scheme_revisions')) then raise exception 'UNEXPECTED_EXISTING_LAB_SCHEMA'; end if;
 if to_regprocedure('public.account_service_allowed()') is null or to_regprocedure('account_private.allowed(uuid)') is null or to_regprocedure('account_private.lock_subject(uuid)') is null or to_regprocedure('account_private.personal_write_gate()') is null then raise exception 'ACCOUNT_LIFECYCLE_DEPENDENCY_MISSING'; end if;
 if to_regclass('public.student_target_universities') is null or to_regclass('public.universities') is null or to_regclass('auth.users') is null or to_regclass('storage.objects') is null then raise exception 'EXISTING_DEPENDENCY_MISSING'; end if;
 if not exists(select 1 from pg_roles where rolname='anon') or not exists(select 1 from pg_roles where rolname='authenticated') then raise exception 'SUPABASE_ROLES_MISSING'; end if;
 if exists(select 1 from storage.buckets where id in ('school-exam-private','school-exam-public')) then raise exception 'SCHOOL_BUCKET_COLLISION'; end if;
 if not (select relrowsecurity from pg_class where oid='storage.objects'::regclass) then raise exception 'STORAGE_RLS_DISABLED'; end if;
 if not (select relrowsecurity from pg_class where oid='public.student_target_universities'::regclass) then raise exception 'TARGET_RLS_DISABLED'; end if;
end $$;


do $$begin if md5(pg_get_functiondef('account_private.allowed(uuid)'::regprocedure))<>'5bb28e0026f17746239e4369a772a5ce' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: account_private.allowed(uuid)';end if;end $$;

do $$begin if md5(pg_get_functiondef('account_private.lock_subject(uuid)'::regprocedure))<>'e48a7203c22b570c80e65ed51a7d20c9' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: account_private.lock_subject(uuid)';end if;end $$;

do $$begin if md5(pg_get_functiondef('account_private.personal_write_gate()'::regprocedure))<>'657945f59ed98429a189ac47d46c1a0d' then raise exception 'LIFECYCLE_DEFINITION_CHANGED: account_private.personal_write_gate()';end if;end $$;

do $$begin if exists(select 1 from unnest(array['77fe30b2-f693-4612-a6d3-50e8be5c8f6c'::uuid,'9076637b-d827-5bb6-8e4e-954bd2a05805'::uuid,'a9e38cdc-9593-4c60-b8a6-698133f48518'::uuid,'bdae801b-e46e-449f-9211-0a440f8eb78d'::uuid,'ffad67a6-107f-47b7-a1cb-ab61687ffb9f'::uuid])u where not exists(select 1 from public.universities v where v.id=u)) then raise exception 'UNIVERSITY_CATALOG_DEPENDENCY_MISSING';end if;end $$;

-- Redeploy the previous WEB first. Preserve the key for longitudinal continuity.
begin;
drop function if exists public.admin_academic_cohort(jsonb);
drop function public.admin_student360(uuid,boolean);
drop function public.admin_academic_report();
drop function student_private.academic_rows(uuid);
commit;

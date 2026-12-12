-- Recovery first isolates the failed candidate, without deleting personal data.
begin;
select internal_lab_release.set_feature('grades',false);
select internal_lab_release.set_feature('school_exams',false);
commit;
-- Diagnose and fix with an additive, separately reviewed migration. Do not replay
-- install.sql over existing tables; preflight rejects that. Do not DROP tables,
-- rewrite revisions, restore an old snapshot over newer writes, or remove outbox.
-- Invalidate failed evidence before any guarded re-enable:
-- update internal_lab_release.evidence set status='FAIL',reference='<incident>',
-- verified_at=now() where check_name='<affected check>';
-- After actual re-verification, use 40-guarded-enable.sql for authorized scopes.
select public.internal_lab_capabilities();

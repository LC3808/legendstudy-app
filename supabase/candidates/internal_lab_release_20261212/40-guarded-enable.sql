-- This file deliberately FAILS while required real verification is missing.
-- Record an actual result first, as database owner, one check at a time:
-- UPDATE internal_lab_release.evidence SET status='PASS_REAL',
-- reference='<actual Auth/Storage/APP-WEB run evidence URI>',verified_at=now()
-- WHERE check_name='<verified check only>';
-- PASS_ISOLATED is never sufficient. Do not attest absent tests or fake identities.
begin;
select internal_lab_release.set_feature('grades',true);
-- Enable other separately verified scopes only when their launch is authorized:
-- select internal_lab_release.set_feature('targets',true);
-- select internal_lab_release.set_feature('personal_insights',true);
-- select internal_lab_release.set_feature('admissions_analysis',true);
-- select internal_lab_release.set_feature('school_exams',true);
commit;

begin;
select internal_lab_release.set_feature('grades',false);
select internal_lab_release.set_feature('school_exams',false);
commit;
-- Grades OFF also disables targets, personal_insights, admissions_analysis.
-- Peer/AI are always false. Domain data and all revision/receipt history survive.
select public.internal_lab_capabilities();

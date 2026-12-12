-- Separate Owner approval and post-install validation required. No historical recalculation.
begin;
update public.mock_grade_feature_control set policy_enabled=true,decimal_enabled=true where singleton;
grant select on public.mock_exam_scoring_availability_v3 to anon,authenticated;
commit;

-- Non-destructive containment. Never cast fractional stored results back to integers.
begin;
update public.mock_grade_feature_control set policy_enabled=false,decimal_enabled=false where singleton;
revoke select on public.mock_exam_scoring_availability_v3 from anon,authenticated;
-- Existing v1/v2 scoring and all saved detail/history remain. Latest policy projection is disabled.
-- No new decimal submission; existing decimal UUID retries/detail still return original result.
commit;

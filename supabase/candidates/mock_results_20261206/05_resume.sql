-- Resume only this preserved installation after drift checks; do NOT rerun CREATE TABLE.
begin;
alter table public.mock_exam_attempts enable trigger mock_result_capture;
grant execute on function public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid) to authenticated;
grant execute on function public.own_mock_result_filters() to authenticated;
commit;

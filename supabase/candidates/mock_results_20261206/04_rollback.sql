-- Non-destructive rollback: preserve snapshots, bindings and original attempts.
begin;
alter table public.mock_exam_attempts disable trigger mock_result_capture;
revoke execute on function public.list_own_mock_results(integer,timestamptz,uuid,integer,integer,uuid,uuid) from authenticated;
revoke execute on function public.own_mock_result_filters() from authenticated;
commit;

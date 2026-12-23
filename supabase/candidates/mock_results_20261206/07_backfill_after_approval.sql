-- Separate Owner approval required after 06 dry-run. No source records are updated.
-- A short write lock prevents new submission/retake ordering races during historical capture.
begin;
set local lock_timeout='5s';
set local statement_timeout='60s';
lock table public.mock_exam_attempts in share row exclusive mode;
do $$declare r record;n int;begin
 select count(*) into n from public.mock_exam_attempts a where not exists(select 1 from public.mock_exam_result_snapshots s where s.attempt_id=a.id) and account_private.allowed(a.user_id);
 if n>5000 then raise exception 'BACKFILL_SIZE_REVIEW_REQUIRED';end if;
 for r in select a.id from public.mock_exam_attempts a where not exists(select 1 from public.mock_exam_result_snapshots s where s.attempt_id=a.id) and account_private.allowed(a.user_id) order by a.submitted_at,a.id loop
  perform public.capture_mock_result(r.id,'backfill_current_registry');
 end loop;
end $$;
commit;

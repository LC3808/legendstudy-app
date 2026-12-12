-- Owner readonly ALL-user plan: one bounded page per invocation, NEVER an unbounded loop.
-- Replace cutoff with the first approved sample cutoff and cursor with prior next_after.
-- Current values intentionally fail closed; no implicit cutoff shifts between pages.
begin isolation level repeatable read read only;
set local statement_timeout='30s';
do $$begin if current_setting('badge.preview_cutoff',true)is null then raise exception 'SET_FIXED_PREVIEW_CUTOFF_AND_CURSOR';end if;end$$;
select badge_private.dry_run(nullif(current_setting('badge.preview_after',true),'')::uuid,20,current_setting('badge.preview_cutoff')::timestamptz,1);
rollback;
-- Export pages privately; summarize with existing ../study_badges_v1/summarize_dry_run.py.
-- Separate transactions are NOT one source snapshot: rerun if source data changes.

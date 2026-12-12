-- Owner readonly preview, not grant. G installed; no H activation needed.
-- Five bounded first eligible IDs, not selected production identities or test exclusions.
-- Fix cutoff/version in exported evidence before comparing or paging.
begin isolation level repeatable read read only;
set local statement_timeout='30s';
select badge_private.dry_run(null,5,statement_timestamp(),1);
rollback;

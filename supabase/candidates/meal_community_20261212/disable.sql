-- Reversible operational stop. Preserve UGC, settings, read state and queues.
begin;
update meal_private.policy set enabled=false,notifications_enabled=false;
commit;
-- Existing cleanup cron/erasure worker must remain running. App flag OFF on next build.

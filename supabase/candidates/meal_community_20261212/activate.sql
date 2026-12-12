-- Owner only, after postcheck and approval for controlled real-account QA.
-- Keep public app flag OFF until media/moderation/deletion QA passes. No backfill.
begin;
update meal_private.policy set enabled=true,notifications_enabled=true;
commit;

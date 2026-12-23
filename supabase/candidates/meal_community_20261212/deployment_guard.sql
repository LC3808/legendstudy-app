-- Read-only assertions. Any exception MUST stop Edge/worker deployment.
begin read only;
do $$
begin
 if to_regclass('public.meal_posts') is null or to_regclass('public.meal_post_images') is null
 or to_regclass('meal_private.policy') is null or to_regclass('meal_private.notification_events') is null
 or to_regclass('meal_private.cleanup') is null
 or to_regprocedure('public.meal_community(text,jsonb)') is null
 or to_regprocedure('public.meal_media_cleanup(text[])') is null
 or to_regprocedure('public.meal_notification_settings(jsonb)') is null then
 raise exception 'STOP: apply.sql and notifications.sql required before Edge/worker deployment';end if;
 if not exists(select 1 from storage.buckets where id='meal-photos' and not public and file_size_limit=5242880 and allowed_mime_types=array['image/png']::text[]) then
 raise exception 'STOP: private meal-photos bucket contract missing';end if;
 if not exists(select 1 from pg_policies where schemaname='storage' and tablename='objects' and policyname='meal_media_gateway_only' and permissive='RESTRICTIVE') then
 raise exception 'STOP: restrictive Storage policy missing';end if;
 if exists(select 1 from meal_private.policy where enabled or notifications_enabled) then
 raise exception 'STOP: disable community before staged deployment';end if;
 if not exists(select 1 from pg_trigger where tgrelid='public.meal_posts'::regclass and tgname='meal_notify_school' and tgenabled='O') then
 raise exception 'STOP: school notification trigger missing';end if;
 if exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('meal_posts','meal_post_images','meal_comments','meal_post_likes','meal_comment_likes','meal_reports','user_blocks') and (not c.relrowsecurity or has_table_privilege('anon',c.oid,'SELECT') or has_table_privilege('authenticated',c.oid,'INSERT,UPDATE,DELETE'))) then
 raise exception 'STOP: community RLS/privilege contract missing';end if;
end$$;
rollback;

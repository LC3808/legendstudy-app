-- Owner-only rollback BEFORE opening service. Fail closed if UGC exists.
-- After live use, first disable app entry/writes; preserve data and use a reviewed repair.
begin;
do $$begin if to_regclass('meal_private.notification_settings') is not null then raise exception 'ROLLBACK_NOTIFICATIONS_FIRST';end if;end$$;
do $$begin if exists(select 1 from public.meal_posts) or exists(select 1 from public.meal_post_images) or exists(select 1 from meal_private.cleanup) or exists(select 1 from public.user_blocks) or exists(select 1 from meal_private.acceptance) or exists(select 1 from meal_private.restrictions) or exists(select 1 from meal_private.audit) then raise exception 'LIVE_DATA_PRESERVE_AND_REVIEW';end if;end$$;
drop policy meal_media_gateway_only on storage.objects;
drop function public.meal_community(text,jsonb),public.meal_media_register(uuid,uuid,int),public.meal_media_ready(uuid,uuid),public.meal_media_cleanup(text[]),public.meal_school_resolve(uuid,text,text,text);
drop table public.meal_reports,public.meal_comment_likes,public.meal_post_likes,public.user_blocks,public.meal_comments,public.meal_post_images;
drop function meal_private.visible(public.meal_posts),meal_private.post_json(public.meal_posts);
drop table public.meal_posts;
drop schema meal_private cascade;
-- Delete bucket through Storage API only after verifying it has no objects.
notify pgrst,'reload schema';commit;

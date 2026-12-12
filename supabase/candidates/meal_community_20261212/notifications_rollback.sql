-- Owner-only removal of an UNUSED notification installation. For live data use disable.sql.
begin;
set local lock_timeout='5s';
lock table public.user_notifications in share row exclusive mode;
do $$begin
 if (select md5(pg_get_functiondef('public.user_notifications_list(integer,integer,boolean)'::regprocedure)))<>'e250a210c9f9802e28d9c2c1817d10da' or (select md5(pg_get_functiondef('public.user_notifications_unread_count()'::regprocedure)))<>'b3fb289df8b1802b3d0d6055ab5b3870' then raise exception 'NOTIFICATION_CONSUMER_DRIFT';end if;
 if exists(select 1 from public.user_notifications where type in ('meal_comment','meal_like','meal_school')) or exists(select 1 from meal_private.notification_settings) or exists(select 1 from meal_private.notification_events) then raise exception 'LIVE_NOTIFICATION_DATA_PRESERVE';end if;
end$$;
-- Exact existing consumers; restore only through reviewed rollback.
create or replace function public.user_notifications_unread_count()
returns integer
language plpgsql security definer set search_path='' as $$
declare u uuid = auth.uid(); n integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    select count(*)::integer into n
      from public.user_notifications where user_id = u and read_at is null;
    return n;
end$$;
create or replace function public.user_notifications_list(
    p_limit integer default 20,
    p_offset integer default 0,
    p_unread_only boolean default false
) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
    u uuid = auth.uid();
    bounded integer := least(greatest(coalesce(p_limit, 20), 1), 50);
    skipped integer := least(greatest(coalesce(p_offset, 0), 0), 5000);
    items jsonb;
    unread integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    select coalesce(jsonb_agg(row_to_json(x)::jsonb order by x.created_at desc, x.id desc), '[]'::jsonb)
      into items
      from (
        select n.id, n.type, n.title, n.body, n.target_type, n.target_id,
               n.created_at, n.read_at, (n.read_at is not null) as is_read
          from public.user_notifications n
         where n.user_id = u
           and (not coalesce(p_unread_only, false) or n.read_at is null)
         order by n.created_at desc, n.id desc
         limit bounded offset skipped
      ) x;
    select count(*)::integer into unread
      from public.user_notifications where user_id = u and read_at is null;
    return jsonb_build_object(
        'dto_version', 'notification-v1',
        'as_of', clock_timestamp(),
        'limit', bounded,
        'offset', skipped,
        'unread', unread,
        'items', items
    );
end$$;

drop trigger meal_notify_comment on public.meal_comments;
drop trigger meal_notify_post_like on public.meal_post_likes;
drop trigger meal_notify_comment_like on public.meal_comment_likes;
drop trigger meal_notify_school on public.meal_posts;
drop trigger meal_delete_notifications on public.meal_posts;
drop trigger meal_delete_comment_notifications on public.meal_comments;
drop function public.meal_notification_settings(jsonb),meal_private.notification_visible(uuid,uuid),meal_private.notification_allowed(uuid,uuid,uuid,uuid,text),meal_private.notify(uuid,uuid,uuid,uuid,text,text),meal_private.notify_activity(),meal_private.notify_school(),meal_private.delete_notifications(),meal_private.delete_comment_notifications();
drop table meal_private.notification_events,meal_private.notification_settings;
alter table meal_private.policy drop column notifications_enabled;
alter table public.user_notifications drop constraint user_notifications_type;
alter table public.user_notifications add constraint user_notifications_type check(type in('inquiry_reply','essay_evaluation_complete','math_evaluation_complete','payment_complete','credit_grant','low_credit_notification','credit_expiry','payment_refund','account_notice','admission_schedule','dday','service_notice','badge_earned'));
alter table public.user_notifications drop constraint user_notifications_target_type;
alter table public.user_notifications add constraint user_notifications_target_type check(target_type is null or target_type in('inquiry','essay_evaluation','math_evaluation','payment_order','credit_history','essay_lab','badge'));
notify pgrst,'reload schema';commit;

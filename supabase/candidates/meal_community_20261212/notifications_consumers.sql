-- Applied by notifications.sql after helpers.
create or replace function public.user_notifications_unread_count()
returns integer
language plpgsql security definer set search_path='' as $$
declare u uuid = auth.uid(); n integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    select count(*)::integer into n
      from public.user_notifications n where n.user_id = u and n.read_at is null and meal_private.notification_visible(n.id,u);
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
         where n.user_id = u and meal_private.notification_visible(n.id,u)
           and (not coalesce(p_unread_only, false) or n.read_at is null)
         order by n.created_at desc, n.id desc
         limit bounded offset skipped
      ) x;
    select count(*)::integer into unread
      from public.user_notifications n where n.user_id = u and n.read_at is null and meal_private.notification_visible(n.id,u);
    return jsonb_build_object(
        'dto_version', 'notification-v1',
        'as_of', clock_timestamp(),
        'limit', bounded,
        'offset', skipped,
        'unread', unread,
        'items', items
    );
end$$;

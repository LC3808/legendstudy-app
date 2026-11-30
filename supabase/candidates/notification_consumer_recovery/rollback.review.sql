-- Emergency after approved install; preserve all rows. NOT EXECUTED in production.
begin;
revoke execute on function public.user_notifications_list(integer,integer,boolean),
 public.user_notifications_unread_count(), public.user_notification_mark_read(uuid),
 public.user_notifications_mark_all_read() from public,anon,authenticated,service_role;
commit;
-- Old APP will show Error again. This does not revoke the independent notice RPCs.

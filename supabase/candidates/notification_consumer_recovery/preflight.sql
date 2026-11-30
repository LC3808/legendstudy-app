-- READ ONLY. Expected table/functions absent; current notice contract remains independent.
select to_regclass('public.user_notifications') must_be_null;
select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and proname in ('user_notifications_list','user_notifications_unread_count','user_notification_mark_read','user_notifications_mark_all_read');
select to_regprocedure('auth.uid()'),to_regprocedure('account_private.allowed(uuid)');
select p.oid::regprocedure,md5(pg_get_functiondef(p.oid)) hash,p.proacl from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and proname like 'notice_%';
-- Compare these notice hashes/ACL again after install. No content/read mutations.

-- Read-only after install; before install expect zero rows/functions.
select c.relname,c.relrowsecurity from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname='user_notifications';
select p.proname,pg_get_function_identity_arguments(p.oid),p.prosecdef,p.proconfig,
 has_function_privilege('authenticated',p.oid,'EXECUTE') auth_execute,
 has_function_privilege('anon',p.oid,'EXECUTE') anon_execute,
 has_function_privilege('service_role',p.oid,'EXECUTE') service_execute
from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('user_notifications_list','user_notifications_unread_count','user_notification_mark_read','user_notifications_mark_all_read');
select grantee,privilege_type from information_schema.role_table_grants where table_schema='public' and table_name='user_notifications' and grantee in ('anon','authenticated','service_role','PUBLIC');
-- Expected: RLS true; 4 SECURITY DEFINER, search_path empty; auth only, table grants none.
-- After rollback auth_execute also false. Do not issue mark-read on production students.

-- Read only. Verify exact dedicated project before applying.
select current_database(),version();
select to_regprocedure('account_private.allowed(uuid)'),to_regprocedure('account_private.lock_subject(uuid)'),to_regprocedure('public.admin_operator()'),to_regclass('student_private.school_display_cache');
select table_schema,table_name,column_name,data_type from information_schema.columns where table_schema='public' and table_name='profiles' and column_name in ('id','display_name','neis_office_code','neis_school_code');
select to_regclass('public.meal_posts') meal_posts_must_be_null,to_regclass('public.user_blocks') user_blocks_must_be_null;
select id,public,file_size_limit from storage.buckets where id='meal-photos';

select conname,md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname in ('user_notifications_type','user_notifications_target_type');
select p.proname,md5(pg_get_functiondef(p.oid)) from pg_proc p where p.oid in ('public.user_notifications_list(integer,integer,boolean)'::regprocedure,'public.user_notifications_unread_count()'::regprocedure);
-- Expected hashes are enforced atomically in notifications.sql.

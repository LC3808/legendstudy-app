-- Read-only deployment catalog verification; not a substitute for authenticated E2E.
select c.relname,c.relrowsecurity,has_table_privilege('anon',c.oid,'SELECT') anon_read,has_table_privilege('authenticated',c.oid,'INSERT,UPDATE,DELETE') client_write from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('meal_posts','meal_post_images','meal_comments','meal_post_likes','meal_comment_likes','meal_reports','user_blocks');
select n.nspname,p.proname,p.prosecdef,p.proconfig,pg_get_userbyid(p.proowner) owner,p.proacl from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='meal_private' or (n.nspname='public' and p.proname like 'meal_%');
select id,public,file_size_limit,allowed_mime_types from storage.buckets where id='meal-photos';
select * from meal_private.policy;
select count(*) pending_cleanup,min(created_at) oldest from meal_private.cleanup;

select policyname,permissive,roles,cmd,qual,with_check from pg_policies where schemaname='storage' and tablename='objects' and policyname='meal_media_gateway_only';

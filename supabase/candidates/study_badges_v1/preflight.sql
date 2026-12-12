-- Read only. Compare actual signatures, source columns and hashes with reviewed evidence.
select current_database(),version();
select n.nspname,p.proname,pg_get_function_identity_arguments(p.oid)arguments,pg_get_function_result(p.oid)returns,p.prosecdef,p.proconfig,p.proacl,md5(pg_get_functiondef(p.oid))definition_hash
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='badge_private' or(n.nspname='public' and(p.proname like '%notice%' or p.proname like '%notification%' or p.proname in('my_badges','badge_celebration_ack')))or(n.nspname='account_private'and p.proname='allowed')order by 1,2,3;
select table_schema,table_name,column_name,data_type,is_nullable from information_schema.columns where(table_schema,table_name)in(('public','study_sessions'),('public','credit_accounts'),('essay_exam_private','runs'),('public','user_notifications'))order by 1,2,ordinal_position;
select conname,pg_get_constraintdef(oid),md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass order by conname;
select to_regnamespace('badge_private')badge_schema,to_regprocedure('public.my_badges()')client_rpc,to_regprocedure('public.badge_celebration_ack(uuid)')celebration_rpc;
-- Initial migration requires all three objects above NULL; never overwrite existing objects.

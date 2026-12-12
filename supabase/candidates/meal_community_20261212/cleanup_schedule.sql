-- Optional deployment component. Owner first sets matching strong random
-- MEAL_CLEANUP_TOKEN Edge secret and Vault secret named meal_media_cleanup_token.
-- Never paste actual tokens into repository or chat. Requires existing cron/net/vault.
begin;
do $$begin
 if not exists(select 1 from vault.decrypted_secrets where name='meal_media_cleanup_token' and length(decrypted_secret)>=32) then raise exception 'CLEANUP_SECRET_REQUIRED';end if;
 if exists(select 1 from cron.job where jobname='meal-media-cleanup') then raise exception 'JOB_ALREADY_EXISTS';end if;
end$$;
select cron.schedule('meal-media-cleanup','*/15 * * * *',$job$
 select net.http_post(url:='https://stlhijzpjfgwwdgunlsd.supabase.co/functions/v1/meal-media',headers:=jsonb_build_object('Content-Type','application/json','Authorization','Bearer '||(select decrypted_secret from vault.decrypted_secrets where name='meal_media_cleanup_token')),body:='{"action":"cleanup"}'::jsonb,timeout_milliseconds:=20000);
$job$);
commit;

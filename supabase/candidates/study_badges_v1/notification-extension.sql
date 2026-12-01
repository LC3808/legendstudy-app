-- Separate Owner approval. Add only badge_earned/badge; consumers and ACL untouched.
begin;
set local lock_timeout='5s';
do $$begin
 if (select md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname='user_notifications_type') is distinct from '01335080b5a32428709c00e2fb3e58a8'
 or (select md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname='user_notifications_target_type') is distinct from 'a5a9e00dc2f2374a3efbb68a5874b182' then raise exception 'NOTIFICATION_CONTRACT_DRIFT';end if;
end$$;
alter table public.user_notifications drop constraint user_notifications_type;
alter table public.user_notifications add constraint user_notifications_type check(type in('inquiry_reply','essay_evaluation_complete','math_evaluation_complete','payment_complete','credit_grant','low_credit_notification','credit_expiry','payment_refund','account_notice','admission_schedule','dday','service_notice','badge_earned')) not valid;
alter table public.user_notifications validate constraint user_notifications_type;
alter table public.user_notifications drop constraint user_notifications_target_type;
alter table public.user_notifications add constraint user_notifications_target_type check(target_type is null or target_type in('inquiry','essay_evaluation','math_evaluation','payment_order','credit_history','essay_lab','badge'))not valid;
alter table public.user_notifications validate constraint user_notifications_target_type;
commit;

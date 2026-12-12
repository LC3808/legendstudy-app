-- Hot-fix path, only for a database where meal_community_20261212/apply.sql is ALREADY installed.
-- For a database that is not yet installed, apply the patch to apply.sql instead and install normally.
-- This single replacement closes the defect on its own; the call-site coalesce in the patch is
-- defence in depth. Verified in an isolated PostgreSQL 17.11 cluster on 2026-12-12.
begin;
do $$begin if to_regclass('public.meal_posts') is null then raise exception 'MEAL_COMMUNITY_NOT_INSTALLED';end if;end$$;
create or replace function meal_private.visible(p public.meal_posts) returns boolean language sql stable security definer set search_path='' as $$
 select coalesce(account_private.allowed(p.author_id),false) and (p.state='published' or (auth.uid() is not null and p.author_id=auth.uid()) or coalesce(public.admin_operator(),false)) and not meal_private.blocked(auth.uid(),p.author_id) and not exists(select 1 from public.meal_reports r where r.reporter_id=auth.uid() and r.post_id=p.id)
$$;
revoke all on function meal_private.visible(public.meal_posts) from public,anon,authenticated,service_role;
notify pgrst,'reload schema';commit;

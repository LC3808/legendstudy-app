-- Rollback retains the installed schema. Do NOT rerun initial CREATE migration.
-- Verify preflight manifest against the reviewed release before this ACL-only reapply.
begin;
set local lock_timeout='5s';
do $$begin
 if to_regprocedure('public.my_badges()')is null or to_regprocedure('public.badge_celebration_ack(uuid)')is null
 or (select count(*)from badge_private.catalog where rule_version=1)<>25 then raise exception 'REAPPLY_CONTRACT_MISMATCH';end if;
 if (select enabled or notifications_enabled from badge_private.control where singleton)then raise exception 'REAPPLY_REQUIRES_DISABLED';end if;
end$$;
revoke all on function public.my_badges(),public.badge_celebration_ack(uuid)from public,anon,authenticated,service_role;
grant execute on function public.my_badges(),public.badge_celebration_ack(uuid)to authenticated;
-- No policy approval, producer attachment, grants or activation are implied.
commit;

-- Separate activation approval ONLY. Does not choose or approve any badge policy.
-- Replace approval reference below after recording exact policy+dry-run approval.
begin;
set local lock_timeout='5s';
select pg_advisory_xact_lock(122901,902406);
do $$declare c badge_private.executor_control;j cron.job; approval text='OWNER_APPROVAL_REQUIRED';begin
 if approval='OWNER_APPROVAL_REQUIRED' or length(approval)<10 then raise exception 'OWNER_APPROVAL_REFERENCE_REQUIRED';end if;
 select * into strict c from badge_private.executor_control where singleton for update;
 select * into strict j from cron.job where jobid=c.job_id;
 if j.jobname<>'legendstudy-badge-v1'or j.username<>c.executor_owner or j.database<>current_database()or j.schedule<>'*/2 * * * *'or j.command<>'SET LOCAL ROLE legend_badge_executor; SET LOCAL statement_timeout=''45s''; SELECT badge_private.executor_tick();'then raise exception 'CRON_CONTRACT_DRIFT';end if;
 if not exists(select 1 from badge_private.control g join badge_private.policies p on p.version=g.policy_version where g.enabled and p.approved and p.definition->>'periodicity'='lifetime'and p.definition->>'correction'='preserve')then raise exception 'APPROVED_SUPPORTED_POLICY_AND_G_ACTIVATION_REQUIRED';end if;
 update badge_private.executor_control set enabled=true,approval_reference=approval;
 perform cron.alter_job(c.job_id,active=>true);
end$$;
commit;

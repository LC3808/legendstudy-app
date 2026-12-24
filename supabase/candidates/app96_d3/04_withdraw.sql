-- Disable D3 access and restore D2. Retain history, source erasure and QA gates.
begin;
do $$begin
 if (select count(*) from pg_proc where oid in ('public.admissions_score(jsonb)'::regprocedure,
    'public.admissions_progress(jsonb)'::regprocedure) and prosrc like '%app96_private.d3_%')<>2
 then raise exception 'D3_WITHDRAW_ORDER'; end if;
end $$;
revoke execute on function app96_private.d3_score(jsonb),app96_private.d3_progress(jsonb) from public,anon,authenticated;
create or replace function public.admissions_progress(p_request jsonb) returns jsonb
language sql security invoker set search_path='' as $$select app96_private.d2_progress(p_request)$$;
create or replace function public.admissions_score(p_request jsonb) returns jsonb
language sql stable security invoker set search_path='' as $$select app96_private.d2_score(p_request)$$;
grant execute on function app96_private.d2_score(jsonb),app96_private.d2_progress(jsonb) to authenticated;
update app96_private.d2_follow f set pending=true,latest=null
where exists(select from app96_private.d3_extra x where (x.owner_id,x.goal_id,x.rule_id)=(f.owner_id,f.goal_id,f.rule_id));
commit;

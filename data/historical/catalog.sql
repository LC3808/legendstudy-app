-- Deploy independently BEFORE APP95 or WEB switches to v4. No score writes.
begin;
set local lock_timeout='4s';
set local search_path=public,pg_catalog;
do $ddl$
declare
 v text;
 original text;
 body text;
 ids uuid[]:=array[EXAM_IDS]::uuid[];
begin
 if cardinality(ids)<>90 or
    md5(pg_get_viewdef('public.mock_exam_scoring_availability'::regclass))<>'ae4abe24210b2073dd2f43621c6dd414' or
    md5(pg_get_viewdef('public.mock_exam_scoring_availability_v3'::regclass))<>'2f1480e5e9f13cddad6c6562ce4c86fe' or
    (select md5(prosrc) from pg_proc where oid='public.save_own_manual_scores(uuid,jsonb)'::regprocedure)
      is distinct from 'd3aa66e81d22924566518ece14568f82'
 then raise exception 'catalog or manual RPC drift';end if;

 -- Preserve the exact v3 projection, including timer-only rows, RLS and forms.
 execute 'create view public.mock_exam_scoring_availability_v4 with (security_invoker=true) as '||
   pg_get_viewdef('public.mock_exam_scoring_availability_v3'::regclass);
 revoke all on public.mock_exam_scoring_availability_v4 from public,anon,authenticated,service_role;
 grant select on public.mock_exam_scoring_availability_v4 to anon,authenticated;

 -- Exclude only the staged exams from the legacy LEFT JOIN, never LIMIT the results.
 foreach v in array array['mock_exam_scoring_availability','mock_exam_scoring_availability_v3'] loop
  original:=pg_get_viewdef(('public.'||v)::regclass);
  body:=replace(original,'(k.exam_subject_id = es.id)',
    format('(k.exam_subject_id = es.id AND k.content_item_id <> ALL (%L::uuid[]))',ids));
  if body=original then raise exception 'unexpected catalog join'; end if;
  execute format('create or replace view public.%I with (security_invoker=true) as %s',v,body);
 end loop;
 -- Only the lookup changes. Preserve security definer, grants and payload contract.
 original:=pg_get_functiondef('public.save_own_manual_scores(uuid,jsonb)'::regprocedure);
 body:=replace(original,'public.mock_exam_scoring_availability_v3','public.mock_exam_scoring_availability_v4');
 if original=body then raise exception 'unexpected RPC dependency';end if;
 execute body;
end $ddl$;
notify pgrst,'reload schema';
commit;

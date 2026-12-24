begin;
revoke execute on function public.admissions_progress(jsonb),app96_private.d2_progress(jsonb),app96_private.d2_score(jsonb) from public,anon,authenticated;
create or replace function public.admissions_score(p_request jsonb) returns jsonb
language sql stable security invoker set search_path='' as $$select app96_private.score_d(p_request)$$;
-- Retain source deletion and owner erasure triggers while records are retained.
commit;

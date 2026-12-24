begin;
revoke execute on function public.admissions_score(jsonb),app96_private.score_d(jsonb) from public,anon,authenticated;
commit;

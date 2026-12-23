-- Run inside the rollback-only test. Exercise the actual shared engine.
do $$declare h record; q jsonb; a jsonb; r jsonb; i int; begin
 for h in select * from hist loop
  q:=public.scoring_key_questions(h.k);
  select jsonb_agg(x->1->0 order by n) into a from jsonb_array_elements(h.qs) with ordinality s(x,n);
  r:=public.scoring_dispatch('mixed-v2',q,a,h.bounds,coalesce(h.certainty,'unavailable'));
  if (r->>'raw_score')::numeric is distinct from h.total or
    (r->>'grade')::int is distinct from (case when h.bounds is not null then 1 end)
    or r->>'grade_status' is distinct from coalesce(h.certainty,'unavailable')
    then raise exception 'full score failure %',h.k; end if;
  if exists(select from jsonb_array_elements(h.qs) x where jsonb_array_length(x->1)>1) then
   select jsonb_agg(coalesce(x->1->1,x->1->0) order by n) into a
   from jsonb_array_elements(h.qs) with ordinality s(x,n);
   r:=public.scoring_dispatch('mixed-v2',q,a,h.bounds,coalesce(h.certainty,'unavailable'));
   assert (r->>'raw_score')::numeric=h.total;
  end if;
  r:=public.scoring_dispatch('mixed-v2',q,(select jsonb_agg('null'::jsonb) from jsonb_array_elements(a)),
     h.bounds,coalesce(h.certainty,'unavailable'));
  if (r->>'raw_score')::numeric is distinct from (select coalesce(sum((x->>0)::int),0) from jsonb_array_elements(h.qs) x where jsonb_array_length(x->1)=0) or
    (r->>'grade')::int is distinct from (case when h.bounds is not null then 9 end)
    then raise exception 'blank failure %',h.k; end if;
 end loop;
end$$;

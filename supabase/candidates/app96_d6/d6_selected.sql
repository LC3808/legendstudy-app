-- Called after d6_scope has checked the exact goal name. Keep the original
-- benchmark index and selector together for all unscoped comparisons.
create function app96_private.d6_selected(r jsonb, manual text)
returns jsonb language plpgsql immutable set search_path='' as $$
declare b jsonb; fields jsonb; label text:=nullif(regexp_replace(manual,'[[:space:]]','','g'),'');
begin
 if label is null or r->>'mode' is distinct from 'indicator' then return r; end if;
 select x into strict b from jsonb_array_elements(r->'benchmarks') x
  where regexp_replace(x->>'name','[[:space:]]','','g')=label;
 select jsonb_agg(case when f->>'key'='department' then
   f||jsonb_build_object('options',jsonb_build_array(b->>'name'),'min',0,'max',0)
   else f end order by ord) into fields
 from jsonb_array_elements(r->'fields') with ordinality as t(f,ord);
 return r||jsonb_build_object('fields',fields,'benchmarks',jsonb_build_array(b));
end $$;

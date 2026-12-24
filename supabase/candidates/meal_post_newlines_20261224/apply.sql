-- APP96 candidate. Apply only after APP92 image privacy and report visibility patches.
begin;
set local lock_timeout = '3s';
set local search_path = pg_catalog;
do $guard$
declare
  fn regprocedure := 'public.meal_community(text,jsonb)'::regprocedure;
  before_clause text := $before$if not meal_private.text_ok(vbody) then raise exception 'CONTENT_REJECTED';end if;$before$;
  after_clause text := $after$if p_action in ('create','edit') and strpos(vbody,chr(10)) > 0 then
   -- Validate both word boundaries and tokens split across lines. Store vbody verbatim.
   if not meal_private.text_ok(replace(vbody,chr(10),' '))
      or not meal_private.text_ok(regexp_replace(vbody,' *'||chr(10)||' *','','g'))
   then raise exception 'CONTENT_REJECTED';end if;
 elsif not meal_private.text_ok(vbody) then raise exception 'CONTENT_REJECTED';end if;$after$;
  original pg_proc%rowtype;
  patched pg_proc%rowtype;
begin
  select * into strict original from pg_proc where oid=fn;
  if md5(original.prosrc) <> 'af0693b597cb9472fddca96c7ffc454f'
     or not original.prosecdef
     or (select md5(prosrc) from pg_proc where oid='meal_private.text_ok(text)'::regprocedure)
        is distinct from '4842a09277c508739c746a1c769e2e7b'
     or cardinality(string_to_array(original.prosrc,before_clause)) <> 2
  then raise exception 'Unexpected meal validation baseline'; end if;
  execute replace(pg_get_functiondef(fn),before_clause,after_clause);
  select * into strict patched from pg_proc where oid=fn;
  if md5(patched.prosrc) <> 'bc9342d69aecc3e03c87b1041a4b28ed'
     or (patched.proowner,patched.proacl,patched.proconfig,patched.prosecdef)
        is distinct from (original.proowner,original.proacl,original.proconfig,original.prosecdef)
  then raise exception 'Unexpected meal validation result'; end if;
end $guard$;
commit;

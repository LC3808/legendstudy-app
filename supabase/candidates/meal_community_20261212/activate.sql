-- Separate public API approval required. Never turn on notifications here.
do $activate$
begin
  if (select md5(prosrc) from pg_proc where oid='public.meal_community(text,jsonb)'::regprocedure) <> 'af0693b597cb9472fddca96c7ffc454f'
  then raise exception 'Missing image privacy or report visibility patch'; end if;
  update meal_private.policy set enabled=true where not enabled and not notifications_enabled;
  if not found then raise exception 'Unexpected activation state'; end if;
end $activate$;

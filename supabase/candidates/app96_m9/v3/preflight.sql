do $pre$
begin
 if to_regclass('material_download_private.permissions') is null
 or to_regprocedure('public.resource_download_policy_v2(uuid)') is null
 or to_regclass('app96_private.m9_links') is not null
 then raise exception 'M9.3 requires the existing scoped PDF policy and fresh install'; end if;
end $pre$;

begin;
do $$ begin
 if (select md5(prosrc) from pg_proc where oid='public.my_study_percentile(text)'::regprocedure) is distinct from '544b7a4f4f7e19743d0ab17edc3f223d'
 then raise exception 'APP92 percentile changed'; end if;
end $$;
drop function public.my_study_percentile(text);
commit;

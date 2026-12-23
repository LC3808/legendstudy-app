-- Run AFTER 02_install only inside the disposable import96_fixture.py database.
\set ON_ERROR_STOP on
begin;
do $test$
declare k uuid; payload jsonb; n integer:=0;
begin
 if to_regprocedure('auth.uid()') is null or
   position('test.subject' in (select prosrc from pg_proc where oid='auth.uid()'::regprocedure))=0
 then raise exception 'NOT_LOCAL_FIXTURE'; end if;
 begin
   perform public.admissions_public_outcomes(null);
   raise exception 'missing QA denial';
 exception when insufficient_privilege then null;
 end;
 perform set_config('test.subject','00000000-0000-0000-0000-000000000096',true);
 for k in select id from public.admission_units where year=2026
     and university_id='b401cc24-dd17-575e-8ac6-0fd8c9c8405d' loop
   payload:=public.admissions_public_outcomes(k);
   if jsonb_array_length(payload->'metric_rows') not between 16 and 22
    or jsonb_array_length(payload->'routes') not between 2 and 4
    or jsonb_array_length(public.admissions_public_outcomes(k,2025)->'metric_rows') not in (2,4)
    or jsonb_array_length(public.admissions_public_outcomes(k,2026)->'metric_rows') is distinct from 14
    or exists(select from jsonb_array_elements(payload->'metric_rows') r where
       payload->'routes'->(r->>0)::int is null
       or payload->'sources'->(r->>4)::int is null
       or payload->'comparison_contracts'->(r->>9)::int->>'comparison_allowed' is distinct from 'false')
    then raise exception 'BAD_PROJECTION'; end if;
   n:=n+1;
 end loop;
 if n<>53 then raise exception 'GROUP_COUNT'; end if;
end $test$;
rollback;

-- Read-only. Requires APP96 goals and existing scoring. Fresh installation only.
do $pre$
begin
 if to_regclass('app96_private.qa') is null
 or to_regclass('app96_private.study_goal') is null or to_regclass('app96_private.grade_goal') is null
 or to_regclass('public.mock_exam_scoring_availability_v4') is null
 or to_regprocedure('public.scoring_mixed_v2(jsonb,jsonb,smallint[],text)') is null
 or to_regprocedure('public.account_service_allowed()') is null
 or to_regclass('app96_private.m9_tags') is not null
 or exists(select from pg_proc where pronamespace='public'::regnamespace
           and proname in ('app96_m9','app96_m9_pdf_allowed','app96_m9_session'))
 then raise exception 'M9 prerequisites or existing install conflict'; end if;
 if exists(select from app96_private.qa) then raise exception 'QA list must be empty before first installation'; end if;
end $pre$;

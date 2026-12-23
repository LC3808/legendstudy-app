\ir qa.sql
do $verify$
begin
 if (select sum(jsonb_array_length(dto->'metric_rows')) from public.admissions_history where is_active)
      is distinct from 14691::bigint
 or (select count(*) from admissions_private.track_c_review_20261223 where not public_release)<>48401
 or has_table_privilege('anon','admissions_private.track_c_review_20261223','select')
 or has_table_privilege('authenticated','admissions_private.track_c_review_20261223','select')
 or (select count(*) from tmp_annual96 a join public.admission_units m on m.id=a.id
    and m.university_id=a.university_id and m.campus_id=a.campus_id and m.history_group=a.history_group
    and m.year=a.year and m.is_active and m.name=a.name
    join public.admissions_history h on h.unit_id=m.id and h.id=a.history_id and h.revision=1
    and h.is_active and h.year=m.year and h.dto=a.dto)<>201
 then raise exception 'IMPORT96_POSTFLIGHT_FAILED'; end if;
end $verify$;

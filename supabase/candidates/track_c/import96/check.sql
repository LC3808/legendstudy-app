\ir qa.sql
lock table public.admission_units,public.admissions_history,public.admission_campuses,
 public.admission_tracks in share row exclusive mode;
do $guard$
begin
 if to_regclass('admissions_private.track_c_review_20261223') is not null
 or to_regclass('admissions_private.track_c_knu_2025_delta') is not null
 or to_regclass('admissions_private.track_c_regular_2026_review') is not null
 or (select sum(jsonb_array_length(dto->'metric_rows')) from public.admissions_history where is_active)
    is distinct from 13551::bigint
 or (select count(*) from tmp_annual96)<>201
 or exists(select from tmp_annual96 a join public.admission_units m on m.id=a.id or m.history_group=a.history_group
      or (a.university_id=m.university_id and a.year=m.year and a.name=m.name))
 or exists(select from tmp_annual96 a join public.admission_campuses c on c.id=a.campus_id
    or (a.campus=c.name and a.university_id=c.university_id))
 or exists(select from tmp_annual96 a join public.admissions_history h on h.id=a.history_id)
 then raise exception 'CATALOG_CONFLICT_OR_BATCH_PRESENT'; end if;
end $guard$;
create temporary table tmp_review96(
 kind text not null, university_id uuid not null, payload jsonb not null, fingerprint text not null,
 primary key(kind, university_id, fingerprint)
) on commit drop;
\ir data.sql
create unique index tmp_route_id96 on tmp_review96((payload->>'route_id')) where kind='history';
create unique index tmp_track_id96 on tmp_review96((payload->>'track_id')) where kind='plan';
-- A second route ID cannot bypass the existing year/unit/track collision check.
create temporary table prior_route96 on commit drop as
 select r->>'university_id' uid, r->>'admission_year' yr, r->>'unit' unit, r->>'track' track
 from public.admissions_history h, jsonb_array_elements(h.dto->'routes') r;
analyze prior_route96;
analyze tmp_review96;
do $check$
begin
 if exists(select from tmp_review96 b left join public.universities u on u.id=b.university_id
             where u.is_active is not true)
 or (select count(*) from tmp_review96)<>48401
 or (select sum(jsonb_array_length(payload->'metrics')) from tmp_review96 where kind in ('history','history_extension'))<>53357
 or exists(select from public.admissions_history h cross join lateral jsonb_array_elements(h.dto->'routes') r
          join tmp_review96 b on b.kind='history' and b.payload->>'route_id'=r->>'id')
 or exists(select from tmp_review96 b join prior_route96 p
   on p.uid=b.university_id::text and p.yr=coalesce(b.payload->'route'->>'admission_year', b.payload->>'year')
   and p.unit=coalesce(b.payload->'route'->>'unit', b.payload->>'unit')
   and p.track=coalesce(b.payload->'route'->>'track', b.payload->>'track')
   where b.kind='history')
 or exists(select from tmp_review96 b join public.admission_tracks t on b.payload->>'track_id'=t.id::text
    where b.kind='plan')
 or exists(select from tmp_review96 b join public.admission_units m on b.payload->>'unit_id'=m.id::text
   where b.kind='plan' and (m.university_id<>b.university_id or m.year<>2028 or m.name<>b.payload->>'unit'))
 or exists(select from tmp_review96 overlay where overlay.kind='ratio_links' and not exists
   (select from tmp_review96 b where b.kind='ratios' and overlay.university_id=b.university_id
   and b.fingerprint=overlay.payload->>'base_fingerprint' and b.payload->'track_ids'='[]'::jsonb
   and b.payload-'track_ids'=overlay.payload-'track_ids'-'base_fingerprint'))
 or exists(select from tmp_review96 b, jsonb_array_elements_text(b.payload->'track_ids') ids
    where b.kind in ('ratios','ratio_links') group by ids having count(*)>1)
 or exists(select from tmp_review96 b where b.kind='conditional_zeros'
    and b.payload->>'seats' is not null)
 or exists(select from tmp_review96 b where b.kind='history_extension' and not exists
    (select from tmp_review96 h where h.kind='history' and h.university_id=b.university_id
       and h.payload->>'route_id'=b.payload->>'route_id'))
 or exists(select from tmp_review96 b where b.payload @> '{"public":true}' or
   b.payload @> '{"comparison_allowed":true}' or b.payload @> '{"prediction_allowed":true}')
 then raise exception 'CONFLICTING_REVIEW_KEYS'; end if;
end $check$;
-- Schedule matches stay private, even when no existing event is found.
select count(*) possible_calendar_matches from tmp_review96 b
where b.kind='calendar' and exists(select from public.admission_schedule_events e
 where e.university_id=b.university_id and e.academic_year=2027
 and e.event_type=b.payload->'event'->>'event_type'
 and e.event_date=coalesce(left(b.payload->'event'->>'end',10),left(b.payload->'event'->>'start',10),b.payload->'event'->>'date')::date);
select kind,count(*) from tmp_review96 group by kind order by kind;

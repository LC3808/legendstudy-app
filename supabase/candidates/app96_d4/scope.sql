-- Resolve concrete goal paths through the existing catalog. Standalone manual
-- calculations do not acquire a goal, campus or track by inference.
create function app96_private.d4_scope(r jsonb, cid uuid, unit uuid, tracks uuid[])
returns boolean language plpgsql stable set search_path='' as $$
declare uid uuid:=(r->>'university_id')::uuid; campus uuid; unit_name text;
begin
 if unit is not null then
  select a.campus_id,a.name into campus,unit_name from public.admission_units a
    where a.id=unit and a.university_id=uid and a.is_active and a.year=(r->>'year')::int;
  if not found or campus is null or (cid is not null and cid<>campus) then return false; end if;
  cid:=campus;
  -- A known campus alone is not evidence of a university-specific unit formula.
  if not exists(select from jsonb_array_elements(r->'benchmarks') b
    where b->>'unit_id'=unit::text and b->>'university_id'=uid::text and b->>'revision'=r->>'revision'
      and (coalesce(cardinality(tracks),0)=0 or b->>'route_id'=any(tracks::text[])))
    and unit_name is distinct from r->>'scope' then return false; end if;
 end if;
 if cid is not null and not exists(select from public.admission_campuses c
    where c.id=cid and c.university_id=uid and c.name=any(string_to_array(r->>'campus','·')))
 then return false; end if;
 if cardinality(tracks)>0 then
  if unit is null or exists(select from unnest(tracks) tid where not exists(
    select from public.admission_tracks t where t.id=tid and t.unit_id=unit and t.is_active))
  then return false; end if;
  if not exists(select from public.admission_tracks t where t.id=any(tracks)
     and t.phase=r->>'phase' and (t.name=r->>'track' or exists(
      select from jsonb_array_elements(r->'benchmarks') b where b->>'unit_id'=unit::text and b->>'route_id'=t.id::text)))
  then return false; end if;
 end if;
 return true;
end $$;

-- Existing Track C rows are immutable here. A confirmed campus name is always
-- tied to the university. Never reinterpret a main/branch label as a location.
create table app96_private.d5_path(
 rule_id text not null, normalized text not null, unit_id uuid, track_id uuid,
 track text, unit text not null, source_hash text,
 check ((unit_id is null)=(track_id is null)));
alter table app96_private.d5_path enable row level security;
revoke all on app96_private.d5_path from public,anon,authenticated;
insert into app96_private.d5_path
 select x->>0,x->>1,(x->>2)::uuid,(x->>3)::uuid,x->>4,x->>5,x->>6
 from jsonb_array_elements($routes$@ROUTES@$routes$::jsonb) x;
create index d5_unit on app96_private.d5_path(rule_id,unit_id);
analyze app96_private.d5_path;

-- Fail closed on any divergent mapping. Preserve inactive identities, all
-- historical references and the current catalog's own IDs.
do $sites$
declare row record;
begin
 for row in select (x->>0)::uuid uid,x->>1 label,(x->>2)::uuid cid
    from jsonb_array_elements($sites5$@SITES@$sites5$::jsonb) x loop
   if exists(select from public.admission_campuses where
     (id=row.cid or (university_id=row.uid and regexp_replace(name,'[[:space:]]|캠퍼스','','g')=row.label))
     and (id,university_id,name) is distinct from (row.cid,row.uid,row.label))
    or not exists(select from public.universities where id=row.uid)
   then raise exception 'D5_CAMPUS_CONFLICT % %',row.uid,row.label; end if;
   if not exists(select from public.admission_campuses where id=row.cid) then
    insert into public.admission_campuses(id,university_id,name) values(row.cid,row.uid,row.label);
   end if;
 end loop;
end $sites$;

create function app96_private.d5_scope(r jsonb, cid uuid, unit uuid, tracks uuid[], manual text)
returns boolean language plpgsql stable set search_path='' as $$
declare uid uuid:=(r->>'university_id')::uuid; campus uuid; unit_name text;
 rid text:=r->>'id'; label text:=nullif(regexp_replace(manual,'[[:space:]]','','g'),'');
begin
 if cardinality(tracks)>5 or (unit is null and cardinality(tracks)>0) then return false; end if;
 if cid is not null and not exists(select from public.admission_campuses c where c.id=cid
      and c.university_id=uid and c.name=any(string_to_array(r->>'campus','·')))
 then return false; end if;
 if label is not null then
  return unit is null and length(label)<=120 and exists(
    select from app96_private.d5_path p where p.rule_id=rid and p.normalized=label);
 end if;
 if unit is null then return true; end if;
 select a.campus_id,a.name into campus,unit_name from public.admission_units a
  where a.id=unit and a.university_id=uid and a.is_active and a.year=(r->>'year')::int;
 if not found or (cid is not null and cid is distinct from campus) then return false; end if;
 if campus is not null then
  return app96_private.d4_scope(r,cid,unit,tracks);
 end if;
 if exists(select from unnest(tracks) tid where not exists(
   select from public.admission_tracks t where t.id=tid and t.unit_id=unit and t.is_active))
 then return false; end if;
 -- An exact source route can be selected without asserting a physical campus.
 return exists(select from app96_private.d5_path p
   join public.admission_tracks t on t.id=p.track_id and t.unit_id=p.unit_id and t.is_active
   where p.rule_id=rid and p.unit_id=$3 and p.unit=unit_name and t.name=p.track
     and t.phase=r->>'phase' and t.source_sha256=p.source_hash
     and (coalesce(cardinality(tracks),0)=0 or t.id=any(tracks)));
end $$;

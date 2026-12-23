-- Owner candidate, install before the generated seed. No grants on base tables.
create table public.admission_university_info(
 university_id uuid primary key references public.universities(id),
 region text, website text, admission_url text,
 aliases text[] not null default '{}'
);
create table public.admission_campuses(
 id uuid primary key, university_id uuid not null references public.universities(id),
 name text not null, region text, unique(university_id,name), unique(university_id,id)
);
create table public.admission_units(
 id uuid primary key, university_id uuid not null references public.universities(id),
 campus_id uuid, campus_state text not null, year int not null check(year between 1900 and 2200),
 name text not null, field text, history_group uuid, region text, scope_label text, is_active boolean not null default true,
 foreign key(university_id,campus_id) references public.admission_campuses(university_id,id),
 check ((campus_id is not null and campus_state='verified') or
        (campus_id is null and campus_state='unknown'))
);
create index admission_units_year_lookup on public.admission_units(year,university_id,campus_id) where is_active;
create table public.admission_tracks(
 id uuid primary key, unit_id uuid not null references public.admission_units(id),
 name text not null, phase text not null, category text not null, quota text,
 special boolean not null, details jsonb not null default '{}',
 url text not null, page int, kind text not null, published_on date, checked_on date not null,
 data_as_of date, source_sha256 text not null, locator jsonb not null, verification_status text not null,
 revision int not null check(revision>0), is_active boolean not null default true
);
create index admission_tracks_unit_lookup on public.admission_tracks(unit_id) where is_active;
-- Unit IDs are scoped to a year. Only reviewed historical identities can be linked.
create table public.admissions_history(
 id uuid primary key, unit_id uuid not null references public.admission_units(id),
 year int not null, dto jsonb not null check(dto->>'schema_version'='3'),
 revision int not null default 1, is_active boolean not null default true,
 unique(unit_id,year,revision)
);
create unique index admissions_current_history on public.admissions_history(unit_id,year) where is_active;

alter table public.admission_university_info enable row level security;
alter table public.admission_campuses enable row level security;
alter table public.admission_units enable row level security;
alter table public.admission_tracks enable row level security;
alter table public.admissions_history enable row level security;
revoke all on public.admission_university_info,public.admission_campuses,public.admission_units,
 public.admission_tracks,public.admissions_history from public,anon,authenticated;

create function public.admissions_catalog_rows(p_year int)
returns table(university_id uuid,name text,region text,aliases text[],website text,
 admission_url text,campus_id uuid,campus text,campus_state text,unit_id uuid,
 unit text,year int,field text,scope_label text)
language sql stable set search_path='' as $$
 with universities as (
  select u.id,u.name,i.region,coalesce(i.aliases,'{}') aliases,i.website,i.admission_url
  from public.universities u left join public.admission_university_info i on i.university_id=u.id
  where u.is_active and p_year between 1900 and 2200
 )
 select u.id,u.name,coalesce(c.region,u.region),u.aliases,u.website,u.admission_url,
  c.id,c.name,case when c.id is null then 'unspecified' else 'verified' end,
  null::uuid,null::text,p_year,null::text,null::text
 from universities u cross join lateral (
  select null::uuid id,null::text name,null::text region
  union all select id,name,region from public.admission_campuses where university_id=u.id
 ) c
 union all
 select u.id,u.name,coalesce(c.region,m.region,u.region),u.aliases,u.website,u.admission_url,
  c.id,c.name,m.campus_state,m.id,m.name,m.year,m.field,m.scope_label
 from universities u join public.admission_units m on m.university_id=u.id and m.is_active and m.year=p_year
 left join public.admission_campuses c on c.id=m.campus_id
$$;
revoke all on function public.admissions_catalog_rows(int) from public,anon,authenticated;

create function public.admissions_search(p_query text,p_year int,p_units boolean,
 p_offset int default 0,p_university_id uuid default null,p_campus_id uuid default null)
returns jsonb language sql stable security definer set search_path='' as $$
 with q as (
  select lower(btrim(coalesce(p_query,''))) keyword
  where length(coalesce(p_query,''))<=100 and p_offset between 0 and 1000000
 ), ranked as (
  select r,case when q.keyword=lower(case when p_units then r.unit else r.name end)
   or (not p_units and q.keyword=any(r.aliases)) then 0
   when starts_with(lower(case when p_units then r.unit else r.name end),q.keyword) then 1 else 2 end score
  from public.admissions_catalog_rows(p_year) r cross join q
  where (r.unit_id is not null)=p_units
   and (p_university_id is null or r.university_id=p_university_id)
   and (p_campus_id is null or r.campus_id=p_campus_id)
   and not exists (
    select 1 from regexp_split_to_table(q.keyword,'[[:space:]]+') term
    where strpos(lower(concat_ws(' ',r.name,array_to_string(r.aliases,' '),r.region,r.campus,r.unit,r.field,
     case when r.campus='GLOCAL' then '글로컬' end)),term)=0
   )
  order by score,r.unit,r.name,r.university_id,r.campus_id,r.unit_id
  limit 20 offset least(greatest(p_offset,0),1000000)
 )
 select coalesce(jsonb_agg(to_jsonb(r) order by score,(r).unit,(r).name,(r).university_id,(r).campus_id,(r).unit_id),'[]') from ranked
$$;

create function public.admissions_university_detail(p_university_id uuid,p_year int)
returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('university_id',u.id,'name',u.name,'website',i.website,'admission_url',i.admission_url,
  'campuses',coalesce((select jsonb_agg(jsonb_build_object('campus_id',c.id,'campus',c.name,'region',c.region) order by c.name)
    from public.admission_campuses c where c.university_id=u.id),'[]'),
  'sources',coalesce((select jsonb_agg(s order by s->>'title',s->>'url') from (
    select distinct jsonb_build_object('title',p_year::text||'학년도 '||t.kind,'url',t.url) s
    from public.admission_tracks t join public.admission_units m on t.unit_id=m.id
    where m.university_id=u.id and m.year=p_year and m.is_active and t.is_active and t.verification_status in ('VERIFIED','INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED')
    union
    select distinct jsonb_build_object('title',p_year::text||'학년도 공개 입결','url',src->>'url')
    from public.admissions_history h join public.admission_units m on h.unit_id=m.id
    cross join lateral jsonb_array_elements(h.dto->'sources') src
    where m.university_id=u.id and m.year=p_year and m.is_active and h.is_active and h.year=p_year
   ) docs),'[]'))
 from public.universities u left join public.admission_university_info i on i.university_id=u.id
 where u.id=p_university_id and u.is_active and p_year between 1900 and 2200
$$;
create function public.admissions_unit_detail(p_unit_id uuid,p_year int)
returns jsonb language sql stable security definer set search_path='' as $$
 select to_jsonb(r)||jsonb_build_object('tracks',coalesce((
  select jsonb_agg(to_jsonb(t) order by t.special,t.phase,position('일반' in t.name)=0,t.category,t.name,t.id)
  from public.admission_tracks t where t.unit_id=r.unit_id and t.is_active and t.verification_status in ('VERIFIED','INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED')),'[]'))
 from public.admissions_catalog_rows(p_year) r where r.unit_id=p_unit_id
$$;
create function public.admissions_public_outcomes(p_unit_id uuid,p_year int default null)
returns jsonb language sql stable security definer set search_path='' as $$
 -- Most scopes are single-year. Only an explicitly reviewed group can
 -- share history across years, and never when campus identity is missing.
 with scopes as (
  select h.year,h.dto
  from public.admissions_history h
  join public.admission_units m on m.id=h.unit_id and m.is_active
  join public.universities u on u.id=m.university_id and u.is_active
  join public.admission_units requested on requested.id=p_unit_id and requested.is_active
    and (requested.id=m.id or (requested.history_group=m.history_group
         and requested.university_id=m.university_id and requested.campus_id=m.campus_id))
  where h.is_active and m.year=h.year and (p_year is null or h.year=p_year)
 ), indexed as (
  select year,dto,
    coalesce(sum(jsonb_array_length(dto->'routes')) over prev,0)::int ri,
    coalesce(sum(jsonb_array_length(dto->'sources')) over prev,0)::int si,
    coalesce(sum(jsonb_array_length(dto->'comparison_contracts')) over prev,0)::int ci
  from scopes window prev as (order by year rows between unbounded preceding and 1 preceding)
 )
 select case (select count(*) from scopes)
 when 0 then '{"schema_version":3,"sources":[],"routes":[],"metric_rows":[],"metric_units":{},"comparison_contracts":[],"comparison":{"status":"unavailable","reason":"NO_VERIFIED_MATCH"}}'::jsonb
 when 1 then (select dto from scopes limit 1)
 else (select dto from scopes order by year desc limit 1) || jsonb_build_object(
   'routes',(select jsonb_agg(v order by year,n) from indexed,jsonb_array_elements(dto->'routes') with ordinality a(v,n)),
   'sources',(select jsonb_agg(v order by year,n) from indexed,jsonb_array_elements(dto->'sources') with ordinality a(v,n)),
   'comparison_contracts',(select jsonb_agg(v order by year,n) from indexed,jsonb_array_elements(dto->'comparison_contracts') with ordinality a(v,n)),
   'metric_units',(select jsonb_object_agg(k,v order by year) from indexed,jsonb_each(dto->'metric_units') a(k,v)),
   'metric_rows',(select jsonb_agg(jsonb_set(jsonb_set(jsonb_set(v,
         '{0}',to_jsonb(ri+(v->>0)::int)),'{4}',to_jsonb(si+(v->>4)::int)),
         '{9}',to_jsonb(ci+(v->>9)::int)) order by year,n)
       from indexed,jsonb_array_elements(dto->'metric_rows') with ordinality a(v,n))
 ) end
$$;
revoke all on function public.admissions_search(text,int,boolean,int,uuid,uuid),
 public.admissions_university_detail(uuid,int),public.admissions_unit_detail(uuid,int),
 public.admissions_public_outcomes(uuid,int) from public;
grant execute on function public.admissions_search(text,int,boolean,int,uuid,uuid),
 public.admissions_university_detail(uuid,int),public.admissions_unit_detail(uuid,int),
 public.admissions_public_outcomes(uuid,int) to anon,authenticated;

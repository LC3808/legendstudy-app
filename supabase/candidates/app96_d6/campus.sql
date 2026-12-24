-- Run once on D4 *before* D5, without changing the pinned D5 package.
begin;
set local lock_timeout='3s';
do $$begin
 if to_regclass('app96_private.d4_rules') is null or to_regclass('app96_private.d5_added') is not null
   or to_regclass('app96_private.campus_delta') is not null then raise exception 'CAMPUS_ORDER';end if;
end$$;
create table app96_private.campus_delta(id uuid primary key,university_id uuid not null,label text not null);
alter table app96_private.campus_delta enable row level security;
revoke all on app96_private.campus_delta from public,anon,authenticated;
lock table public.admission_campuses in share row exclusive mode;
do $$declare x record;begin
 for x in select (a->>0)::uuid u,a->>1 label,(a->>2)::uuid id,(a->>3)::boolean known
  from jsonb_array_elements($sites$@CAMPUS@$sites$::jsonb) a loop
  if not exists(select from public.universities where id=x.u) or
     exists(select from public.admission_campuses c where (c.id=x.id or
       (c.university_id=x.u and regexp_replace(c.name,'[[:space:]]|캠퍼스','','g')=x.label))
       and (c.id,c.university_id,c.name) is distinct from (x.id,x.u,x.label))
     then raise exception 'CAMPUS_CONFLICT %',x.id;end if;
  if not exists(select from public.admission_campuses where id=x.id) then
    if x.known then raise exception 'CAMPUS_BASE_MISSING %',x.id;end if;
    insert into app96_private.campus_delta values(x.id,x.u,x.label);
  end if;
 end loop;
end$$;
-- After D5 withdrawal the public dispatcher points to D4. Saved goals retain
-- their joins to the original rows. Only new selections need a live gate.
create function app96_private.campus_visible(cid uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select not exists(select from app96_private.campus_delta d where d.id=cid)
 or (public.account_service_allowed() is true and exists(
  select from app96_private.qa q join auth.users u on u.id=q.owner_id
  where u.id=auth.uid() and u.deleted_at is null)
  and exists(select from pg_proc where oid='public.admissions_score(jsonb)'::regprocedure
   and prosrc ~ 'app96_private[.]d[56]_score[(]'))
$$;
revoke all on function app96_private.campus_visible(uuid) from public,anon,authenticated;

-- Patch only identical call sites. Keep owner, QA checks, security attributes,
-- parameter names and grants from the target. Refuse unexpected variants.
do $guard$
declare x record; src text; patched text;
begin
 for x in select * from (values
 ('public.admissions_catalog_rows(integer)'::regprocedure,
  'from public.admission_campuses where university_id=u.id',
  ' and app96_private.campus_visible(id)'),
 ('public.admissions_university_detail(uuid,integer)'::regprocedure,
  'from public.admission_campuses c where c.university_id=u.id',
  ' and app96_private.campus_visible(c.id)'),
 ('public.admissions_goal_save(uuid,integer,uuid,integer,uuid,uuid,text,uuid[])'::regprocedure,
  'from public.admission_campuses where id=p_campus_id and university_id=p_university_id',
  ' and (app96_private.campus_visible(id) or old.campus_id=p_campus_id)')
 ) v(fn,needle,extra) loop
  select pg_get_functiondef(x.fn) into strict src;
  if cardinality(string_to_array(src,x.needle))<>2 or src like '%campus_visible(%'
    or (x.fn::text like '%goal_save%' and src not like '%old public.admissions_goals%')
    then raise exception 'CAMPUS_CONTRACT %',x.fn;end if;
  patched:=replace(src,x.needle,x.needle||x.extra);
  if x.fn='public.admissions_catalog_rows(integer)'::regprocedure then
    if cardinality(string_to_array(src,'m.is_active and m.year=p_year'))<>2 then raise exception 'CAMPUS_UNIT';end if;
    patched:=replace(patched,'m.is_active and m.year=p_year',
     'm.is_active and m.year=p_year and (m.campus_id is null or app96_private.campus_visible(m.campus_id))');
  end if;
  execute patched;
 end loop;
end $guard$;
commit;

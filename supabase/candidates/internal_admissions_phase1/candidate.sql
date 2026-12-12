-- ISOLATED CANDIDATE; requires existing universities/student_target_universities and grade RPC.
-- No production installation is implied. Owner executes a separately reviewed migration.
begin;
create table public.internal_admissions_rule_catalog (
 id uuid primary key, university_id uuid not null references public.universities(id),
 metadata jsonb not null check(jsonb_typeof(metadata)='object' and metadata->>'id'=id::text and metadata->>'university_id'=university_id::text),
 active boolean not null default true, created_at timestamptz not null default now()
);
create table public.internal_admissions_goals (
 id uuid primary key, user_id uuid not null references auth.users(id) on delete cascade,
 target_university_id uuid references public.student_target_universities(id) on delete set null,
 catalog_id uuid not null references public.internal_admissions_rule_catalog(id),
 revision integer not null check(revision>0), deleted boolean not null default false,
 created_at timestamptz not null default now()
);
create unique index internal_admissions_goal_active on public.internal_admissions_goals(user_id,catalog_id) where not deleted;
create index internal_admissions_goal_target on public.internal_admissions_goals(target_university_id);
create table public.internal_admissions_goal_revisions (
 id uuid not null references public.internal_admissions_goals(id) on delete cascade,
 revision integer not null, user_id uuid not null references auth.users(id) on delete cascade,
 target_university_id uuid not null, catalog_snapshot jsonb not null,
 recorded_at timestamptz not null default now(), primary key(id,revision)
);
create index internal_admissions_goal_revision_owner on public.internal_admissions_goal_revisions(user_id,id);
create table public.internal_admissions_goal_requests (
 user_id uuid not null references auth.users(id) on delete cascade, request_id uuid not null,
 goal_id uuid not null references public.internal_admissions_goals(id) on delete cascade,
 signature jsonb not null, result jsonb, primary key(user_id,request_id)
);
create index internal_admissions_goal_request_goal on public.internal_admissions_goal_requests(goal_id);
alter table public.internal_admissions_rule_catalog enable row level security;
create policy catalog_read on public.internal_admissions_rule_catalog for select to authenticated using(active and (select public.account_service_allowed()));
revoke all on public.internal_admissions_rule_catalog from public,anon,authenticated;
grant select on public.internal_admissions_rule_catalog to authenticated;
do $$declare t text;begin
 foreach t in array array['internal_admissions_goals','internal_admissions_goal_revisions','internal_admissions_goal_requests'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('create policy own_read on public.%I for select to authenticated using(user_id=(select auth.uid()) and (select public.account_service_allowed()))',t);
 execute format('revoke all on public.%I from public,anon,authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
 end loop;
end $$;
create function public.internal_admissions_catalog_immutable() returns trigger language plpgsql set search_path='' as $$begin
 if new.id<>old.id or new.university_id<>old.university_id or new.metadata<>old.metadata then raise exception 'CATALOG_IMMUTABLE_NEW_REVISION_REQUIRED';end if;
 return new;
end $$;
create trigger admissions_catalog_immutable before update on public.internal_admissions_rule_catalog for each row execute function public.internal_admissions_catalog_immutable();
create function public.internal_admissions_catalog() returns jsonb language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 return coalesce((select jsonb_agg(metadata order by id) from public.internal_admissions_rule_catalog where active),'[]'::jsonb);
end $$;
create function public.internal_admissions_goal_list() returns jsonb language plpgsql security definer set search_path='' as $$begin
 if auth.uid() is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 return coalesce((select jsonb_agg(jsonb_build_object('id',g.id,'revision',g.revision,'target_university_id',g.target_university_id,'catalog_id',g.catalog_id,'catalog',r.catalog_snapshot) order by g.created_at,g.id)
 from public.internal_admissions_goals g join public.internal_admissions_goal_revisions r on r.id=g.id and r.revision=g.revision
 where g.user_id=auth.uid() and not g.deleted and g.target_university_id is not null),'[]'::jsonb);
end $$;
create function public.internal_admissions_goal_save(p_id uuid,p_expected integer,p_request uuid,p_catalog_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();g public.internal_admissions_goals%rowtype;q public.internal_admissions_goal_requests%rowtype;
 c public.internal_admissions_rule_catalog%rowtype;target uuid;rev integer;result jsonb;
 sig jsonb:=jsonb_build_object('operation','save','id',p_id,'expected',p_expected,'catalog_id',p_catalog_id);
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_id is null or p_request is null or p_catalog_id is null or p_expected is null or p_expected<0 then raise exception 'INVALID_REQUEST';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,43821));
 select * into q from public.internal_admissions_goal_requests where user_id=u and request_id=p_request;
 if found then
  if q.signature<>sig then raise exception 'REQUEST_REUSED';end if;
  if exists(select 1 from public.internal_admissions_goals where id=q.goal_id and (deleted or target_university_id is null)) then raise exception 'RECORD_DELETED';end if;
  return q.result;
 end if;
 select * into g from public.internal_admissions_goals where id=p_id for update;
 if found then
  if g.user_id<>u then raise exception 'REVISION_CONFLICT';end if;
  if g.deleted or g.target_university_id is null then raise exception 'RECORD_DELETED';end if;
  if g.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
  rev:=g.revision+1;
 else
  if p_expected<>0 then raise exception 'REVISION_CONFLICT';end if;
  rev:=1;
 end if;
 select * into c from public.internal_admissions_rule_catalog where id=p_catalog_id and active;
 if not found then raise exception 'CATALOG_NOT_FOUND';end if;
 if exists(select 1 from public.internal_admissions_goals where user_id=u and catalog_id=p_catalog_id and not deleted and id<>p_id) then raise exception 'GOAL_ALREADY_EXISTS';end if;
 lock table public.student_target_universities in share row exclusive mode;
 select id into target from public.student_target_universities where user_id=u and university_id=c.university_id and status='interested' order by created_at,id limit 1 for update;
 if target is null then
  if exists(select 1 from public.student_target_universities where user_id=u and university_id=c.university_id and admission_year is null and lower(btrim(coalesce(intended_division,'')))='') then raise exception 'INTEREST_IDENTITY_CONFLICT';end if;
  if (select count(distinct university_id) from public.student_target_universities where user_id=u and status='interested')>=5 then raise exception 'INTEREST_LIMIT';end if;
  insert into public.student_target_universities(id,user_id,university_id,status,source)
  values(gen_random_uuid(),u,c.university_id,'interested','my') returning id into target;
 end if;
 insert into public.internal_admissions_goals(id,user_id,target_university_id,catalog_id,revision) values(p_id,u,target,p_catalog_id,rev)
 on conflict(id) do update set target_university_id=excluded.target_university_id,catalog_id=excluded.catalog_id,revision=excluded.revision;
 insert into public.internal_admissions_goal_revisions(id,revision,user_id,target_university_id,catalog_snapshot) values(p_id,rev,u,target,c.metadata);
 result:=jsonb_build_object('id',p_id,'revision',rev,'target_university_id',target,'catalog_id',p_catalog_id,'catalog',c.metadata);
 insert into public.internal_admissions_goal_requests(user_id,request_id,goal_id,signature,result) values(u,p_request,p_id,sig,result);
 return result;
end $$;
create function public.internal_admissions_goal_remove(p_id uuid,p_expected integer,p_request uuid) returns void language plpgsql security definer set search_path='' as $$
declare u uuid:=auth.uid();g public.internal_admissions_goals%rowtype;q public.internal_admissions_goal_requests%rowtype;
 sig jsonb:=jsonb_build_object('operation','remove','id',p_id,'expected',p_expected);
begin
 if u is null or public.account_service_allowed() is not true then raise exception 'AUTH_REQUIRED';end if;
 if p_id is null or p_request is null or p_expected is null or p_expected<1 then raise exception 'INVALID_REQUEST';end if;
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(u::text,43821));
 select * into q from public.internal_admissions_goal_requests where user_id=u and request_id=p_request;
 if found then
  if q.signature<>sig then raise exception 'REQUEST_REUSED';end if;return;
 end if;
 select * into g from public.internal_admissions_goals where id=p_id for update;
 if not found or g.user_id<>u then raise exception 'REVISION_CONFLICT';end if;
 if g.deleted or g.target_university_id is null then raise exception 'RECORD_DELETED';end if;
 if g.revision<>p_expected then raise exception 'REVISION_CONFLICT';end if;
 update public.internal_admissions_goals set deleted=true,revision=revision+1 where id=p_id;
 delete from public.internal_admissions_goal_revisions where id=p_id;
 update public.internal_admissions_goal_requests set result=null where goal_id=p_id;
 insert into public.internal_admissions_goal_requests(user_id,request_id,goal_id,signature,result) values(u,p_request,p_id,sig,null);
 -- Existing general university interest intentionally remains.
end $$;
-- Deleting a parent interest erases child goal snapshots but keeps an opaque tombstone
-- to prevent a delayed save replay from resurrecting the deleted decision.
create function public.internal_admissions_interest_erased() returns trigger language plpgsql security definer set search_path='' as $$begin
 update public.internal_admissions_goals set deleted=true,revision=revision+1 where target_university_id=old.id or (user_id=old.user_id and target_university_id is null and not deleted);
 delete from public.internal_admissions_goal_revisions where id in(select id from public.internal_admissions_goals where user_id=old.user_id and deleted);
 update public.internal_admissions_goal_requests set result=null where goal_id in(select id from public.internal_admissions_goals where user_id=old.user_id and deleted);
 return old;
end $$;
create trigger admissions_interest_erased after delete on public.student_target_universities for each row execute function public.internal_admissions_interest_erased();
revoke all on function public.internal_admissions_catalog(),public.internal_admissions_goal_list(),public.internal_admissions_goal_save(uuid,integer,uuid,uuid),public.internal_admissions_goal_remove(uuid,integer,uuid),public.internal_admissions_catalog_immutable(),public.internal_admissions_interest_erased() from public,anon,authenticated;
grant execute on function public.internal_admissions_catalog(),public.internal_admissions_goal_list(),public.internal_admissions_goal_save(uuid,integer,uuid,uuid),public.internal_admissions_goal_remove(uuid,integer,uuid) to authenticated;
commit;

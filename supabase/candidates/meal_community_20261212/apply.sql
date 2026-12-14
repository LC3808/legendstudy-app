-- Owner-reviewed candidate; never applied automatically to production.
begin;
create schema meal_private;
revoke all on schema meal_private from public,anon,authenticated;
create table meal_private.policy(singleton boolean primary key default true check(singleton),enabled boolean not null default false,max_images int not null default 3 check(max_images between 1 and 10),max_bytes int not null default 5242880 check(max_bytes between 10000 and 10485760));
insert into meal_private.policy default values;
create table public.meal_posts(id uuid primary key,author_id uuid not null references auth.users on delete cascade,nickname text not null,office_code text not null,school_code text not null,school_name text not null,body text not null default '' check(char_length(body)<=200),state text not null default 'pending' check(state in ('pending','published','hidden')),created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create index meal_posts_feed on public.meal_posts(state,created_at desc,id);
create index meal_posts_school on public.meal_posts(office_code,school_code,created_at desc);
create table public.meal_post_images(id uuid primary key,author_id uuid not null references auth.users on delete cascade,post_id uuid references public.meal_posts on delete cascade,detail_path text not null unique,feed_path text not null unique,bytes int not null check(bytes>0),ready boolean not null default false,created_at timestamptz not null default now());
create table public.meal_comments(id uuid primary key,post_id uuid not null references public.meal_posts on delete cascade,author_id uuid not null references auth.users on delete cascade,nickname text not null,school_name text not null,body text not null check(char_length(btrim(body)) between 1 and 300),hidden boolean not null default false,created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create index meal_comments_post on public.meal_comments(post_id,created_at,id);
create table public.meal_post_likes(post_id uuid references public.meal_posts on delete cascade,user_id uuid references auth.users on delete cascade,created_at timestamptz not null default now(),primary key(post_id,user_id));
create table public.meal_comment_likes(comment_id uuid references public.meal_comments on delete cascade,user_id uuid references auth.users on delete cascade,created_at timestamptz not null default now(),primary key(comment_id,user_id));
create table public.user_blocks(blocker_user_id uuid references auth.users on delete cascade,blocked_user_id uuid references auth.users on delete cascade,created_at timestamptz not null default now(),primary key(blocker_user_id,blocked_user_id),check(blocker_user_id<>blocked_user_id));
create index user_blocks_reverse on public.user_blocks(blocked_user_id,blocker_user_id);
create table public.meal_reports(id uuid primary key default gen_random_uuid(),reporter_id uuid not null references auth.users on delete cascade,post_id uuid references public.meal_posts on delete cascade,comment_id uuid references public.meal_comments on delete cascade,reason text not null check(reason in ('unrelated','privacy','abuse','spam','sexual','other')),state text not null default 'open' check(state in ('open','resolved')),created_at timestamptz not null default now(),check(num_nonnulls(post_id,comment_id)=1),unique nulls not distinct(reporter_id,post_id,comment_id));
create table meal_private.restrictions(user_id uuid primary key references auth.users on delete cascade,until_at timestamptz not null);
create table meal_private.acceptance(user_id uuid primary key references auth.users on delete cascade,version text not null,accepted_at timestamptz not null default now());
create table meal_private.cleanup(path text primary key,created_at timestamptz not null default now());
create table meal_private.audit(id bigint generated always as identity primary key,operator_id uuid references auth.users on delete set null,action text not null,target uuid,subject_id uuid references auth.users on delete set null,created_at timestamptz not null default now());
do $$declare t text;begin
 foreach t in array array['meal_posts','meal_post_images','meal_comments','meal_post_likes','meal_comment_likes','user_blocks','meal_reports'] loop
 execute format('alter table public.%I enable row level security',t);execute format('revoke all on public.%I from public,anon,authenticated',t);end loop;
 foreach t in array array['policy','restrictions','acceptance','cleanup','audit'] loop execute format('alter table meal_private.%I enable row level security',t);end loop;
end$$;
create function meal_private.author() returns uuid language plpgsql security definer set search_path='' as $$declare u uuid=auth.uid();begin
 if not account_private.allowed(u) then raise exception 'SIGN_IN_REQUIRED';end if;perform account_private.lock_subject(u);
 if exists(select 1 from meal_private.restrictions where user_id=u and until_at>now()) then raise exception 'RESTRICTED';end if;return u;end$$;
-- Adapted from Muselry 54e20f0 / 20260904_user_blocks.sql; bilateral access is LegendStudy hardening.
create function meal_private.blocked(a uuid,b uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.user_blocks where (blocker_user_id=a and blocked_user_id=b) or (blocker_user_id=b and blocked_user_id=a))
$$;
create function meal_private.visible(p public.meal_posts) returns boolean language sql stable security definer set search_path='' as $$
 select coalesce(account_private.allowed(p.author_id) and ((p.state='published' and exists(select 1 from public.meal_post_images i where i.post_id=p.id and i.ready) and not exists(select 1 from public.meal_post_images i where i.post_id=p.id and not i.ready)) or (auth.uid() is not null and p.author_id=auth.uid()) or coalesce(public.admin_operator(),false)) and not meal_private.blocked(auth.uid(),p.author_id) and not exists(select 1 from public.meal_reports r where r.reporter_id=auth.uid() and r.post_id=p.id),false)
$$;
create function meal_private.text_ok(b text) returns boolean language sql immutable set search_path='' as $$select b !~* '([[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}|01[016789][- .]?[0-9]{3,4}[- .]?[0-9]{4}|https?://|씨발|시발|병신|개새끼|죽여)' and b !~ '[[:cntrl:]]'$$;
create function meal_private.image_cleanup() returns trigger language plpgsql security definer set search_path='' as $$begin insert into meal_private.cleanup(path) values(old.detail_path),(old.feed_path) on conflict do nothing;return old;end$$;
create trigger meal_image_cleanup before delete on public.meal_post_images for each row execute function meal_private.image_cleanup();
-- One filter for posts, comments and current profile names, including legacy names.
create function meal_private.public_name(b text) returns text language sql immutable set search_path='' as $$
 select case when meal_private.text_ok(b) then nullif(btrim(b),'') end
$$;
create function meal_private.post_json(p public.meal_posts) returns jsonb language sql stable security definer set search_path='' as $$select jsonb_build_object('id',p.id,'author_id',case when auth.uid() is not null then p.author_id end,'nickname',coalesce((select meal_private.public_name(pr.display_name) from public.profiles pr where pr.id=p.author_id),'사용자'),'school_name',p.school_name,'office_code',p.office_code,'school_code',p.school_code,'body',p.body,'state',p.state,'created_at',p.created_at,'updated_at',p.updated_at,'mine',p.author_id=auth.uid(),'images',coalesce((select jsonb_agg(jsonb_build_object('id',i.id) order by i.created_at,i.id) from public.meal_post_images i where i.post_id=p.id),'[]'::jsonb),'likes',(select count(*) from public.meal_post_likes where post_id=p.id),'liked',exists(select 1 from public.meal_post_likes where post_id=p.id and user_id=auth.uid()),'comments',(select count(*) from public.meal_comments c where c.post_id=p.id and not c.hidden and account_private.allowed(c.author_id) and not meal_private.blocked(auth.uid(),c.author_id)))$$;
create function public.meal_community(p_action text,p_data jsonb default '{}'::jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid=auth.uid();target uuid;p public.meal_posts;c public.meal_comments;profile public.profiles;school text;result jsonb;n int;off int=coalesce((p_data->>'offset')::int,0);lim int=coalesce((p_data->>'limit')::int,20);ids uuid[];vbody text=coalesce(p_data->>'body','');admin boolean=false;
begin
 if off<0 or off>10000 or lim<1 or lim>50 then raise exception 'INVALID_PAGE';end if;
 if u is not null and not account_private.allowed(u) then raise exception 'ACCOUNT_UNAVAILABLE';end if;admin=coalesce(public.admin_operator(),false);
 if p_data->>'moderation'='true' and not admin then raise exception 'OPERATOR_REQUIRED';end if;
 if p_action='policy' then return (select jsonb_build_object('enabled',enabled,'max_images',max_images,'max_bytes',max_bytes,'terms','meal-v1','accepted',exists(select 1 from meal_private.acceptance where user_id=u and version='meal-v1')) from meal_private.policy);end if;
 if not (select enabled from meal_private.policy) and p_action not in ('admin_queue','moderate','restrict','resolve_report') then raise exception 'COMMUNITY_PAUSED';end if;
 if p_action='feed' then
 if coalesce(p_data->>'scope','all') not in ('all','school','mine','selected') or coalesce(p_data->>'sort','newest') not in ('newest','popular') then raise exception 'INVALID_FILTER';end if;
 if p_data->>'scope' in ('school','mine') and u is null then raise exception 'SIGN_IN_REQUIRED';end if;select * into profile from public.profiles where id=u;
 if p_data->>'scope'='school' and profile.neis_school_code is null then raise exception 'SCHOOL_REQUIRED';end if;
 select coalesce(jsonb_agg(j order by rank_likes desc,created_at desc,id desc),'[]'::jsonb) into result from (select meal_private.post_json(x) j,x.created_at,x.id,case when p_data->>'sort'='popular' then (select count(*) from public.meal_post_likes l where l.post_id=x.id) else 0 end rank_likes from public.meal_posts x where meal_private.visible(x) and (x.state='published' or (p_data->>'scope'='mine' and x.author_id=u)) and (coalesce(p_data->>'scope','all')='all' or (p_data->>'scope'='mine' and x.author_id=u) or (p_data->>'scope'='school' and x.office_code=profile.neis_office_code and x.school_code=profile.neis_school_code) or (p_data->>'scope'='selected' and x.office_code=p_data->>'office' and x.school_code=p_data->>'school')) order by rank_likes desc,x.created_at desc,x.id desc limit lim offset off)s;return result;end if;
 if p_action in ('detail','comments') then select * into p from public.meal_posts where id=(p_data->>'id')::uuid;if p.id is null or not coalesce(account_private.allowed(p.author_id),false) or (not coalesce(meal_private.visible(p),false) and not (admin and coalesce(p_data->>'moderation','false')='true')) then raise exception 'NOT_FOUND';end if;
 if p_action='detail' then return meal_private.post_json(p);end if;
 select coalesce(jsonb_agg(j order by created_at,id),'[]'::jsonb) into result from (select mc.created_at,mc.id,jsonb_build_object('id',mc.id,'author_id',case when u is not null then mc.author_id end,'nickname',coalesce((select meal_private.public_name(pr.display_name) from public.profiles pr where pr.id=mc.author_id),'사용자'),'school_name',mc.school_name,'body',mc.body,'created_at',mc.created_at,'mine',mc.author_id=u,'is_author',mc.author_id=p.author_id,'likes',(select count(*) from public.meal_comment_likes where comment_id=mc.id),'liked',exists(select 1 from public.meal_comment_likes where comment_id=mc.id and user_id=u)) j from public.meal_comments mc where mc.post_id=p.id and not mc.hidden and account_private.allowed(mc.author_id) and not meal_private.blocked(u,mc.author_id) and not exists(select 1 from public.meal_reports r where r.reporter_id=u and r.comment_id=mc.id) order by mc.created_at,mc.id limit lim offset off)s;return result;end if;
 if p_action='image' then select x.* into p from public.meal_post_images i join public.meal_posts x on x.id=i.post_id where i.id=(p_data->>'id')::uuid and i.ready;if p.id is null or not coalesce(account_private.allowed(p.author_id),false) or (not coalesce(meal_private.visible(p),false) and not (admin and coalesce(p_data->>'moderation','false')='true')) then raise exception 'NOT_FOUND';end if;return (select jsonb_build_object('path',case when p_data->>'size'='feed' then feed_path else detail_path end) from public.meal_post_images where id=(p_data->>'id')::uuid);end if;
 -- A block commits before any later interaction can pass visibility checks.
 -- Shared locks permit concurrent writes; exclusive lock serializes relationship changes.
 if p_action='block' then perform pg_advisory_xact_lock(5513,1);
 else perform pg_advisory_xact_lock_shared(5513,1);end if;
 u=meal_private.author();
 if p_action in ('like','comment_like','block') and jsonb_typeof(p_data->'value') is distinct from 'boolean' then raise exception 'INVALID_VALUE';end if;
 if p_action='accept' then insert into meal_private.acceptance(user_id,version) values(u,'meal-v1') on conflict(user_id) do update set version='meal-v1',accepted_at=now();return '{}'::jsonb;end if;
 if p_action='blocks' then return coalesce((select jsonb_agg(jsonb_build_object('id',b.blocked_user_id,'nickname',coalesce(meal_private.public_name(pr.display_name),'사용자')) order by b.created_at desc,b.blocked_user_id) from public.user_blocks b left join public.profiles pr on pr.id=b.blocked_user_id where b.blocker_user_id=u),'[]'::jsonb);end if;
 if p_action='block' then if (p_data->>'value')::boolean then insert into public.user_blocks values(u,(p_data->>'id')::uuid,now()) on conflict do nothing;else delete from public.user_blocks where blocker_user_id=u and blocked_user_id=(p_data->>'id')::uuid;end if;return '{}'::jsonb;end if;
 if p_action in ('admin_queue','moderate','restrict','resolve_report') then
 if not admin then raise exception 'OPERATOR_REQUIRED';end if;
 if p_action='admin_queue' then return jsonb_build_object('posts',coalesce((select jsonb_agg(meal_private.post_json(x)) from (select * from public.meal_posts where (coalesce(p_data->>'state','all')='all' or state=p_data->>'state') and (coalesce(p_data->>'query','')='' or strpos(lower(body||' '||nickname),lower(p_data->>'query'))>0) and (coalesce(p_data->>'school','')='' or strpos(school_name,p_data->>'school')>0) order by created_at desc,id desc limit lim offset off)x),'[]'::jsonb),'reports',coalesce((select jsonb_agg(to_jsonb(x)-'reporter_id') from (select r.*,coalesce(pp.body,cc.body) body,coalesce(pp.author_id,cc.author_id) author_id from public.meal_reports r left join public.meal_posts pp on pp.id=r.post_id left join public.meal_comments cc on cc.id=r.comment_id where r.state='open' order by r.created_at limit lim offset off)x),'[]'::jsonb));end if;
 target=(p_data->>'id')::uuid;
 if p_action='resolve_report' then update public.meal_reports set state='resolved' where id=target;
 elsif p_action='restrict' then insert into meal_private.restrictions values(target,now()+interval '7 days') on conflict(user_id) do update set until_at=excluded.until_at;
 elsif p_data->>'kind'='comment' then delete from public.meal_comments where id=target;
 else if p_data->>'decision'='restore' then update public.meal_posts set state='published',updated_at=clock_timestamp() where id=target and state='hidden' and updated_at=(p_data->>'expected_updated_at')::timestamptz and exists(select 1 from public.meal_post_images where post_id=target and ready) and not exists(select 1 from public.meal_post_images where post_id=target and not ready); if not found then raise exception 'REVIEW_CHANGED';end if;elsif p_data->>'decision'='delete' then delete from public.meal_posts where id=target;elsif p_data->>'decision'='hide' then update public.meal_posts set state='hidden',updated_at=clock_timestamp() where id=target;else raise exception 'INVALID_DECISION';end if;update public.meal_reports set state='resolved' where post_id=target;end if;
 insert into meal_private.audit(operator_id,action,target,subject_id) values(u,p_action||':'||coalesce(p_data->>'decision',''),case when p_action='restrict' then null else target end,case when p_action='restrict' then target end);return '{}'::jsonb;end if;
 if p_action in ('create','edit','comment','edit_comment') then
 if not exists(select 1 from meal_private.acceptance where user_id=u and version='meal-v1') then raise exception 'TERMS_REQUIRED';end if;
 if not meal_private.text_ok(vbody) then raise exception 'CONTENT_REJECTED';end if;select * into profile from public.profiles where id=u;
 if coalesce(btrim(profile.display_name),'')='' then raise exception 'NICKNAME_REQUIRED';end if;
 if meal_private.public_name(profile.display_name) is null then raise exception 'INVALID_PUBLIC_NAME';end if;
 select school_name into school from student_private.school_display_cache where office_code=profile.neis_office_code and school_code=profile.neis_school_code;if school is null then raise exception 'SCHOOL_REQUIRED';end if;end if;
 target=(p_data->>'id')::uuid;
 if p_action='create' then
 select array_agg(value::uuid) into ids from jsonb_array_elements_text(p_data->'images');if target is null or cardinality(ids) is null or cardinality(ids)<1 or cardinality(ids)>(select max_images from meal_private.policy) then raise exception 'IMAGE_REQUIRED';end if;
 perform pg_advisory_xact_lock(hashtextextended(target::text,5512));select * into p from public.meal_posts where id=target;
 if p.id is not null then if p.author_id<>u or p.body<>vbody or (select array_agg(id order by id) from public.meal_post_images where post_id=target)<>(select array_agg(x order by x) from unnest(ids)x) then raise exception 'IDEMPOTENCY_CONFLICT';end if;return meal_private.post_json(p);end if;
 perform 1 from public.meal_post_images where id=any(ids) for update;select count(*) into n from public.meal_post_images where id=any(ids) and author_id=u and post_id is null and ready;if n<>cardinality(ids) then raise exception 'INVALID_IMAGES';end if;
 if (select count(*) from public.meal_posts where author_id=u and created_at>now()-interval '1 hour')>=10 then raise exception 'RATE_LIMIT';end if;
 insert into public.meal_posts(id,author_id,nickname,office_code,school_code,school_name,body) values(target,u,profile.display_name,profile.neis_office_code,profile.neis_school_code,school,vbody) returning * into p;update public.meal_post_images set post_id=target where id=any(ids);update public.meal_posts set state='published' where id=target returning * into p;return meal_private.post_json(p);end if;
 if p_action in ('edit_comment','delete_comment','comment_like','report_comment') then select * into c from public.meal_comments where id=target for update;select * into p from public.meal_posts where id=c.post_id;
 if c.id is null or c.hidden or p.id is null or not coalesce(meal_private.visible(p),false) or not account_private.allowed(c.author_id) or meal_private.blocked(u,c.author_id) then raise exception 'NOT_FOUND';end if;
 else select * into p from public.meal_posts where id=target for update;if p.id is null or not coalesce(meal_private.visible(p),false) then raise exception 'NOT_FOUND';end if;end if;
 if p_action='edit' then if p.author_id<>u then raise exception 'OWNER_REQUIRED';end if;
 if p_data ? 'images' then
 select array_agg(value::uuid) into ids from jsonb_array_elements_text(p_data->'images');
 if cardinality(ids) is null or cardinality(ids)<1 or cardinality(ids)>(select max_images from meal_private.policy) then raise exception 'IMAGE_REQUIRED';end if;
 perform 1 from public.meal_post_images where id=any(ids) for update;
 select count(*) into n from public.meal_post_images where id=any(ids) and author_id=u and (post_id is null or post_id=target) and ready;
 if n<>cardinality(ids) then raise exception 'INVALID_IMAGES';end if;
 delete from public.meal_post_images where post_id=target and not(id=any(ids));
 update public.meal_post_images set post_id=target where id=any(ids);
 end if;
if not exists(select 1 from public.meal_post_images where post_id=target and ready) or exists(select 1 from public.meal_post_images where post_id=target and not ready) then raise exception 'INVALID_IMAGES';end if;
update public.meal_posts set body=vbody,state=case when state='hidden' then 'hidden' else 'published' end,updated_at=clock_timestamp() where id=target returning * into p;return meal_private.post_json(p);
 elsif p_action='delete' then if p.author_id<>u then raise exception 'OWNER_REQUIRED';end if;delete from public.meal_posts where id=target;
 elsif p_action='comment' then
 if p.state<>'published' then raise exception 'NOT_FOUND';end if;
 select * into c from public.meal_comments where id=(p_data->>'request_id')::uuid;if c.id is not null then if c.author_id<>u or c.post_id<>target or c.body<>vbody then raise exception 'IDEMPOTENCY_CONFLICT';end if;return '{}'::jsonb;end if;
 if (select count(*) from public.meal_comments where author_id=u and created_at>now()-interval '1 minute')>=5 then raise exception 'RATE_LIMIT';end if;
 insert into public.meal_comments(id,post_id,author_id,nickname,school_name,body) values((p_data->>'request_id')::uuid,target,u,profile.display_name,school,vbody);
 elsif p_action='edit_comment' then if c.author_id<>u then raise exception 'OWNER_REQUIRED';end if;update public.meal_comments set body=vbody,updated_at=now() where id=target;
 elsif p_action='delete_comment' then if c.author_id<>u then raise exception 'OWNER_REQUIRED';end if;delete from public.meal_comments where id=target;
 elsif p_action='like' then if (p_data->>'value')::boolean then insert into public.meal_post_likes values(target,u,now()) on conflict do nothing;else delete from public.meal_post_likes where post_id=target and user_id=u;end if;
 return jsonb_build_object('liked',exists(select 1 from public.meal_post_likes where post_id=target and user_id=u),'likes',(select count(*) from public.meal_post_likes where post_id=target));
 elsif p_action='comment_like' then if (p_data->>'value')::boolean then insert into public.meal_comment_likes values(target,u,now()) on conflict do nothing;else delete from public.meal_comment_likes where comment_id=target and user_id=u;end if;
 return jsonb_build_object('liked',exists(select 1 from public.meal_comment_likes where comment_id=target and user_id=u),'likes',(select count(*) from public.meal_comment_likes where comment_id=target));
 elsif p_action in ('report','report_comment') then
 if (p_action='report' and p.author_id=u) or (p_action='report_comment' and c.author_id=u) then raise exception 'SELF_REPORT_DENIED';end if;
 insert into public.meal_reports(reporter_id,post_id,comment_id,reason) values(u,case when p_action='report' then target end,case when p_action='report_comment' then target end,p_data->>'reason') on conflict do nothing;
 else raise exception 'INVALID_ACTION';end if;return '{}'::jsonb;
end$$;
revoke all on all functions in schema meal_private from public,anon,authenticated;
revoke all on function public.meal_community(text,jsonb) from public;
grant execute on function public.meal_community(text,jsonb) to anon,authenticated;
create function public.meal_media_register(p_user uuid,p_id uuid,p_bytes int) returns void language plpgsql security definer set search_path='' as $$begin
 perform account_private.lock_subject(p_user);
 if exists(select 1 from public.meal_post_images where id=p_id and (author_id<>p_user or bytes<>p_bytes)) then raise exception 'IDEMPOTENCY_CONFLICT';end if;
 if not (select enabled from meal_private.policy) then raise exception 'COMMUNITY_PAUSED';end if;
 if not account_private.allowed(p_user) or p_bytes<1 or p_bytes>(select max_bytes from meal_private.policy) or exists(select 1 from meal_private.restrictions where user_id=p_user and until_at>now()) then raise exception 'UPLOAD_DENIED';end if;
 if not exists(select 1 from meal_private.acceptance where user_id=p_user and version='meal-v1') then raise exception 'TERMS_REQUIRED';end if;
 if (select count(*) from public.meal_post_images where author_id=p_user and post_id is null)>=20 then raise exception 'UPLOAD_LIMIT';end if;
 insert into public.meal_post_images(id,author_id,detail_path,feed_path,bytes) values(p_id,p_user,p_user||'/'||p_id||'-detail.png',p_user||'/'||p_id||'-feed.png',p_bytes) on conflict(id) do nothing;
end$$;
create function public.meal_media_cleanup(p_done text[] default '{}') returns jsonb language plpgsql security definer set search_path='' as $$begin delete from meal_private.cleanup where path=any(p_done);delete from public.meal_post_images where post_id is null and created_at<now()-interval '1 day';return coalesce((select jsonb_agg(path) from (select path from meal_private.cleanup order by created_at limit 100)x),'[]'::jsonb);end$$;
revoke all on function public.meal_media_register(uuid,uuid,int),public.meal_media_cleanup(text[]) from public,anon,authenticated;
grant execute on function public.meal_media_register(uuid,uuid,int),public.meal_media_cleanup(text[]) to service_role;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values('meal-photos','meal-photos',false,5242880,array['image/png']);
create function public.meal_school_resolve(p_user uuid,p_office text,p_school text,p_name text) returns void language plpgsql security definer set search_path='' as $$begin
 if not account_private.allowed(p_user) or not exists(select 1 from public.profiles where id=p_user and neis_office_code=p_office and neis_school_code=p_school) then raise exception 'SCHOOL_CHANGED';end if;
 insert into student_private.school_display_cache values(p_office,p_school,p_name,'NEIS',now()) on conflict(office_code,school_code) do update set school_name=excluded.school_name,resolved_at=excluded.resolved_at;
end$$;
revoke all on function public.meal_school_resolve(uuid,text,text,text) from public,anon,authenticated;
grant execute on function public.meal_school_resolve(uuid,text,text,text) to service_role;
create function public.meal_media_ready(p_user uuid,p_id uuid) returns void language plpgsql security definer set search_path='' as $$begin
 if not account_private.allowed(p_user) then raise exception 'ACCOUNT_UNAVAILABLE';end if;
 update public.meal_post_images set ready=true where id=p_id and author_id=p_user;
end$$;
revoke all on function public.meal_media_ready(uuid,uuid) from public,anon,authenticated;
grant execute on function public.meal_media_ready(uuid,uuid) to service_role;
-- Defense in depth: broad existing/future permissive policies cannot expose this bucket.
create policy meal_media_gateway_only on storage.objects as restrictive for all to anon,authenticated using(bucket_id<>'meal-photos') with check(bucket_id<>'meal-photos');
notify pgrst,'reload schema';commit;

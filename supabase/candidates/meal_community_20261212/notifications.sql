-- Owner candidate. Apply after apply.sql. Existing inbox and read-state stay canonical.
begin;
set local lock_timeout='5s';
do $$begin
 if (select md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname='user_notifications_type') is distinct from '3be353ee02b16412993eb6e243075df4' or (select md5(pg_get_constraintdef(oid)) from pg_constraint where conrelid='public.user_notifications'::regclass and conname='user_notifications_target_type') is distinct from 'd3b884dcbfb17787221df8311b781bc6' then raise exception 'NOTIFICATION_TYPE_DRIFT';end if;
 if to_regclass('meal_private.notification_settings') is not null then raise exception 'ALREADY_INSTALLED';end if;
 if (select md5(pg_get_functiondef('public.user_notifications_list(integer,integer,boolean)'::regprocedure)))<>'2c29a2a9487cbd0cd0af82010498c0ff' or (select md5(pg_get_functiondef('public.user_notifications_unread_count()'::regprocedure)))<>'8178424a41dc59cc6e34d269e2997cd3' then raise exception 'NOTIFICATION_CONSUMER_DRIFT';end if;
end$$;
alter table meal_private.policy add column notifications_enabled boolean not null default false;
create table meal_private.notification_settings(user_id uuid primary key references auth.users on delete cascade,enabled boolean not null default true,comments boolean not null default true,likes boolean not null default true,school boolean not null default false,school_prompt_seen boolean not null default false,updated_at timestamptz not null default now());
create table meal_private.notification_events(notification_id uuid not null references public.user_notifications on delete cascade,actor_id uuid not null references auth.users on delete cascade,post_id uuid not null references public.meal_posts on delete cascade,comment_id uuid references public.meal_comments on delete cascade,kind text not null check(kind in ('meal_comment','meal_like','meal_school')),event_key text not null,primary key(notification_id,event_key));
create index meal_notification_actor on meal_private.notification_events(actor_id);
create index meal_notification_post on meal_private.notification_events(post_id);
alter table meal_private.notification_settings enable row level security;
alter table meal_private.notification_events enable row level security;
revoke all on meal_private.notification_settings,meal_private.notification_events from public,anon,authenticated,service_role;
alter table public.user_notifications drop constraint user_notifications_type;
alter table public.user_notifications add constraint user_notifications_type check(type in('inquiry_reply','essay_evaluation_complete','math_evaluation_complete','payment_complete','credit_grant','low_credit_notification','credit_expiry','payment_refund','account_notice','admission_schedule','dday','service_notice','badge_earned','meal_comment','meal_like','meal_school')) not valid;
alter table public.user_notifications validate constraint user_notifications_type;
alter table public.user_notifications drop constraint user_notifications_target_type;
alter table public.user_notifications add constraint user_notifications_target_type check(target_type is null or target_type in('inquiry','essay_evaluation','math_evaluation','payment_order','credit_history','essay_lab','badge','meal_post')) not valid;
alter table public.user_notifications validate constraint user_notifications_target_type;
create function public.meal_notification_settings(p_values jsonb default null) returns jsonb language plpgsql security definer set search_path='' as $$
declare u uuid=auth.uid();s meal_private.notification_settings;show_prompt boolean=false;
begin
 if not account_private.allowed(u) then raise exception 'SIGN_IN_REQUIRED';end if;
 perform account_private.lock_subject(u);
 if p_values is not null then
  if jsonb_typeof(p_values)<>'object' or exists(select 1 from jsonb_each(p_values) e where e.key not in ('enabled','comments','likes','school','claim_school_prompt') or jsonb_typeof(e.value)<>'boolean') then raise exception 'INVALID_SETTINGS';end if;
  insert into meal_private.notification_settings(user_id) values(u) on conflict do nothing;
  if p_values->>'claim_school_prompt'='true' then
   update meal_private.notification_settings set school_prompt_seen=true where user_id=u and not school_prompt_seen;
   show_prompt=found;
  end if;
  update meal_private.notification_settings set enabled=coalesce((p_values->>'enabled')::boolean,enabled),comments=coalesce((p_values->>'comments')::boolean,comments),likes=coalesce((p_values->>'likes')::boolean,likes),school=coalesce((p_values->>'school')::boolean,school),updated_at=now() where user_id=u;
 end if;
 select * into s from meal_private.notification_settings where user_id=u;
 return jsonb_build_object('enabled',coalesce(s.enabled,true),'comments',coalesce(s.comments,true),'likes',coalesce(s.likes,true),'school',coalesce(s.school,false)) || case when p_values->>'claim_school_prompt'='true' then jsonb_build_object('show_school_prompt',show_prompt) else '{}'::jsonb end;
end$$;
revoke all on function public.meal_notification_settings(jsonb) from public,anon,authenticated,service_role;
grant execute on function public.meal_notification_settings(jsonb) to authenticated;
create function meal_private.notification_allowed(recipient uuid,actor uuid,pid uuid,cid uuid,kind text) returns boolean language sql stable security definer set search_path='' as $$
 select recipient<>actor and account_private.allowed(recipient) and account_private.allowed(actor)
 and not meal_private.blocked(recipient,actor)
 and exists(select 1 from meal_private.policy where enabled and notifications_enabled)
 and coalesce((select enabled and case kind when 'meal_comment' then comments when 'meal_like' then likes else school end from meal_private.notification_settings where user_id=recipient),kind<>'meal_school')
 and exists(select 1 from public.meal_posts p where p.id=pid and p.state='published' and account_private.allowed(p.author_id) and not meal_private.blocked(recipient,p.author_id)
 and not exists(select 1 from public.meal_reports r where r.reporter_id=recipient and r.post_id=pid)
 and (kind<>'meal_school' or exists(select 1 from public.profiles pr where pr.id=recipient and pr.neis_office_code=p.office_code and pr.neis_school_code=p.school_code)))
 and (cid is null or exists(select 1 from public.meal_comments c where c.id=cid and c.post_id=pid and not c.hidden and account_private.allowed(c.author_id) and not meal_private.blocked(recipient,c.author_id) and not exists(select 1 from public.meal_reports r where r.reporter_id=recipient and r.comment_id=cid)))
$$;
create function meal_private.notification_visible(nid uuid,u uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.user_notifications n where n.id=nid and n.user_id=u and
 (n.type not in ('meal_comment','meal_like','meal_school') or exists(select 1 from meal_private.notification_events e where e.notification_id=n.id and meal_private.notification_allowed(u,e.actor_id,e.post_id,e.comment_id,e.kind))))
$$;
create function meal_private.notify(recipient uuid,actor uuid,pid uuid,cid uuid,kind text,event_key text) returns void language plpgsql security definer set search_path='' as $$
declare nid uuid;k text;
begin
 if not meal_private.notification_allowed(recipient,actor,pid,cid,kind) then return;end if;
 k=case when kind='meal_comment' then kind||':'||cid when kind='meal_school' then kind||':'||pid else kind||':'||pid||':'||coalesce(cid::text,'post')||':'||(now() at time zone 'Asia/Seoul')::date end;
 insert into public.user_notifications(user_id,type,title,body,target_type,target_id,dedupe_key)
 values(recipient,kind,case kind when 'meal_comment' then '새 댓글이 달렸어요' when 'meal_like' then '좋아요가 도착했어요' else '우리 학교 급식 자랑' end,
 case kind when 'meal_comment' then '내 급식 사진에 새 댓글이 달렸어요.' when 'meal_like' then '내 글이나 댓글에 좋아요가 모였어요.' else '우리 학교의 새로운 급식 사진을 만나 보세요.' end,'meal_post',pid,k)
 on conflict(user_id,dedupe_key) do nothing;
 select id into nid from public.user_notifications where user_id=recipient and dedupe_key=k;
 insert into meal_private.notification_events values(nid,actor,pid,cid,kind,event_key) on conflict do nothing;
 -- Existing read_at/created_at never reset by another like or retry.
end$$;
create function meal_private.notify_activity() returns trigger language plpgsql security definer set search_path='' as $$
declare pid uuid;cid uuid;actor uuid;recipient uuid;
begin
 if tg_table_name='meal_comments' then
  select author_id into recipient from public.meal_posts where id=new.post_id;
  perform meal_private.notify(recipient,new.author_id,new.post_id,new.id,'meal_comment',new.id::text);return new;
 end if;
 if tg_op='DELETE' then
  delete from meal_private.notification_events e where e.kind='meal_like' and e.actor_id=old.user_id and ((tg_table_name='meal_post_likes' and e.comment_id is null and e.post_id=(to_jsonb(old)->>'post_id')::uuid) or (tg_table_name='meal_comment_likes' and e.comment_id=(to_jsonb(old)->>'comment_id')::uuid));return old;
 end if;
 actor=new.user_id;
 if tg_table_name='meal_post_likes' then pid=new.post_id;select author_id into recipient from public.meal_posts where id=pid;
 else cid=new.comment_id;select post_id,author_id into pid,recipient from public.meal_comments where id=cid;end if;
 perform meal_private.notify(recipient,actor,pid,cid,'meal_like',actor::text);return new;
end$$;
create trigger meal_notify_comment after insert on public.meal_comments for each row execute function meal_private.notify_activity();
create trigger meal_notify_post_like after insert or delete on public.meal_post_likes for each row execute function meal_private.notify_activity();
create trigger meal_notify_comment_like after insert or delete on public.meal_comment_likes for each row execute function meal_private.notify_activity();
create function meal_private.notify_school() returns trigger language plpgsql security definer set search_path='' as $$declare u uuid;begin
 if new.state='published' and old.state='pending' then
  for u in select pr.id from public.profiles pr join meal_private.notification_settings s on s.user_id=pr.id where s.enabled and s.school and pr.neis_office_code=new.office_code and pr.neis_school_code=new.school_code loop
   perform meal_private.notify(u,new.author_id,new.id,null,'meal_school',new.id::text);
  end loop;
 end if;return new;
end$$;
create trigger meal_notify_school after update of state on public.meal_posts for each row execute function meal_private.notify_school();
create function meal_private.delete_notifications() returns trigger language plpgsql security definer set search_path='' as $$begin delete from public.user_notifications where target_type='meal_post' and target_id=old.id;return old;end$$;
create trigger meal_delete_notifications before delete on public.meal_posts for each row execute function meal_private.delete_notifications();
create function meal_private.delete_comment_notifications() returns trigger language plpgsql security definer set search_path='' as $$begin
 delete from public.user_notifications n where n.id in (select notification_id from meal_private.notification_events where comment_id=old.id);return old;
end$$;
create trigger meal_delete_comment_notifications before delete on public.meal_comments for each row execute function meal_private.delete_comment_notifications();
revoke all on all functions in schema meal_private from public,anon,authenticated,service_role;
-- Applied by notifications.sql after helpers.
create or replace function public.user_notifications_unread_count()
returns integer
language plpgsql security definer set search_path='' as $$
declare u uuid = auth.uid(); n integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    select count(*)::integer into n
      from public.user_notifications n where n.user_id = u and n.read_at is null and meal_private.notification_visible(n.id,u);
    return n;
end$$;
create or replace function public.user_notifications_list(
    p_limit integer default 20,
    p_offset integer default 0,
    p_unread_only boolean default false
) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
    u uuid = auth.uid();
    bounded integer := least(greatest(coalesce(p_limit, 20), 1), 50);
    skipped integer := least(greatest(coalesce(p_offset, 0), 0), 5000);
    items jsonb;
    unread integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    select coalesce(jsonb_agg(row_to_json(x)::jsonb order by x.created_at desc, x.id desc), '[]'::jsonb)
      into items
      from (
        select n.id, n.type, n.title, n.body, n.target_type, n.target_id,
               n.created_at, n.read_at, (n.read_at is not null) as is_read
          from public.user_notifications n
         where n.user_id = u and meal_private.notification_visible(n.id,u)
           and (not coalesce(p_unread_only, false) or n.read_at is null)
         order by n.created_at desc, n.id desc
         limit bounded offset skipped
      ) x;
    select count(*)::integer into unread
      from public.user_notifications n where n.user_id = u and n.read_at is null and meal_private.notification_visible(n.id,u);
    return jsonb_build_object(
        'dto_version', 'notification-v1',
        'as_of', clock_timestamp(),
        'limit', bounded,
        'offset', skipped,
        'unread', unread,
        'items', items
    );
end$$;

notify pgrst, 'reload schema';
commit;

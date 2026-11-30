-- REVIEW CANDIDATE ONLY. Owner approval required. Not an applied migration.
-- Reuses e2b9b61's table + four consumers; excludes ALL producers/credit/payment triggers.
-- No fake notices, grants, backfill or event production. A genuine empty table returns zero.
begin;
set local lock_timeout='5s';
do $$ begin
 if to_regclass('public.user_notifications') is not null or exists (
 select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and p.proname in ('user_notifications_list','user_notifications_unread_count','user_notification_mark_read','user_notifications_mark_all_read')) then
 raise exception 'EXISTING_NOTIFICATION_OBJECT_REVIEW_REQUIRED'; end if;
 if to_regprocedure('account_private.allowed(uuid)') is null or to_regprocedure('auth.uid()') is null then
 raise exception 'ACCOUNT_GUARD_REQUIRED'; end if;
end $$;
create table public.user_notifications (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    type text not null,
    title text not null,
    body text not null,
    target_type text,
    target_id uuid,
    dedupe_key text not null,
    created_at timestamptz not null default clock_timestamp(),
    read_at timestamptz,
    constraint user_notifications_title_len check (char_length(title) between 1 and 120),
    constraint user_notifications_body_len check (char_length(body) between 1 and 400),
    constraint user_notifications_dedupe_len check (char_length(dedupe_key) between 1 and 200),
    -- The P0 producer set, plus the types already reserved for later features so
    -- that adding a producer needs no schema change. An unknown type is still
    -- rejected: the type space is closed, not free text.
    constraint user_notifications_type check (type in (
        'inquiry_reply',
        'essay_evaluation_complete',
        'math_evaluation_complete',
        'payment_complete',
        'credit_grant',
        'low_credit_notification',
        'credit_expiry',
        'payment_refund',
        'account_notice',
        'admission_schedule',
        'dday',
        'service_notice'
    )),
    constraint user_notifications_target_type check (
        target_type is null or target_type in (
            'inquiry', 'essay_evaluation', 'math_evaluation',
            'payment_order', 'credit_history', 'essay_lab'
        )
    ),
    -- A target is a typed reference. A row id always needs its type; a type with
    -- no id means "that screen" (the Credit history, say). An arbitrary URL is
    -- not representable here, which is the point.
    constraint user_notifications_target_pair check (
        target_id is null or target_type is not null
    ),
    constraint user_notifications_read_state check (read_at is null or read_at >= created_at),
    constraint user_notifications_dedupe unique (user_id, dedupe_key)
);

comment on table public.user_notifications is
    'Canonical user notification inbox shared by LegendStudy APP and LAB. Consumer-only recovery candidate; producer integration is a separate unapproved step; read and acknowledged by the owner through public.user_notification_* RPCs. Email delivery state lives in the separate outbox tables.';
comment on column public.user_notifications.dedupe_key is
    'Producer-owned idempotency key. The unique (user_id, dedupe_key) constraint is the authority against duplicate notifications, including repeated scheduler runs and retried operator submissions.';

create index user_notifications_owner_recent
    on public.user_notifications (user_id, created_at desc, id desc);
create index user_notifications_owner_unread
    on public.user_notifications (user_id)
    where read_at is null;

-- No client role reaches the table directly. RLS is on with no policy, so the
-- default is deny, and the table privileges are revoked as a second layer.
alter table public.user_notifications enable row level security;
revoke all on table public.user_notifications from public, anon, authenticated, service_role;

-- Exactly one notification, and only the caller's own.
create function public.user_notification_mark_read(p_id uuid)
returns boolean
language plpgsql security definer set search_path='' as $$
declare u uuid = auth.uid(); touched integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    if p_id is null then raise sqlstate 'PT422' using message='INVALID_NOTIFICATION'; end if;
    update public.user_notifications
       set read_at = coalesce(read_at, clock_timestamp())
     where id = p_id and user_id = u;
    get diagnostics touched = row_count;
    return touched = 1;
end$$;
revoke all on function public.user_notification_mark_read(uuid) from public, anon, authenticated, service_role;
grant execute on function public.user_notification_mark_read(uuid) to authenticated;

-- Everything unread becomes read. Idempotent.
create function public.user_notifications_mark_all_read()
returns integer
language plpgsql security definer set search_path='' as $$
declare u uuid = auth.uid(); touched integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    update public.user_notifications
       set read_at = clock_timestamp()
     where user_id = u and read_at is null;
    get diagnostics touched = row_count;
    return touched;
end$$;
revoke all on function public.user_notifications_mark_all_read() from public, anon, authenticated, service_role;
grant execute on function public.user_notifications_mark_all_read() to authenticated;

-- Badge count. Cheap: partial index, owner-only.
create function public.user_notifications_unread_count()
returns integer
language plpgsql security definer set search_path='' as $$
declare u uuid = auth.uid(); n integer;
begin
    if u is null then raise sqlstate 'PT401' using message='UNAUTHENTICATED'; end if;
    if not account_private.allowed(u) then raise sqlstate 'PT403' using message='ACCOUNT_UNAVAILABLE'; end if;
    select count(*)::integer into n
      from public.user_notifications where user_id = u and read_at is null;
    return n;
end$$;
revoke all on function public.user_notifications_unread_count() from public, anon, authenticated, service_role;
grant execute on function public.user_notifications_unread_count() to authenticated;

-- Bounded, newest-first list. The DTO mirrors the other client contracts.
create function public.user_notifications_list(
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
         where n.user_id = u
           and (not coalesce(p_unread_only, false) or n.read_at is null)
         order by n.created_at desc, n.id desc
         limit bounded offset skipped
      ) x;
    select count(*)::integer into unread
      from public.user_notifications where user_id = u and read_at is null;
    return jsonb_build_object(
        'dto_version', 'notification-v1',
        'as_of', clock_timestamp(),
        'limit', bounded,
        'offset', skipped,
        'unread', unread,
        'items', items
    );
end$$;
revoke all on function public.user_notifications_list(integer,integer,boolean)
    from public, anon, authenticated, service_role;
grant execute on function public.user_notifications_list(integer,integer,boolean) to authenticated;


commit;

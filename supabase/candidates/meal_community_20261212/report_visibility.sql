-- APP92: reporting queues review. Only an explicit block or moderation changes visibility.
do $policy$
declare
  item record;
begin
  for item in select * from (values
    ('meal_private.visible(public.meal_posts)'::regprocedure,
     ' and not exists(select 1 from public.meal_reports r where r.reporter_id=auth.uid() and r.post_id=p.id)',
     '962b80b0e22577cc7910eb4aa003e0d6', 'fa67b4a54d784f627c057ae54922e2fa'),
    ('public.meal_community(text,jsonb)'::regprocedure,
     ' and not exists(select 1 from public.meal_reports r where r.reporter_id=u and r.comment_id=mc.id)',
     '6397780dc78007b0734e5d725c8ca05f', 'af0693b597cb9472fddca96c7ffc454f')
  ) as t(fn, predicate, old_hash, new_hash)
  loop
    if (select md5(prosrc) from pg_proc where oid=item.fn) is distinct from item.old_hash
      then raise exception 'Unexpected source for %', item.fn; end if;
    execute replace(pg_get_functiondef(item.fn), item.predicate, '');
    if (select md5(prosrc) from pg_proc where oid=item.fn) is distinct from item.new_hash
      then raise exception 'Unexpected result for %', item.fn; end if;
  end loop;
end $policy$;

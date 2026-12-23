-- Apply once with community paused. No rows, permissions or Storage paths change.
do $patch$
declare
  fn regprocedure := 'public.meal_community(text,jsonb)'::regprocedure;
  before_body text := 'return (select jsonb_build_object(''path'',case when p_data->>''size''=''feed'' then feed_path else detail_path end) from public.meal_post_images where id=(p_data->>''id'')::uuid)';
  after_body text := 'return jsonb_build_object(''id'',(p_data->>''id'')::uuid,''post_id'',p.id)';
begin
  lock table meal_private.policy in share mode;
  if exists(select from meal_private.policy where enabled)
     or (select md5(prosrc) from pg_proc where oid=fn) <> '386d784f1ebceef6ef6fe21aa33435ad'
  then raise exception 'Unexpected community policy or function version'; end if;
  execute replace(pg_get_functiondef(fn), before_body, after_body);
  if (select md5(prosrc) from pg_proc where oid=fn) <> '6397780dc78007b0734e5d725c8ca05f'
  then raise exception 'Unexpected image projection'; end if;
end $patch$;

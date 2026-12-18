-- Owner-approved source rollback only. Keep calendar column/history for recovery.
begin;
create or replace function public.my_home_configuration() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_result jsonb;
begin
  if not account_private.allowed(auth.uid()) then raise insufficient_privilege; end if;
  select jsonb_build_object('config_version', config_version, 'cards', cards, 'revision', revision, 'updated_at', updated_at) into v_result
  from public.home_configuration_revisions where user_id = auth.uid() order by revision desc limit 1;
  return v_result;
end;
$$;
create or replace function public.save_my_home_configuration(p_config jsonb, p_revision bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_owner uuid := auth.uid(); v_current jsonb; v_card jsonb; v_ids text[] := '{}'; v_revision bigint;
begin
  if v_owner is null then raise exception 'Authentication required' using errcode='28000'; end if;
  -- Same lock order as the existing account lifecycle: subject, then home.
  perform account_private.lock_subject(v_owner);
  if not account_private.allowed(v_owner) then raise insufficient_privilege; end if;
  if p_revision is null or p_revision < 0 or p_config is null or jsonb_typeof(p_config) <> 'object'
    or p_config->>'config_version' is distinct from '1' or jsonb_typeof(p_config->'cards') is distinct from 'array'
    then raise exception 'Invalid configuration' using errcode='22023'; end if;
  if pg_column_size(p_config) > 65536 or jsonb_array_length(p_config->'cards') > 100 then raise exception 'Too many cards' using errcode='22023'; end if;
  for v_card in select value from jsonb_array_elements(p_config->'cards') loop
    if jsonb_typeof(v_card->'card_id') is distinct from 'string' or not (v_card->>'card_id' ~ '^[a-z][a-z0-9_]{0,79}$')
      or jsonb_typeof(v_card->'visible') is distinct from 'boolean'
      or jsonb_typeof(v_card->'display_order') is distinct from 'number'
      or not (v_card->>'display_order' ~ '^[0-9]{1,3}$')
      or (v_card->>'card_id') = any(v_ids)
      then raise exception 'Invalid card' using errcode='22023'; end if;
    v_ids := array_append(v_ids, v_card->>'card_id');
  end loop;
  perform pg_advisory_xact_lock(hashtextextended('home-configuration:' || v_owner::text, 0));
  v_current := public.my_home_configuration();
  v_revision := coalesce((v_current->>'revision')::bigint, 0);
  -- A lost response can be retried safely without duplicating history.
  if v_current is not null and v_current->'cards' = p_config->'cards' then return v_current; end if;
  if v_revision <> p_revision then raise exception 'Configuration changed' using errcode='40001'; end if;
  insert into public.home_configuration_revisions(user_id, revision, config_version, cards)
    values(v_owner, v_revision + 1, 1, p_config->'cards');
  return public.my_home_configuration();
end;
$$;
commit;

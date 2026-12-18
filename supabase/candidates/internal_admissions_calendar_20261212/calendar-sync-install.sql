-- Owner-applied additive candidate. No admission/day_targets installation or writes.
begin;
set local lock_timeout='5s';
set local statement_timeout='30s';
do $$begin
 if md5(pg_get_functiondef('public.my_home_configuration()'::regprocedure)) <> 'dd86b20e7ef547a061a67459f6252083'
 or md5(pg_get_functiondef('public.save_my_home_configuration(jsonb,bigint)'::regprocedure)) <> '12d3286751b7bc9f11bdc1c9f2e0ff9e' then
 raise exception 'HOME_RPC_PREIMAGE_CHANGED'; end if;
end;$$;
alter table public.home_configuration_revisions add column calendar_preferences jsonb
 check(calendar_preferences is null or (jsonb_typeof(calendar_preferences)='object' and pg_column_size(calendar_preferences)<=65536));
create or replace function public.my_home_configuration() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_result jsonb;
begin
  if not account_private.allowed(auth.uid()) then raise insufficient_privilege; end if;
  select jsonb_build_object('config_version', config_version, 'cards', cards, 'revision', revision, 'updated_at', updated_at, 'calendar_preferences', calendar_preferences) into v_result
  from public.home_configuration_revisions where user_id = auth.uid() order by revision desc limit 1;
  return v_result;
end;
$$;
create or replace function public.save_my_home_configuration(p_config jsonb, p_revision bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_owner uuid := auth.uid(); v_current jsonb; v_card jsonb; v_ids text[] := '{}'; v_revision bigint; v_calendar jsonb; v_change jsonb; v_kind text; v_id text; v_item jsonb;
begin
  if v_owner is null then raise exception 'Authentication required' using errcode='28000'; end if;
  -- Same lock order as the existing account lifecycle: subject, then home.
  perform account_private.lock_subject(v_owner);
  if not account_private.allowed(v_owner) then raise insufficient_privilege; end if;
  perform pg_advisory_xact_lock(hashtextextended('home-configuration:' || v_owner::text, 0));
  v_current := public.my_home_configuration();
  v_calendar := nullif(v_current->'calendar_preferences','null'::jsonb);
  if p_config ? 'calendar_change' then
    v_change := p_config->'calendar_change';
    v_kind := v_change->>'kind'; v_id := v_change->>'id';
    if jsonb_typeof(v_change) is distinct from 'object' or v_kind is null
      or v_kind not in ('import','hide','exam_pin','school_pin') then
      raise exception 'Invalid calendar change' using errcode='22023'; end if;
    if v_kind='import' then
      -- First server snapshot wins; a stale device cannot resurrect old choices.
      if v_calendar is null or v_calendar='null'::jsonb then v_calendar:=v_change->'value'; end if;
    else
      if v_id is null or length(v_id) not between 1 and 1024 then
        raise exception 'Invalid calendar id' using errcode='22023'; end if;
      v_calendar:=coalesce(nullif(v_calendar,'null'::jsonb),'{"hidden":[],"pins":{},"examPins":[]}'::jsonb);
      if v_kind in ('hide','exam_pin') then
        if jsonb_typeof(v_change->'value') is distinct from 'boolean' then
          raise exception 'Invalid calendar choice' using errcode='22023'; end if;
        if v_kind='exam_pin' then
          v_calendar:=jsonb_set(v_calendar,'{examPins}',((v_calendar->'examPins') - v_id) ||
            case when (v_change->>'value')::boolean then jsonb_build_array(v_id) else '[]'::jsonb end);
          v_calendar:=jsonb_set(v_calendar,'{hidden}',(v_calendar->'hidden') - v_id);
        else
          v_calendar:=jsonb_set(v_calendar,'{hidden}',((v_calendar->'hidden') - v_id) ||
            case when (v_change->>'value')::boolean then jsonb_build_array(v_id) else '[]'::jsonb end);
        end if;
      else
        if jsonb_typeof(v_change->'value') not in ('object','null') or not(v_change ? 'value') then
          raise exception 'Invalid school pin' using errcode='22023'; end if;
        v_calendar:=jsonb_set(v_calendar,'{pins}',((v_calendar->'pins') - v_id) ||
          case when v_change->'value'='null'::jsonb then '{}'::jsonb else jsonb_build_object(v_id,v_change->'value') end);
        v_calendar:=jsonb_set(v_calendar,'{hidden}',(v_calendar->'hidden') - v_id);
      end if;
    end if;
    if jsonb_typeof(v_calendar) is distinct from 'object'
      or jsonb_typeof(v_calendar->'hidden') is distinct from 'array'
      or jsonb_typeof(v_calendar->'examPins') is distinct from 'array'
      or jsonb_typeof(v_calendar->'pins') is distinct from 'object'
      or pg_column_size(v_calendar)>65536 then
      raise exception 'Invalid calendar settings' using errcode='22023'; end if;
    if jsonb_array_length(v_calendar->'hidden')>512 or jsonb_array_length(v_calendar->'examPins')>512
      or (select count(*) from jsonb_object_keys(v_calendar->'pins'))>512 then
      raise exception 'Too many calendar settings' using errcode='22023'; end if;
    for v_item in select value from jsonb_array_elements((v_calendar->'hidden') || (v_calendar->'examPins')) loop
      if jsonb_typeof(v_item)<>'string' or length(v_item#>>'{}') not between 1 and 1024 then
        raise exception 'Invalid calendar ids' using errcode='22023'; end if;
    end loop;
    for v_id,v_item in select key,value from jsonb_each(v_calendar->'pins') loop
      if length(v_id) not between 1 and 1024 or jsonb_typeof(v_item)<>'object'
        or jsonb_typeof(v_item->'EVENT_NM') is distinct from 'string'
        or jsonb_typeof(v_item->'AA_YMD') is distinct from 'string'
        or not(v_item->>'AA_YMD' ~ '^[0-9]{8}$')
        or coalesce(length(v_item->>'SD_SCHUL_CODE'),0)=0
        or coalesce(length(v_item->>'ATPT_OFCDC_SC_CODE'),0)=0 then
        raise exception 'Invalid school snapshot' using errcode='22023'; end if;
    end loop;
    -- Calendar writes cannot replace another device's Home layout.
    p_config := jsonb_set(p_config,'{cards}',coalesce(v_current->'cards',p_config->'initial_cards','[]'::jsonb));
  end if;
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
  v_revision := coalesce((v_current->>'revision')::bigint, 0);
  -- A lost response can be retried safely without duplicating history.
  if v_current is not null and v_current->'cards' = p_config->'cards' and nullif(v_current->'calendar_preferences','null'::jsonb) is not distinct from v_calendar then return v_current; end if;
  if v_revision <> p_revision then raise exception 'Configuration changed' using errcode='40001'; end if;
  insert into public.home_configuration_revisions(user_id, revision, config_version, cards, calendar_preferences)
    values(v_owner, v_revision + 1, 1, p_config->'cards',v_calendar);
  return public.my_home_configuration();
end;
$$;
commit;

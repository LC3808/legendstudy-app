-- Education office plan analysis, not a final guide or a complete DGIST score.
-- Use the existing standard score engine. No conversion from a raw science mark.
create function app96_private.d4special(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 base jsonb;
 days integer := (v->>'absences')::integer;
begin
 if r->>'id' in ('d4special-dn28-sat-general','d4special-dn28-sat-support')
    and r->>'year'='2028' and r->>'stage'='plan' then
  return jsonb_build_object('score',null,'parts',jsonb_strip_nulls(jsonb_build_object(
    '영어',r->'english'->((v->>'english')::integer-1),
    '출결 감점',case when v->>'attendance'='1' then -(days + (v->>'late')::integer / 3) end)),
    'missing',to_jsonb(array_remove(array[
      case when v->>'english' is null then '영어 등급' end,
      case when coalesce(v->>'attendance','0')='0' then '출결 반영 대상 확인'
           when v->>'attendance'='1' and (days is null or v->>'late' is null) then '미인정 출결 횟수' end,
      '국어·수학·탐구 최종 산식'],null)));
 end if;
 if (r->>'id' in ('d4special-dg27-sat','d4special-dg27-sat-chip')
    and r->>'year'='2027' and r->>'stage'='plan') is not true then
  raise exception 'D4_SPECIAL_RULE';
 end if;
 base:=app96_private.special(r,v);
 if days is null or days>=10 then
  return base||jsonb_build_object('score',null,'missing',(base->'missing')||jsonb_build_array(
    case when days is null then '미인정 결석 일수'
    else '미인정 결석 10일 이상은 5점 이상 감점돼요. 정확한 감점은 대학 확인이 필요해요.' end));
 end if;
 return base||jsonb_build_object('score',null,'parts',(base->'parts')||jsonb_build_object(
   '출결 감점',case when days<=3 then 0 when days<=6 then -1 else -2 end));
end $$;
revoke all on function app96_private.d4special(jsonb,jsonb) from public,anon,authenticated;

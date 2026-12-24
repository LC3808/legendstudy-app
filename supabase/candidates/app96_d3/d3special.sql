-- Partial only. A self-reported converted mark is not a verified percentile table.
-- D2 owns the separate GIST grade deductions. Keep its stable key internally.
create function app96_private.d3special(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 base jsonb;
 parts jsonb;
 i integer;
 tier text;
 mark numeric;
 bonus numeric;
 weight numeric := (r->>'science_weight')::numeric;
begin
 if r->>'year' is distinct from '2027'
    or coalesce(r->>'supersedes','') not in ('sp-kaist27-sat','sp-gist27-sat','sp-unist27-sat')
 then raise exception 'D3_SPECIAL_RULE'; end if;
 base:=app96_private.special(r||jsonb_build_object('id',r->>'supersedes'),v);
 parts:=base->'parts';
 if v->>'table_ok'='1' and v->>'subjects_ok'='1' and v->>'sat'='1' then
  for i in 1..2 loop
   tier:=v->>('type'||i);
   mark:=(v->>('converted'||i))::numeric;
   if mark is null then continue; end if;
   if tier is null then
    base:=jsonb_set(base,'{missing}',(base->'missing')||jsonb_build_array('과탐 '||i||'의 Ⅰ·Ⅱ 구분'));
    continue;
   end if;
   bonus:=case when tier='1' then mark*(r->>'science_bonus')::numeric else 0 end;
   parts:=parts||jsonb_build_object('과탐 '||i||' 가산점(가중 전)',bonus,
                                    '과탐 '||i||' 가중점수(가산 포함)',(mark+bonus)*weight);
  end loop;
 elsif v?'converted1' or v?'converted2' then
  base:=jsonb_set(base,'{missing}',(base->'missing')||
       jsonb_build_array('해당 대학의 2027 공식 과탐 변환점수와 수능 응시 조건을 확인해 주세요.'));
 end if;
 return base||jsonb_build_object('score',null,'parts',parts);
end $$;
revoke all on function app96_private.d3special(jsonb,jsonb) from public,anon,authenticated;

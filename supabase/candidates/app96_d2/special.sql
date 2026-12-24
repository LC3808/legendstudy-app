-- Reuse combination evaluation. POSTECH II has a subject gate even if
-- Korean or English (instead of science) is used as the second area.
create function app96_private.special_minimum(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
begin
 if r->>'id'='sp-post27-ii' and v->>'calculus' is distinct from '1' then
  return jsonb_build_object('status',case when v->>'calculus'='0' then 'unmet' else 'unknown' end,
   'message','수학은 미적분 또는 기하만 인정해요. 선택과목을 확인해 주세요.','combinations','[]'::jsonb);
 end if;
 return app96_private.d_minimum(r,v);
end $$;

create function app96_private.special(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 parts jsonb:='{}'; missing text[]:='{}'; score numeric;
 c jsonb; units numeric; pts numeric; career numeric[]:='{}'; idx int; bonus numeric;
 total numeric:=0; credits numeric:=0; bad boolean:=false;
 old boolean:=r->>'year'='2027'; k text; i int; item numeric;
 en numeric:=r->'english'->>((v->>'english')::int-1);
 hi numeric:=r->'history'->>((v->>'history')::int-1);
 ko numeric:=(v->>'ko')::numeric; math numeric:=(v->>'math')::numeric;
 inquiry numeric:=(v->>'inq1')::numeric; a numeric; b numeric;
 keys text[]:=array['ko','math','inq1','inq2'];
 labels text[]:=array['국어','수학','탐구 1','탐구 2'];
begin
 if r->>'mode'='information' then
  return jsonb_build_object('score',null,'parts',parts,'missing',missing);
 end if;
 if r->>'formula'='weighted' then
  if v->>'confirmed' is distinct from '1' then
   missing:=array_append(missing,'반영 과목과 학기를 확인해 주세요.');
  end if;
  if r?'graduate' and v->>'semester' is distinct from '1' then
   missing:=array_append(missing,'9등급제 졸업자 대상이에요. 졸업예정자는 5등급제 규칙을 사용하세요.');
  end if;
  if old and v->>'semester' is null then missing:=array_append(missing,'졸업 시기'); end if;
  if jsonb_typeof(v->'courses')<>'array' or jsonb_array_length(v->'courses')>180 then
   raise exception 'D_COURSES';
  end if;
  for c in select * from jsonb_array_elements(v->'courses') loop
   if (c->>'scale'=r->>'scale' and c->>'kind' in ('rank','career')
       and c->>'year' in ('1','2','3') and c->>'term' in ('1','2')
       and jsonb_typeof(c->'credits')='number' and (c->>'credits')::numeric between .01 and 100
       and length(c->>'subject') between 1 and 30) is not true then
    bad:=true; continue;
   end if;
   if (not (r?'graduate') and (not old or v->>'semester'='0')) and c->>'year'='3' and c->>'term'='2' then continue; end if;
   -- Career bonus is independent of the four rank subject groups.
   if old and c->>'kind'='career' then
    if c->>'subject' ~ '^(체육|예술|미술|음악)([ (·/]|$)' then continue; end if;
    if coalesce(c->>'achievement','') !~ '^[A-C]$' then bad:=true; continue; end if;
    idx:=strpos('ABC',c->>'achievement')-1;
    career:=array_append(career,(r->'career'->>idx)::numeric);
    continue;
   end if;
   if not (r->'subjects' ? (c->>'subject')) then continue; end if;
   if (r->>'achievement_only')::boolean or c->>'kind'='career' then
    if coalesce(c->>'achievement','') !~ '^[A-E]$' or (r?'graduate' and c->>'achievement' not in ('A','B','C')) then bad:=true; continue; end if;
    idx:=strpos('ABCDE',c->>'achievement')-1;
    pts:=(r->'career'->>idx)::numeric;
   else
    if coalesce(c->>'grade','') !~ '^[1-9]$' or (c->>'grade')::int>(r->>'scale')::int then
     bad:=true; continue;
    end if;
    pts:=(r->'rank'->>((c->>'grade')::int-1))::numeric;
   end if;
   units:=(c->>'credits')::numeric;
   total:=total+units*pts; credits:=credits+units;
  end loop;
  if bad then missing:=array_append(missing,'등급제·과목 구분·학점·성적을 확인해 주세요.'); end if;
  if credits=0 then missing:=array_append(missing,'반영 교과의 학기별 성적'); end if;
  if cardinality(missing)=0 then
   score:=round(total/credits,2);
   parts:=jsonb_build_object('교과',score);
   if old then
    select round(score*coalesce(sum(p),0)/300,2) into bonus
      from (select unnest(career) p order by p desc limit 3) top3;
    parts:=parts||jsonb_build_object('진로 가산',bonus);
    score:=score+bonus;
   end if;
  end if;
 elsif r->>'formula'='standard' then
  if not old then labels:=array['국어','수학','통합사회','통합과학']; end if;
  for i in 1..jsonb_array_length(r->'weights') loop
   k:=keys[i]; item:=(v->>k)::numeric*(r->'weights'->>(i-1))::numeric;
   if item is null then missing:=array_append(missing,labels[i]||' 표준점수');
   else parts:=parts||jsonb_build_object(labels[i],item); total:=total+item;
   end if;
  end loop;
  if en is null then missing:=array_append(missing,'영어 등급');
  else parts:=parts||jsonb_build_object('영어',en); end if;
  if hi is null then missing:=array_append(missing,'한국사 등급');
  else parts:=parts||jsonb_build_object('한국사',hi); end if;
  if r->>'id'='sp-gist27-sat' then
   if v?'g_math' then
    idx:=(v->>'g_math')::int;
    parts:=parts||jsonb_build_object('수학 감점',case when idx<=3 then 0 else -idx-1 end);
   end if;
   for i in 1..2 loop
    idx:=(v->>('g_inq'||i))::int;
    if idx is not null and v?('type'||i) then
     parts:=parts||jsonb_build_object('과탐 '||i||' 감점',
        case when idx<=2+(v->>('type'||i))::int then 0 else -idx-1 end);
    end if;
   end loop;
  end if;
  if jsonb_array_length(r->'weights')<4 then
   missing:=array_append(missing,'과탐 변환표 확인 전에는 총점을 계산할 수 없어요.');
  end if;
  if v->>'subjects_ok' is distinct from '1' or v->>'sat' is distinct from '1' then
   missing:=array_append(missing,'수능 응시 영역과 선택과목을 확인해 주세요.');
  end if;
  if cardinality(missing)=0 then
   score:=total+en+hi;
   if r->>'id'='sp-kent28-sat' then
    parts:=parts||jsonb_build_object('수능 환산',score,'수능 반영분',score*.9);
    -- No inferred grade, even when the applicant has entered their transcript.
    if coalesce((v->>'engineering')::int,0)=0 then
     missing:=array_append(missing,'대학의 공학역량 평가 등급을 받기 전에는 수능 반영분만 확인할 수 있어요.');
     score:=null;
    else
     pts:=250-50*(v->>'engineering')::int;
     parts:=parts||jsonb_build_object('공학역량 반영분',pts*.1);
     score:=score*.9+pts*.1;
    end if;
   end if;
  end if;
 elsif r->>'formula'='percentile' then
  if v->>'sat' is distinct from '1' or (old and v->>'history_ok' is distinct from '1') then
   missing:=array_append(missing,'수능 필수 영역 응시 여부');
  end if;
  if ko is null or math is null or inquiry is null or en is null then
   missing:=array_append(missing,'국어·수학·탐구 백분위와 영어 등급');
  end if;
  if old and (r->>'stem')::boolean and v->>'calculus' is null then
   missing:=array_append(missing,'수학 선택과목');
  end if;
  if cardinality(missing)=0 then
   if old and (r->>'stem')::boolean then
    math:=math*.35*case when v->>'calculus'='1' then 1.1 else 1 end;
    a:=ko*.30+inquiry*.20+math+en; b:=ko*.20+inquiry*.30+math+en;
    score:=round(greatest(a,b),2);
    parts:=jsonb_build_object('산식 A',round(a,2),'산식 B',round(b,2),'수학',math,'영어',en);
   else
    if (r->>'stem')::boolean then ko:=ko*.20; math:=math*.35;
    else ko:=ko*.35; math:=math*.20; end if;
    score:=round(ko+math+inquiry*.25+en,2);
    parts:=jsonb_build_object('국어',ko,'수학',math,'탐구',inquiry*.25,'영어',en);
   end if;
  end if;
 else raise exception 'D_MODE';
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.special(jsonb,jsonb),app96_private.special_minimum(jsonb,jsonb)
 from public,anon,authenticated;

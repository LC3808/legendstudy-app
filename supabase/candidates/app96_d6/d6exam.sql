-- D6 CSAT score only. Never combine assessment/interview scores or estimate
-- unavailable maxima. Field domains and score year are enforced in d6_result.
create function app96_private.d6exam(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 mode text := r->>'formula'; idx int := (v->>'stream')::int;
 en numeric := (r->'english'->>((v->>'english')::int-1))::numeric;
 hi numeric := (r->'history'->>((v->>'history')::int-1))::numeric;
 parts jsonb := '{}'; missing text[] := '{}'; factors jsonb := r->'factors';
 item text; points numeric; top_score numeric; i int;
 keys text[] := array['ko','math','inq1','inq2','english'];
 labels text[] := array['국어','수학','통합사회','통합과학','영어'];
 total numeric := 0; score numeric;
begin
 if hi is not null then
   parts:=parts||jsonb_build_object(case when r#>>'{history,8}' like '-%' then '한국사 감점' else '한국사 가산점' end,hi);
   total:=hi;
 elsif jsonb_typeof(r->'history')='array' then
   missing:=array_append(missing,'한국사 등급');
 end if;
 if mode='parts' then
   if en is not null then parts:=parts||jsonb_build_object('영어 감점',en); end if;
   return jsonb_build_object('score',null,'parts',parts,'missing',array_append(missing,'최종 모집요강의 수능 환산표'));
 end if;
 if r?'variants' then
   if coalesce(idx,0) not between 1 and jsonb_array_length(r->'variants') then
     return jsonb_build_object('score',null,'parts',parts,'missing',array['모집요강의 반영 구분']);
   end if;
   factors:=r->'variants'->(idx-1);
 end if;
 if jsonb_array_length(factors) is distinct from 5 then raise exception 'D6_EXAM_FACTORS'; end if;
 if r->>'year'='2027' then labels[3]:='탐구 1'; labels[4]:='탐구 2'; end if;
 if mode='best' then labels[3]:='탐구 상위 백분위'; end if;
 labels[5]:=coalesce(r->>'en_label','영어');
 for i in 1..5 loop
   if (factors->>(i-1))::numeric=0 then continue; end if;
   item:=keys[i];
   if i=5 then points:=en;
   elsif mode='best' and i=3 then
     points:=case when v?'inq1' and v?'inq2' then greatest((v->>'inq1')::numeric,(v->>'inq2')::numeric) end;
   else points:=(v->>item)::numeric;
   end if;
   if points is null then
     missing:=array_append(missing,case when mode='best' and i=3 then '통합사회·통합과학 백분위' else labels[i] end);
     continue;
   end if;
   points:=points*(factors->>(i-1))::numeric;
   if mode='highest' and i<>5 then
     top_score:=(v->>('max_'||item))::numeric;
     if top_score is null or top_score<=0 or top_score<(v->>item)::numeric then
       missing:=array_append(missing,labels[i]||' 최고 표준점수 확인');
       continue;
     end if;
     points:=points/top_score;
   end if;
   total:=total+points;
   parts:=parts||jsonb_build_object(labels[i],round(points,6));
 end loop;
 if cardinality(missing)=0 then
   if mode='snu' then
     parts:=parts||jsonb_build_object('감점 적용 후 백분위 합',total);
     score:=round(total*(case when idx=4 then 80 else 60 end)/300,6);
   else
     score:=round(total,6);
   end if;
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.d6exam(jsonb,jsonb) from public,anon,authenticated;

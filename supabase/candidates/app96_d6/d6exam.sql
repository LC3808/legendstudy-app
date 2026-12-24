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
 q1 numeric; q2 numeric; bonus numeric:=0; region boolean:=(r->>'regional')::boolean;
 sci int:=coalesce((v->>'science_count')::int,0); is_natural boolean:=coalesce(idx>=3,false);
 kind int; grade int; raw_score int; penalty int; science_sum numeric:=0;
begin
 if hi is not null then
   parts:=parts||jsonb_build_object(case when r#>>'{history,8}' like '-%' then '한국사 감점' else '한국사 가산점' end,hi);
   total:=hi;
 elsif jsonb_typeof(r->'history')='array' then
   missing:=array_append(missing,'한국사 등급');
 end if;
 if mode='gist27' then
   for i in 1..2 loop
     item:=keys[i];
     points:=(v->>item)::numeric;
     top_score:=(v->>('max_'||item))::numeric;
     grade:=(v->>'g_math')::int;
     if points is null or top_score is null or top_score<points or top_score<=0 or (i=2 and grade is null) then
       missing:=array_append(missing,labels[i]||' 성적과 최고점 확인');
     else
       if i=2 then
         penalty:=case when grade<=3 then 0 else grade+1 end;
         points:=points-penalty;
         parts:=parts||jsonb_build_object('수학 감점(환산 전)',-penalty);
       end if;
       points:=points*(case when i=1 then 100 else 150 end)/top_score;
       total:=total+points;
       parts:=parts||jsonb_build_object(labels[i],round(points,6));
     end if;
     kind:=(v->>('subject'||i))::int;
     grade:=(v->>('g_inq'||i))::int;
     raw_score:=(v->>('science'||i))::int;
     if coalesce(kind,0)=0 or grade is null or raw_score is null then
       missing:=array_append(missing,'과탐 '||i||' 과목·점수·등급');
       continue;
     end if;
     if i=2 and mod(kind-1,4)=mod((v->>'subject1')::int-1,4) then
       missing:=array_append(missing,'서로 다른 두 분야의 과탐 과목');
       continue;
     end if;
     raw_score:=greatest(raw_score,(r->'floors'->>(kind-1))::int);
     points:=(r->'science_tables'->(kind-1)->>raw_score::text)::numeric;
     if points is null then
       missing:=array_append(missing,'과탐 '||i||' 공식 표준점수표에 없는 점수');
       continue;
     end if;
     penalty:=case when grade<=(case when kind<=4 then 2 else 3 end) then 0 else grade+1 end;
     science_sum:=science_sum+points-penalty;
     parts:=parts||jsonb_build_object('과탐 '||i||' 변환점수',points,'과탐 '||i||' 감점(환산 전)',-penalty);
   end loop;
   if en is null then missing:=array_append(missing,'영어 등급');
   else parts:=parts||jsonb_build_object('영어',en); end if;
   if v->>'sat' is distinct from '1' or v->>'subjects_ok' is distinct from '1'
      or v->>'discipline' is distinct from '1' then
     missing:=array_append(missing,'수능 응시 영역·지원 요건 확인');
   end if;
   if cardinality(missing)=0 then
     points:=science_sum*150/(r->>'science_denominator')::numeric;
     parts:=parts||jsonb_build_object('과학탐구',round(points,6));
     score:=round(total+points+en,6);
   end if;
   return jsonb_build_object('score',score,'missing',missing,'parts',parts);
 end if;
 if mode='dkmed' then
   if en is not null then parts:=parts||jsonb_build_object('영어',en*1.5);
   else missing:=array_append(missing,'영어 등급'); end if;
   if v?'inq2' then parts:=parts||jsonb_build_object('통합과학',(v->>'inq2')::numeric*2);
   else missing:=array_append(missing,'통합과학 백분위'); end if;
   return jsonb_build_object('score',null,'parts',parts,'missing',array_append(missing,'국어·수학 표준점수 환산 기준'));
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
 if mode in ('ssu27','pnu27') then
   q1:=(r->'lookup27'->>((v->>'inq1')::int))::numeric;
   q2:=(r->'lookup27'->>((v->>'inq2')::int))::numeric;
   if jsonb_array_length(r->'lookup27') is distinct from 101 then raise exception 'D6_TABLE'; end if;
 end if;
 if mode='pnu27' then
   if q1 is null or q2 is null then
     missing:=array_append(missing,'탐구 2과목 백분위');
   else
     points:=trunc((q1+q2)*(factors->>2)::numeric,4);
     parts:=parts||jsonb_build_object('탐구 환산점수',points);
     total:=total+points;
   end if;
   if r?'variants' and (r?'pnu_med' or (region and idx>=2) or (not region and idx in (3,4))) then
     if sci=0 or (not r?'pnu_med' and idx=3 and sci=1) then
       missing:=array_append(missing,'해당 자연계열 과학탐구 응시 조건 확인');
     elsif sci=3 and q1 is not null and q2 is not null then
       bonus:=trunc(q1*0.05,4)+trunc(q2*0.05,4);
       total:=total+bonus;
       parts:=parts||jsonb_build_object('과학탐구 가산점',bonus);
     end if;
   end if;
 end if;
 for i in 1..5 loop
   if mode='pnu27' and i in (3,4) then continue; end if;
   if (factors->>(i-1))::numeric=0 then continue; end if;
   item:=keys[i];
   if i=5 then points:=en;
   elsif mode='ssu27' and i in (3,4) then
     points:=case when i=3 then q1 else q2 end;
     kind:=coalesce((v->>('kind'||(i-2)))::int,0);
     if kind=0 then
       missing:=array_append(missing,labels[i]||' 응시 영역');
     elsif kind=(case when is_natural then 2 else 1 end) and points is not null then
       bonus:=bonus+(v->>item)::numeric*0.03;
     end if;
   elsif mode='best' and i=3 then
     points:=case when v?'inq1' and v?'inq2' then greatest((v->>'inq1')::numeric,(v->>'inq2')::numeric) end;
   else points:=(v->>item)::numeric;
   end if;
   if points is null then
     missing:=array_append(missing,case when mode='best' and i=3 then '통합사회·통합과학 백분위' else labels[i] end);
     continue;
   end if;
   points:=points*(factors->>(i-1))::numeric;
   if mode='ssu27' and i in (3,4) then
     points:=points/(r->'lookup27'->>100)::numeric;
   elsif (mode='highest' and i<>5) or (mode='ssu27' and i<=2) then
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
 if mode='ssu27' then
   if is_natural then
     if coalesce((v->>'math_type')::int,0)=0 then
       missing:=array_append(missing,'수학 선택 과목');
     elsif v->>'math_type'='2' and v?'math' then
       bonus:=bonus+(v->>'math')::numeric*(case when idx=3 then 0.07 else 0.05 end);
     end if;
   end if;
   if bonus>0 then
     parts:=parts||jsonb_build_object('선택 과목 가산점',bonus);
     total:=total+bonus;
   end if;
 end if;
 if cardinality(missing)=0 then
   if mode='pnu27' then total:=least(1000,trunc(total,4)); end if;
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

create function app96_private.d6exam_minimum(r jsonb,v jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select case when v->>'stream' in ('1','2') then
   app96_private.x28_minimum(
     r||jsonb_build_object('minimum',jsonb_build_array(r->'minimum'->((v->>'stream')::int-1))),
     v||jsonb_build_object('g_en',v->'english'))
 else jsonb_build_object('status','unknown','message','의예과 또는 치의예과를 선택하세요.','combinations','[]'::jsonb)
 end
$$;
revoke all on function app96_private.d6exam_minimum(jsonb,jsonb) from public,anon,authenticated;

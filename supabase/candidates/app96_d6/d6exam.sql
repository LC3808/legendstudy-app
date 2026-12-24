-- Shared 2027 inquiry conversion. Official tables are private, keyed by
-- percentile and (where relevant) inquiry domain or admission group.
create function app96_private.d6exam_table27(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 family text:=r->>'table_id'; program text:=r->>'program';
 a numeric:=(v->>'ko')::numeric; b numeric:=(v->>'math')::numeric;
 en numeric:=(r->'english'->>((v->>'english')::int-1))::numeric;
 hist numeric:=(r->'history'->>((v->>'history')::int-1))::numeric;
 ca int:=coalesce((v->>'stream')::int,0); sitting int:=coalesce((v->>'sitting')::int,0);
 art boolean:=family='ewha' and program='art';
 use_k boolean:=not art or sitting<>4;
 use_m boolean:=(not art or sitting<>3) and not (family='ku' and ca=6);
 use_q boolean:=(not art or sitting<>2) and not (family='ku' and ca=5)
                and not (family='uos' and program='sport');
 q numeric:=0; boosted numeric:=0; mark numeric; amount numeric; factor numeric;
 h1 numeric; h2 numeric; va numeric; vb numeric; vq numeric; best numeric; other numeric;
 i int; group_id int; domain_id int; pct int;
 parts jsonb:='{}'; missing text[]:='{}'; score numeric;
begin
 if family='hy' then
   -- Hanyang guide pp.38–40. Convert the 1,000-point English and
   -- Korean history tables once. Korean, math and inquiry in the Dec 24
   -- notice already use the final 900-point CSAT allocation.
   en:=en*.9;
   hist:=hist*.9;
 end if;
 if art then
   if v->>'english'='10' then en:=0; end if;
   if sitting=0 then missing:=array_append(missing,'응시한 영역'); end if;
 end if;
 if use_k and a is null then missing:=array_append(missing,'국어 표준점수'); end if;
 if use_m and b is null then missing:=array_append(missing,'수학 표준점수'); end if;
 if en is null then missing:=array_append(missing,'영어 등급');
 else parts:=parts||jsonb_build_object(case when family='ewha' and not art then '영어 환산(100점 기준)' else '영어' end,en); end if;
 if not art then
   if hist is null then missing:=array_append(missing,'한국사 등급');
   else parts:=parts||jsonb_build_object(case when family='hufs' then '한국사 감점' else '한국사' end,hist); end if;
 end if;
 if (family in ('cau','hy','sg','ku') or (family='knu' and program='general') or (family='hufs' and program='b')) and ca=0 then
   missing:=array_append(missing,'모집단위 구분');
 end if;
 if family='cau' and program='general' and coalesce((v->>'group27')::int,0)=0 then
   missing:=array_append(missing,'모집군');
 end if;
 if use_q then
   for i in 1..2 loop
     pct:=(v->>('inq'||i))::int;
     domain_id:=coalesce((v->>('kind'||i))::int,0);
     if pct is null or (family not in ('hufs','sg','ku') and domain_id=0) then
       missing:=array_append(missing,'탐구 '||i||' 영역·백분위');
       continue;
     end if;
     group_id:=case when family in ('ewha','uos') then domain_id-1
                    when family='sg' then greatest(0,ca-1)
                    when family='hy' and ca in (2,4) then 2
                    when family='hy' and ca=5 then 3
                    when family='hy' and program='hum' then 1
                    when family='cau' and v->>'group27'='2' then 1 else 0 end;
     mark:=(r->'lookup27'->group_id->>pct)::numeric;
     if mark is null then raise exception 'D6_INQUIRY_TABLE'; end if;
     if family='knu' and program='mobile' and domain_id<>2 then
       missing:=array_append(missing,'모바일AI공학전공 과탐 2과목 필수');
     end if;
     if family in ('ewha','uos') then
       mark:=mark/(r->'lookup27'->group_id->>100)::numeric;
     end if;
     factor:=case
       when family='uos' and ((program in ('hum1','hum2') and v->>'kind1'='1' and v->>'kind2'='1')
                          or (program='nat' and v->>'kind1'='2' and v->>'kind2'='2')) then 1.03
       when family='ewha' and program in ('nat','nursing') and domain_id=2 then 1.06
       when family='hy' and program='nat' and ca=1 and domain_id=2 then 1.01
       when family='hy' and program='nat' and ca=2 and domain_id=2 then 1.03
       when family='knu' and ca in (2,4) and domain_id=2 then 1.05
       when family='cau' and ((ca=1 and domain_id=1) or (ca=3 and domain_id=2)) then 1.05
       else 1 end;
     q:=q+mark;
     boosted:=boosted+mark*factor;
     if i=1 then h1:=mark*factor; else h2:=mark*factor; end if;
   end loop;
 end if;
 if cardinality(missing)>0 then
   return jsonb_build_object('score',null,'parts',parts,'missing',missing);
 end if;
 if family='ewha' then
   if (use_k and a>139) or (use_m and b>139) then
     missing:=array_append(missing,'2027학년도 국어·수학 최고점 139점 확인');
   elsif art then
     -- No phantom zero for a missing sitting. Only explicitly sat pairs compete.
     best:=greatest(case when sitting in (1,2) then (a+b)/139 end,
                    case when sitting in (1,3) then a/139+q/2 end,
                    case when sitting in (1,4) then b/139+q/2 end);
     score:=round(best*300+en,5);
     parts:=parts||jsonb_build_object('상위 두 영역',round(best*300,5));
   else
     best:=((a+b)*300/139)+q*100+en*2+
        coalesce((r->'human_history'->>((v->>'history')::int-1))::numeric,hist);
     other:=(a*250+b*300)/139+boosted*125+en*2+hist;
     if program in ('pharmacy','nursing') then
       parts:=(parts-'한국사')||jsonb_build_object('인문 기준',round(best,5),'자연 기준',round(other,5));
       score:=round(greatest(best,other),5);
     else
       score:=round(case when program='hum' then best else other end,5);
       parts:=parts||jsonb_build_object('탐구',round(case when program='hum' then q*100 else boosted*125 end,5));
     end if;
   end if;
 elsif family='sg' then
   best:=round(a*1.1+b*1.3+q*.6+en+hist,2);
   other:=round(a*1.3+b*1.1+q*.6+en+hist,2);
   score:=greatest(best,other);
   parts:=parts||jsonb_build_object('A형',best,'B형',other);
 elsif family='uos' then
   va:=a*(case program when 'nat' then 300 when 'sport' then 200 else 350 end)/139;
   vb:=b*(case program when 'nat' then 400 when 'hum1' then 350 when 'hum2' then 250 else 175 end)/139;
   vq:=boosted*(case program when 'hum1' then 75 when 'sport' then 0 else 100 end);
   score:=round(va+vb+vq+en+hist,6);
   parts:=parts||jsonb_build_object('국어',round(va,6),'수학',round(vb,6));
   if use_q then parts:=parts||jsonb_build_object('탐구',round(vq,6)); end if;
   va:=null;
 elsif family='ku' then
   if ca in (4,5,6) then
     best:=greatest(case when use_m then b end,case when use_q then q end);
     score:=round((a*.45+best*.30+en*.25)*600/200+hist,3);
     parts:=parts||jsonb_build_object('수학·탐구 반영점수',best*.30*3);
   else
     best:=round((a*.40+b*.30+q*.20+en*.10)*1000/200+hist,3);
     other:=round((a*.30+b*.40+q*.20+en*.10)*1000/200+hist,3);
     score:=case ca when 1 then best when 2 then other when 3 then greatest(best,other) end;
     if ca=3 then parts:=parts||jsonb_build_object('언어중심',best,'수리중심',other); end if;
   end if;
 elsif family='hy' then
   if a>139 or b>139 then
     missing:=array_append(missing,'2027학년도 국어·수학 최고점 139점 확인');
   else
     va:=a*(case when program='nat' then 225 else 315 end)/139;
     vb:=b*(case when program='nat' then 360 when ca>2 then 315 else 270 end)/139;
     vq:=(greatest(h1,h2)*1.2+least(h1,h2)*0.8)
         *(case when program='hum' and ca>2 then 180 else 225 end)
         /(2*(r->'lookup27'->group_id->>100)::numeric);
     score:=round(va+vb+vq+en+hist,6);
     va:=round(va,6); vb:=round(vb,6); vq:=round(vq,6);
   end if;
 elsif family='hufs' then
   if v->>'max_ko' is null or v->>'max_math' is null or
      (v->>'max_ko')::numeric<a or (v->>'max_math')::numeric<b then
     missing:=array_append(missing,'국어·수학 최고 표준점수 확인');
   else
     va:=trunc(trunc(a/(v->>'max_ko')::numeric,6)*(case when ca=2 then 200 else 300 end),6);
     vb:=trunc(trunc(b/(v->>'max_math')::numeric,6)*(case when program='a' then 300 else 350 end),6);
     vq:=trunc(trunc(q/(2*(r#>>'{lookup27,0,100}')::numeric),6)*(case when ca=2 then 300 else 200 end),6);
     score:=va+vb+vq+en+hist;
   end if;
 elsif family='cau' then
   va:=round(a*(case when program='art' or ca=1 then 1.75 else 1.5 end),3);
   vb:=round(b*(case when program='art' or ca=1 then 1.5 when ca=2 then 2 else 1.75 end),3);
   vq:=round(boosted*(case when program='general' and ca=2 then 1.5 else 1.75 end),3);
   score:=round((va+vb+vq+en+hist)*(case when program='art' and ca=1 then .8 else .9 end),3);
   if not (program='art' and ca=1) and v->>'attendance27'='1' and v?'absences' then
     amount:=case when (v->>'absences')::int<=4 then 100 when (v->>'absences')::int<=9 then 99.5 else 99 end;
     parts:=parts||jsonb_build_object('출결(수능과 별도)',amount,'수능과 출결 합계',score+amount);
   end if;
 elsif family='knu' then
   va:=a*(case ca when 1 then 1.5 when 2 then 1 when 0 then 1 else 1.25 end);
   vb:=b*(case ca when 1 then 1 when 2 then 1.5 when 0 then 1.5 else 1.25 end);
   vq:=boosted;
   score:=round((va+vb+en+vq)*1000/800+hist,3);
 else raise exception 'D6_UNKNOWN_INQUIRY';
 end if;
 if va is not null then
   parts:=parts||jsonb_build_object('국어',va,'수학',vb,'탐구',vq);
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.d6exam_table27(jsonb,jsonb) from public,anon,authenticated;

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
 if mode='table27' then return app96_private.d6exam_table27(r,v); end if;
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
 if mode='ginue' then
   -- The history penalty is against 1,000, never the 900-point CSAT component.
   hi:=0;
   if r?'history_total' then
     hi:=(r->'history_total'->>((v->>'history')::int-1))::numeric;
     if hi is null then missing:=array_append(missing,'한국사 등급');
     else parts:=parts||jsonb_build_object('한국사 감점(총점 기준)',hi); end if;
   end if;
   if v?'absences' and v?'late_count' then
     grade:=(v->>'absences')::int+(v->>'late_count')::int/3;
     points:=(array[100,99,98,97,96,95,94,92,90])[least(9,1+(grade+1)/3)];
     parts:=parts||jsonb_build_object('출결(수능과 별도)',points);
     if cardinality(missing)=0 then
       parts:=parts||jsonb_build_object('출결 반영 총점(1,000점 만점)',total+points+hi);
     end if;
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

-- The 2028 general program has independent school and CSAT components.
-- Keep available components visible when either side is incomplete.
create function app96_private.d6_combined(r jsonb,v jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select jsonb_build_object('score',(school->>'score')::numeric+(exam->>'score')::numeric,
     'parts',(school->'parts')||(exam->'parts'),'missing',(school->'missing')||(exam->'missing'))
 from (select app96_private.d6_checked_terms(r,v) school, app96_private.d6exam(r->'exam_part',v) exam) x
$$;
revoke all on function app96_private.d6_combined(jsonb,jsonb) from public,anon,authenticated;

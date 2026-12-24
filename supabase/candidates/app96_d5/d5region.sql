-- Private plan calculations. Keeps the original minimum tables and keys.
create function app96_private.d5region_minimum(r jsonb,v jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select app96_private.x28_minimum(r,v)
$$;

create function app96_private.d5region(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 policy text:=r->>'formula'; scale int:=(r->>'scale')::int; maximum numeric:=(r->>'maximum')::numeric;
 c jsonb; k text; subject text; a text; grade int; credit numeric; p numeric;
 invalid boolean:=false; missing text[]:='{}'; parts jsonb:='{}';
 weighted numeric:=0; units numeric:=0; score numeric; days int; bonus int;
 terms text[]:='{}'; seen text[]:='{}'; picks jsonb:='[]'; total numeric; variance numeric;
 rate numeric; z numeric; level int; fusion boolean:=false; bad_rate boolean:=false;
 group_no int:=coalesce((v->>'department')::int,1)-1; idx int; share numeric;
 sums numeric[]:=array[0,0,0,0,0]; hours numeric[]:=array[0,0,0,0,0];
 elective boolean; subject_name text;
 pe boolean:=v->>'department'='1'; m numeric;
begin
 if policy is null or policy not in ('relative_mean','rank_attendance','rank_only','rank_share','subject_share','career_attendance','choice_attendance','pair_distribution')
  then raise exception 'D5_REGIONAL_FORMULA'; end if;
 if v?'courses' and (jsonb_typeof(v->'courses') is distinct from 'array' or jsonb_array_length(v->'courses')>180)
  then raise exception 'D_COURSES'; end if;
 if v->>'confirmed' is distinct from '1' then missing:=array_append(missing,'반영할 학기와 과목을 확인해 주세요.'); end if;
 if r->'fields' @> '[{"key":"department"}]' and (v?'department' and group_no between 0 and coalesce(jsonb_array_length(r->'weights'),2)-1) is not true
  then missing:=array_append(missing,'지원 모집단위를 선택해 주세요.'); end if;
 if pe and policy='rank_share' then maximum:=800; end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  subject:=c->>'subject';
  if (c->>'scale'=r->>'scale' and c->>'kind' in ('rank','career') and c->>'year' in ('1','2','3')
      and c->>'term' in ('1','2') and length(subject) between 1 and 30 and jsonb_typeof(c->'credits')='number'
      and (c->>'credits')::numeric between .01 and 100) is not true then invalid:=true; continue; end if;
  if ((c->>'year')::int-1)*2+(c->>'term')::int>(r->>'semesters')::int or
     (not (r->'subjects' ? subject)
      and not (policy='career_attendance' and coalesce(pe,false) and subject in ('기타','제2외국어','한문','제2외국어/한문'))
      and not (policy='pair_distribution' and subject not in ('예술','음악','미술','체육','교양')))
    then continue; end if;
  if pe and ((policy='rank_share' and subject='수학') or (policy='rank_only' and subject='과학')) then continue; end if;
  k:=jsonb_build_array(c->>'year',c->>'term',subject,regexp_replace(c->>'name','[[:space:]]','','g'))::text;
  if k=any(seen) or coalesce(c->>'name','') !~ '[^[:space:]]' then invalid:=true; continue; end if;
  seen:=array_append(seen,k);
  k:=concat(c->>'year',c->>'term');
  if not k=any(terms) then terms:=array_append(terms,k); end if;
  credit:=(c->>'credits')::numeric;
  a:=c->>'achievement'; grade:=null;
  if c->>'grade' is not null then
   if (jsonb_typeof(c->'grade')='number' and c->>'grade' ~ '^[1-9]$' and (c->>'grade')::int<=scale)
     is not true then invalid:=true; continue; end if;
   grade:=(c->>'grade')::int-1;
  end if;
  elective:=coalesce(c->>'category' in ('career','convergence'),false);
  if policy='subject_share' then
   if grade is null or scale=5 then
    if coalesce(a,'') !~ (case when scale=5 then '^[A-E]$' else '^[A-C]$' end)
     then invalid:=true; continue; end if;
    p:=(r->'career'->>(strpos('ABCDE',a)-1))::numeric;
    if grade is not null then p:=.8*(r->'rank'->>grade)::numeric+.2*p; end if;
   else p:=(r->'rank'->>grade)::numeric; end if;
   idx:=array_position(array['국어','수학','영어','사회','과학','한국사'],subject);
   if idx=6 then idx:=4; end if;
   sums[idx]:=sums[idx]+credit*p;
   hours[idx]:=hours[idx]+credit;
  elsif policy='career_attendance' then
   if elective then
    if coalesce(a,'') !~ '^[A-E]$' then invalid:=true; continue; end if;
    picks:=picks||jsonb_build_array(r->'career'->(strpos('ABCDE',a)-1));
   end if;
   if grade is null then continue; end if;
   p:=(r->'rank'->>grade)::numeric;
  elsif policy='choice_attendance' then
   if grade is null or elective or c->>'name' like '과학탐구실험%' then
    if coalesce(a,'') !~ '^[A-E]$' then invalid:=true; continue; end if;
    grade:=strpos('ABCDE',a)-1;
   end if;
   p:=(r->'rank'->>grade)::numeric;
  elsif policy='pair_distribution' then
   if scale=5 and c->>'category'='convergence' and subject in ('사회','과학') then
    if coalesce(a,'') !~ '^[A-E]$' then invalid:=true; continue; end if;
    if a='A' then grade:=0;
    else
     -- CNU uses just two adjacent bands, not the full lower tail.
     if app96_private.d4_band(c->'distribution',a,true) is null then bad_rate:=true; continue; end if;
     rate:=(c->'distribution'->>a)::numeric+
      coalesce((c->'distribution'->>substr('ABCDE',strpos('ABCDE',a)+1,1))::numeric,0);
     grade:=case when rate>90 then 0 when rate>66 then 1 when rate>34 then 2 when rate>10 then 3 else 4 end;
    end if;
   elsif scale=9 and grade is null and c->>'kind'='career' then
    grade:=app96_private.d4_band(c->'distribution',a,false);
    if grade is null then bad_rate:=true; continue; end if;
   elsif grade is null then
    if c->>'name' like '과학탐구실험%' then continue; end if;
    invalid:=true; continue;
   end if;
   p:=(r->'rank'->>grade)::numeric;
   if scale=5 then
    if coalesce(a,'') !~ '^[A-E]$' then invalid:=true; continue; end if;
    p:=p+(r->'career'->>(strpos('ABCDE',a)-1))::numeric;
   end if;
  elsif policy='relative_mean' then
   if (scale=5 and c->>'category'='convergence') or (scale=9 and grade is null and c->>'kind'='career') then
    if (scale=5 and coalesce(a,'') !~ '^[A-E]$') or (scale=9 and coalesce(a,'') !~ '^[A-C]$')
     then invalid:=true; continue; end if;
    p:=(r->'career'->>(strpos('ABCDE',a)-1))::numeric;
    picks:=picks||jsonb_build_array(jsonb_build_object('p',p,'cr',credit));
    continue;
   elsif scale=9 then
    if grade is null then invalid:=true; continue; end if;
    p:=(r->'rank'->>grade)::numeric;
   else
    -- Jeju 2028 pp.39–40. Round each variance contribution and SD
    -- to tenths. The relative score itself is rounded to two decimals.
    if (jsonb_typeof(c->'raw')='number' and (c->>'raw')::numeric between 0 and 100 and
        jsonb_typeof(c->'mean')='number' and (c->>'mean')::numeric between 0 and 100 and
        jsonb_typeof(c->'distribution')='object' and
        (c->'distribution')-array['A','B','C','D','E']='{}') is not true then bad_rate:=true; continue; end if;
    m:=(c->>'mean')::numeric; total:=0; variance:=0;
    for j in 0..4 loop
     k:=substr('ABCDE',j+1,1);
     if jsonb_typeof(c->'distribution'->k) is distinct from 'number' then bad_rate:=true; exit; end if;
     rate:=(c->'distribution'->>k)::numeric;
     if rate not between 0 and 100 then bad_rate:=true; exit; end if;
     total:=total+rate;
     variance:=variance+round(power((r->'mids'->>j)::numeric-m,2)*rate/100,1);
    end loop;
    if bad_rate or total<>100 or variance<=0 then bad_rate:=true; continue; end if;
    z:=round(((c->>'raw')::numeric-m)/round(sqrt(variance),1)+.1,2);
    level:=0;
    while level<8 and z<(r->'bounds'->>level)::numeric loop level:=level+1; end loop;
    p:=(r->'rank'->>level)::numeric;
   end if;
  else
   if policy='rank_share' and c->>'category'='convergence' and subject in ('사회','과학')
    then fusion:=true; continue; end if;
   if grade is null then
    if policy='rank_share' or c->>'kind'='rank' then invalid:=true; end if;
    continue;
   end if;
   p:=(r->'rank'->>grade)::numeric;
   if policy='rank_attendance' and scale=9 then p:=p+(r->'career'->>grade)::numeric;
   elsif policy in ('rank_attendance','rank_share') then
    if coalesce(a,'') !~ '^[A-E]$' then invalid:=true; continue; end if;
    if policy='rank_attendance' then p:=p+(r->'career'->>(strpos('ABCDE',a)-1))::numeric;
    else p:=.8*p+.2*(r->'rank'->>(strpos('ABCDE',a)-1))::numeric; end if;
   end if;
  end if;
  weighted:=weighted+p*credit;
  units:=units+credit;
 end loop;
 if invalid then missing:=array_append(missing,'교과별 등급·성취도·학점과 중복 입력을 확인해 주세요.'); end if;
 if bad_rate then missing:=array_append(missing,'원점수·과목 평균·성취도별 분포 비율(합계 100%)을 확인해 주세요.'); end if;
 if fusion then missing:=array_append(missing,'사회·과학 융합선택의 최소 학점 기준을 대학에 확인해 주세요.'); end if;
 if policy='relative_mean' then
  if cardinality(terms)<2 then missing:=array_append(missing,'국내 고교 2개 학기 이상 성적'); end if;
  if scale=5 and jsonb_array_length(picks)<>3 then missing:=array_append(missing,'반영할 융합선택 3과목'); end if;
  for c in select value from jsonb_array_elements(picks)
    order by (value->>'p')::numeric desc, (value->>'cr')::numeric desc limit 3 loop
   units:=units+(c->>'cr')::numeric;
   weighted:=weighted+(c->>'p')::numeric*(c->>'cr')::numeric;
  end loop;
 end if;
 if policy='career_attendance' and jsonb_array_length(picks)<3 then
  missing:=array_append(missing,'진로·융합선택 3과목 미만이면 비교내신 기준을 더 확인해야 해요.');
 end if;
 if units=0 and cardinality(missing)=0 then missing:=array_append(missing,'반영 가능한 교과 성적'); end if;
 if cardinality(missing)=0 then
  score:=case policy when 'relative_mean' then round(round(weighted/units,1)*maximum/1000,1)
   when 'rank_only' then round(weighted/units,2)
   when 'rank_share' then (800+weighted/units)*maximum/1000
   else weighted/units end;
  parts:=jsonb_build_object('교과 환산점수',score,'반영 학점',units);
  if policy='subject_share' then
   score:=500;
   parts:=jsonb_build_object('기본점수',500);
   for j in 1..5 loop
    subject_name:=r->'subjects'->>(j-1);
    share:=(r->'weights'->group_no->>(j-1))::numeric;
    p:=coalesce(sums[j]/nullif(hours[j],0),0)*share/20;
    parts:=parts||jsonb_build_object(subject_name||' '||share||'%',p);
    score:=score+p;
   end loop;
  elsif policy in ('choice_attendance','career_attendance','rank_attendance') then
   if policy='career_attendance' then
    select sum(x) into total from (select value::numeric x from jsonb_array_elements_text(picks) order by 1 desc limit 3) t;
    score:=(660+weighted*2.25/units+total)*maximum/1000;
    parts:=jsonb_build_object('석차등급 반영점수',score-total*maximum/1000,'진로·융합선택',total*maximum/1000);
   elsif policy='choice_attendance' then
    score:=round(.9*weighted/units,3);
    parts:=jsonb_build_object('교과 환산점수',score);
   end if;
   if ((v->>'absences')::int between 0 and 1100 and (v->>'late')::int between 0 and 3300) is true then
    days:=(v->>'absences')::int+(v->>'late')::int/3;
    bonus:=case when days=0 then 3 when days=1 then 0 else -3*least(5,days/2) end;
    if policy='career_attendance' then
     p:=(90+(21-least(days,21))*10::numeric/21)*maximum/1000;
    elsif policy='choice_attendance' then
     days:=(v->>'absences')::int+(v->>'late')::int;
     p:=case when days<=3 then 10 when days<=6 then 9 when days<=9 then 8 else 5 end;
    else p:=bonus; end if;
    parts:=parts||jsonb_build_object(case when policy='rank_attendance' then '출결 가감점' else '출결' end,p);
    score:=score+p;
   else
    score:=null;
    missing:=array_append(missing,'미인정 결석과 지각·조퇴·결과 횟수');
   end if;
  end if;
 end if;
 return jsonb_build_object('score',score,'missing',missing,'parts',parts);
end $$;
revoke all on function app96_private.d5region(jsonb,jsonb),app96_private.d5region_minimum(jsonb,jsonb)
 from public,anon,authenticated;

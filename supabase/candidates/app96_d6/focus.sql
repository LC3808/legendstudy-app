-- 2027 portal and 2028 first-edition tables. Totals are null where only a component is specified.
create function app96_private.d6focus(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 f text:=r->>'formula'; s int:=(r->>'scale')::int; dep int:=coalesce((v->>'department')::int,0);
 split85 boolean:=f in ('rank_85','career_85'); preferred boolean:=f='career_preferred';
 arts boolean:=coalesce((r->>'arts')::boolean,false); base_terms int[]:='{}'; is_history boolean;
 ss boolean:=f in ('choice_matrix','career_four'); kau boolean:=f in ('area_five','area_bonus');
 c jsonb; courses jsonb:=v->'courses'; course_cat text; course_sub int; ach int; g int; term int; course_cr numeric;
 key text; seen text[]:='{}'; terms int[]:='{}'; invalid text; list jsonb:='[]';
 a numeric; mark numeric; att numeric; parts jsonb:='{}'; msg text[]:='{}'; score numeric;
 absent int:=(v->>'absences')::int; late int:=(v->>'late')::int; days int; n int; units numeric; num numeric;
 track int; social numeric; science numeric; opts jsonb; diff boolean; best numeric; count_basis int:=0;
begin
 if jsonb_typeof(courses) is distinct from 'array' or jsonb_array_length(courses) not between 1 and 200
    or v->>'confirmed' is distinct from '1' then
   return '{"score":null,"parts":{},"missing":["반영할 학기와 과목을 내신 LAB에서 확인하세요."]}';
 end if;
 if f='career_rank3' and (coalesce(v->>'semester','') not in ('0','1')
    or (r->>'stream'<>'med' and dep not in (1,2))) then
    return '{"score":null,"parts":{},"missing":["졸업 여부와 모집단위를 확인하세요."]}';
 end if;
 if split85 and (dep not in (1,2) or (s=9 and coalesce(v->>'diploma','') not in ('1','2'))) then
    return '{"score":null,"parts":{},"missing":["지원 계열과 졸업 시기를 확인하세요."]}';
 end if;
 if preferred and (coalesce(v->>'early_entry','') not in ('1','2') or
    (not arts and dep not between 1 and jsonb_array_length((select x->'options' from jsonb_array_elements(r->'fields') x where x->>'key'='department'))-1)) then
    return '{"score":null,"parts":{},"missing":["계열과 조기 입학 여부를 확인하세요."]}';
 end if;
 if f='career_table' and dep not in (1,2,3) then
    return '{"score":null,"parts":{},"missing":["모집단위의 반영 교과를 선택하세요."]}';
 end if;
 if (ss or kau) and dep not between 1 and (case when f='choice_matrix' then 3 else 2 end) then
   return '{"score":null,"parts":{},"missing":["모집단위의 반영 교과를 선택하세요."]}';
 end if;
 for c in select * from jsonb_array_elements(courses) loop
  course_sub:=array_position(array['국어','영어','수학','사회','과학','한국사'],c->>'subject');
  if course_sub is null then continue; end if;
  if f='career_rank3' and (dep<>2 or r->>'stream'='med') and
    (case when r->>'stream'='hum' then course_sub=5 else course_sub>=4 and course_sub<>5 end)
    then continue;end if;
  is_history:=course_sub=6;
  if split85 and course_sub>3 and course_sub<>dep+3 then continue;end if;
  if preferred and ((arts and course_sub>2) or (dep=1 and course_sub=5) or (dep=2 and course_sub=4)) then continue;end if;
  if course_sub=6 then course_sub:=4; end if;
  if (c->>'year' in ('1','2','3') and c->>'term' in ('1','2') and c->>'scale'=r->>'scale'
     and length(trim(c->>'name'))>0 and jsonb_typeof(c->'credits')='number'
     and (c->>'credits')::numeric between .01 and 100) is not true then
    invalid:='학기·등급제·이수학점을 확인하세요.';exit;end if;
  term:=2*((c->>'year')::int-1)+(c->>'term')::int;
  if term>(r->>'semesters')::int then continue; end if;
  if f='career_rank3' and v->>'semester'='0' and term=6 then continue;end if;
  if preferred and v->>'early_entry'='2' and term>3 then continue;end if;
  if ss and c->>'enrollment'='1' then continue; end if;
  if ss and dep<(case when s=5 then 3 else 2 end) and course_sub>3 and
    course_sub<>(case when s=5 and dep=1 then 4 else 5 end) then continue; end if;
  if kau and dep=1 and course_sub=4 and not (s=5 and c->>'category'='convergence') then continue; end if;
  key:=jsonb_build_array(term,course_sub,regexp_replace(c->>'name','[[:space:]]','','g'))::text;
  if key=any(seen) then invalid:='중복 과목을 확인하세요.';exit;end if;
  seen:=array_append(seen,key);
  course_cat:=c->>'category'; course_cr:=(c->>'credits')::numeric;
  ach:=case when c->>'achievement' ~ '^[ABCDE]$' then strpos('ABCDE',c->>'achievement') end;
  g:=case when c->>'grade' ~ '^[1-9]$' then (c->>'grade')::int end;
  if g>s or (c->>'grade' is not null and g is null) then invalid:='등급을 확인하세요.';exit;end if;
  if ss and coalesce(c->>'enrollment','') !~ '^[1-9][0-9]{0,5}$' then invalid:='내신 LAB에서 수강자 수를 확인하세요.';exit;end if;
  if f not in ('attendance_credit','attendance_50') and coalesce(course_cat,'') not in ('common','general','career','convergence') then
    invalid:='공통·선택 과목 구분을 확인하세요.';exit;end if;
  mark:=null;
  if split85 then
    if course_cat='convergence' then continue;end if;
    if course_cat='career' and s=9 then
      if v->>'diploma'='2' then continue;end if;
      if ach is null or ach>3 then invalid:='진로선택의 성취도 A~C를 확인하세요.';exit;end if;
      mark:=(array[100,98,90])[ach];
    else
      if g is null then invalid:='반영 과목의 석차등급을 확인하세요.';exit;end if;
      mark:=case when s=5 then (array[100,97,90,70,0])[g] else (array[100,99,98,95,90,70,50,30,0])[g] end;
      if not term=any(base_terms) then base_terms:=array_append(base_terms,term);end if;
    end if;
  elsif f='attendance_50' then
    mark:=(array[10,9.2,7.8,5.5,0])[g];
  elsif preferred then
    if course_cat='convergence' and course_sub>=4 and g is null then continue;end if;
    if g is null then invalid:='반영 과목의 석차등급을 확인하세요.';exit;end if;
    if not is_history and course_sub>=4 and course_cat='career' then
      if ach is null then invalid:='사회·과학 진로선택의 성취도를 확인하세요.';exit;end if;
      if ach<g then count_basis:=count_basis+1;end if;
      g:=least(g,ach);
    end if;
    mark:=g;
  elsif f='fusion_five' then
    if course_cat='convergence' and course_sub>=4 then
      if ach is null then invalid:='사회·과학 융합선택의 성취도를 확인하세요.';exit;end if;
      mark:=(array[100,96,90,80,0])[ach];course_sub:=0;
    else
      if g is null then continue;end if;
      if ach is null then invalid:='석차등급이 있는 과목의 성취도를 확인하세요.';exit;end if;
      mark:=.8*(array[100,96,90,80,0])[g]+.2*(array[100,96,90,80,0])[ach];
    end if;
  elsif f='choice_matrix' then
    if course_cat='convergence' and course_sub>=4 then continue; end if;
    if g is null then continue;end if;
    if ach is null or app96_private.d4_band(c->'distribution',c->>'achievement',true) is null then
      invalid:='성취도와 A~E 분포를 모두 확인하세요.';exit;end if;
    mark:=(array[[100,97.5,95,83,70],[99.5,97,92.5,81,65],[99,96.5,90,79,60],
        [98.5,96,87.5,77,55],[98,95.5,85,75,50]])[ach][g];
    if (c->'distribution'->>(c->>'achievement'))::numeric>(array[40,50,70,50,40])[ach] then mark:=mark*.999;end if;
  elsif f in ('career_table','career_night','credit_bands') then
    if course_cat='convergence' then continue;end if;
    if f='credit_bands' then
      if g is null and ach is null then continue;end if;
      mark:=coalesce(g,0);
    else
      if course_cat='career' then g:=least(g,ach);end if;
      if g is null then continue;end if;
      mark:=(array[1000,960,900,750,600])[g];
    end if;
  elsif f='career_rank3' then
    if course_cat='career' then
      if ach is null or ach>3 then invalid:='진로선택 성취도를 확인하세요.';exit;end if;
      mark:=(array[10,9.8,9.4])[ach];
    elsif course_cat='convergence' or g is null then invalid:='9등급제 석차등급을 확인하세요.';exit;
    else mark:=(array[10,9.8,9.6,9.4,9,8,4,2,0])[g];end if;
  elsif f='career_four' then
    if course_cat='career' then
      if ach is null or ach>3 then invalid:='진로선택 A~C를 확인하세요.';exit;end if;
      mark:=(array[1,2,4])[ach];
    else mark:=g;end if;
  elsif f='achievement_three' then
    if course_cat in ('career','convergence') then
      if ach is null then invalid:='진로·융합 성취도를 확인하세요.';exit;end if;
      mark:=ach;
    elsif g is not null then count_basis:=count_basis+1;mark:=g;end if;
  elsif f='attendance_credit' then mark:=(array[100,96,88,50,0])[g];
  elsif kau then
    if (s=5 and course_sub>=4 and course_cat='convergence' and g is null) or (s=9 and course_cat='career') then
      if ach is null or (s=9 and ach>3) then invalid:='가산 과목의 성취도를 확인하세요.';exit;end if;
      mark:=(array[2,1.5,1,.5,0])[ach];course_sub:=0;
    elsif s=9 then mark:=(array[100,99,98,97,96,95,94,88,80])[g];
    else
      if course_cat='career' and course_sub>=4 then
        if ach is null then invalid:='사회·과학 진로 성취도를 확인하세요.';exit;end if;
        g:=least(g,ach);
      end if;
      mark:=(array[100,98,96,94,80])[g];
    end if;
  else raise exception 'D6_FOCUS';end if;
  if mark is null then continue; end if;
  if not term=any(terms) then terms:=array_append(terms,term);end if;
  list:=list||jsonb_build_array(jsonb_build_object('sub',course_sub,'cat',course_cat,'cr',course_cr,'m',mark));
 end loop;
 if invalid is not null or cardinality(terms)<3 then
   return jsonb_build_object('score',null,'parts','{}'::jsonb,'missing',array[coalesce(invalid,'3개 학기 이상의 반영 성적을 확인하세요.')]);end if;
 if split85 then
   if cardinality(base_terms)<3 then
     return '{"score":null,"parts":{},"missing":["지정 교과의 석차 성적이 3개 학기 이상 필요해요."]}';end if;
   select sum(m*cr),sum(cr) into num,units from jsonb_to_recordset(list)t(m numeric,cr numeric,cat text) where cat<>'career';
   if units is null then return '{"score":null,"parts":{},"missing":["공통·일반선택을 확인하세요."]}';end if;
   select sum(m*cr),sum(cr),count(*) into a,best,n from (
     select m,cr from jsonb_to_recordset(list)t(m numeric,cr numeric,cat text) where cat='career'
     order by m desc,cr desc limit case when s=5 then 200 else 3 end) ranked;
   parts:=jsonb_build_object('공통·일반선택 평균',num/units,'진로선택 반영 수',n);
   if n=0 then score:=10*num/units;
   else
     score:=8.5*num/units+1.5*a/best;
     parts:=parts||jsonb_build_object('진로선택 평균',a/best);
   end if;
 elsif f='attendance_50' then
   select sum(m*cr),sum(cr) into num,units from jsonb_to_recordset(list)t(m numeric,cr numeric);
   parts:=jsonb_build_object('학점 가중평균 (10점 기준)',num/units);
   if absent is not null then parts:=parts||jsonb_build_object('출결 (50점 기준)',greatest(0,50-10*(absent/2)));
   else msg:=array['미인정 결석 일수를 입력하세요.'];end if;
   msg:=array_append(msg,'800점 환산과 서류평가는 합산하지 않아요.');
 elsif preferred then
   select sum(cr) into units from jsonb_to_recordset(list)t(cr numeric);
   parts:=jsonb_build_object('반영 학점',units,'성취도가 유리한 과목 수',count_basis);
   for idx in 1..5 loop
     select sum(cr) into a from jsonb_to_recordset(list)t(cr numeric,m numeric) where m=idx;
     if a is not null then parts:=parts||jsonb_build_object(idx||'등급 학점',a);end if;
   end loop;
   if absent is not null and late is not null then parts:=parts||jsonb_build_object('미인정 결석 환산 일수',absent+late/2);end if;
   if v?'service_hours' then parts:=parts||jsonb_build_object('봉사 만점까지 남은 시간',greatest(0,15-(v->>'service_hours')::int));end if;
   msg:=array['등급별 배점과 출결 세부 점수표 확인이 필요해요.'];
 elsif f='fusion_five' then
   if cardinality(terms)<>5 then
     return '{"score":null,"parts":{},"missing":["졸업예정자의 5학기 성적을 확인하세요."]}';
   end if;
   with all_marks as (select * from jsonb_to_recordset(list)t(sub int,m numeric,cr numeric)),
    counted as (select * from all_marks where sub<>0 union all
       (select * from all_marks where sub=0 order by m desc,cr desc limit 5))
   select sum(m*cr),sum(cr),count(*) filter(where sub=0) into num,units,n from counted;
   parts:=jsonb_build_object('교과 90점 기준',.9*num/units,'사회·과학 융합선택 과목 수',n);
   if absent is null or late is null then msg:=array['미인정 출결을 입력하세요.'];
   else
     days:=absent+late/3;
     att:=case when days<=3 then 10 when days<=9 then 8 when days<=14 then 6 when days<=19 then 4 else 0 end;
     parts:=parts||jsonb_build_object('출결',att);
     score:=.9*num/units+att;
   end if;
 elsif ss then
   if absent is null or late is null then msg:=array_append(msg,'출결 횟수를 입력하세요.');
   else
     days:=absent+late/3;
     att:=(array[10,9.9,9.8,9.7,9.6,9.5,9.4,9.2,9])[least(9,1+(days+1)/3)];
     parts:=jsonb_build_object('출석',att);
   end if;
   if s=5 then
    for track in 4..5 loop
     if (dep=1 and track=5) or (dep=2 and track=4) then continue;end if;
     select jsonb_agg(x),count(distinct x->>'sub') into opts,n from jsonb_array_elements(list)x
      where (x->>'sub')::int in (1,2,3,track);
     if n<>4 then msg:=array_append(msg,'지정 교과별 반영 성적을 확인하세요.');exit;end if;
     with a as (select m,cr,cat,row_number() over(partition by cat='common' order by m desc,cr desc) rn
        from jsonb_to_recordset(opts) t(m numeric,cr numeric,cat text))
     select sum(m*cr),sum(cr),exists(select from a x join a y using(m)
       where x.cat<>'common' and y.cat<>'common' and x.rn<=10 and y.rn>10 and x.cr<>y.cr)
      into num,units,diff from a where cat='common' or rn<=10;
     if diff then msg:=array_append(msg,'선택 10위 동점 과목의 학점이 달라 대학 기준 확인이 필요해요.');exit;end if;
     best:=greatest(best,70+.2*num/units);
    end loop;
    if best is not null and cardinality(msg)=0 then score:=best+att;parts:=parts||jsonb_build_object('교과',best);end if;
   else
    if dep=1 then
     select sum(m),count(*) into num,n from (select m from jsonb_to_recordset(list) t(m numeric,cat text)
        where cat='career' order by m limit 4) x;
     if n>0 then parts:=parts||jsonb_build_object('진로 상위 과목 변환등급 평균',num/n);end if;
    end if;
    msg:=array_append(msg,'졸업자 석차등급별 점수표를 추가로 확인해야 해요.');
   end if;
 elsif f in ('career_table','career_night') then
   track:=case when dep=2 then 5 else 4 end;
   if dep=3 then
     select coalesce(sum(cr) filter(where sub=4),0),coalesce(sum(cr) filter(where sub=5),0)
     into social,science from jsonb_to_recordset(list)t(sub int,cr numeric);
     if social=science then
       return '{"score":null,"parts":{},"missing":["사회와 과학의 이수학점이 같아 대학 확인이 필요해요."]}';
     end if;
     track:=case when science>social then 5 else 4 end;
   end if;
   select count(*),min(m),max(m) into n,num,best from jsonb_to_recordset(list)t(sub int,m numeric)
   where sub in (1,2,3,track);
   if n>0 then
     parts:=jsonb_build_object('반영 과목 수',n,'과목별 최저점',num,'과목별 최고점',best);
   end if;
   msg:=array['과목별 점수예요. 총점은 학점 반영 방식 확인 후 제공해요.'];
 elsif f='credit_bands' then
   for idx in 0..1 loop
     select sum(cr),sum(m*cr)/nullif(sum(cr) filter(where m>0),0) into units,num
     from jsonb_to_recordset(list)t(cat text,m numeric,cr numeric) where (cat='career')=(idx=1);
     key:=case when idx=1 then '진로' else '공통·일반' end;
     if units>0 then parts:=parts||jsonb_build_object(key||' 학점',units);end if;
     if num is not null then parts:=parts||jsonb_build_object(key||' 석차등급 가중평균',round(num,5));end if;
   end loop;
   msg:=array['석차등급은 숫자가 작을수록 좋아요. 성취도 점수 변환표가 필요해요.'];
 elsif f='career_rank3' then
   with ranked as (
    select *,row_number() over(partition by cat='career' order by m desc,cr desc) rn
    from jsonb_to_recordset(list)t(cat text,m numeric,cr numeric))
   select sum(m*cr),sum(cr),count(*) filter(where cat='career'),bool_or(cat<>'career')
    into num,units,n,diff from ranked where cat<>'career' or rn<=3;
   if not diff or cardinality(terms)<>5+(v->>'semester')::int then
     msg:=array['국어·수학·영어와 계열별 교과의 대상 학기를 모두 확인하세요.'];
   else
     score:=100*num/units;
     parts:=jsonb_build_object('진로선택 반영 과목 수',n,'학점 가중 교과점수',10*num/units);
   end if;
 elsif f='achievement_three' then
   select count(*),sum(cr) into n,units from (select cr from jsonb_to_recordset(list) t(m numeric,cr numeric,cat text)
      where cat in ('career','convergence') order by m,cr desc limit 3) a;
   parts:=jsonb_build_object('등급 반영 과목 수',count_basis,'진로·융합 상위 과목 수',n,'진로·융합 반영 학점',coalesce(units,0));
   msg:=array[case when count_basis<=10 then '석차등급 과목이 10개 이하면 교과 0점이에요. 반영 누락을 확인하세요.'
     else '등급·성취도 환산표는 모집요강 공지 후 적용해요.' end];
 elsif f='attendance_credit' then
   select sum(cr),sum(m*cr) into units,num from jsonb_to_recordset(list) t(cr numeric,m numeric);
   if units<60 or cardinality(terms)<>5 then msg:=array['5학기와 반영 60학점 이상을 확인하세요.'];
   else
    parts:=jsonb_build_object('교과',.9*num/units);
    if absent is null or late is null or v->>'early' is null or v->>'missed' is null then msg:=array['미인정 출결 네 항목을 확인하세요.'];
    elsif absent>2 or late+(v->>'early')::int+(v->>'missed')::int>0 then
      msg:=array['결석 초과·지각·조퇴·결과 감점 적용 구간은 대학 확인이 필요해요.'];
    else score:=.9*num/units+10;parts:=parts||'{"출결":10}'::jsonb;end if;
   end if;
 else
   for idx in 1..4 loop
    select count(*),avg(m) into n,a from (select m from jsonb_to_recordset(list)t(m numeric,sub int)
     where (idx<=3 and sub=idx) or (idx=4 and (sub=case when dep=1 then 5 else 4 end or (dep=2 and s=9 and sub=5))) order by m desc limit case when s=9 then 5 else 200 end) x;
    if idx=4 and dep=2 and s=5 then
      select avg(m) into mark from jsonb_to_recordset(list)t(m numeric,sub int) where sub=5;
      if mark is not null then parts:=parts||jsonb_build_object('과학 과목 점수 평균',mark);end if;
    end if;
    if n>0 and (s=5 or n=5) then
      parts:=parts||jsonb_build_object((array['국어','영어','수학',case when dep=1 then '과학' when s=9 then '사회·과학' else '사회' end])[idx]||
       case when s=9 then ' 상위 5개 평균' else ' 과목 점수 평균' end,a);
    end if;
   end loop;
   select sum(m) into a from (select m from jsonb_to_recordset(list)t(m numeric,sub int) where sub=0 order by m desc limit 3)x;
   if a is not null then parts:=parts||jsonb_build_object('상위 3개 가산점 합계',a);end if;
   msg:=array['교과 안의 학점 반영과 가산 적용 기준 확인 전이에요.'];
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',msg);
end $$;

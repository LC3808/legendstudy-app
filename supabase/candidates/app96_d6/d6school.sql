-- D6 school records. Identical input in preview, saved and refreshed calculations.
-- The published course tables and their locators are versioned in d6school.py.
create function app96_private.d6school(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 f text:=r->>'formula'; scale int:=(r->>'scale')::int; c jsonb;
 s text; cat text; subj text; course_key text; seen text[]:='{}'; terms int[]:='{}';
 msg text[]:='{}'; parts jsonb:='{}'; score numeric; base numeric; bonus numeric:=0;
 att numeric; days numeric; credits numeric; total numeric:=0; units numeric:=0;
 idx int; i int; g int; a int; term_no int; dept int:=1; point numeric;
 labels text[]:=array['국어','수학','영어','사회','과학'];
 points numeric[]:=array[0,0,0,0,0]; weights numeric[]:=array[0,0,0,0,0];
 pct numeric[]; group_scores numeric[]:=array[0,0,0,0,0];
 career_credits numeric[]:=array[0,0,0]; career_units numeric:=0;
 selected jsonb:='[]'; result jsonb;
begin
 if f not in ('credit_trunc','credit_convergence','equal_groups','rank_absence','credit_minimum',
              'medical_credit','gc-ach','achievement_ten','career_three',
              'rank_intervals','grade_or_achievement','category_split5','better_achievement','credit_bonus')
 then raise exception 'D6_SCHOOL_FORMULA'; end if;
 if (case when jsonb_typeof(v->'courses')='array' then jsonb_array_length(v->'courses') not between 1 and 180 else true end)
   or v->>'confirmed' is distinct from '1'
 then return '{"score":null,"parts":{},"missing":["내신 LAB에서 대상 학기와 반영 과목을 확인하세요."]}'; end if;
 if r->'fields' @> '[{"key":"department"}]' then
  if (case when coalesce(v->>'department','') !~ '^[1-4]$' then true else (v->>'department')::int>
    (select jsonb_array_length(z->'options')-1 from jsonb_array_elements(r->'fields') z where z->>'key'='department')
    end)
  then return '{"score":null,"parts":{},"missing":["지원 모집단위의 계열을 선택하세요."]}'; end if;
  dept:=(v->>'department')::int;
 end if;
 if f='rank_intervals' then
  pct:=case when dept in (1,3) then array[30,20,30,20,0] else array[20,30,30,0,20] end;
 elsif f='career_three' then
  select array_agg(x.val::numeric order by x.n) into pct
  from jsonb_array_elements_text(r->'common_weights'->(dept-1)) with ordinality x(val,n);
 end if;
 if f in ('rank_absence','better_achievement','credit_bonus') then
  if (case when coalesce(v->>'absences','') !~ '^[0-9]{1,4}$' or coalesce(v->>'late','') !~ '^[0-9]{1,4}$'
    then true else (v->>'absences')::int>1100 or (v->>'late')::int>3300 end)
  then return '{"score":null,"parts":{},"missing":["미인정 결석과 지각·조퇴·결과를 입력하세요."]}'; end if;
  days:=(v->>'absences')::numeric+case when f='better_achievement' then (v->>'late')::numeric/2
                                 else floor((v->>'late')::numeric/3) end;
 end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  s:=trim(c->>'subject'); cat:=coalesce(c->>'category','');
  subj:=regexp_replace(c->>'name','[[:space:]]','','g');
  if (c->>'scale'=r->>'scale' and c->>'kind' in ('rank','career') and c->>'year' in ('1','2','3')
   and c->>'term' in ('1','2') and length(s) between 1 and 30 and length(subj)>0 and jsonb_typeof(c->'credits')='number'
   and c->'credits' between '0.01'::jsonb and '100'::jsonb) is not true then
   msg:=array['학기·과목·학점과 등급제를 확인하세요.']; exit;
  end if;
  term_no:=((c->>'year')::int-1)*2+(c->>'term')::int;
  if term_no>(r->>'semesters')::int then continue; end if;
  credits:=(c->>'credits')::numeric;
  if s in ('도덕','역사') or (s='한국사' and f in
    ('credit_convergence','equal_groups','credit_minimum','rank_intervals','better_achievement','career_three')) then s:='사회'; end if;
  idx:=array_position(labels,s);
  if idx is null and f not in ('rank_absence','category_split5','grade_or_achievement') then continue; end if;
  if f='credit_minimum' and ((dept=1 and s='사회') or (dept=2 and s='과학')) then continue; end if;
  if f='medical_credit' and s='사회' then continue; end if;
  if f='gc-ach' and idx<4 then continue; end if;
  if f='career_three' and (pct[idx]=0 or cat='convergence') then continue; end if;
  if f='achievement_ten' and ((dept=1 and idx=5) or (dept=2 and idx=4) or
    (cat='convergence' and idx in (4,5))) then continue; end if;
  if f='credit_bonus' and ((dept=1 and s='과학') or (dept=2 and s='사회')) then continue; end if;
  if f='rank_intervals' and pct[idx]=0 then continue; end if;
  if f='better_achievement' and cat='convergence' then continue; end if;
  course_key:=jsonb_build_array(term_no,s,subj)::text;
  if course_key=any(seen) then msg:=array['같은 학기의 중복 과목을 확인하세요.']; exit; end if;
  seen:=array_append(seen,course_key);
  g:=null; a:=null;
  if c->>'grade' is not null then
   if coalesce(c->>'grade','') !~ '^[1-9]$' or c->>'grade'>scale::text then
    msg:=array['반영 대상 석차등급을 확인하세요.']; exit;
   end if;
   g:=(c->>'grade')::int;
  end if;
  if c->>'achievement' ~ '^[ABCDE]$' then a:=strpos('ABCDE',c->>'achievement'); end if;
  if f='gc-ach' then
   selected:=selected||jsonb_build_array(c||jsonb_build_object('subject',s));
   continue;
  end if;
  if f in ('career_three','achievement_ten') then
   if cat not in ('common','general','common_general','career','convergence') then
    msg:=array['반영 대상 과목의 선택 구분을 확인하세요.']; exit;
   end if;
   if f='career_three' and cat='career' then
    if a is null then msg:=array['진로선택 성취도를 확인하세요.']; exit; end if;
    i:=(r->'achievement_table'->>(a-1))::int;
    career_credits[i]:=career_credits[i]+credits;
    career_units:=career_units+credits;
    if not term_no=any(terms) then terms:=array_append(terms,term_no); end if;
    continue;
   end if;
   if g is null or (f='achievement_ten' and a is null) then
    msg:=array['반영 교과의 석차등급과 필요한 성취도를 확인하세요.']; exit;
   end if;
  end if;
  if g is null and c->>'kind'='rank' then msg:=array['석차등급이 빠진 과목을 확인하세요.']; exit; end if;
  if f='grade_or_achievement' then g:=coalesce(g,a);
  elsif f='credit_convergence' then
   if cat='convergence' then g:=a; end if;
  elsif f='credit_bonus' then
   if scale=9 and cat='career' then g:=null; end if;
   if scale=5 and cat='convergence' and idx in (4,5) then g:=null; end if;
   if g is null then g:=case when scale=5 then a else (array[1,2,4,8,9])[a] end; end if;
  elsif f='better_achievement' then
   if g is null then continue; end if;
   if a is null or cat='' then msg:=array['성취도와 진로선택 분류를 확인하세요.']; exit; end if;
   g:=least(g,a);
   if cat='career' and (
      (dept=2 and idx in (1,2)) or
      (dept=1 and r->>'career_subject'='사회' and idx in (1,4)) or
      (dept=1 and r->>'career_subject'='과학' and idx in (2,5)))
    then bonus:=bonus+credits*.03; end if;
  elsif g is null then continue;
  end if;
  if g is null then msg:=array['반영 대상 과목의 등급 또는 성취도를 확인하세요.']; exit; end if;
  if not term_no=any(terms) then terms:=array_append(terms,term_no); end if;
  point:=(r->'rank'->>(g-1))::numeric;
  if f='achievement_ten' then point:=(r->'achievement_table'->>(a-1))::numeric;
  elsif f='category_split5' then
   if cat not in ('common','general','career','convergence') then
    msg:=array['공통과목과 선택과목을 구분하세요.']; exit; end if;
   idx:=case when cat='common' then 1 else 2 end;
   if idx=2 then point:=(r->'elective'->>(g-1))::numeric; end if;
  elsif f in ('rank_intervals','career_three') then point:=g;
  elsif f='equal_groups' then credits:=1;
  end if;
  if point is null then msg:=array['반영 과목별 점수를 확인하세요.']; exit; end if;
  if f in ('equal_groups','category_split5','rank_intervals','career_three') then
   weights[idx]:=weights[idx]+credits; points[idx]:=points[idx]+point*credits;
  end if;
  total:=total+point*credits; units:=units+credits;
 end loop;
 if f='gc-ach' and cardinality(msg)=0 then
  -- Keep the original top-ten tie guard. No guessed credit ordering.
  result:=app96_private.x28(r||'{"mode":"x28school"}',v||jsonb_build_object('courses',selected));
  if result->>'score' is not null then
   result:=jsonb_set(result,'{parts}',jsonb_build_object('1단계 교과',(result->>'score')::numeric,
     '2단계 교과 기여분(50%)',(result->>'score')::numeric*.5));
  end if;
  return result;
 end if;
 if cardinality(msg)=0 and units=0 then msg:=array['반영할 성적을 확인하세요.']; end if;
 if cardinality(msg)=0 and cardinality(terms)<(case
   when f in ('grade_or_achievement','category_split5','better_achievement') then 5
   when f='rank_absence' then case when scale=5 then 4 else 5 end
   when f in ('credit_convergence','credit_minimum','credit_bonus','rank_intervals','achievement_ten','career_three') then 3 else 1 end)
 then msg:=array['반영 학기 수를 확인하세요.']; end if;
 if cardinality(msg)>0 then return jsonb_build_object('score',null,'parts',parts,'missing',msg); end if;
 if f='credit_trunc' then score:=trunc(trunc(total/units,4)*.8,4);
 elsif f='medical_credit' then score:=total/units;
 elsif f='achievement_ten' then
  parts:=jsonb_build_object('성취도 학점 가중평균(10점 기준)',round(total/units,4),'반영 학점',units);
  msg:=array['석차등급 합산 방법과 출결 배점은 수시 모집요강에서 확인해 주세요.'];
 elsif f='career_three' then
  for i in 1..5 loop
   if pct[i]>0 and weights[i]>0 then
    parts:=parts||jsonb_build_object(labels[i]||' 공통·일반 학점 가중등급('||pct[i]||'%)',round(points[i]/weights[i],4));
   end if;
  end loop;
  for i in 1..3 loop
   parts:=parts||jsonb_build_object('진로선택 환산 '||i||'등급 학점',career_credits[i]);
  end loop;
  if career_units>0 then
   parts:=parts||jsonb_build_object('진로선택 학점 가중등급',round(
     (career_credits[1]+2*career_credits[2]+3*career_credits[3])/career_units,4));
  end if;
  msg:=array['교과별 등급은 확인용이에요. 대학의 환산점수표가 필요해요.'];
 elsif f='credit_convergence' then
  parts:=jsonb_build_object('교과(100점 기준)',total/units);
  score:=total*10/units;
 elsif f='grade_or_achievement' then score:=(total/units)*.8;
 elsif f='credit_minimum' then
  if units<80 then msg:=array['반영교과 80학점 이상을 확인하세요.']; else score:=total/units; end if;
 elsif f='equal_groups' then
  if 0=any(weights[1:3]) or (weights[4]=0 and weights[5]=0)
    or ((r->>'pharmacy')::boolean and weights[5]=0)
  then msg:=array['국어·수학·영어와 지정 탐구 과목이 필요해요.'];
  else
   for i in 1..5 loop
    group_scores[i]:=points[i]/nullif(weights[i],0);
   end loop;
   point:=case when (r->>'pharmacy')::boolean then group_scores[5]
            else greatest(group_scores[4],group_scores[5]) end;
   score:=(group_scores[1]+group_scores[2]+group_scores[3]+point)*2.5;
   parts:=jsonb_build_object('국어',group_scores[1],'수학',group_scores[2],'영어',group_scores[3],'탐구',point);
  end if;
 elsif f='category_split5' then
  if weights[1]=0 or weights[2]=0 then msg:=array['공통과목과 선택과목의 성적을 모두 확인하세요.'];
  else
   base:=points[1]/weights[1]*.35; bonus:=points[2]/weights[2]*.35;
   score:=base+bonus; parts:=jsonb_build_object('공통과목',base,'선택과목',bonus);
  end if;
 elsif f='rank_intervals' then
  base:=0;
  for i in 1..5 loop
   if pct[i]=0 then continue; end if;
   point:=coalesce(round(points[i]/nullif(weights[i],0),2),scale::numeric);
   select (r->'rank'->>(x.n-1)::int)::numeric into strict g
    from jsonb_array_elements_text(r->'upper') with ordinality x(bound,n)
    where point<=x.bound::numeric order by x.n limit 1;
   base:=base+g*pct[i]/100; parts:=parts||jsonb_build_object(labels[i],point);
  end loop;
  bonus:=units*case when dept>2 then .2 else .05 end;
  score:=round(base+bonus,2); parts:=parts||jsonb_build_object('이수학점 가산',bonus);
 else
  if f='rank_absence' then
   base:=round(total*.95/units,3)*10;
   att:=10*greatest(0,5-floor((days+1)/3));
  elsif f='credit_bonus' then
   if days>100 then msg:=array['미인정 출결 감점 한도를 대학에 확인해 주세요.'];
   else
    base:=trunc(total/units+units*.05,3)*9;
    att:=100-days;
   end if;
  elsif f='better_achievement' then
   base:=total/units*9;
   att:=case when days<=.5 then 100 when days<=1.5 then 99.5 when days<=5 then 98
    when days<=10 then 94.3 when days<=15 then 85 else 0 end;
   parts:=jsonb_build_object('진로선택 학점 가산',bonus);
  end if;
  if att is not null then
   score:=base+att+bonus; parts:=parts||jsonb_build_object('교과',base,'출결',att);
  end if;
 end if;
 return jsonb_build_object('score',score,'missing',msg,'parts',parts);
end $$;
revoke all on function app96_private.d6school(jsonb,jsonb) from public,anon,authenticated;

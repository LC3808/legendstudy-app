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
 n int; cr numeric; tied boolean; track int; retained numeric:=0; retained_units numeric:=0;
 profile text:=r->>'unit_profile';
begin
 if f in ('area_bonus','area_five') then
  result:=app96_private.d6focus(r,v);
  parts:=result->'parts';
  if parts='{}' then return result;end if;
  dept:=(v->>'department')::int;
  labels:=array['국어','영어','수학','사회','과학'];
  -- KAU pp.9–10. Reuse R3 selection and conversion. With unequal credits the
  -- unconfirmed within-subject weighting can change the result, so omit that subtotal.
  for c in select * from jsonb_array_elements(v->'courses') loop
   idx:=array_position(labels,case when c->>'subject'='한국사' then '사회' else c->>'subject' end);
   if idx is null or (idx=4 and dept=1) or c->>'grade' is null or
      (scale=9 and c->>'category'='career') or (c->>'year'='3' and c->>'term'='2') then continue; end if;
   if dept=2 and scale=9 and idx=5 then idx:=4; end if;
   credits:=(c->>'credits')::numeric;
   weights[idx]:=weights[idx]+1;
   if weights[idx]=1 then points[idx]:=credits;
   elsif points[idx]<>credits then points[idx]:=0; end if;
  end loop;
  if scale=9 and dept=2 then labels[4]:='사회·과학'; end if;
  select array_agg(x.val::numeric order by x.n) into pct
    from jsonb_array_elements_text(r->'area_percent'->(dept-1)) with ordinality x(val,n);
  for track in 4..5 loop
   if (track=4 and dept=1) or (track=5 and dept=2 and scale=9) then continue;end if;
   base:=0;
   for i in 1..4 loop
    idx:=case when i=4 then track else i end;
    point:=(parts->>(labels[idx]||case when scale=5 then ' 과목 점수 평균' else ' 상위 5개 평균' end))::numeric;
    if points[idx]=0 or point is null or weights[idx]<(case when scale=5 then 3 else 5 end) then
     base:=null;exit;
    end if;
    base:=base+point*pct[i]/100;
   end loop;
   if base is not null then
    parts:=parts||jsonb_build_object(labels[track]||' 반영 시 가산 전 교과',round(base,4));
   end if;
  end loop;
  return jsonb_set(result,'{parts}',parts);
 end if;
 if f in ('career_four','achievement_three','attendance_credit') then
  -- Extend the existing R3 selectors. Never reconstruct a score from an unknown table.
  result:=app96_private.d6focus(r,v);
  parts:=result->'parts';
  if parts='{}' or result->>'score' is not null then return result; end if;
  if f='attendance_credit' then
   -- Even when only days *after* the first two count, 22 days exhaust all 10 points.
   if (v->>'absences')::int>=22 and parts?'교과' and
      v->>'late' is not null and v->>'early' is not null and v->>'missed' is not null then
    return jsonb_build_object('score',parts->'교과','parts',parts||'{"출결":0}'::jsonb,'missing','[]'::jsonb);
   end if;
   return result;
  end if;
  for c in select * from jsonb_array_elements(v->'courses') loop
   idx:=array_position(labels,case when c->>'subject'='한국사' then '사회' else c->>'subject' end);
   term_no:=((c->>'year')::int-1)*2+(c->>'term')::int;
   if idx is null or term_no>(r->>'semesters')::int then continue;end if;
   cat:=c->>'category';
   if f='career_four' and (c->>'enrollment'='1' or (v->>'department'='1' and idx=4)) then continue;end if;
   if cat='career' or (f='achievement_three' and cat='convergence') then
    a:=strpos('ABCDE',c->>'achievement');
    point:=case when f='career_four' then (array[1,2,4])[a] else a end;
    selected:=selected||jsonb_build_array(jsonb_build_object('sub',idx,'p',point,'cr',c->'credits'));
   elsif c->>'grade' is null then
    return '{"score":null,"parts":{},"missing":["공통·일반선택의 석차등급 누락을 확인하세요."]}';
   end if;
   if not term_no=any(terms) then terms:=array_append(terms,term_no);end if;
  end loop;
  if f='achievement_three' then
   -- Inha pp.35–36. Distinct term records count separately, tied achievements use higher credits.
   for i,point,cr in
    select row_number() over(order by t.p,t.cr desc),t.p,t.cr
    from jsonb_to_recordset(selected)t(p numeric,cr numeric)
    order by t.p,t.cr desc limit 3
   loop
    parts:=parts||jsonb_build_object('진로·융합 '||i||'순위 '||substr('ABCDE',point::int,1)||' 학점',cr);
   end loop;
   if (parts->>'등급 반영 과목 수')::int<=10 then
    if cardinality(terms)=5 then
     return jsonb_build_object('score',0,'parts',parts||'{"교과":0}'::jsonb,'missing','[]'::jsonb);
    end if;
    return jsonb_build_object('score',null,'parts',parts,'missing',array['석차등급 과목 수 판정 전에 5학기 성적을 확인하세요.']);
   end if;
  else
   -- Sungshin p.20. Do not choose a more favorable stream until the nine-grade table is known.
   for track in 4..5 loop
    if track=4 and v->>'department'='1' then continue; end if;
    with ranked as (
     select t.*,row_number() over(order by t.p) as rn
     from jsonb_to_recordset(selected)t(sub int,p numeric,cr numeric)
     where t.sub in (1,2,3,track)
    )
    select count(*),sum(x.cr),sum(x.p*x.cr),exists(select from ranked u join ranked w using(p)
      where u.rn<=4 and w.rn>4 and u.cr<>w.cr)
      into n,units,total,tied from ranked x where x.rn<=4;
    if n=0 then continue;end if;
    s:=labels[track]||' 선택 시 진로 ';
    parts:=parts||jsonb_build_object(s||'반영 과목 수',n);
    if tied then
     result:=jsonb_set(result,'{missing}',(result->'missing')||jsonb_build_array(
      labels[track]||' 선택 시 진로 4위 동점 과목의 학점이 달라요. 대학 확인이 필요해요.'));
    else
     parts:=parts||jsonb_build_object(s||'반영 학점',units,s||'학점 가중등급',round(total/units,4));
    end if;
   end loop;
  end if;
  return jsonb_set(result,'{parts}',parts);
 end if;
 if f not in ('top_four','rank_units','credit_trunc','credit_convergence','equal_groups','rank_absence','credit_minimum',
              'medical_credit','gc-ach','achievement_ten','career_three','excluded_groups','rank_or_achievement_attendance',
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
 if f in ('rank_absence','better_achievement','credit_bonus','rank_or_achievement_attendance') then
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
  if s in ('도덕','역사') or (s='한국사' and profile in ('top20','five','six')) or (s='한국사' and f in
    ('credit_convergence','equal_groups','credit_minimum','rank_intervals','better_achievement','career_three')) then s:='사회'; end if;
  idx:=array_position(labels,s);
  if f='rank_units' then
   if profile not in ('top20','five','six','all') or profile is null then raise exception 'D6_UNIT_PROFILE'; end if;
   if idx is null and profile<>'all' then continue; end if;
   if profile='top20' then
    if cat='convergence' then continue; end if;
    if cat not in ('common','general','common_general','career') then
     msg:=array['상위 20과목을 가리기 전에 공통·일반·진로 구분을 확인하세요.']; exit;
    end if;
   end if;
  end if;
  if f='top_four' then
   if s='한국사' then idx:=6; end if;
   if idx in (4,5) then
    if dept=1 and idx=4 or cat='convergence' then continue; end if;
    if cat not in ('common','general','common_general','career') then
     msg:=array['사회·과학의 융합선택 여부를 확인하세요.']; exit;
    end if;
   end if;
  end if;
  if idx is null and f not in ('rank_units','rank_absence','category_split5','grade_or_achievement','rank_or_achievement_attendance') then continue; end if;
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
  if g is null and c->>'kind'='rank' and f<>'rank_or_achievement_attendance' then
   msg:=array['석차등급이 빠진 과목을 확인하세요.']; exit; end if;
  if g is null and f='top_four' then
   msg:=array['융합선택 제외 후 석차등급이 없는 과목의 처리 방법을 확인하세요.']; exit;
  end if;
  if f in ('grade_or_achievement','rank_or_achievement_attendance') then g:=coalesce(g,a);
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
  if f='rank_units' then
   if profile='top20' then
    selected:=selected||jsonb_build_array(jsonb_build_object('g',g,'cr',credits));
   else
    weights[g]:=weights[g]+credits;
    if idx is not null then points[idx]:=points[idx]+credits; end if;
   end if;
   units:=units+credits;
   continue;
  end if;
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
  if f='top_four' then
   selected:=selected||jsonb_build_array(jsonb_build_object('sub',idx,'p',point,'cr',credits));
   if idx in (4,5) then weights[idx]:=weights[idx]+credits; end if;
  elsif f='excluded_groups' then
   selected:=selected||jsonb_build_array(jsonb_build_object('pool',case when idx<=3 then 1 else 2 end,
      'p',point,'cr',credits));
  end if;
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
   when f in ('rank_units','grade_or_achievement','category_split5','better_achievement','rank_or_achievement_attendance') then 5
   when f='rank_absence' then case when scale=5 then 4 else 5 end
   when f in ('top_four','credit_convergence','credit_minimum','credit_bonus','rank_intervals','achievement_ten','career_three') then 3 else 1 end)
 then msg:=array['반영 학기 수를 확인하세요.']; end if;
 if cardinality(msg)>0 then return jsonb_build_object('score',null,'parts',parts,'missing',msg); end if;
 if f='rank_units' then
  -- Only pre-conversion credit weights, never substitute grades for points.
  if profile='top20' then
   -- Konkuk p.46. Ties wholly inside the cutoff cannot change the weights.
   n:=jsonb_array_length(selected);
   parts:=jsonb_build_object('반영 후보 과목 수',n);
   if n<20 then
    msg:=array['20과목 미만일 때의 반영 방법은 대학에 확인하세요.'];
   else
    units:=0;
    for i,n,cr,tied in
     with ranked as (
      select t.g,t.cr,row_number() over(order by t.g) rn
      from jsonb_to_recordset(selected)t(g int,cr numeric)
     )
     select x.g,count(*) filter(where x.rn<=20),sum(x.cr) filter(where x.rn<=20),
       max(x.rn)>20 and max(x.cr)<>min(x.cr)
      from ranked x group by x.g having min(x.rn)<=20
    loop
     parts:=parts||jsonb_build_object('상위 20개 중 '||i||'등급 과목 수',n);
     if tied then
      msg:=array['20위 동점 과목의 학점이 달라 해당 등급과 전체 학점은 표시하지 않아요.'];
     else
      parts:=parts||jsonb_build_object(i||'등급 학점',cr);
      units:=units+cr;
     end if;
    end loop;
    if cardinality(msg)=0 then parts:=parts||jsonb_build_object('상위 20과목 학점',units); end if;
   end if;
  elsif profile='five' and 0=any(points) then
   msg:=array['국어·수학·영어·사회·과학 각 교과의 석차등급 과목을 확인하세요.'];
  else
   parts:=jsonb_build_object('반영 학점',units);
   for i in 1..5 loop
    parts:=parts||jsonb_build_object(i||'등급 학점',weights[i]);
   end loop;
  end if;
  msg:=array_append(msg,case when profile='all' then '교과·출결 환산점수표와 최소 이수과목 수는 모집요강에 공지돼요.'
                    else '등급별 기준점수표가 확인되면 교과점수를 계산할 수 있어요.' end);
 elsif f='top_four' then
  -- TU Korea pp.6,14. Choose the management stream before assigning Korean history.
  track:=5;
  if dept=2 then
   parts:=jsonb_build_object('사회 학점(한국사 제외)',weights[4],'과학 학점(한국사 제외)',weights[5]);
   if weights[4]=weights[5] then
    track:=null;
    msg:=array['사회와 과학의 학점이 같아 경영학부 반영 교과를 대학에 확인해야 해요.'];
   elsif weights[4]>weights[5] then track:=4; end if;
  end if;
  for i in 1..5 loop
   if i>3 and i is distinct from track then continue; end if;
   s:=labels[i]||case when i>3 then '(한국사 포함)' else '' end;
   with ranked as (
    select t.p,t.cr,row_number() over(order by t.p desc) rn
    from jsonb_to_recordset(selected)t(sub int,p numeric,cr numeric)
    where t.sub=i or (i>3 and t.sub=6)
   )
   select count(*),avg(x.p),sum(x.cr),exists(select from ranked u join ranked w using(p)
     where u.rn<=4 and w.rn>4 and u.cr<>w.cr)
     into n,point,cr,tied from ranked x where x.rn<=4;
   if n<4 then
    msg:=array_append(msg,s||' 석차등급 과목이 4개 미만이에요.');
   else
    -- The unweighted point average is invariant across fourth-place ties.
    parts:=parts||jsonb_build_object(s||' 상위 4과목 단순평균',point);
    if tied then
     msg:=array_append(msg,s||' 4위 동점 과목의 학점이 달라 반영 학점은 표시하지 않아요.');
    else
     parts:=parts||jsonb_build_object(s||' 상위 4과목 학점',cr);
    end if;
   end if;
  end loop;
  msg:=array_append(msg,'과목별 환산점수는 100점 기준이에요. 학점 반영과 500점 합산 방법은 추가 확인이 필요해요.');
 elsif f='credit_trunc' then score:=trunc(trunc(total/units,4)*.8,4);
 elsif f='excluded_groups' then
  -- Gachon p.6: remove five per pool, without assuming which five. Show a score only
  -- if varying any exclusion cannot change it. No estimates or ranges are returned.
  for i in 1..2 loop
   s:=case when i=1 then '국수영' else '사회·과학' end;
   select count(*),sum(t.cr),sum(t.cr*t.p) into n,cr,point
    from jsonb_to_recordset(selected)t(pool int,p numeric,cr numeric) where t.pool=i;
   parts:=parts||jsonb_build_object(s||' 제외 전 과목 수',n,s||' 제외 전 학점',coalesce(cr,0));
   if n<5 then msg:=array_append(msg,s||'에서 제외할 5과목이 부족해요.');continue;end if;
   parts:=parts||jsonb_build_object(s||' 반영 과목 수',n-5);
   if n>5 then
    -- Sum across all equally sized subsets as rational coefficients without division.
    select count(*) into idx from jsonb_to_recordset(selected)t(pool int) where t.pool<>i;
    retained:=retained+point*(n-5)*idx;
    retained_units:=retained_units+cr*(n-5)*idx;
   end if;
  end loop;
  if cardinality(msg)=0 then
   if retained_units=0 then msg:=array['제외 후 반영할 과목이 없어요. 성적을 다시 확인하세요.'];
   elsif exists(select from jsonb_to_recordset(selected)t(pool int,p numeric,cr numeric)
     group by t.pool having count(*)>5 and count(distinct (t.cr*(t.p*retained_units-retained)))>1)
   then msg:=array['제외하는 과목에 따라 결과가 달라요. 제외 순서와 동점 처리 기준 확인 후 교과점수를 제공해요.'];
   else score:=retained/retained_units; end if;
  end if;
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
  elsif f='rank_or_achievement_attendance' then
   -- GINUE printed p.4: 0–1, 2–4, …, 20–22, 23 or more.
   base:=500+total*50/units;
   att:=(r->'attendance_points'->>least(8,floor((days+1)/3)::int))::numeric;
   parts:=jsonb_build_object('미인정 결석 환산 일수',days);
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

-- Guard the native 5/9-band and credit tables before calling the existing engine.
create function app96_private.d6_checked_terms(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 c jsonb; term int; required int:=(r->>'checked_terms')::int; used int:=0;
 key text; seen text[]:='{}'; valid jsonb:='[]'; reason text;
 aat boolean:=r->>'formula'='knu';
begin
 if jsonb_typeof(v->'courses') is distinct from 'array' or jsonb_array_length(v->'courses')>180
 then raise exception 'D_COURSES'; end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  if (c->>'scale'=r->>'scale' and c->>'year' in ('1','2','3') and c->>'term' in ('1','2')
      and length(trim(c->>'name')) between 1 and 120 and length(c->>'subject') between 1 and 30) is not true
  then reason:='학기·과목명과 등급제를 확인해 주세요.'; exit; end if;
  term:=2*((c->>'year')::int-1)+(c->>'term')::int;
  if term>required or not (r->'subjects' ? (c->>'subject')) then continue;end if;
  if aat then
   if c->>'grade' is null and c->>'kind'='career' then continue; end if;
  else
   if c->>'category'='convergence' then continue;end if;
   if not (r->>'achievement_only')::boolean then
    if c->>'category'='career' then c:=c||'{"kind":"career"}';
    elsif c->>'grade' is null then reason:='공통·일반 과목의 석차등급을 확인해 주세요.'; exit;
    else c:=c||'{"kind":"rank"}';end if;
   end if;
  end if;
  key:=jsonb_build_array(term,c->>'subject',regexp_replace(c->>'name','[[:space:]]','','g'))::text;
  if key=any(seen) then reason:='한 학기에 같은 과목을 두 번 입력했는지 확인해 주세요.'; exit;end if;
  seen:=array_append(seen,key); used:=used | (1<<(term-1));
  valid:=valid||jsonb_build_array(c);
 end loop;
 if reason is not null or used<>(1<<required)-1 then
  return jsonb_build_object('score',null,'parts','{}'::jsonb,
   'missing',jsonb_build_array(coalesce(reason,required||'학기 모두 반영 과목이 있는지 확인해 주세요.')));
 end if;
 v:=jsonb_set(v,'{courses}',valid);
 if aat then return app96_private.x28(r,v);end if;
 return app96_private.special(r,v);
end $$;

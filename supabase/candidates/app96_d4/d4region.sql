-- Convert the student's own achievement distribution only within its grade
-- scale. The official tables have 0.1 percent intervals, with inclusive ends.
create function app96_private.d4_band(d jsonb, a text, five boolean) returns int
language plpgsql immutable set search_path='' as $$
declare
 labels text:=case when five then 'ABCDE' else 'ABC' end;
 total numeric:=0; cumulative numeric:=0; rate numeric; letter text;
begin
 if a is null or length(a)<>1 or strpos(labels,a)=0 then return null; end if;
 if not five and a='A' then return 0; end if;
 if jsonb_typeof(d) is distinct from 'object' or
    d-string_to_array(labels,null)<>'{}' then return null; end if;
 for i in 1..length(labels) loop
  letter:=substr(labels,i,1);
  if jsonb_typeof(d->letter) is distinct from 'number' then return null; end if;
  rate:=(d->>letter)::numeric;
  if rate not between 0 and 100 or rate<>round(rate,1) then return null; end if;
  total:=total+rate;
  if i>=strpos(labels,a) then cumulative:=cumulative+rate; end if;
 end loop;
 -- School exports can differ from 100 by a tenth through rounding.
 if total not between 99.9 and 100.1 then return null; end if;
 if a='A' then return 0; end if;
 if cumulative>100 then return null; end if;
 if five then
  return case when cumulative>90 then 0 when cumulative>66 then 1
   when cumulative>34 then 2 when cumulative>10 then 3 else 4 end;
 end if;
 return case when cumulative>96 then 0 when cumulative>89 then 1
  when cumulative>77 then 2 when cumulative>60 then 3 when cumulative>40 then 4
  when cumulative>23 then 5 when cumulative>11 then 6 when cumulative>4 then 7 else 8 end;
end $$;

create function app96_private.d4region(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 five boolean:=r->>'scale'='5'; cn boolean:=r->>'formula'='credit_mean';
 c jsonb; groups jsonb:='{}'; acc jsonb; policy text:=r->>'formula';
 credits numeric:=0; weighted numeric:=0; pts numeric; units numeric; total numeric;
 grade int; ach text; term text; name text; s text; key text;
 parts jsonb:='{}'; missing text[]:='{}'; invalid boolean:=false; need_distribution boolean:=false;
 unranked boolean:=false;
 jn boolean:=r->>'formula'='weighted_attendance'; careers numeric[]:='{}'; seen text[]:='{}';
 ranked numeric; attendance numeric; career numeric; days int; ranked_career boolean:=false;
begin
 if policy not in ('credit_mean','semester_mean','weighted','weighted_attendance') or policy is null then
  raise exception 'D4_REGIONAL_FORMULA';
 end if;
 if v?'courses' and (jsonb_typeof(v->'courses') is distinct from 'array' or jsonb_array_length(v->'courses')>180)
 then raise exception 'D_COURSES'; end if;
 if v->>'confirmed' is distinct from '1' then missing:=array_append(missing,'반영할 학기와 과목을 확인해 주세요.'); end if;
 if not jn and r->>'year'='2027' and (v->>'semester' in ('0','1')) is not true then missing:=array_append(missing,'졸업 여부'); end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  name:=regexp_replace(c->>'name','[[:space:]]','','g'); s:=c->>'subject'; term:=c->>'term';
  if (c->>'scale'=r->>'scale' and c->>'kind' in ('rank','career') and
      c->>'year' in ('1','2','3') and term in ('1','2') and length(name) between 1 and 120
      and length(s) between 1 and 30 and jsonb_typeof(c->'credits')='number'
      and (c->>'credits')::numeric between .01 and 100) is not true then invalid:=true; continue; end if;
  if c->>'year'='3' and term='2' and (five or jn or v->>'semester'='0') then continue; end if;
  if not cn and not (r->'subjects' ? s) then continue; end if;
  if cn and (s in ('체육','예술','교양','음악','미술') or (name='과학탐구실험' and c->>'grade' is null)) then continue; end if;
  units:=(c->>'credits')::numeric; ach:=c->>'achievement';
  if jn then
   key:=jsonb_build_array(c->>'year',term,s,name)::text;
   if key=any(seen) then invalid:=true; continue; end if;
   seen:=array_append(seen,key);
   if c->>'kind'='career' then
    if c->>'grade' is null then
     if coalesce(ach,'') !~ '^[A-C]$' then invalid:=true; continue; end if;
     careers:=array_append(careers,(r->'career'->>(strpos('ABC',ach)-1))::numeric);
     continue;
    end if;
    ranked_career:=true;
   end if;
  end if;
  if c->>'grade' is not null then
   if (jsonb_typeof(c->'grade')='number' and c->>'grade' ~ '^[1-9]$'
       and (c->>'grade')::int<=(r->>'scale')::int) is not true then invalid:=true; continue; end if;
   grade:=(c->>'grade')::int-1;
  else
   if c->>'kind'<>'career' then invalid:=true; continue; end if;
   grade:=app96_private.d4_band(c->'distribution',ach,five);
   if grade is null then need_distribution:=true; continue; end if;
   if five then
    -- The plan lists a distribution score but does not explicitly combine
    -- it with an achievement score for courses without a rank.
    parts:=parts||jsonb_build_object('석차 없는 과목 · 성취도 분포 환산 '||(r->'rank'->>grade)||'점',r->'rank'->grade);
    unranked:=true; continue;
   end if;
  end if;
  pts:=(r->'rank'->>grade)::numeric;
  if jn then
   weighted:=weighted+pts*units;
   credits:=credits+units;
   continue;
  end if;
  if five then
   if coalesce(ach,'') !~ '^[A-E]$' then invalid:=true; continue; end if;
   pts:=pts+(r->'career'->>(strpos('ABCDE',ach)-1))::numeric;
  end if;
  key:=jsonb_build_array(c->>'year',s,name)::text;
  acc:=coalesce(groups->key,'{"p":0,"u":0,"n":0}');
  if acc ? term then invalid:=true; continue; end if;
  groups:=groups||jsonb_build_object(key,acc||jsonb_build_object(
    'p',(acc->>'p')::numeric+pts,'u',(acc->>'u')::numeric+units,'n',(acc->>'n')::int+1,
    term,true));
  credits:=credits+units;
  if cn then weighted:=weighted+pts*units; end if;
 end loop;
 if not cn and not jn then
  for acc in select value from jsonb_each(groups) loop
   weighted:=weighted+(acc->>'p')::numeric*(acc->>'u')::numeric/(acc->>'n')::int;
  end loop;
 end if;
 if invalid then missing:=array_append(missing,'과목별 학기·학점·등급제와 같은 학기의 중복 과목을 확인하세요.'); end if;
 if need_distribution then missing:=array_append(missing,'내신 LAB에서 성취도와 성취도별 학생 비율을 확인해 주세요.'); end if;
 if unranked then missing:=array_append(missing,'석차 없는 과목의 최종 합산 방법을 대학에서 확인해 주세요.'); end if;
 if credits=0 and not (need_distribution or unranked) then missing:=array_append(missing,'반영할 교과 성적'); end if;
 if credits>0 and cardinality(missing)=0 then
  if jn then
   -- pp.48–50,60. Comparative attendance is out of scope. Absent fields
   -- are unknown, not perfect attendance. No semester-6 grades for alumni.
   ranked:=trunc(weighted*2.25/credits,10);
   if ranked_career or cardinality(careers)<3 then
    career:=greatest(3,round(ranked*0.06666,2));
   else
    select round(avg(p),3) into career from (select p from unnest(careers) p order by p desc limit 3) best;
   end if;
   parts:=jsonb_build_object('반영 학점',credits,'석차등급산출과목',660+ranked,
       case when ranked_career or cardinality(careers)<3 then '진로선택 비교내신' else '진로선택' end,career);
   if ((v->>'absences')::int between 0 and 21 and (v->>'late')::int between 0 and 63) is true then
    days:=least(21,(v->>'absences')::int+(v->>'late')::int/3);
    attendance:=90+round((21-days)*10::numeric/21,3);
    parts:=parts||jsonb_build_object('출결',attendance);
    total:=660+ranked+career+attendance;
   else
    missing:=array_append(missing,'학생부의 미인정 결석과 지각·조퇴·결과 횟수를 확인하세요.');
   end if;
   return jsonb_build_object('score',total,'missing',missing,'parts',parts);
  end if;
  total:=case when cn then weighted/credits else round(40+4*weighted/credits,2) end;
  parts:=parts||jsonb_build_object('반영 학점',credits,'교과 반영점수',total);
 end if;
 return jsonb_build_object('score',total,'missing',missing,'parts',parts);
end $$;

create function app96_private.d4region_minimum(r jsonb,v jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select case when r->>'year'='2028' then app96_private.x28_minimum(r,v)
 else app96_private.d3region_minimum(r||jsonb_build_object('formula',
  case when r#>>'{minimum,0,inquiry}'='best' then 'subject_three' else 'average' end),v) end
$$;
revoke all on function app96_private.d4_band(jsonb,text,boolean),app96_private.d4region(jsonb,jsonb),
 app96_private.d4region_minimum(jsonb,jsonb) from public,anon,authenticated;

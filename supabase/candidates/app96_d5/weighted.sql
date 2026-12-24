-- Sogang pp. 10,28,32 / Seokyeong pp. 8,10,14,15 of the respective plan PDFs.
create function app96_private.d5_weighted(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 ranked boolean:=r->>'formula'='rank_credit'; dual boolean:=r->>'formula'='dual_mean'; c jsonb; k text; t int; idx int; subject text;
 terms int[]:='{}'; seen text[]:='{}'; scale int:=(r->>'scale')::int; credits numeric; g int; a int;
 points numeric[]:=array[0,0,0,0]; units numeric[]:=array[0,0,0,0];
 score numeric; part jsonb:='{}'; missing text[]:='{}'; days int;
 labels text[]:=array['국어','영어','수학','사회·과학'];
begin
 if jsonb_typeof(v->'courses') is distinct from 'array' or jsonb_array_length(v->'courses') not between 1 and 180
    or v->>'confirmed' is distinct from '1' then
    return '{"score":null,"missing":["내신 LAB에서 반영 학기와 과목을 확인하세요."],"parts":{}}'; end if;
 if ranked and r->'fields' @> '[{"key":"department"}]' and coalesce(v->>'department','') not in ('1','2')
 then return '{"score":null,"missing":["모집단위 소속을 확인하세요."],"parts":{}}'; end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  if (c->>'year' in ('1','2','3') and c->>'term' in ('1','2') and c->>'scale'=r->>'scale'
   and length(trim(c->>'subject'))>0 and length(trim(c->>'name'))>0 and jsonb_typeof(c->'credits')='number'
   and (c->>'credits')::numeric between .01 and 100) is not true then
    missing:=array['학기·과목명·학점과 등급제를 확인하세요.']; exit; end if;
  t:=((c->>'year')::int-1)*2+(c->>'term')::int;
  subject:=c->>'subject';
  if t>5 or subject in ('체육','예술','미술','음악') then continue; end if;
  idx:=case subject when '국어' then 1 when '영어' then 2 when '수학' then 3
      when '사회' then 4 when '한국사' then 4 when '과학' then 4 end;
  if ranked and (subject in ('한국사','기타') or idx is null or c->>'category'='convergence'
    or (subject='과학' and coalesce(v->>'department','1')='1')) then continue; end if;
  if not dual and not ranked and (idx is null or regexp_replace(c->>'name','[[:space:]]','','g') like '과학탐구실험%'
    or (scale=5 and idx=4 and c->>'category'='convergence') or (scale=9 and c->>'kind'='career')) then continue; end if;
  k:=jsonb_build_array(t,subject,regexp_replace(c->>'name','[[:space:]]','','g'))::text;
  if k=any(seen) then missing:=array['중복 과목을 확인하세요.']; exit; end if;
  seen:=array_append(seen,k);
  credits:=(c->>'credits')::numeric;
  g:=case when (c->>'grade')~'^[1-9]$' then (c->>'grade')::int end;
  a:=case when (c->>'achievement')~'^[ABCDE]$' then strpos('ABCDE',c->>'achievement') end;
  if not dual and not ranked and g is null and c->>'grade' is null and c->>'kind'='career' then continue; end if;
  if (g is null and (not dual or c->>'grade' is not null or c->>'category' is distinct from 'convergence'))
     or g>scale or (scale=5 and not ranked and a is null) then missing:=array['등급과 성취도를 확인하세요.']; exit; end if;
  if not t=any(terms) then terms:=array_append(terms,t); end if;
  if ranked then
   points[1]:=points[1]+credits*(array[100,98,90,60,0])[g]; units[1]:=units[1]+credits;
  elsif dual then
   if g is not null then
    points[1]:=points[1]+credits*g; units[1]:=units[1]+credits;
   end if;
   points[2]:=points[2]+credits*(array[100,90,70,40,0])[a]; units[2]:=units[2]+credits;
  else
   units[idx]:=units[idx]+credits;
   points[idx]:=points[idx]+credits*case when scale=9 then (array[100,99,98,97,96,95,90,80,60])[g]
    else (array[[100,100,99,97,96],[100,99,98,96,95],[99,98,97,95,90],[97,96,95,90,80],[96,95,90,80,60]])[a][g] end;
  end if;
 end loop;
 if cardinality(missing)=0 and ranked then
  days:=(v->>'absences')::int+(v->>'late')::int/3;
  if days is null or cardinality(terms)<3 then missing:=array['3학기 이상 반영 성적과 미인정 출결 횟수'];
  else
   part:=jsonb_build_object('교과',trunc(points[1]/units[1],2)*.9,
    '출결',case when days<=4 then 10 when days<=6 then 9 when days<=8 then 7 when days<=10 then 5 when days<=12 then 2 else 0 end);
   select sum(value::numeric) into score from jsonb_each_text(part);
  end if;
 elsif cardinality(missing)=0 and dual then
  days:=(v->>'absences')::int+(v->>'late')::int/3;
  if days is null then missing:=array_append(missing,'미인정 결석·지각 등 횟수'); end if;
  if cardinality(terms)<4 or units[1]=0 then missing:=array_append(missing,'4학기 이상 교과 성적'); end if;
  if cardinality(missing)=0 then
   part:=jsonb_build_object('석차등급',round((5-round(points[1]/units[1],4))*200,2),
    '성취도',round(points[2]/units[2],2),'출결',case when days<=3 then 100 when days<=6 then 98
    when days<=9 then 96 when days<=14 then 90 else 0 end);
   select sum(value::numeric) into score from jsonb_each_text(part);
  end if;
 elsif cardinality(missing)=0 and cardinality(terms)>0 then
  score:=0;
  for j in 1..4 loop
   part:=part||jsonb_build_object(labels[j],case when units[j]<4 then 0 else points[j]/units[j] end);
   score:=score+(part->>labels[j])::numeric*(r->'weights'->>(j-1))::numeric/100;
  end loop;
  part:=part||jsonb_build_object('교과 가중평균(100점 기준)',score);
  score:=null; missing:=array['최종 교과 배점 확인 필요'];
 elsif cardinality(missing)=0 then missing:=array['반영할 과목이 없어요.']; end if;
 return jsonb_build_object('score',score,'parts',part,'missing',missing);
end $$;

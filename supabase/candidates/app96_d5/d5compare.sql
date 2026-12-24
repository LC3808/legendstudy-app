-- Read-only. Null means the basis or school record is insufficient. Never use
-- a typed mean as a fallback when an automatic calculation is incomplete.
create function app96_private.d5compare(r jsonb, v jsonb) returns numeric
language plpgsql immutable set search_path='' as $$
declare
 f text:=substr(r->>'formula',7); yr int:=(r->>'year')::int;
 series text:=v->>'series'; c jsonb; cs jsonb:=v->'courses'; subj text;
 cohort int; attended int; semesters int:=0; last_term int; seen text[]:='{}'; k text;
 units numeric; grade int; ach text; point numeric; total numeric:=0; weight numeric:=0;
 electives jsonb:='[]'; extra numeric:=0; ew numeric:=0; a numeric; b numeric;
 d jsonb; dist numeric:=0; pct numeric; letter text;
begin
 if r->>'mode' is distinct from 'indicator' or r->>'scale' is distinct from '9'
   or v->>'exam_kind' is distinct from 'manual' or v->>'same_basis' is distinct from '1'
   or v?'exam_year' or v->>'department' is null then return null; end if;
 if cs is null or cs='[]' then
  -- Field bounds and department index are also validated by d5_score.
  if jsonb_typeof(v->'mean')='number' and (v->>'mean')::numeric between
    (r#>>'{fields,0,min}')::numeric and (r#>>'{fields,0,max}')::numeric then
   return (v->>'mean')::numeric;
  end if;
  return null;
 end if;
 if v?'mean' or jsonb_typeof(cs)<>'array' then return null; end if;
 if jsonb_array_length(cs)>256 or (f in ('hufs','kmu','uos24') and coalesce(series,'') not in ('1','2'))
   then return null; end if;
 for c in select * from jsonb_array_elements(cs) loop
  if c->>'scale' is distinct from '9' or coalesce(c->>'entry_year','') !~ '^[0-9]{4}$'
    or coalesce(c->>'year','') !~ '^[1-3]$' or coalesce(c->>'term','') !~ '^[12]$'
    or coalesce(c->>'kind','') not in ('career','rank')
    or coalesce(c->>'subject','')='' or coalesce(c->>'name','')=''
    or jsonb_typeof(c->'credits') is distinct from 'number' then return null; end if;
  cohort:=coalesce(cohort,(c->>'entry_year')::int);
  if (c->>'entry_year')::int<>cohort or cohort<2019 or cohort>yr-3 or (f='sg' and cohort<>yr-3)
    then return null; end if;
  attended:=2*((c->>'year')::int-1)+(c->>'term')::int;
  last_term:=case when cohort=yr-3 or f in ('sg','ew24','ew25','hy24','hy25','kmu') then 5 else 6 end;
  if attended>last_term then continue; end if;
  k:=attended::text||':'||regexp_replace(c->>'name','[[:space:]]','','g');
  if k=any(seen) then return null; end if;
  seen:=array_append(seen,k);
  subj:=c->>'subject';
  if f in ('five','weighted') and subj='한국사' then continue; end if;
  if f not in ('all','sg','uos24','uos25') and subj not in ('국어','수학','영어','과학','사회','한국사')
    then return null; end if;
  if (f in ('hufs','kmu') or (f='uos24' and c->>'kind'='career'))
    and subj not in ('국어','수학','영어',case when series='1' then '사회' else '과학' end) then continue; end if;
  units:=(c->>'credits')::numeric;
  if units<=0 or units>99 then return null; end if;
  if c->>'kind'='rank' then
   if coalesce(c->>'grade','') !~ '^[1-9]$' or c->>'category'='career' then return null; end if;
   grade:=(c->>'grade')::int;
   semesters:=semesters | (1<<(attended-1));
   if f in ('five','all','hufs') then units:=1; end if;
   point:=case
    when f in ('five','all','weighted','hufs','sg') then grade
    when f='pnu' then (array[100,99,98,97,96,95,90,60,0])[grade]
    when f='ku' then (array[10,9.97,9.94,9.9,9.86,9.8,8,6,0])[grade]
    when f in ('hy24','hy25') then (array[100,96,89,77,60,40,23,11,0])[grade]
    when f in ('ew24','ew25') then (array[10,9.6,9.2,8.6,7.8,7,5,2,0])[grade]
    when f in ('uos24','uos25') then (array[100,98,95,86,71,50,30,15,0])[grade]
    when f='kmu' then (array[100,99,98,95,90,70,50,30,0])[grade] end;
   if point is null then return null; end if;
   total:=total+point*units;
   weight:=weight+units;
  else
   if c->>'grade' is not null then return null; end if;
   -- Non-ranked general courses are not career electives.
   if f not in ('sg','ew24','ew25','hy24','uos24','uos25','kmu') then continue; end if;
   if c->>'category' is null then return null; end if;
   if c->>'category'<>'career' then continue; end if;
   ach:=c->>'achievement';
   if coalesce(ach,'') not in ('A','B','C') then return null; end if;
   if f='sg' then
    d:=c->'distribution';
    if jsonb_typeof(d) is distinct from 'object' or d-array['A','B','C']<>'{}' then return null; end if;
    dist:=0; point:=0;
    foreach letter in array array['A','B','C'] loop
     if jsonb_typeof(d->letter) is distinct from 'number' then return null; end if;
     pct:=(d->>letter)::numeric;
     if pct not between 0 and 100 or (ach=letter and pct=0) then return null; end if;
     dist:=dist+pct;
     if ach=letter then point:=pct/2;
     elsif point>0 then point:=point+pct; end if;
    end loop;
    if dist not between 99.9 and 100.1 then return null; end if;
    extra:=extra+round(point,2);
   else
    point:=case when f in ('ew24','ew25') then (array[10,8.6,5])[strpos('ABC',ach)]
      when f='hy24' then (array[100,99,98])[strpos('ABC',ach)]
      when f='kmu' then (array[100,98,90])[strpos('ABC',ach)]
      else (array[100,97,90])[strpos('ABC',ach)] end;
    electives:=electives||jsonb_build_object('p',point,'w',units);
   end if;
  end if;
 end loop;
 if weight=0 or semesters<>(1<<last_term)-1 then return null; end if;
 a:=total/weight;
 if f in ('five','weighted','all','hufs') then return a;
 elsif f='pnu' then return trunc(trunc(a,4)*0.8,4);
 elsif f='ku' then return a*70;
 elsif f='hy25' then return a*9;
 elsif f='sg' then
  if extra=0 then return null; end if;
  return (9-round(a,2))*100+least(100,round(extra/2,2));
 end if;
 if f='hy24' then
  if jsonb_array_length(electives)<3 or exists(
   select from (select p,w, row_number() over (order by p desc,w desc) n
     from jsonb_to_recordset(electives) as t(p numeric,w numeric)) q
   group by p having min(n)<=3 and max(n)>3 and min(w)<>max(w)) then return null; end if;
 end if;
 select sum(p*w),sum(w) into extra,ew from (
  select * from jsonb_to_recordset(electives) as t(p numeric,w numeric)
   order by p desc,w desc limit case when f in ('kmu','uos24','hy24') then 3 end
 ) e;
 if ew is null then
  -- Only these two explicitly permit an empty career component.
  return case when f='uos25' then round(a,7)*10 when f='kmu' then a*10 end;
 end if;
 b:=extra/ew;
 return case f
  when 'hy24' then round((total+extra)*10/(weight+ew),3)
  when 'ew24' then (a*0.9+b*0.1)*80
  when 'ew25' then (a*0.8+b*0.2)*80
  when 'uos24' then a*9+b
  when 'uos25' then round(a,7)*9+round(b,7)
  when 'kmu' then a*8.5+b*1.5 end;
end $$;
revoke all on function app96_private.d5compare(jsonb,jsonb) from public,anon,authenticated;

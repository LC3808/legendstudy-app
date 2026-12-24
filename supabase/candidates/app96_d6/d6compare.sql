-- 2025 admissions from the 2025 criterion and the following results edition.
-- Kookmin 2023 uses the older rank-only policy. Read-only, with no fallback.
create function app96_private.d6compare_r4(r jsonb, v jsonb) returns numeric
language plpgsql immutable set search_path='' as $$
declare
 f text:=substr(r->>'formula',7);
 yr int:=(r->>'year')::int;
 series text:=coalesce(v->>'series','');
 cs jsonb:=v->'courses';
 unit_name text;
 graduated boolean:=f in ('cnu25','smwu25','cbnu25');
 annual jsonb:='[]'; cbnu_points numeric[]:=array[10,9.5,9,8.5,8,7.5,7,4,0];
 c jsonb; term int; last_term int; mask int:=0;
 subj text; idx int; i int; u numeric; p numeric; g int; a int;
 sums numeric[]:=array[0,0,0,0,0]; credits numeric[]:=array[0,0,0,0,0];
 d jsonb; pa numeric; pb numeric; pc numeric; pct numeric;
 careers jsonb:='[]'; total numeric:=0; course record;
begin
 if (f='kmu23' and yr<>2023) or (f<>'kmu23' and yr<>2025)
   or (f in ('inu25','kmu23') and series not in ('1','2'))
   or (f in ('seoultech25','sejong25') and series not in ('1','2','3')) then return null; end if;
 -- Refuse a selection that conflicts with an explicit track label.
 if f in ('inu25','seoultech25','kmu23','sejong25') then
  if coalesce(v->>'department','') !~ '^[0-9]{1,4}$' then return null; end if;
  unit_name:=r#>'{fields,1,options}'->>((v->>'department')::int);
  if unit_name is null
   or (f='sejong25' and (case unit_name when '자유전공학부' then '3' when '경영학부' then '1' else '2' end)<>series)
   or (f='seoultech25' and ((unit_name='건축학부건축학전공')<>(series='3')))
   or (f='seoultech25' and unit_name='자유전공학부(창의융합대학)' and series<>'2')
   or (f='inu25' and unit_name in ('패션산업학과','디자인학부') and series<>'1')
   or (unit_name ~ '(인문[)\]]?|_인문)$' and series<>'1')
   or (unit_name ~ '(자연[)\]]?|_자연)$' and series<>'2') then return null; end if;
 end if;
 -- D5 enforces 9-grade transcripts, term coverage, consistent cohorts,
 -- unique courses, credit bounds and explicit same-basis confirmation.
 if app96_private.d5compare(r||jsonb_build_object('formula',
    case when graduated then 'd5cmp_all' else 'd5cmp_hy25' end),v) is null then return null; end if;
 last_term:=case when graduated and (cs#>>'{0,entry_year}')::int<yr-3 then 6 else 5 end;
 for c in select * from jsonb_array_elements(cs) loop
  term:=2*((c->>'year')::int-1)+(c->>'term')::int;
  if term>last_term then continue; end if;
  subj:=c->>'subject';
  u:=(c->>'credits')::numeric;
  if f='cnu25' then
   if subj in ('체육','예술','음악','미술','교양') then continue; end if;
   if subj not in ('국어','수학','영어','한국사','사회','과학','기술·가정','기술가정','제2외국어','한문') then return null; end if;
  elsif subj not in ('국어','영어','수학','과학','사회','한국사') then continue;
  end if;
  if subj='한국사' and f in ('inu25','seoultech25') then subj:='사회'; end if;
  if f in ('kmu23','inu25','seoultech25','sejong25') and series<>'3'
     and subj not in ('국어','영어','수학',case when series='1' then '사회' else '과학' end) then continue; end if;
  if f='sejong25' and series='3' and subj not in ('국어','영어','수학') then continue; end if;
  if f='ajou25' and subj='한국사' then continue; end if;
  idx:=case when f='ajou25' then array_position(array['국어','수학','영어','사회','과학'],subj) else 1 end;
  if c->>'kind'='rank' then
   g:=(c->>'grade')::int;
   mask:=mask|(1<<(term-1));
   p:=case f
    when 'kmu23' then (array[100,99,98,95,90,70,50,30,0])[g]
    when 'seoultech25' then (array[1000,990,980,970,960,800,500,250,0])[g]
    when 'cnu25' then 110-10*g
    when 'cbnu25' then cbnu_points[g]
    when 'sejong25' then (array[1000,990,980,950,900,800,700,500,0])[g]
    when 'ajou25' then (array[100,99,98,95,90,85,75,65,0])[g]
    else g end;
   if f='inu25' then u:=1; end if;
  else
   if f in ('kmu23','inu25') then continue; end if;
   if c->>'category' is null then return null; end if;
   if c->>'category'<>'career' then continue; end if;
   if coalesce(c->>'achievement','') not in ('A','B','C') then return null; end if;
   a:=strpos('ABC',c->>'achievement');
   if f in ('cnu25','cbnu25') then
    if a=1 then g:=1;
    else
     d:=c->'distribution';
     if jsonb_typeof(d) is distinct from 'object' or d-array['A','B','C']<>'{}'
        or jsonb_typeof(d->'A') is distinct from 'number'
        or jsonb_typeof(d->'B') is distinct from 'number'
        or jsonb_typeof(d->'C') is distinct from 'number' then return null; end if;
     pa:=(d->>'A')::numeric; pb:=(d->>'B')::numeric; pc:=(d->>'C')::numeric;
     pct:=case a when 2 then pb+pc else pc end;
     if least(pa,pb,pc)<0 or greatest(pa,pb,pc,pct)>100 or pa+pb+pc not between 99.9 and 100.1
         or pct<>round(pct,1) or (array[pa,pb,pc])[a]=0 then return null; end if;
     g:=1+(select count(*) from unnest(array[96,89,77,60,40,23,11,4]) n where pct<=n);
    end if;
    p:=case when f='cbnu25' then cbnu_points[g] else 110-10*g end;
   elsif f='sejong25' then
    if series='3' then idx:=2; end if;
    p:=(array[1000,980,900])[a];
   elsif f='seoultech25' then p:=(array[1000,980,960])[a];
   else
    careers:=careers||jsonb_build_object('area',idx,'lvl',a,'units',u);
    continue;
   end if;
  end if;
  if f='cbnu25' then
   if regexp_replace(c->>'name','[[:space:]]','','g')='' then return null; end if;
   annual:=annual||jsonb_build_object('school_year',c->>'year','area',subj,'units',u,
         'subject_name',regexp_replace(c->>'name','[[:space:]]','','g'),'points',p);
  else
   credits[idx]:=credits[idx]+u;
   sums[idx]:=sums[idx]+u*p;
  end if;
 end loop;
 if mask<>(1<<last_term)-1 then return null; end if;
 if f='cbnu25' then
  -- Average the semester points for the same course *within* one grade,
  -- then apply that year's combined course credits.
  select sum(m.score*m.units)*4/sum(m.units)+40 into total from (
    select avg(t.points) score,sum(t.units) units
    from jsonb_to_recordset(annual) t(school_year int,area text,subject_name text,units numeric,points numeric)
    group by t.school_year,t.area,t.subject_name
  ) m;
  return total;
 end if;
 if f='smwu25' and jsonb_array_length(careers)<3 then return null; end if;
 -- Sookmyung explicitly ranks ties by units. Ajou does not specify a
 -- tie-break for unequal credits, so reject that particular boundary.
 for course in
  select *,row_number() over(partition by area order by lvl,units desc) pos,
      min(units) over(partition by area,lvl) lo,max(units) over(partition by area,lvl) hi
  from jsonb_to_recordset(careers) t(area int,lvl int,units numeric)
 loop
  if course.pos<=3 then
   idx:=course.area;
   if f='ajou25' and course.pos=3 and course.lo<>course.hi and
      (select count(*) from jsonb_array_elements(careers) j
       where (j->>'area')::int=idx and (j->>'lvl')::int<=course.lvl)>3 then return null; end if;
   p:=case when f='ajou25' then (array[100,98,90])[course.lvl] else (array[1,3,5])[course.lvl] end;
   credits[idx]:=credits[idx]+course.units;
   sums[idx]:=sums[idx]+course.units*p;
  end if;
 end loop;
 if f='ajou25' then
  for i in 1..5 loop
   if credits[i]=0 then return null; end if;
   total:=total+sums[i]/credits[i];
  end loop;
  return total/5;
 end if;
 if credits[1]=0 or (f='seoultech25' and credits[1]<90) then return null; end if;
 p:=sums[1]/credits[1];
 if f='sejong25' and series='3' then
  -- 2025 세종대 시행계획 VIII p.22 and the confirmed portal criterion.
  if credits[1]+credits[2]<=50 or credits[2]=0 then return null; end if;
  return trunc(p*0.8+sums[2]*0.2/credits[2],8);
 end if;
 return case f when 'smwu25' then (11-p)*100 when 'seoultech25' then round(p,2)
  when 'kmu23' then p*10 when 'inu25' then p when 'cnu25' then p when 'sejong25' then trunc(p,8) end;
end $$;
revoke all on function app96_private.d6compare_r4(jsonb,jsonb) from public,anon,authenticated;

-- Keep the D5 input contract. Do not substitute a typed score for incomplete courses.
create function app96_private.d6compare(r jsonb, v jsonb) returns numeric
language plpgsql immutable set search_path='' as $$
declare
 f text:=substr(r->>'formula',7); yr int:=(r->>'year')::int; cs jsonb:=v->'courses';
 cohort int; last_term int; term int; mask int:=0; c jsonb; subj text; name text;
 enrolled int; series text:=coalesce(v->>'series',''); general boolean; idx int; u numeric;
 credits numeric[]:=array[0,0,0,0]; sums numeric[]:=array[0,0,0,0];
 weights numeric[]; i int; g int; a int; p numeric; mean numeric; best numeric; w numeric;
 careers jsonb:='[]'; other jsonb:='{}'; choices jsonb:='{}'; common jsonb:='{}';
 d jsonb; pct numeric; pa numeric; pb numeric; pc numeric; converted numeric;
 scale numeric[]:=array[100,98,94,86,70,55,40,20,0];
begin
 if f in ('kmu23','inu25','ajou25','seoultech25','cnu25','smwu25','cbnu25','sejong25') then
  if cs is null or cs='[]' then return app96_private.d5compare(r,v); end if;
  return app96_private.d6compare_r4(r,v);
 end if;
 if f is null or f not in ('pnu23','uos23','hy23','sg23','ssu','korea','korea25','hongik24','ew23','inha')
    or cs is null or cs='[]' then return app96_private.d5compare(r,v); end if;
 if jsonb_typeof(cs)<>'array' or jsonb_array_length(cs)>256 then return null; end if;
 -- Validate subject identity, credit bounds, academic years, coverage, grade
 -- scale and duplicates with the existing engine, before applying exclusions.
 -- The existing five-term validator is used for graduates of Hongik and Ewha.
 if app96_private.d5compare(r||jsonb_build_object('formula',
     case when f in ('hongik24','ew23') then 'd5cmp_hy25' else 'd5cmp_all' end),v) is null then return null; end if;
 cohort:=(cs#>>'{0,entry_year}')::int;
 if (f='korea' and yr<>2023) or (f='inha' and yr not in (2023,2024))
   or (f='korea25' and (yr not in (2024,2025) or cohort<>yr-3))
   or (f='hongik24' and yr<>2024)
   or (f='ssu' and yr not in (2023,2024,2025))
   or (f not in ('korea','korea25','inha','ssu','hongik24') and yr<>2023)
   or (f in ('sg23','hy23') and cohort<>yr-3)
   or (f in ('pnu23','uos23','inha','hongik24') and series not in ('1','2'))
   or (f='ssu' and series not in ('1','2','3','4')) then return null; end if;
 last_term:=case when cohort=yr-3 or f in ('hongik24','ew23') then 5 else 6 end;
 if f='ssu' then
  weights:=case series when '1' then array[35,15,35,15] when '2' then array[15,35,25,25]
    when '3' then array[15,35,35,15] when '4' then case when yr=2025 then array[30,20,30,20]
    else array[15,35,25,25] end end;
 end if;
 for c in select * from jsonb_array_elements(cs) loop
  term:=2*((c->>'year')::int-1)+(c->>'term')::int;
  if term>last_term then continue; end if;
  subj:=c->>'subject';
  name:=regexp_replace(c->>'name','[[:space:]]','','g');
  u:=(c->>'credits')::numeric;
  general:=c->>'kind'='rank';
  if name='' or (not general and c->>'grade' is not null) then return null; end if;
  if f not in ('korea','korea25','uos23') and subj not in ('국어','수학','영어','사회','한국사','과학') then continue; end if;
  if f in ('ssu','hongik24') and subj='한국사' then subj:='사회'; end if;
  if f='ssu' and not (yr<2025 and series='4') and subj in ('사회','과학')
     and (subj='과학')<>(series='2') then continue; end if;
  if (f in ('inha','hongik24') or (f='uos23' and not general)) and subj not in ('국어','수학','영어',
     case when series='1' then '사회' else '과학' end) then continue; end if;
  idx:=1;
  if general then
   g:=(c->>'grade')::int;
   case f
    when 'ssu' then
     idx:=case subj when '국어' then 1 when '수학' then 2 when '영어' then 3 else 4 end;
     p:=(array[10,9.5,9,8.5,8,7,5,3,0])[g];
    when 'ew23' then p:=(array[10,9.6,9.2,8.6,7.8,7,5,2,0])[g];
    when 'inha' then p:=(array[10,9.8,9.6,9.4,9,8,4,2,0])[g];
    when 'korea25' then
     if jsonb_typeof(c->'enrollment') is distinct from 'number'
       or (c->>'enrollment') !~ '^[1-9][0-9]{0,5}$' then return null; end if;
     enrolled:=(c->>'enrollment')::int;
     -- Only the non-blank cells in the official small-class adjustment table.
     p:=case when enrolled>12 then g
             when enrolled=1 and g=5 then g-4
             when enrolled=2 and g in (4,6) then g-3
             when enrolled between 3 and 4 and g between 3 and 7 then g-2
             when enrolled between 5 and 12 and g between 2 and 8 then g-1 end;
     if p is null then return null; end if;
    when 'hy23','hongik24' then p:=(array[100,96,89,77,60,40,23,11,0])[g];
    when 'uos23' then
     p:=(array[100,98,95,86,71,50,30,15,0])[g];
     if not (subj in ('국어','영어','수학') or (series='1' and subj in ('사회','한국사'))
             or (series='2' and subj='과학')) then idx:=2; end if;
    when 'pnu23' then
     p:=(array[100,99,98,97,96,95,90,60,0])[g];
     if name in ('국어','수학','영어','통합사회','통합과학','한국사') then
      if subj<>replace(name,'통합','') and not (name='한국사' and subj='사회') then return null; end if;
      common:=common||jsonb_build_object(name,true);
     else
      if c->>'category'='common' then return null; end if;
      if subj not in ('국어','수학','영어',case when series='1' then '사회' else '과학' end) then continue; end if;
      choices:=choices||jsonb_build_object(name,true);
      idx:=2;
     end if;
    else p:=g;
   end case;
   mask:=mask|(1<<(term-1));
  else
   if c->>'category' is null then return null; end if;
   if c->>'category'<>'career' then continue; end if;
   if coalesce(c->>'achievement','') not in ('A','B','C') then return null; end if;
   a:=strpos('ABC',c->>'achievement');
   if f='ew23' then
     idx:=2;
     p:=(array[10,8.6,5])[a];
   elsif f='hongik24' then
     idx:=2;
     p:=(array[10,9,7])[a];
    elsif f in ('sg23','korea','korea25') then
    d:=c->'distribution';
    if jsonb_typeof(d) is distinct from 'object' or d-array['A','B','C']<>'{}'
      or jsonb_typeof(d->'A') is distinct from 'number' or jsonb_typeof(d->'B') is distinct from 'number'
      or jsonb_typeof(d->'C') is distinct from 'number' then return null; end if;
    pa:=(d->>'A')::numeric; pb:=(d->>'B')::numeric; pc:=(d->>'C')::numeric;
    if least(pa,pb,pc)<0 or greatest(pa,pb,pc)>100 or pa+pb+pc not between 99.9 and 100.1
      or (array[pa,pb,pc])[a]=0 then return null; end if;
    if f='sg23' then
     idx:=2;
     p:=round(case a when 1 then pa/2+pb+pc when 2 then pb/2+pc else pc/2 end,2);
    else
     pct:=case a when 1 then 0 when 2 then pa else pa+pb end;
     if pct<>round(pct,1) or pct>100 then return null; end if;
     converted:=1+(select count(*) from unnest(array[4,11,23,40,60,77,89,96]) n where n<pct);
     p:=case a when 1 then 1+case when yr=2023 then pa/100 else 0 end
       when 2 then converted+(pa+pb)/100 else converted+(pa+pb+pc)/100 end;
    end if;
   elsif f='ssu' then
    p:=(array[10,9.5,9])[a];
    careers:=careers||jsonb_build_object('p',p,'w',u);
    continue;
   elsif f='pnu23' then
    if subj<>'한국사' then other:=other||jsonb_build_object(name,greatest(101-a,(other->>name)::int)); end if;
    continue;
   else
    p:=case f when 'uos23' then (array[100,97,90])[a] when 'inha' then (array[10,9.8,9.4])[a]
       else (array[100,99,98])[a] end;
    careers:=careers||jsonb_build_object('p',p,'w',u);
    continue;
   end if;
  end if;
  sums[idx]:=sums[idx]+u*p;
  credits[idx]:=credits[idx]+u;
 end loop;
 if mask<>(1<<last_term)-1 or credits[1]=0 then return null; end if;
 mean:=sums[1]/credits[1];
 if f='ew23' then
  if credits[2]=0 then return null; end if;
  return (round(mean,5)*0.9+round(sums[2]/credits[2],5)*0.1)*80;
 elsif f='hongik24' then
  if credits[2]=0 then return null; end if;
  return mean*0.9+sums[2]/credits[2];
 elsif f in ('korea','korea25') then
  if mean>=9 then return 0; end if;
  g:=floor(mean);
  return 0.8*((scale[g]-scale[g+1])*(g+1-mean)+scale[g+1]);
 elsif f='sg23' then
  if credits[2]=0 then return null; end if;
  return (9-round(mean,2))*100+round(sums[2]/credits[2],2);
 elsif f='pnu23' then
  -- Only named common courses can be separated from the combined LAB category.
  if (select count(*) from jsonb_object_keys(common))<>6
     or (select count(*) from jsonb_object_keys(choices))<10 then return null; end if;
  select avg(score) into best from (
    select value::numeric score from jsonb_each_text(other) order by score desc limit 3) e;
  return trunc(trunc(mean,4)*0.3+trunc(sums[2]/credits[2],4)*0.5+trunc(coalesce(best,0),4)*0.2,4);
 end if;
 if f in ('hy23','inha') and jsonb_array_length(careers)<3 then return null; end if;
 if f='hy23' and exists(
   select from (select p0,w0,row_number() over(order by p0 desc,w0 desc) n
       from jsonb_to_recordset(careers) as t(p numeric,w numeric),
       lateral (select t.p as p0,t.w as w0) v0) ranks
   group by p0 having min(n)<=3 and max(n)>3 and min(w0)<>max(w0)) then return null; end if;
 select sum(x.p*x.w),sum(x.w) into best,w from (
  select t.p,t.w from jsonb_to_recordset(careers) t(p numeric,w numeric)
  order by t.p desc,t.w desc limit case when f<>'ssu' then 3 end) x;
 if coalesce(w,0)=0 then return null; end if;
 if f='ssu' then
  mean:=0;
  for i in 1..4 loop
   if credits[i]=0 then return null; end if;
   mean:=mean+trunc(sums[i]*weights[i]/(credits[i]*100),5);
  end loop;
  return trunc(mean*8,3)+trunc(trunc(best/w,5)*2,3);
 elsif f='uos23' then
  if credits[2]=0 then return null; end if;
  return 9*(mean*0.7+sums[2]/credits[2]*0.3)+best/w;
 elsif f='inha' then return 900+round((sums[1]+best)*10/(credits[1]+w),2);
 else return (sums[1]+best)*10/(credits[1]+w); end if;
end $$;
revoke all on function app96_private.d6compare(jsonb,jsonb) from public,anon,authenticated;

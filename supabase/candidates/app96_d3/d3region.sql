-- Reviewed transcript formulas for domestic 9-grade records only.
-- Course data remains in the invoking statement. No lookup of student identity.
create function app96_private.d3region(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 f text:=r->>'formula'; c jsonb; s text; k text; cat text; u numeric; p numeric; i int;
 cutoff int:=7; semesters int[]:='{}'; ranks jsonb:='[]'; electives jsonb:='[]';
 missing text[]:='{}'; parts jsonb:='{}'; invalid boolean:=false;
 rp numeric:=0; ru numeric:=0; cp numeric:=0; cu numeric:=0; ep numeric:=0; eu numeric:=0;
 x numeric; y numeric; w numeric; fill numeric:=0; total numeric;
begin
 if f='adjusted_standard' then
  if r?'adjustment' then
   foreach s in array array['math','inq1','inq2'] loop
    if v->>(s||'_kind') is null then
     return jsonb_build_object('score',null,'parts','{}'::jsonb,'missing',array['수학과 두 탐구 과목의 선택 유형']);
    end if;
    if (v->>(s||'_kind'))::int>0 and v?s then
     v:=v||jsonb_build_object(s,(v->>s)::numeric*(1+(r->>'adjustment')::numeric));
    end if;
   end loop;
  end if;
  if r#>>'{weights,1}'='0' then v:=v||jsonb_build_object('math',0); end if;
  c:=app96_private.x27(r||jsonb_build_object('mode','x27-exam'),v);
  if c->>'score' is null then return c; end if;
  parts:=((c->'parts')-'한국사 가산점')||jsonb_build_object('한국사 감점',c#>'{parts,한국사 가산점}');
  if r#>>'{weights,1}'='0' then parts:=parts-'수학'; end if;
  return c||jsonb_build_object('parts',parts);
 end if;
 if f not in ('common_split','top_three','subject_three','credit_floor') or f is null then
  raise exception 'D_REGION_METHOD';
 end if;
 if jsonb_typeof(v->'courses')<>'array' or jsonb_array_length(v->'courses')>180 then
  raise exception 'D_COURSES';
 end if;
 if v->>'confirmed' is distinct from '1' then
  missing:=array_append(missing,'반영할 학기와 과목을 모두 확인해 주세요.');
 end if;
 if v->>'semester' is null then missing:=array_append(missing,'졸업 여부'); end if;
 if f='common_split' and v->>'semester'='1' then cutoff:=8; end if;
 if f='top_three' and v->>'standard_units' is distinct from '1' then
  missing:=array_append(missing,'지원자 평균 이수단위의 절반 미만은 전 교과 반영 대상이에요. 대학 확인이 필요해요.');
 end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  s:=c->>'subject'; k:=c->>'kind'; cat:=c->>'category';
  if (c->>'scale'='9' and k in ('rank','career') and length(s) between 1 and 30
      and c->>'year' in ('1','2','3') and c->>'term' in ('1','2')
      and jsonb_typeof(c->'credits')='number' and (c->>'credits')::numeric between .01 and 100) is not true
  then invalid:=true; continue; end if;
  i:=(c->>'year')::int*2+(c->>'term')::int;
  if i>cutoff then continue; end if;
  if f='common_split' and cat in ('physical_education','arts') then continue; end if;
  if f='common_split' and (cat in ('common','general','career')) is not true then
   invalid:=true; continue;
  end if;
  if not (r->'subjects' ? s) and not (f='common_split' and cat='career') then continue; end if;
  u:=(c->>'credits')::numeric;
  if k='rank' then
   if (jsonb_typeof(c->'grade')='number' and c->>'grade' ~ '^[1-9]$') is not true or cat='career'
   then invalid:=true; continue; end if;
   p:=(r->'rank'->>((c->>'grade')::int-1))::numeric;
  else
   if cat='common' and f in ('common_split','top_three') then continue; end if;
   if (cat='career' or (cat='common' and s='과학')) is not true or
      (c->>'achievement' in ('A','B','C')) is not true then invalid:=true; continue; end if;
   if f='top_three' and s='한국사' then continue; end if;
   p:=(r->'career'->>(strpos('ABC',c->>'achievement')-1))::numeric;
   if cat='common' then k:='rank'; end if;
  end if;
  if not i=any(semesters) then semesters:=array_append(semesters,i); end if;
  if k='career' then
   electives:=electives||jsonb_build_object('p',p,'u',u);
  elsif f='common_split' and cat='common' then
   cp:=cp+p*u; cu:=cu+u;
  elsif f='subject_three' then
   ranks:=ranks||jsonb_build_object('s',case when s='한국사' then '사회' else s end,'p',p,'u',u);
  else
   rp:=rp+p*u; ru:=ru+u;
  end if;
 end loop;
 if invalid then missing:=array_append(missing,'9등급제 과목의 공통·일반·진로 구분, 등급과 학점을 확인해 주세요.'); end if;
 if f='common_split' and cardinality(semesters)<2 then
  missing:=array_append(missing,'학생부 성적이 두 학기 이상 필요해요.');
 end if;
 if f='subject_three' then
  foreach s in array array['국어','영어','수학','사회','과학'] loop
   select count(*),coalesce(sum(a*b),0),coalesce(sum(b),0) into i,x,y from
   (select (j->>'p')::numeric a,(j->>'u')::numeric b from jsonb_array_elements(ranks) j
    where j->>'s'=s order by a desc,b desc limit 3) t;
   fill:=fill+(3-i)*case when s in ('국어','영어','수학') then 4 else 3 end;
   rp:=rp+x; ru:=ru+y;
  end loop;
 elsif f='credit_floor' then fill:=greatest(70-ru,0);
 end if;
 if ru=0 and f<>'common_split' then missing:=array_append(missing,'석차등급이 있는 반영 과목'); end if;
 if f='top_three' and exists(
   select from (select dense_rank() over(order by a desc) pos,a,b,
     row_number() over(order by a desc,b desc) rn from
     (select (j->>'p')::numeric a,(j->>'u')::numeric b from jsonb_array_elements(electives) j) z) t
   group by pos having min(rn)<=3 and max(rn)>3 and min(b)<>max(b) and min(rn)>1
 ) then
  missing:=array_append(missing,'진로선택 3순위의 성취도가 같고 학점이 달라 대학 확인이 필요해요.');
 end if;
 if cardinality(missing)=0 then
  select coalesce(sum(a*b),0),coalesce(sum(b),0) into ep,eu from
   (select (j->>'p')::numeric a,(j->>'u')::numeric b from jsonb_array_elements(electives) j
    order by a desc,b desc limit case when f in ('common_split','top_three') then 3 else 180 end) t;
  if f='common_split' then
   if ru>0 and cu>0 then
    x:=round(cp/cu,1); y:=round((rp+ep)/(ru+eu),1); w:=case when eu>0 then .3 else .4 end;
   elsif eu>0 and ru+cu>0 then
    x:=round((rp+cp)/(ru+cu),1); y:=round(ep/eu,1); w:=.7;
   else
    x:=round((rp+cp+ep)/(ru+cu+eu),1); y:=0; w:=1;
   end if;
   total:=round(x*w,1)+round(y*(1-w),1);
   parts:=jsonb_build_object('공통 학점',cu,'일반선택 학점',ru,'진로선택 반영 학점',eu);
  elsif f='top_three' then
   x:=rp/ru; y:=ep/nullif(eu,0);
   total:=round(930+70*(case when eu=0 then x else x*.9+y*.1 end)/9.8,2);
   parts:=jsonb_strip_nulls(jsonb_build_object('공통·일반 평균',round(x,5),'진로선택 평균',round(y,5)));
  else
   x:=(rp+fill*(r->'rank'->>8)::numeric)/(ru+fill);
   y:=ep/nullif(eu,0);
   total:=round(case when eu=0 then x else x*.9+y*.1 end,3);
   parts:=jsonb_strip_nulls(jsonb_build_object('공통·일반 평균',round(x,3),'진로선택 평균',round(y,3),'9등급 보충 학점',fill));
  end if;
 end if;
 return jsonb_build_object('score',total,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.d3region(jsonb,jsonb) from public,anon,authenticated;

create function app96_private.d3region_minimum(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
begin
 if r?'minimum' then
  if v->>'exam' is distinct from '1' then
   return jsonb_build_object('status',case when v->>'exam'='2' then 'unmet' else 'unknown' end,
    'message','필수 응시 영역을 확인해 주세요.','combinations','[]'::jsonb);
  end if;
  if r->>'formula' in ('credit_floor','subject_three') then
   -- For these routes only one inquiry subject suffices.
   if v?'g_inq1' or v?'g_inq2' then
    -- The generic combination evaluator needs a pair for min(a,b).
    -- Pass the single best grade as both operands only inside that evaluator.
    v:=v||jsonb_build_object('g_inq1',least((v->>'g_inq1')::int,(v->>'g_inq2')::int),
                              'g_inq2',least((v->>'g_inq1')::int,(v->>'g_inq2')::int));
   end if;
  end if;
 end if;
 return app96_private.d2_combinations(r,v);
end $$;
revoke all on function app96_private.d3region_minimum(jsonb,jsonb) from public,anon,authenticated;

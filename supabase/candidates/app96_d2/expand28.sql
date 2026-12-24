-- 2028 plan rules. Internal only. No answer persistence or campus inference.
create function app96_private.x28_minimum(r jsonb, v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 g jsonb; combo jsonb; k text; grade numeric; total numeric; allowed boolean;
 a numeric:=(v->>'g_inq1')::numeric; b numeric:=(v->>'g_inq2')::numeric;
 h int:=(v->>'history')::int; e int:=(v->>'g_en')::int;
 label text; suffix text; lines text[]:='{}'; pass boolean:=false; uncertain boolean:=false;
 names jsonb:='{"ko":"국어","math":"수학","en":"영어","inq":"탐구","inq1":"통합사회","inq2":"통합과학","history":"한국사"}';
begin
 if not r?'minimum' then
  return jsonb_build_object('status','none','message','이 범위에 등록된 최저 기준이 없어요.','combinations',lines);
 end if;
 if r?'attendance' and v->>'attended' is distinct from '1' then
  return jsonb_build_object('status',case when v->>'attended'='2' then 'unmet' else 'unknown' end,
   'message',r->>'attendance','combinations',lines);
 end if;
 for g in select * from jsonb_array_elements(r->'minimum') loop
  allowed:=true; suffix:='';
  if g?'history' then
   allowed:=h<=(g->>'history')::int; suffix:='한국사 '||(g->>'history')||'등급 이내';
  end if;
  if g?'english' then
   allowed:=allowed and e<=(g->>'english')::int;
   suffix:=concat_ws(' · ',nullif(suffix,''),'영어 '||(g->>'english')||'등급 이내');
  end if;
  for combo in select * from jsonb_array_elements(g->'sets') loop
   label:=''; total:=0;
   for k in select * from jsonb_array_elements_text(combo) loop
    grade:=case
      when k='history' then h
      when k='en' and e=2 and g?'english_bonus' then 1
      when k='en' and e=2 and g?'conditional_english' then
       case v->>'en_share' when '1' then 1 when '2' then 2 end
      when k='inq2' and b=2 and g?'science_bonus' then 1
      when k<>'inq' then (v->>('g_'||k))::numeric
      when a is null or b is null then null
      when g->>'inquiry'='best' then least(a,b)
      when g->>'inquiry'='floor' then floor((a+b)/2)
      when g->>'inquiry'='ceil' then ceil((a+b)/2) else (a+b)/2 end;
    label:=concat_ws(' + ',nullif(label,''),case when k<>'inq' then names->>k
      when g->>'inquiry'='best' then '탐구 상위 1'
      when g->>'inquiry'='floor' then '탐구 평균(버림)'
      when g->>'inquiry'='ceil' then '탐구 평균(올림)' else '탐구 평균' end);
    total:=case when grade is null or total is null then null
     when g?'each' then greatest(total,grade) else total+grade end;
   end loop;
   if allowed and total<=(g->>'limit')::int then
    if not pass then lines:='{}'; end if;
    pass:=true;
   elsif (allowed and total<=(g->>'limit')::int) is null then uncertain:=true;
   end if;
   if pass and (allowed and total<=(g->>'limit')::int) is not true then continue; end if;
   if label<>'' then
    label:=label||case when g?'each' then ' 각 '||(g->>'limit')||'등급 이내 (가장 낮은 등급 '||coalesce(trim_scale(total)::text,'?')||')'
     else ' '||coalesce(trim_scale(total)::text,'?')||' / '||(g->>'limit') end;
   end if;
   lines:=array_append(lines,concat_ws(' · ',nullif(label,''),nullif(suffix,'')));
  end loop;
 end loop;
 if not pass and r?'unresolved_inquiry' then
  return jsonb_build_object('status','unknown','message','한국사 응시와 탐구 반영 방식을 대학에서 확인해 주세요.','combinations',lines);
 end if;
 return jsonb_build_object('status',case when pass then 'met' when uncertain then 'unknown' else 'unmet' end,
 'message',case when pass then '입력한 등급으로 최저 기준을 충족해요.'
 when uncertain then '필요한 영역의 등급과 반영 조건을 확인해 주세요.' else '입력한 등급으로는 기준에 맞는 조합이 없어요.' end,
 'combinations',lines);
end $$;

create function app96_private.x28(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 mode text:=r->>'mode'; t text:=r->>'formula';
 parts jsonb:='{}'; missing text[]:='{}'; score numeric;
 c jsonb; f jsonb; k text; grade int; ach int; units numeric;
 val numeric; pts numeric; code text; weighted numeric:=0; credits numeric:=0;
 group_scores jsonb:='{}'; row_val jsonb; denom numeric; w numeric;
 en numeric; hist numeric; invalid boolean:=false;
 ach_rows jsonb:='[]'; invalid_tie boolean;
 labels jsonb:='{"ko":"국어","math":"수학","en":"영어","inq":"탐구 상위 1","inq1":"통합사회","inq2":"통합과학"}';
begin
 if mode='x28minimum' then
  missing:=array_append(missing,'수능 최저 기준만 확인할 수 있어요.');
 elsif mode='x28course' then
  for f in select * from jsonb_array_elements(r->'fields') loop
   k:=f->>'key';
   if not (r->'checks' ? k) and (not v?k or (f?'options' and v->>k='0')) then
    missing:=array_append(missing,f->>'label');
   end if;
  end loop;
  if cardinality(missing)=0 and t='relative' then
   for grade in 0..4 loop
    val:=(v->>('share_'||substr('abcde',grade+1,1)))::numeric;
    credits:=credits+val;
    pts:=(r->'mids'->>grade)::numeric-(v->>'mean')::numeric;
    weighted:=weighted+round(pts*pts*val/100,1);
   end loop;
   denom:=round(sqrt(weighted),1);
   if credits<>100 or denom<=0 then
    missing:=array_append(missing,'분포 비율 합계와 과목 평균을 확인해 주세요.');
   else
    val:=round(((v->>'raw')::numeric-(v->>'mean')::numeric)/denom+0.1,2);
    grade:=0;
    while grade<8 and val<(r->'bounds'->>grade)::numeric loop grade:=grade+1; end loop;
    score:=(r->'points'->>grade)::numeric;
    parts:=jsonb_build_object('과목 분포점수',denom,'과목 상대점수',val,'과목 환산점수',score);
   end if;
  elsif cardinality(missing)=0 and t='fusion' then
   for grade in 1..3 loop
    ach:=(v->>('fusion'||grade))::int;
    units:=(v->>('credits'||grade))::numeric;
    pts:=(r->'career'->>(ach-1))::numeric;
    parts:=parts||jsonb_build_object('융합선택 '||grade,pts);
    credits:=credits+units;
    weighted:=weighted+pts*units;
   end loop;
   score:=round(weighted/credits,1);
  end if;
  missing:=array_append(missing,'입력한 과목만 반영했어요. 전형 총점과 달라요.');
 elsif mode='x28school' then
  if jsonb_typeof(v->'courses')<>'array' or jsonb_array_length(v->'courses')>180 then raise exception 'D_COURSES'; end if;
  for c in select * from jsonb_array_elements(v->'courses') loop
   if (c->>'scale'='5' and c->>'kind' in ('rank','career') and c->>'year' in ('1','2','3')
    and c->>'term' in ('1','2') and jsonb_typeof(c->'credits')='number'
    and (c->>'credits')::numeric between 0.01 and 100 and length(c->>'subject') between 1 and 30) is not true
   then invalid:=true; continue; end if;
   if not (r->'subjects' ? (c->>'subject')) or
    (c->>'year')::int*2+(c->>'term')::int-2>(r->>'semesters')::int then continue; end if;
   if t='gc-ach' then
    if coalesce(c->>'achievement','')!~'^[A-E]$' then invalid:=true; continue; end if;
    ach:=strpos('ABCDE',c->>'achievement')-1;
    units:=(c->>'credits')::numeric;
    ach_rows:=ach_rows||jsonb_build_array(jsonb_build_object('points',r->'career'->ach,'credits',units));
    continue;
   end if;
   if c->>'kind'='career' and c->>'grade' is null then continue; end if;
   if coalesce(c->>'grade','')!~'^[1-5]$' or (t='cb' and coalesce(c->>'achievement','')!~'^[A-E]$') then
    invalid:=true; continue;
   end if;
   units:=(c->>'credits')::numeric;
   grade:=(c->>'grade')::int-1; ach:=strpos('ABCDE',c->>'achievement')-1;
   pts:=(r->'rank'->>grade)::numeric;
   if t='cb' then
    -- The same course in both terms is averaged before weighting by combined credits.
    if coalesce(btrim(c->>'name'),'')='' or length(c->>'name')>120 then invalid:=true; continue; end if;
    code:=jsonb_build_array(c->>'year',c->>'subject',btrim(c->>'name'))::text;
    row_val:=coalesce(group_scores->code,'{"points":0,"units":0,"count":0}');
    if row_val ? (c->>'term') then invalid:=true; continue; end if;
    pts:=pts+(r->'career'->>ach)::numeric;
    group_scores:=group_scores||jsonb_build_object(code,row_val||jsonb_build_object(
     'points',(row_val->>'points')::numeric+pts,'units',(row_val->>'units')::numeric+units,
     'count',(row_val->>'count')::int+1,c->>'term',true));
   elsif t='dk' then
    parts:=parts||jsonb_build_object('석차등급 '||(grade+1)||'등급',pts);
   else
    credits:=credits+units; weighted:=weighted+pts*units;
   end if;
  end loop;
  if t='cb' then
   for row_val in select value from jsonb_each(group_scores) loop
    units:=(row_val->>'units')::numeric; credits:=credits+units;
    weighted:=weighted+units*(row_val->>'points')::numeric/(row_val->>'count')::int;
   end loop;
  elsif t='gc-ach' then
   select sum(p*cr),sum(cr),
    coalesce(bool_or(n<=10 and last_n>10 and min_cr<>max_cr),false)
   into weighted,credits,invalid_tie
   from (
    select p,cr,row_number() over (order by p desc) n,
     count(*) over (order by p desc) last_n,
     min(cr) over (partition by p) min_cr, max(cr) over (partition by p) max_cr
    from (select (item->>'points')::numeric p,(item->>'credits')::numeric cr
     from jsonb_array_elements(ach_rows) item) a
   ) b where n<=10;
   if jsonb_array_length(ach_rows)<10 then
    missing:=array_append(missing,'사회·과학 성취도 10과목을 확인해 주세요.');
   elsif invalid_tie then
    missing:=array_append(missing,'10번째 과목에서 환산점수가 같은 경우 학점 처리 기준을 확인해 주세요.');
   end if;
  elsif t='dk' then
   for grade in 1..3 loop
    ach:=(v->>('fusion'||grade))::int;
    if ach between 1 and 5 then
     parts:=parts||jsonb_build_object('융합선택 '||grade||' ('||substr('ABCDE',ach,1)||')',(r->'career'->>(ach-1))::numeric);
    end if;
   end loop;
   missing:=array_append(missing,'과목별 환산점수만 표시해요. 최종 합산 방법은 모집요강에서 확인해 주세요.');
  end if;
  if invalid then missing:=array_append(missing,'교과명·학기 중복·등급제·성적·학점을 확인해 주세요.'); parts:='{}'; end if;
  if v->>'confirmed' is distinct from '1' then missing:=array_append(missing,'반영 대상 과목 확인'); parts:='{}'; end if;
  if credits=0 and t<>'dk' then missing:=array_append(missing,'반영할 교과 성적'); end if;
  if cardinality(missing)=0 then
   score:=round(case when t='cb' then weighted/credits*4+40 else weighted/credits end,(r->>'precision')::int);
   parts:=jsonb_build_object('교과 환산점수',score);
   if t='cb' then missing:=array_append(missing,'석차등급 미기재 과목은 성취도 분포 확인 후 반영해야 해요.'); end if;
  end if;
 elsif mode='x28exam' then
  en:=(r->'english'->>((v->>'english')::int-1))::numeric;
  hist:=(r->'history'->>((v->>'history')::int-1))::numeric;
  for f in select * from jsonb_array_elements(r->'fields') loop
   if not (v?(f->>'key')) and not (f?'options') then missing:=array_append(missing,f->>'label'); end if;
  end loop;
  if hist is not null then parts:=jsonb_build_object(case when t='ssu' then '한국사 감점' else '한국사 가산점' end,hist); end if;
  if not (r?'weights') then
   if en is not null then parts:=parts||jsonb_build_object('영어 등급 환산',en); end if;
   missing:=array_append(missing,'등급별 환산점수만 표시해요.');
  else
   for k,w in select key,value::numeric from jsonb_each(r->'weights') loop
    val:=case when k='en' then en
     when k='inq' then greatest((v->>'inq1')::numeric,(v->>'inq2')::numeric)
     else (v->>k)::numeric end;
    if val is null then continue; end if;
    if t='cb' then
     denom:=case when k='en' then 10 else (v->>('max_'||k))::numeric end;
     if denom is null then continue; end if;
     if denom<val or denom<=0 then missing:=array_append(missing,(labels->>k)||' 최고 표준점수를 확인해 주세요.'); continue; end if;
     pts:=((r->>'base')::numeric+(r->>'effective')::numeric*val/denom)*w/100;
    else
     pts:=val*w*(r->>'total')::numeric/10000;
    end if;
    parts:=parts||jsonb_build_object(labels->>k,round(pts,4)); weighted:=weighted+pts;
   end loop;
   if cardinality(missing)=0 then score:=round(weighted+coalesce(hist,0),(r->>'precision')::int); end if;
  end if;
 else raise exception 'D_MODE';
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.x28(jsonb,jsonb),app96_private.x28_minimum(jsonb,jsonb) from public, anon, authenticated;

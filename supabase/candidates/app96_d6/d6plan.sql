-- Keep admission-plan scores separate from qualitative and unpublished components.
create function app96_private.d6plan(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 f text:=r->>'formula'; c jsonb; sub text; label text; k text; a text; g text;
 seen text[]:='{}'; kept jsonb:='[]'; fused jsonb:='[]'; parts jsonb:='{}'; missing text[]:='{}';
 checked jsonb; points numeric; n int; term int; mask int:=0; terms int:=(r->>'semesters')::int;
 profile text:=r->>'unit_profile'; cat text; dept text:=v->>'department'; career numeric:=0;
 has_b boolean:=false; sports boolean:=coalesce(r->>'arts_only'='true',false);
 affected numeric:=0; uncertain boolean:=false; item record; areas text[]:='{}';
begin
 if f='plan_pair_pending' then
  if v?'ko' and v?'math' then
   parts:=jsonb_build_object('국어·수학 가중합',greatest(
    (v->>'ko')::numeric*1.2+(v->>'math')::numeric*1.4,
    (v->>'ko')::numeric*1.4+(v->>'math')::numeric*1.2));
  else missing:=array_append(missing,'국어·수학 표준점수');end if;
  if v?'g_en' then parts:=parts||jsonb_build_object('영어 가산점',r->'english'->((v->>'g_en')::int-1));
  else missing:=array_append(missing,'영어 등급');end if;
  if v?'history' then parts:=parts||jsonb_build_object('한국사 가산점',r->'history'->((v->>'history')::int-1));
  else missing:=array_append(missing,'한국사 등급');end if;
  return jsonb_build_object('score',null,'parts',parts,
    'missing',array_append(missing,'2028 수능 성적 발표 후 공지될 탐구 변환표가 필요해요.'));
 end if;
 if f='standard_plan' then
  checked:=app96_private.d_exam(r,v,null);
  -- The guide may change. Its provisional status belongs in the plan label.
  if checked->>'score' is not null and checked->'missing'='["시행계획 기준 · 최종 요강 확인 필요"]' then
   if v->>'required'='2' then
    return checked||jsonb_build_object('score',null,'missing',array['필수 응시영역을 충족하지 않았어요.']);
   end if;
   return checked||jsonb_build_object('missing','[]'::jsonb);
  end if;
  return checked;
 end if;
 if f not in ('plan_ab','plan_top3','plan_units') or jsonb_typeof(v->'courses') is distinct from 'array'
    or jsonb_array_length(v->'courses')>180 then raise exception 'D_COURSES';end if;
 if v->>'confirmed' is distinct from '1' then missing:=array_append(missing,'반영 과목과 학기를 확인해 주세요.');end if;
 if f='plan_units' then
  if profile='science' then dept:='2';
  elsif profile='split' and coalesce(dept,'') not in ('1','2','3') then
   return jsonb_build_object('score',null,'parts','{}'::jsonb,'missing',array['모집단위의 반영 계열을 선택하세요.']);
  end if;
 end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  sub:=c->>'subject'; label:=trim(c->>'name'); g:=c->>'grade'; a:=c->>'achievement';
  if (c->>'scale'=r->>'scale' and c->>'year' in ('1','2','3') and c->>'term' in ('1','2')
      and c->>'kind' in ('rank','career') and length(sub) between 1 and 30 and length(label) between 1 and 120
      and jsonb_typeof(c->'credits')='number' and (c->>'credits')::numeric between .01 and 100) is not true
  then missing:=array_append(missing,'등급제·교과·과목명·학점을 확인해 주세요.');exit;end if;
  term:=2*((c->>'year')::int-1)+(c->>'term')::int;
  if term>terms then continue;end if;
  if f in ('plan_top3','plan_units') then
   if sub in ('한국사','도덕') then sub:='사회';end if;
   if sports and sub in ('수학','과학') then continue;end if;
   if sub not in ('국어','영어','수학','사회','과학') then continue;end if;
  end if;
  k:=jsonb_build_array(term,sub,regexp_replace(label,'[[:space:]]','','g'))::text;
  if k=any(seen) then missing:=array_append(missing,'같은 학기 중복 과목을 확인해 주세요.');exit;end if;
  seen:=array_append(seen,k);
  if f='plan_units' then
   cat:=coalesce(c->>'category','');
   if (dept='1' and sub='과학') or (dept='2' and sub='사회') then continue;end if;
   if cat not in ('common','general','common_general','career','convergence') then
    missing:=array_append(missing,'공통·일반·진로·융합 구분을 확인하세요.');exit;
   end if;
   if cat='convergence' and profile<>'fusion' then continue;end if;
   if (profile='fusion' and sub in ('사회','과학') and cat='convergence')
      or (profile='career' and cat='career') then
    if coalesce(a,'')!~'^[A-E]$' then missing:=array_append(missing,'성취도가 필요해요.');exit;end if;
    label:=case when profile='fusion' then '사회·과학 융합 ' else '진로 ' end||a||' 학점';
   elsif profile in ('split','science') and cat='career' then
    -- Do not select between a letter and a rank before both tables exist.
    label:=sub||' 진로 학점';
    career:=career+(c->>'credits')::numeric;
   else
    if coalesce(g,'')!~'^[1-5]$' then missing:=array_append(missing,'석차등급을 확인하세요.');exit;end if;
    label:=case when profile in ('split','science') then sub||' 공통·일반 ' else '' end||g||'등급 학점';
   end if;
   areas:=array_append(areas,sub);
   parts:=parts||jsonb_build_object(label,coalesce((parts->>label)::numeric,0)+(c->>'credits')::numeric);
  elsif f='plan_ab' then
   if c->>'category'='convergence' or sub in ('체육','음악','미술','예술','체육·예술')
      or regexp_replace(label,'[[:space:]]','','g')~'과학탐구실험|융합선택' then
    has_b:=true;
    if coalesce(a,'')!~'^[ABCDE]$' or (a='C' and coalesce(c->>'band','') not in ('3','5'))
       or (c->>'band'='3' and a in ('D','E')) then uncertain:=true;
    elsif a='E' or (a='C' and c->>'band'='3') then affected:=affected+(c->>'credits')::numeric;
    end if;
    continue;
   end if;
   kept:=kept||jsonb_build_array(c);
  else
   if g is not null and g~'^[1-9]$' and g::int<=(r->>'scale')::int then
    points:=(r->'rank'->>(g::int-1))::numeric;
   elsif g is null and a~'^[A-E]$' then
    points:=(r->'career'->>(strpos('ABCDE',a)-1))::numeric;
   else points:=null; end if;
   if points is null then missing:=array_append(missing,'과목별 석차 또는 보통교과 성취도를 확인해 주세요.');exit;end if;
   areas:=array_append(areas,sub);
   -- Only derived counts reach the history point, never a student's free-text course names.
   label:=sub||' '||points||'점 과목 수';
   if sub in ('사회','과학') and c->>'category'='convergence' then
    fused:=fused||jsonb_build_array(jsonb_build_object('value',points));
   else parts:=parts||jsonb_build_object(label,coalesce((parts->>label)::int,0)+1);end if;
  end if;
  mask:=mask | (1<<(term-1));
 end loop;
 if f='plan_units' and profile='fusion' then
  if bit_count(mask::bit(6))<3 then missing:=array_append(missing,'최소 3학기 성적이 필요해요.');end if;
 elsif mask<>(1<<terms)-1 then missing:=array_append(missing,terms||'학기 전체 성적을 확인해 주세요.'); end if;
 if cardinality(missing)>0 then return jsonb_build_object('score',null,'parts','{}'::jsonb,'missing',missing);end if;
 if f='plan_ab' then
  checked:=app96_private.d_school(r,jsonb_set(v,'{courses}',kept));
  if checked->>'score' is null then return checked;end if;
  parts:=jsonb_build_object('A군 학점 가중점수',checked->'score');
  if affected>0 then parts:=parts||jsonb_build_object('B군 감점 대상 학점',affected);end if;
  if not has_b or uncertain then missing:=array_append(missing,'B군 과목의 성취도와 평가 단계를 확인해 주세요.');end if;
  if affected>0 then missing:=array_append(missing,'단위당 감점은 모집요강에서 확인해야 해요.');end if;
  if cardinality(missing)=0 then parts:=parts||'{"B군 감점":0}';end if;
  return jsonb_build_object('score',case when cardinality(missing)=0 then checked->'score' end,
                            'parts',parts,'missing',missing);
 end if;
 if f='plan_units' then
  if profile in ('split','science') then
   if not areas @> array['국어','수학','영어'] or (dept<>'1' and not '과학'=any(areas))
       or (dept<>'2' and not '사회'=any(areas)) then
    missing:=array_append(missing,'모집계열에서 반영하는 각 교과의 이수 여부를 확인하세요.');
   else
    parts:=parts||jsonb_build_object('공통·일반 비율(%)',case when career>0 then 80 else 100 end,
                                   '진로 비율(%)',case when career>0 then 20 else 0 end);
   end if;
  end if;
  return jsonb_build_object('score',null,'parts',parts,'missing',missing||array['등급·성취도 환산표 확인 전이라 반영 학점만 보여 드려요.']);
 end if;
 if sports and not areas @> array['국어','영어','사회'] then
  missing:=array_append(missing,'반영하는 세 교과가 모두 필요해요.');
 elsif not sports and not areas @> array['국어','수학','영어','사회','과학'] then
  missing:=array_append(missing,'반영하는 다섯 교과가 모두 필요해요.');
 end if;
 -- A tied third score is unique, even when the chosen course is not.
 n:=0;
 for item in select (x->>'value')::numeric p from jsonb_array_elements(fused)x order by p desc limit 3 loop
  n:=n+1;parts:=parts||jsonb_build_object('사회·과학 융합선택 상위 '||n,item.p);
 end loop;
 return jsonb_build_object('score',null,'parts',parts,'missing',missing||array['교과 합산·출결 배점은 최종 요강에서 확인해 주세요.']);
end $$;
revoke all on function app96_private.d6plan(jsonb,jsonb) from public,anon,authenticated;

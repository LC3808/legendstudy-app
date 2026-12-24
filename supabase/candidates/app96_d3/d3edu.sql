-- d3_result validates fields and ranges. Never infer national maxima or an interview grade.
create function app96_private.d3edu(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 m text:=r->>'method';
 k text; f jsonb; missing text[]:='{}'; parts jsonb:='{}';
 ko numeric:=(v->>'ko')::numeric; math numeric:=(v->>'math')::numeric;
 a numeric:=(v->>'inq1')::numeric; b numeric:=(v->>'inq2')::numeric;
 en numeric:=(r->'english'->>((v->>'english')::int-1))::numeric;
 hist numeric:=0; score numeric; factor numeric:=(r->>'factor')::numeric;
 deduction int:=0;
begin
 for f in select * from jsonb_array_elements(r->'fields') loop
  k:=f->>'key';
  if (r->'checks')?k then continue; end if;
  if k in ('absences','late') and v->>'attendance' is distinct from '1' then continue; end if;
  if v->>k is null or (k='attendance' and v->>k='0') then
   missing:=array_append(missing,f->>'label');
  end if;
 end loop;
 if r?'history' then hist:=(r->'history'->>((v->>'history')::int-1))::numeric; end if;
 if cardinality(missing)=0 then
  if m='percentile' then
   ko:=ko*factor; math:=math*factor; a:=(a+b)*factor/2;
  elsif m='national' then
   foreach k in array array['ko','math','inq1','inq2'] loop
    if (v->>k)::numeric > (v->>(k||'_max'))::numeric then
     missing:=array_append(missing,'내 표준점수와 해당 과목의 전국 최고점을 다시 확인해 주세요.');
     exit;
    end if;
   end loop;
   if cardinality(missing)=0 then
    ko:=300*ko/(v->>'ko_max')::numeric;
    math:=300*math/(v->>'math_max')::numeric;
    a:=100*a/(v->>'inq1_max')::numeric+100*b/(v->>'inq2_max')::numeric;
    if v->>'attendance'='1' then
     deduction:=(v->>'absences')::int+(v->>'late')::int/3;
    end if;
   end if;
  elsif m='standard' then
   a:=a+b;
   ko:=ko*factor; math:=math*factor; en:=en*factor; a:=a*factor;
  elsif m='tables' then
   parts:=jsonb_build_object('영어 환산점수',en,'한국사 가산점',hist);
   missing:=array_append(missing,'시행계획에 수능 총점 변환식과 반올림 기준이 없어 두 영역의 표만 적용했어요.');
  else raise exception 'D3_EDU_METHOD';
  end if;
  if cardinality(missing)=0 then
   score:=round(ko+math+en+a,(r->>'precision')::int)+hist-deduction;
   parts:=jsonb_build_object('국어',round(ko,5),'수학',round(math,5),'영어',round(en,5),'탐구',round(a,5));
   if r?'history' then parts:=parts||jsonb_build_object('한국사 가산점',hist); end if;
   if m='national' then parts:=parts||jsonb_build_object('출결 감점',-deduction); end if;
  end if;
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.d3edu(jsonb,jsonb) from public,anon,authenticated,service_role;

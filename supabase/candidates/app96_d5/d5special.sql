-- One regular-admission engine. Never infer an applicant cohort or a university grade.
create function app96_private.d5special(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 t text:=r->>'formula'; prior text:=r->>'supersedes'; s int:=(v->>'stream')::int;
 missing text[]:='{}'; parts jsonb:='{}'; m jsonb; base jsonb; key text; i int; kind int;
 ko numeric:=(v->>'ko')::numeric; math numeric:=(v->>'math')::numeric;
 en numeric:=(r->'english'->>((v->>'english')::int-1))::numeric;
 hi numeric:=(r->'history'->>((v->>'history')::int-1))::numeric;
 q1 numeric:=(v->>'inq1')::numeric; q2 numeric:=(v->>'inq2')::numeric;
 pt numeric; inquiry numeric:=0; numerator numeric; denominator numeric; ratio numeric;
 low numeric:=(v->>'cohort_min')::numeric; high numeric:=(v->>'cohort_max')::numeric;
 cap numeric:=(r->>'maximum')::numeric; score numeric; raw numeric; adj numeric;
begin
 if r->>'year'='2028' and r->>'stage'='plan' then
  -- Reuse existing plan arithmetic; do not change the stored D2 revision.
  m:=v;
  if t='gj' then
   if v->>'csat' is distinct from '1' then missing:=array_append(missing,'수능 필수 영역 확인'); end if;
   if ko is null or math is null or q1 is null or q2 is null then
    missing:=array_append(missing,'국어·수학·통합사회·통합과학 백분위');
   end if;
   if en is null or hi is null then missing:=array_append(missing,'영어·한국사 등급'); end if;
   parts:=jsonb_strip_nulls(jsonb_build_object('국어',ko*2.5,'수학',math*2.5,
     '탐구',(q1+q2)*1.25,'영어',en,'한국사 가산점',hi));
   if cardinality(missing)=0 then score:=(ko+math)*2.5+(q1+q2)*1.25+en+hi; end if;
   return jsonb_build_object('score',score,'parts',parts,'missing',missing);
  elsif t='cc' then
   en:=(r->'english'->>((v->>'g_en')::int-1))::numeric;
   return jsonb_build_object('score',null,'parts',jsonb_strip_nulls(jsonb_build_object(
    '영어',en,'한국사 가산점',hi)),'missing','["국어·수학·탐구의 최종 반영 산식"]'::jsonb);
  elsif t in ('jj','cb') then
   if t='cb' then
    foreach key in array array['ko','math','inq1','inq2'] loop
     if v?(key||'_max') then m:=m||jsonb_build_object('max_'||key,v->(key||'_max')); end if;
    end loop;
   elsif r->'weights'?'inq' then
    -- A single vocational result is sufficient. Otherwise both common areas are needed.
    if v?'voc' then
     m:=m||jsonb_build_object('inq1',greatest(q1,(v->>'voc')::numeric),
                             'inq2',greatest(q2,(v->>'voc')::numeric));
    end if;
    m:=m||jsonb_build_object('voc',0);
   end if;
   base:=app96_private.x28(r||'{"mode":"x28exam"}',m);
   if v->>'csat' is distinct from '1' then
    base:=base||jsonb_build_object('score',null,'missing',(base->'missing')||'["필수 수능 영역 응시 확인"]');
   end if;
   return base;
  elsif t in ('standard','percentile') then
   if prior='sp-unist28-sat' and (v->>'subjects_ok'='2' or v->>'sat'='2') then
    return jsonb_build_object('score',0,'parts',jsonb_build_object('반영영역 미충족',0),'missing','[]'::jsonb);
   elsif t='percentile' then
    if (r->>'stem')::boolean then pt:=q2;
    elsif v?'voc' or (q1 is not null and q2 is not null) then
     pt:=greatest(q1,q2,(v->>'voc')::numeric);
    end if;
    m:=(v-'inq1')||jsonb_strip_nulls(jsonb_build_object('inq1',pt));
   end if;
   return app96_private.special(r||jsonb_build_object('id',prior,'mode','special'),m);
  end if;
 end if;
 if r->>'year'<>'2027' or t not in ('ku','snu') then raise exception 'D5_SPECIAL_RULE'; end if;
 if en is null then missing:=array_append(missing,'영어 등급'); else parts:=parts||jsonb_build_object('영어 감점',en); end if;
 if hi is null then missing:=array_append(missing,'한국사 등급'); else parts:=parts||jsonb_build_object('한국사 감점',hi); end if;
 if coalesce(s,0)=0 then missing:=array_append(missing,'모집단위에 해당하는 유형'); end if;
 if ko is null then missing:=array_append(missing,'국어 표준점수'); else parts:=parts||jsonb_build_object('국어',ko); end if;
 if math is null and s is distinct from 5 then missing:=array_append(missing,'수학 표준점수'); end if;
 if t='ku' then
  for i in 1..2 loop
   key:='inq'||i;
   kind:=(v->>(key||'_kind'))::int;
   if v->>key is null or coalesce(kind,0)=0 then
    missing:=array_append(missing,'탐구 '||i||' 백분위와 구분'); continue;
   end if;
   pt:=(r->(case when kind=3 then 'vocational' else 'inquiry' end)->>((v->>key)::int))::numeric;
   if pt is null then raise exception 'D5_CONVERSION'; end if;
   parts:=parts||jsonb_build_object('탐구 '||i||' 변환점수',pt);
   if s in (1,2,6) and kind=2 then
    parts:=parts||jsonb_build_object('과탐 '||i||' 가산점',pt*.03);
    pt:=pt*1.03;
   end if;
   inquiry:=inquiry+pt;
  end loop;
  if (v->>'inq1_kind'='3')<>(v->>'inq2_kind'='3') then
   missing:=array_append(missing,'직업탐구는 두 과목의 선택 구분을 확인해 주세요.');
  end if;
  if cardinality(missing)=0 then
   denominator:=case when s in (1,6) then 640 when s=5 then 360 else 560 end;
   math:=case when s in (1,6) then math*1.2 when s=5 then 0 else math end;
   if s not in (1,6) then inquiry:=inquiry*.8; end if;
   ratio:=(r->'ratio'->>s)::numeric;
   numerator:=ko+math+inquiry;
   score:=round((numerator*1000/denominator+en+hi)*ratio,4);
   parts:=parts||jsonb_build_object('탐구 반영점수',inquiry,'수능 배점',ratio*1000);
   if s<>5 then parts:=parts||jsonb_build_object('수학 반영점수',math); end if;
  end if;
 else
  if q1 is null or q2 is null then missing:=array_append(missing,'탐구 두 과목 표준점수'); end if;
  if s=1 then
   if not v?'language' then missing:=array_append(missing,'제2외국어·한문 등급');
   else adj:=-greatest((v->>'language')::int-2,0)*.5; end if;
  elsif s=2 then
   adj:=case v->>'science' when '1' then 0 when '2' then 3 when '3' then 5 when '4' then 0 end;
   if adj is null then missing:=array_append(missing,'과탐 응시 조합'); end if;
  elsif s=3 then adj:=0; end if;
  if cardinality(missing)=0 then
   raw:=ko+math*1.2+(q1+q2)*.8+en+hi+adj;
   parts:=parts||jsonb_build_object('수학',math*1.2,'탐구',(q1+q2)*.8,'유형별 조정',adj,'환산 전 수능 합계',raw);
   if low is null or high is null then
    missing:=array_append(missing,'지원한 모집단위의 공식 최고·최저점');
   elsif low>raw or high<raw then
    missing:=array_append(missing,'최고·최저점과 환산 전 합계가 같은 모집단위의 값인지 확인해 주세요.');
   elsif high-low>=cap/4 then score:=round(cap*.75+(cap/4)*(raw-low)/(high-low),4);
   else score:=cap-(high-raw); end if;
  end if;
 end if;
 return jsonb_build_object('parts',parts,'score',score,'missing',missing);
end $$;
revoke all on function app96_private.d5special(jsonb,jsonb) from public,anon,authenticated;

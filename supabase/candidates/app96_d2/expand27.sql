-- Fixed, reviewed tables only. Input stays in the invoking statement.
create function app96_private.x27(r jsonb,v jsonb) returns jsonb
language plpgsql immutable set search_path='' as $$
declare
 m text:=r->>'mode'; c jsonb; subject text; pts numeric; units numeric;
 regular numeric:=0; credits numeric:=0; extra numeric:=0; ec numeric:=0;
 a numeric; b numeric; score numeric; bonus numeric; rank_count int:=0;
 ranks numeric[]:='{}'; career jsonb:='[]'; invalid boolean:=false;
 missing text[]:='{}'; parts jsonb:='{}'; cutoff int:=(r->>'cutoff')::int;
 idx int; school_type text:=r->>'method';
 ko numeric; math numeric; eng numeric; inquiry numeric; hist numeric:=0;
 attendance numeric; service numeric; measure text;
begin
 if m='x27-exam' then
  ko:=(v->>'ko')::numeric; math:=(v->>'math')::numeric;
  a:=(v->>'inq1')::numeric; b:=(v->>'inq2')::numeric;
  eng:=(r->'english'->>((v->>(case when school_type='cnue' then 'g_en' else 'english' end))::int-1))::numeric;
  if r?'history' then hist:=(r->'history'->>((v->>'history')::int-1))::numeric; end if;
  measure:=case when school_type in ('hoseo','jwu') then ' 백분위' else ' 표준점수' end;
  if ko is null then missing:=array_append(missing,'국어'||measure); end if;
  if math is null then missing:=array_append(missing,'수학'||measure); end if;
  if a is null then missing:=array_append(missing,'탐구 1'||measure); end if;
  if b is null and school_type='linear' then missing:=array_append(missing,'탐구 2 표준점수'); end if;
  if eng is null then missing:=array_append(missing,'영어 등급'); end if;
  if hist is null then missing:=array_append(missing,'한국사 등급'); end if;
  if (r->>'bonus')::numeric>0 and v->>'math_kind' is null then missing:=array_append(missing,'수학 선택과목'); end if;
  if school_type in ('hoseo','jwu') and cardinality(missing)=0 then
   inquiry:=greatest(a,b);
   bonus:=case when v->>'math_kind'='1' or (v->>'math_kind'='2' and school_type='hoseo')
     then math*(r->>'bonus')::numeric else 0 end;
   if school_type='hoseo' then
    -- The example ranks before applying the math bonus. Withhold
    -- ambiguous ties and rank changes instead of choosing a better score.
    if bonus>0 and math<=least(ko,eng) and math+bonus>=least(ko,eng) then
     missing:=array_append(missing,'수학 가산점에 따라 상위 두 영역 선택이 달라질 수 있어 대학 확인이 필요해요.');
    else
     ko:=ko*.35; math:=round((math+bonus)*.35,2); eng:=eng*.35; inquiry:=inquiry*.3;
     a:=ko+math+eng-least(ko,math,eng);
     parts:=jsonb_build_object('상위 두 영역',a,'탐구',inquiry,'기본점수',r->'base','반영 배수',r->'factor');
     score:=(a+inquiry)*(r->>'factor')::numeric+(r->>'base')::numeric;
    end if;
   else
    math:=math+bonus;
    a:=ko+math+eng+inquiry-least(ko,math,eng,inquiry);
    parts:=jsonb_build_object('상위 세 영역 합계',a,'수학 가산 후 백분위',math,'기본점수',r->'base');
    score:=round(a*.333*(r->>'factor')::numeric+(r->>'base')::numeric,2);
   end if;
   if score>(r->>'maximum')::numeric then
    missing:=array_append(missing,'가산 후 점수가 요강상 최고점을 넘어 대학 확인이 필요해요.');
    score:=null; parts:='{}';
   end if;
   return jsonb_build_object('score',score,'parts',parts,'missing',missing);
  end if;
  if cardinality(missing)=0 then
   if school_type='linear' then
    ko:=ko*(r->'weights'->>0)::numeric;
    math:=math*(r->'weights'->>1)::numeric;
    inquiry:=(a+b)*(r->'weights'->>2)::numeric;
    eng:=eng*(r->'weights'->>3)::numeric;
   elsif school_type='cnue' then inquiry:=greatest(a,b);
   else raise exception 'D_EXAM_METHOD'; end if;
   score:=round(ko+math+eng+inquiry+hist,(r->>'precision')::int);
   parts:=jsonb_build_object('국어',ko,'수학',math,'영어',eng,'탐구',inquiry);
   if r?'history' then parts:=parts||jsonb_build_object('한국사 가산점',hist); end if;
   if school_type='cnue' and score>600 then
    parts:=parts||jsonb_build_object('상한 적용 전 합계',score); score:=600;
   end if;
  end if;
  return jsonb_build_object('score',score,'parts',parts,'missing',missing);
 end if;
 if m<>'x27-school' then raise exception 'D_MODE'; end if;
 if jsonb_typeof(v->'courses')<>'array' or jsonb_array_length(v->'courses')>180 then
  raise exception 'D_COURSES'; end if;
 if cutoff is null then
  if v->>'semester' is null then missing:=array_append(missing,'졸업 여부'); end if;
  cutoff:=case when v->>'semester'='1' then 8 else 7 end;
 end if;
 if v->>'confirmed' is distinct from '1' then
  missing:=array_append(missing,'해당 학기의 반영 과목을 모두 입력했는지 확인해 주세요.');
 end if;
 for c in select * from jsonb_array_elements(v->'courses') loop
  subject:=c->>'subject';
  if (c->>'scale'='9' and c->>'kind' in ('rank','career')
      and c->>'year' in ('1','2','3') and c->>'term' in ('1','2')
      and jsonb_typeof(c->'credits')='number' and (c->>'credits')::numeric between 0.01 and 100
      and length(subject) between 1 and 30) is not true then invalid:=true; continue; end if;
  if (c->>'year')::int*2+(c->>'term')::int>cutoff
      or (not (r->'subjects' ? subject) and not (r?'all_subjects')) then continue; end if;
  units:=(c->>'credits')::numeric;
  if c->>'kind'='rank' then
   if (jsonb_typeof(c->'grade')='number' and c->>'grade' ~ '^[1-9]$') is not true then
    invalid:=true; continue; end if;
   pts:=(r->'rank'->>((c->>'grade')::int-1))::numeric;
   regular:=regular+pts*units; credits:=credits+units; ranks:=array_append(ranks,pts);
   rank_count:=rank_count+1;
  elsif r?'career' then
   idx:=strpos('ABC',coalesce(c->>'achievement',''))-1;
   if idx<0 or length(coalesce(c->>'achievement',''))<>1 then invalid:=true; continue; end if;
   pts:=(r->'career'->>idx)::numeric;
   career:=career||jsonb_build_object('s',case when subject='한국사' then '사회' else subject end,'p',pts,'u',units);
   extra:=extra+pts*units; ec:=ec+units;
  end if;
 end loop;
 if invalid then missing:=array_append(missing,'9등급제 과목의 학기·이수단위·석차등급·성취도를 확인해 주세요.'); end if;
 if credits=0 then missing:=array_append(missing,'석차등급이 있는 반영 과목'); end if;
 if r?'top' and rank_count<(r->>'top')::int then
  missing:=array_append(missing,'석차등급이 있는 반영 과목 '||(r->>'top')||'개가 필요해요.'); end if;
 if school_type='knue' then
  if v->>'absences' is null then missing:=array_append(missing,'미인정 결석 일수'); end if;
  if v->>'service' is null then missing:=array_append(missing,'봉사 시간'); end if;
 end if;
 if school_type='gnu' and v->>'semester' is null and cutoff=7 and r->>'cutoff' is not null then
  missing:=array_append(missing,'졸업 여부'); end if;
 if r?'career' and ec=0 and not (school_type in ('hongik','kookmin','smu','knue','kwcs') or (school_type='gnu' and v->>'semester' is not distinct from '0')) then
  missing:=array_append(missing,'진로선택 성취도가 없어 대체 반영 방법을 대학에 확인해야 해요.'); end if;
 if cardinality(missing)=0 then
  a:=regular/credits; b:=extra/nullif(ec,0);
  if r?'top' then
   select avg(t) into a from (select t from unnest(ranks) t order by t desc limit (r->>'top')::int) z;
  end if;
  if school_type='pnu' then
   score:=trunc(trunc(a,4)*(r->>'maximum')::numeric/100,4);
  elsif school_type='gnu' then
   -- The denominator is fixed even when a subject has fewer than three courses.
   select coalesce(sum(p),0) into bonus
    from (select (x->>'p')::numeric p,
          row_number() over(partition by x->>'s' order by (x->>'p')::numeric desc) rn
          from jsonb_array_elements(career) x) z where rn<=3;
   bonus:=bonus/(r->>'divisor')::numeric;
   a:=regular/greatest(credits,66);
   score:=round((r->>'base')::numeric+trunc(a,5)+trunc(bonus,5),2);
   parts:=jsonb_build_object('기본점수',r->'base','진로선택 가산점',round(bonus,5),'9등급 보충 단위',greatest(0,66-credits));
  elsif school_type='hongik' then
   b:=coalesce(b,a*0.09);
   bonus:=least(100,credits+ec)/1000+0.9;
   score:=round((a*0.9+b)*bonus,2);
   parts:=jsonb_build_object('이수학점 반영계수',bonus,'진로선택 점수',round(b,5));
  elsif school_type='smu' then
   select coalesce(sum(p*u),0),coalesce(sum(u),0) into extra,ec
    from (select (x->>'p')::numeric p,(x->>'u')::numeric u from jsonb_array_elements(career) x
          order by p desc,u desc limit 3) z;
   score:=round((regular+extra)/(credits+ec)*10,3);
   parts:=jsonb_build_object('반영한 진로선택 학점',ec);
  elsif school_type='kookmin' then
   select sum(p*u)/nullif(sum(u),0) into b
     from (select (x->>'p')::numeric p,(x->>'u')::numeric u
           from jsonb_array_elements(career) x order by p desc,u desc limit 3) z;
   score:=round(a*8.5+coalesce(b,a)*1.5,5);
   if b is not null then parts:=jsonb_build_object('진로선택 상위 3과목 이내 평균',round(b,5)); end if;
  elsif school_type='snue' then
   score:=round(a*25+500,4)+round(b*2.5+80,4);
   parts:=jsonb_build_object('공통·일반 반영점수',round(a*25+500,4),'진로선택 반영점수',round(b*2.5+80,4));
  elsif school_type='knue' then
   attendance:=case (v->>'absences')::int when 0 then 5 when 1 then 4 when 2 then 3 else 0 end;
   service:=case when (v->>'service')::int>=20 then 5 when (v->>'service')::int>=15 then 4
                 when (v->>'service')::int>=10 then 3 else 0 end;
   bonus:=round((regular+extra)/(credits+ec)*0.9,2);
   score:=bonus+attendance+service;
   parts:=jsonb_build_object('교과 반영점수',bonus,'출결',attendance,'봉사',service);
  elsif school_type='kwcs' then
   -- Science experiments are common courses, even though they use A/B/C.
   for idx in 0..2 loop
    units:=coalesce((v->>('lab_'||substr('abc',idx+1,1)))::numeric,0);
    regular:=regular+units*(r->'career'->>idx)::numeric;
    credits:=credits+units;
   end loop;
   a:=round(regular/credits,3);
   b:=round(b,3);
   if ec=0 then score:=a;
   else
    score:=round(a*0.9,3)+round(b*0.1,3);
    parts:=jsonb_build_object('공통·일반 반영점수',round(a*0.9,3),'진로선택 반영점수',round(b*0.1,3));
   end if;
  elsif school_type='weighted' then
   if r?'intermediate' then
    a:=round(a,(r->>'intermediate')::int); b:=round(b,(r->>'intermediate')::int);
   end if;
   score:=round(a*(r->>'factor')::numeric+coalesce(b*(r->>'extra_factor')::numeric,0),(r->>'precision')::int);
   if b is not null then parts:=jsonb_build_object('진로선택 평균',round(b,5)); end if;
  else raise exception 'D_SCHOOL_METHOD';
  end if;
  parts:=parts||jsonb_build_object(case when r?'top' then '상위 과목 점수 평균' else '공통·일반 점수 평균' end,round(a,5));
 end if;
 return jsonb_build_object('score',score,'parts',parts,'missing',missing);
end $$;
revoke all on function app96_private.x27(jsonb,jsonb) from public, anon, authenticated;

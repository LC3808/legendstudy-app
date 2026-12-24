-- Resolve units where the numeric meaning and formula are both known.
-- A coefficient is dimensionless. A multiplier, a percentile and a percent differ.
create function app96_private.d6_part(r jsonb,k text,v jsonb) returns jsonb
language sql immutable set search_path='' as $$
 with semantic(u) as (select case
  when r->>'formula'='rank_intervals' and k in ('국어','수학','영어','사회','과학') then '등급'
  when k in ('진로 상위 과목 변환등급 평균','석차등급 가중평균','한국사 등급')
       or k like '% 석차등급 가중평균' or k ~ '학점 가중등급([(][0-9.]+%[)])?$' then '등급'
  when k like '%과목 수' or k='진로선택 반영 수' then '과목'
  when k='미인정 결석 환산 일수' then '일'
  when k='봉사 만점까지 남은 시간' then '시간'
  when k='9등급 보충 단위' or k like '%이수단위' then '이수단위'
  when k like '%학점' or k like '%학점(한국사 제외)' then '학점'
  when k='반영 배수' then '배'
  when k like '%비율(%)' then '%'
  when r->>'mode'='d6exam' and k in ('탐구 1','탐구 2','통합사회','통합과학',
       '탐구 상위 백분위','감점 적용 후 백분위 합','출결(수능과 별도)') then '점'
  when k like '%계수' or k like '%백분위%' then ''
  when k in ('국어·수학 가중합','국어','수학','영어','사회','과학','탐구','과학탐구','한국사','사회·과학','인문 기준','자연 기준',
    '수능','수능 반영분','공학역량 반영분','수능 환산','교과','1단계 교과','진로선택','진로·융합선택','공통과목',
    '선택과목','출결','봉사','수능과 출결 합계','상한 적용 전 합계','교과 합계 × 5.6','한국사 반영 전',
    'A형','B형','산식 A','산식 B','언어중심','수리중심','유형별 조정','환산 전 수능 합계','상위 두 영역',
    '상위 세 영역 합','상위 세 영역 합계','석차등급','석차등급산출과목','영어 등급 환산',
    '공통·일반 평균','공통·일반선택 평균','진로선택 평균','진로선택 상위 3과목 이내 평균')
    or k ~ '(점|가산|감점|반영분| A군| 공통·일반|단순평균|상위 5개 평균| 반영 시 가산 전 교과| [0-9.]+%)$'
    or k in ('과목 분포점수','과목 상대점수','기본점수','A군 학점 가중점수','학점 가중 교과점수')
    or k ~ '^과탐 [12] (가산점[(]가중 전[)]|가중점수[(]가산 포함[)])$'
    or k ~ '(점 기준|점 만점|과목 점수 평균|점수 평균|반영점수|변환점수|환산점수|가산점 합계|감점[(])'
    or k ~ '^(사회·과학 융합선택 상위 [1-3]|융합선택 |석차등급 [1-9]등급|석차 없는 과목 · 성취도 분포 환산 )' then '점'
  else '' end)
 select jsonb_build_object('label',k,'value',v,'unit',u) ||
   case when u='등급' then '{"direction":"lower"}'::jsonb else '{}'::jsonb end from semantic
$$;

-- Search projection contains no private conversion arrays, marks or benchmark rows.
create function app96_private.d6_summary(r jsonb) returns jsonb
language sql stable set search_path='' as $$
 select jsonb_build_object('id',r->'id','university',r->'university','university_id',r->'university_id',
  'year',r->'year','phase',r->'phase','track',r->'track','scope',r->'scope','campus',r->'campus',
  'stage',r->'stage','revision',r->'revision','mode',r->'mode','school',r->'school','complete',r->'complete',
  'has_benchmarks',coalesce(jsonb_array_length(r->'benchmarks'),0)>0,
  'inactive',coalesce(r->>'inactive'='true',false) and not exists(select from public.universities
    where id=(r->>'university_id')::uuid and is_active))
$$;

-- Input validation ceilings by themselves are not official maxima.
create function app96_private.d6_chart(r jsonb,b jsonb) returns jsonb
language sql immutable set search_path='' as $$
 select coalesce(jsonb_agg(case
  when x->>'unit'='백분위' then x||'{"maximum":100}'::jsonb
  when x->>'unit'='점' and r->>'basis_kind'='manual' and exists(
   select from jsonb_array_elements(r->'fields') f where f->>'key'='mean' and (f->>'max')::numeric>0
    and strpos(r->>'scope','('||(f->>'max')||'점 만점)')>0)
   then x||jsonb_build_object('maximum',(select f->'max' from jsonb_array_elements(r->'fields') f where f->>'key'='mean'))
  when x->>'unit'='점' and r->>'mode'='school' and (r->>'maximum')::numeric>0
   then x||jsonb_build_object('maximum',r->'maximum')
  else x end order by n),'[]'::jsonb)
 from jsonb_array_elements(b) with ordinality e(x,n)
$$;

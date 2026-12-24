-- A QA reader over the already installed, non-public Track C snapshot.
-- Student inputs never change the projection or historical publication flags.
create function app96_private.d2_catalog(p jsonb) returns jsonb
language plpgsql stable set search_path='' as $$
declare uid uuid:=(p->>'university_id')::uuid; part text:=p->>'part';
 q text:=left(trim(coalesce(p->>'query','')),60);
 skip int:=greatest(0,least(10000,coalesce((p->>'skip')::int,0)));
begin
 if uid is null then
  return jsonb_build_object('schools',(select jsonb_agg(item order by item->>'name') from (
    select jsonb_build_object('id',u.id,'name',u.name,'plans',count(*) filter(where t.kind='plan'),
       'ratios',count(*) filter(where t.kind='ratios'),'history',count(*) filter(where t.kind='history')) item
    from public.universities u join admissions_private.track_c_review_20261223 t on u.id=t.university_id
    where t.kind in ('plan','ratios','history') and not t.public_release and u.is_active group by u.id,u.name
  ) a));
 end if;
 if not exists(select from public.universities where id=uid and is_active) or part is null or part not in ('plan','ratios','history') then raise exception 'D2_SOURCE'; end if;
 return jsonb_build_object('items',coalesce((
 with raw as (
  select payload j, fingerprint f from admissions_private.track_c_review_20261223
  where university_id=uid and kind=part and not public_release
 ), detail as (
  select f,j,coalesce(j#>>'{route,admission_year}',j->>'year') as yr,
   coalesce(j#>>'{route,unit}',j->>'unit',j#>>'{record,unit_scope}') as unit,
   coalesce(j#>>'{route,track}',j->>'track',j#>>'{group,6}') as track,
   coalesce(j#>>'{route,campus}',j#>>'{group,2}',j#>>'{source,portal_label}') as campus,
   coalesce(nullif(j#>>'{route,phase}','not_explicitly_resolved'),j->>'phase',j#>>'{group,3}') as phase
  from raw
 ), page as (
  select * from detail where position(q in concat_ws(' ',yr,unit,track,campus,phase))>0
  order by unit,track,yr desc,f offset skip limit 21
 )
 select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('year',yr,'unit',unit,'track',track,'campus',campus,
  'phase',phase,'page',j->'page','url',j#>>'{source,url}','places',j->'places','basis',j#>>'{record,metric}',
  'summary',case when part='ratios' then (
    select string_agg((j->'fields'->>(i::int-1))||' '||val||'%', ' · ' order by i)
    from jsonb_array_elements_text(j#>'{record,percentages}') with ordinality t(val,i) where val is not null)
   when part='history' then (
    select string_agg(concat_ws(' ',coalesce(m->>'population',case m#>>'{definition,2}' when 'final_enrolled' then '최종등록자' when 'entrants' then '입학자' end),coalesce(m->>'metric',label),case when m->>'status'='reported' then m->>'value' else '미공개' end), ' · ' order by n)
    from jsonb_array_elements(j->'metrics') with ordinality x(m,n)
    left join (values ('competition_ratio','경쟁률'),('recruitment_places','모집인원'),
       ('school_grade_cut_50','교과등급 50% 컷'),('school_grade_cut_70','교과등급 70% 컷'),
       ('school_grade_cut_85','교과등급 85% 컷'),('school_grade_mean','교과등급 평균'),
       ('converted_score_cut_50','환산점수 50% 컷'),('converted_score_cut_70','환산점수 70% 컷'),('conversion_maximum','환산 만점'),
       ('applicant_count','지원인원'),('supplementary_last_rank','충원 합격 순위')) b(k,label)
       on k=m#>>'{definition,0}'
    where label is not null or m->>'metric' is not null)
  end)) order by unit,track,yr desc,f) from page),'[]'));
end $$;

create function app96_private.d2_benchmarks(r jsonb,v jsonb,a jsonb,unit text)
returns jsonb language plpgsql immutable set search_path='' as $$
declare ref jsonb; item jsonb; mine numeric; b jsonb:='[]';
begin
 if not r?'benchmarks' or v->>'department' is null or v->>'exam_kind'='mock' then return b; end if;
 ref:=r->'benchmarks'->((v->>'department')::int);
 if ref is null or (unit is not null and unit<>ref->>'unit_id')
   or ref->>'revision'<>r->>'revision' or ref->>'university_id'<>r->>'university_id'
   or r->>'year'<>'2026' then return b; end if;
 for item in select * from jsonb_array_elements(ref->'metrics') loop
  mine:=null;
  if item->>'key'='score' and a->>'state'='full' and a->>'maximum'='700'
    and r->>'scale'='9' and r->>'phase'='수시' then mine:=(a->>'score')::numeric;
  elsif r->>'phase'='정시' and v->>'exam_kind'='csat' and v->>'exam_year'='2025' then
   mine:=(v->>(item->>'key'))::numeric;
  end if;
  if mine is not null then
   b:=b||jsonb_build_object('label',item->>'label','value',(item->>'value')::numeric,'mine',mine,
    'unit',item->>'unit','delta',round(mine-(item->>'value')::numeric,5),
    'source',ref->>'source','basis',ref->>'basis','page',ref->>'page','lower',item->>'key'='english');
  end if;
 end loop;
 return b;
end $$;

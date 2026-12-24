"""Emit only changed R5 school checks for the isolated candidate database."""
print(r"""
do $school5$
declare
 r jsonb; c jsonb; v jsonb; x jsonb; y jsonb; n int:=0;
begin
 select jsonb_agg(jsonb_build_object('subject',s,'name',s||j,'year',1+j/2,'term',1+j%2,
     'credits',2,'kind','rank','scale',5,'category','general','grade',j+1) order by i,j)
 into c from unnest(array['국어','수학','영어','사회','과학']) with ordinality t(s,i)
 cross join generate_series(0,4) j;
 v:=jsonb_build_object('confirmed',1,'courses',c,'department',1);
 for r in select rule from app96_private.d6_rules where rule->>'formula' in ('top_four','rank_units') loop
  n:=n+1;
  x:=app96_private.d6school(r,v);
  if x->>'score' is not null or jsonb_array_length(x->'missing')=0 or
     app96_private.d6school(r,v-'confirmed')->'parts'<>'{}' or
     app96_private.d6school(r,jsonb_set(v,'{courses}',c||(c->0)))->'parts'<>'{}' or
     app96_private.d6school(r,jsonb_set(v,'{courses,0,scale}','9'))->'parts'<>'{}' then
    raise exception 'R5 confirmation, duplicate, scale or score guard % %',r->>'id',x;
  end if;
  if r->>'unit_profile'='top20' then
   if (x->'parts'->>'상위 20과목 학점')::numeric is distinct from 40 or x->'parts'?'5등급 학점' then
    raise exception 'KU selection %',x; end if;
   y:=app96_private.d6school(r,jsonb_set(jsonb_set(v,'{courses,4,grade}','4'),'{courses,4,credits}','3'));
   if y->'parts'?'상위 20과목 학점' or y->'parts'?'4등급 학점' or
      (y->'parts'->>'상위 20개 중 4등급 과목 수')::int is distinct from 5 then
    raise exception 'KU cutoff tie %',y; end if;
   y:=app96_private.d6school(r,jsonb_set(jsonb_set(v,'{courses,0,category}','"convergence"'),'{courses,5,subject}','"한국사"'));
   if (y->'parts'->>'1등급 학점')::numeric is distinct from 8 or
      (y->'parts'->>'5등급 학점')::numeric is distinct from 2 then
    raise exception 'KU history and convergence %',y; end if;
   continue;
  elsif r->>'unit_profile' in ('five','six') then
   y:=app96_private.d6school(r,jsonb_set(jsonb_set(v,'{courses,0,subject}','"정보"'),'{courses,1,subject}','"한국사"'));
   if (y->'parts'->>'반영 학점')::numeric is distinct from 48 or
      (y->'parts'->>'1등급 학점')::numeric is distinct from 8 then
    raise exception 'HUFS/HYU subjects %',y; end if;
   if r->>'unit_profile'='five' and
      app96_private.d6school(r,jsonb_set(v,'{courses}',c-0-0-0-0-0))->'parts'<>'{}'
     then raise exception 'HUFS required subject'; end if;
   continue;
  elsif r->>'formula'='rank_units' then
   y:=app96_private.d6school(r,jsonb_set(jsonb_set(v,'{courses,0,subject}','"정보"'),'{courses,0,credits}','4'));
   if (y->'parts'->>'반영 학점')::numeric is distinct from 52 or
      (y->'parts'->>'1등급 학점')::numeric is distinct from 12 or
      (x->'parts'->>'5등급 학점')::numeric is distinct from 10 or
      app96_private.d6school(r,jsonb_set(v,'{courses}',c->0||jsonb_build_array(c->1)))->'parts'<>'{}'
     then raise exception 'CAU % % %',r->>'id',x,y; end if;
   continue;
  end if;
  if (x->'parts'->>'국어 상위 4과목 단순평균')::numeric is distinct from 93.25 or
     (x->'parts'->>'과학(한국사 포함) 상위 4과목 학점')::numeric is distinct from 8 or
     app96_private.d6school(r,v-'department')->'parts'<>'{}'
    then raise exception 'TU engineering %',x; end if;
  y:=app96_private.d6school(r,v||'{"department":2}');
  if y->'parts'?'과학(한국사 포함) 상위 4과목 학점' or y->'parts'?'사회(한국사 포함) 상위 4과목 학점'
    then raise exception 'TU tied streams %',y; end if;
  y:=app96_private.d6school(r,jsonb_set(jsonb_set(v||'{"department":2}','{courses,20,category}','"convergence"'),
    '{courses,24,subject}','"한국사"'));
  if (y->'parts'->>'사회(한국사 포함) 상위 4과목 학점')::numeric is distinct from 8 or
     (y->'parts'->>'과학 학점(한국사 제외)')::numeric is distinct from 6 then
    raise exception 'TU social stream %',y; end if;
  y:=app96_private.d6school(r,jsonb_set(v,'{courses,15,subject}','"한국사"'));
  if (y->'parts'->>'과학(한국사 포함) 상위 4과목 단순평균')::numeric is distinct from 97 then
    raise exception 'TU history %',y; end if;
  y:=app96_private.d6school(r,jsonb_set(jsonb_set(v,'{courses,4,grade}','4'),'{courses,4,credits}','3'));
  if y->'parts'?'국어 상위 4과목 학점' or
     (y->'parts'->>'국어 상위 4과목 단순평균')::numeric is distinct from 93.25 then
    raise exception 'TU fourth-place boundary %',y; end if;
 end loop;
 if n<>11 then raise exception 'R5 school routes %',n; end if;
end $school5$;
""")

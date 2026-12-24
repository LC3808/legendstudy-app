"""Independent arithmetic cases for D6, synthetic courses only. Emit for isolated psql."""
print(r"""
do $school$
declare
 r jsonb; v jsonb; c jsonb; x jsonb; y jsonb; f text; old boolean;
 n int:=0; maximum_case numeric; lower_grade_case numeric;
begin
 for r in select rule from app96_private.d6_rules where rule->>'mode'='d6school' loop
  n:=n+1;
  f:=r->>'formula'; old:=r->>'scale'='9';
  select jsonb_agg(jsonb_build_object('subject',s,'name',s,'year',1+i/2,'term',1+i%2,
   'credits',16,'scale',(r->>'scale')::int,'kind','rank','grade',1,'achievement','A',
   'category',case when i<2 then 'common' else 'general' end) order by i)
   into c from unnest(array['국어','수학','영어','사회','과학']) with ordinality t(s,j)
    cross join lateral (select (j-1)::int i) a;
  v:=jsonb_build_object('courses',c,'confirmed',1,'late',0,'absences',0,
   'department',case when f='credit_minimum' then 3 else 1 end);
  if f='gc-ach' then
   select jsonb_agg(jsonb_build_object('subject',s,'name',s||j,'year',1+j/2,'term',1+j%2,
      'credits',2,'scale',5,'kind','career','achievement',case when j=4 then 'C' else 'A' end,
      'category','convergence') order by j,s)
    into c from generate_series(0,4) j cross join unnest(array['사회','과학']) s;
   v:=jsonb_set(v,'{courses}',c);
   x:=app96_private.d6school(r,v);
   if (x->>'score')::numeric is distinct from 99.9 or
      (x->'parts'->>'2단계 교과 기여분(50%)')::numeric is distinct from 49.95 or
      app96_private.d6school(r,jsonb_set(v,'{courses}',c-0))->>'score' is not null or
      app96_private.d6school(r,jsonb_set(v,'{courses}',c||((c->9)||'{"name":"추가","credits":4}')))->>'score' is not null
      then raise exception 'D6 first-stage achievement %',x; end if;
   continue;
  elsif f in ('achievement_ten','career_three') then
   v:=jsonb_set(v,'{courses,1}',(c->1)||'{"category":"career","achievement":"C"}');
   x:=app96_private.d6school(r,v);
   if x->>'score' is not null or jsonb_array_length(x->'missing')=0 or
     (f='achievement_ten' and (x->'parts'->>'성취도 학점 가중평균(10점 기준)')::numeric is distinct from 9.25) or
     (f='career_three' and (x->'parts'->>'진로선택 환산 2등급 학점')::numeric is distinct from 16)
    then raise exception 'D6 component % %',r->>'id',x; end if;
   y:=app96_private.d6school(r,jsonb_set(v,'{courses,1,achievement}','null'));
   if y->'parts'<>'{}' or y->>'score' is not null then raise exception 'D6 achievement missing %',y; end if;
   continue;
  end if;
  select best,case when old then nine else five end into strict maximum_case,lower_grade_case
   from (values
    ('credit_trunc',80,79.68,null),
    ('medical_credit',100,99.75,99.85),
    ('credit_convergence',1000,998,null),
    ('equal_groups',1000,987.5,995),
    ('rank_absence',1000,990.5,996.2),
    ('credit_minimum',1000,998,null),
    ('rank_intervals',353.2,350.8,352.2),
    ('grade_or_achievement',80,79.2,null),
    ('category_split5',700,691.25,null),
    ('better_achievement',1000,1000,null),
    ('credit_bonus',1028.8,1019.8,1024.3)
    ) t(formula,best,five,nine) where formula=f;
  x:=app96_private.d6school(r,v);
  y:=app96_private.d6school(r,jsonb_set(v,'{courses,1,grade}','2'));
  if (x->>'score')::numeric is distinct from maximum_case or
    (y->>'score')::numeric is distinct from lower_grade_case then
    raise exception 'D6 school % % %',r->>'id',x,y;
  end if;
  for x in select unnest(array[v-'confirmed',jsonb_set(v,'{courses}','false'),
     jsonb_set(v,'{courses,1,credits}','"a"'),jsonb_set(v,'{courses}',c||(c->0)),
     jsonb_set(v,'{courses,0,scale}','4'),jsonb_set(v,'{courses,0,grade}','10')]) loop
   y:=app96_private.d6school(r,x);
   if y->>'score' is not null or jsonb_array_length(y->'missing')=0 then
    raise exception 'D6 invalid input % %',r->>'id',y;
   end if;
  end loop;
  if r->'fields' @> '[{"key":"department"}]' and app96_private.d6school(r,v-'department')->>'score' is not null
    then raise exception 'D6 department %',r->>'id'; end if;
  if f in ('grade_or_achievement','credit_convergence') then
   x:=jsonb_set(v,'{courses,1}',((c->1)-'grade')||'{"kind":"career","category":"convergence","achievement":"B"}');
   y:=app96_private.d6school(r,x);
   if (y->>'score')::numeric is distinct from lower_grade_case then
    raise exception 'D6 achievement % %',r->>'id',y; end if;
  elsif f='credit_minimum' and app96_private.d6school(r,jsonb_set(v,'{courses,1,credits}','15'))->>'score' is not null then
   raise exception 'D6 minimum credits %',r->>'id';
  elsif f='category_split5' and app96_private.d6school(r,jsonb_set(v,'{courses,1,category}','"common_general"'))->>'score' is not null then
   raise exception 'D6 common subject %',r->>'id';
  end if;
  if f in ('better_achievement','rank_absence','credit_bonus') then
   y:=app96_private.d6school(r,v||'{"absences":1,"late":3}');
   if app96_private.d6school(r,v-'late')->>'score' is not null or
      (y->>'score')::numeric is distinct from maximum_case-(case when f='rank_absence' then 10 else 2 end)
      then raise exception 'D6 attendance % %',r->>'id',y; end if;
  end if;
 end loop;
 if n<>53 then raise exception 'D6 school coverage %',n; end if;
 n:=0;
 for r in select rule from app96_private.d6_rules where rule->>'id' like 'd6q-%' loop
  n:=n+1;
  select jsonb_object_agg(k,1) into v from jsonb_object_keys(r->'checks') k;
  if r->>'mode'<>'x28minimum' or r->>'complete'<>'false' or
     app96_private.x28(r,v)->>'score' is not null or
     app96_private.d_check(r,'{}')->>'status' is distinct from 'unknown' or
     app96_private.d_check(r,v)->>'status' is distinct from 'met'
   then raise exception 'D6 qualification %',r->>'id'; end if;
  for f in select jsonb_object_keys(r->'checks') loop
   if app96_private.d_check(r,v||jsonb_build_object(f,2))->>'status' is distinct from 'unmet' or
      app96_private.d_check(r,v||jsonb_build_object(f,3))->>'status' is distinct from 'university'
    then raise exception 'D6 qualification % %',r->>'id',f; end if;
  end loop;
 end loop;
 if n<>12 then raise exception 'D6 qualification coverage %',n; end if;
end $school$;
""")

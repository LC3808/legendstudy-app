"""Independent arithmetic cases for D6, synthetic courses only. Emit for isolated psql."""
print(r"""
do $school$
declare
 r jsonb; v jsonb; c jsonb; x jsonb; y jsonb; f text; old boolean;
 n int:=0; maximum_case numeric; lower_grade_case numeric;
begin
 for r in select rule from app96_private.d6_rules where rule->>'mode'='d6school'
    and rule->>'formula' not in ('career_four','achievement_three','attendance_credit','excluded_groups','area_bonus','area_five',
                                'rank_units','top_four','plan_units') loop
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
    ('rank_or_achievement_attendance',1000,990,990),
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
  if f='rank_or_achievement_attendance' then
   -- Rank takes priority over achievement. Include arts and all other subjects.
   x:=jsonb_set(v,'{courses,1}',(c->1)||'{"subject":"음악","grade":4,"achievement":"A","credits":32}');
   y:=jsonb_set(v,'{courses,1}',((c->1)-'grade')||'{"subject":"미술","kind":"career","achievement":"C"}');
   if (app96_private.d6school(r,x)->>'score')::numeric is distinct from 950 or
      (app96_private.d6school(r,y)->>'score')::numeric is distinct from 980 or
      (app96_private.d6school(r,jsonb_set(v,'{courses,1}',((c->1)-'grade')||'{"achievement":"E"}'))->>'score')::numeric is distinct from 960 or
      app96_private.d6school(r,jsonb_set(v,'{courses,1}',(c->1)-'grade'-'achievement'))->>'score' is not null or
      app96_private.d6school(r,jsonb_set(v,'{courses}',c-0))->>'score' is not null or
      app96_private.d6school(r,v-'late')->>'score' is not null then
    raise exception 'GINUE weighting %',r->>'id';end if;
   x:=jsonb_set(v,'{courses}',c||((c->4)||'{"term":2,"grade":4}'));
   if (app96_private.d6school(r,x)->>'score')::numeric is distinct from (case when old then 975 else 1000 end) then
    raise exception 'GINUE semesters %',r->>'id';end if;
   for x in select jsonb_build_object('absences',d,'late',l,'expected',p) from
      (values (1,2,100),(1,3,99),(4,0,99),(5,0,98),(8,0,97),(11,0,96),(14,0,95),(17,0,94),
              (20,0,92),(22,2,92),(22,3,90),(100,0,90)) t(d,l,p) loop
    y:=app96_private.d6school(r,v||(x-'expected'));
    if (y->'parts'->>'출결')::numeric is distinct from (x->>'expected')::numeric or
       (y->>'score')::numeric is distinct from 900+(x->>'expected')::numeric then
      raise exception 'GINUE attendance % % %',r->>'id',x,y;end if;
   end loop;
   x:='{"g_ko":3,"g_math":4,"g_en":4,"g_inq1":6,"g_inq2":3,"attended":1}';
   if app96_private.x28_minimum(r,x)->>'status' is distinct from 'met' or
      app96_private.x28_minimum(r,x||'{"g_inq2":4}')->>'status' is distinct from 'unmet' or
      app96_private.x28_minimum(r,x||'{"attended":2}')->>'status' is distinct from 'unmet' then
    raise exception 'GINUE minimum %',r->>'id';end if;
  elsif f in ('better_achievement','rank_absence','credit_bonus') then
   y:=app96_private.d6school(r,v||'{"absences":1,"late":3}');
   if app96_private.d6school(r,v-'late')->>'score' is not null or
      (y->>'score')::numeric is distinct from maximum_case-(case when f='rank_absence' then 10 else 2 end)
      then raise exception 'D6 attendance % %',r->>'id',y; end if;
  end if;
 end loop;
 if n<>55 then raise exception 'D6 school coverage %',n; end if;
 n:=0;
 for r in select rule from app96_private.d6_rules where rule->>'id' like 'd6q-%' loop
  n:=n+1;
  select jsonb_object_agg(k,1) into v from jsonb_object_keys(r->'checks') k;
  if r->>'mode' not in ('x28minimum','d6school') or r->>'complete'<>'false' or
     (case when r->>'mode'='d6school' then app96_private.d6school(r,v)
           else app96_private.x28(r,v) end)->>'score' is not null or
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

do $r4$
declare
 r jsonb; x jsonb; y jsonb; c jsonb; v jsonb; a jsonb; b jsonb; n int:=0;
begin
 if (select count(*) from app96_private.d6_rules
      where rule->>'mode'='d6school' and rule->>'formula' in
         ('area_bonus','area_five','career_four','achievement_three','attendance_credit'))<>5
   then raise exception 'D6 school routing: apply d6school.refine(rows) before packaging';end if;
 for r in select rule from app96_private.d6_rules where rule->>'formula'='excluded_groups' loop
  n:=n+1;
  select jsonb_agg(jsonb_build_object('subject',case when j<6 then '국어' else '과학' end,
   'name','과목'||j,'year',1+(j%5)/2,'term',1+(j%5)%2,'kind','rank','scale',(r->>'scale')::int,
   'credits',case when j<6 then 2 else 3 end,'grade',case when j<6 then 1 else 2 end) order by j)
   into c from generate_series(0,11) j;
  v:=jsonb_build_object('confirmed',1,'courses',c);
  x:=app96_private.d6school(r,v);
  y:=app96_private.d6school(r,jsonb_set(v,'{courses,0,grade}','4'));
  if (x->>'score')::numeric is distinct from (case when r->>'scale'='5' then 99.4 else 99.64 end) or
    y->>'score' is not null or y->'parts'->>'국수영 반영 과목 수' is distinct from '1' or
    app96_private.d6school(r,jsonb_set(v,'{courses,0,credits}','3'))->>'score' is not null or
    app96_private.d6school(r,jsonb_set(v,'{courses}',(c-1)-0))->>'score' is not null then
    raise exception 'Exclusion ambiguity % % %',r->>'id',x,y;end if;
 end loop;
 if n<>4 then raise exception 'R4 exclusions %',n; end if;
 n:=0;
 for r in select rule from app96_private.d6_rules where rule->>'formula' in ('area_bonus','area_five') loop
  n:=n+1;
  select jsonb_agg(jsonb_build_object('subject',s,'name',s||i,'year',1+i/2,'term',1+i%2,
    'kind','rank','scale',(r->>'scale')::int,'credits',2,'grade',j,'category','general') order by j,i)
    into c from unnest(array['국어','영어','수학','사회','과학']) with ordinality t(s,j)
    cross join generate_series(0,4) i;
  v:=jsonb_build_object('confirmed',1,'courses',c,'department',1);
  x:=app96_private.d6school(r,v);
  y:=app96_private.d6school(r,v||'{"department":2}');
  if x->>'score' is not null or y->>'score' is not null or
     (x->'parts'->>'과학 반영 시 가산 전 교과')::numeric is distinct from
        (case when r->>'scale'='5' then 92.4 else 98 end) or
     (r->>'scale'='5' and (y->'parts'->>'사회 반영 시 가산 전 교과')::numeric is distinct from 97) or
     (r->>'scale'='9' and (y->'parts'->>'사회·과학 반영 시 가산 전 교과')::numeric is distinct from 98.5) or
     app96_private.d6school(r,jsonb_set(v,'{courses,1,credits}','4'))->'parts'?'과학 반영 시 가산 전 교과'
    then raise exception 'KAU area contributions % % %',r->>'id',x,y;end if;
 end loop;
 if n<>2 then raise exception 'KAU coverage %',n;end if;

 select rule into strict r from app96_private.d6_rules where rule->>'id'='d6-p28-606-3';
 select jsonb_agg(jsonb_build_object('subject','국어','name','국어'||j,
   'year',1+(j%5)/2,'term',1+(j%5)%2,'kind','rank','scale',5,
   'credits',3,'grade',2,'category','general') order by j) into c from generate_series(0,10) j;
 v:=jsonb_build_object('confirmed',1,'courses',c-10);
 if app96_private.d6school(r,v)->>'score' is distinct from '0' or
    app96_private.d6school(r,jsonb_set(v,'{courses}',(c-9)-4))->>'score' is not null or
    app96_private.d6school(r,v-'confirmed')->>'score' is not null then raise exception 'Inha ten';end if;
 select jsonb_agg(jsonb_build_object('subject','사회','name','진로'||j,'category','career',
   'year',2,'term',1,'kind','career','scale',5,'credits',j,'achievement','B')) into a
   from generate_series(1,4) j;
 y:=app96_private.d6school(r,jsonb_set(v,'{courses}',c||a));
 if y->>'score' is not null or y->'parts'->>'진로·융합 반영 학점' is distinct from '9'
   or y->'parts'->>'진로·융합 3순위 B 학점' is distinct from '2' then raise exception 'Inha three %',y; end if;

 select rule into strict r from app96_private.d6_rules where rule->>'id'='d6-p28-566-3';
 select jsonb_agg(jsonb_build_object('subject','국어','name','국어'||j,'year',1+j/2,'term',1+j%2,
    'kind','rank','scale',5,'credits',12,'grade',1,'category','general')) into c from generate_series(0,4) j;
 v:=jsonb_build_object('confirmed',1,'courses',c,'absences',22,'late',0,'early',0,'missed',0);
 if (app96_private.d6school(r,v)->>'score')::numeric is distinct from 90 or
    app96_private.d6school(r,v||'{"absences":21}')->>'score' is not null or
    (app96_private.d6school(r,v||'{"absences":0}')->>'score')::numeric is distinct from 100 then
   raise exception 'SWU absence cap'; end if;

 select rule into strict r from app96_private.d6_rules where rule->>'id'='d6-p28-570-7';
 select jsonb_agg(jsonb_build_object('subject',s,'name',s||j,'year',1+j/2,'term',1+j%2,
    'kind','career','scale',9,'credits',2,'enrollment',10,'achievement',case when j=4 then 'C' else 'A' end,
    'category','career') order by j) into c
    from unnest(array['국어','영어','수학','사회','과학']) with ordinality t(s,j);
 v:=jsonb_build_object('confirmed',1,'department',2,'courses',c,'absences',0,'late',0);
 x:=app96_private.d6school(r,v);
 if x->>'score' is not null or (x->'parts'->>'과학 선택 시 진로 학점 가중등급')::numeric is distinct from 1
   or (x->'parts'->>'사회 선택 시 진로 학점 가중등급')::numeric is distinct from 1.75
   then raise exception 'Sungshin elective groups %',x; end if;
 y:=app96_private.d6school(r,jsonb_set(v,'{courses}',c||((c->0)||'{"name":"추가","credits":3}')));
 if y->'parts'?'과학 선택 시 진로 학점 가중등급' then raise exception 'Sungshin fourth tie %',y; end if;

 -- Jeju plan p.42. Combine the two former single-component probes with identical credits.
 select rule into strict a from app96_private.d5_rules where id='p28-jj-relative';
 select rule into strict b from app96_private.d5_rules where id='p28-jj-fusion';
 select rule into strict r from app96_private.d6_rules where id='d5region-p28-617-3-5';
 if r->'source'->>'sha256' is distinct from a->'source'->>'sha256' or
    r->'source'->>'sha256' is distinct from b->'source'->>'sha256' then raise exception 'Jeju source'; end if;
 x:=app96_private.x28(a,'{"raw":39,"mean":70,"share_a":11.2,"share_b":24.3,"share_c":31.7,"share_d":24.3,"share_e":8.5}');
 y:=app96_private.x28(b,'{"fusion1":1,"fusion2":3,"fusion3":5,"credits1":2,"credits2":3,"credits3":5}');
 c:='[{"name":"문학","subject":"국어","year":1,"term":1,"scale":5,"kind":"rank","credits":2,
      "grade":5,"raw":39,"mean":70,"distribution":{"A":11.2,"B":24.3,"C":31.7,"D":24.3,"E":8.5}},
     {"name":"융합1","subject":"사회","year":2,"term":1,"scale":5,"kind":"career","credits":2,"category":"convergence","achievement":"A"},
     {"name":"융합2","subject":"과학","year":2,"term":1,"scale":5,"kind":"career","credits":3,"category":"convergence","achievement":"C"},
     {"name":"융합3","subject":"사회","year":2,"term":2,"scale":5,"kind":"career","credits":5,"category":"convergence","achievement":"E"}]';
 v:=jsonb_build_object('courses',c,'confirmed',1);
 if (x->>'score')::numeric is distinct from 840 or (y->>'score')::numeric is distinct from 961 or
    (app96_private.d5region(r,v)->>'score')::numeric is distinct from round(
       ((x->>'score')::numeric*2+(y->>'score')::numeric*10)/12,1) or
    app96_private.d5region(r,jsonb_set(v,'{courses}',c-3))->>'score' is not null or
    app96_private.d5region(r,jsonb_set(v,'{courses,0,distribution,E}','9'))->>'score' is not null
   then raise exception 'Jeju combined % % %',x,y,app96_private.d5region(r,v);end if;
end $r4$;
""")

print(r"""
do $terms$
declare r jsonb; v jsonb; cs jsonb; actual jsonb; expected numeric; n int:=0; terms int;
begin
 for r in select rule from app96_private.d6_rules where rule?'checked_terms' and not rule?'exam_part' loop
  terms:=(r->>'checked_terms')::int;
  select jsonb_agg(jsonb_build_object('subject','수학','name','수학','term',1+i%2,
   'year',1+i/2,'scale',r->'scale','grade',2,'credits',2,'kind','rank','category','general',
   'achievement','B') order by i) into cs from generate_series(0,terms-1)i;
  v:=jsonb_build_object('courses',cs,'confirmed',1,'semester',1);
  expected:=case when r->>'formula'='knu' then 140
     when (r->>'achievement_only')::boolean then case terms when 5 then 92 else 75 end
     when terms=5 then 95 else 99 end;
  actual:=app96_private.d6_points(r,v,null);
  if (actual->>'score')::numeric is distinct from expected or actual->'missing'<>'[]'
    or app96_private.d6_points(r,jsonb_set(v,'{courses}',cs-(terms-1)),null)->>'score' is not null
    or app96_private.d6_points(r,jsonb_set(v,'{courses}',cs||(cs->0)),null)->>'score' is not null
    or app96_private.d6_points(r,jsonb_set(v,'{courses,0,scale}','7'),null)->>'score' is not null
    then raise exception 'D6 table % %',r->>'id',actual;end if;
  if r->>'formula'='weighted' then
    v:=jsonb_set(v,'{courses,0}',(cs->0)||'{"category":"career","kind":"career","achievement":"A","credits":4}');
    expected:=round((expected*(terms-1)+2*case terms when 5 then 100 else 92 end)/(terms+1),2);
    if (app96_private.d6_points(r,v,null)->>'score')::numeric is distinct from expected
      or (terms=6 and app96_private.d6_points(r,jsonb_set(v,'{courses,0,achievement}','"D"'),null)->>'score' is not null)
      then raise exception 'D6 career %',r->>'id';end if;
  end if;
  n:=n+1;
 end loop;
 assert n=20;
 select rule into strict r from app96_private.d6_rules where rule?'exam_part';
 select jsonb_agg(jsonb_build_object('subject','수학','name','수학','term',1+i%2,
   'year',1+i/2,'scale',5,'grade',2,'credits',2,'kind','rank')) into cs from generate_series(0,5)i;
 v:=jsonb_build_object('courses',cs,'confirmed',1,'ko',100,'math',100,'inq1',50,'inq2',50,
                       'stream',1,'english',1,'history',1);
 actual:=app96_private.d6_points(r,v,null);
 assert (actual->>'score')::numeric=609,actual::text;
 assert app96_private.d6_points(r,v-'ko',null)->>'score' is null;
 assert (app96_private.d6_points(r,v-'ko',null)#>>'{parts,교과 환산점수}')::numeric=99;
 assert app96_private.d6_points(r,jsonb_set(v,'{courses}',cs-5),null)->>'score' is null;
 assert (app96_private.d6_points(r,jsonb_set(v,'{history}','9'),null)->>'score')::numeric=608;

 raise notice 'D6 20 table scopes, missing terms, duplicates, scale, career and credits checked';
end $terms$;
""")

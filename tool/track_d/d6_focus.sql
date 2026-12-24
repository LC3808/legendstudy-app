-- D6 local synthetic boundary tests. No saved records.
begin;
do $$declare
 c jsonb; v jsonb; a jsonb; r jsonb; t jsonb; m jsonb;
begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only';end if;
 select jsonb_agg(jsonb_build_object('subject',s,'name',s,'year',1+j/2,'term',1+j%2,
 'credits',15,'scale',5,'kind','rank','grade',1,'achievement','A','category','common',
 'enrollment',2,'distribution','{"A":40,"B":20,"C":20,"D":10,"E":10}'::jsonb) order by j)
 into c from unnest(array['국어','영어','수학','사회','과학']) with ordinality q(s,i)
 cross join lateral (select (i-1)::int j)x;
 select rule into strict r from app96_private.d6_rules where id='d6-p28-570-6';
 v:=jsonb_build_object('courses',c,'confirmed',1,'absences',1,'late',2,'department',1);
 a:=app96_private.d6_result(r,v,null,null);
 assert a @> '{"score":100,"state":"full"}',a::text;
 assert app96_private.d6_result(r,v||'{"late":3}',null,null) @> '{"score":99.9}';
 assert app96_private.d6_result(r,jsonb_set(v,'{courses,0,enrollment}','1'),null,null) @> '{"score":null}';
 assert app96_private.d6_result(r,jsonb_set(v,'{courses,0,scale}','9'),null,null) @> '{"score":null}';
 assert app96_private.d6_result(r,jsonb_set(v,'{courses,0,distribution}','{"A":41,"B":19,"C":20,"D":10,"E":10}'),null,null) @> '{"score":99.995}';
 select jsonb_agg((c->0)||jsonb_build_object('name','선택'||i,'category','general','grade',case when i=11 then 5 else 1 end))
 into t from generate_series(1,11)i;
 assert app96_private.d6_result(r,jsonb_set(v,'{courses}',c||t),null,null) @> '{"score":100}';
 t:=jsonb_set(jsonb_set(t,'{10,grade}','1'),'{10,credits}','2');
 assert app96_private.d6_result(r,jsonb_set(v,'{courses}',c||t),null,null) @> '{"score":null}';
 for r in select rule from app96_private.d6_rules where rule->>'formula'='fusion_five' loop
  v:=jsonb_build_object('courses',c,'confirmed',1,'absences',3,'late',2);
  assert app96_private.d6_result(r,v,null,null) @> '{"score":100,"state":"full"}';
  assert app96_private.d6_result(r,v||'{"late":3}',null,null) @> '{"score":98}';
  assert app96_private.d6_result(r,v-'late',null,null) @> '{"score":null,"state":"partial"}';
  assert app96_private.d6_result(r,jsonb_set(v,'{courses,0,achievement}','"B"'),null,null) @> '{"score":99.856}';
  select jsonb_agg(((c->3)-'grade')||jsonb_build_object('name','융합'||i,'category','convergence','credits',i,'achievement','B'))
    into t from generate_series(1,6)i;
  a:=app96_private.d6_result(r,jsonb_set(v,'{courses}',c||t),null,null);
  assert (a->>'score')::numeric=.9*(7500+96*20)/95+10,a::text;
 end loop;
 select rule into strict r from app96_private.d6_rules where id='d6-p28-524-6';
 v:=jsonb_build_object('courses',c,'confirmed',1,'department',1);
 assert app96_private.d6_result(r,v,null,null) @> '{"score":1000,"state":"full"}';
 assert app96_private.d6_result(r,v-'department',null,null) @> '{"score":null}';
 t:=(c->0)||'{"category":"career","grade":4,"name":"진로1"}';
 assert app96_private.d6_result(r,jsonb_set(v,'{courses}',c||t),null,null) @> '{"score":955}';
 select rule into strict r from app96_private.d6_rules where id='d6-p28-525-3';
 select jsonb_agg(x||'{"scale":9}') into m from jsonb_array_elements(c)x;
 select jsonb_agg(((m->0)-'grade')||jsonb_build_object('name','진로'||i,'category','career','credits',i,
    'achievement',case when i=1 then 'A' else 'B' end)) into t from generate_series(1,4)i;
 v:=jsonb_build_object('courses',m||t,'confirmed',1,'department',2,'diploma',1);
 assert app96_private.d6_result(r,v,null,null) @> '{"score":997.375,"state":"full"}';
 assert app96_private.d6_result(r,v||'{"diploma":2}',null,null) @> '{"score":1000}';
 assert app96_private.d6_result(r,v-'diploma',null,null) @> '{"score":null}';
 select rule into strict r from app96_private.d6_rules where id='d6-p28-601-5';
 v:=jsonb_build_object('courses',c,'confirmed',1,'absences',9);
 a:=app96_private.d6_result(r,v,null,null);
 assert a @> '{"score":null,"state":"partial","parts":[{"label":"출결 (50점 기준)","value":10}]}',a::text;
 assert app96_private.d6_result(r,v||'{"absences":10}',null,null) @> '{"parts":[{"label":"출결 (50점 기준)","value":0}]}';
 for r in select rule from app96_private.d6_rules where rule->>'formula'='career_preferred' loop
  t:=(c->3)||'{"category":"career","grade":4,"name":"사회 진로"}';
  v:=jsonb_build_object('courses',c||t||((c->0)||'{"name":"국어3","year":2}'),'confirmed',1,
        'absences',1,'late',3,'service_hours',12,'early_entry',1);
  if not (r->>'arts')::boolean then v:=v||'{"department":1}';end if;
  a:=app96_private.d6_result(r,v,null,null);
  assert a @> '{"score":null,"state":"partial","parts":[{"label":"미인정 결석 환산 일수","value":2},{"label":"봉사 만점까지 남은 시간","value":3}]}',a::text;
  if not (r->>'arts')::boolean then assert a @> '{"parts":[{"label":"성취도가 유리한 과목 수","value":1}]}';end if;
 end loop;
 for r in select rule from app96_private.d6_rules where rule->>'mode'='d6focus' and rule->>'formula' not in ('choice_matrix','career_rank3','fusion_five','career_preferred','rank_85','career_85','attendance_50') loop
  select jsonb_agg(x||jsonb_build_object('scale',r->'scale','category',case when r->>'formula' in ('achievement_three','career_four') then 'career' else 'general' end)) into m from jsonb_array_elements(c)x;
  if r->>'formula'='area_five' then
    select m||jsonb_agg((m->0)||jsonb_build_object('name','국어'||i)) into m from generate_series(1,4)i;
  end if;
  v:=jsonb_build_object('courses',m,'confirmed',1,'department',1,'absences',0,'late',0,'early',0,'missed',0);
  select jsonb_object_agg(k,value) into v from jsonb_each(v) e(k,value) where k='courses' or exists(select from jsonb_array_elements(r->'fields') b where b->>'key'=k);
  a:=app96_private.d6_result(r,v,null,null);
  if r->>'formula' in ('career_table','career_night') then
    assert a->>'state'='partial' and a->'parts' @> '[{"label":"반영 과목 수","value":4},{"label":"과목별 최저점","value":1000}]',a::text;
    if r->>'formula'='career_table' then
     assert app96_private.d6_result(r,v||'{"department":3}',null,null)->>'state'='missing';
    end if;
  elsif r->>'formula'='credit_bands' then
    assert a->>'state'='partial' and a->'parts' @> '[{"label":"공통·일반 학점","value":75},{"label":"공통·일반 석차등급 가중평균","value":1}]',a::text;
  elsif r->>'formula'='attendance_credit' then
    assert a @> '{"score":100}',a::text;
    assert app96_private.d6_result(r,v||'{"absences":3}',null,null) @> '{"score":null}';
  else assert a @> '{"score":null,"state":"partial"}',a::text;
  end if;
 end loop;
 select jsonb_agg((c->0)||jsonb_build_object('name','공통'||i,'scale',9,'year',1+i/2,'term',1+i%2))
 into m from generate_series(0,4)i;
 select jsonb_agg((m->0)||jsonb_build_object('name','진로'||i,'kind','career','category','career','credits',i,'achievement','B'))
 into t from generate_series(1,4)i;
 for r in select rule from app96_private.d6_rules where rule->>'formula'='career_rank3' loop
  v:=jsonb_build_object('courses',m||t,'confirmed',1,'semester',0);
  if r->>'stream'<>'med' then v:=v||'{"department":1}';end if;
  a:=app96_private.d6_result(r,v,null,null);
  assert a->>'state'='full' and (a->>'score')::numeric=100*(750+9*9.8)/84,a::text;
  assert app96_private.d6_result(r,v||'{"semester":1}',null,null) @> '{"score":null}';
 end loop;
 select rule into strict r from app96_private.d6_rules where id='d6-adiga-2027-163-recommended';
 v:=jsonb_build_object('courses',m||t,'confirmed',1,'semester',0);
 a:=app96_private.d6_result(r,v,null,null);
 assert a @> '{"score":972,"state":"full"}',a::text;
end $$;
rollback;

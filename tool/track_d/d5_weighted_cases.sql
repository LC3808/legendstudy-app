-- Published Sogang p.28 example. Credits and five course values exactly as
-- printed, split into four terms for the eligibility guard. Attendance added.
\set ON_ERROR_STOP on
begin;
do $$declare
 r jsonb; a jsonb; v jsonb; u jsonb;
begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then raise exception 'local only'; end if;
 select rule into strict r from app96_private.d5_rules where id='d5w-p28-561-3-5';
 select jsonb_build_object('confirmed',1,'absences',3,'late',2,'courses',jsonb_agg(jsonb_build_object(
   'name',i,'kind',case when i=5 then 'career' else 'rank' end,'scale',5,'credits',c,'grade',g,'subject','수학',
   'category',case when i=5 then 'convergence' else 'general' end,'achievement',e,'year',y,'term',t) order by i))
 into v from (values(1,4,1,'A',1,1),(2,4,1,'B',1,2),(3,5,2,'B',2,1),(4,2,2,'C',2,2),(5,4,null,'D',2,2)) x(i,c,g,e,y,t);
 a:=app96_private.d5_result(r,v,null,null);
 assert (a->>'score')::numeric=886.13 and a->>'state'='full',a::text;
 assert (app96_private.d5_points(r,v||'{"late":3}',null)->>'score')::numeric=884.13;
 assert app96_private.d5_points(r,v#-'{courses,0}',null)->>'score' is null;
 assert app96_private.d5_points(r,v#-'{courses,4,category}',null)->>'score' is null;
 select rule into strict r from app96_private.d5_rules where id='d5w-p28-562-8-5';
 a:=app96_private.d5_points(r,v,null);
 assert a->>'score' is null and (a#>>'{parts,수학}')::numeric=1491::numeric/15,a::text;
 u:=v#-'{courses,4}';
 select rule into strict r from app96_private.d5_rules where id='d5w-p28-479-10';
 assert app96_private.d5_points(r,u,null)->>'score' is null;
 a:=app96_private.d5_points(r,u||'{"department":1}',null);
 assert (a->>'score')::numeric=99.154,a::text;
 assert (app96_private.d5_points(r,u||'{"department":2,"late":6}',null)->>'score')::numeric=98.154;
end $$;
rollback;

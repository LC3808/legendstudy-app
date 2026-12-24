-- One genuine goal per university/year/scope, verified with the authenticated
-- score RPC. All changes including generated IDs are rolled back.
\set ON_ERROR_STOP on
begin;
do $$begin if session_user<>'localqa' or current_setting('listen_addresses')<>'' or inet_server_addr() is not null
 then raise exception 'local only'; end if; end $$;
set local qa.allowed='true';
set local qa.owner='00000000-0000-0000-0000-000000000001';
insert into app96_private.qa(owner_id) values(auth.uid()) on conflict do nothing;
create temporary table sample as
 with opts as (
 select d.id,(d.rule->>'university_id')::uuid uid,(d.rule->>'year')::int yr,
   c.id cid,p.unit,p.unit_id,p.track_id,t.id tid
 from app96_private.d6_rules d join public.universities u on u.id=(d.rule->>'university_id')::uuid and u.is_active
 left join public.admission_campuses c on c.university_id=u.id and c.name=any(string_to_array(d.rule->>'campus','·'))
 left join app96_private.d6_path p on p.rule_id=d.id
 left join public.admission_tracks t on t.id=p.track_id
 where d.rule->>'mode'<>'indicator' or p.unit is not null)
 select distinct on(id,kind) id,uid,yr,kind,
  case when kind<>'route' then cid end cid,case when kind='manual' then unit end unit,
  case when kind='route' then unit_id end mid,case when kind='route' then array[tid] else '{}'::uuid[] end tracks
 from opts cross join unnest(array['route','site','manual']) kind
 where (kind='manual' and unit is not null) or (kind='site' and cid is not null) or (kind='route' and tid is not null)
 order by id,kind,cid,unit,tid;
grant select on sample to authenticated;
set local role authenticated;
do $$declare
 g uuid:=gen_random_uuid(); n int:=0; hist int:=0; opt jsonb; res jsonb; v record; req jsonb; a jsonb;
begin
 for v in select uid,yr,cid,unit,mid,tracks,array_agg(id) ids from sample group by uid,yr,cid,unit,mid,tracks loop
  n:=(public.admissions_goal_save(g,n,v.uid,v.yr,v.cid,v.mid,v.unit,v.tracks)->>'revision')::int;
  req:=jsonb_strip_nulls(jsonb_build_object('university_id',v.uid,'year',v.yr,'campus_id',v.cid,
    'unit_id',v.mid,'manual_unit',v.unit,'track_ids',v.tracks));
  a:=public.admissions_score(req)->'rules';
  assert v.ids <@ array(select x->>'id' from jsonb_array_elements(a)x),v.ids::text;
  assert not exists(select from jsonb_array_elements(a)x where x->>'university_id'<>v.uid::text or (x->>'year')::int<>v.yr);
  if v.unit is not null then
   for opt in select x from jsonb_array_elements(a)x where x->>'mode'='indicator' loop
    hist:=hist+1;
    assert (select f->'options'=jsonb_build_array(v.unit) from jsonb_array_elements(opt->'fields') f
             where f->>'key'='department'),opt->>'id';
    res:=public.admissions_score(req||jsonb_build_object('rule_id',opt->>'id','values',
       case when v.yr=2026 then '{"department":0,"exam_kind":"csat","exam_year":2025,"mean":90,"same_basis":1}'::jsonb
        else '{"department":0,"exam_kind":"manual","mean":2,"same_basis":1}'::jsonb end));
    assert jsonb_array_length(res->'benchmarks')>0,opt->>'id';
    begin
     perform public.admissions_score(req||jsonb_build_object('rule_id',opt->>'id','manual_unit',v.unit||'불일치'));
     raise exception 'unknown department accepted';
    exception when raise_exception then if sqlerrm<>'D4_SCOPE' then raise; end if; end;
   end loop;
  end if;
 end loop;
 assert hist>=10,hist::text;
 raise notice 'Saved & read % goal revisions',n;
end $$;
reset role;
do $$declare x record; n int:=0;
begin
 for x in select p.*,r.rule from app96_private.d6_path p join app96_private.d6_rules r on r.id=p.rule_id
  join public.admission_tracks t on t.id=p.track_id loop
  assert app96_private.d6_scope(x.rule,null,x.unit_id,array[x.track_id],null);
  assert not app96_private.d6_scope(x.rule,gen_random_uuid(),x.unit_id,array[x.track_id],null);
  assert not app96_private.d6_scope(x.rule,null,x.unit_id,array[gen_random_uuid()],null);
  assert not app96_private.d6_scope(x.rule,null,x.unit_id,array[x.track_id],'충돌');
  assert not app96_private.d6_scope(x.rule||'{"year":2027}',null,x.unit_id,array[x.track_id],null);
  n:=n+1;
 end loop;
 raise notice 'C0 routes %',n;
end $$;
copy (select id,kind from sample order by id,kind) to stdout with csv header;
rollback;

-- Requires the updated install.sql. Read-only, single snapshot for page and filtered facts.
create or replace function public.admin_academic_cohort(p jsonb)
returns jsonb language plpgsql stable security definer set search_path='' set statement_timeout='8s' as $$
declare
 kind text:=p->>'kind';
 sort_key text:=coalesce(p->>'sort','recent');
 asc_order boolean:=coalesce(p->>'direction','desc')='asc';
 page_no int:=greatest(1,least(1000000,coalesce((p->>'page')::int,1)));
 today date:=(statement_timestamp() at time zone 'Asia/Seoul')::date;
 out_data jsonb;
begin
 if public.admin_operator() is not true or account_private.allowed(auth.uid()) is not true then raise insufficient_privilege;end if;
 if kind is null or kind not in ('공부','모의고사','내신','목표','논술','지원') then raise invalid_parameter_value;end if;
 with facts as materialized (
  select x,x->>'sid' sid,x->>'kind' service,(x->>'date')::date d,(x->>'at')::timestamptz ts
  from student_private.academic_rows(null) x
  where (x->>'date')::date between coalesce(nullif(p->>'from','')::date,'-infinity') and coalesce(nullif(p->>'to','')::date,today)
  and (nullif(p->>'year','') is null or coalesce(x->>'year',left(x->>'date',4))=p->>'year')
  and (nullif(p->>'level','') is null or x->>'gradeLevel'=p->>'level')
  and (nullif(p->>'office','') is not null or nullif(p->>'school','') is null or strpos(x->>'school',p->>'school')>0)
  and (coalesce(p->>'scope','일반')='전체' or ((p->>'scope'='검수·운영') is true) =
    (coalesce((x->>'operator')::boolean,false) or coalesce((x->>'qa')::boolean,false) or coalesce((x->>'qaAccount')::boolean,false)))
  and (x->>'kind' not in ('공부','모의고사','내신') or nullif(p->>'subject','') is null
   or strpos(concat_ws(' ',x->>'subject',x->>'group',x->>'variant'),p->>'subject')>0)
  and (x->>'kind'<>'내신' or (x->>'eligible')::boolean)
  and (x->>'kind'<>'모의고사' or nullif(p->>'source','') is null or x->>'source' like (p->>'source')||'%')
 ), identities as materialized (
  select u.id account,pr.display_name name,pr.neis_office_code office,pr.neis_school_code school_code,
   encode(extensions.hmac(convert_to(u.id::text,'UTF8'),secret,'sha256'),'hex') sid
  from auth.users u cross join student_private.analysis_key left join public.profiles pr on pr.id=u.id
  where (nullif(p->>'office','') is null or (pr.neis_office_code=p->>'office' and pr.neis_school_code=p->>'code'))
  and (nullif(p->>'name','') is null or strpos(lower(pr.display_name),lower(p->>'name'))>0)
 ), selected as materialized (
  select i.account,i.name,i.office,i.school_code,f.sid,max(x->>'school') school,max(x->>'gradeLevel') level,
  max(ts) filter(where service=kind) recent,count(*) filter(where service=kind) records,
  count(distinct d) filter(where service='공부') days,
  string_agg(distinct x->>'university',', ' order by x->>'university') filter(where service='목표') targets,
  string_agg(distinct x->>'division',', ' order by x->>'division') filter(where service='목표') divisions
  from facts f join identities i using(sid)
  group by i.account,i.name,i.office,i.school_code,f.sid
  having bool_or(service=kind)
   and (nullif(p->>'has','') is null or bool_or(service=p->>'has')=coalesce((p->>'positive')::boolean,true))
   and (nullif(p->>'university','') is null or bool_or(service='목표' and x->>'university'=p->>'university'))
   and (nullif(p->>'subject','') is null or bool_or(service in ('공부','내신','모의고사')))
 ), study as (
  select sid,sum(ms) total,sum(ms) filter(where d>=today-6) as week,sum(ms) filter(where d>=today-29) as month
  from (select sid,d,upper(r)-lower(r) ms from (
    select sid,d,range_agg(int8range((x->>'start')::numeric::bigint,(x->>'end')::numeric::bigint,'[)')) spans
    from facts where service='공부' group by sid,d
   ) t cross join lateral unnest(spans) r) q group by sid
 ), mock as (
  select distinct on (sid,x->>'paper',regexp_replace(x->>'variant','(^| *· *)(홀수형|짝수형|공통)$',''),x->>'max')
    sid,x,ts
  from facts where service='모의고사'
  order by sid,x->>'paper',regexp_replace(x->>'variant','(^| *· *)(홀수형|짝수형|공통)$',''),x->>'max',
   case when p->>'mode'='최고' then (x->>'score')::numeric end desc nulls last,
   case when p->>'mode'='최초' then ts end,ts desc
 ), last_exam as (
  select distinct on (sid) sid,x->>'examId' exam from facts where service='모의고사' order by sid,ts desc
 ), core as (
  select distinct on (sid,x->>'group') sid,x->>'group' subject,
   case when coalesce(x->>'worst',x->>'grade')=x->>'grade' then (x->>'grade')::numeric end grade
  from mock join last_exam using(sid) where x->>'examId'=exam and x->>'group' in ('국어','영어','수학') order by sid,x->>'group',ts desc
 ), scores as (
  select sid,max(grade) filter(where subject='국어') kor,max(grade) filter(where subject='영어') eng,
  max(grade) filter(where subject='수학') math,case when count(grade)=3 then round(avg(grade),2) end average
  from core group by sid
 ), marks as (
  select sid,concat_ws(' ',x->>'curriculum',x->>'scheme') scheme,concat_ws('-',x->>'year',x->>'term') term,
  round((x->>'credits')::numeric*100) weight,(x->>'grade')::numeric grade from facts where service='내신'
 ), summaries as (
  select sid,scheme,count(distinct term) terms,
  round(sum(grade*weight)/nullif(sum(weight) filter(where grade is not null),0),2) mean,
  round(sum(grade*weight) filter(where term=latest)/nullif(sum(weight) filter(where term=latest and grade is not null),0),2) last_mean
  from (select *,max(term) over(partition by sid,scheme) latest from marks) a group by sid,scheme
 ), internal as (
  select sid,string_agg(scheme,', ' order by scheme) schemes,
   string_agg(coalesce(mean::text,'—'),', ' order by scheme) means,string_agg(coalesce(last_mean::text,'—'),', ' order by scheme) last_means,
   string_agg(terms::text,', ' order by scheme) terms,case when count(*)=1 then max(mean) end weighted,
   case when count(*)=1 then max(last_mean) end last_weighted
  from summaries group by sid
 ), directory as (
  select * from selected left join study using(sid) left join scores using(sid) left join internal using(sid)
 ), ordered as (
  select d.*,row_number() over(order by
   case when asc_order then nullif(to_jsonb(d)->sort_key,'null'::jsonb) end asc nulls last,
   case when not asc_order then nullif(to_jsonb(d)->sort_key,'null'::jsonb) end desc nulls last,sid) rn
  from directory d
 )
 select jsonb_build_object('total',(select count(*) from selected),
 'students',coalesce((select jsonb_agg(to_jsonb(o)-'sid' order by rn) from ordered o where rn between page_no*10-9 and page_no*10),'[]'),
 'rows',coalesce((select jsonb_agg(x order by ts desc) from facts join selected using(sid) where service<>'가입'),'[]'))
 into out_data;
 return out_data;
end$$;
revoke all on function public.admin_academic_cohort(jsonb) from public,anon,authenticated;
grant execute on function public.admin_academic_cohort(jsonb) to authenticated;

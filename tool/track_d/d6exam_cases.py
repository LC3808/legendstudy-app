"""Synthetic boundary and arithmetic checks for the installed local D6 fixture."""
from d5_compare_cases import sql

print("""begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
  raise exception 'local only';
 end if;
end$$;""")
count = 0


def check(key, marks, points=None, **extra):
    global count
    count += 1
    rid = 'd6e-' + (key if key.startswith('adiga') else 'p28-'+key)
    if points is not None:
        extra['state'] = 'full'
    print(f"""do $$declare r jsonb; actual jsonb;
    begin
     select rule into strict r from app96_private.d6_rules where id='{rid}';
     actual:=app96_private.d6_result(r,{sql(marks)},null,null);
     if (actual @> {sql(dict(score=points, **extra))}) is not true then
      raise exception 'D6 exam #{count} {rid} %',actual;
     end if;
    end$$;""")


def omit(v, key):
    return {k:x for k,x in v.items() if k!=key}


std = dict(ko=120, math=130, inq1=60, inq2=70, english=2, history=1)
pct = dict(std, ko=90, math=80)
for campus, scores in [('seoul',[131.75,132.75]), ('sejong',[129,133,132.75])]:
    rid = 'adiga-2027-212-'+campus
    check(rid, std)
    check(rid, dict(std,stream=0))
    for i,score in enumerate(scores,1):
        check(rid, dict(std,stream=i),score)
        check(rid, omit(dict(std,stream=i),'inq2'))
    if campus=='sejong':
        check(rid, omit(dict(std,stream=1),'math'),129)
        check(rid, omit(dict(std,stream=2),'ko'),133)

for rid in ['572-6','572-7','572-8','573-3']:
    v = omit(std,'history')
    check(rid, v,710.5 if rid=='573-3' else 568.4)
    check(rid, omit(v,'english'))

for rid,score in [('555-5',582), ('505-6',405), ('490-5',622)]:
    check(rid, std,score)
    check(rid, omit(std,'history'))
for i,score in enumerate([607,622,614.5],1):
    check('knu-exam-1',dict(std,stream=i),score)
check('knu-exam-1',std)

for rid in ['565-3','564-8']:
    v = omit(pct,'history')
    check(rid,v)
    for i,score in enumerate([47.3,47.7,47.5,63.333333],1):
        check(rid,dict(v,stream=i),score)
        check(rid,dict(v,stream=i,g_ko=3,g_math=3,g_inq1=4,g_inq2=4),score,minimum={'status':'met'})
        check(rid,dict(v,stream=i,g_ko=3,g_math=3,g_inq1=4,g_inq2=4,english=4),
              [46.6,47,46.8,62.4][i-1],minimum={'status':'unmet'})

v = dict(std, max_ko=150,max_math=130,max_inq1=75,max_inq2=100)
check('579-9', v,873)
check('579-9', dict(v,history=5),868)
for field in ['ko','math','inq1','inq2']:
    check('579-9', omit(v,'max_'+field))
    check('579-9', dict(v,**{'max_'+field:v[field]-1}))

for i, score in enumerate([836,841,841,846,856,841,856],1):
    rid = 'dk-exam-'+str(i)
    check(rid,pct,score)
    check(rid,omit(pct,'inq2'))
    if i>=5:
        check(rid,dict(pct,inq1=70,inq2=60),score)

check('635-8',dict(english=2,history=4),parts=[
    dict(label='영어 감점',value=-2), dict(label='한국사 감점',value=-1)])
for n in [626,627]:
    for i in range(3,7):
        check(f'{n}-{i}',dict(english=2,history=5),parts=[dict(label='한국사 가산점',value=9.6)])
print("""do $$declare r jsonb;
 begin
 select rule into strict r from app96_private.d6_rules where id='d6e-p28-565-3';
 begin
 perform app96_private.d6_result(r,'{"ko":101}'::jsonb,null,null);
 raise exception 'percentile > 100 accepted';
 exception when raise_exception then
  if sqlerrm<>'D_RANGE' then raise; end if;
 end;
 end$$;""")
count += 1
print(f"select 'D6_EXAM {count} cases checked'; rollback;")

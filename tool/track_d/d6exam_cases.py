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
    rid = 'd6e-' + (key if key.startswith(('adiga','d4special','guide-','d3special','ewha-','knu-mobile')) else 'p28-'+key)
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
check('495-12',omit(pct,'history'),742.5,minimum={'status':'unknown'})
check('495-12',dict(pct,history=4),742.5,minimum={'status':'met'})
check('495-12',dict(pct,history=5),742.5,minimum={'status':'unmet'})
check('495-12',omit(pct,'inq2'))
check('ginue-low',omit(pct,'history'))
perfect=dict(ko=100,math=100,inq1=100,inq2=100,english=1,history=1)
for i,(start,points) in enumerate([(0,100),(2,99),(5,98),(8,97),(11,96),(14,95),(17,94),(20,92),(23,90)]):
    check('ginue-low',dict(perfect,history=i+1,absences=start,late_count=2),900,
          minimum={'status':'none'},parts=[dict(label='출결 반영 총점(1,000점 만점)',
                                               value=900+points-[0,0,0,0,2,4,6,8,10][i])])
check('495-12',dict(perfect,absences=1,late_count=3),900,
      parts=[dict(label='출결 반영 총점(1,000점 만점)',value=999)])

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
check('dk-exam-8',dict(english=2,history=1,inq2=88),parts=[
    dict(label='영어',value=135),dict(label='통합과학',value=176),dict(label='한국사 가산점',value=5)])
for key in ['support','access','rural']:
    rid='d4special-cj28-sat-'+key
    check(rid,omit(std,'history'),572)
    check(rid,omit(omit(std,'history'),'inq2'))

v=dict(std,inq1=100,inq2=100)
prefix='adiga-2027-14-'
check(prefix+'art',omit(v,'math'),427.4704)
for key in ['general','regional']:
    rid=prefix+key
    check(rid,dict(v,stream=1),723.588)
    check(rid,dict(v,stream=3,science_count=3),737.629)
    check(rid,dict(v,stream=3,science_count=1))
    check(rid,dict(v,stream=3,science_count=2),730.7056)
    check(rid,omit(dict(v,stream=1),'inq2'))
    grades=dict(v,g_ko=2,g_math=1,g_inq1=2,g_inq2=2,science_count=3)
    for stream,status in [(1,'unmet'),(2,'met')]:
        check(rid+'-med',dict(grades,stream=stream),593.4878,minimum={'status':status})
    check(rid+'-med',grades,minimum={'status':'unknown'})
for stream,n in [(2,721.4704),(4,737.629),(5,730.7056),(6,595.7056)]:
    check(prefix+'general',dict(v,stream=stream,science_count=3),n)

v=dict(v,max_ko=120,max_math=130,kind1=1,kind2=1)
check('guide-2027-ssu-hum',v,1006)
check('guide-2027-ssu-hum',dict(v,kind1=2,history=5),1001)
check('guide-2027-ssu-hum',dict(v,max_math=129))
check('guide-2027-ssu-hum',omit(v,'kind1'))
for i,n in enumerate([1000,1000,1015.1,1012.5],1):
    check('guide-2027-ssu-rest',dict(v,stream=i,kind1=2,kind2=2,math_type=2),n)
check('guide-2027-ssu-rest',dict(v,stream=3))

# The guide, PDF p31, uses illustrative converted values different from
# the final December table. Replace two cells in memory only for these checks.
for key,stream,ko,math,a,b,q1,q2,en,h,sci,n in [
    ('general',1,134,118,91,89,64.3460,63.5676,1,2,1,718.3920),
    ('general',5,128,132,94,97,65.6617,67.3627,2,5,3,733.3366),
    ('general-med',1,132,137,96,90,66.7647,63.9715,2,2,3,601.8201),
    ('general',4,127,129,92,87,64.7352,62.7941,3,4,2,716.7939)]:
    marks=dict(stream=stream,ko=ko,math=math,inq1=a,inq2=b,english=en,history=h,science_count=sci)
    count+=1
    print(f"""do $$declare r jsonb; actual jsonb;
    begin
      select rule into strict r from app96_private.d6_rules where id='d6e-{prefix}{key}';
      r:=jsonb_set(jsonb_set(r,array['lookup27','{a}'],'{q1}'),array['lookup27','{b}'],'{q2}');
      actual:=app96_private.d6_result(r,{sql(marks)},null,null);
      if (actual->>'score')::numeric is distinct from {n} then
        raise exception 'PNU guide {n} %', actual;
      end if;
    end$$;""")
gist='d3special-gist27-sat'
v=dict(ko=140,max_ko=140,math=150,max_math=150,g_math=1,english=1,history=1,
       subject1=5,subject2=6,science1=70,science2=75,g_inq1=3,g_inq2=3,
       sat=1,subjects_ok=1,discipline=1)
check(gist,v,505)
check(gist,dict(v,g_math=4),500)
check(gist,dict(v,g_inq1=4),500.112733)
check(gist,dict(v,subject1=1,subject2=2,science1=69,science2=70,g_inq1=2),486.711847)
check(gist,dict(v,subject1=1,subject2=2,science1=27,science2=32,g_inq1=2,g_inq2=2),415.113385)
check(gist,dict(v,science1=31,science2=24),421.134498)
for bad in [dict(subject1=0),dict(subject1=2),dict(science1=69),dict(science2=74),
            dict(science2=76),dict(subjects_ok=2),dict(sat=0),dict(discipline=2),dict(max_ko=139)]:
    check(gist,dict(v,**bad))
for k in v:
    check(gist,omit(v,k))

# Hanyang. Compute each composite independently at 1,000 and apply 90% once.
v=dict(ko=119,math=129,inq1=86,inq2=92,kind1=1,kind2=2,english=2,history=2)
for key,scores in [('hum',[821.8901,811.683605,820.60503,812.439834,813.393591]),
                   ('nat',[834.965245,823.699838,833.641957])]:
    rid='adiga-2027-203-'+key
    check(rid,v)
    for stream,score in enumerate(scores,1):
        check(rid,dict(v,stream=stream),score)
        check(rid,dict(v,stream=stream,inq1=92,inq2=86,kind1=2,kind2=1),score)
        top=dict(v,stream=stream,ko=139,math=139,english=1,history=1,inq1=100,inq2=100,kind1=2)
        ceiling=[902.25,906.75,900][stream-1] if key=='nat' else 900
        check(rid,top,ceiling,maximum=900,parts=[dict(label='영어',value=90)])
        check(rid,dict(top,kind1=1,kind2=1),900,maximum=900)
        first=5 if key=='nat' else 4
        check(rid,dict(top,history=first),round(ceiling-.09,2),maximum=900,
              parts=[dict(label='한국사',value=-.09)])
        check(rid,dict(top,history=first-1),ceiling,maximum=900)
        check(rid,dict(top,english=2),round(ceiling-(1.8 if key=='nat' else 3.6),2),maximum=900,
              parts=[dict(label='영어',value=88.2 if key=='nat' else 86.4)])
# Ewha, official worked examples pages 2–6. Table entries are from the
# December 14 notice, including separate social and science denominators.
ew='adiga-2027-163-'
check(ew+'hum',v,924.03742)
check(ew+'nat',dict(v,kind1=2),939.92848)
check('ewha-nursing',v,933.88721)
check('ewha-pharmacy',v,926.92807)
art=dict(omit(v,'history'),sitting=1)
check(ew+'art',art,557.59570)
check(ew+'art',dict(omit(art,'ko'),sitting=4,english=10),552.59570)
check(ew+'art',dict(art,sitting=0))
check(ew+'art',omit(art,'english'))
check(ew+'hum',dict(v,ko=140))
check(ew+'nat',dict(v,kind2=0))
check(ew+'hum',omit(v,'inq2'))

w=dict(omit(omit(v,'kind1'),'kind2'),max_ko=139,max_math=139)
check('adiga-2027-192-a',w,920.831)
check('adiga-2027-192-b',dict(w,stream=1),917.73385)
check('adiga-2027-192-b',dict(w,stream=2),925.91205)
check('adiga-2027-192-b',w)
check('adiga-2027-192-a',dict(w,max_math=127))

for i,score in enumerate([673.725,683.997,676.85,680.872],1):
    check('adiga-2027-5-general',dict(v,stream=i),score)
check('knu-mobile',v)
check('knu-mobile',dict(v,kind1=2,g_math=1,g_inq1=2,g_inq2=3),679.975,minimum={'status':'met'})
check('knu-mobile',dict(v,kind1=2,g_math=1,g_inq1=3,g_inq2=3),679.975,minimum={'status':'unmet'})
for group,scores in enumerate([[669.331,666.198,671.756],[676.121,671.855,678.496]],1):
    for i,score in enumerate(scores,1):
        check('guide-2027-cau-general',dict(v,stream=i,group27=group),score)
check('guide-2027-cau-art',dict(v,stream=1),594.961)
check('guide-2027-cau-art',dict(v,stream=2),664.281)
check('guide-2027-cau-general',dict(v,stream=2))
check('guide-2027-cau-general',dict(v,group27=1))
for days,mark in [(4,100),(5,99.5),(9,99.5),(10,99)]:
    check('guide-2027-cau-general',dict(v,stream=2,group27=2,attendance27=1,absences=days),671.855,
          parts=[dict(label='출결(수능과 별도)',value=mark)])

# CAU PDF p56 examples are explicitly illustrative. Isolate mock conversion values.
for stream,group,score in [(3,1,711.194),(2,2,701.523)]:
    count+=1
    marks=dict(ko=134,math=136,english=2,history=5,inq1=96,inq2=99,kind1=2,kind2=2,stream=stream,group27=group)
    print(f"""do $$declare r jsonb; actual jsonb;
    begin
      select rule into strict r from app96_private.d6_rules where id='d6e-guide-2027-cau-general';
      r:=jsonb_set(jsonb_set(r,array['lookup27','{group-1}','96'],'65.34'),array['lookup27','{group-1}','99'],'67.24');
      actual:=app96_private.d6_result(r,{sql(marks)},null,null);
      if (actual->>'score')::numeric is distinct from {score} then
        raise exception 'CAU guide {score} %', actual;
      end if;
    end$$;""")
print(f"select 'D6_EXAM {count} cases checked'; rollback;")

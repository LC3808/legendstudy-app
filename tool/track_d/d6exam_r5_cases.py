"""R5 only. Emit checks for the isolated installed candidate, without writes."""
from d5_compare_cases import sql

print("""begin read only;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
  raise exception 'local only';
 end if;
end$$;""")
count=0


def check(key,marks,score=None,example=False):
    global count
    count+=1
    # Sogang p35 expressly uses illustrative scores. Patch a PL/pgSQL copy only.
    substitute="""r:=jsonb_set(jsonb_set(r,'{lookup27,0,93}','64.3'),'{lookup27,0,98}','67.4');""" if example else ''
    expected={'score':score}
    if score is not None:
        expected['state']='full'
    if example:
        expected['parts']=[dict(label='A형',value=504.82),dict(label='B형',value=503.42)]
    print(f"""do $$declare r jsonb; actual jsonb;
    begin
     select rule into strict r from app96_private.d6_rules where id='d6e-adiga-2027-{key}';
     {substitute}
     actual:=app96_private.d6_result(r,{sql(marks)},null,null);
     if (actual @> {sql(expected)}) is not true then
      raise exception 'D6 R5 exam #{count} {key} %',actual;
     end if;
    end$$;""")


v=dict(ko=128,math=135,english=2,history=3,inq1=100,inq2=100)
sg='120-general'
check(sg,v)
example=dict(v,stream=1,inq1=93,inq2=98)
check(sg,example,504.82,example=True)
check(sg,example,509.54)
for i,score in enumerate([510.4,511.6,509.8],1):
    check(sg,dict(v,stream=i),score)
    check(sg,dict(v,stream=i,ko=135,math=128,history=9),score-2.5)

ku='52-general'
k=dict(v,history=6)
check(ku,k)
for i,score in enumerate([693.71,697.21,697.21,443.414],1):
    check(ku,dict(k,stream=i),score)
math_only=dict(ko=128,math=135,english=2,history=6)
inq_only={key:value for key,value in k.items() if key!='math'}
check(ku,dict(math_only,stream=4))
check(ku,dict(math_only,stream=5),440.3)
check(ku,dict(inq_only,stream=4))
check(ku,dict(inq_only,stream=6),443.414)

perfect=dict(v,ko=139,math=139,english=1)
for program,kind,score in [('hum1',1,1004.5),('hum2',1,1006),('nat',2,1006)]:
    rid='40-'+program
    check(rid,dict(perfect,kind1=kind,kind2=kind),score)
    check(rid,dict(perfect,kind1=1,kind2=2),1000)
    check(rid,dict(perfect,kind1=2,kind2=1,history=9),990)
    check(rid,dict(perfect,kind1=kind))
check('40-sport',dict(ko=139,math=139,english=1,history=1),500)
check('40-sport',dict(ko=139,math=139,english=2,history=5),494)
print(f"select 'D6_R5_EXAM {count} cases checked'; rollback;")

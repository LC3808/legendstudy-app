from pathlib import Path
import json,collections
D=Path(__file__).resolve().parent
def read(p):return json.loads(Path(p).read_text())
def ident(r):return tuple(r[k] for k in ('year','g','m','subject'))
def encode(obj):return json.dumps(obj,ensure_ascii=False,separators=(',',':'))
rows=read(D/'prepared.json')
current={x['id']:x['evidence_tier'] for x in read(D/'pol.json')}
for x in read(D/'refs.json'):current.setdefault(x['k'],'reference')
data={}
for name in ['absolute','curves','supplement']:
    f=D/'cuts'/(name+'.json')
    if f.exists():
        for v in read(f):
            data.setdefault(ident(v),v)
papers=[]
curves=[]
for r in rows:
    k=r['key'] or r['new_key']
    if not r['key']:
        y,g,m=ident(r)[:3]
        month={(2022,8):9,(2023,5):4,(2023,12):11}.get((y,m),m)
        papers.append({**r,'month':month,'paper_id':r['paperId']})
    v=data.get(ident(r))
    if k not in current and v:
        lo,hi=v['lower_bounds'],v['upper_bounds']
        assert len(lo)==len(hi)==8 and lo==sorted(lo,reverse=True) and hi==sorted(hi,reverse=True)
        curves.append(dict(k=k,tier=v.get('evidence_tier','A'),lo=lo,hi=hi,method=v.get('method_version','ebsi-fixed-absolute-v1'),source=v['source']))
assert len(papers)==765 and len(set(p['sid']for p in papers))==765
assert len({x['k']for x in curves})==len(curves)
sql=(D/'install.sql').read_text().replace('PAPERS',encode(papers)).replace('CURVES',encode(curves))
Path('dry.sql').write_text(sql+'rollback;\n')
Path('apply.sql').write_text(sql+'commit;\n')
print(len(sql.encode()),len(curves),collections.Counter(c['tier']for c in curves))
# Separate follow-up. A documented zero threshold must remain zero.
zeros={ident(x):x for x in read(D/'cuts/zero.json')}
extra=[]
for r in rows:
    k=r['key'] or r.get('new_key')
    if k in current or ident(r) in data or ident(r) not in zeros:continue
    v=zeros[ident(r)]
    assert v['lower_bounds']==v['upper_bounds'] and len(v['lower_bounds'])==8 and v['lower_bounds'][-1]==0
    extra.append(dict(k=k,tier='C',lo=v['lower_bounds'],hi=v['upper_bounds'],method=v['method_version'],source=v['source']))
assert len(extra)==3
follow='begin;\n'+sql[sql.index('create temp table curves'):sql.index('do $$begin')].replace(encode(curves),encode(extra))
follow+=sql[sql.index('insert into mock_grade_policies'):sql.index('update answer_key_versions')]
Path('zero.sql').write_text(follow+"""
do $$begin if (select count(*) from curves c join mock_grade_policies p on p.answer_key_version_id=c.k and p.is_current and p.lower_bounds[8]=0)<>3 then raise exception 'zero threshold mismatch';end if;end$$;
select count(*) additions from curves;
commit;
""")
withdraw="""begin;
update mock_grade_policies set is_current=false,status='withdrawn' where id in (%s);
update answer_key_versions set is_current=false,status='withdrawn' where id in (%s);
commit;
"""
Path('withdraw.sql').write_text(withdraw%(','.join("md5('six-year/"+v['k']+"')::uuid" for v in curves+extra),','.join("'"+p['new_key']+"'" for p in papers)))

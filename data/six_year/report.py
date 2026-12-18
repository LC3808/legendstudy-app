"""Reconcile one EBSi subject occurrence to one live common/odd key."""
import csv,json,collections
from pathlib import Path
D=Path(__file__).resolve().parent
def read(name):return json.loads((D/name).read_text())
rows=read('prepared.json')
live={x['k']:x for x in read('final.json') if '짝수형' not in x['variant']}
assert len(live)==len(rows)==1913
assert set(live)=={r['key'] or r['new_key'] for r in rows}
def identity(r):return r['year'],r['g'],r['m'],r['subject']
gaps={identity(v):v for v in read('cuts/gaps.json')}
output=[]
for r in rows:
    k=r['key'] or r['new_key']
    v=live[k]
    assert v['sid']==r['sid'] and v['variant']==r['variant']
    y,g,m,name=identity(r)
    month={(2022,8):9,(2023,5):4,(2023,12):11}.get((y,m),m)
    exam='수능' if g==3 and month==11 else '모의평가' if g==3 and month in (6,9) else '학력평가'
    elective=g==3 and r['area'] in ('국어','수학')
    basis=v['tier'] or ('기존 등급표' if v['bound'] else '')
    reason=''
    if not basis:
        vals=gaps.get(identity(r),{}).get('values',[])
        reason='원점수 경계 불완전'+(' ('+','.join(vals)+')' if vals else '')
    output.append(dict(시행연도=y,학년=g,시행월=m,회차월=month,시험=exam,수능학년도=y+1 if exam=='수능' else '',
        영역=r['area'],과목=r['area'] if elective else name,선택과목=name if elective else '',
        유형=v['variant'],문항수=v['n'],만점=v['points'],채점=1,등급=int(bool(basis)),근거=basis,미완료사유=reason,
        시험ID=r['eid'],과목ID=r['sid'],채점키=k,EBS시험=r['irecord'],EBS과목=r['paperId']))
def save(name,items):
    with (D/name).open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(items[0]),lineterminator='\n')
        w.writeheader()
        w.writerows(items)
output.sort(key=lambda r:(r['시행연도'],r['학년'],r['회차월'],r['과목'],r['선택과목']))
save('coverage.csv',output)
def stats(items):
    return dict(시험=len({r['시험ID'] for r in items}),과목=len({(r['시험ID'],r['과목'])for r in items}),
        국수선택=sum(bool(r['선택과목']) for r in items),채점=len(items),등급=sum(r['등급'] for r in items),
        미완료=sum(1-r['등급'] for r in items))
summary=[]
for y in range(2021,2027):
    year=[r for r in output if r['시행연도']==y]
    print(y,stats(year))
    for g in (1,2,3):
        grade=[r for r in year if r['학년']==g]
        for m in sorted({r['회차월'] for r in grade}):
            exam=[r for r in grade if r['회차월']==m]
            summary.append(dict(시행연도=y,학년=g,회차월=m,시험명=exam[0]['시험'],**stats(exam)))
assert len(summary)==90
save('exams.csv',summary)
print(stats(output))

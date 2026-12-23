"""Join six_year/coverage.csv with read-only policy and reference exports by key.

Live export columns: id,paper_variant,certainty,evidence_tier (current policies).
Reference columns: id,official,n (same bool_and rule as manual score RPC).
"""
import csv
import sys
from pathlib import Path
from collections import Counter
from verify import ROOT, build, index


def rows(path):
    with Path(path).open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))


def combine(six,live,refs):
    policies={r['id']:r for r in rows(live)}
    bindings={r['id']:r for r in rows(refs) if r['n']=='8'}
    new,audit=build()
    keys={x['paper_id']:x['k'] for x in new}
    for y,g,code,name,pid,sid,cross,scoring,grade,date,title,form,answers,points,total,live_count,gap in audit:
        yield [y,g,code,title,name,form,pid,answers,points,total,keys.get(pid,''),scoring,grade,live_count,gap]
    seen=set()
    for r in rows(six):
        key=r['채점키']
        tier=policies[key]['evidence_tier']
        if key in seen or r['채점']!='1' or r['등급']!='1' or '짝수형' in policies[key]['paper_variant']:
            raise ValueError(key)
        seen.add(key)
        if tier=='NULL':
            confirmed=bindings[key]['official']=='true'
        elif tier in ('A','B','C','D'):
            confirmed=tier in ('A','B')
        else:
            raise ValueError(tier)
        yield [r['시행연도'],r['학년'],r['EBS시험'] or r['시험ID'],r['시험'],
               r['과목'],policies[key]['paper_variant'],r['EBS과목'],r['문항수'],r['문항수'],r['만점'],
               key,'live','confirmed' if confirmed else 'estimated',1,'']
    assert len(seen)==1913


if __name__=='__main__':
    data=sorted(combine(*sys.argv[1:]))
    with (ROOT/'coverage.csv').open('w',newline='') as f:
        w=csv.writer(f,lineterminator='\n')
        w.writerow('year grade exam title subject variant paper_id answers points maximum key scoring cutoff live grade_gap'.split())
        w.writerows(data)
    with (ROOT/'totals.csv').open('w',newline='') as f:
        w=csv.writer(f,lineterminator='\n')
        w.writerow('year grade exam exams target answers points verified scoring confirmed estimated raw_only held live'.split())
        for n in range(4):
            for group,batch in index(data,lambda r:tuple(r[:n])).items():
                good=[r for r in batch if r[11] in ('candidate','live')]
                c=Counter(r[12] for r in good)
                row=[*group,*(['all']*(3-n)),len({(r[0],r[1],r[2]) for r in batch}),len(batch),
                     sum(int(r[7])>0 for r in batch),sum(int(r[8])>0 for r in batch),len(good),len(good),
                     c['confirmed'],c['estimated'],c['unavailable'],len(batch)-len(good),sum(r[13] for r in good)]
                w.writerow(row)
                if n<2:print(*row)

"""Extract EBSi raw estimates only. Usage: python parse.py CACHE scope.json."""
from collect import cache,base
from pathlib import Path
from bs4 import BeautifulSoup
import sys,json,hashlib,collections

aliases={
    '기초베트남어Ⅰ':'베트남어Ⅰ','사회탐구':'통합사회','과학탐구':'통합과학','물리Ⅰ':'물리학Ⅰ','물리Ⅱ':'물리학Ⅱ',
    '생활과 윤리':'생활과윤리','윤리와 사상':'윤리와사상','화법과작문':'화법과 작문',
    '언어와매체':'언어와 매체','확률과통계':'확률과 통계'
}
absolute={'영어','한국사','한문','한문Ⅰ','기초베트남어Ⅰ','독일어Ⅰ','러시아어Ⅰ','프랑스어Ⅰ','스페인어Ⅰ','중국어Ⅰ','일본어Ⅰ','아랍어Ⅰ'}
scope={(x['year'],x['g'],x['m'],x['subject']) for x in json.loads(Path(sys.argv[2]).read_text())}
out=[]
fixed=[]
gaps=[]
zero=[]
for tabfile in sorted(cache.glob('20??-?-*.json')):
    y,g,m=map(int,tabfile.stem.split('-'))
    for tab in json.loads(tabfile.read_text())['result']:
        raw=(cache/f"{tabfile.stem}-{tab['ord']}.html").read_bytes()
        url=base+f"List.ajax?year={y+1}&stdntGrd={g}&month={m:02}&subjCd={tab['code']}"
        for part in raw.decode().split('<h3>')[1:]:
            title,html=part.split('</h3>',1)

            table=BeautifulSoup(html.replace('</div>',''),'html.parser').table
            heads=[i.get_text(strip=True) for i in table.select('thead th')]
            assert heads[:4]==['등급','원점수','표준점수','백분위'],heads
            names=heads[4:] or [title]
            assert int(table.select('thead th')[1].get('colspan',1))==len(names)
            rows=[[x.get_text(strip=True) for x in tr.select('td')] for tr in table.select('tbody tr')]
            grades=[r for r in rows if r and r[0] in list('12345678')]
            for i,name in enumerate(names):
                subject=aliases.get(name,name)
                key=(y,g,m,subject)
                if key not in scope and ((y,m) in [(2022,9),(2023,4)] or (g<3 and (y,m)==(2023,11))):
                    key=(y,g,8 if y==2022 else (12 if m==11 else 5),subject)
                if key not in scope and subject=='한문':
                    subject='한문Ⅰ'
                    key=(*key[:3],subject)
                if key not in scope:
                    print('outside',key)
                    continue
                src=dict(name='EBSi 역대 등급컷 원점수 참고',url=url,sha256=hashlib.sha256(raw).hexdigest(),
                         original_publisher='EBSi',score_kind='raw_estimate',title=title,column=name,reviewed_on='2026-12-18')
                record=dict(year=y,g=g,m=key[2],subject=subject,source=src)
                vals=[r[i+1] for r in grades if len(r)==len(names)+3]
                if [r[0] for r in grades]!=list('12345678') or len(vals)!=8 or not all(v.isdigit() for v in vals):
                    gaps.append(dict(**record,values=vals))
                    continue
                bounds=list(map(int,vals))
                if bounds[-1]==0 and sorted(set(bounds),reverse=True)==bounds:
                    # These papers explicitly list 0 as the grade 8 raw bound.
                    # Never substitute zero for missing values or a dash.
                    assert not any(r[0]=='9' and r[1]!='-' for r in rows if r)
                    zero.append(dict(**record,evidence_tier='C',method_version='ebsi-exact-raw-v1',lower_bounds=bounds,upper_bounds=bounds))
                    continue
                if sorted(set(bounds),reverse=True)!=bounds:
                    gaps.append(dict(**record,values=vals))
                    continue
                assert bounds[0]<=(100 if title in ['국어','수학','영어'] else 50)
                if title in absolute:
                    src['score_kind']='absolute_reference'
                    fixed.append(dict(**record,lower_bounds=bounds,upper_bounds=bounds))
                    continue
                out.append(dict(**record,evidence_tier='C',method_version='ebsi-exact-raw-v1',lower_bounds=bounds,upper_bounds=bounds))

keys={(r['year'],r['g'],r['m'],r['subject']) for r in out+fixed+gaps+zero}
assert len(keys)==len(out)+len(fixed)+len(gaps)+len(zero)
assert keys=={k for k in scope if k[0]<2024 or (k[1]==3 and k[2] in (6,9,11))}
for row in fixed:
    start,step={'영어':(90,10),'한국사':(40,5)}.get(row['subject'],(45,5))
    assert row['lower_bounds']==[start-i*step for i in range(8)]
for name,rows in [('curves',out),('gaps',gaps),('absolute',fixed),('zero',zero)]:
    Path(__file__).with_name(name+'.json').write_text('[\n'+',\n'.join(json.dumps(r,ensure_ascii=False) for r in rows)+'\n]\n')
    print(name,len(rows),collections.Counter(x['year'] for x in rows))

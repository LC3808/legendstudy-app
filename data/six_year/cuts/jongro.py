"""Collect exact elective estimates, based on build_app90_external_cutoffs."""
from collect import cache
from bs4 import BeautifulSoup
import json,re,hashlib,subprocess,time
from pathlib import Path

dates='20210325 20210414 20210603 20210707 20210901 20211012 20211118 20220324 20220413 20220609 20220706 20220831 20221012 20221117 20230323 20230510 20230601 20230711 20230906 20231012 20231116 20241015 20250903 20251014 20261020'.split()
rows=[]
for d in dates:
    file=cache/f'jongro-{d}.htm'
    url=f'https://www.jongro.co.kr/service/examResult/ex{d}/go3_resultCut.asp'
    if not file.exists():
        data=subprocess.check_output(['curl','-Ls','-A','Mozilla/5.0','--max-time','20',url])
        time.sleep(.2)
        if not data:
            print(d,'empty',flush=True)
            continue
        file.write_bytes(data)
    raw=file.read_bytes()
    soup=BeautifulSoup(raw.decode('cp949',errors='replace'),'html.parser')
    for tag in soup.select('a[href^="#tabCon"]'):
        if not tag.img: continue
        alt=tag.img.get('alt','')
        key=tag['href'][1:]
        target=soup.find(id=key)
        if not target or not target.table: continue
        table=target.table
        if [i.get('alt') for i in table.select('thead img')]!=['등급','원점수','표준점수','백분위']: continue
        grades=[]
        for tr in table.select('tbody tr'):
            if not tr.img: continue
            match=re.fullmatch('([1-8])등급',tr.img.get('alt',''))
            cells=[td.get_text(strip=True) for td in tr.select('td')]
            if match and len(cells)==3 and cells[0].isdigit():
                grades.append((int(match[1]),int(cells[0])))
        if [g for g,_ in grades]!=list(range(1,9)): continue
        bounds=[b for _,b in grades]
        if sorted(set(bounds),reverse=True)!=bounds or bounds[-1]<=0: continue
        src=dict(name='종로학원 원점수 참고',url=url,sha256=hashlib.sha256(raw).hexdigest(),original_publisher='종로학원',score_kind='raw_estimate',title=alt,table_id=key,reviewed_on='2026-12-18')
        rows.append(dict(year=int(d[:4]),g=3,m=int(d[4:6]),subject=alt,source=src,evidence_tier='C',method_version='jongro-exact-raw-v1',lower_bounds=bounds,upper_bounds=bounds))
    print(d,len(rows),flush=True)
(cache/'jongro.json').write_text(json.dumps(rows,ensure_ascii=False))
def identity(r):
    return r['year'],r['g'],r['m'],r['subject']

gaps=set(map(identity,json.loads(Path(__file__).with_name('gaps.json').read_text())))
gaps.update([(2025,3,10,'지구과학Ⅱ'),(2026,3,10,'세계사'),(2026,3,10,'정치와 법'),(2026,3,10,'물리학Ⅱ'),(2026,3,10,'지구과학Ⅱ')])
extra=[]
for row in rows:
    title=row['subject'].strip()
    if not re.fullmatch('tabCon[0-9]{2}_[0-9]{2}',row['source']['table_id']): continue
    if title.startswith(('국어(','수학(')):
        title=title[3:-1]
    title=title.replace('정치와법','정치와 법').replace('사회문화','사회·문화').replace('생물','생명과학').replace('1','Ⅰ').replace('2','Ⅱ')
    row['subject']=title
    if identity(row) in gaps:
        assert row['lower_bounds'][0]<=(100 if row['source']['title'].startswith(('국어(','수학(')) else 50)
        extra.append(row)
assert sum(1 for row in extra if row['year']<2024 and row['subject'] in {'기하','확률과 통계','미적분','화법과 작문','언어와 매체'})==105
assert len(extra)==len(set(map(identity,extra)))
Path(__file__).with_name('supplement.json').write_text('[\n'+',\n'.join(json.dumps(r,ensure_ascii=False) for r in extra)+'\n]\n')
print('extra',len(extra))

"""Offline evidence only. Use the six_year fetch.py inventory and NoteList cache.
No normalization to modern subjects, no inference of variant or scoring readiness.
"""
import csv, json, hashlib, re, sys
from collections import Counter
from decimal import Decimal
from pathlib import Path
from urllib.parse import urlencode


base = 'https://www.ebsi.co.kr/ebs/xip/xipa/retrieve'
root = Path(__file__).parent

def cells(row, tag):
    return [re.sub('<[^>]+>', '', s).strip() for s in
            re.findall(f'<{tag}[^>]*>(.*?)</{tag}>', row, re.S)]

def questions(body):
    if not ('배점' in body and '정답' in body):
        return []
    pairs = []
    for tr in re.findall('<tr[^>]*>(.*?)</tr>',body.split('<tbody>')[-1],re.S):
        fields = cells(tr,'td')
        if len(fields)<3:
            return []
        n,p,a = fields[:3]
        if (n != str(len(pairs)+1) or not re.fullmatch(r'\d+(?:\.\d+)?',p)
                or Decimal(p)<=0 or not (re.fullmatch(r'\d+(?:,\d+)*',a) or a=='모두정답')):
            return []
        pairs.append((a,p))
    return pairs

def cuts(raw):
    for part in re.sub('<!--.*?-->','',raw,flags=re.S).split('<h3>')[1:]:
        title,table = part.split('</h3>',1)
        heads = cells(table.split('</thead>')[0],'th')
        if heads[:4]!=['등급','원점수','표준점수','백분위']:
            continue
        names = heads[4:] or [title.strip()]
        by_grade = {}
        for row in re.findall('<tr[^>]*>(.*?)</tr>',table.split('</tbody>')[0],re.S):
            t = cells(row,'td')
            if len(t)==len(names)+3 and t[0] in list('12345678'):
                by_grade[t[0]]=t[1:1+len(names)]
        if len(by_grade)!=8:
            continue
        for i,name in enumerate(names):
            v=[by_grade[k][i] for k in '12345678']
            if all(x.isdecimal() for x in v) and all(int(a)>int(b)>0 for a,b in zip(v,v[1:])):
                yield name,v

def export(name,header,rows):
    with (root/name).open('w',newline='') as f:
        writer=csv.writer(f,lineterminator='\n')
        writer.writerow(header.split())
        writer.writerows(rows)

def archive(folder='past', filename='legacy.csv'):
    rows=[]
    for p in sorted((cache/folder).iterdir()):
        b=p.read_bytes()
        s=b.decode()
        h=re.search('<h1>([^<]+)',s)[1].strip()
        if not re.match(r'20[0-9]{2}학년도 (수능|[69]월 모의평가)',h):
            continue
        year,m,d=map(int,re.search(r'(\d{4})년 (\d+)월 (\d+)일 시행',s).groups())
        assert year+1==int(h[:4])
        table=s.split('<table class="pg-ans">')[1].split('</table>')[0]
        entries=[cells(t,'td') for t in re.findall('<tr>(.*?)</tr>',table,re.S)[1:]]
        answers=[]; points=[]
        for i,row in enumerate(entries,1):
            if len(row)<3 or row[0]!=str(i):
                answers=[]; points=[]
                break
            answers.append(row[1])
            points.append(row[2].rstrip('점'))
        good=all(re.fullmatch(r'\d+(?:[.]\d+)?',v) and Decimal(v)>0 for v in points)
        rows.append([year,year+1,3,f'{year}-{m:02}-{d:02}',h,len(entries),
            ' '.join(answers) if all(re.fullmatch(r'[①②③④⑤0-9.,/]+',v) for v in answers) else '',
            ' '.join(points) if good else '',sum(map(Decimal,points)) if points and good else '',
            'UNKNOWN',hashlib.sha256(b).hexdigest(),'https://koreancsat.com/exam/'+p.name+'/'])
    export(filename,'year academic_year target_grade source_date title table_rows answers points points_sum variant sha256 url',rows)
    return rows

def main():
    older=archive()
    papers=[]
    for year in range(2020,1999,-1):
        for g in range(1,4):
            for r in json.loads((cache/f'{year}-{g}.json').read_text()):
                assert (year,g)==(r['year'],r['g'])
                code,pid=r['irecord'],r['paperId']
                url=base+'WrongAnswerNoteList.ajax?'+urlencode(dict(irecord=code,paperId=pid,isCorrect=''))
                b=(cache/hashlib.sha256(url.encode()).hexdigest()).read_bytes()
                pairs=questions(b.decode())
                papers.append([year,g,r['m'],code,pid,r['area'],r['subject'],len(pairs),
                    sum(Decimal(p) for a,p in pairs) if pairs else '',
                    ' '.join(a for a,p in pairs),' '.join(p for a,p in pairs),
                    hashlib.sha256(b).hexdigest(),url])
    assert len(papers)==len({r[4] for r in papers})
    export('papers.csv','year grade month ebsi_record paper_id area subject parsed_count points_sum answers points sha256 url',papers)
    estimates=[]
    for p in sorted((cache/'cuts').glob('*.json')):
        y,g,m=map(int,p.stem.split('-'))
        for tab in json.loads(p.read_text())['result']:
            file=p.with_name(f"{p.stem}-{tab['ord']}.html")
            if not file.exists():
                continue
            b=file.read_bytes()
            url=base+f"PastGrdCutList.ajax?year={y+1}&stdntGrd={g}&month={m:02}&subjCd="+tab['code']
            for name,v in cuts(b.decode()):
                estimates.append([y,g,m,name,*v,hashlib.sha256(b).hexdigest(),url])
    export('raw_candidates.csv','year grade query_month label raw1 raw2 raw3 raw4 raw5 raw6 raw7 raw8 sha256 url',estimates)
    registry=list(csv.DictReader((root/'registry.csv').open()))
    summary=[]
    for y in range(2000,2021):
        for g in range(1,4):
            reg=[r for r in registry if int(r['year'])==y and int(r['grade_level'])==g]
            prs=[r for r in papers if r[:2]==[y,g]]
            hist=[r for r in older if r[0]==y and r[2]==g]
            summary.append([y,g,len({r[3] for r in hist}),len(hist),sum(bool(r[6]) for r in hist),sum(bool(r[7]) for r in hist),len({r['content_item_id'] for r in reg}),len(reg),len({r[3] for r in prs}),len(prs),
                sum(bool(r[9]) for r in prs),sum(bool(r[10]) for r in prs),sum(r[:2]==[y,g] for r in estimates),
                sum(int(r['current_keys']) for r in reg),sum(int(r['grade_keys']) for r in reg),'UNKNOWN'])
    export('summary.csv','year grade legacy_exams legacy_papers legacy_answers legacy_points registry_exams registry_subjects ebsi_exams ebsi_papers answers_parsed points_parsed raw_candidates current_keys current_cutoffs actual_denominator',summary)
    print(len(papers),Counter(r[8] for r in papers),len(estimates))

if __name__=='__main__':
    cache = Path(sys.argv[1])
    main()

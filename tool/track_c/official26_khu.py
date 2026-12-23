"""New KHU 2026 scopes only. Run with private directory containing khu.pdf.
No downloads or writes to the serving DB. Requires pdfplumber 0.11.11.
"""
from hashlib import sha256
from pathlib import Path
import json
import os
import sys

import pdfplumber
from outcomes_2026 import Batch, check, number, ratio, encode

ROOT = Path(__file__).resolve().parents[2]
UID = 'b401cc24-dd17-575e-8ac6-0fd8c9c8405d'
SHA = '6a5226774a481cbc632422074fd60811de9ac2a7fee77033dcaa6919dea2bac0'
SOURCE = dict(name='경희대학교', university_id=UID, sha256=SHA,
              url='https://iphak.khu.ac.kr/file/download.do?ofn=2026%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%ED%86%B5%EA%B3%84%EC%9E%90%EB%A3%8C_%ED%99%88%ED%8E%98%EC%9D%B4%EC%A7%80%EA%B3%B5%EC%A7%80%EC%9A%A9.pdf&sfn=20260513054627045_2026%ED%95%99%EB%85%84%EB%8F%84+%EC%9E%85%ED%95%99%EC%A0%84%ED%98%95+%ED%86%B5%EA%B3%84%EC%9E%90%EB%A3%8C_%ED%99%88%ED%8E%98%EC%9D%B4%EC%A7%80%EA%B3%B5%EC%A7%80%EC%9A%A9.pdf', posted='2026-05-13',
              source_title='2026학년도 입학전형 통계자료', pdf_pages=[4,5,6,26,27,28,29])
COMMON = ['모집인원','지원인원','경쟁률','충원예비번호','충원비율']
REFERENCE = ['경쟁률','충원예비번호','충원비율']
CUT = ['환산점수50%컷','환산점수70%컷','환산만점']


def pages(pdf):
    with pdfplumber.open(pdf) as doc:
        for n in SOURCE['pdf_pages']:
            p = doc.pages[n-1]
            filtered = p.filter(lambda o: 'fontname' not in o or 'SourceHanSansKR' in o['fontname'])
            text = filtered.extract_text(x_tolerance=1)
            yield n, text, p.extract_tables()[:2] if n >= 26 else []
            p.close()


def pairs(n, text, tables):
    check('2026 2025 2026 2025' in text and '최종등록자' in text, n)
    if n < 26:
        check('학생부교과 [지역균형전형]' in text and '합격자' in text, n)
        for line in text.splitlines()[15:]:
            # Split 2025 business/accounting comparators cannot map to the merged unit.
            if line.startswith(('경영 ', '회계 ')):
                continue
            a = line.split()
            j = next(k for k,x in enumerate(a) if x.isdigit())
            unit = ' '.join(a[:j])
            check(a[:j] == a[-6-j:-6], (n, unit))
            left = a[j:-6-j]
            if unit == '경영회계계열':
                left = left[:3]+[None]+left[3:5]+[None,None]+left[5:]
            check(len(left)==11, (n, unit))
            yield unit, left, a[-6:]
    else:
        a,b = tables
        check(len(a)==len(b) and a[1][4] == '2025' and a[1][7]=='2025' and
              b[0][5]=='최종등록자 상위 80% 평균', n)
        for x,y in zip(a[3:], b[3:]):
            check(x[0] == y[0] and len(x)==15 and len(y)==10, n)
            yield x[0].replace('\n',' '), x[1:], y[1:]


def extract(inputs):
    rows=[]
    for n,text,tables in inputs:
        early = n < 26
        phase = '수시' if early else '정시'
        track = '학생부교과[지역균형전형]' if early else ('가군 수능위주' if n<28 else '나군 수능위주')
        if not early:
            check('「'+track[0]+'」군 - 수능위주' in text,n)
        data = list(pairs(n,text,tables))
        check(len(data)=={4:26,5:26,6:27,26:23,27:23,28:18,29:17}[n], n)
        for idx,(unit,x,y) in enumerate(data,1):
            batch,prior=Batch(SOURCE),Batch(SOURCE)
            key=(track,unit,'모집단위')
            def put(table, cols, fields, pop=None, target=batch):
                vals=[(x if table==1 else y)[c-1] for c in cols]
                target.add(*key, (n,table,idx,cols),fields,vals,pop)
            put(1,[1,2,3,5,6],COMMON)
            ratio(number(x[4])*100,number(x[0]),number(x[5]))
            if unit != '경영회계계열':
                put(1,[4,7,8],REFERENCE,target=prior)
            put(2,[1,2,3],CUT,'최종등록자')
            check(number(y[2]) >= number(y[0]) >= number(y[1]),(n,idx))
            if early:
                put(1,[9,10,11],['수능최저충족인원','수능최저충족률','실질경쟁률'],'지원자 중 수능최저 충족')
                ratio(number(x[8])*100,number(x[1]),number(x[9]))
                ratio(number(x[8]),number(x[0]),number(x[10]))
                put(2,[4,5],['학생부등급50%컷','학생부등급70%컷'],'최종등록자')
                put(2,[6],['학생부등급평균'],'합격자')
            else:
                put(1,[9,10,11,12,13,14],['확률과통계응시비율','미적분응시비율','기하응시비율',
                    '사탐응시비율','과탐응시비율','사탐과탐혼합응시비율'],'최종등록자 전체')
                put(2,[4],['국수탐평균백분위70%컷'],'최종등록자')
                put(2,[5,6,7,8,9],['국어백분위평균','수학백분위평균','탐구백분위평균',
                    '국수탐백분위평균','영어등급평균'],'최종등록자 상위80%')
            gid=sha256(encode([UID,2026,phase,*key]).encode()).hexdigest()
            refs=prior.rows.get(key,{}).get('metrics',[])
            rows.append(dict(group_id=gid,university_id=UID,year=2026,phase=phase,
                source=SOURCE,revision=SHA,campus_id=None,comparison_allowed=False,
                prediction_allowed=False,public=False,status='PENDING_SCOPE_REVIEW',
                reference=[dict(m,year=2025) for m in refs], **batch.rows[key]))
    check(len({r['group_id'] for r in rows})==len(rows)==160,'duplicate or missing routes')
    return rows


if __name__=='__main__':
    os.umask(0o077)
    folder=Path(sys.argv[1]).resolve(strict=True)
    check(not any((p/'.git').exists() for p in [folder,*folder.parents]), 'outside Git only')
    pdf=folder/'khu.pdf'
    check(sha256(pdf.read_bytes()).hexdigest()==SHA,'source revision')
    result=extract(pages(pdf))
    with (folder/'rows.json').open('x', encoding='utf-8') as output:
        output.write(encode(result)+'\n')

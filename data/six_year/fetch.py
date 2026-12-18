"""EBSi public inventory and missing scoring tables. Run in a cache directory."""
import hashlib,json,ssl,time,certifi,concurrent.futures
from urllib.request import Request,urlopen
from urllib.parse import urlencode
from pathlib import Path
ctx=ssl.create_default_context(cafile=certifi.where())
base='https://www.ebsi.co.kr/ebs/xip/xipa/'
def get(name,**params):
    url=base+'retrieveWrongAnswer'+name+'.ajax?'+urlencode(params)
    path=Path(hashlib.sha256(url.encode()).hexdigest())
    for i in range(3):
        try:
            if not path.exists():
                req=Request(url,headers={'User-Agent':'Mozilla/5.0','Referer':base+'retrieveWrongAnswerNote.ebs'})
                with urlopen(req,context=ctx,timeout=15) as r:
                    b=r.read()
                if name!='NoteList':json.loads(b)['result']
                path.write_bytes(b)
                time.sleep(.16)
            b=path.read_bytes()
            if name=='NoteList':return url,hashlib.sha256(b).hexdigest(),b
            return json.loads(b)['result']
        except Exception:
            if i==2:raise
            time.sleep(1)
def inventory(pair):
    y,g=pair
    p=dict(year=y,targetCd=f'D{g}00')
    rows=[]
    for exam in get('RateMonthList',**p):
        q=dict(**p,irecord=exam['code'])
        for a in get('RateArList',**q):
            for s in get('RateSubjList',**q,arOrd=a['code']):
                rows.append(dict(year=y,g=g,m=int(exam['value']),irecord=exam['code'],paperId=s['code'],subject=s['value'],area=a['value']))
    print(pair,len(rows),flush=True)
    return rows
def item(row):
    if row['year']<2024 and not (row['g']==3 and row['m'] in (6,8,9,11) and row['area'] not in ('직탐','제2외국어')):
        get('NoteList',irecord=row['irecord'],paperId=row['paperId'],isCorrect='')
if __name__=='__main__':
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        rows=sum(pool.map(inventory,[(y,g) for y in range(2021,2027) for g in range(1,4)]),[])
        Path('scope.json').write_text(json.dumps(rows,ensure_ascii=False))
        list(pool.map(item,rows))

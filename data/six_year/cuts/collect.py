"""Public EBSi historical cutoffs. Pass a cache directory outside Git."""
from pathlib import Path
import sys, subprocess, json, hashlib, time
from concurrent.futures import ThreadPoolExecutor

base = 'https://www.ebsi.co.kr/ebs/xip/xipa/retrievePastGrdCut'
cache = Path(sys.argv[1])
cache.mkdir(exist_ok=True)
def get(name,url):
    p = cache/name
    if not p.exists():
        data = subprocess.check_output(['curl','-fsSL','--retry','2','--max-time','30',url])
        assert data and (b'<table' in data or b'"result"' in data), url
        p.write_bytes(data)
        time.sleep(.2)
    return p.read_bytes()

def fetch(t):
    y,g,m=t
    key=f'{y}-{g}-{m}'
    # The EBSi year selector displays resultData.result[i].value-1.
    args=f'?year={y+1}&stdntGrd={g}&month={m:02}'
    tabs=json.loads(get(key+'.json',base+'TabList.ajax'+args))['result']
    for tab in tabs:
        url=base+'List.ajax'+args+'&subjCd='+tab['code']
        get(key+'-'+tab['ord']+'.html',url)
    print(key,len(tabs),flush=True)
if __name__=='__main__':
    jobs=[(y,g,m) for y in range(2021,2024) for g in (1,2,3) for m in ([3,4,6,7,9,10,11] if g==3 else [3,6,9,11])]
    jobs+=[(y,3,m) for y in range(2024,2027) for m in [6,9,11]]
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(fetch,jobs))

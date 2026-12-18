ALIASES={
 '국어(화작)':'화법과 작문','국어(언매)':'언어와 매체',
 '수학(확통)':'확률과 통계','수학(미적)':'미적분','수학(기하)':'기하',
 '사회':'통합사회','사회탐구':'통합사회','과학':'통합과학','과학탐구':'통합과학',
 '사회문화':'사회·문화','정치와법':'정치와 법',
 **{name+suffix:name+roman for name in ['물리학','화학','생명과학','지구과학'] for suffix,roman in [('', 'Ⅰ'),('1','Ⅰ'),('2','Ⅱ')]},
 **{name:name+'Ⅰ' for name in ['독일어','러시아어','베트남어','스페인어','아랍어','일본어','중국어','프랑스어','한문']},
}
ALIASES.update({'국어-언매':'언어와 매체','국어-화작':'화법과 작문'})
from fetch import get,Path,json
from decimal import Decimal
from bs4 import BeautifulSoup
import uuid,collections,re
def uid(key):
    return str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/scoring/six-year/'+key))
def nominal(r):
    y,g,m=r['year'],r['g'],r['m']
    if y==2022 and m==8:m=9
    if y==2023 and m==5 and g==3:m=4
    if y==2023 and m==12 and g<3:m=11
    return (y,g,m)
def norm(s):
    return ALIASES.get(s,s).replace('한문Ⅰ','한문')
def table(r):
    url,digest,b=get('NoteList',irecord=r['irecord'],paperId=r['paperId'],isCorrect='')
    t=BeautifulSoup(b,'html.parser').select_one('table')
    if not t or '배점' not in t.text or '정답' not in t.text:raise ValueError('no table')
    qs=[]
    for i,tr in enumerate(t.select('tbody tr'),1):
        n,p,a=[x.get_text(strip=True) for x in tr.select('td')][:3]
        if n!=str(i) or (not a.isdigit() and a!='모두정답') or not re.fullmatch(r'\d+(\.\d{1,3})?',p):raise ValueError((n,p,a))
        numeric=r['area']=='수학' and (16<=i<=22 or i>=29) if r['g']==3 else r['area']=='수학' and i>=22
        if not (0<Decimal(p)<=5 and (a=='모두정답' or (0<=int(a)<=999 if numeric else 1<=int(a)<=5))):raise ValueError((n,p,a,numeric))
        qs.append([p,None if a=='모두정답' else int(a),numeric])
    total=sum(Decimal(q[0]) for q in qs)
    if len(qs) not in (20,25,30,45) or total!=(100 if r['area'] in ('국어','수학','영어') else 50):raise ValueError((len(qs),total))
    return dict(url=url,digest=digest,qs=qs,total=int(total),engine='mixed-v3-decimal' if any(Decimal(q[0])%1 for q in qs) else 'mixed-v2')
def prepare():
    live=json.load(open('live.json'))['rows']
    assert len(set(x['irecord'] for x in json.load(open('scope.json'))))==90
    out=[]
    for r in json.load(open('scope.json')):
        y,g,m=nominal(r)
        name=r['subject']
        choice=g==3 and r['area'] in ('국어','수학')
        exam=[s for s in live if (s['year'],s['g'],s['m'])==(y,g,m)]
        assert len({x['eid'] for x in exam})==1,(y,g,m)
        found=[s for s in exam if s['active'] and '짝수' not in (s['variant'] or '') and norm((s['variant'].split(' · ')[0] if choice and s['variant'] else s['label']))==norm(name)]
        keys=[s for s in found if s['k']]
        assert len(keys)<=1
        s=(keys or found or [{}])[0]
        r.update(eid=exam[0]['eid'],sid=s.get('id'),key=s.get('k'),variant=s.get('variant') or (name+' · 공통' if choice else '공통'))
        if not keys:
            assert y<2024 and (g!=3 or m not in (6,9,11) or r['area'] in ('제2외국어','직탐'))
            if not found:
                masters={x['sub'] for x in live if x['active'] and x['sub'] and norm(x['label'])==norm(r['area'] if choice else name)}
                assert len(masters)<=1,(name,masters)
                r.update(sid=uid('subject/'+r['paperId']),new_subject=True,master=next(iter(masters),None))
            try:
                r.update(table(r),new_key=uid('key/'+r['paperId']))
            except ValueError as e:r['blocked']=str(e);print('blocked',r['irecord'],name,e)
        out.append(r)
    assert len(out)==1913 and len({r['paperId'] for r in out})==len(out)
    for area,n in [('국어',34),('수학',22)]:
        for eid in {r['eid'] for r in out if r.get('new_key') and r['g']==3 and r['area']==area}:
            papers=[r['qs'] for r in out if r['eid']==eid and r['area']==area]
            assert len(papers)==(2 if area=='국어' else 3)
            assert all(p[:n]==papers[0][:n] for p in papers),eid
    print(len(out),collections.Counter((x['year'],bool(x['key']),bool(x.get('new_subject'))) for x in out))
    Path('prepared.json').write_text(json.dumps(out,ensure_ascii=False))
if __name__=='__main__':prepare()

"""2027 regular admissions. Only reviewed source digests and logic go in Git."""
import json
import subprocess
from hashlib import sha256

from d6exam_tables import ROOT
from rules import field

DOCS = {
    'sg': ('a7c7d7a3464539d83f7fbad5f59cc7d5be577249a8ea5013dfe2ed45fb0d1d10',
           'https://admission.sogang.ac.kr/upload/BBS0004/20261224185645FFS7EA.PDF', '2026-12-24', [1]),
    'sgg': ('d199d7c69dcf751bc4ae6dd193cc83aa8dc413184e3af288ededc8d251bae03d',
            'https://admission.sogang.ac.kr/upload/GUIDES/20261127091537FVYX5F.pdf', None, [36,37]),
    'uos': ('9217f924f830eda14c7981bfd871d1701b9a429034f934c7a789bec7321b2320',
            'https://admission.uos.ac.kr/common/board-download.do?listId=OB1&seq=1322&fSeq=2', '2026-12-21', [1,2,3]),
    'ku': ('1b9558d86ab1a657b735806ac4f96da9b1dd6d627194ddbbe1c54d51333e096b',
           'https://admission.konkuk.ac.kr/bbs/admission/6282/1233127/download.do', '2026-12-18', [1,2,3]),
    'kug': ('255eded66f03ec0991cb34fcd8607acedf7f3e2dce4710673c0ccde396f28147',
            'https://admission.konkuk.ac.kr/bbs/admission/6282/1224860/download.do', '2026-08-31', [13,22]),
}


def verify(key):
    digest,url,date,pages=DOCS[key]
    assert sha256((ROOT/(key+'5.pdf')).read_bytes()).hexdigest()==digest
    return dict(url=url,sha256=digest,published=date,pages=pages,revised=None)


def extract():
    # Offline, one-time PDFKit extraction. Require exactly one value per percentile.
    swift = """import PDFKit
    let a=CommandLine.arguments
    let doc=PDFDocument(url:URL(fileURLWithPath:a[1]))!
    for page in a.dropFirst(2) { print(doc.page(at:Int(page)!-1)!.string!) }
    """
    out={}
    for key,tops in [('sg',[70.50,71.50,70.00]),('ku',[69.23]),('uos',[68.78,69.75])]:
        pages=verify(key)['pages']
        raw=subprocess.check_output(['swift','-e',swift,str(ROOT/(key+'5.pdf')),
                                    *map(str,[3] if key=='uos' else pages)],text=True)
        groups=[{} for _ in tops]
        for line in raw.splitlines():
            cells=line.split()
            if not cells or not cells[0].isdigit():
                continue
            def put(g,k,v):
                assert int(k) not in groups[g]
                groups[g][int(k)]=float(v)
            if key=='sg':
                assert len(cells) in (6,12)
                for i in range(0,len(cells),2):
                    put(i//(len(cells)//3),cells[i],cells[i+1])
            elif key=='uos':
                assert len(cells) in (4,8)
                for i in range(0,len(cells),4):
                    for g in range(2):
                        put(g,cells[i],cells[i+1+g])
            else:
                assert len(cells)==3
                put(0,cells[0],cells[1])
        out[key]=[]
        for group,top in zip(groups,tops):
            assert set(group)==set(range(101)) and group[100]==top
            values=[group[i] for i in range(101)]
            assert all(0<=a<=b<100 for a,b in zip(values,values[1:]))
            out[key].append(values)
    return json.dumps(out,separators=(',',':')).encode()


if __name__=='__main__':
    data=extract()
    print(sha256(data).hexdigest())
    with (ROOT/'r5.json').open('xb') as f:
        f.write(data)


def upgrades(base,candidate):
    raw=(ROOT/'r5.json').read_bytes()
    assert sha256(raw).hexdigest()=='0e0f160918ff1a1b8dd5f0768c03868480a8acaab334248a7c737848da652ecc'
    tables=json.loads(raw)
    for family,code,branches in [('sg',120,['general']),('ku',52,['general']),
                                 ('uos',40,['hum1','hum2','nat','sport'])]:
        conv=verify(family)
        for branch in branches:
            rid=f'adiga-2027-{code}-{branch}'
            item=base[rid]
            sport=branch=='sport'
            note='실기와 학교폭력 등 별도 평가·감점 전 수능 점수예요.'
            if not sport:
                note+=' 탐구는 사탐·과탐 두 과목의 백분위를 입력하세요.'
            row=candidate(base,rid,'table27',note,item['english'],item['history'],
                          omit=('inq1','inq2') if sport else (),
                          checks={'exam':'모집단위의 2027학년도 수능 지정 영역에 응시했나요?'})
            row.update(stage='guide',table_id=family,program=branch,lookup27=[] if sport else tables[family])
            for f in row['fields']:
                if f['key'] in ('inq1','inq2'):
                    f['label']=f['label'].replace('표준점수','백분위')
                if f['key'] in ('ko','math'):
                    f['max']=139
            def option(key,label,*values):
                row['fields'].append(field(key,label,options=['선택 전',*values]))
            if family=='uos':
                row['source']=dict(conv,title='서울시립대학교 2027학년도 정시 수능 성적 반영방법',
                                   section='계열별 배점·표준점수 최고점·탐구 변환표')
                if sport:
                    row['english']=[125,121,112,100,79,62,37,12,0]
                    row['note']+=' 스포츠과학과는 탐구를 반영하지 않아요.'
                else:
                    for i in (1,2):
                        option('kind'+str(i),f'탐구 {i} 영역','사회탐구','과학탐구')
                    row['note']+=(' 자연계열은 과탐' if branch=='nat' else ' 인문계열은 사탐')+' 두 과목 응시 시 탐구 점수에 3%를 더해요.'
                row['note']+=' 소수점 아래 여섯 자리까지 보여 드려요.'
            else:
                row['source']=dict(verify(family+'g'),title=item['university']+' 2027학년도 정시 모집요강',
                                   section='수능 영역별 반영 방법 및 탐구 변환표',conversion=conv)
                if family=='sg':
                    row['history']=[10,10,10,10,9.5,9,8.5,8,7.5]
                    row['precision']=2
                    option('stream','모집군·계열','나군 인문·인문자연 통합','나군 자연','다군 자유전공학부')
                    row['note']+=' 국어와 수학의 가중치를 바꿔 계산한 두 점수 중 높은 점수를 반영해요.'
                else:
                    row['precision']=3
                    option('stream','모집요강의 반영 구분','언어중심 A','수리중심 B','KU자유전공학부',
                           '예체능(수학·탐구 모두 응시)','예체능(수학만 응시)','예체능(탐구만 응시)')
                    row['note']+=' 자유전공은 A·B 중 높은 점수를 반영해요. 예체능은 수학과 탐구 중 응시한 영역의 높은 점수를 반영해요.'
            yield row

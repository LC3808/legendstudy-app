"""Pinned 2027 regular-admission sources. Conversion tables stay outside Git."""
import json
from hashlib import sha256
from zipfile import ZipFile
from xml.etree import ElementTree

from d6exam_tables import ROOT

DOCS = {
    'hy': ('hyt4.pdf','e3b4d4f40c51f3f1ff67cc0b70518e21d7f9f04c3bbfc15a4ba0f658537b1401',
           'https://go.hanyang.ac.kr/file/download.do?menu=boardfile&file_no=3798','2026-12-24',[1,2,4,5]),
    'hyg': ('hyg4.pdf','b8a6e430e84268a97803a35d4c9769c7464a7f289ff63e3b71e646c433f1ca0c',
            'https://go.hanyang.ac.kr/file/download.do?menu=boardfile&file_no=3653',None,[9,10,26,32,34,44,45,46,47,48,49]),
    'ewha': ('ewha4.pdf','f87a275fe526851a930136ee61efc330797beac26688bd71aaa6b17db9714837',
             'https://admission.ewha.ac.kr/upload/BBS0004/20261214161257P769KT.PDF', '2026-12-14', [1,2,3,4,5,6,8]),
    'knu': ('knu4.xlsx','b79a10d6a6f1de49a7b761bbeb71eb11324658142d7b8f6ed01f61f0f9e56a17',
            'https://ipsi1.knu.ac.kr/_common/new_download_file.php?menu=boardfile&file_no=5175', '2026-12-15', []),
    'knug': ('knug4.pdf','959dae9d1d012578c2f4ebf0191867ce107272dde745cbf7a7aa855acaa8be2f',
             'https://ipsi1.knu.ac.kr/upload_data/mojib/20261123182708_50.pdf', '2026-09-01', [22,23,24,29,64]),
    'hufs': ('hufs4.pdf','8f286bf4d137b5223a8c10d7b79b25fdf75cf977c19b6522310ef8268fd32006',
             'https://adms.hufs.ac.kr/ajaxfile/FileCpnt/fileDown.do?gbn=d01&BOARD_SEQ=4&SITE_NO=2&BBS_SEQ=21234&FILE_SEQ=1', '2026-12-15', [1]),
    'hufsg': ('hufsg4.pdf','a7fe6217327793316a0839cbfc0abcd4b8b897adfa9b0a91158eeb19596ae19e',
              'https://adms.hufs.ac.kr/ajaxfile/FileCpnt/fileView.do?gbn=b02&requestId=1798010558148_0.5224058797526814&SITE_NO=2&BOARD_SEQ=6&BBS_SEQ=87', None, [30,31]),
    'cau': ('cau4.pdf','066a18d25acd38f087d94891d5424fb84434e33677ccbe58ba93d46318f8870e',
            'https://admission.cau.ac.kr/file/download.do?sfn=20261222013111548_8f2f02ab6fe646d0b19433f9ba507e8d.pdf&ofn=2027%ed%95%99%eb%85%84%eb%8f%84+%ec%a0%95%ec%8b%9c%eb%aa%a8%ec%a7%91+%ed%83%90%ea%b5%ac%ec%98%81%ec%97%ad+%eb%b3%80%ed%99%98%ed%91%9c%ec%a4%80%ec%a0%90%ec%88%98(%ed%99%95%ec%a0%95)_20261221.pdf', '2026-12-22', [1]),
}


def verify(key):
    name,h,url,date,pages=DOCS[key]
    path=ROOT/name
    assert sha256(path.read_bytes()).hexdigest()==h
    return path,dict(url=url,sha256=h,published=date,pages=pages,
                     revised='2026-11-23' if key=='knug' else None)


def knu():
    with ZipFile(verify('knu')[0]) as doc:
        headers=ElementTree.fromstring(doc.read('xl/sharedStrings.xml'))
        assert [e.text for e in headers.findall('.//{*}t')]==['백분위','변환표준점수']
        page=ElementTree.fromstring(doc.read('xl/worksheets/sheet1.xml'))
        assert page.find('{*}dimension').attrib['ref']=='A1:B102'
        assert not page.findall('.//{*}f')
        values={}
        for i,row in enumerate(page.findall('.//{*}row')[1:],2):
            a,b=row.findall('{*}c')
            assert a.attrib['r']==f'A{i}' and b.attrib['r']==f'B{i}'
            k=int(a.findtext('{*}v'))
            assert k==102-i
            v=float(b.findtext('{*}v'))
            assert abs(v-round(v,2))<1e-10
            values[k]=round(v,2)
        return [values]


def pdf_tables(key):
    import pypdfium2 as pdf
    if key=='hy':
        result=[]
        with pdf.PdfDocument(verify(key)[0]) as doc:
            for n in [3,4]:
                page=doc[n]
                pair=[{},{}]
                for line in page.get_textpage().get_text_range().splitlines():
                    raw=line.split()
                    if len(raw) not in (8,12) or not raw[0].isdigit():
                        continue
                    for i in range(0,len(raw),2):
                        t=pair[int(i>=len(raw)//2)]
                        assert int(raw[i]) not in t
                        t[int(raw[i])]=float(raw[i+1])
                result.extend(pair)
        assert [t[100] for t in result]==[69.24,69.24,70.74,69.24]
        return result
    tables=[{},{}] if key in ('cau','ewha') else [{}]
    with pdf.PdfDocument(verify(key)[0]) as doc:
        page=doc[len(doc)-1]
        lines=page.get_textpage().get_text_range().splitlines()
        for line in lines:
            raw=line.split()
            if len(raw)<2 or not raw[0].isdigit():
                continue
            width=3 if key=='ewha' else 2
            assert len(raw)%width==0
            for pos in range(0,len(raw),width):
                index=int(raw[pos])
                for j in range(1,width):
                    group=int(pos>=len(raw)//2) if key=='cau' else j-1
                    assert index not in tables[group]
                    tables[group][index]=float(raw[pos+j])
    return tables


def extract():
    out={}
    for key in ['knu','ewha','hufs','cau','hy']:
        out[key]=[]
        for table in knu() if key=='knu' else pdf_tables(key):
            assert set(table)==set(range(101))
            values=[table[i] for i in range(101)]
            assert all(0<a<=b<100 for a,b in zip(values,values[1:]))
            out[key].append(values)
    return json.dumps(out,separators=(',',':')).encode()


if __name__=='__main__':
    raw=extract()
    print(sha256(raw).hexdigest())
    (ROOT/'r4.json').write_bytes(raw)


def upgrades(base,candidate):
    from rules import field
    from d5region import PRIVATE
    raw=(ROOT/'r4.json').read_bytes()
    assert sha256(raw).hexdigest()=='ef442e1352ab454669136e4c70b769fba3771041268eb72b11eb724098ca28c0'
    tables=json.loads(raw)
    for family,stem,branches in [('ewha','adiga-2027-163-',('hum','nat','art','nursing','pharmacy')),
                                 ('hufs','adiga-2027-192-',('a','b')),
                                 ('cau','guide-2027-cau-',('general','art')),
                                 ('hy','adiga-2027-203-',('hum','nat')),
                                 ('knu','adiga-2027-5-',('general','mobile'))]:
        conv=verify(family)[1]
        for branch in branches:
            new=branch in ('nursing','pharmacy','mobile')
            rid=stem+({'nursing':'nat','pharmacy':'nat','mobile':'general'}.get(branch,branch))
            item=base[rid]
            note='탐구는 두 과목의 백분위를 입력하세요. 학교폭력 등 별도 감점 전 수능 점수예요.'
            checks={'exam':'지원 모집단위의 2027학년도 수능 지정 영역에 응시했나요?'}
            row=candidate(base,rid,'table27',note,item['english'],item.get('history'),checks=checks)
            if new:
                row.pop('supersedes')
                row['id']='d6e-'+family+'-'+branch
            row.update(stage='guide',table_id=family,program=branch,lookup27=tables[family])
            fields=row['fields']
            for f in fields:
                if f['key'] in ('inq1','inq2'):
                    f['label']=f['label'].replace('표준점수','백분위')
            def option(key,label,*values):
                fields.append(field(key,label,options=['선택 전',*values]))
            if family!='hufs':
                for i in (1,2):
                    option('kind'+str(i),f'탐구 {i} 영역','사회탐구','과학탐구')
            if family=='ewha':
                row['source']=dict(conv,title='이화여자대학교 2027 정시 수능 성적 산출 방법 및 변환표',section='계열별 산출 예시와 탐구 표')
                row['precision']=5
                row['note']+=' 12월 14일 발표 기준 국어·수학 최고점은 각각 139점이에요.'
                if branch=='art':
                    fields[:]=[f for f in fields if f['key']!='english']
                    option('english','영어 등급',*[f'{n}등급' for n in range(1,10)],'미응시')
                    option('sitting','응시한 영역','국어·수학·탐구','국어·수학','국어·탐구','수학·탐구')
                    row['note']+=' 응시 영역 중 가장 유리한 두 영역을 600점으로 환산하고 영어 가산점을 더해요.'
                if new:
                    row['scope']='간호학부' if branch=='nursing' else '미래산업약학전공'
                    row['human_history']=base[stem+'hum']['history']
                    row['note']+=' 인문·자연 환산점수 중 높은 점수를 적용해요.'
                if branch in ('nat','nursing'):
                    row['note']+=' 자연 산식에는 과탐 과목별 6%를 가산해요.'
            elif family=='hy':
                row['source']=dict(verify('hyg')[1],title='한양대학교 2027학년도 정시 모집요강',
                                   section='수능 배점(책자 38~39쪽)·영어와 한국사(40쪽)·12월 24일 산출식과 탐구표',conversion=conv)
                # The English and history tables are on the 1,000-point CSAT
                # scale. The December coefficients already include the 90% share.
                row['maximum']=900
                assert row['english']==([100,96,90,82,72,60,46,30,12] if branch=='hum'
                                        else [100,98,94,88,80,70,58,44,28])
                assert row['history']==[min(0,(3 if branch=='hum' else 4)-g)/10 for g in range(1,10)]
                row['note']+=' 수능 기본 배점은 900점이에요. 선발 총점 1,000점 중 학생부종합평가 100점은 별도예요. 탐구는 가산 후 높은 과목에 1.2배, 낮은 과목에 0.8배를 적용해요.'
                if branch=='hum':
                    row['scope']='인문·상경계열(영화·의류·실내건축디자인·한양인터칼리지 포함)'
                    option('stream','모집단위 구분','인문 가군·연극영화학과(영화)','인문 나군',
                           '상경 가군·의류·실내건축디자인','상경 나군','다군 한양인터칼리지학부')
                else:
                    option('stream','모집단위 구분','자연 가군(간호 제외)','자연 나군','가군 간호학과')
                    row['note']+=' 과탐 한 과목마다 가군은 1%, 나군은 3%를 가산해 최대 902.25점과 906.75점까지 가능해요. 간호학과는 가산이 없어요.'
            elif family=='hufs':
                row['source']=dict(verify('hufsg')[1],title='한국외국어대학교 2027학년도 정시모집요강',
                           section='영역별 반영비율·등급표·6단계 산출',conversion=conv)
                if branch=='b':
                    option('stream','모집단위 구분','인문 B','자연')
                for k,title in [('ko','국어'),('math','수학')]:
                    fields.append(field('max_'+k,title+' 해당 시험 전체 최고 표준점수',1,200))
                row['note']+=' 국어·수학 최고 표준점수를 확인하세요. 각 단계에서 소수점 아래 여섯 자리까지 남겨요.'
            elif family=='cau':
                assert sha256((PRIVATE/'cau27.pdf').read_bytes()).hexdigest()==row['source']['sha256']
                row['source'].update(pages=[19,20,56,57],section='일반전형 수능 반영률·산출 예시·출결',conversion=conv)
                row['precision']=3
                if branch=='general':
                    option('stream','모집단위 구분','인문대학·사범대학(체육교육 제외)','사회과학·경영경제·간호(인문)','자연')
                    option('group27','모집군','가·나군','다군')
                else:
                    option('stream','모집단위 구분','체육교육과','영화·사진·디자인학부')
                option('attendance27','출결 반영 방식','학생부 반영','비교내신 또는 해당 없음')
                fields.append(field('absences','미인정 결석일(학생부 반영 시)',0,1000))
                row['note']+=' 일반 90%, 체육교육 80%예요. 학생부 출결은 별도로 보여 드려요. 2025년 2월 이전 졸업자 등 비교내신은 제외해요.'
            else:
                row['source']=dict(verify('knug')[1],title='경북대학교 2027 정시모집요강 2차 수정',
                                   section='일반학생전형 환산·최저·동점 기준',conversion=conv)
                row['precision']=3
                if new:
                    row['scope']='전자공학부 모바일AI공학전공'
                    row['checks']['exam']='미적분 또는 기하와 과탐 두 과목을 포함해 지정 영역에 응시했나요?'
                    fields[-3]['label']=row['checks']['exam']
                    for key,title in [('math','수학'),('inq1','과탐 1'),('inq2','과탐 2')]:
                        fields.append(field('g_'+key,title+' 등급'))
                    row['minimum']=[dict(limit=3,inquiry='floor',sets=[['math','inq']])]
                    row['note']+=' 수학과 과탐 평균(소수점 버림) 합 3등급 이내예요. 과탐 가산은 없어요.'
                else:
                    row['scope']='가·나군 일반학과(예체능·모바일AI공학 제외)'
                    option('stream','모집단위 구분','인문·관광','자연(별도 지정 제외)','자율전공학부',
                           '생태환경(관광·체육 제외)·과학기술·자율미래인재')
                    row['note']+=' 자연은 과탐 과목별 5% 가산해요. 동점 시 인문·자율전공은 국어, 자연은 수학부터 비교해요.'
            yield row

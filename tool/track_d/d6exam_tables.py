"""Offline private extractor. Run once with pypdfium2, never distribute the tables."""
import json
from hashlib import sha256
from pathlib import Path
import re

ROOT = Path.home()/'LegendStudy_Private/TrackD_20261224/d6exam'
GUIDE = '18b7ab15aa6c8f73963a7b227e94a4fa17705c5a2ba0fa1d44395e081bfa4ddb'
SOURCES = {
    'ssu': ('https://admission.ssu.ac.kr/incs/incFiledo.asp?mode=2&number=2356&cot=2',
            '29070112cb18bb746a2e8aa9466ae443277bcc2ebbb95218d6bff3def5c38a01','2026-12-11'),
    'pnu': ('https://go.pusan.ac.kr/_common/new_download_file.asp?menu=boardfile&file_no=4483',
            '663a1381dcf5d210bf3166a37b7957d08a2a45a43a5ff506e55a95bfa07fc390','2026-12-21'),
}


def get(key):
    path = ROOT/(key+'.pdf')
    url, h, date = SOURCES[key]
    assert sha256(path.read_bytes()).hexdigest() == h
    return path, dict(url=url,sha256=h,published=date,pages=[1,2] if key=='ssu' else [1])


def extract(key):
    import pypdfium2 as pdf
    path,source = get(key)
    scores = {}
    with pdf.PdfDocument(path) as doc:
        assert len(doc)==len(source['pages'])
        for page in doc:
            for line in page.get_textpage().get_text_range().splitlines():
                pairs = re.findall(r'\b(\d+)\s+(\d+(?:\.\d+)?)\b',line)
                if not pairs:
                    continue
                if key=='ssu':
                    # Column 2 uses the vocational-school conversion, not this admission.
                    assert len(pairs)==2 and pairs[0][0]==pairs[1][0]
                    pairs=pairs[:1]
                for index, value in pairs:
                    assert int(index) not in scores
                    scores[int(index)] = float(value)
    assert set(scores)==set(range(101))
    values = [scores[i] for i in range(101)]
    assert all(a<b for a,b in zip(values,values[1:]))
    return values


GIST_SOURCE = dict(
    url='https://www.gist.ac.kr/uadm/html/sub03/0301.html?mode=D&no=225179&file_id=85892',
    notice='https://www.gist.ac.kr/uadm/html/sub03/0301.html?mode=V&no=225179&GotoPage=1',
    sha256='67f5a84378193a6c7561b86e996f4fb1329b0413e8e46b472e44445b37b6a96e',
    notice_sha256='a7b4167c63e8873e21e1d5749920c78564e3b276e40e309e87e039bdd37b166d',
    published='2026-12-24',pages=[1,2])


def gist_sources():
    path=ROOT/'gist.pdf'
    assert sha256(path.read_bytes()).hexdigest()==GIST_SOURCE['sha256']
    notice=(ROOT/'gistreg.html').read_bytes()
    assert sha256(notice).hexdigest()==GIST_SOURCE['notice_sha256']
    assert '10% 가산된 변환표준점수가 적용되어 있음' in notice.decode()
    return path


def science():
    # A percentile can describe multiple different standard scores. Never
    # collapse those cells or fill holes in the score distribution.
    import pypdfium2 as pdf
    result=[]
    with pdf.PdfDocument(gist_sources()) as doc:
        assert len(doc)==2
        for index,page in enumerate(doc):
            text=page.get_textpage()
            for col,name in enumerate(['물리학','화학','생명과학','지구과학']):
                block=text.get_text_bounded(left=10+142*col,right=154+142*col)
                assert name in block
                mapped={}
                for line in block.splitlines():
                    match=re.fullmatch(r'(\d+) (\d+)(이하)? (\d+(?:\.\d+)?)',line.strip())
                    if match is None:
                        continue
                    pct,raw,floor,value=match.groups()
                    assert int(raw) not in mapped
                    assert bool(floor)==(pct=='0')
                    mapped[int(raw)] = float(value)
                assert all(a>b for a,b in zip(mapped.values(),list(mapped.values())[1:]))
                assert len(mapped)==[39,38,41,39,38,45,37,35][len(result)]
                assert mapped[min(mapped)]==(30.75 if index==0 else 33.83)
                result.append(mapped)
    return result


if __name__=='__main__':
    data=json.dumps({key:extract(key) for key in SOURCES}, separators=(',',':'))
    print(sha256(data.encode()).hexdigest())
    (ROOT/'tables.json').write_text(data)

    data=json.dumps(science(),separators=(',',':'))
    print('GIST',sha256(data.encode()).hexdigest())
    (ROOT/'gist.json').write_text(data)

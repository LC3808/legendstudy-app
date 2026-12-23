"""Extract only institution and region facts from KCUE 2028 4-1. Never infer campuses."""
from pathlib import Path
import hashlib,sys,csv
import pdfplumber

def extract(path):
    if hashlib.sha256(path.read_bytes()).hexdigest()!='51b01215ae6492fef4872d55b696a535dc454ecd0a99a305f61d3e59ab64e87d': raise ValueError('New revision needs review')
    rows={}
    with pdfplumber.open(path) as doc:
        for i in range(4,len(doc.pages)):
            page=doc.pages[i]
            words=page.extract_words()
            def column(left,right):
                return [w['text'] for w in words if left<=w['x0']<right and (152 if i==4 else 70)<w['top']<553]
            names=column(40,88)
            regions=column(89,107)
            # The publication groups Jeonnam and Gwangju in the same region cell.
            regions=' '.join(regions).replace('전 광 남 주','전남·광주').replace('전남 광주','전남·광주').split()
            name=''
            merged=[]
            for item in names:
                if item.startswith('('): continue
                name+=item
                if name.endswith(('대학교','대학','과학기술원','학교','교육원')):
                    merged.append(name)
                    name=''
            if name:merged.append(name)
            if len(merged)!=len(regions):print(i+1,names,regions,file=sys.stderr)
            else:
                for institution,region in zip(merged,regions):
                    if institution.endswith('대학교') and institution not in {'국립경국대학교'}:
                        rows.setdefault((institution,region),i+1)

            page.close()
    return rows

if __name__=='__main__':
    out=csv.writer(sys.stdout,lineterminator='\n')
    for (name,region),page in extract(Path(sys.argv[1])).items():out.writerow([name,region,page])

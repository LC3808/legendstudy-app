"""Private QA for photographed Korean exams. Inputs are pixels and Vision rows only."""
import re
from collections import Counter
import cv2 as cv
import numpy as np

def extract(rows,footer):
    bottom=''.join(r['text'] for r in footer)
    page=re.search(r'총(\d+)쪽중(\d+)[면쪽]',re.sub(r'\s+','',bottom))
    if not page: raise ValueError('REVIEW_FOOTER')
    text='\n'.join(l['text'] for l in rows)
    def find(pattern,s=text):
        m=re.search(pattern,s)
        return m[1].strip() if m else None
    year=find(r'(20\d\d)학년도',bottom)
    grade=find(r'(?<!\d)([1-3])학년(?!도)',bottom)
    term=find(r'([12])학기',bottom)
    title=find(r'((?:제?\d+차\s*)?(?:정기|중간|기말|지필)(?:시험|고사|평가))',bottom)
    subject=find(re.escape(title)+r'\s*(.+?)\s*총',bottom) if title else None
    # Resolve ambiguous vertical strokes only with corroborating cover text.
    cover=[r['text'] for r in rows if r['bounds'][1]<.17]
    items=[]
    for line in rows:
        x,y,u,v=line['bounds']
        m=re.match(r'^(\d{1,3})[.,](?!\d)',line['text'])
        if m and (.015<x<.13 or .46<x<.56) and y<.9:
            items.append(dict(number=int(m[1]),x=x,y=y,token=m[0]))
    return dict(page=int(page[2]),pages=int(page[1]),year=year,grade=grade,semester=term,title=title,
                subject=subject,cover=cover,school=find(r'저작권은\s*([가-힣]+(?:중학교|고등학교))'),
                count=find(r'(\d+)\s*문항'),kind=find(r'(선택형|서답형)\s*\d+\s*문항'),items=items)

def assemble(pages):
    ordered=sorted(pages,key=lambda p:p['page'])
    if any(p['pages']!=len(pages) for p in ordered) or [p['page'] for p in ordered]!=list(range(1,len(pages)+1)):
        raise ValueError('REVIEW_ORDER')
    def agree(k):
        vals=Counter(p[k] for p in ordered if p[k])
        return next(iter(vals)) if len(vals)==1 else None
    info={k:agree(k) for k in ('year','grade','semester','title','school','subject','count','kind','pages')}
    s=info.get('subject') or ''
    if s.endswith('|'):
        stem=s[:-1].strip()
        info['subject']=next((stem+'Ⅰ' for line in ordered[0]['cover'] if re.fullmatch(re.escape(stem)+r'\s*[IⅠ]',line)),None)
    numbers=sorted(q['number'] for p in pages for q in p['items'])
    info['complete']=bool(info['count']) and numbers==list(range(1,int(info['count'])+1))
    return info,ordered

def photo_scan(src):
    """Nearly full-frame paper. Reject small outlines or steep perspective."""
    h,w=src.shape[:2]
    small=cv.resize(src,(750,1000),interpolation=cv.INTER_AREA)
    hsv=cv.cvtColor(small,cv.COLOR_BGR2HSV)
    mask=((hsv[:,:,1]<72)&(hsv[:,:,2]>93)).astype('uint8')
    solid=cv.morphologyEx(mask,cv.MORPH_CLOSE,np.ones((13,13),np.uint8))
    # Trace from page interior, excluding loose paper beyond the desk edge.
    def edge(arr):
        mid=arr.shape[1]//2
        offsets=np.max((arr[:,:mid]==0)*np.arange(mid),axis=1)
        return [np.percentile(chunk,85)+4 for chunk in (offsets[35:140],offsets[-140:-35])]
    l,r,t,b=edge(solid),edge(solid[:,::-1]),edge(solid.T),edge(solid.T[:,::-1])
    corners=np.float32([[l[0],t[0]],[749-r[0],t[1]],[749-r[1],999-b[1]],[l[1],999-b[0]]])
    if cv.contourArea(corners)<580000: raise ValueError('REVIEW_EDGES')
    corners*=np.float32([w/750,h/1000])
    if np.any(src[int(.98*h):,w//4:3*w//4,1]<95): corners[2:,1]=h-1
    target=np.float32([[0,0],[w-1,0],[w-1,h-1],[0,h-1]])
    transform=cv.getPerspectiveTransform(corners,target)
    paper=cv.warpPerspective(src,transform,(w,h),borderValue=(255,255,255))
    # Per-channel closing estimates local blank paper, including cast shadows.
    field=cv.resize(paper,(w//4,h//4),interpolation=cv.INTER_AREA)
    field=cv.morphologyEx(field,cv.MORPH_CLOSE,np.ones((11,11),np.uint8))
    field=cv.resize(cv.GaussianBlur(field,(7,7),0),(w,h))
    # Remove only saturated desk fragments at the extreme borders.
    edge_mask=(cv.cvtColor(paper,cv.COLOR_BGR2HSV)[:,:,1]>85)&(cv.subtract(paper[:,:,2],paper[:,:,0])>48)
    edge_mask[h//45:-h//45,w//40:-w//40]=False
    scan=cv.divide(paper,np.maximum(field,85),scale=255)
    scan=cv.LUT(scan,np.clip((np.arange(256)-24)*255/221,0,255).astype('uint8'))
    scan[edge_mask]=255
    return scan,transform

def red_dropout(scan):
    """For reviewed monochrome originals only. Recover dark ink from red channel."""
    b,g,r=cv.split(scan)
    red=(cv.subtract(r,g)>14)&(cv.subtract(r,b)>10)
    area=cv.dilate(red.astype('uint8'),np.ones((7,7),np.uint8))>0
    clean=cv.cvtColor(scan,cv.COLOR_BGR2GRAY)
    clean[area]=np.maximum(clean[area],r[area])
    clean[area&(r>216)&(g>114)]=255
    return clean

def choice_rows(gray):
    """Propose regular five-choice rows for review. Never erase unverified areas."""
    h,w=gray.shape
    thumb=cv.resize(gray,(1512,2016))
    circles=cv.HoughCircles(thumb,cv.HOUGH_GRADIENT,1,24,param1=70,param2=16,minRadius=8,maxRadius=12)
    if circles is None:return paired_choices(thumb,w,h)
    points=sorted((float(x),float(y)) for x,y,r in circles[0])
    rows=[]
    for x,y in points:
        if not (x<170 or 750<x<875):continue
        matches=[(x,y)]
        for k in range(1,5):
            near=[(u,v) for u,v in points if abs(u-x-128*k)<11+4*k and abs(v-y)<23]
            if len(near)!=1:break
            matches.extend(near)
        if len(matches)==5 and max(abs(t) for t in np.diff([u for u,v in matches],2))<13:
            rows.append([(round(u*w/1512),round(v*h/2016)) for u,v in matches])
    return rows+paired_choices(thumb,w,h)


def paired_choices(thumb,w,h):
    """Find three circles above two in the same column, preserving reading order."""
    circles=cv.HoughCircles(thumb,cv.HOUGH_GRADIENT,1,24,param1=70,param2=14,minRadius=8,maxRadius=12)
    if circles is None:return []
    points=[(float(x),float(y)) for x,y,_ in circles[0]]
    rows=[]
    for x,y in points:
        if not (x<170 or 750<x<875):continue
        def near(u,v,dx,dy):
            return [(a,b) for a,b in points if abs(a-u)<dx and abs(b-v)<dy]
        mid=near(x+218,y,24,13)
        below=near(x,y+36,14,12)
        if len(mid)!=1 or len(below)!=1:continue
        u,v=mid[0]
        a,b=below[0]
        last=near(2*u-x,2*v-y,15,10)
        lower=near(a+u-x,b+v-y,14,9)
        if len(last)!=1 or len(lower)!=1 or near(a+2*(u-x),b+2*(v-y),25,12):continue
        if (x<750)!=(last[0][0]<750):continue
        rows.append([(round(i*w/1512),round(j*h/2016)) for i,j in [(x,y),mid[0],last[0],below[0],lower[0]]])
    return rows


def propose_margins(gray,items,transform):
    """Two-column review preview only. Preserve a band after answers and before the next prompt."""
    h,w=gray.shape
    starts=cv.perspectiveTransform(np.float32([[[i['x']*w,i['y']*h] for i in items]]),transform)[0] if items else []
    out=gray.copy()
    for row in choice_rows(gray):
        left=row[0][0]<w/2
        ys=sorted(y for x,y in starts if (x<w*.45)==left)
        if not ys:continue
        y0=max(v for u,v in row)
        if not any(y<y0 for y in ys):continue
        y1=min([y for y in ys if y>y0]+[.895*h])
        x0,x1=(.027,.465) if left else (.53,.975)
        if y1-y0>.075*h:
            out[int(y0+.024*h):int(y1-.025*h),int(w*x0):int(w*x1)]=255
    return out


def review_photos(inputs,destination,ocr):
    """Private local QA only for confirmed monochrome papers. Never publish or infer school IDs."""
    import json
    from pathlib import Path
    from tempfile import TemporaryDirectory
    from hashlib import sha256
    import fitz
    from scan import _write_page
    from validate_source import inspect
    paths={}
    pages=[]
    if not 1<=len(inputs)<=40: raise ValueError('LIMIT')
    with TemporaryDirectory() as folder:
        tile=Path(folder)/'tile.png'
        def read(im):
            if not cv.imwrite(str(tile),im):raise IOError()
            return ocr(tile)
        for path in inputs:
            meta=inspect(path)
            if meta['mime']!='image/jpeg':raise ValueError('JPEG_REQUIRED')
            image=cv.imread(str(path))
            h,w=image.shape[:2]
            if not .66<w/h<.8:raise ValueError('REVIEW_LAYOUT')
            footer=read(image[int(.91*h):,int(.16*w):int(.81*w)])
            page=extract(read(image),footer)
            key=sha256(path.read_bytes()).hexdigest()
            paths[key]=path
            pages.append(dict(key=key,**page))
        info,ordered=assemble(pages)
    dest=Path(destination)
    dest.mkdir(mode=0o700,exist_ok=False)
    with fitz.open() as scans,fitz.open() as draft:
        for page in ordered:
            page.pop('cover',None)
            path=paths[page['key']]
            data=path.read_bytes()
            if sha256(data).hexdigest()!=page['key']:raise ValueError('SOURCE_CHANGED')
            image=cv.imdecode(np.frombuffer(data,np.uint8),cv.IMREAD_COLOR)
            scan,matrix=photo_scan(image)
            gray=red_dropout(scan)
            page['rows']=choice_rows(gray)
            candidate=propose_margins(gray,page['items'],matrix)
            _write_page(scans,scan)
            _write_page(draft,cv.cvtColor(candidate,cv.COLOR_GRAY2BGR))
        scans.save(dest/'scanned.pdf')
        draft.save(dest/'review-only.pdf')
    (dest/'review.json').write_text(json.dumps(dict(fields=info,pages=ordered),ensure_ascii=False,indent=2))


if __name__=='__main__':
    import sys
    from pathlib import Path
    from scan import vision
    review_photos([Path(p) for p in sys.argv[2:]],sys.argv[1],vision)

"""Offline private derivative. Never publishes or sends OCR to a model."""
from hashlib import sha256
from pathlib import Path
import subprocess,json,re
import cv2 as cv
import numpy as np
import fitz
from PIL import Image, ImageOps
from validate_source import inspect
from ink import VERSION, clean_page, guard_ocr


def correct(src):
    h,w=src.shape[:2]
    gray=cv.cvtColor(src,cv.COLOR_BGR2GRAY)
    edges=cv.Canny(cv.GaussianBlur(gray,(5,5),0),45,130)
    contours,_=cv.findContours(edges,cv.RETR_EXTERNAL,cv.CHAIN_APPROX_SIMPLE)
    warped=False
    for c in sorted(contours,key=cv.contourArea,reverse=True)[:4]:
        q=cv.approxPolyDP(c,0.02*cv.arcLength(c,True),True)
        if not cv.isContourConvex(q) or len(q)!=4 or cv.contourArea(q)<.60*h*w:
            continue
        pts=q.reshape(4,2).astype(np.float32)
        s=pts.sum(1); d=pts[:,1]-pts[:,0]
        order=[s.argmin(),d.argmin(),s.argmax(),d.argmax()]
        if len(set(order))!=4: continue
        poly=pts[order]
        # Refuse to crop a printed inner border on a bright background.
        mask=np.full((h,w),255,np.uint8)
        cv.fillConvexPoly(mask,poly.astype(np.int32),0)
        if cv.mean(gray,mask)[0]>175: continue
        a,b,c,d=np.linalg.norm(poly-np.roll(poly,1,axis=0),axis=1)
        w,h=int(max(b,d)),int(max(a,c))
        dest=np.float32([[0,0],[w-1,0],[w-1,h-1],[0,h-1]])
        src=cv.warpPerspective(src,cv.getPerspectiveTransform(poly,dest),(w,h))
        warped=True
        break
    # Preserve colour graphs and thin strokes. No thresholding of the output.
    gray=cv.cvtColor(src,cv.COLOR_BGR2GRAY)
    small=cv.resize(gray,(max(1,w//8),max(1,h//8)),interpolation=cv.INTER_AREA)
    bg=cv.GaussianBlur(cv.dilate(small,np.ones((9,9),np.uint8)),(11,11),0)
    bg=cv.resize(np.maximum(bg,145),(w,h))
    return cv.divide(src,cv.cvtColor(bg,cv.COLOR_GRAY2BGR),scale=250),warped


def redact(img,lines):
    """Conservative labelled-line masking. Unlabelled handwriting still needs review."""
    h,w=img.shape[:2]
    visible=[]
    hidden=0
    for item in lines:
        text=item['text']
        compact=re.sub(r'\s+','',text)
        if re.search(r'이름|성명|학번|수험번호|연락처|전화번호|010[-.]?\d{4}[-.]?\d{4}|@|\d+반\d+번|studentid|name:',compact,re.I):
            _,y,_,end=item['bounds']
            img[max(0,int(y*h)-8):min(h,int(end*h)+9),:]=255
            hidden+=1
        else: visible.append(text)
    return '\n'.join(visible),hidden


def _write_page(doc,img):
    h,w=img.shape[:2]
    ok,buf=cv.imencode('.jpg',img,[cv.IMWRITE_JPEG_QUALITY,95])
    if not ok: raise IOError()
    p=doc.new_page(width=595,height=842) if w<=h else doc.new_page(width=842,height=595)
    p.insert_image(p.rect,stream=buf.tobytes(),keep_proportion=True)
    return sha256(buf).hexdigest()


def scan(path,expected,out,ocr=None,*,remove_ink=True):
    meta=inspect(path)
    for k in ('sha256','size','mime','page_count'):
        if expected[k]!=meta[k]: raise ValueError('MANIFEST_MISMATCH')
    out=Path(out)
    out.mkdir(mode=0o700,parents=True,exist_ok=False)
    pages=[]
    with fitz.open() as pdf, fitz.open() as scanned:
        def append(img,photo):
            if photo: img,warp=correct(img)
            else: warp=False
            h,w=img.shape[:2]
            thumb=out/f'{len(pages)+1}.jpg'
            scale=min(1,2200/max(h,w))
            if not cv.imwrite(str(thumb),cv.resize(img,None,fx=scale,fy=scale)): raise IOError()
            # A missing OCR engine must not discard a usable scan. This is
            # still a private derivative until explicit human privacy review.
            try:
                lines=ocr(thumb) if ocr else None
            except (OSError,subprocess.SubprocessError,ValueError,NotImplementedError):
                lines=None
            candidate,review=img,dict(state='off',changed=0)
            if remove_ink:
                try:
                    candidate,review=clean_page(img,lines or [])
                    if review['changed'] and lines:
                        check=out/'compare.jpg'
                        if not cv.imwrite(str(check),cv.resize(candidate,None,fx=scale,fy=scale)): raise IOError()
                        try:
                            candidate,review=guard_ocr(img,candidate,lines,ocr(check))
                        finally:
                            check.unlink(missing_ok=True)
                except (cv.error,OSError,subprocess.SubprocessError,ValueError,NotImplementedError,TypeError):
                    candidate,review=img,dict(state='processing-fallback',changed=0)
            # Same privacy gate for all modes, including fallback and rollback.
            text,hidden=redact(img,lines) if lines else (None,0)
            if hidden:
                if candidate is not img: redact(candidate,lines)
                if not cv.imwrite(str(thumb),cv.resize(img,None,fx=scale,fy=scale)): raise IOError()
            original_hash=_write_page(scanned,img)
            cleaned_hash=_write_page(pdf,candidate)
            pages.append(dict(page=len(pages)+1,warp=warp,masked_lines=hidden,ocr=text,ocr_available=bool(lines),
                              scan_hash=original_hash,hash=cleaned_hash,cleanup=review))
        if meta['mime']=='application/pdf':
            with fitz.open(path) as src:
                for p in src:
                    zoom=min(3,3200/max(p.rect.width,p.rect.height))
                    pix=p.get_pixmap(matrix=fitz.Matrix(zoom,zoom),colorspace=fitz.csRGB,alpha=False)
                    append(cv.cvtColor(np.frombuffer(pix.samples,np.uint8).reshape(pix.height,pix.width,3),cv.COLOR_RGB2BGR),False)
        else:
            with Image.open(path) as im:
                append(cv.cvtColor(np.asarray(ImageOps.exif_transpose(im).convert('RGB')),cv.COLOR_RGB2BGR),True)
        scanned.save(out/'scanned.pdf',garbage=4,deflate=True)
        pdf.save(out/'clean.pdf',garbage=4,deflate=True)
    clean=inspect(out/'clean.pdf')
    return dict(source=meta,scanned=inspect(out/'scanned.pdf'),derivative=clean,pages=pages,processor=VERSION)


def vision(path):
    return json.loads(subprocess.run(['swift',str(Path(__file__).with_name('ocr.swift')),str(path)],
                          capture_output=True,text=True,timeout=60,check=True).stdout)

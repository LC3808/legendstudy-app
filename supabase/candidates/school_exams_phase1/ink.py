"""Deterministic paper cleanup. Never synthesize missing glyphs."""
import re
import cv2 as cv
import numpy as np

VERSION='ink-mask-v1'


def _pieces(mask, kind, protected):
    """Classify components at a fixed page width. Reject rules, filled artwork and tiny glyphs."""
    h,w=mask.shape
    out=np.zeros_like(mask)
    count,labels,stats,_=cv.connectedComponentsWithStats(mask,8)
    if count>40000:
        return out
    candidates=np.where((stats[:,4]>=14)&(stats[:,1]>=.17*h)&(stats[:,2]>=4))[0]
    for i in candidates:
        if i==0:continue
        x,y,a,b,n=map(int,stats[i])
        if a>0.64*w or b>.16*h or b<2:continue
        density=n/(a*b)
        region=np.s_[y:y+b,x:x+a]
        part=labels[region]==i
        margin=x+a<.145*w or x>.855*w
        if kind=='marker':
            # Fluorescent horizontal bands. Solid colour boxes are not marks.
            if a<42 or not (6<=b<=48) or a<3*b or not (.22<density<.975):continue
        else:
            if n<28 or density>(.84 if kind=='pen' and a>5*b else .58) or max(a,b)<16:continue
            # Long straight rules, axes and table borders.
            if (a<5*b and part.sum(0).max()>.84*b):continue
            if part.sum(1).max()>.84*a:
                if kind!="pen" or a<5*b:continue
                centers=(part.argmax(0)+b-1-part[::-1].argmax(0))/2
                if np.ptp(centers[a//10:-a//10])<2:continue
            if kind=='neutral':
                # Dark print and handwritten ink are not generally separable.
                # Permit only isolated, irregular strokes in the outer margins.
                if not margin or min(a,b)<6 or n<42 or max(a,b)<23:continue
                if np.any(protected[region]&part):continue
            elif not margin:
                # Preserve coloured diagrams. Accept a shallow underline, a
                # closed choice ring, or a check in an otherwise blank area.
                underline=a>4*b and b<=20 and a>=38
                ring=.62<a/b<2.1 and 20<=b<=72 and n>75 and not part[b//2,a//2]
                check=16<=a<=74 and 12<=b<=64 and density<.33
                if not (underline or ring or check):continue
                if not underline and not ring and np.any(protected[region]):continue
        out[region][part]=255
    return out


def clean_page(src,lines=()):
    h,w=src.shape[:2]
    if h*w>14500000 or min(h,w)<180 or max(h,w)>6*min(h,w):
        return src,dict(state='unsupported',changed=0)
    size=(1000,round(1000*h/w))
    small=cv.resize(src,size,interpolation=cv.INTER_AREA)
    b,g,r=cv.split(small)
    high=small.max(axis=2)
    low=small.min(axis=2)
    chroma=high-low
    marker=(r>168)&(g>175)&(b<185)&(chroma>62)
    pen=((r==high)|(b==high))&(high>110)&(chroma>65)&~marker
    gray=cv.cvtColor(small,cv.COLOR_BGR2GRAY)
    neutral=(gray<202)&(chroma<36)
    protect=np.zeros(gray.shape,np.uint8)
    for line in lines:
        x,y,u,v=line['bounds']
        if len(line['text'].strip())>=2:
            cv.rectangle(protect,(int(x*size[0]),int(y*size[1])),(int(u*size[0]),int(v*size[1])),255,-1)
    # Protect long printed axes, boxes and their immediate surroundings.
    rules=np.zeros_like(protect)
    for kernel in [(1,65),(65,1)]:
        rules|=cv.morphologyEx(((gray<155)&(chroma<60)).astype('uint8'),cv.MORPH_OPEN,np.ones(kernel,np.uint8))
    rules=cv.dilate(rules,np.ones((9,9),np.uint8)).astype(bool)
    # Protect the interior of tables and plots, not just the axes.
    for contour in cv.findContours(rules.astype('uint8'),cv.RETR_EXTERNAL,cv.CHAIN_APPROX_SIMPLE)[0]:
        x,y,a,b=cv.boundingRect(contour)
        if a>=70 and b>=70:
            rules[max(0,y-14):y+b+14,max(0,x-14):x+a+14]=True
    bands=_pieces(marker.astype('uint8'),'marker',protect)
    ink=_pieces(pen.astype('uint8'),'pen',protect)
    pencil=_pieces(neutral.astype('uint8'),'neutral',protect)
    bands[rules]=ink[rules]=pencil[rules]=0
    def full(m):
        return cv.resize(cv.dilate(m,np.ones((3,3),np.uint8)),(w,h),interpolation=cv.INTER_NEAREST)>0
    bright=src.max(axis=2)
    diff=bright-src.min(axis=2)
    colour=full(ink)&(diff>32)&(bright>=165)
    highlight=full(bands)&(diff>28)&(bright>=220)
    graphite=full(pencil)&(diff<38)
    # Outside a detected region pixels remain bit-identical. Keep dark print
    # under highlighter via the strongest channel, never fill through glyphs.
    nonink=(bright<215)&~(colour|graphite)
    guard=cv.dilate(nonink.astype("uint8"),np.ones((7,7),np.uint8)).astype(bool)
    colour&=~guard
    graphite&=~guard
    mask=colour|graphite|highlight
    mask[:round(h*.17)]=False
    count=int(mask.sum())
    if not count or count>h*w*.035:
        return src,dict(state='unchanged' if not count else 'large-mask',changed=0)
    out=src.copy()
    tint=highlight&mask
    out[tint]=bright[tint,None]
    strokes=(colour|graphite)&mask
    if strokes.any():
        # Only nearby paper is eligible. Do not use text pixels as a patch.
        paper=cv.dilate(cv.cvtColor(src,cv.COLOR_BGR2GRAY),np.ones((13,13),np.uint8))
        strokes&=paper>=220
        out[strokes]=paper[strokes,None]
    return out,dict(state='candidate',changed=int(np.any(out!=src,axis=2).sum()))


def preserved(before,after):
    # A changed readable span is reason to fall back; no inferred correction.
    def words(rows):
        return re.sub(r'\s+','', ''.join(line['text'] for line in rows))
    text=words(after)
    return all(not (s:=words([line])) or s in text for line in before)


def guard_ocr(src,candidate,before,after):
    """Restore disputed spans in place. A failed second read invalidates the page."""
    if not after:
        return src,dict(state='ocr-fallback',changed=0)
    h,w=src.shape[:2]
    count=0
    for line in before:
        x,y,u,v=line['bounds']
        nearby=[r for r in after if r['bounds'][1]<v and r['bounds'][3]>y and r['bounds'][0]<u and r['bounds'][2]>x]
        if preserved([line],nearby):continue
        pad=max(4,int((v-y)*h))
        region=np.s_[max(0,int(y*h)-pad):int(v*h)+pad,max(0,int(x*w)-pad):int(u*w)+pad]
        if not np.array_equal(candidate[region],src[region]):
            candidate[region]=src[region]
            count+=1
    changed=int(np.any(candidate!=src,axis=2).sum())
    return candidate,dict(state='candidate' if changed else 'ocr-fallback',changed=changed,restored_spans=count)

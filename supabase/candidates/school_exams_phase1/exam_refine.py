"""Residual corrections for the existing portrait 3024 by 4032 review raster."""
import cv2 as cv
import numpy as np
from ink_segment import flatten_map, enhance, red_dropout
from curves import continuous


def refine(a, page, log, initial, scores, refs):
    if a.shape[:2] != (4032,3024) or initial.shape != a.shape[:2]:
        raise ValueError('unsupported review raster')
    i = page['page']
    gray = red_dropout(a)
    base = initial.copy()
    plots = []
    mx,my = flatten_map(a.shape,page['rows'])
    # Smooth only the horizontal header rotation detected from the long leading rule.
    if i==1:
       lines=cv.HoughLinesP((gray[:550]<140).astype('uint8'),1,np.pi/1800,120,minLineLength=700,maxLineGap=35)
       if lines is not None:
           slopes=[(v-y)/(u-x) for x,y,u,v in lines.reshape(-1,4) if u-x>700 and abs(v-y)<90]
           if slopes:
               shift=np.median(slopes)*(mx-1512)
               wt=np.clip((845-my)/255,0,1)*np.clip(my/140,0,1)
               my+=wt*(shift-(my-np.arange(4032)[:,None]))
    scan=enhance(cv.remap(a,mx,my,cv.INTER_CUBIC,borderMode=cv.BORDER_REPLICATE))
    orig=enhance(cv.remap(gray,mx,my,cv.INTER_CUBIC,borderMode=cv.BORDER_REPLICATE))
    # Reject marker tails in the white band surrounding printed ordinal.
    for m in log['markers']:
       x,y=m['x'],m['y']
       y=round(y-(float(my[y,x])-y))
       if any(abs(y-y2)<115 and abs(y-y2)>40 for r in page['rows'] for x2,y2 in r if abs(x-x2)<90):continue
       ref=refs[m['ordinal']-1][1]
       base[y-51:y+45,x-45:x+35]=255
       base[y-29:y+29,x-29:x+29]=enhance(ref)
    # Reinstate compact typeset components when part of a dense row.
    n,labels,stats,cent=cv.connectedComponentsWithStats((orig<165).astype('uint8'))
    valid=np.where((stats[:,2]<56)&(stats[:,3]<54)&(stats[:,4]>22)&(stats[:,4]<1300))[0]
    good=np.zeros(n,np.uint8)
    for j in valid:
       x,y=cent[j]
       if any(abs(x-u)<51 and abs(y-v)<68 for r in page['rows'] for u,v in r):continue
       if any(u-8<x<u+w+8 and v-8<y<v+h+8 for u,v,w,h in log['boxes']):continue
       x0,y0,w,h=stats[j,:4]
       near=base[max(0,y0-12):y0+h+12,max(0,x0-140):x0+w+140]
       if np.sum(near<145)>1150:good[j]=1
    k=cv.dilate(good[labels],np.ones((3,3),np.uint8))>0
    base[k]=orig[k]
    if i==1:
       base[:576]=orig[:576]
       base[576:846]=cv.imread('cache3/b1.png',0)[576:846]
    # Re-extract graph bounds from detected axis components, use only source pixels.
    for x,y,w,h in log['boxes']:
       if not (h>365 and w>700 and y>300):continue
       r=np.s_[y-24:y+h+8,x-24:x+w+175]
       g=gray[r].copy()
       prob=cv.resize(scores,(3024,4032))[r]
       n,lab,st,_=cv.connectedComponentsWithStats(cv.morphologyEx(np.uint8(g<210),cv.MORPH_CLOSE,np.ones((5,5),np.uint8)))
       for j,(u,v,dx,dy,area) in enumerate(st[1:],1):
           if dx>78 or dy>90:continue
           roi=prob[v:v+dy,u:u+dx]
           px=roi[lab[v:v+dy,u:u+dx]==j]
           if area<10 or (np.mean(px[:,1])>118 and np.mean(px[:,0])<67):
               sub=g[max(0,v-2):v+dy+2,max(0,u-2):u+dx+2]
               sub[:]=255
       g=continuous(g)
       plots.append((x,y,enhance(g)))
       # Retain the deskew used on the adjacent text.
       fixed=gray.copy();fixed[r]=g
       base[r]=enhance(cv.remap(fixed,mx[r],my[r],cv.INTER_CUBIC,borderMode=cv.BORDER_REPLICATE))
    return scan, base, plots

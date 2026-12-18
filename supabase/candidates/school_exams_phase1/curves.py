import cv2 as cv,numpy as np

def continuous(g):
    """Only for wide ink diagrams. Keep original intensities on sustained paths."""
    h,w=g.shape
    if w/h<2: return g
    ink=np.uint8(g<222)
    # select axes by row / column support
    axis=np.argmax(ink.sum(1)); vert=np.argmax(ink.sum(0))
    if vert>w*.25 or not .25*h<axis<.75*h:return g
    paths=[]
    trace=cv.morphologyEx(ink,cv.MORPH_CLOSE,np.ones((5,5),np.uint8))
    for a in [trace,trace[:,::-1]]:
        m=np.zeros_like(a,dtype=np.float32)
        for x in range(1,w):
            prev=m[:,x-1]
            m[:,x]=(1+np.maximum.reduce([np.roll(prev,d) for d in range(-2,3)]))*a[:,x]
        paths.append(m)
    keep=cv.dilate(np.uint8((paths[0]>32)&(paths[1][:,::-1]>32)),np.ones((5,5),np.uint8))
    y,x=np.indices(g.shape)
    # Exclude labels at axes and rightmost steep branch. Preserve dotted guide.
    guide=np.where(ink[:,w//2:].sum(0)>h*.21)[0]
    stop=w*.655 if not len(guide) else w//2+guide[0]-12
    region=(x>vert+46)&(x<stop)&(abs(y-axis)>6)
    n,lab,stats,_=cv.connectedComponentsWithStats(ink)
    for j,(u,v,dx,dy,area) in enumerate(stats[1:],1):
        if area>45 and dx<=40 and dy<=44 and abs(v-axis)<19 and v>axis:
            region[lab==j]=False
    region |= (x>vert+46)&(x<stop)&(y<axis+5)&(y>axis-25)&(x<w*.31)
    g[region & (keep==0)]=255
    # Reject short spurs without fitting a replacement curve. Preserve axis labels.
    candidates=(region | ((x>vert+46)&(x<w*.31))) & (g<255)
    yy,xx=np.where(candidates)
    band=cv.dilate(np.uint8(g<219),np.ones((9,1),np.uint8))
    supported=np.zeros(len(xx),bool)
    for slope in range(-26,27):
        both=np.ones(len(xx),bool)
        for delta in (-18,-10,10,18):
            both &= band[np.clip(yy+round(slope*delta/18),0,h-1),xx+delta].astype(bool)
        supported |= both
    g[yy[~supported],xx[~supported]]=255
    return g

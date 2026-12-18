"""A single immutable question set can be printed in three formats."""
from pathlib import Path
from decimal import Decimal
import os
import typst
import fitz
from exam_typeset import frag, txt, math


def block(q,two):
    n = int(q['number'])
    score = Decimal(q['points'])
    if not score.is_finite() or not 0<score<=100:
        raise ValueError('score')
    head = f'''#block(breakable:false,width:100%)[
#grid(columns:(auto,1fr,auto),column-gutter:8pt,align:horizon,
 [#text(size:14pt,weight:"bold",fill:accent)[{n:02}]],
 [#line(length:100%,stroke:.4pt+muted)],
 [#text(size:9pt,weight:"medium",fill:accent)[{score:f}점]])
#v(2mm)
'''
    s = head + frag(q['stem']) + '\n'
    if q.get('graph'):
        width = 80 if two else 96
        s += f'#align(center,image("assets/plot{n}.png",width:{width}mm,height:{57 if two else 43}mm,fit:"contain"))\n'
    for key in ('conditions','statements'):
        if not q[key]:
            continue
        s += '#v(1.5mm)\n#block(width:100%,stroke:.6pt+muted,inset:(x:9pt,y:8pt),radius:2pt)[\n'
        if key=='statements':
            s += '#align(center)[#text(size:9pt,weight:"bold")[〈보기〉]]\n'
        s += '#grid(columns:(1fr,),row-gutter:13pt,'+','.join('['+frag(row)+']' for row in q[key])+')]\n'
    cols = 3 if len(q['statements'])>3 or len(q['choices'])>5 else 5
    if len(q['choices'])!=5:
        raise ValueError('choice count')
    opts = ['['+c+' #h(1pt) '+(math(v['latex']) if 'latex' in v else txt(v['text']))+']'
            for c,v in zip('①②③④⑤',q['choices'])]
    s += f'#v(2mm)\n#grid(columns:(1fr,)*{cols},row-gutter:7pt,'+','.join(opts)+')\n]\n'
    return s


def render_set(data,out,columns=2,selected=None):
    two = columns==2
    meta = data['source']
    prefix = 'AI_Digital_v4_'+str(columns)+'column' if not selected else 'Selected_v4'
    subject = txt(meta.get('subject') or '과목 확인 필요')
    label = txt('   '.join([str(meta.get('school') or ''),str(meta.get('year') or '')+'학년도',
                            str(meta.get('grade') or '')+'학년',str(meta.get('semester') or '')+'학기',
                            str(meta.get('title') or '')]))
    paper = f'''#let accent=rgb("174a50")
#let muted=rgb("acbdbc")
#set text(font:("Apple SD Gothic Neo","Noto Sans KR"),size:{10.6 if two else 11.6}pt,lang:"ko",fill:rgb("182428"))
#show math.equation: set text(size:{11.4 if two else 12.4}pt)
#set par(leading:.74em,spacing:5pt)
#set page(paper:"a4",margin:(x:{13 if two else 18}mm,top:26mm,bottom:20mm),
header-ascent:30%,header: [
#grid(columns:(1fr,auto),align:horizon,[#text(size:9pt)[{label}]],[#text(weight:"bold",fill:accent,size:14pt)[{subject}]])
#line(length:100%,stroke:.9pt+accent)],
footer:context [#line(length:100%,stroke:.4pt+muted)
#text(size:8pt,fill:accent)[내신 LAB   /   비공개 검토용 #h(1fr) #counter(page).display("1 / 1",both:true)]])
'''
    groups = [[q for q in data['questions'] if q['page']==i] for i in range(1,meta['pages']+1)]
    if selected:
        groups=[[next(q for q in data['questions'] if q['number']==n)] for n in selected]
    for i,qs in enumerate(groups):
        if i:
            paper+='#pagebreak()\n'
        if not qs or any(q.get('tables') for q in qs):
            raise ValueError('review layout')
        if two and len(qs)>1:
            split=(len(qs)+1)//2
            paper+='#grid(columns:(1fr,1pt,1fr),column-gutter:4.5mm,'
            for j,group in enumerate([qs[:split],qs[split:]]):
                if j:
                    paper+=',[#line(angle:90deg,length:247mm,stroke:.45pt+muted)],'
                paper+='[#block(height:248mm,width:100%)[\n'
                paper+='#v(1fr)\n'.join(block(q,two) for q in group)+'#v(.88fr)\n]]'
            paper+=')\n'
        else:
            paper+='#v(1fr)\n'.join(block(q,False) for q in qs)+'#v(.72fr)\n'
    path=out/(prefix+'.pdf')
    typst.compile(paper.encode(),root=str(out.resolve()),output=str(path),
                  font_paths=[str(Path(os.environ['SCHOOL_PDF_FONT']).parent)])
    with fitz.open(str(path)) as doc:
        if len(doc)!=len(groups):
            raise ValueError('pagination')
        for p,qs in zip(doc,groups):
            if any(p.get_text().count(c)!=len(qs) for c in '①②③④⑤'):
                raise ValueError('missing choice')
    return path

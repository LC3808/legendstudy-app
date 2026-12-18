"""Constrained LaTeX subset for polynomial school paper review, no untrusted Typst."""
import os,json,re
from decimal import Decimal
from pathlib import Path
from essay_lab.school_content_v2 import inline_math

def math(s):
    s=inline_math(s).replace('\\,',' ')
    if not re.fullmatch(r"[A-Za-z0-9,(){}^_+\-=<>/ |\\\[\]'.]+",s):raise ValueError(s)
    s=re.sub(r'\\frac\{([^{}]+)\}\{([^{}]+)\}',r' frac(\1,\2) ',s)
    s=re.sub(r'([_^])\{(-?\w+)\}',r'\1(\2)',s)
    s=s.replace('\\{','{').replace('\\}','}')
    for a,b in [('leq','<='),('geq','>='),('infty','infinity'),('alpha','alpha'),('beta','beta'),('int','integral')]:
        s=s.replace('\\'+a,' '+b+('' if a=='int' else ' '))
    s=s.replace('m/s','"m/s"')
    s=re.sub(r'(?<=[a-zA-Z])(?=[a-zA-Z])',' ',s) if not any(c in s for c in ['frac','integral','infinity','alpha','beta']) else s
    s=re.sub(r'(?<![a-zA-Z])([a-z])([a-z])(?=[^a-zA-Z]|$)',r'\1 \2',s)
    if s.count('|')%2 or '\\' in s:raise ValueError(s)
    s=re.sub(r'\|([^|]+)\|',r' abs(\1) ',s)
    if re.search(r'\b[a-zA-Z]{2,}\b',re.sub('frac|integral|infinity|abs|alpha|beta','',s)):raise ValueError(s)
    return '#box[$'+s.strip()+'$]'

def txt(s):
    return '#text('+json.dumps(s,ensure_ascii=False)+')'

def frag(blocks):
    return ''.join(math(b['latex']) if 'latex' in b else txt(b['text']) for b in blocks)

def question(q,two=False):
    n=int(q['number'])
    body=frag(q['stem'])
    pt=Decimal(q['points'])
    if not pt.is_finite() or not 0<pt<=100:raise ValueError('points')
    w=7 if two else 10
    mark=f'#text(size:{12 if two else 14}pt,weight:"bold",fill:accent)[{n:02}]'
    score=f'#text(size:8pt,fill:accent)[{pt:.1f}점]'
    s=f'#grid(columns:({w}mm,1fr), [{mark}], [{body} #h(1fr) #box[{score}]])\n'
    if q.get('graph'):
        height=(43 if two else 50) if len(q['statements'])>3 else (33 if two else 39)
        s+=f'#align(center,image("assets/plot{n}.png",height:{height}mm))\n'
    for field in ('conditions','statements'):
        b=q[field]
        if not b:continue
        s+='#block(width:100%,inset:6pt,stroke:.55pt+rgb("879799"),radius:2pt)[#set text(size:'+('9pt' if two else '10pt')+')\n'
        if field=='statements':s+='#align(center)[*〈보기〉*]\n'
        s+=('\n#linebreak()\n'.join(frag(a) for a in b))+']\n'
    cols=3 if len(q['statements'])>3 else 5
    if len(q['choices'])!=5:raise ValueError('choices')
    parts=['['+c+' '+(math(o['latex']) if 'latex' in o else txt(o['text']))+']' for c,o in zip('①②③④⑤',q['choices'])]
    return s+f'#v(1.5mm)\n#pad(left:{w}mm)[#grid(columns:(1fr,)*{cols},row-gutter:4pt,'+','.join(parts)+')]\n'

def render(data,out,two=False):
    import typst
    out=Path(out)
    m=data['source']
    title=txt(f"{m['school']}    {m['year']}학년도 {m['grade']}학년 {m['semester']}학기 {m['title']}")
    subject=txt(m['subject'])
    paper='''#set text(font:("Apple SD Gothic Neo","Noto Sans KR"),lang:"ko",fill:rgb("17262d"))
#let accent=rgb("135554")
#set par(leading:.60em)
'''
    paper+=f'#let examtitle = {title[1:]}\n#let examsubject = {subject[1:]}\n'
    if two:
        paper+='''#set page(paper:"a4",margin:(x:10mm,top:13mm,bottom:21mm),footer:context [#line(length:100%,stroke:.4pt+rgb("9cb9ba")) #set text(size:8pt,fill:accent); #examtitle #h(1fr) #examsubject   #h(6mm) #counter(page).display("1 / 1",both:true)])
#set text(size:10pt)
'''
    else:
        paper+=f'''#set page(paper:"a4",margin:(x:16mm,top:25mm,bottom:21mm), header:context [#set text(size:9pt,fill:accent)
*{title}* #h(1fr) *{subject}*
#line(length:100%,stroke:.7pt+accent)],footer:context [#line(length:100%,stroke:.4pt+rgb("9cb9ba"))
#text(size:8pt,fill:accent)[비공개 검토용   ·   원문 판독본    #h(1fr) #counter(page).display() / {int(m['pages'])}]])
#set text(size:11.5pt)
'''
    for i in range(1,int(m['pages'])+1):
        qs=[q for q in data['questions'] if q['page']==i]
        if any(q.get("tables") for q in qs):raise ValueError("unsupported table")
        if i>1:paper+='#pagebreak()\n'
        if not two:
            if i==1:
                total=sum(Decimal(q['points']) for q in data['questions'])
                paper+=f'#text(size:19pt,weight:"bold")[{subject}] #h(1fr) 선택형 {len(data["questions"])}문항   ·   {total:g}점\n#v(6mm)\n'
            paper+='\n#v(1fr)\n#line(length:100%,stroke:.4pt+rgb("c5d3d5"))\n#v(3mm)\n'.join(question(q) for q in qs)
            paper+='#v(.4fr)\n'
        else:
            if i==1:paper+='#image("assets/head.png",width:100%)\n'
            paper+='#grid(columns:(1fr,1pt,1fr),column-gutter:4mm,'
            for side in (0,1):
                group=[q for q in qs if (q['box'][0]>1300)==bool(side)]
                parts=[question(q,True) for q in group]
                if i==1 and not side:parts.insert(0,'#image("assets/guide.png",width:100%)\n')
                paper+=f'[ #block(height:{216 if i==1 else 255}mm,width:100%)[\n'
                if i==1 and not side:paper+=parts.pop(0)
                paper+='#v(1fr)\n'.join(parts)+'#v(.80fr)\n'
                if not group and i==int(m['pages']):paper+='#image("assets/notice.png",width:100%)\n'
                paper+=']]'
                if not side:paper+=',[#line(angle:90deg,length:215mm,stroke:.35pt+rgb("9eabad"))],'
            paper+=')\n'
    name='Hybrid_Clean' if two else 'AI_Digital'
    path=out/(name+'.typ');path.write_text(paper)
    try:typst.compile(str(path),root=str(out.resolve()),output=str(out/(name+'.pdf')),font_paths=[str(Path(os.environ['SCHOOL_PDF_FONT']).parent)])
    except Exception as e:print(e.diagnostic[:550]);raise

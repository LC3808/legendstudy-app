"""A4 print renderer for the shared school content contract.
Noto Sans KR TrueType is explicitly supplied; no remote fetch in the renderer.
Only server-held diagram assets and bounded mathtext are supported, never URLs.
"""
from io import BytesIO
from hashlib import sha256
from pathlib import Path
import os
from threading import RLock
from uuid import uuid4
from xml.sax.saxutils import escape

from .live_worker import require
from .school_content_v2 import SUBJECTS, validate_paper, inline_math

FONT_URL='https://raw.githubusercontent.com/google/fonts/main/ofl/notosanskr/NotoSansKR%5Bwght%5D.ttf'
LICENSE_URL='https://raw.githubusercontent.com/google/fonts/main/ofl/notosanskr/OFL.txt'
RENDERER='school-a4-ko-v2'
_FONT_LOCK=RLock()


def ready():
    try:
        import reportlab, matplotlib, fontTools
        return Path(os.environ.get('SCHOOL_PDF_FONT','/private/tmp/legendstudy-school-pdf-fonts/NotoSansKR.ttf')).is_file()
    except ImportError:return False


def font_name():
    with _FONT_LOCK:return _font_name()


def _font_name():
    from fontTools.ttLib import TTFont as FontFace
    from fontTools.varLib.instancer import instantiateVariableFont
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    source=Path(os.environ.get('SCHOOL_PDF_FONT','/private/tmp/legendstudy-school-pdf-fonts/NotoSansKR.ttf'))
    require(source.is_file(),'KOREAN_FONT_REQUIRED')
    key=sha256(source.read_bytes()).hexdigest()[:16];name='NotoSansKR-'+key
    if name not in pdfmetrics.getRegisteredFontNames():
        cache=Path(os.environ.get('SCHOOL_PDF_CACHE','/private/tmp/legendstudy-school-pdf-cache'));cache.mkdir(parents=True,exist_ok=True)
        static=cache/(key+'-regular.ttf')
        if not static.exists():
            face=FontFace(source)
            if 'fvar' in face:face=instantiateVariableFont(face,{'wght':400},inplace=True)
            temporary=cache/(key+'-'+str(uuid4())+'.ttf')
            face.save(temporary)
            os.replace(temporary,static)
        pdfmetrics.registerFont(TTFont(name,str(static)))
    return name


def diagram_bytes():
    from PIL import Image,ImageDraw
    image=Image.new('RGB',(800,240),'white');d=ImageDraw.Draw(image)
    d.line((35,200,760,200),fill='#475569',width=5)
    d.rounded_rectangle((200,65,480,155),radius=15,fill='#EFF6FF',outline='#2563EB',width=5)
    for x in [250,425]:d.ellipse((x-27,140,x+27,194),fill='#17233B')
    d.line((520,95,700,95),fill='#2563EB',width=6);d.polygon([(700,95),(670,80),(670,110)],fill='#2563EB')
    out=BytesIO();image.save(out,format='PNG');return out.getvalue()


def render_paper(paper,sources,*,answers=False,validation_mode="fixture"):
    require(validation_mode in ("fixture","model_reviewed"),"VALIDATION_MODE")
    reviewed=validation_mode=="model_reviewed"
    validate_paper(paper,sources)
    from reportlab.lib import colors
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import ParagraphStyle
    from reportlab.platypus import SimpleDocTemplate,Paragraph,Spacer,PageBreak,Table,TableStyle,Image,KeepTogether,Flowable
    from reportlab.pdfgen.canvas import Canvas
    from matplotlib.mathtext import math_to_image
    from matplotlib.font_manager import FontProperties
    from pypdf import PdfReader
    face=font_name();out=BytesIO();width,height=A4
    body=ParagraphStyle('body',fontName=face,fontSize=10.5,leading=17,wordWrap='CJK',textColor=colors.HexColor('#17233B'),spaceAfter=8)
    heading=ParagraphStyle('heading',parent=body,fontSize=16,leading=23,spaceAfter=16)
    itemstyle=ParagraphStyle('item',parent=body,fontSize=11.5,leading=18,spaceBefore=14,spaceAfter=8)
    caption=ParagraphStyle('caption',parent=body,fontSize=8,leading=12,textColor=colors.HexColor('#64748B'))
    role='정답·해설' if answers else '문제지';page_map={}
    class Document(SimpleDocTemplate):
        def afterFlowable(self,flowable):
            if getattr(flowable,'question_id',None):page_map[flowable.question_id]=self.page
    class NumberedCanvas(Canvas):
        def __init__(self,*a,**k):super().__init__(*a,**k);self.states=[]
        def showPage(self):self.states.append(dict(self.__dict__));self._startPage()
        def save(self):
            total=len(self.states)
            for state in self.states:
                self.__dict__.update(state);self.setFont(face,8);self.setFillColor(colors.HexColor('#64748B'))
                self.drawString(42,25,'비공개 모델 검수자료 · 교과 전문가 검토 대기 · 공개 금지' if reviewed else '독립 제작 검수자료 · 실제 기출 / 모델 의미 검증 완료 아님')
                self.drawRightString(width-42,25,f'{self._pageNumber} / {total}');Canvas.showPage(self)
            Canvas.save(self)
    class Graph(Flowable):
        def __init__(self,g):super().__init__();self.g=g;self.width=440;self.height=180
        def draw(self):
            c=self.canv;g=self.g;x0,y0=55,35;w,h=310,110;points=g['points']
            xs=[p[0] for p in points];ys=[p[1] for p in points]
            xmin,xmax=min(0,min(xs)),max(xs);ymin,ymax=min(0,min(ys)),max(ys)
            require(xmax>xmin and ymax>ymin,'GRAPH_ZERO_RANGE')
            c.setFont(face,8);c.setFillColor(colors.HexColor('#17233B'));c.drawString(x0,160,g['title'])
            c.setStrokeColor(colors.HexColor('#475569'));c.line(x0,y0,x0+w,y0);c.line(x0,y0,x0,y0+h)
            c.drawString(x0+w+8,y0-4,g['x_label']);c.drawString(4,y0+h+10,g['y_label'])
            for n in range(4):
                xv=xmin+(xmax-xmin)*n/3;yv=ymin+(ymax-ymin)*n/3
                c.drawCentredString(x0+w*n/3,y0-14,f'{xv:g}');c.drawRightString(x0-7,y0+h*n/3-3,f'{yv:g}')
            c.setStrokeColor(colors.HexColor('#2563EB'));c.setLineWidth(1.8)
            coordinates=[(x0+(x-xmin)*w/(xmax-xmin),y0+(y-ymin)*h/(ymax-ymin)) for x,y in points]
            for a,b in zip(coordinates,coordinates[1:]):c.line(*a,*b)
            for x,y in coordinates:c.circle(x,y,2.5,fill=1)
    def para(value,style=body):return Paragraph(escape(value).replace('\n','<br/>'),style)
    def blocks(values):
        rendered=[]
        for b in values:
            if b['kind']=='text':rendered.append(para(b['text']))
            elif b['kind']=='math':
                raw=BytesIO();math_to_image('$'+inline_math(b['latex'])+'$',raw,prop=FontProperties(size=16),dpi=300,format='png',color='#17233B')
                raw.seek(0);from PIL import Image as Raster
                with Raster.open(raw) as img:iw,ih=img.size
                raw.seek(0);scale=min(1,430/(iw*72/300));rendered.append(Image(raw,width=iw*72/300*scale,height=ih*72/300*scale,hAlign='LEFT'));rendered.append(Spacer(1,12))
            elif b['kind']=='table':
                v=b['table'];rows=[[para(cell,caption if i==0 else body) for cell in row] for i,row in enumerate([v['headers'],*v['rows']])]
                table=Table(rows,colWidths=[470/len(v['headers'])]*len(v['headers']),repeatRows=1,hAlign='LEFT')
                table.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),colors.HexColor('#EFF6FF')),('BOX',(0,0),(-1,-1),0.6,colors.HexColor('#A6B4C7')),('INNERGRID',(0,0),(-1,-1),0.4,colors.HexColor('#CBD5E1')),('VALIGN',(0,0),(-1,-1),'TOP'),('LEFTPADDING',(0,0),(-1,-1),10),('TOPPADDING',(0,0),(-1,-1),8),('BOTTOMPADDING',(0,0),(-1,-1),6)]))
                rendered += [table,Spacer(1,12)]
            elif b['kind']=='graph':rendered.append(Graph(b['graph']))
            else:
                require(b['asset_id']=='cart-diagram','IMAGE_ASSET_UNAVAILABLE')
                rendered += [Image(BytesIO(diagram_bytes()),width=280,height=84,hAlign='LEFT'),para('그림: 일정한 방향으로 움직이는 수레 (독립 제작)',caption)]
        return rendered
    story=[];passages={p['id']:p for p in paper['passages']};printed=set();prior=None
    for q in paper['items']:
        if q['subject']!=prior:
            if prior is not None:story.append(PageBreak())
            prior=q['subject'];story += [para(f'레전드스터디+ | {SUBJECTS[prior]} 응용 {role}',heading),para('독립 제작 원본 · 정답 비공개 풀이와 독립 모델 검수 통과 · 전문가 검토 대기' if reviewed else '독립 제작 검수용 · 출제 의도와 정답의 모델 검증은 아직 실행하지 않았습니다.',caption),Spacer(1,8)]
        if not answers and q['passage_id'] and q['passage_id'] not in printed:
            shared=[i['number'] for i in paper['items'] if i['passage_id']==q['passage_id']];printed.add(q['passage_id'])
            story += [para(f"[{', '.join(map(str,shared))}번 공통 지문]",itemstyle),*blocks(passages[q['passage_id']]['blocks']),Spacer(1,8)]
        title=para(f"{q['number']}번  {'정답 '+q['answer'] if answers else '['+str(q['points'])+'점]'}",itemstyle);title.question_id=q['id']
        content=[title]
        if answers:
            content += [para('평가 요소: '+q['objective']),*blocks(q['explanation']),para('검증 범위: 독립 풀이 일치 및 모델 8항목 점검. 교과 전문가·난도 검토 미완료.' if reviewed else '검증 범위: 고정 참조 답안 일치 및 지원되는 계산 검산. 모델 의미 검증 미실행.',caption)]
        else:
            content += blocks(q['stem'])
            content += [para(f"{c['id']}) {c['text']}") for c in q['choices']]
        story.append(KeepTogether(content));story.append(Spacer(1,14))
    doc=Document(out,pagesize=A4,rightMargin=42,leftMargin=42,topMargin=36,bottomMargin=47,title=f'레전드스터디 응용 {role}',author='LegendStudy',subject='Independent authored QA; Noto Sans KR OFL embedded; no paid AI')
    doc.build(story,canvasmaker=NumberedCanvas)
    raw=out.getvalue();reader=PdfReader(BytesIO(raw));require(1<=len(reader.pages)<=40,'PDF_PAGE_LIMIT')
    require(len(page_map)==len(paper['items']),'PDF_ITEM_PAGE_MAP')
    return dict(bytes=raw,page_count=len(reader.pages),item_pages=page_map,sha256=sha256(raw).hexdigest(),renderer=RENDERER)

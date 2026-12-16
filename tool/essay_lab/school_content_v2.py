"""Versioned, bounded school content contract. No model or network calls.
Independent authored fixtures are educational QA inputs, not official exams.
"""
from copy import deepcopy
from dataclasses import dataclass
from fractions import Fraction
from hashlib import sha256
import math

from .live_worker import Invalid, require, shape, text, digest

SUBJECTS = {'korean':'국어','english':'영어','math':'수학','social':'사회','science':'과학'}
CHECKER = 'school-content-structural-reference-v2'
SCHEMA = 'school-content-v2'


def block(kind, **values):
    return dict(kind=kind, text=None, latex=None, table=None, graph=None, asset_id=None) | values


@dataclass(frozen=True)
class SchoolQuestion:
    id: str
    number: int
    source_id: str
    subject: str
    objective: str
    points: int
    passage_id: str | None
    stem: tuple
    choices: tuple
    answer: str
    explanation: tuple
    evidence: tuple

    @classmethod
    def parse(cls, value):
        shape(value, 'id number source_id subject objective points passage_id stem choices answer explanation evidence')
        for key in ('id','source_id','objective','answer'): text(value[key],500)
        require(value['subject'] in SUBJECTS, 'SUBJECT')
        require(type(value['number']) is int and 1 <= value['number'] <= 50 and
                type(value['points']) is int and 1 <= value['points'] <= 10, 'NUMBER_POINTS')
        require(value['passage_id'] is None or isinstance(value['passage_id'],str), 'PASSAGE_ID')
        require(isinstance(value['choices'],list) and 2 <= len(value['choices']) <= 5, 'CHOICES')
        ids=set(); labels=set()
        for choice in value['choices']:
            shape(choice,'id text');text(choice['id'],20);text(choice['text'],1000)
            require(choice['id'] not in ids and choice['text'].strip() not in labels, 'DUPLICATE_CHOICE')
            ids.add(choice['id']);labels.add(choice['text'].strip())
        require(value['answer'] in ids, 'ANSWER_CHOICE')
        require(isinstance(value['evidence'],list) and 1 <= len(value['evidence']) <= 10,'EVIDENCE')
        for evidence in value['evidence']: text(evidence,2000)
        validate_blocks(value['stem']);validate_blocks(value['explanation'])
        return cls(**{**value,'stem':tuple(value['stem']),'choices':tuple(value['choices']),
                      'explanation':tuple(value['explanation']),'evidence':tuple(value['evidence'])})


def inline_math(value):
    '''Strip only paired presentation delimiters, never filter away commands.'''
    import re
    value=value.strip()
    for left,right in (('$$','$$'),('$','$'),(r'\(',r'\)'),(r'\[',r'\]')):
        if value.startswith(left) and value.endswith(right):
            value=value[len(left):-len(right)].strip()
            break
    require(bool(value) and len(value)<=500 and '$' not in value
            and not any(ord(c)<32 for c in value),'UNSAFE_MATH')
    # MathText requires the full inequality names and has no text-style fraction.
    aliases={'le':'leq','ge':'geq','tfrac':'frac','dfrac':'frac'}
    value=re.sub(r'\\([A-Za-z]+)',lambda m:'\\'+aliases.get(m[1],m[1]),value)
    allowed=set('frac sqrt times div cdot pm mp le leq ge geq ne neq approx equiv infty pi theta alpha beta gamma Delta sum prod int lim sin cos tan log ln left right overline vec angle triangle parallel perp circ in notin subset cup cap to rightarrow ldots cdots'.split())
    require(all(token in allowed for token in re.findall(r'\\([A-Za-z]+)',value)),'UNSAFE_MATH')
    return value


def validate_blocks(blocks):
    require(isinstance(blocks,(list,tuple)) and 1 <= len(blocks) <= 12,'BLOCKS')
    for b in blocks:
        shape(b,'kind text latex table graph asset_id')
        require(b['kind'] in ('text','math','table','graph','image'),'BLOCK_KIND')
        key={'math':'latex','image':'asset_id'}.get(b['kind'],b['kind'])
        require(all(v is None for k,v in b.items() if k not in ('kind',key)),'BLOCK_FIELDS')
        if key in ('text','latex','asset_id'):
            text(b[key],3000 if key=='text' else 500)
            require(bool(b[key].strip()),'EMPTY_BLOCK')
        if key=='latex':
            inline_math(b[key])
            require(not any(x in b[key] for x in ('\\input','\\include','\\write','\\href','\\url','\\newcommand','\\def','\\begin')),'UNSAFE_MATH')
        if key=='table':
            t=b[key];shape(t,'headers rows');require(isinstance(t['headers'],list) and 1<=len(t['headers'])<=6,'TABLE_COLUMNS')
            require(isinstance(t['rows'],list) and 1<=len(t['rows'])<=20,'TABLE_ROWS')
            for row in [t['headers'],*t['rows']]:
                require(isinstance(row,list) and len(row)==len(t['headers']),'TABLE_RAGGED')
                for cell in row:text(cell,150)
        if key=='graph':
            g=b[key];shape(g,'title x_label y_label points')
            for k in ('title','x_label','y_label'):text(g[k],120)
            require(isinstance(g['points'],list) and 2<=len(g['points'])<=30,'GRAPH_POINTS')
            for point in g['points']:
                require(isinstance(point,list) and len(point)==2 and all(type(n) in (int,float) and math.isfinite(n) and abs(n)<100000 for n in point),'GRAPH_NUMBER')
            require(len({p[0] for p in g['points']})==len(g['points']),'GRAPH_X_DUPLICATE')


def validate_paper(paper, sources):
    shape(paper,'schema_version analyses passages items')
    require(paper['schema_version']==2,'SCHEMA_VERSION')
    require(isinstance(paper['analyses'],list) and 1<=len(paper['analyses'])<=5,'ANALYSES')
    allowed={s['id']:s for s in sources};seen=set()
    for analysis in paper['analyses']:
        shape(analysis,'source_id source_sha256 evaluated_skills intent')
        require(analysis['source_id'] in allowed and analysis['source_id'] not in seen,'ANALYSIS_SOURCE')
        seen.add(analysis['source_id']);require(analysis['source_sha256']==allowed[analysis['source_id']]['sha256'],'ANALYSIS_HASH')
        text(analysis['intent'],1000);require(isinstance(analysis['evaluated_skills'],list) and 1<=len(analysis['evaluated_skills'])<=5,'OBJECTIVES')
        for skill in analysis['evaluated_skills']:text(skill,200)
    require(seen==set(allowed),'ANALYSIS_COVERAGE')
    passages={}
    require(isinstance(paper['passages'],list) and len(paper['passages'])<=10,'PASSAGES')
    for passage in paper['passages']:
        shape(passage,'id source_id blocks');require(passage['source_id'] in allowed and passage['id'] not in passages,'PASSAGE_SOURCE')
        validate_blocks(passage['blocks']);passages[passage['id']]=passage
    require(isinstance(paper['items'],list) and 1<=len(paper['items'])<=20,'ITEM_COUNT')
    ids=set()
    for number,item in enumerate(paper['items'],1):
        q=SchoolQuestion.parse(item)
        require(q.number==number and q.id not in ids and q.source_id in allowed and allowed[q.source_id]['subject_code']==q.subject,'ITEM_IDENTITY')
        ids.add(q.id)
        require(q.passage_id is None or (q.passage_id in passages and passages[q.passage_id]['source_id']==q.source_id),'PASSAGE_LINK')
        for b in (*q.stem,*q.explanation):
            if b['kind']=='image':require(b['asset_id'] in allowed[q.source_id].get('asset_ids',[]),'IMAGE_SOURCE')
    return paper


def fixture_sources():
    entries=[
      ('korean','글의 핵심 내용과 표현 효과','마을 도서관은 밤에도 문을 연다. 주민들은 퇴근 후 책을 읽고, 아이들은 조용한 공간에서 공부한다. 개관 시간을 늘린 뒤 저녁 방문자가 증가했다.'),
      ('english','글의 목적과 세부 정보','Mina started a small seed library. Neighbors borrow seeds in spring and return new seeds after the harvest. The project helps local families grow more plants and share knowledge.'),
      ('math','이차방정식의 근과 계수','이차방정식 x² - 5x + 6 = 0의 두 근과 계수의 관계를 이해한다.'),
      ('social','자료 변화율과 비율 해석','독립 제작 자료: 가상 마을의 대중교통 이용자는 2025년 100명, 2026년 120명이다. 2026년 전체 이동 인원은 200명이다.'),
      ('science','등속 운동 그래프와 단위','독립 제작 실험: 수레는 0초에 0m, 1초에 2m, 2초에 4m, 3초에 6m 위치에 있다. 방향은 일정하다.'),
    ]
    return [dict(id='authored-'+key,occurrence_id='independent-created-20261212',revision=1,content_revision=2,
                 rights=dict(revision=1,generation=True,private_share=True,basis='independently_authored_fixture',public_release=False),
                 sha256=sha256(body.encode()).hexdigest(),page=1,number=i,subject=SUBJECTS[key],subject_code=key,
                 scope=intent,text=body,asset_ids=['cart-diagram'] if key=='science' else [],synthetic=True,
                 provenance=dict(created_at='2026-12-12',source_type='independently_authored',external_exam_used=False))
            for i,(key,intent,body) in enumerate(entries,1)]


def _question(source,n,stem,choices,answer,explanation,evidence,passage=None,blocks=()):
    return dict(id=f"{source['id']}-q{n}",number=n,source_id=source['id'],subject=source['subject_code'],objective=source['scope'],points=2,
                passage_id=passage,stem=[block('text',text=stem),*blocks],choices=[dict(id=str(i),text=t) for i,t in enumerate(choices,1)],
                answer=str(answer),explanation=[block('text',text=explanation)],evidence=[evidence])


def authored_paper(sources=None, count=None):
    sources=deepcopy(sources or fixture_sources());out=dict(schema_version=2,analyses=[],passages=[],items=[])
    for s in sources:
        key=s['subject_code'];pid='passage-'+key
        out['analyses'].append(dict(source_id=s['id'],source_sha256=s['sha256'],evaluated_skills=[s['scope']],intent=s['scope']))
        if key in ('korean','english'):
            out['passages'].append(dict(id=pid,source_id=s['id'],blocks=[block('text',text=s['text'])]))
        if key=='korean':
            qs=[_question(s,1,'윗글의 중심 내용으로 가장 적절한 것은?', ['개관 시간 확대가 주민의 도서관 이용을 돕는다.','도서관에서 책을 빌리는 사람이 사라졌다.','도서관이 낮 시간 운영을 중단했다.','모든 주민이 도서관에서 근무한다.'],1,'퇴근 후 이용과 저녁 방문자 증가가 개관 시간 확대의 효과를 뒷받침한다.',s['text'],pid),
                _question(s,2,'윗글에서 확인할 수 있는 사실은?', ['저녁 방문자가 증가했다.','이용 요금을 두 배로 올렸다.','도서관에 책이 한 권도 없다.','주민은 주말에만 방문한다.'],1,'마지막 문장에 저녁 방문자 증가가 직접 제시되어 있다.','저녁 방문자가 증가했다.',pid)]
        elif key=='english':
            qs=[_question(s,1,'What is the main purpose of the seed library?', ['To help neighbors grow plants and share knowledge.','To sell only imported vegetables.','To stop neighbors from gardening.','To replace all books with flowers.'],1,'The final sentence explains the purpose: growing plants and sharing knowledge.','The project helps local families grow more plants and share knowledge.',pid),
                _question(s,2,'When do neighbors return new seeds?', ['After the harvest.','Before borrowing seeds.','Every winter morning.','Only when the library closes.'],1,'The passage states that new seeds are returned after the harvest.','return new seeds after the harvest',pid)]
        elif key=='math':
            qs=[_question(s,1,'다음 이차방정식의 두 근의 합은?', ['2','3','5','6'],3,'근과 계수의 관계에서 두 근의 합은 -(-5)/1 = 5이다.','quadratic_sum',blocks=[block('math',latex=r'x^2-5x+6=0')]),
                _question(s,2,'다음 식을 인수분해한 결과로 옳은 것은?', ['(x-2)(x-3)','(x+2)(x+3)','(x-1)(x-6)','(x-2)(x+3)'],1,'2+3=5, 2×3=6이므로 (x-2)(x-3)이다. 전개하면 원래 식과 일치한다.','quadratic_factor',blocks=[block('math',latex=r'x^2-5x+6'),block('math',latex=r'x=\frac{5\pm\sqrt{25-24}}{2}')])]
        elif key=='social':
            table=block('table',table=dict(headers=['연도','대중교통 이용자(명)'],rows=[['2025','100'],['2026','120']]))
            qs=[_question(s,1,'표에서 2025년 대비 2026년 대중교통 이용자의 증가율은?', ['10%','20%','30%','120%'],2,'증가율은 (120-100)/100×100 = 20%이다. 증가한 인원 20명과 증가율 20%를 구분한다.','percent_change',blocks=[table]),
                _question(s,2,'2026년 전체 이동 인원이 200명일 때 대중교통 이용자의 비율은?', ['40%','50%','60%','80%'],3,'120/200×100 = 60%이다. 전체 인원과 대중교통 이용자를 같은 연도로 맞춘다.','share',blocks=[table])]
        else:
            graph=block('graph',graph=dict(title='수레의 위치-시간 관계',x_label='시간(s)',y_label='위치(m)',points=[[0,0],[1,2],[2,4],[3,6]]))
            qs=[_question(s,1,'그래프의 수레가 움직이는 속력은?', ['1 m/s','2 m/s','3 m/s','6 m/s'],2,'속력은 이동 거리/시간이다. 6m를 3초 동안 이동했으므로 2m/s이다.','speed',blocks=[graph]),
                _question(s,2,'같은 운동이 계속될 때 5초 후 수레의 위치는?', ['5 m','6 m','10 m','12 m'],3,'일정한 속력 2m/s에 5초를 곱하면 10m이다. 출발 위치는 0m이다.','distance',blocks=[block('image',asset_id='cart-diagram'),block('math',latex=r'd=vt')])]
        out['items'].extend(qs)
    if count is not None:out['items']=out['items'][:count]
    for n,q in enumerate(out['items'],1):q['number']=n
    return validate_paper(out,sources)


def validate_fixture_reference(paper,sources):
    validate_paper(paper,sources)
    reference=authored_paper(sources)
    expected={q['id']:q for q in reference['items']}
    require(paper['passages']==reference['passages'],'PASSAGE_REFERENCE_CHANGED')
    for q in paper['items']:
        require(q['id'] in expected,'UNVERIFIED_FIXTURE_ITEM')
        # Exact authored-reference check prevents arbitrary prose from inheriting
        # fixture approval. It is NOT independent model semantic validation.
        normalized=dict(q,number=expected[q['id']]['number'])
        require(normalized==expected[q['id']],'FIXTURE_REFERENCE_CHANGED')
    for q in paper['items']:
        values={c['id']:c['text'] for c in q['choices']}
        fact=q['evidence'][0]
        numeric={'quadratic_sum':str(Fraction(5,1)), 'percent_change':f'{int(Fraction(120-100,100)*100)}%',
                 'share':f'{int(Fraction(120,200)*100)}%', 'speed':f'{int(Fraction(6,3))} m/s', 'distance':'10 m'}
        if fact in numeric:
            require([k for k,v in values.items() if v==numeric[fact]]==[q['answer']],'ANSWER_NOT_UNIQUE')
        if fact=='quadratic_factor':
            require(values[q['answer']]=='(x-2)(x-3)' and (2+3,2*3)==(5,6),'FACTOR_INVALID')
    return dict(checker=CHECKER,status='fixture_checked',deterministic='passed',
                model_semantic='not_run',human_subject_review='not_run',publication_allowed=False,
                scope='authored_reference_and_bounded_numeric_checks')

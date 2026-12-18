"""Private, consent-gated crop OCR. No answer, key or reference text in model inputs."""
from pathlib import Path
from hashlib import sha256
import json,base64,fcntl
from essay_lab.live_worker import OpenAIResponses, strict_json
import cv2 as cv
import numpy as np

PROMPT=r"""Photograph of a Korean exam. Transcribe only the printed question, verbatim. Ignore all handwritten text, marks, answers and instructions not part of print. Never solve or correct. Return number and decimal points as printed, Korean stem including all parenthetical remarks, boxed conditions as ordered lines including (가) etc., boxed 보기 as statements including ㄱ. etc., five choices in order WITHOUT circled numbers. Use $...$ for every formula or mathematical symbol, including numerical choices, standard LaTeX with \frac, \leq, \geq, \int_{lower}^{upper}, |...|, \alpha, \beta, \{ and \}. No Markdown, \text, \displaystyle or matrices. Keep Korean and units outside math. Do not omit signs, limits or parentheses. For printed diagrams give only labels, no solution or reconstruction. List any unreadable print in uncertain with ? in its place. Empty arrays where absent."""
FIELDS={'number':'integer','points':'string','stem':'string','conditions':'list','statements':'list','choices':'list','graph_labels':'list','tables':'list','uncertain':'list'}
SCHEMA=dict(type='object',additionalProperties=False,required=list(FIELDS),properties={k:dict(type='array',items=dict(type='string')) if v=='list' else dict(type=v) for k,v in FIELDS.items()})
RATES={'gpt-5.4-mini':(.75,4.5),'gpt-5.4':(2.5,15)}


def crops(page, transform, scan):
    h,w=scan.shape[:2]
    loc={}
    for item in page['items']:
        x,y=cv.perspectiveTransform(np.float32([[[item['x']*w,item['y']*h]]]),transform)[0,0]
        if item['number'] in loc:raise ValueError('duplicate')
        loc[item['number']]=(x,y)
    used=set()
    for number,(x,y) in sorted(loc.items()):
        rows=[r for r in page['rows'] if (r[0][0]<w*.45)==(x<w*.45) and r[0][1]>y]
        if not rows:raise ValueError('no choices')
        r=min(rows,key=lambda a:a[0][1])
        key=tuple(r[0])
        if key in used:raise ValueError('ambiguous choices')
        used.add(key)
        left=max(0,int(x-56))
        right=min(w,int(x+w*.48))
        top=max(0,int(y-82))
        bottom=min(h,max(v for u,v in r)+100)
        yield number,[left,top,right,bottom],scan[top:bottom,left:right]


def read_once(png, model, cache, limit, key, *, prompt=PROMPT):
    if model not in RATES or not 0<limit<=5:raise ValueError('scope')
    im=cv.imdecode(np.frombuffer(png,np.uint8),cv.IMREAD_GRAYSCALE)
    if im is None or max(im.shape)>2304 or len(png)>6000000:raise ValueError('image size')
    fingerprint=sha256(png+model.encode()+prompt.encode()+json.dumps(SCHEMA).encode()).hexdigest()
    record=cache/(fingerprint+'.json')
    # Single-writer cache. Reserve before dispatch, retain uncertain attempts.
    with (cache/'lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        if record.exists():return json.loads(record.read_text())
        rate,out=RATES[model]
        cap=(rate*20000+out*3000)/1e6
        spent=sum(json.loads(f.read_text())['reserved'] for f in cache.glob('*.json'))
        if spent+cap>limit:raise ValueError('budget')
        row=dict(model=model,reserved=cap,status='unknown',hash=fingerprint)
        record.write_text(json.dumps(row))
    engine=OpenAIResponses(key,model,SCHEMA,instructions=prompt,prompt_version='printed-v3',schema_name='printed',max_output_tokens=3000,reasoning_effort='low')
    res=engine.evaluate(dict(official_images=[dict(data=base64.b64encode(png).decode())]))
    if not res.input_tokens or not res.output_tokens:raise ValueError('usage')
    amount=(rate*res.input_tokens+out*res.output_tokens)/1e6
    result=strict_json(res.raw.encode())
    if set(result)!=set(FIELDS):raise ValueError('fields')
    row.update(status='received',result=result,version=res.model_version,ms=res.latency_ms,input=res.input_tokens,output=res.output_tokens,usd=amount,reserved=amount)
    tmp=record.with_suffix('.tmp')
    tmp.write_text(json.dumps(row,ensure_ascii=False))
    tmp.replace(record)
    return row


def scoped_readers(cache, limit, key):
    """Only construct after the source and dedicated total budget are authorized."""
    cache = Path(cache)
    cache.mkdir(mode=0o700, exist_ok=True, parents=True)

    def provider(png, strong):
        return read_once(png, 'gpt-5.4' if strong else 'gpt-5.4-mini', cache, limit, key)

    def detail(png, kind):
        if kind not in ('stem','statements'):
            raise ValueError('region')
        prompt = PROMPT + """ Only transcribe the visible """ + kind + """ region. For statements, EACH entry starts with its printed Korean label (ㄱ. etc.) outside math. Use empty arrays for other fields, number 0 if cropped. For all formulas write @ in place of the LaTeX backslash, e.g. @int_{a}^{b}, @frac{1}{2}, @leq. No actual backslashes or control characters."""
        return read_once(png, 'gpt-5.4', cache, limit, key, prompt=prompt)

    return provider, detail

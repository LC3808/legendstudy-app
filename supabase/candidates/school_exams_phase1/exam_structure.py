import re
from essay_lab.school_content_v2 import inline_math

def points(s):
    found=re.findall(r'([0-9]+[.]?[0-9]*)\s*점',s.replace('$',''))
    return found[0] if len(found)==1 else None

def clean(s):
    return re.sub(r'\s+',' ',s).strip().replace('<보기>','〈보기〉')

def norm(s):
    s=re.sub(r'\\mathrm\{(m(?:/s)?)\}',r'\1',s)
    s=s.replace('\\left','').replace('\\right','')
    s=re.sub(r'(?<=\))\{([^{}]+)\}',r'\\{\1\\}',s)
    return inline_math(s)

def blocks(s):
    s=clean(s)
    s=re.sub(r'\$\(단,\\?\s*([^가-힣$]+)\)\$',r'(단, $\1$)',s)
    if '$' not in s:
        s=re.sub(r'([a-z](?:=[a-z0-9^+\-]+)?)',r'$\1$',s)
    if s.count('$')%2:raise ValueError('math delimiters')
    return [dict(kind='math',latex=norm(v)) if i%2 else dict(kind='text',text=v)
        for i,v in enumerate(s.split('$')) if v]

def structure(row,ocr,alternate=None,formula=None):
    r=row['result']
    stem=clean(r['stem'])
    pt=points(r['points']) or points(stem)
    src='model'
    if not pt and alternate:
        pt=points(alternate['result']['points'])
        src='first_model'
    if not pt:
        pt=points(ocr)
        src='vision'
    if not pt:raise ValueError('missing points')
    stem=re.sub(r'\s*\$?\[[\d.?]+점\]\$?$','',stem)
    if formula:
        if formula['ambiguous']:raise ValueError('uncertain formula')
        matches=re.findall(r'\$([^$]+)\$',stem)
        bad=[m for m in matches if '\\int' in m]
        if len(bad)!=1:raise ValueError('uncertain field')
        stem=stem.replace('$'+bad[0]+'$','$'+formula['formula']+'$')
    choices=[]
    for j,c in enumerate(r['choices'],1):
        raw=c.replace('$','').strip()
        choices.append(dict(id=str(j),**({'text':raw} if re.fullmatch('[ㄱ-ㅎ, ]+',raw) else {'latex':norm(raw)})))
    return dict(number=r['number'],points=pt,points_source=src,stem=blocks(stem),
        choices=choices,statements=list(map(blocks,r['statements'])),conditions=list(map(blocks,r['conditions'])),
        tables=r['tables'],graph_labels=r['graph_labels'],official_answer=None,ai_answer=None,answer_source=None,explanation=None,explanation_source=None,
        uncertainty=r['uncertain'],recognition_model=row['version'],type='single_choice',origin='original')

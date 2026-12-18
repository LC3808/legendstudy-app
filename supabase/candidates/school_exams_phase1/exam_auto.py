"""Offline, versioned digital derivatives of validated monochrome photo uploads."""
import json
import re
import time
from pathlib import Path
from hashlib import sha256
from decimal import Decimal
from concurrent.futures import ThreadPoolExecutor
from difflib import SequenceMatcher
import cv2 as cv
import numpy as np
import fitz

from validate_source import inspect
from paper_batch import photo_scan, extract, assemble, choice_rows, red_dropout
from scan import _write_page
from ink_segment import enhance, flatten_map
from curves import continuous
from exam_read import crops
from exam_structure import points, structure
from exam_typeset import math as typeset_math


def save(path, data):
    tmp = path.with_suffix('.part')
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2))
    tmp.replace(path)


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def regions(img, lines):
    """Local xyxy candidates. Keep low-confidence non-text evidence for review."""
    h, w = img.shape[:2]
    ink = np.uint8(red_dropout(img) < 207)
    rules = cv.morphologyEx(ink, cv.MORPH_OPEN, np.ones((1, w//3), np.uint8))
    edges = np.where(rules.sum(axis=1) > w*.46)[0]
    rects = []
    if len(edges) and edges[-1]-edges[0] > h*.13:
        rects.append([0,int(edges[0]),w,int(edges[-1])])
    diagrams = []
    closed = cv.morphologyEx(ink, cv.MORPH_CLOSE, np.ones((7,7), np.uint8))
    for x,y,a,b,area in cv.connectedComponentsWithStats(closed)[2][1:]:
        if a < w*.37 or b < w*.2 or area > .15*a*b:
            continue
        if b > .85*h or np.mean(rules[y:y+b,x:x+a])>.009:
            continue
        diagrams.append([max(0,int(x-w*.025)), max(0,int(y-w*.025)),
                         min(w,int(x+a+w*.115)), min(h,int(y+b+w*.016))])
    formulas = []
    for line in lines:
        if re.search(r'[=∫^+−<>≤≥]|[a-z]\(', line['text']):
            l,t,r,b = line['bounds']
            formulas.append([max(0,int(l*w)-16),max(0,int(t*h)-26),
                             min(w,int(r*w)+16),min(h,int(b*h)+26)])
    return dict(formula_lines=formulas, boxes=rects, figures=diagrams)


def ingest(paths, root, ocr, times):
    def read(img):
        tile = root/'tile.png'
        if not cv.imwrite(str(tile),img):
            raise IOError('tile')
        return ocr(tile)
    if not 1 <= len(paths) <= 40:
        raise ValueError('LIMIT')
    pages, files = [], {}
    start = time.monotonic()
    for src in paths:
        if inspect(src)['mime'] != 'image/jpeg':
            raise ValueError('REVIEW_FORMAT')
        a = cv.imread(str(src))
        h,w = a.shape[:2]
        if not .66 < w/h < .8:
            raise ValueError('REVIEW_LAYOUT')
        footer = read(a[int(.91*h):,int(.16*w):int(.81*w)])
        lines = read(a)
        p = extract(lines,footer)
        p['key'] = digest(src)
        p['shared'] = [dict(text=r['text'],bounds=r['bounds'],numbers=list(map(int,m.groups())))
                       for r in lines if (m:=re.match(r'^\[?(\d+)\s*[~～–]\s*(\d+)\]',r['text']))]
        files[p['key']] = src
        pages.append(p)
    info, pages = assemble(pages)
    times['metadata_ocr'] = time.monotonic()-start
    save(root/'order.json',dict(fields=info,pages=pages))
    doc = fitz.open()
    items = {}
    for p in pages:
        t = time.monotonic()
        path = files[p['key']]
        if digest(path) != p['key']:
            raise ValueError('SOURCE_CHANGED')
        a, matrix = photo_scan(cv.imread(str(path)))
        times['scan'] += time.monotonic()-t
        t = time.monotonic()
        p['rows'] = choice_rows(red_dropout(a))
        times['detection'] += time.monotonic()-t
        t = time.monotonic()
        scan = enhance(cv.remap(a,*flatten_map(a.shape,p['rows']),cv.INTER_CUBIC,borderMode=cv.BORDER_REPLICATE))
        _write_page(doc,scan)
        times['scan'] += time.monotonic()-t
        t = time.monotonic()
        for n,box,crop in crops(p,matrix,a):
            if n in items:
                raise ValueError('DUPLICATE')
            img = root/f'{n}.png'
            cv.imwrite(str(img),crop)
            lines = ocr(img)
            local = regions(crop,lines)
            local['choices'] = [[x-box[0],y-box[1]] for row in p['rows']
                if box[0]<=row[0][0]<box[2] and max(y for x,y in row)+100==box[3]
                for x,y in row]
            items[n] = dict(page=p['page'],number=n,box=box,source_sha256=p['key'],
                            regions=local,ocr=' '.join(l['text'] for l in lines))
        times['detection'] += time.monotonic()-t
    doc.save(root/'Scanned_v4.pdf')
    save(root/'items.json',items)
    if not info['complete']:
        raise ValueError('REVIEW_ORDER')
    return info,pages,items


def assess(row,item,first=None):
    if row.get('status')!='received':
        return None,['provider']
    r = row['result']
    issues = []
    if r['number']!=item['number']:
        return None,['number']
    if len(r['choices'])!=5 or any(not c for c in r['choices']):
        return None,['choices']
    if r['uncertain'] or not r['stem'] or any(ord(c)<32 and c!='\n' for c in str(r['stem'])):
        issues.append('unclear')
    try:
        q = structure(row,item['ocr'],first)
        if not 0 < Decimal(q['points']) <= 100:
            raise ValueError('score')
        for group in [q['stem'],q['choices'],*q['conditions'],*q['statements']]:
            for b in group:
                if 'latex' in b:
                    typeset_math(b['latex'])
    except (ValueError,ArithmeticError):
        return None,issues+['syntax']
    score = points(item['ocr'])
    if score and Decimal(score)!=Decimal(q['points']):
        issues.append('points')
    text = lambda s: re.sub('[^가-힣]','',s)
    core = text(r['stem'].split('[')[0] if '점]' in r['stem'] and '[' not in r['stem'][:-9] else r['stem']).removesuffix('점')
    evidence = text(item['ocr'])
    if len(core)>6:
        matcher = SequenceMatcher(None,core,evidence,autojunk=False)
        if any(op in ('delete','replace') and j-i>=2 for op,i,j,_,_ in matcher.get_opcodes()):
            issues.append('ocr_language')
    if len(item['regions']['choices'])!=5:
        issues.append('choice_order')
    if bool(q['graph_labels']) != bool(item['regions']['figures']):
        issues.append('diagram')
    if re.search(r'\(가\)|\(나\)',item['ocr']) and not q['conditions']:
        issues.append('conditions')
    if ('보기' in item['ocr'] or '보기' in r['stem']) and not q['statements']:
        issues.append('statements')
    if q['tables']:
        issues.append('table_review')
    if any('?' in v for v in r['choices']) or len(set(r['choices']))<5:
        issues.append('choice_values')
    return q,issues


def recognize_all(items, root, provider, times):
    def one(n):
        row = provider((root/f'{n}.png').read_bytes(),False)
        save(root/f'first{n}.json',row)
        return row
    def retry(n):
        img = cv.imread(str(root/f'{n}.png'))
        clearer = enhance(cv.cvtColor(red_dropout(img),cv.COLOR_GRAY2BGR))
        row = provider(cv.imencode('.png',clearer)[1].tobytes(),True)
        save(root/f'again{n}.json',row)
        return row
    with ThreadPoolExecutor(3) as ex:
        t = time.monotonic()
        first = dict(zip(items,ex.map(one,items)))
        times['first'] = time.monotonic()-t
        t = time.monotonic()
        issues = {n:assess(first[n],item)[1] for n,item in items.items()}
        save(root/'flags.json',issues)
        flagged = [n for n in items if issues[n]]
        second = dict(zip(flagged,ex.map(retry,flagged)))
        times['verify_retry'] = time.monotonic()-t
    return first,issues,second


def local_checks(items,first,again,root,detail):
    """Bounded additional pass only for unresolved printed regions."""
    results = {}
    for n,item in items.items():
        row = first[n]
        if 'result' not in row:
            continue
        r = row['result']
        kind = None
        img = cv.imread(str(root/f'{n}.png'))
        h,w = img.shape[:2]
        candidates = item['regions']['figures']
        if r['statements'] and any(not re.match(r'^\s*[ㄱ-ㅎ][.]',s) for s in r['statements']):
            kind = 'statements'
            top = max((y for x,y,u,v in candidates),default=0)
            box = [0,max(0,top-24),w,h]
        elif 'ocr_language' in assess(row,item)[1] and n in again and not assess(again[n],item,row)[0]:
            kind = 'stem'
            bottom = min((p[1] for p in item['regions']['choices']),default=h)
            box = [0,0,w,max(h//2,bottom-28)]
        if kind:
            x,y,u,v = box
            roi = red_dropout(img[y:v,x:u])
            roi = cv.resize(roi,None,fx=1.35,fy=1.35,interpolation=cv.INTER_CUBIC) if max(roi.shape)<1650 else roi
            result = detail(cv.imencode('.png',roi)[1].tobytes(),kind)
            results[n] = dict(kind=kind,box=box,row=result)
            save(root/f'detail{n}.json',results[n])
    return results


def normalize(row):
    from copy import deepcopy
    row = deepcopy(row)
    if 'result' not in row:
        return row
    r = row['result']
    s = r['stem'].replace(r'\text{점}','점').replace('\\ ',' ')
    s = re.sub(r'\[\$([\d.]+)\$점\]',r'[\1점]',s)
    r['stem'] = s
    return row


def resolve(item,first,again,detail,language=None):
    import copy
    rows = [normalize(r) for r in [first,again] if r and 'result' in r]
    if not rows:
        raise ValueError('provider')
    def rank(row):
        q,errs = assess(row,item,first)
        hangul = lambda s:re.sub('[^가-힣]','',s)
        a,b = hangul(row['result']['stem']).removesuffix('점'),hangul(item['ocr'])
        similarity = sum(m.size for m in SequenceMatcher(None,a,b,autojunk=False).get_matching_blocks())/max(1,len(a))
        return (q is not None,-len(errs),similarity)
    row = copy.deepcopy(max(rows,key=rank))
    result = row['result']
    changes = []
    if not result['graph_labels'] and item['regions']['figures']:
        for r in rows:
            if r['result']['graph_labels']:
                result['graph_labels']=r['result']['graph_labels']
                changes.append('diagram_labels')
                break
    if detail and detail['row'].get('status')=='received':
        part=detail['row']['result']
        if detail['kind']=='statements':
            labels=[re.match(r'^[ㄱ-ㅎ]\.',s.strip()) for s in part['statements']]
            if len(labels)==len(result['statements']) and all(labels):
                result['statements']=[a[0]+' '+b if not re.match(r'^[ㄱ-ㅎ]\.',b) else b
                                      for a,b in zip(labels,result['statements'])]
                changes.append('statement_labels')
        elif part['number']==item['number'] and not part['uncertain']:
            candidate=copy.deepcopy(row)
            candidate['result']['stem']=part['stem'].replace('@',chr(92))
            candidate=normalize(candidate)
            if rank(candidate)>rank(row):
                row=candidate
                changes.append('stem')
    if language:
        check=language['row'].get('result',{})
        corroboration=re.sub(r'\s+','',check.get('stem',''))
        if check.get('number')==item['number'] and not check.get('uncertain'):
            for pos,particle,tail in particle_conflicts(row['result']['stem'],item['ocr']):
                if particle+tail in corroboration:
                    stem=row['result']['stem']
                    row['result']['stem']=stem[:pos]+particle+stem[pos+1:]
                    changes.append('verified_particle')
    q,errors=assess(row,item,first)
    if list(particle_conflicts(row['result']['stem'],item['ocr'])):
        errors.append('ocr_particle')
    if not q:
        raise ValueError('unresolved')
    if q['statements'] and any(not re.match(r'^[ㄱ-ㅎ]\.',s) for s in row['result']['statements']):
        errors.append('statement_labels')
    q.update(selected=row['hash'],merged_fields=changes,remaining=errors,
             history=[r['hash'] for r in rows]+([detail['row']['hash']] if detail else [])+([language["row"]["hash"]] if language else []))
    return q


def associate(q,item,root,out):
    local=item['regions']
    figures=sorted(local['figures'],key=lambda b:b[1])
    q['graph']=None
    if q['graph_labels'] and figures:
        box=figures.pop(0)
        x,y,u,v=box
        gray=red_dropout(cv.imread(str(root/f"{q['number']}.png")))[y:v,x:u].copy()
        refined=continuous(gray.copy())
        clean=enhance(refined)
        path=Path('assets')/f"plot{q['number']}.png"
        cv.imwrite(str(out/path),clean)
        q['graph']=dict(asset_id=str(path),sha256=digest(out/path),box=box,
                        method='partial' if np.any(refined!=gray) else 'source',
                        review_required=True)
    if figures and (q['statements'] or q['conditions']):
        local['boxes'].append([min(b[0] for b in figures),min(b[1] for b in figures),
                               max(b[2] for b in figures),max(b[3] for b in figures)])
        if 'diagram' in q['remaining'] and not q['graph_labels']:
            q['remaining'].remove('diagram')
    local['figure_candidates']=local.pop('figures')
    q['regions']=local


def finish(info,pages,items,root,out,first,again,details,flags,times,registry_id=None,languages=None):
    import shutil
    from exam_print import render_set
    start=time.monotonic()
    source='local-'+sha256(''.join(p['key'] for p in pages).encode()).hexdigest()
    shared=[dict(**s,page=p['page'],id=f"{source}/p{p['page']}/s{j}")
            for p in pages for j,s in enumerate(p['shared'])]
    data=dict(source_id=source,source=info,rights='private_only',registry_id=registry_id,
              revision=4,shared_passages=shared,questions=[],failures=[],publication=False,
              coordinates='page xyxy before residual deskew; local xyxy and choice centers relative to crop')
    out.mkdir(exist_ok=True)
    (out/'assets').mkdir(exist_ok=True)
    shutil.copyfile(root/'Scanned_v4.pdf',out/'Scanned_v4.pdf')
    times['graph']=0
    for n in sorted(items):
        item=items[n]
        try:
            q=resolve(item,first[n],again.get(n),details.get(n),(languages or {}).get(n))
        except ValueError:
            data['failures'].append(n)
            continue
        q.update(id=f"{source}/p{item['page']}/q{n}",source_id=source,revision=4,
                 registry_id=registry_id,page=item['page'],source_sha256=item['source_sha256'],
                 subject=info['subject'],subject_id=None,subject_group=None,curriculum=None,
                 box=item['box'],verification='review_required',answer_status='unconfirmed',
                 first_flags=flags[n],recognition='processed',continuations=[],
                 shared_ids=[s['id'] for s in shared if s['numbers'][0]<=n<=s['numbers'][1]],
                 ocr_points=points(item['ocr']),unit=None,concept=None,difficulty=None,objective=None)
        if n in (languages or {}):
            q['language_box']=languages[n]['box']
        if n in details:
            q['detail_box']=details[n]['box']
        t=time.monotonic()
        associate(q,item,root,out)
        times['graph']+=time.monotonic()-t
        data['questions'].append(q)
    save(out/'AI_Questions_v4.json',data)
    times['assembly']=time.monotonic()-start-times['graph']
    if data['failures'] or shared:
        raise ValueError('REVIEW_REQUIRED')
    t=time.monotonic()
    for columns in [1,2]:
        render_set(data,out,columns)
    times['pdf']=time.monotonic()-t
    return data


def particle_conflicts(stem,ocr):
    """Check single post-math particles with at least three matching context syllables."""
    evidence = re.sub(r'\s+','',ocr)
    for m in re.finditer(r'\$([과와이가을를은는])(?=(?:\s*[가-힣]){3})',stem):
        particle=m[1]
        pair=next(pair for pair in ('과와','이가','을를','은는') if particle in pair)
        other=pair.replace(particle,'')
        tail=re.sub(r'\s+','',stem[m.end():])[:3]
        if other+tail in evidence and particle+tail not in evidence:
            yield m.start(1),other,tail


def verify_language(items,first,root,detail):
    updates={}
    for n,item in items.items():
        stem=first[n].get('result',{}).get('stem','')
        if not list(particle_conflicts(stem,item['ocr'])):
            continue
        img=cv.imread(str(root/f'{n}.png'))
        bottom=min((p[1] for p in item['regions']['choices']),default=len(img))-28
        roi=red_dropout(img[:bottom])
        response=detail(cv.imencode('.png',roi)[1].tobytes(),'stem')
        update=dict(box=[0,0,img.shape[1],bottom],row=response)
        save(root/f'language{n}.json',update)
        updates[n]=update
    return updates


def process_upload(paths,work,ocr,provider,detail,registry_id=None):
    """Caller owns a private, per-scope work directory and bounded provider."""
    from collections import defaultdict
    import fcntl
    start=time.monotonic()
    times=defaultdict(float)
    key=sha256(json.dumps([registry_id,4,sorted(digest(p) for p in paths)]).encode()).hexdigest()
    root=Path(work)/key
    root.mkdir(mode=0o700,parents=True,exist_ok=True)
    with (root/'lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        record=root/'manifest.json'
        if record.exists():
            previous=json.loads(record.read_text())
            if all(digest(root/name)==value for name,value in previous['files'].items()):
                return root,previous
            raise ValueError('DERIVATIVE_CHANGED')
        state=root/'state.json'
        try:
            save(state,dict(status='processing',stage='scan'))
            info,pages,items=ingest(paths,root,ocr,times)
            save(state,dict(status='processing',stage='recognition'))
            first,flags,again=recognize_all(items,root,provider,times)
            save(state,dict(status='processing',stage='verification'))
            t=time.monotonic()
            details=local_checks(items,first,again,root,detail)
            languages=verify_language(items,first,root,detail)
            times['local_checks']=time.monotonic()-t
            out=root/'output'
            save(state,dict(status='processing',stage='typeset'))
            data=finish(info,pages,items,root,out,first,again,details,flags,times,registry_id,languages)
            files={str(p.relative_to(root)):digest(p) for p in out.rglob('*') if p.is_file()}
            times['elapsed']=time.monotonic()-start
            manifest=dict(revision=4,status='review_pending',publication=False,
                          registry_id=registry_id,source_id=data['source_id'],files=files,
                          original=[p['key'] for p in pages],seconds=times,
                          derivatives=dict(original='preserved',scanned='created',
                                           clean='not_requested',digital='created'),
                          verification='review_required')
            save(record,manifest)
            save(state,dict(status='review_pending',stage='digital'))
            return root,manifest
        except Exception as err:
            save(state,dict(status='review_pending',stage='incomplete',reason=type(err).__name__))
            raise

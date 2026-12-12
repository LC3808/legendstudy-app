"""Extract existing official PDFs into reviewable, fail-closed candidates.
No inference of unprinted points. Two independent PDF extractors must agree.
This tool never publishes keys or changes an operational database.
"""
from __future__ import annotations
import argparse,hashlib,json,re,uuid
from pathlib import Path
import pymupdf,pdfplumber
ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'data/mock_expansion/three_year_20261206'
CIRCLED={c:i+1 for i,c in enumerate('①②③④⑤')}
# HyhwpEQ digit mapping inspected against the rendered official 2024 G1 March
# answer table. Other private-use characters fail closed; candidates retain raw.
HWP={chr(0xe034+i):str(i+1) for i in range(9)}|{chr(0xe03d):'0'}

def clean(x):return re.sub(r'\s+','',x or '')
def parse_pairs(table):
    out=[]
    for row in table:
        if len(row)%2:raise ValueError('ANSWER_TABLE_ODD_COLUMNS')
        for i in range(0,len(row),2):
            n,a=map(clean,row[i:i+2])
            if not n and not a:continue
            if not n.isascii() or not n.isdigit():raise ValueError('ANSWER_NUMBER_CELL')
            normalized=''.join(HWP.get(c,c) for c in a)
            if normalized in CIRCLED:kind='multiple_choice';answer=CIRCLED[normalized]
            elif normalized.isascii() and normalized.isdigit():kind='numeric';answer=int(normalized)
            else:raise ValueError('ANSWER_UNSUPPORTED:'+a)
            out.append({'number':int(n),'answer_type':kind,'accepted_answers':[answer],'all_credit':False,'raw_answer':a})
    if [q['number'] for q in out]!=list(range(1,len(out)+1)):raise ValueError('ANSWER_NUMBER_SEQUENCE')
    return out

def answers(path,count):
    doc=pymupdf.open(path)
    with pdfplumber.open(path) as other:
        candidates=[]
        for page_idx in range(min(2,len(doc))):
            page=doc[page_idx]
            for t in page.find_tables().tables:
                try:rows=parse_pairs(t.extract())
                except ValueError:continue
                if len(rows)!=count:continue
                matching=[]
                for ot in other.pages[page_idx].extract_tables():
                    try:matching.append(parse_pairs(ot))
                    except ValueError:pass
                if rows not in matching:raise ValueError('TWO_EXTRACTORS_DISAGREE')
                candidates.append((rows,page_idx+1,list(t.bbox)))
        if len(candidates)!=1:raise ValueError('ANSWER_TABLE_NOT_UNIQUE:'+str(len(candidates)))
        return candidates[0]

def explicit_points(path,count):
    doc=pymupdf.open(path);text='\n'.join(p.get_text() for p in doc)
    starts=list(re.finditer(r'(?m)^\s*(\d{1,2})\.\s',text));out={};issues=[]
    for idx,m in enumerate(starts):
        n=int(m.group(1))
        if not 1<=n<=count:continue
        chunk=text[m.end():starts[idx+1].start() if idx+1<len(starts) else len(text)]
        # Restrict to stem before first answer option; option prose can mention points.
        stem=chunk.split('①',1)[0]
        points=re.findall(r'\[\s*([1-9])\s*점\s*\]',stem)
        if len(points)==1:
            if n in out:issues.append('DUPLICATE_QUESTION_NUMBER')
            out[n]=int(points[0])
        elif len(points)>1:issues.append('AMBIGUOUS_POINTS:'+str(n))
    # We deliberately do not fill missing values from total-score arithmetic.
    return out,issues,text

def label_key(s):
    s=clean(s).replace('Ⅰ','I').replace('Ⅱ','II').replace('·','').replace('ㆍ','')
    return s

def find_pdf(pdfs,label,kind):
    aliases={label_key(label)}
    if label in ('사회','통합사회'):aliases.update(['사회','통합사회'])
    if label in ('과학','통합과학'):aliases.update(['과학','통합과학'])
    found=[]
    for p in pdfs:
        title=p['title'];m=re.search(r'([^_]+?)\s+(문제|정답|해설)',title)
        # Filename last delimiter identifies a paper; don't map by fuzzy name.
        stem=re.sub(r'^.*(?:고[123]_?|월_|월\s+)', '',title)
        stem=re.split(r'문제|정답|해설',stem)[0].strip(' _-')
        stem=re.sub(r'^(과|사)_','',stem)
        if label_key(stem) not in aliases:continue
        if kind=='question' and '문제' in title:found.append(p)
        if kind=='answer' and ('정답' in title or '해설' in title):found.append(p)
    return found[0] if len(found)==1 else None

def linked_pdf(pdfs,links,sid,kind):
    kinds=['question'] if kind=='question' else ['answer','answer_explanation','explanation']
    identities={r['source_identity'] for r in links if r['exam_subject_id']==sid and r['kind'] in kinds}
    found=[]
    for p in pdfs:
        match=re.search(r'/dna/([^/]+/[^/]+)',p['url'])
        identity=match.group(1) if match else p['url']
        if identity in identities:found.append(p)
    unique={p['sha256']:p for p in found}
    return next(iter(unique.values())) if len(unique)==1 else None


def decimal_points(text,count):
    from decimal import Decimal
    starts=list(re.finditer(r'(?m)^\s*(\d{1,2})\.(?!\d)\s*',text));out={}
    for i,m in enumerate(starts):
        n=int(m.group(1))
        if not 1<=n<=count:continue
        stem=text[m.end():starts[i+1].start() if i+1<len(starts) else len(text)].split('①',1)[0]
        marks=re.findall(r'\[\s*(\d+(?:\.\d+)?)\s*점\s*\]',stem)
        if not marks:continue
        if len(marks)!=1:raise ValueError('POINT_NOT_EXPLICIT_OR_AMBIGUOUS:'+str(n))
        if n in out:raise ValueError('DUPLICATE_POINT_NUMBER:'+str(n))
        out[n]=Decimal(marks[0])
    if set(out)!=set(range(1,count+1)):raise ValueError('POINT_NUMBER_SEQUENCE')
    return out

def fractional_packages(cache):
    from decimal import Decimal
    candidates=[r for r in json.loads((DATA/'coverage.json').read_text())['subjects'] if r.get('fractional_points_observed')]
    out=[];errors=[]
    for row in candidates:
      try:
        a=row['answer_pdf'];q=row['question_pdf'];ap=cache/a['file'];qp=cache/q['file']
        assert hashlib.sha256(ap.read_bytes()).hexdigest()==a['sha256']
        assert hashlib.sha256(qp.read_bytes()).hexdigest()==q['sha256']
        answers25,page,bbox=answers(ap,25)
        with pymupdf.open(qp) as doc:text='\n'.join(p.get_text() for p in doc)
        with pdfplumber.open(qp) as doc:
            other='\n'.join(p.crop(box).extract_text() or '' for p in doc.pages for box in [(0,0,p.width/2,p.height),(p.width/2,0,p.width,p.height)])
        first=decimal_points(text,25);second=decimal_points(other,25)
        assert first==second,'POINT_READERS_DISAGREE'
        assert sum(first.values())==Decimal('50'),'POINT_TOTAL'
        assert all(x['answer_type']=='multiple_choice' for x in answers25)
        compact=clean(text)
        assert str(row['year'])+'학년도' in compact and '고'+str(row['grade']) in compact and str(row['month'])+'월' in compact,'IDENTITY'
        for item in answers25:item['points']=str(first[item['number']])
        out.append({k:row[k] for k in ('exam_id','exam_subject_id','subject_id','year','month','grade','exam_type','subject_label')}|{'paper_variant':'공통','max_score':'50','question_count':25,'questions':answers25,'answer_evidence':a|{'page':page,'table_bbox':bbox},'points_evidence':q,'status':'EXTRACTED_TWO_READERS_MATCH','visual_review':'PENDING','final_correction_review':'PENDING','production_ready':False})
        print('fractional PASS',row['year'],row['grade'],row['month'],row['subject_label'],flush=True)
      except Exception as error:
        errors.append({'exam_subject_id':row['exam_subject_id'],'reason':str(error)});print('fractional BLOCKED',row['exam_subject_id'],str(error),flush=True)
    dest=ROOT/'data/mock_expansion/grade_policy_20261206';dest.mkdir(exist_ok=True)
    (dest/'fractional_packages.json').write_text(json.dumps({'papers':out,'errors':errors,'numeric_contract':'Exact decimal strings, no binary float or integer rounding.','operational_apply':False},ensure_ascii=False,indent=2))
    print('fractional TOTAL',len(out),len(errors),flush=True)

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--cache',required=True);ap.add_argument('--fractional-only',action='store_true');args=ap.parse_args();cache=Path(args.cache)
    if args.fractional_only:return fractional_packages(cache)
    registry=json.loads((DATA/'registry_snapshot.json').read_text())['exams'];posts={p['exam_id']:p for p in json.loads((DATA/'source_inventory.json').read_text())['posts']}
    links=[json.loads(line) for line in (DATA/'resource_links.jsonl').read_text().splitlines()]
    rows=[];packages=[];answer_rows=[]
    extract_cache=cache/'extracted';extract_cache.mkdir(exist_ok=True)
    for e in sorted(registry,key=lambda e:(e['year'],e['grade'],e['month'])):
      print('extract',e['year'],e['grade'],e['month'],flush=True)
      for s in e['subjects']:
        ready=[k for k in s['keys'] or [] if k['status']=='published' and k['current'] and k['verification']=='READY']
        row={'exam_id':e['id'],'year':e['year'],'academic_year':e['academic_year'],'month':e['month'],'grade':e['grade'],'exam_type':e['type'],'exam_title':e['title'],'exam_subject_id':s['id'],'subject_id':s['subject_id'],'subject_label':s['label'],'existing_ready_keys':len(ready),'answer_status':'NOT_CHECKED','points_status':'NOT_CHECKED','candidate_status':'EXISTING_READY' if ready else 'NOT_READY','reason':None}
        rows.append(row)
        if ready:continue
        p=posts.get(e['id']);qpdf=linked_pdf(p['pdfs'],links,s['id'],'question') if p else None;apdf=linked_pdf(p['pdfs'],links,s['id'],'answer') if p else None
        row['question_pdf']=qpdf;row['answer_pdf']=apdf
        if not qpdf or not apdf:row['reason']='EXISTING_KICE_NOT_READY_REUSE_REQUIRED' if e['type']!='national_mock' else 'REGISTRY_LINKED_PDF_PAIR_MISSING_OR_AMBIGUOUS';continue
        with pymupdf.open(cache/qpdf['file']) as source_document:
            source_text='\n'.join(page.get_text() for page in source_document)
        fractional=sorted(set(re.findall(r'\[\s*(\d+\.\d+)\s*점\s*\]',source_text)))
        if fractional:
            row['fractional_points_observed']=fractional
            row['points_status']='UNSUPPORTED_FRACTIONAL_POINTS'
            row['reason']='EXISTING_ENGINE_SMALLINT_CANNOT_REPRESENT_OFFICIAL_FRACTIONAL_POINTS'
            continue
        count=45 if s['code'] in ('korean','english') else 30 if s['code']=='math' else 20
        try:
            digest=apdf['sha256']+qpdf['sha256'];cp=extract_cache/(digest+'.json')
            if cp.exists():
                cached=json.loads(cp.read_text());qs,page,bbox=cached['answers'];pts={int(k):v for k,v in cached['points'].items()};issues=cached['issues'];text=cached['text']
            else:
                qs,page,bbox=answers(cache/apdf['file'],count)
                pts,issues,text=explicit_points(cache/qpdf['file'],count)
                cp.write_text(json.dumps({'answers':[qs,page,bbox],'points':pts,'issues':issues,'text':text},ensure_ascii=False))
            row['answer_status']='EXTRACTED_TWO_READERS_MATCH'
            answer_rows.append({'exam_id':e['id'],'exam_subject_id':s['id'],'questions':qs,'answer_evidence':apdf|{'page':page,'table_bbox':bbox},'points_evidence':qpdf,'explicit_points':pts})
            row['explicit_points_count']=len(pts);row['points_status']='EXPLICIT_COMPLETE' if len(pts)==count and not issues else 'EXPLICIT_INCOMPLETE'
            row['missing_point_numbers']=[n for n in range(1,count+1) if n not in pts]
            expected=100 if s['code'] in ('korean','math','english') else 50
            if issues or len(pts)!=count:row['reason']='UNPRINTED_POINTS_REQUIRE_OFFICIAL_RULE' if not issues else ';'.join(issues);continue
            if sum(pts.values())!=expected:row['reason']='POINT_TOTAL_MISMATCH';continue
            compact=clean(text)
            if str(e['year'])+'학년도' not in compact or '고'+str(e['grade']) not in compact or str(e['month'])+'월' not in compact:row['reason']='QUESTION_HEADER_IDENTITY_MISMATCH';continue
            for q in qs:q['points']=pts[q['number']]
            row['candidate_status']='EXTRACTED_PENDING_VISUAL_REVIEW';row['reason']='FINAL_ANSWER_CORRECTION_AND_VISUAL_REVIEW_PENDING'
            packages.append({'exam_id':e['id'],'exam_subject_id':s['id'],'subject_id':s['subject_id'],'year':e['year'],'grade':e['grade'],'month':e['month'],'subject_label':s['label'],'paper_variant':'공통','question_count':count,'max_score':expected,'questions':qs,'answer_evidence':apdf|{'page':page,'table_bbox':bbox},'points_evidence':qpdf,'checks':['two_answer_extractors_exact_match','contiguous_numbering','every_point_explicit','exact_point_total','exam_header_year_grade_month'],'review_status':row['candidate_status']})
        except Exception as ex:row['reason']=str(ex)[:180]
    (DATA/'coverage.json').write_text(json.dumps({'checked_on':'2026-12-06','registered_exam_count':len(registry),'registered_subject_count':len(rows),'note':'Registry denominator only; additional 2026 October and CSAT exams require canonical registration/source verification. No new publication.','subjects':rows},ensure_ascii=False,indent=2))
    (DATA/'extracted_candidates.json').write_text(json.dumps({'packages':packages},ensure_ascii=False,indent=2))
    (DATA/'answer_extractions.json').write_text(json.dumps({'papers':answer_rows},ensure_ascii=False,indent=2))
    from collections import Counter
    print(Counter(r['candidate_status'] for r in rows));print(Counter(r['reason'] for r in rows if r['reason']))
if __name__=='__main__':main()

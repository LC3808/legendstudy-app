"""Reconcile immutable evidence. No production connection or database writes."""
import collections
import csv
import re
import uuid
from decimal import Decimal
from pathlib import Path

ROOT = Path(__file__).parent
PERIODS = [(2016, 2020), (2015, 2015)]


def read(name):
    with (ROOT / (name + '.csv')).open() as f:
        return [r for r in csv.DictReader(f) if 2015 <= int(r['year']) <= 2020]


def norm(s):
    s = re.sub(r'[ ·()]', '', s.replace('Ⅰ','1').replace('Ⅱ','2'))
    return re.sub(r'^(국어|수학|영어)(A|B)형$', r'\1\2', s)


def legacy_name(row):
    s = re.split(r'수능 |모의평가 ', row['title'], maxsplit=1)[1]
    s = re.sub('^(사회탐구|과학탐구|직업탐구|제2외국어/한문) 영역 ', '', s)
    return norm(s.replace(' 영역', '').replace('외국어(영어)', '외국어'))


def compare(p, other):
    if not other:
        return 'no_comparison'
    if len(other) != 1:
        return 'ambiguous'
    r = other[0]
    if not r['answers'] or not r['points'] or not p['points']:
        return 'incomplete'
    answers = r['answers'].translate(str.maketrans('①②③④⑤', '12345'))
    if answers.split() != p['answers'].split():
        return 'answer_conflict'
    if list(map(Decimal, r['points'].split())) != list(map(Decimal, p['points'].split())):
        return 'points_conflict'
    return 'identical'


def questions(p):
    y = int(p['year'])
    area = p['area']
    if p['subject']=='사회·과학탐구' or (area=='직탐' and y==2015):
        count,total=40,100
    elif area == '수학':
        count, total = 30, 100
    elif area in ('언어','국어','영어'):
        count, total = (50 if y <= 2012 else 45), 100
    elif area == '제2외국어':
        count, total = 30, 50
    elif area in ('사탐','과탐','한국사','직탐'):
        count, total = 20, 50
    else:
        return None
    pts, ans = p['points'].split(), p['answers'].split()
    if len(pts) != count or len(ans) != count or len(set(ans)) < 2:
        return None
    if any(not t.isdigit() or not 1 <= int(t) <= 5 for t in pts) or sum(map(int,pts)) != total:
        return None
    if count==40 and sum(map(int,pts[:20]))!=50:
        return None
    out = []
    for i, (points, answer) in enumerate(zip(pts,ans),1):
        numeric = area == '수학' and i >= 22
        if answer=='모두정답' and not numeric:
            out.append([int(points),[],False])
            continue
        if not re.fullmatch(r'\d{1,3}(,\d{1,3})*',answer):
            return None
        values = list(map(int,answer.split(',')))
        if len(set(values)) != len(values) or (not numeric and not all(1<=v<=5 for v in values)):
            return None
        out.append([int(points),values,numeric])
    if area=='수학' and not any(q[1][0]>5 for q in out[21:]):
        return None
    return out


def curve(p, matches, maximum):
    y = int(p['year'])
    # Old EBS selector returns A/B-era columns even for the 2012 execution.
    if y < 2013 or len(matches) != 1:
        return None
    row = matches[0]
    bounds = [int(row['raw'+str(i)]) for i in range(1,9)]
    if not maximum >= bounds[0] or not all(a>b for a,b in zip(bounds,bounds[1:]+[0])):
        return None
    fixed = {'영어': (2017 if p['grade']=='3' else 2016,[90,80,70,60,50,40,30,20]),
             '통합사회': (2018,[40,35,30,25,20,15,10,5]),
             '통합과학': (2018,[40,35,30,25,20,15,10,5]),
             '한국사': (2016,[40,35,30,25,20,15,10,5])}.get(p['subject'])
    absolute = False
    if fixed:
        start, standard = fixed
        if y>=start and bounds != standard:
            return None
        if bounds == standard:
            if y<start:
                return None
            absolute = True
    return dict(bounds=bounds+[0],certainty='confirmed' if absolute else 'estimated',
                cut_url=row['url'],cut_hash=row['sha256'])


def index(rows,key):
    result=collections.defaultdict(list)
    for row in rows:
        result[key(row)].append(row)
    return result


def build():
    registry=read('registry')
    exams=index(registry,lambda r:(r['year'],r['grade_level'],r['exam_month']))
    raw=index(read('raw_candidates')+read('csat2020_cuts')+read('may2020_cuts'),lambda r:(r['year'],r['grade'],r['query_month'],norm(r['label'])))
    comparisons=index(read('comparison'),lambda r:(r['source_date'],legacy_name(r)))
    evidence={p['paper_id']:p for p in read('papers')}
    with (ROOT/'supplement.csv').open() as f:
        evidence.update({p['paper_id']:p for p in csv.DictReader(f)})
    with (ROOT/'pdf_evidence.csv').open() as f:
        for correction in csv.DictReader(f):
            evidence[correction['paper_id']].update(correction)
    papers=read('catalog')
    if len(set(p['paper_id'] for p in papers))!=2069 or len(papers)!=2069:
        raise ValueError('review changed catalog')
    forms=index(papers,lambda r:(r['record'],r['subject']))
    if any(sorted(x['variant'] for x in group) not in (['공통'],['짝수형','홀수형']) for group in forms.values()):
        raise ValueError('unpaired paper variant')
    ready, audit=[],[]
    for start,end in PERIODS:
        for meta in papers:
            year,g,m=meta['year'],meta['grade'],meta['round_month']
            if not start<=int(year)<=end or meta['variant']=='짝수형':
                continue
            code=meta['record']
            date=meta['date']
            p=evidence[meta['paper_id']].copy()
            if 'area' not in p:
                subject=meta['subject']
                area=next((a for a in ('국어','영어','수학','한국사') if subject.startswith(a)),'사탐')
                p.update(year=year,grade=g,subject=subject,area=area,ebsi_record=code)
            date_ok=(p['year'],p['grade'],p['ebsi_record'],norm(p['subject']))==(year,g,code,norm(meta['subject'])) and ('irecord='+code+'&paperId='+p['paper_id']+'&' in p['url'] or ('points_url' in p and all(p[u].startswith('https://wdown.ebsi.co.kr/W61001/01exam/'+code[:8]+'/go'+g+'/') for u in ('url','points_url'))))
            name=norm(p['subject'])
            candidates=exams.get((year,g,m),[])
            kind='csat' if g=='3' and m in ('11','12') else 'evaluation_mock' if g=='3' and m in ('6','9') else 'national_mock'
            matches=[r for r in candidates if r['exam_type']==kind and norm(r['raw_subject_label'])==name]
            other=comparisons.get((str(date),name),[]) if kind!='national_mock' else []
            if year=='2015' and kind!='national_mock':
                if name in ('한문','기초베트남어1'):
                    other=comparisons.get((date,{'한문':'한문1','기초베트남어1':'기초베트남어'}[name]),[])
                if p['area']=='직탐':
                    parts=[comparisons.get((date,name+n),[]) for n in '①②']
                    if all(len(part)==1 and part[0]['table_rows']=='20' for part in parts):
                        other=[{field:' '.join(part[0][field] for part in parts) for field in ('answers','points')}]
            if len(matches)>1:
                exact=[r for r in matches if r['raw_subject_label'].replace(' ','')==p['subject'].replace(' ','')]
                if len(exact)>1:
                    exact=[r for r in exact if r['raw_subject_label']==p['subject']]
                if len(exact)==1 and all(r['keys_total']==r['grade_keys']=='0' for r in matches):
                    matches=exact
            cross=compare(p,other)
            qs=questions(p)
            reason=''
            parents={r['content_item_id']:r for r in candidates if r['exam_type']==kind}
            parent=next(iter(parents.values()),{})
            if not date_ok:
                reason='record_date_review'
            elif not qs:
                reason='missing_or_invalid_table'
            elif meta['variant'] not in (('홀수형','공통') if kind=='csat' else ('공통',)):
                reason='variant_unverified'
            elif kind!='national_mock' and cross!='identical':
                reason='dual_source_required'
            elif len(parents)!=1 or len(matches)>1:
                reason='registry_not_unique_or_missing'
            elif parent['exam_date'] not in ('NULL',date):
                reason='date_mismatch'
            elif matches and (matches[0]['keys_total']!='0' or matches[0]['grade_keys']!='0'):
                reason='preexisting'
            grade=None
            sid=matches[0]['id'] if len(matches)==1 else ''
            if not reason:
                total=sum(q[0] for q in qs)
                cm='11' if kind=='csat' else m
                cut_name={'한문1':'한문','베트남어1':'기초베트남어1','물리학1':'물리1','물리학2':'물리2',
                          '통합과학':'과학탐구','통합사회':'사회탐구'}.get(name,name)
                if code=='202005123':
                    cm='5'
                rows=raw.get((year,g,cm,name),[]) or raw.get((year,g,cm,cut_name),[])
                if date!='2020-04-24' and name!='사회과학탐구':
                    grade=curve(p,rows,total)
                key=str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/historical/'+p['paper_id']))
                sid=sid or str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/subject/'+parent['content_item_id']+'/'+name))
                ready.append(dict(k=key,sid=sid,eid=parent['content_item_id'],yr=int(year),g=int(g),m=int(m),
                    variant=meta['variant'],new_subject=not matches,paper_id=p['paper_id'],dt=date,
                    master=name,kind=kind,label=matches[0]['raw_subject_label'] if matches else p['subject'],total=total,qs=qs,points_url=p.get('points_url',p['url']),points_digest=p.get('points_sha256',p['sha256']),url=p['url'],digest=p['sha256'],
                    **(grade or {})))
            gap=''
            if not grade:
                gap=reason or ('remote_round' if date=='2020-04-24' else
                               'combined_areas' if name=='사회과학탐구' else
                               'threshold_review' if rows else 'no_complete_raw_table')
            audit.append([year,g,code,p['subject'],p['paper_id'],sid,cross,reason or 'candidate',
                          grade['certainty'] if grade else 'unavailable',date,meta['title'],meta['variant'],
                          len(p['answers'].split()),len(p['points'].split()),sum(q[0] for q in qs or []) or '',0,gap])
    counts=collections.Counter(r['sid'] for r in ready)
    for row in audit:
        if row[7]=='candidate' and counts[row[5]]>1:
            row[7:9]=['subject_collision','unavailable']
            row[-1]='subject_collision'
    ready=[r for r in ready if counts[r['sid']]==1]
    # Additional review applies only to the 143 originally unsupported papers.
    with (ROOT/'gap_review.csv').open() as f:
        review={x['paper_id']:x for x in csv.DictReader(f)}
    if len(review)!=143 or set(review)!={r[4] for r in audit if r[8]=='unavailable'}:
        raise ValueError('review scope changed')
    by_id={r['paper_id']:r for r in ready}
    for row in audit:
        if row[4] not in review:
            continue
        x=review[row[4]]
        if (x['exam'],x['subject'])!=(row[2],row[3]):
            raise ValueError('review identity mismatch')
        row[-1]=x['outcome']
        if not x['bounds']:
            continue
        bounds=list(map(int,x['bounds'].split()))
        if (x['outcome'] not in ('ebsi_round','secondary_raw') or row[9]=='2020-04-24'
                or len(bounds)!=8 or not row[14]>=bounds[0] or not all(a>b for a,b in zip(bounds,bounds[1:]+[0]))
                or not re.fullmatch('[a-f0-9]{64}',x['sha256'])):
            raise ValueError('invalid supplementary thresholds')
        by_id[row[4]].update(bounds=bounds+[0],certainty='estimated',cut_url=x['url'],cut_hash=x['sha256'])
        row[8],row[-1]='estimated',''
    return ready,audit


if __name__=='__main__':
    ready,audit=build()
    with (ROOT/'verification.csv').open('w',newline='') as f:
        w=csv.writer(f,lineterminator='\n')
        w.writerow('year grade exam subject evidence_id registry_subject comparison scoring cutoff date title variant answers points maximum live grade_gap'.split())
        w.writerows(audit)
    for a,b in PERIODS:
        rows=[r for r in audit if a<=int(r[0])<=b]
        print(a,collections.Counter(r[7] for r in rows),collections.Counter(r[8] for r in rows))
    print(collections.Counter(r[6] for r in audit))

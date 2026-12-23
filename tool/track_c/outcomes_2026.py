"""Extract the five pinned 2026 regular-admission PDFs to a private, non-serving batch.

python3 -B tool/track_c/outcomes_2026.py PRIVATE_ARCHIVE NEW_PRIVATE_DIRECTORY
Requires pdfplumber 0.11.11. No network or database access.
"""
from collections import Counter
from decimal import Decimal, ROUND_HALF_UP
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import sys

import pdfplumber

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'data/track_c'
COUNTS = ['모집인원', '지원인원', '경쟁률']
BEFORE = ['모집인원(이월전)', '모집인원(이월후)', '지원인원', '경쟁률', '충원최종순위']
SCORES = ['최고', '평균', '70%컷']


def check(condition, context):
    if not condition:
        raise ValueError(context)


def clean(v):
    return ''.join((v or '').replace('\x00', '').split())


def number(raw):
    v = clean(raw).removesuffix(':1').removesuffix('%')
    check(re.fullmatch(r'(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)(?:\.[0-9]+)?', v), raw)
    return Decimal(v.replace(',', ''))


def ratio(n, d, printed):
    check(d > 0 and (n/d).quantize(printed, rounding=ROUND_HALF_UP) == printed,
          ('ratio', n, d, printed))


class Batch:
    def __init__(self, source):
        self.source = source
        self.rows = {}
        self.seen = set()

    def add(self, track, unit, level, location, fields, values, population=None):
        check(track and unit and len(fields) == len(values), location)
        key = (track, unit, level)
        row = self.rows.setdefault(key, dict(track=track, unit=unit, scope=level, metrics=[]))
        page, table, index, columns = location
        check(len(columns) == len(fields), location)
        nums = {}
        for name, raw, column in zip(fields, values, columns):
            identity = (key, name, population)
            check(identity not in self.seen, identity)
            self.seen.add(identity)
            label = clean(raw)
            status = {'-': 'dash_unspecified', '실기': 'practical_instead_of_score',
                      '등록자2명이하': 'not_disclosed',
                      '미공개(등록인원3명이하)': 'not_disclosed'}.get(label, 'reported')
            value = None
            if status == 'reported':
                n = number(label)
                if '인원' in name or '순위' in name:
                    check(int(n) == n, location)
                if '백분위' in name:
                    check(n <= 100, location)
                if '등급' in name:
                    check(1 <= n <= 9, location)
                nums[name] = n
                value = str(n)
            basis = population or ('지원인원/모집인원' if name == '경쟁률' else name)
            row['metrics'].append(dict(metric=name, population=basis, value=value,
                                       status=status, marker=None if value else label,
                                       pdf_page=page, table=table, row=index, column=column))
        if '지원인원' in nums:
            ratio(nums['지원인원'], nums.get('모집인원', nums.get('모집인원(이월후)')), nums['경쟁률'])
        if '충원율' in nums:
            check(nums['모집인원'] + nums['충원인원'] == nums['전체합격인원'], location)
            ratio(nums['충원인원']*100, nums['모집인원'], nums['충원율'])


def page(doc, n, header):
    p = doc.pages[n-1].dedupe_chars()
    check(header in clean(p.extract_text()), (n, header))
    return p


def grid(p, j, shape):
    t = p.extract_tables()[j]
    check(len(t) == shape[0] and all(len(r) == shape[1] for r in t), (p.page_number,j))
    return [[clean(x) for x in r] for r in t]


def sookmyung(doc, b):
    p = page(doc, 57, '2026학년도정시모집입시결과')
    t = grid(p, 0, (7,6))
    check(t[0][-3:] == COUNTS, t[0])
    totals = {}
    for i, r in enumerate(t[1:6], 1):
        if r[0]:
            group = r[0].removeprefix('정시')
        track = group + ' ' + r[2].split('(')[0]
        totals[track] = number(r[3])
        b.add(track, '전체', '전형합계', (57,0,i,[3,4,5]), COUNTS, r[3:])
    for c in [3,4]:
        check(sum(number(r[c]) for r in t[1:6]) == number(t[6][c]), 'total')
    for j in (1,2,3):
        t = grid(p, j, (5,6) if j == 3 else (6,5))
        fields = ['모집인원','충원인원','전체합격인원','충원율']
        check(t[1][-4:] == fields, t[1])
        for i,r in enumerate(t[2:],2):
            if j == 3:
                if r[0]:
                    group = r[0]
                track = group + ' 사회배려전형'
            else:
                track = ('가군' if j == 1 else '나군') + ' 일반학생전형'
            totals[track] -= number(r[-4])
            b.add(track,r[-5],'발표구분',(57,j,i,range(len(r)-4,len(r))),fields,r[-4:])
    check({k:v for k,v in totals.items() if v} == {'가군 특성화고졸재직자전형':10}, totals)


def tongmyong(doc, b):
    p = page(doc,27,'2026학년도정시모집경쟁률')
    table = p.find_tables()[0]
    t = grid(p,0,(27,5))
    check(t[1][1:] == ['경쟁률','평균점수','70%CUT','충원발표'], t[1])
    # Outer borders are open. Use the vertical extent of each ratio cell, including merged rows.
    for i, r in enumerate(t[2:],2):
        x,y,_,bottom = table.rows[i].cells[1]
        names = p.crop((0,y,x,bottom)).extract_text().splitlines()
        unit = ' / '.join(map(clean,names))
        last = clean(p.crop((table.rows[2].cells[3][2],y,p.width,bottom)).extract_text())
        check(len(names) == {15:8,20:4}.get(i,1), (i,names))
        key = ('㉮-㉯-㉰군 일반전형',unit,'통합발표' if len(names)>1 else '학과')
        b.add(*key,(27,0,i,[1,4]),['경쟁률','충원발표'],[r[1],last])
        vals = [r[2],r[3]] if r[2]!='실기' else ['실기']*2
        b.add(*key,(27,0,i,[2,3] if r[2]!='실기' else [2,2]),
              ['대학산출평균점수','대학산출70%컷'],vals,'최종등록자')


def cheongju(doc,b):
    groups = []
    for n, pop in [(16,'최종합격자'),(17,'최초합격자')]:
        p = page(doc,n,pop)
        t = grid(p,0,(60,12 if n==16 else 8))
        check(t[1][-6] == '수능원백분위' and t[1][-3] == '수능등급', n)
        for i,r in enumerate(t[3:],3):
            unit = r[1] or r[0]
            key = ('정시 전체', unit, '모집단위')
            if n==16:
                groups.append(unit)
                b.add(*key,(n,0,i,range(2,6)),COUNTS+['추가합격'],r[2:6])
                if i==58 and not r[-1]:
                    # Missing vertical divider in the final grade column.
                    parts = next(line.split() for line in p.extract_text().splitlines()
                                 if line.startswith('군사학과(남)'))
                    check(parts[:-1] == r[1:-1] and len(parts)==11, parts)
                    r[-1] = parts[-1]
            else:
                check(groups[i-3]==unit,unit)
            fields = [label+s for label in ('수능원백분위','수능등급(참고)') for s in SCORES]
            b.add(*key,(n,0,i,range(len(r)-6,len(r))),fields,r[-6:],pop)


def donga(doc,b):
    pages = [page(doc,n,h) for n,h in [(1,'정시모집정원내'),(2,'정원내등록자'),(3,'예체능계열')]]
    for n, width, height, shift in [(1,14,36,0),(2,16,26,2)]:
        for i,r in enumerate(grid(pages[n-1],0,(height,width))[3:],3):
            if n==2 and i==21:
                check(list(filter(None,r))==['석당'], r)
                continue
            cols = [x+shift for x in [3,6,9,10,11]]
            b.add('정원내 '+r[2+shift],r[1+shift],'모집단위',(n,0,i,cols),BEFORE,[r[x] for x in cols])
    unmatched = set(b.rows)
    for n,j,size in [(2,4,40),(3,0,21)]:
        for i,r in enumerate(grid(pages[n-1],j,(size,9))[3:],3):
            key = ('정원내 '+r[2],r[1],'모집단위')
            unmatched.remove(key)
            hidden = r[3].startswith('미공개')
            fields = [prefix+s for prefix in ['수능반영과목환산점수','수능반영과목등급'] for s in SCORES]
            b.add(*key,(n,j,i,[3]*6 if hidden else range(3,9)),fields,
                  [r[3]]*6 if hidden else r[3:],'등록자')
    check(not unmatched,unmatched)
    for i,r in enumerate(grid(pages[2],1,(10,15))[3:],3):
        if r[0]:
            track = r[0]
        b.add(track,r[1],'모집단위',(3,1,i,range(2,7)),BEFORE,r[2:7])
        cols = [7,9,11,13]
        b.add(track,r[1],'모집단위',(3,1,i,cols),
              ['수능(교과)최고등급','수능(교과)평균등급','실기최고점수','실기평균점수'],
              [r[x] for x in cols],'등록자')


def jeonju(doc,b):
    for n,size,prefix in [(92,33,'수능백분위'),(93,26,'발표등급')]:
        t = grid(page(doc,n,'등록자2명이하는미공개'),0,(size,11))
        check(t[0][3:7] == COUNTS+['충원합격인원'],t[0])
        for i,r in enumerate(t[2:],2):
            if r[0]:
                track = r[0]
            key = (track,r[2],'모집단위')
            b.add(*key,(n,0,i,range(3,7)),COUNTS+['충원합격인원'],r[3:7])
            hidden = r[7]=='등록자2명이하'
            b.add(*key,(n,0,i,[7]*3 if hidden else range(7,10)),
                  [prefix+s for s in SCORES],[r[7]]*3 if hidden else r[7:10],'최종등록자')


def encode(obj):
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(',',':'))


def generate(archive, out):
    check(not out.resolve().is_relative_to(ROOT), 'Use a new private directory outside Git')
    check(pdfplumber.__version__ == '0.11.11', 'Recheck table coordinates before changing parser')
    manifest = json.loads((DATA/'outcomes_2026_sources_pending.json').read_text())
    check(manifest['year']==2026 and manifest['phase']=='정시', 'scope')
    members = json.loads((DATA/'members_pending.json').read_text())['members']
    parsers = {'숙명여자대학교':sookmyung, '동명대학교':tongmyong, '청주대학교':cheongju,
               '동아대학교':donga, '전주대학교':jeonju}
    rows = []
    summary = {}
    for i,source in enumerate(manifest['sources']):
        name = source['name']
        check(members[name]['id']==source['university_id'], name)
        path = archive/f'results26-{i}.pdf'
        check(sha256(path.read_bytes()).hexdigest()==source['sha256'], 'Source changed: '+name)
        b = Batch(source)
        with pdfplumber.open(path) as doc:
            parsers.pop(name)(doc,b)
        stats = Counter(m['status'] for r in b.rows.values() for m in r['metrics'])
        summary[name] = dict(groups=len(b.rows), slots=len(b.seen), **stats)
        for key,r in b.rows.items():
            uid = source['university_id']
            fingerprint = sha256(encode([uid,2026,'정시',*key]).encode()).hexdigest()
            rows.append(dict(group_id=fingerprint,university_id=uid,year=2026,phase='정시',
                             source=source,revision=source['sha256'],campus_id=None,
                             comparison_allowed=False,prediction_allowed=False,public=False,
                             status='PENDING_SCOPE_REVIEW', **r))
    check(not parsers and len({x['group_id'] for x in rows})==len(rows), 'scope overlap')
    table = 'admissions_private.track_c_regular_2026_review'
    payload = encode(rows)
    check('$facts$' not in payload, 'delimiter')
    sql = f"""-- Private source scopes only. No publication or client access.
begin;
create table {table} (
 group_id text primary key,
 university_id uuid not null references public.universities(id),
 payload jsonb not null,
 check (payload @> '{{"year":2026,"public":false,"comparison_allowed":false,"prediction_allowed":false}}')
);
revoke all on {table} from public,anon,authenticated,service_role;
alter table {table} enable row level security;
insert into {table}
select x->>'group_id',(x->>'university_id')::uuid,x
from jsonb_array_elements($facts${payload}$facts$::jsonb) as x;
do $check$
begin
 if (select count(*) from {table}) <> {len(rows)}
 or has_table_privilege('anon','{table}','select')
 or has_table_privilege('authenticated','{table}','select')
 or exists(select from {table} b join public.universities u on b.university_id=u.id
           where u.is_active is not true)
 or exists(select from {table} b join public.admission_units m using(university_id)
           join public.admissions_history h on h.unit_id=m.id where h.year=2026)
 then raise exception 'REVIEW_BATCH_CONFLICT'; end if;
end $check$;
commit;
"""
    os.umask(0o077)
    out.mkdir(mode=0o700)
    (out/'review.sql').write_text(sql)
    (out/'summary.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2)+'\n')
    (out/'SHA256SUMS').write_text(''.join(
        f'{sha256((out/name).read_bytes()).hexdigest()}  {name}\n'
        for name in ('review.sql','summary.json')))
    print(encode(summary))


if __name__ == '__main__':
    generate(*map(Path,sys.argv[1:]))

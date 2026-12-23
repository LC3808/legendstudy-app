"""Resolve only scope exceptions and unlinked ratios. Never serves or applies SQL.
Arguments: C0 root, private PDF directory, original review.sql, new private folder.
"""
from collections import Counter, defaultdict
from functools import lru_cache
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import sys

import pdfplumber
from prepare_increment import ROOT, DATA, compact, identity, read, track_key
from verify_scopes import check

TABLE = 'admissions_private.track_c_review_20261223'
BASE = '92733065e9501b2980ef777a433d723a158d9d6b203790711306cb1137eef3c9'


def require(test, message):
    if not test:
        raise ValueError(message)


def link(scope, candidates):
    """Consume complete published lists. A comma may be part of a unit name."""
    parts = re.split(r'(?:^|\n)(?:자연과학|공학|예체능|인문사회|의학|광역)계열\s*:', scope)
    if parts[0].strip() or len(parts) < 2:
        return []

    @lru_cache(None)
    def parse(s):
        options = []
        for name, uid in candidates:
            if s == name:
                options.append([uid])
            elif name and s.startswith(name+','):
                options.extend([uid]+rest for rest in parse(s[len(name)+1:]))
            if len(options) > 1:
                return options[:2]
        return options

    ids = []
    for part in parts[1:]:
        options = parse(compact(part))
        if len(options) != 1:
            return []
        ids.extend(options[0])
    return ids if len(ids) == len(set(ids)) else []


def resolve(kind, doc, archive, source, parse):
    ratio = kind == 'ratios'
    audit = read(DATA/f'{kind}_scope_audit.json')
    digest = source['source_sha256']
    raw = archive/(digest+'.pdf')
    require(sha256(raw.read_bytes()).hexdigest() == digest == audit['source_sha256'], kind)
    require(sha256((DATA/f'{kind}_2028_pending.json').read_bytes()).hexdigest()
            == audit['candidate_sha256'], 'audit')
    pages = defaultdict(list)
    for idx, reasons in audit['review'].items():
        if 'institution' in reasons or 'campus' in reasons:
            rec = doc['rows'][int(idx)]
            pages[rec['page']].append(rec)
    with pdfplumber.open(raw) as pdf:
        for page, rows in pages.items():
            pp = pdf.pages[page-1]
            words, tables = pp.extract_words(), pp.find_tables()
            for rec in rows:
                t = tables[rec['table']]
                if not hasattr(t, 'grid'):
                    t.grid = t.extract()
                grid = t.grid
                require(grid[0][1:4] == ['지역','캠퍼스','모집시기'] and
                        grid[0][6] == '전형명' and grid[0][7] == (
                        '모집단위' if ratio else '모집단위별 모집인원'), page)
                i = rec['row']
                cells = t.rows[i].cells
                box = cells[7]
                # Read the containing cells independently, not the last region change.
                def parent(col):
                    found = [j for j, row in enumerate(t.rows) if row.cells[col]
                             and row.cells[col][1] <= box[1] and row.cells[col][3] >= box[3]]
                    require(len(found)==1, (page, i, col))
                    return found[0]
                def extract(b, left, right):
                    return ''.join(w['text'] for w in words if left <= w['x0'] < right
                                   and b[1] <= (w['top']+w['bottom'])/2 < b[3])
                reg, camp = parent(1), parent(2)
                region_box = t.rows[reg].cells[1]
                name = extract(region_box, 35, region_box[0])
                region, campus = grid[reg][1], grid[camp][2]
                r = dict(rec, campus_label=campus if ratio else compact(campus))
                require(set(check(r,name,region,campus,grid[i],ratio,parse)) <= {'zero_notice'},
                        (kind,page,i,name,region,campus))
                if not ratio:
                    require(int(extract(box,box[2],825).replace(',','')) == r['total'], (page,i))
                else:
                    require(grid[1][9:19]==['국어',None,'수학',None,'영어','탐구',None,
                            '제2외국어/\n한문','한국사','반영\n영역수'], page)
                meta = dict(source=source,year=2028,document='입학전형 시행계획',campus_id=None,
                            revision=digest,group=track_key(r),page=page,table=r['table'],row=i,
                            university_id=r['university_id'],region_row=reg,campus_row=camp,
                            prior_label=rec['campus_label'])
                yield r, meta
            pp.close()


def generate(c0, archive, baseline, dest):
    require(not dest.resolve().is_relative_to(ROOT), 'private output only')
    sys.path.insert(0,str(c0/'tool/internal_admissions'))
    from import_institutional_quotas import parse_units
    mapping = defaultdict(list)
    for r in read(c0/'data/internal_admissions/institutional_quotas_2028.json')['records']:
        k = track_key(dict(r,region=r['region_as_published'],campus_label=r['campus_as_published'],
                           category=r['selection_type']))
        mapping[k].append((compact(r['unit']),r['id']))
    pending, used = [], set()
    require(sha256(baseline.read_bytes()).hexdigest()==BASE, 'baseline revision')
    for line in baseline.open():
        if "select 'history'," in line:
            break
        if "select 'plan'," not in line and "select 'ratios'," not in line:
            continue
        sql, value = line.split(" from (select '",1)
        item = json.loads(value.split("'::jsonb v)")[0].replace("''","'"))
        if 'track_id' in item:
            mapping[tuple(item['group'])].append((compact(item['unit']),item['track_id']))
        elif item['track_ids']:
            used.update(item['track_ids'])
        else:
            pending.append((sql.split("'")[-2],item))
    require(len(pending)==854, 'unlinked count')
    sources = read(DATA/'monitor.json')
    stats = Counter()
    entries, fresh = [], []
    for r, meta in resolve('plan',read(DATA/'plan_2028_pending.json'),archive,sources[0],parse_units):
        k = meta['group']
        for pos,(unit,count) in enumerate(r['units']):
            if count>0:
                key = (*k,compact(unit))
                uid = identity(k[0],2028,None,' '.join(r['region'].split()),k[2],unit)
                fresh.append((key,dict(meta,unit=unit,unit_id=uid,places=count,
                    track_id=identity('plan',key),unit_index=pos,
                    labels={a:b for a,b in r.items() if a not in ('units','total')})))
    freq = Counter(key for key,_ in fresh)
    for key, item in fresh:
        if freq[key]>1 or key[-1] in dict(mapping[key[:-1]]):
            stats['overlap_held']+=1
            continue
        mapping[key[:-1]].append((key[-1],item['track_id']))
        entries.append(('plan',item))
        stats['plan']+=1
    ratio = read(DATA/'ratios_2028_pending.json')
    for r,meta in resolve('ratios',ratio,archive,sources[3],parse_units):
        stats['ratio_campus_changed']+=int(compact(meta['prior_label'])!=compact(r['campus_label']))
        pending.append((None,dict(meta,record=r,fields=ratio['fields'],conversion=False)))
    proposals = [(fp,item,link(item['record']['unit_scope'],mapping[tuple(item['group'])]))
                 for fp,item in pending]
    duplicates = Counter(uid for _,_,ids in proposals for uid in ids)
    for fp,item,ids in proposals:
        if any(uid in used or duplicates[uid]!=1 for uid in ids):
            ids=[]
        if not fp:
            entries.append(('ratios',dict(item,track_ids=ids)))
            stats['ratio_scope_recovered']+=1
        elif ids:
            entries.append(('ratio_links',dict(item,base_fingerprint=fp,track_ids=ids)))
        if ids:
            stats['ratio_links']+=len(ids)
            stats['existing_exact' if fp else 'recovered_exact']+=1
    stats['remaining_plan']=9880-stats['plan']
    stats['remaining_ratios']=31-stats['ratio_scope_recovered']
    os.umask(0o077)
    dest.mkdir(mode=0o700)
    digest = emit(entries,dest)
    print(json.dumps(dict(stats=stats,sql_sha256=digest,public=False,conversion=False),indent=2))


def emit(entries, dest):
    # Overlay retains the original scope fingerprint and every existing ID.
    values = []
    for kind,item in entries:
        raw = json.dumps(item,sort_keys=True,ensure_ascii=False,separators=(',',':'))
        values.append(dict(kind=kind,payload=item,fingerprint=sha256(raw.encode()).hexdigest()))
    blob = json.dumps(values,sort_keys=True,ensure_ascii=False,separators=(',',':'))
    require('$delta$' not in blob, 'delimiter')
    sql = f"""begin;
lock table {TABLE} in share row exclusive mode;
create temporary table plan_delta on commit drop as
 select x->>'kind' kind,x->'payload' payload,x->>'fingerprint' fingerprint,
        (x->'payload'->>'university_id')::uuid university_id
 from jsonb_array_elements($delta${blob}$delta$::jsonb) x;
do $guard$
begin
 if exists(select from plan_delta d left join public.universities u on d.university_id=u.id
           where u.is_active is not true)
 or exists(select from plan_delta d where d.kind='ratio_links' and not exists(
   select from {TABLE} b where b.kind='ratios' and b.university_id=d.university_id
   and b.fingerprint=d.payload->>'base_fingerprint' and b.payload->'track_ids'='[]'::jsonb
   and b.payload - 'track_ids'=d.payload - 'track_ids' - 'base_fingerprint' and not b.public_release))
 or exists(select from plan_delta d join {TABLE} b using(university_id)
   where (d.kind='plan' and b.kind='plan' and b.payload->>'track_id'=d.payload->>'track_id')
   or (d.kind='ratios' and b.kind='ratios' and b.payload->'revision'=d.payload->'revision'
     and b.payload->'page'=d.payload->'page' and b.payload->'table'=d.payload->'table'
     and b.payload->'row'=d.payload->'row')
   or (d.kind='ratio_links' and b.kind='ratio_links'
     and b.payload->>'base_fingerprint'=d.payload->>'base_fingerprint'))
 or exists(select from (select payload,true fresh from plan_delta union all
                        select payload,false from {TABLE} where kind in ('ratios','ratio_links')) delta,
           lateral jsonb_array_elements_text(payload->'track_ids') t(id)
           group by t.id having count(*)>1 and bool_or(fresh))
 or has_table_privilege('authenticated','{TABLE}','select')
 or has_table_privilege('anon','{TABLE}','select')
 or not (select relrowsecurity from pg_class where oid='{TABLE}'::regclass)
 then raise exception 'INVALID_PLAN_DELTA'; end if;
end $guard$;
insert into {TABLE}(kind,university_id,payload,fingerprint)
 select kind,university_id,payload,fingerprint from plan_delta;
commit;
"""
    (dest/'review.sql').write_text(sql)
    return sha256(sql.encode()).hexdigest()


if __name__=='__main__':
    generate(*map(Path,sys.argv[1:]))

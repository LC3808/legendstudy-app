"""Build unpublished, non-comparable Adiga outcome facts from private portal snapshots."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import re
import sys
import json


def knu_2025(raw, source):
    # KNU publishes a college column and names the track above the table.
    from official_data import PublicTables, value, compact
    from uuid import uuid5, NAMESPACE_URL
    doc = PublicTables()
    doc.feed(raw.decode())
    for index, section, track in [(9,'con_22','학생부종합전형 지역인재'),(20,'con_32','교과 우수자 전형')]:
        table = doc.tables[index]
        grid = doc.grid(table)
        if (table['section'] != section or compact(track) not in compact(doc.sections[section][:50])
                or '2025학년도전형결과' not in compact(doc.section_prefix[section])
                or grid[1][:8] != ['단과대학','모집단위','모집인원','지원인원','경쟁률','입학인원','추합최종번호','추합인원']
                or grid[1][10:14] != ['평균','표준편차','50%','70%'] or grid[0][10]!='입학자 학생부 등급'):
            raise ValueError('KNU scope changed')
        for i, cells in enumerate(grid[2:],2):
            if len(cells)!=15 or not cells[1] or cells[1] in ('계','합계','소계'):
                continue
            route = dict(university_id=source['university_id'],university_name='경북대학교',campus=None,
                         unit=' / '.join(dict.fromkeys(cells[:2])),track=track,admission_year=2025,
                         phase='not_explicitly_resolved',selection_type=track,applicant_scope='as_published')
            key = str(uuid5(NAMESPACE_URL,json.dumps(route,sort_keys=True,ensure_ascii=False)))
            for col,metric,unit,pop in [(2,'recruitment_places','명','announced_recruitment'),
                                       (3,'applicant_count','명','applicants'),
                                       (4,'competition_ratio','대1','applicants_per_recruitment_place'),
                                       (6,'supplementary_last_rank','순위','final_supplementary_offer_rank'),
                                       (7,'supplementary_count','명','supplementary_offers'),
                                       (10,'school_grade_mean','등급','entrants'),
                                       (12,'school_grade_cut_50','등급','entrants'),
                                       (13,'school_grade_cut_70','등급','entrants')]:
                number,status=value(cells[col],metric)
                yield dict(route=route,route_id=key,metric_key=metric,unit=unit,population=dict(kind=pop),
                           value=number,value_status=status,locator=dict(section=section,table_index=index,
                           row_index=i,column_index=col,header=grid[0][col]+'|'+grid[1][col]))


def build(root, archive, output, portal_year=None):
    sys.path.insert(0, str(root/'tool/internal_admissions'))
    from official_data import extract_outcomes
    registry = Path('supabase/candidates/track_c/registry.sql').read_text()
    ids = {n:u for u,n in re.findall(r"\('([0-9a-f-]{36})','([^']+)'",registry)}
    menu = (archive/'univ.html').read_text()
    codes = dict(re.findall(r'<label for="UNI_(\d+)">\s*([^<\s]+)',menu))
    sources, facts, headers = [], {}, {}
    pattern = '202[456]' if portal_year is None else str(int(portal_year))
    for path in sorted(archive.glob(f'???????-{pattern}.html')):
        code, year = path.stem.split('-')
        raw = path.read_bytes()
        page = raw.decode()
        name = re.search(r'<h4 class="tclr h2 bold">([^<]*)',page)[1].strip()
        if codes[code] != name+'[본교]' or f'name="searchSyr" value="{year}"' not in page:
            raise ValueError(path.name)
        url = 'https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr='+year+'&unvCd='+code
        source = dict(id='adiga-'+path.stem,url=url,portal_year=int(year),university_id=ids[name],
                      university_name=name,campus=None,portal_label=codes[code],source_sha256=sha256(raw).hexdigest())
        site = re.search(r'fnOpenNewUrl\(&quot;([^&]+)&quot;\)"[^>]*>입시홈페이지',page)
        if site:
            source['admission_site_as_listed'] = site[1].replace('\\','')
        rows, skipped = extract_outcomes(raw,source)
        if code=='0000005' and year=='2026' and not rows:
            rows = list(knu_2025(raw,source))
            source['extractor']='knu-2025-two-level'
        source['exceptions'] = Counter(x['reason'] for x in skipped)
        sources.append(source)
        for r in rows:
            route = r['route']
            if '000' in route['track']:
                source['exceptions']['placeholder_track'] += 1
                continue
            if route['admission_year'] != int(year)-1 or r['value_status'] == 'unparsed':
                source['exceptions']['unresolved'] += 1
                continue
            loc = r['locator']
            definition = (r['metric_key'],r['unit'],r['population']['kind'],loc['header'])
            col = headers.setdefault(definition,len(headers))
            item = facts.setdefault(r['route_id'],dict(source=source['id'],route=route,metrics=[]))
            if item['source'] != source['id']:
                raise ValueError('Conflicting source')
            item['metrics'].append([col,r['value'],r['value_status'],loc['section'],loc['table_index'],
                                    loc['row_index'],loc['column_index']])
    result = dict(public=False,stage='PENDING_SCOPE_REVIEW',comparison_allowed=False,prediction_allowed=False,
                  denominator=None,checked_on='2026-12-23',extractor='adiga-table-v1',sources=sources,
                  definitions=list(headers),definition_fields=['metric','unit','population','published_header'],
                  fields=['definition','value','status','section','table','row','column'],routes=facts)
    output.write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')).replace('},"','},\n"')+'\n')
    print(len(sources),len(facts),sum(len(x['metrics']) for x in facts.values()))


if __name__ == '__main__':
    build(*map(Path, sys.argv[1:4]), *sys.argv[4:])

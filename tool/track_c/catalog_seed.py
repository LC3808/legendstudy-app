"""Build offline seed SQL from the pinned C0 tree (git archive eb62cf6c data/internal_admissions tool/internal_admissions).
Use --source pointing at the extracted root. Review and run in the same transaction as catalog.sql.
Never ships an original document. Both source-stage and comparison gates survive import.
"""
import argparse
from collections import defaultdict
from pathlib import Path
import json
import re
import sys
import uuid


def identity(*parts):
    return str(uuid.uuid5(uuid.NAMESPACE_URL, 'legendstudy/admissions/' + json.dumps(parts, ensure_ascii=False)))


def compact_units(dto):
    """Partition the existing v3 DTO without leaking unrelated routes or source locators."""
    groups = defaultdict(list)
    for row in dto['metric_rows']:
        route = dto['routes'][row[0]]
        groups[route['admission_year'], route['unit']].append(row)
    for (year, name), rows in groups.items():
        part = dict(dto, metric_rows=[list(r) for r in rows],
                    metric_units={r[1]: dto['metric_units'][r[1]] for r in rows})
        for pos, key in [(0, 'routes'), (4, 'sources'), (9, 'comparison_contracts')]:
            index = {}
            part[key] = []
            for row in part['metric_rows']:
                old = row[pos]
                if old not in index:
                    index[old] = len(index)
                    part[key].append(dto[key][old])
                row[pos] = index[old]
        yield year, name, part


def insert(table, rows, conflict=''):
    if not rows:
        return
    fields = list(rows[0])
    columns = ','.join(fields)
    for start in range(0, len(rows), 100):
        payload = json.dumps(rows[start:start+100], ensure_ascii=False, separators=(',', ':'))
        assert '$seed$' not in payload
        print(f'insert into public.{table} ({columns}) select {columns} from '
              f'jsonb_populate_recordset(null::public.{table},$seed$' + payload + '$seed$::jsonb) ' + conflict + ';')


def generate(root):
    sys.path.insert(0, str(root/'tool/internal_admissions'))
    from official_data import history
    data = root/'data/internal_admissions'

    def load(stem):
        return json.loads((data/(stem+'.json')).read_text())

    quotas = load('institutional_quotas_2028')
    sources = {s['id']: s for s in load('institutional_adiga_sources')['sources']}
    keys = {(r['route']['university_id'], r['route']['campus'] or '')
            for r in load('official_outcomes')['records']}
    units, tracks, campus_rows, outcomes = {}, [], [], []
    universities = {r['university_name']: r['university_id'] for r in quotas['records']}
    aliases = defaultdict(list)
    app = Path(__file__).resolve().parents[2]/'lib/features/universities/domain/university_search_query.dart'
    for alias, name in re.findall(r"'([^']+)': '([^']+)'", app.read_text()):
        aliases[name].append(alias)
    aliases['연세대학교'].extend(['연대', '연세대'])
    aliases['고려대학교'].extend(['고대', '고려대'])
    print("set local standard_conforming_strings=on;")
    for name, values in sorted(aliases.items()):
        payload = json.dumps(values, ensure_ascii=False)
        assert "'" not in name + payload
        print(f"""insert into public.admission_university_info as i(university_id,aliases)
select id,array(select jsonb_array_elements_text('{payload}'::jsonb))
from public.universities where split_part(name,'(',1)='{name}' and is_active
on conflict(university_id) do update set aliases=array(select distinct a from unnest(i.aliases||excluded.aliases) a order by a);""")

    # Only campuses independently identified in archived official records.
    for name, campus, region in [('연세대학교','서울','서울'), ('연세대학교','미래','강원 원주'),
                                 ('건국대학교','GLOCAL','충북 충주'), ('단국대학교','죽전','경기 용인'),
                                 ('단국대학교','천안','충남 천안'), ('중앙대학교','서울','서울')]:
        u = universities[name]
        campus_rows.append(dict(id=identity(u, campus), university_id=u, name=campus, region=region))
    insert('admission_campuses', campus_rows)

    def unit(u, year, name, campus=None, region=None, label=None):
        key = identity(u, year, campus, region, label, name)
        units[key] = dict(id=key, university_id=u, year=year, name=name, region=region, history_group=None,
                          scope_label=label, campus_state='verified' if campus else 'unknown',
                          campus_id=identity(u, campus) if campus else None)
        return key

    for r in quotas['records']:
        source = sources[r['source_id']]
        assert r['source_sha256'] == source['source_sha256']
        assert r['verification_status'] == 'INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED'
        # Published main/second labels do not establish physical campus identity.
        region = ' '.join(r['region_as_published'].split())
        label = ''.join(r['campus_as_published'].split())
        key = unit(r['university_id'], r['admission_year'], r['unit'], region=region, label=label)
        phase = next((k for k in ('수시', '정시') if r['phase'].startswith(k)), '기타')
        details = {'모집시기': r['phase'].replace('\n',' '), '정원 구분': r['quota_scope'],
                   '자료 구분': f'{region} · {label} (캠퍼스 미확인)', '검증': '어디가 집계 자료 · 대학 원문 대조 전'}
        if r['value'] == '0':
            details['유의사항'] = '이월 가능 인원은 별도 확인이 필요합니다.'
        tracks.append(dict(id=r['id'], unit_id=key, name=r['track'], category=r['selection_type'],
                           phase=phase, quota=r['value'], special=r['quota_scope']=='정원외' or
                           bool(re.search('농어촌|지역인재|특별전형|기회균형|재직자',r['track'])),
                           details=details, page=r['locator']['pdf_page'], url=source['notice_url'],
                           kind='입학전형 시행계획 (일부 모집인원)', published_on=source['published_on'],
                           checked_on=source['collected_on'], data_as_of=quotas['data_as_of'],
                           source_sha256=r['source_sha256'],
                           locator={k:v for k,v in r['locator'].items() if k!='source_cell'},
                           verification_status=r['verification_status'], revision=1))

    # Explicit, reviewed scope. No name-only joins and no inference from 본교.
    nursing = universities['연세대학교']
    current = unit(nursing, 2028, '간호학과', '미래')
    plan = next(r['source'] for r in load('track_a_catalog')['catalog']
                if r['key']=='yonsei-mirae-2028-humanities')
    if plan['sha256'] != '4161400373b34e636d015deb2a3a1d585c23c9034771d5da156562b0e6dd0aa4':
        raise ValueError('Recheck the 2028 Mirae plan before publishing')
    for phase, name, category, quota, pages, details in [
        ('수시', '교과우수자(일반형)', '학생부교과', '5', [7,11,12], {
            '지원 자격': '국내 정규고 전 과정 이수, 2024년 2월 이후 졸업(2028년 2월 예정 포함). 특성화고·직업과정·마이스터고·영재학교·위탁교육 및 학교폭력 처분 제한은 PDF 11쪽 확인',
            '전형 요소': '교과 90% · 출결 10% (통합 유형)',
            '수능최저': '국어·수학·영어·탐구(상위 1) 중 2개 합 4등급 이내. 직업탐구 및 제2외국어·한문 대체 불가',
            '학생부 반영': '교육과정에 따라 계산 기준이 다릅니다. PDF 11~12쪽 확인',
        }),
        ('정시', '일반전형', '수능', '10', [8,29,30], {
            '모집군': '가군 · 자연 유형',
            '지원 자격': '국내외 정규고 졸업(2028년 2월 예정 포함) 또는 동등 학력 및 2028 수능 응시조건 충족',
            '전형 요소': '수능 950점 · 교과 50점. 출결 및 학교폭력 감점 기준은 PDF 30쪽 확인',
            '수능 반영': '800점 기준 국어 200 · 수학 300 · 영어 100 · 통합과학 150 · 통합사회 40 · 한국사 10',
            '영어·한국사': '등급 환산점수 적용. 국어·수학·통합과학·통합사회는 표준점수 반영',
            '모집인원 참고': '수시 이월에 따라 달라질 수 있습니다.',
        })
    ]:
        details['공식 자료'] = '미래캠퍼스 시행계획 PDF ' + '·'.join(map(str,pages)) + '쪽'
        tracks.append(dict(id=identity(current,phase,name), unit_id=current, name=name, category=category,
                           phase=phase, quota=quota, special=False, details=details, page=pages[0],
                           url=plan['url'], kind='입학전형 시행계획', published_on=None,
                           checked_on='2026-12-23', data_as_of=None, source_sha256=plan['sha256'],
                           locator={'pages':pages,'unit':'간호학과','publication_month':plan['published_on']},
                           verification_status='VERIFIED', revision=1))

    for u, campus in sorted(keys):
        for year, name, dto in compact_units(history(u, campus or None)):
            key = unit(u, year, name, campus or None)
            outcomes.append(dict(id=identity(key, 'history', 1), unit_id=key, year=year, dto=dto))

    for year in (2023, 2024, 2025, 2028):
        key = identity(nursing, year, '미래', None, None, '간호학과')
        units[key]['history_group'] = current
    insert('admission_units', list(units.values()))
    insert('admission_tracks', tracks)
    insert('admissions_history', outcomes)
    print(f'-- {len(units)} scoped units, {len(tracks)} plan records, {len(outcomes)} historical unit DTOs')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    generate(parser.parse_args().source.resolve())

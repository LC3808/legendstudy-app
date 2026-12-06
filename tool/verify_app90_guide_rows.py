import json,re,hashlib
from pathlib import Path
from decimal import Decimal
D=Path(__file__).resolve().parents[1]/'data/mock_expansion/app90_answers_20261206';C=Path('/private/tmp/app90-answers');p=D/'guide_domain_independent_review.json';x=json.loads(p.read_text());approved_visuals=x['visuals'];verified=[]
for item in json.loads((D/'verified_union_subset.json').read_text())['papers']:
 if 'points_proof' not in item:continue
 proof=item['points_proof'];source=proof['official_domain_source'];tables=[t for t in x['sources'] if t['cache_file']==source['cache_file']]
 if source['cache_file'].endswith('.html'):tables=[t for t in tables if t['table_index']==item['grade']]
 assert len(tables)==1
 label=item['subject_label'];keyword=label if label in ('국어','영어','한국사') else ('통합사회' if label in ('사회','통합사회') else '통합과학') if item['year']==2026 and item['grade']<3 else '탐구'
 rows=[row for row in tables[0]['rows'] if any(keyword in cell for cell in row)];assert len(rows)==1
 cells=[re.sub(r'\s','',c) for c in rows[0]];domain={Decimal(v) for v in proof['domain']}
 assert any(set(Decimal(v) for v in re.split(r'[,\s]+',c.strip()))==domain for c in rows[0] if re.fullmatch(r'[\d.,\s]+',c) and ',' in c)
 assert any(c==str(item['question_count']) or c.startswith(str(item['question_count'])+'(') for c in cells)
 assert any(c==str(item['max_score']) or c.startswith(str(item['max_score'])+'(') for c in cells)
 verified.append({'exam_subject_id':item['exam_subject_id'],'guide_sha256':source['sha256'],'matched_cells':rows[0],'domain':proof['domain'],'status':'INDEPENDENT_EXACT_ROW_MATCH'})
x['matched_candidates']=verified;x['status']='INDEPENDENT_TABLE_AND_EXACT_ROW_MATCH_PASS';x['visual_scope']='Eight independently extracted guide tables rendered with Korean font and inspected; original HWP native page layout NOT_TESTED.';x['visuals']=[{'file':f'guide-domain-table-{i+1}.png','sha256':hashlib.sha256((C/f'guide-domain-table-{i+1}.png').read_bytes()).hexdigest(),'status':'PASS'} for i in range(8)];assert x['visuals']==approved_visuals,'Explicit visual review required after rendering changes';p.write_text(json.dumps(x,ensure_ascii=False,indent=2)+'\n');print('exact proof rows',len(verified))

"""Compile the exact DB policy payload for the native/guest grade resolver.
No policy inference, subject-name rules, network or DB writes.
"""
import argparse
import hashlib
import json
import re
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SOURCE=Path('supabase/candidates/grade_policy_20261206/policy_payload.json')
EXTRA_SOURCE=Path('data/mock_expansion/app90_cutoffs_20261206/verified_key_policy_payload.json')
FINAL_EXTRA_SOURCE=Path('data/mock_expansion/app90_cutoffs_20261206/verified_key_policy_payload_final.json')
DEST=Path('lib/features/study/scoring/practice_grade_policy_data.dart')
METHODS={'A':'official_absolute','B':'official_raw','C':'external_estimate','D':'internal_estimate'}

def build(root=ROOT):
    raw=(root/SOURCE).read_bytes()
    payload=json.loads(raw)
    entries=payload if isinstance(payload,list) else payload.get('entries',payload.get('policies'))
    assert isinstance(entries,list),'policy payload must contain entries'
    extra_source=FINAL_EXTRA_SOURCE if (root/FINAL_EXTRA_SOURCE).exists() else EXTRA_SOURCE
    final=extra_source==FINAL_EXTRA_SOURCE
    extra_raw=(root/extra_source).read_bytes()
    extra=json.loads(extra_raw)
    entries=entries+extra['policies']
    known={}
    p=root/'data/mock_expansion/task03b/load_data.json'
    for k in json.loads(p.read_text())['answer_key_versions']:
        known[k['id']]=k
    answer_package='app90_answers_final_20261206' if final else 'app90_answers_20261206'
    candidate_keys=json.loads((root/'supabase/candidates'/answer_package/'payload.json').read_text())['keys']
    for k in candidate_keys:
        assert k['id'] not in known,'Candidate overwrites existing key'
        known[k['id']]=k
    out={}
    for p in entries:
        scope=p['scope'];kid=p['key_id'];tier=p['evidence_tier']
        assert tier in METHODS
        count=p['grade_count'];low=p['lower_bounds'];high=p['upper_bounds']
        assert isinstance(count,int) and 2<=count<=9 and len(low)==len(high)==count-1
        assert all(0<=a<=b<=scope['max_score'] for a,b in zip(low,high))
        assert all(low[i]<=low[i-1] and high[i]<=high[i-1] for i in range(1,len(low)))
        assert tier not in ('A','B') or low==high
        key=known.get(kid)
        question_count=p.get('question_count',scope.get('question_count'))
        if question_count is None and key:question_count=key['question_count']
        assert isinstance(question_count,int) and 0<question_count<=100,'Exact question_count required'
        if key:
            assert key['exam_subject_id']==scope['exam_subject_id']
            assert key['paper_variant']==scope['paper_variant'] and key['max_score']==scope['max_score']
            assert key['version']==p['key_version'] and key['question_count']==question_count
        context={'exam_subject_id':scope['exam_subject_id'],'variant':scope['paper_variant'],
                 'key_version':p['key_version'],'max_score':scope['max_score'],
                 'question_count':question_count}
        current=out.setdefault(kid,{**context,'policies':[]})
        assert all(current[k]==v for k,v in context.items()),'Policy context conflict'
        assert not any(e['evidence_tier']==tier for e in current['policies']),'Duplicate tier'
        source=p['source'];assert source.get('url','').startswith('https://')
        assert re.fullmatch(r'[0-9a-f]{64}',source.get('sha256','')),'Pinned source digest required'
        assert tier!='D' or (p.get('model_version') and p.get('confidence') and source.get('backtest_passed') is True),'Validated model evidence required'
        method=METHODS[tier]
        provenance={'method':method,'evidence_tier':tier,'assessment_method':'absolute' if tier=='A' else 'relative',
                    'grade_count':count,'method_version':p['method_version'],
                    'cutoff_version':p.get('version',1),'model_version':p.get('model_version'),
                    'confidence':p.get('confidence'),'source':source,'scope':scope,
                    'lower_bounds':low,'upper_bounds':high,'verified_at':p['verified_at']}
        revision=hashlib.sha256(json.dumps(provenance,sort_keys=True,ensure_ascii=False,separators=(',',':')).encode()).hexdigest()
        current['policies'].append({'evidence_tier':tier,'grade_count':count,
            'bands':list(map(list,zip(low,high))),'method':method,'revision':revision,
            'estimated':tier=='D','assessment_method':provenance['assessment_method'],
            'certainty':'confirmed' if tier in ('A','B') else 'estimated',
            'basis':(['이전 동일 시험·선택과목 원점수 참고'] if tier=='D' else
                     [source.get('publisher','공식 자료')+' 평가 기준'] if tier in ('A','B') else ['외부 원점수 참고']),
            'urls':[source['url']],'provenance':provenance})
    for value in out.values():value['policies'].sort(key=lambda p:p['evidence_tier'])
    return {'source_file':str(SOURCE),'source_sha256':hashlib.sha256(raw).hexdigest(),'additional_source_file':str(extra_source),'additional_fixture_file':'supabase/candidates/'+('app90_cutoffs_final_20261206' if final else 'app90_cutoffs_20261206')+'/flutter_parity_fixture.json','additional_source_sha256':hashlib.sha256(extra_raw).hexdigest(),'combined_source_sha256':hashlib.sha256(raw+extra_raw).hexdigest(),'keys':out}

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--root',type=Path,default=ROOT)
    parser.add_argument('--check',action='store_true');args=parser.parse_args()
    out=build(args.root)
    text='// Generated by tool/build_practice_grade_policy.py. Do not edit.\nimport \'dart:convert\';\n\n'
    text+="final practiceGradePolicyData = jsonDecode(r'''"+json.dumps(out,ensure_ascii=False,separators=(',',':'))+"''') as Map<String, dynamic>;\n"
    dest=args.root/DEST
    if args.check:assert dest.read_text()==text,'Compiled policy payload is stale'
    else:dest.write_text(text)
    print(json.dumps({'key_count':len(out['keys']),'policy_count':sum(len(v['policies']) for v in out['keys'].values()),'source_sha256':out['source_sha256']}))
if __name__=='__main__':main()

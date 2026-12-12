"""Deterministic, masked historical raw-cutoff fallback. No API/DB writes.

Only a D candidate: caller must resolve confirmed A/B/C policies first. Historical
raw reference curves are NOT official grades or student-level ground truth.
"""
from __future__ import annotations
import argparse
from collections import Counter, defaultdict
from copy import deepcopy
from decimal import Decimal
import hashlib
import json
import math
from pathlib import Path
from statistics import median

ROOT = Path(__file__).resolve().parents[1]
VERSION = 'legendstudy-historical-strict-v1-20261206'
# Fixed before running the empirical comparison, not optimized on outer folds.
POLICY = {
    'minimum_fit_years': 2, 'minimum_inner_folds': 1, 'minimum_outer_folds': 1,
    'outer_mae_fraction_max': .04, 'outer_max_error_fraction_max': .12,
    'outer_uniform_grid_exact_min': .60,
    'outer_uniform_grid_within_one_min': .95,
    'tie_break': 'historical_median',
    'models': ['historical_median', 'last_prior'],
    'score_grid_step': .5,
    'confidence': 'LIMITED_RETROSPECTIVE_REFERENCE',
}
COHORT_FIELDS = ('school_grade', 'curriculum', 'exam_type', 'month', 'subject',
                 'elective', 'max_score', 'grade_system', 'assessment_method')

def digest(value):
    return hashlib.sha256(json.dumps(value, ensure_ascii=False, sort_keys=True,
                                    separators=(',', ':')).encode()).hexdigest()

def cohort(row):
    return tuple(row.get(k) for k in COHORT_FIELDS)

def validate(row):
    missing = [k for k in COHORT_FIELDS + ('year', 'exam_id') if row.get(k) is None]
    if missing:
        return 'missing_context:' + ','.join(missing)
    if any(type(row[k]) is not int for k in ('year','month','school_grade','grade_system')):
        return 'invalid_integer_context'
    if not 1<=row['month']<=12 or row['school_grade'] not in (1,2,3):
        return 'invalid_calendar_or_school_grade'
    if isinstance(row['max_score'],bool) or not isinstance(row['max_score'],(int,float)) or not math.isfinite(row['max_score']) or row['max_score']<=0:
        return 'invalid_maximum'
    if row['assessment_method'] != 'relative':
        return 'absolute_or_unknown_policy_must_not_use_D'
    if row['grade_system'] != 9:
        return 'unsupported_grade_system'
    if not row['curriculum']:
        return 'missing_curriculum'
    if row['school_grade'] == 3 and row['subject'] in ('korean', 'math'):
        allowed = {'korean': {'화작', '언매'}, 'math': {'확통', '미적', '기하'}}
        if row['elective'] not in allowed[row['subject']]:
            return 'unsupported_or_missing_elective'
    if row.get('bands') is not None:
        bands = row['bands']
        if len(bands) != 8 or any(len(b) != 2 for b in bands):
            return 'incomplete_eight_boundaries'
        if any(isinstance(v,bool) or not isinstance(v,(int,float)) or not math.isfinite(v) for b in bands for v in b):
            return 'invalid_numeric_boundary'
        if any(not (0 <= a <= b <= row['max_score']) for a, b in bands):
            return 'invalid_boundary_range'
        if any(bands[i][j] > bands[i-1][j] for i in range(1, 8) for j in (0, 1)):
            return 'nonmonotone_boundaries'
    return None

def prior_rows(target, rows):
    """Same cohort, strictly older year; no target/future or duplicate exam votes."""
    selected = {}
    for r in rows:
        if validate(r) or r.get('bands') is None or cohort(r) != cohort(target):
            continue
        if r['exam_id'] == target['exam_id'] or r['year'] >= target['year']:
            continue
        if r['exam_id'] in selected and selected[r['exam_id']] != r:
            raise ValueError('conflicting_revisions_for_same_exam')
        selected[r['exam_id']] = r
    result = sorted(selected.values(), key=lambda r: (r['year'], r['exam_id']))
    if len({r['year'] for r in result}) != len(result):
        raise ValueError('ambiguous_multiple_exams_same_year_cohort')
    return result

def predict(rows, model):
    if len(rows) < POLICY['minimum_fit_years']:
        raise ValueError('insufficient_fit_history')
    if model == 'last_prior':
        return deepcopy(rows[-1]['bands'])
    if model != 'historical_median':
        raise ValueError('unknown_model')
    # Median each bound; do not turn a source interval into a false exact cut.
    return [[median([r['bands'][g][edge] for r in rows]) for edge in (0, 1)]
            for g in range(8)]

def grade_interval(score, bands):
    s = Decimal(str(score))
    if not s.is_finite() or s < 0:
        raise ValueError('invalid_score')
    def grade(edge):
        return next((i+1 for i, b in enumerate(bands) if s >= Decimal(str(b[edge]))), 9)
    return [grade(0), grade(1)]

def metrics(predicted, actual, maximum):
    endpoint_errors = [abs(predicted[i][j]-actual[i][j]) for i in range(8) for j in (0, 1)]
    # Equal weight per raw score, NOT actual examinees and not a population model.
    n = int(Decimal(str(maximum)) / Decimal(str(POLICY['score_grid_step']))) + 1
    pairs = [(grade_interval(Decimal(i)*Decimal('.5'), predicted),
              grade_interval(Decimal(i)*Decimal('.5'), actual)) for i in range(n)]
    return {
        'boundary_endpoint_mae': sum(endpoint_errors)/16,
        'boundary_endpoint_max_error': max(endpoint_errors),
        'per_grade_endpoint_mae': [sum(endpoint_errors[i:i+2])/2 for i in range(0,16,2)],
        'uniform_score_grid_interval_exact_agreement': sum(a == b for a,b in pairs)/n,
        'uniform_score_grid_interval_within_one': sum(max(abs(a[j]-b[j]) for j in (0,1)) <= 1 for a,b in pairs)/n,
        'grid_points': n,
        'empirical_student_grade_agreement': 'NOT_TESTED',
    }

def average_metrics(folds):
    ms = [f['metrics'] for f in folds]
    return {
        'fold_count': len(ms),
        'boundary_endpoint_mae': sum(m['boundary_endpoint_mae'] for m in ms)/len(ms),
        'boundary_endpoint_max_error': max(m['boundary_endpoint_max_error'] for m in ms),
        'per_grade_endpoint_mae': [sum(m['per_grade_endpoint_mae'][g] for m in ms)/len(ms) for g in range(8)],
        'uniform_score_grid_interval_exact_agreement': sum(m['uniform_score_grid_interval_exact_agreement'] for m in ms)/len(ms),
        'uniform_score_grid_interval_within_one': sum(m['uniform_score_grid_interval_within_one'] for m in ms)/len(ms),
        'empirical_student_grade_agreement': 'NOT_TESTED',
    }

def select_and_validate(history):
    """Freeze selection before the final historical year; final year is outer holdout.
    Fold inputs contain earlier curves only; target boundaries are used by metrics
    after predict. Target being estimated is not part of selection or validation.
    """
    fit_n = POLICY['minimum_fit_years']
    if len(history) < fit_n + 2:
        return {'qualified': False, 'reason': 'need_four_prior_years_for_fit_inner_outer',
                'prior_year_count': len(history)}
    inner = {}
    for model in POLICY['models']:
        folds = []
        for i in range(fit_n, len(history)-1):
            pred = predict(history[:i], model)
            folds.append({'test_exam_id': history[i]['exam_id'], 'test_year': history[i]['year'],
                          'training_exam_ids': [r['exam_id'] for r in history[:i]],
                          'prediction': pred,
                          'metrics': metrics(pred, history[i]['bands'], history[i]['max_score'])})
        inner[model] = {'folds': folds, 'aggregate': average_metrics(folds)}
    selected = min(POLICY['models'], key=lambda m: (
        inner[m]['aggregate']['boundary_endpoint_mae'],
        m != POLICY['tie_break']))
    outer_target = history[-1]
    pred = predict(history[:-1], selected)
    m = metrics(pred, outer_target['bands'], outer_target['max_score'])
    qualified = (m['boundary_endpoint_mae'] <= outer_target['max_score']*POLICY['outer_mae_fraction_max']
                 and m['boundary_endpoint_max_error'] <= outer_target['max_score']*POLICY['outer_max_error_fraction_max']
                 and m['uniform_score_grid_interval_exact_agreement'] >= POLICY['outer_uniform_grid_exact_min']
                 and m['uniform_score_grid_interval_within_one'] >= POLICY['outer_uniform_grid_within_one_min'])
    return {'qualified': qualified, 'reason': None if qualified else 'outer_quality_gate_failed',
            'selected_model': selected, 'inner': inner,
            'outer': {'test_exam_id': outer_target['exam_id'], 'test_year': outer_target['year'],
                      'training_exam_ids': [r['exam_id'] for r in history[:-1]],
                      'prediction': pred, 'metrics': m},
            'confidence': POLICY['confidence'], 'outer_fold_count': 1}

def estimate(target, rows, higher_priority_status):
    """A/B/C must each be explicitly absent. Unknown, blocked, or available veto D."""
    base = {'target_id': target['id'], 'model_version': VERSION, 'method': 'legendstudy_historical',
            'grade_type': 'estimated_internal', 'grade_label': '추정', 'context': {k:target.get(k) for k in COHORT_FIELDS},
            'exam_id': target.get('exam_id'), 'exam_subject_id':target.get('exam_subject_id'), 'year': target.get('year'),
            'deployable_candidate': False, 'higher_priority_status': higher_priority_status}
    if higher_priority_status != {'A':'not_applicable', 'B':'absent', 'C':'absent'}:
        return base | {'blocked_reason': 'higher_priority_present_or_unresolved'}
    reason = validate(target)
    if reason:
        return base | {'blocked_reason': reason}
    history = prior_rows(target, rows)
    validation = select_and_validate(history)
    if not validation['qualified']:
        return base | {'blocked_reason': validation['reason'], 'backtest': validation}
    predicted = predict(history, validation['selected_model'])
    source_ids = [r['id'] for r in history]
    manifest = [{'id':r['id'], 'exam_id':r['exam_id'], 'year':r['year'],
                 'bands':r['bands'], 'revision':r['revision'], 'sources':r['sources']} for r in history]
    out = base | {'bands':predicted, 'deployable_candidate':True, 'blocked_reason':None,
                  'assessment_method':'relative', 'confidence':POLICY['confidence'],
                  'selected_model':validation['selected_model'], 'source_curve_ids':source_ids,
                  'sources':manifest, 'backtest':validation,
                  'limitations':['External raw reference reproduction, not official grade accuracy.',
                      'One outer historical exam; limited generalization evidence.',
                      'Historical publication revision availability NOT_TESTED.',
                      'No target distribution or student population weights; no normal approximation.',
                      'Elective-specific historical reference only; no standard-score conversion.']}
    out['revision'] = digest(out)
    return out



# Separate protocol, fixed before evaluating its outcomes. Only calibration may
# cross months; each fold prediction and final target use their exact own month.
POOLED_POLICY = {
    **POLICY, 'version':'legendstudy-historical-month-calibration-v2-20261206',
    'minimum_target_history':2, 'minimum_inner_folds':2,
    'minimum_inner_fit_years':1, 'minimum_outer_fit_years':2,
    'outer_year':'latest available year strictly before target',
    'allowed_calibration_difference':['month'],
}

def calibration_family(row):
    return tuple(row.get(k) for k in COHORT_FIELDS if k != 'month')

def predict_allow_single(rows, model):
    if len(rows)==1:
        return deepcopy(rows[0]['bands'])
    return predict(rows,model)

def pooled_validate(target, rows):
    family=[r for r in rows if not validate(r) and r.get('bands') is not None
            and calibration_family(r)==calibration_family(target)
            and r['year'] < target['year'] and r['exam_id'] != target['exam_id']]
    if not family:
        return {'qualified':False,'reason':'no_calibration_family'}
    outer_year=max(r['year'] for r in family)
    inner={}; outer_tests=[]
    for r in family:
        prior=prior_rows(r,family)
        if r['year']==outer_year and len(prior)>=POOLED_POLICY['minimum_outer_fit_years']:
            outer_tests.append((r,prior))
    for model in POLICY['models']:
        folds=[]
        for r in sorted(family,key=lambda x:(x['year'],x['month'],x['id'])):
            prior=prior_rows(r,family)
            if r['year'] >= outer_year or len(prior)<POOLED_POLICY['minimum_inner_fit_years']:
                continue
            pred=predict_allow_single(prior,model)
            folds.append({'test_exam_id':r['exam_id'],'test_year':r['year'],'month':r['month'],
                          'training_exam_ids':[v['exam_id'] for v in prior],
                          'prediction':pred,'metrics':metrics(pred,r['bands'],r['max_score'])})
        if len(folds)<POOLED_POLICY['minimum_inner_folds']:
            return {'qualified':False,'reason':'insufficient_family_inner_folds',
                    'inner_fold_count':len(folds),'outer_year':outer_year}
        inner[model]={'folds':folds,'aggregate':average_metrics(folds)}
    if not outer_tests:
        return {'qualified':False,'reason':'insufficient_family_outer_folds',
                'outer_year':outer_year,'inner':inner}
    selected=min(POLICY['models'],key=lambda m:(inner[m]['aggregate']['boundary_endpoint_mae'],m!=POLICY['tie_break']))
    identifiable=any(a['prediction']!=b['prediction'] for a,b in zip(
        inner['historical_median']['folds'],inner['last_prior']['folds']))
    folds=[]
    for r,prior in sorted(outer_tests,key=lambda pair:pair[0]['id']):
        pred=predict(prior,selected)
        folds.append({'test_exam_id':r['exam_id'],'test_year':r['year'],'month':r['month'],
                      'training_exam_ids':[v['exam_id'] for v in prior],
                      'prediction':pred,'metrics':metrics(pred,r['bands'],r['max_score'])})
    # Every outer month must pass; don't hide a failing month in a pooled mean.
    def passes(m):
        maximum=target['max_score']
        return (m['boundary_endpoint_mae']<=maximum*POLICY['outer_mae_fraction_max']
            and m['boundary_endpoint_max_error']<=maximum*POLICY['outer_max_error_fraction_max']
            and m['uniform_score_grid_interval_exact_agreement']>=POLICY['outer_uniform_grid_exact_min']
            and m['uniform_score_grid_interval_within_one']>=POLICY['outer_uniform_grid_within_one_min'])
    qualified=all(passes(f['metrics']) for f in folds)
    return {'qualified':qualified,'reason':None if qualified else 'family_outer_quality_gate_failed',
            'selected_model':selected,'selection_identifiable':identifiable,
            'calibration_sources':[{'id':r['id'],'exam_id':r['exam_id'],'year':r['year'],'month':r['month'], 'revision':r['revision'],'sources':r['sources']} for r in sorted(family,key=lambda v:v['id'])],
            'selection_note':('distinct predictions compared' if identifiable else
                'inner single-prior curves tie; prespecified median, not empirical superiority'),
            'inner':inner,'outer_year':outer_year,'outer_folds':folds,
            'outer_aggregate':average_metrics(folds),
            'confidence':'LIMITED_FAMILY_CALIBRATION'}

def estimate_pooled(target,rows,higher_priority_status):
    # Reuse common blocking and source-context checks, but replace v1 qualification.
    base=estimate(target,[],higher_priority_status)
    base['model_version']=POOLED_POLICY['version']
    if base.get('blocked_reason') not in ('need_four_prior_years_for_fit_inner_outer',):
        return base
    base.pop('backtest',None)
    history=prior_rows(target,rows)
    if len(history)<POOLED_POLICY['minimum_target_history']:
        return base|{'blocked_reason':'insufficient_same_month_target_history','prior_year_count':len(history)}
    validation=pooled_validate(target,rows)
    if not validation['qualified']:
        return base|{'blocked_reason':validation['reason'],'backtest':validation}
    manifest=[{'id':r['id'],'exam_id':r['exam_id'],'year':r['year'],'bands':r['bands'],
               'revision':r['revision'],'sources':r['sources']} for r in history]
    out=base|{'bands':predict(history,validation['selected_model']),
              'deployable_candidate':True,'blocked_reason':None,'assessment_method':'relative',
              'selected_model':validation['selected_model'],'confidence':validation['confidence'],
              'source_curve_ids':[r['id'] for r in history],'sources':manifest,'backtest':validation,
              'limitations':['External reference-cut reproduction, not official or student-grade accuracy.',
                  'Calibration alone may use another month; target cutoff inputs never do.',
                  'Historical publication revision availability NOT_TESTED.',
                  'Sparse historical validation and possible inner-model ties; no probability claim.',
                  'No actual score distribution; equal raw-score grid is not student accuracy.',
                  'Output bounds retain historical raw-source intervals, not calibrated prediction intervals.']}
    out['revision']=digest(out)
    return out


def load_inputs(root):
    paths = ['data/mock_expansion/task03_grade_display/references.json',
             'data/mock_expansion/task03/registry_snapshot.json',
             'data/mock_expansion/task03b/load_data.json',
             'data/grade_cutoffs/task19/reviewed_rows.json',
             'data/mock_expansion/three_year_20261206/registry_snapshot.json']
    raw_files = {p:(root/p).read_bytes() for p in paths}
    files = {p:json.loads(raw_files[p]) for p in paths}
    pins = [{'path':p, 'sha256':hashlib.sha256(raw_files[p]).hexdigest()} for p in paths]
    exams = {e['content_item_id']:e for e in files[paths[1]]}
    refs = files[paths[0]]
    keys = files[paths[2]]['answer_key_versions']
    maxs = {v['curve']:v['max_score'] for v in refs['keys'].values()}
    def context(e, subject, elective, maximum, assessment):
        # This is the existing KICE 2022학년도+ common/elective source cohort,
        # not a general mapping of all national exams or revised curricula.
        supported = e['exam_type'] in ('csat','evaluation_mock') and 2021 <= e['year'] <= 2026
        return dict(exam_id=e['content_item_id'], year=e['year'], month=e['exam_month'],
                    exam_type=e['exam_type'], school_grade=3 if supported else None,
                    curriculum='2015_kice_common_elective_2022_2027' if supported else None,
                    subject=subject, elective=elective, max_score=maximum,
                    grade_system=9 if supported else None, assessment_method=assessment)
    rows=[]
    for cid,c in refs['curves'].items():
        eid,subject,elective = cid.split(':')
        rows.append({'id':cid, **context(exams[eid], subject,elective,maxs[cid],c['assessment_method']),
                     'bands':c['bands'], 'revision':c['revision'], 'sources':c['sources']})
    source_by_id={r['id']:r for r in rows}
    aliases={'언어와 매체':'언매','화법과 작문':'화작','확률과 통계':'확통','미적분':'미적','기하':'기하'}
    subject_lookup={s['id']:s['code'] for e in exams.values() for s in e['subjects']}
    targets=[]
    for k in keys:
        e=exams[k['content_item_id']]
        if not 2024 <= e['year'] <= 2026: continue
        code=subject_lookup[k['exam_subject_id']]
        el=aliases.get(k['paper_variant'].split(' · ')[0], '')
        cid=f"{e['content_item_id']}:{code}:{el}"
        current=source_by_id.get(cid)
        # Known A subjects are never eligible, even if the same-exam curve is missing.
        status=({'A':'official_policy_required','B':'not_checked','C':'not_checked'} if code in ('english','korean_history') else
                {'A':'not_applicable','B':'absent','C':'present' if current else 'absent'})
        targets.append(({'id':k['id'], **context(e,code,el,k['max_score'],'relative'),
                         'exam_subject_id':k['exam_subject_id']},status))
    return rows,targets,pins,files[paths[4]]

def run(root, output):
    rows,targets,pins,registry=load_inputs(root)
    predictions=[estimate(t,rows,s) for t,s in targets]
    # Separate population of masked backtests; never substitute masked outputs
    # for known A/B/C. Latest source per cohort held outside model selection.
    groups=defaultdict(list)
    for row in rows:
        if not validate(row) and row['assessment_method']=='relative':groups[cohort(row)].append(row)
    audits=[]
    for key,history in sorted(groups.items()):
        history=sorted(history,key=lambda r:r['year'])
        audits.append({'cohort':dict(zip(COHORT_FIELDS,key)),
                       'history_years':[r['year'] for r in history],
                       **select_and_validate(history)})
    pooled=[estimate_pooled(t,rows,s) for t,s in targets]
    result={'pooled_policy':POOLED_POLICY,'pooled_predictions':pooled,'model_version':VERSION, 'policy':POLICY, 'source_files':pins,
            'predictions':predictions,
            'summary':{'target_keys':len(predictions),
                       'pooled_D_candidate_keys':sum(p['deployable_candidate'] for p in pooled),
                       'pooled_blocked_reasons':dict(Counter(p['blocked_reason'] for p in pooled if p['blocked_reason'])),
                       'D_candidate_keys':sum(p['deployable_candidate'] for p in predictions),
                       'blocked_reasons':dict(Counter(p['blocked_reason'] for p in predictions if p['blocked_reason'])),
                       'masked_cohorts':len(audits), 'qualified_masked_cohorts':sum(a['qualified'] for a in audits),
                       'empirical_student_grade_agreement':'NOT_TESTED',
                       'historical_publication_vintage_validation':'NOT_TESTED',
                       'production_changes':0},
            'masked_backtests':audits}
    output.mkdir(parents=True,exist_ok=True)
    (output/'model_results.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    (output/'qualified_candidates.json').write_text(json.dumps({'model_version':POOLED_POLICY['version'], 'source_files':pins,'candidates':[p for p in pooled if p['deployable_candidate']]},ensure_ascii=False,indent=2)+'\n')
    (output/'policy.json').write_text(json.dumps({'strict_v1':{'version':VERSION,**POLICY},'month_calibration_v2':POOLED_POLICY},ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(result['summary'],ensure_ascii=False,indent=2))
    return result

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--root',type=Path,default=ROOT)
    parser.add_argument('--output',type=Path)
    args=parser.parse_args()
    run(args.root,args.output or args.root/'data/mock_expansion/grade_estimation_20261206')

"""Owner RPC grade adapter and transient assumptions; no writes or raw OCR fields."""
from decimal import Decimal, InvalidOperation
from hashlib import sha256
import copy
import json
import math
from uuid import UUID

class RequestError(ValueError):
    pass


def decimal_text(value, *, minimum=None, maximum=None):
    if isinstance(value, bool) or not isinstance(value,(str,int,float,Decimal)):
        raise RequestError('EXACT_DECIMAL_REQUIRED')
    if isinstance(value,float) and not math.isfinite(value):raise RequestError('NUMERIC_RANGE')
    try:
        n=Decimal(str(value))
    except InvalidOperation:raise RequestError('EXACT_DECIMAL_REQUIRED') from None
    if not n.is_finite() or len(n.as_tuple().digits)>20 or abs(n.adjusted())>20:
        raise RequestError('NUMERIC_RANGE')
    if minimum is not None and n<minimum or maximum is not None and n>maximum:
        raise RequestError('NUMERIC_RANGE')
    return format(n,'f')


def grade_integer(value, maximum=5):
    n=Decimal(decimal_text(value,minimum=Decimal(1),maximum=Decimal(maximum)))
    if n!=n.to_integral_value():raise RequestError('GRADE_RANGE')
    return int(n)


def canonical(value):
    if isinstance(value,dict):return {k:canonical(v) for k,v in sorted(value.items())}
    if isinstance(value,list):return [canonical(v) for v in value]
    if isinstance(value,(float,Decimal)):return decimal_text(value)
    return value


def fingerprint(value):
    return sha256(json.dumps(canonical(value),ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()).hexdigest()


def uid(value):
    try:
        if str(UUID(value))!=value:raise ValueError()
    except (ValueError,TypeError,AttributeError):raise RequestError('UUID_REQUIRED') from None
    return value


def integer(value, low, high):
    if type(value)is not int or not low<=value<=high:raise RequestError('INTEGER_RANGE')
    return value


VALUE_FIELDS={'scheme','subject_name','subject_group','category','credits','units','rank_grade','achievement',
              'achievement_distribution','completion_status','replaces_course_key','assessment_scheme_revision'}
CONTEXT_FIELDS={'entry_year','academic_year','grade','semester','curriculum'}
SCENARIO_FIELDS={'scheme','subject_name','subject_group','category','credits','rank_grade','achievement','achievement_distribution'}


def snapshot(rows):
    if not isinstance(rows,list) or len(rows)>500:raise RequestError('ROW_BUDGET')
    result=[];ids=set()
    for r in rows:
        if not isinstance(r,dict) or not isinstance(r.get('context'),dict) or not isinstance(r.get('values'),dict):
            raise RequestError('GRADE_RPC_SHAPE')
        key=uid(r.get('id'))
        if key in ids:raise RequestError('DUPLICATE_GRADE_ID')
        ids.add(key)
        result.append(dict(id=key,revision=integer(r.get('revision'),1,2147483647),
                           context={k:copy.deepcopy(v) for k,v in r['context'].items() if k in CONTEXT_FIELDS},
                           values={k:copy.deepcopy(v) for k,v in r['values'].items() if k in VALUE_FIELDS}))
    return sorted(result,key=lambda r:r['id'])


def adapt(rows,c):
    result=[];issues=[];excluded=[]
    replaced={r['values'].get('replaces_course_key') for r in rows}
    for r in rows:
        v=r['values'];context=r['context']
        if r['id'] in replaced or v.get('completion_status') in {'not_taken','not_completed'}:
            excluded.append(r['id']);continue
        if context.get('curriculum')!=c['curriculum'] or v.get('scheme')==('rank9' if c['rank_scale']==5 else 'rank5'):
            issues.append('RULE_PROFILE_MISMATCH');continue
        if v.get('assessment_scheme_revision',2)!=2:issues.append('ASSESSMENT_REVISION_NOT_SUPPORTED')
        # Selected domestic senior route stops at grade 3 semester 1.
        if context.get('academic_year',9999)>c['admission_year']-1 or context.get('grade')==3 and context.get('semester')==2:
            excluded.append(r['id']);continue
        if c['key'].startswith(('yonsei-mirae','konkuk-glocal')) and v.get('scheme') in {'achievement','pass','ungraded'}:
            excluded.append(r['id']);continue
        if c.get('required_entry_year') is not None and context.get('entry_year')!=c['required_entry_year']:
            issues.append('APPLICANT_COHORT_NOT_SUPPORTED');continue
        if c['key'].startswith('gachon-') and v.get('scheme') in {'achievement','pass','ungraded'}:
            excluded.append(r['id']);continue
        if c['key'].startswith('dankook-') and v.get('rank_grade') is None and v.get('subject_group') in {'국어','영어','수학','사회','과학','한국사'}:
            issues.append('UNRANKED_COURSE_ORDINARY_CURRICULUM_OR_PERCENTILE_NOT_VERIFIED')
        weight=v.get('credits') if v.get('credits') is not None else v.get('units')
        out=dict(course_key=r['id'],scheme_revision_id=c['scheme_revision_id'],
                 category=v.get('category'),group_code=v.get('subject_group'),achievement=v.get('achievement'),
                 rank_grade=None if v.get('rank_grade') is None else grade_integer(v['rank_grade'],c['rank_scale']),weight=None if weight is None else decimal_text(weight,minimum=Decimal('0'),maximum=Decimal('30')),
                 academic_year=context.get('academic_year'),semester=context.get('semester'))
        distribution=v.get('achievement_distribution')
        if distribution is not None:
            if not isinstance(distribution,dict) or distribution.keys()-set('ABCDE'):raise RequestError('DISTRIBUTION')
            total=Decimal(0)
            for key,value in distribution.items():
                out['distribution_'+key]=decimal_text(value,minimum=Decimal(0),maximum=Decimal(100))
                total+=Decimal(out['distribution_'+key])
            if total>Decimal('101'):raise RequestError('DISTRIBUTION_TOTAL')
        result.append(out)
    return result,sorted(set(issues)),excluded


def scenario_rows(actual,scenario,c=None):
    scale=5 if c is None else c['rank_scale']
    if scenario is None:return None,[]
    if not isinstance(scenario,dict) or scenario.keys()-{'next_semester','improve_course_ids'}:raise RequestError('SCENARIO_SHAPE')
    changed=copy.deepcopy(actual);labels=[]
    improve=scenario.get('improve_course_ids',[])
    if not isinstance(improve,list) or len(improve)>500 or len(set(improve))!=len(improve):raise RequestError('IMPROVEMENT_IDS')
    index={r['id']:r for r in changed}
    for key in improve:
        uid(key)
        if key not in index:raise RequestError('COURSE_NOT_FOUND')
        v=index[key]['values'];grade=grade_integer(v.get('rank_grade'),scale)
        if v.get('scheme')!=f'rank{scale}':raise RequestError('RULE_PROFILE_MISMATCH')
        v['rank_grade']=max(1,grade-1)
    if improve:labels.append('existing_course_one_grade_counterfactual')
    future=scenario.get('next_semester')
    if future is not None:
        if c is not None and c.get('next_semester_supported') is False:raise RequestError('NEXT_SEMESTER_NOT_SUPPORTED_FOR_CATALOG')
        if not isinstance(future,dict) or set(future)!={'context','courses'}:raise RequestError('SCENARIO_CONTEXT')
        context=future['context'];courses=future['courses']
        if not isinstance(context,dict) or set(context)!={'academic_year','grade','semester'}:raise RequestError('SCENARIO_CONTEXT')
        y=integer(context['academic_year'],2025,2027);g=integer(context['grade'],1,3);s=integer(context['semester'],1,2)
        if g==3 and s==2:raise RequestError('TERM_OUTSIDE_ADMISSIONS_SCOPE')
        if not actual:raise RequestError('ACTUAL_CONTEXT_REQUIRED')
        terms=[(r['context']['academic_year'],r['context']['semester']) for r in actual]
        last=max(terms);expected=(last[0],2) if last[1]==1 else(last[0]+1,1)
        if (y,s)!=expected:raise RequestError('NEXT_SEMESTER_REQUIRED')
        latest=[r['context'] for r in actual if (r['context']['academic_year'],r['context']['semester'])==last]
        if len({(r['entry_year'],r['grade'],r['curriculum']) for r in latest})!=1:raise RequestError('ACADEMIC_CONTEXT_CONFLICT')
        base=latest[0]
        if base['curriculum']!='2022' or g!=base['grade']+(1 if last[1]==2 else 0):raise RequestError('SCENARIO_CONTEXT')
        if not isinstance(courses,list) or not 1<=len(courses)<=30:raise RequestError('SCENARIO_COURSES')
        for i,v in enumerate(courses):
            if not isinstance(v,dict) or v.keys()-SCENARIO_FIELDS:raise RequestError('SCENARIO_COURSE_FIELDS')
            if v.get('scheme')!=f'rank{scale}':raise RequestError('RULE_PROFILE_MISMATCH')
            if not isinstance(v.get('subject_name'),str) or not 1<=len(v['subject_name'].strip())<=100:raise RequestError('SUBJECT_REQUIRED')
            integer(v.get('rank_grade'),1,5)
            decimal_text(v.get('credits'),minimum=Decimal('0.01'),maximum=Decimal(30))
            if v.get('achievement') not in set('ABCDE'):raise RequestError('ACHIEVEMENT_REQUIRED')
            for key in ('category','subject_group'):
                if not isinstance(v.get(key),str) or not 1<=len(v[key])<=100:raise RequestError('CLASSIFICATION_REQUIRED')
            changed.append(dict(id=f'scenario-{i}',revision=0,context={**base,**context},values={**copy.deepcopy(v),'assessment_scheme_revision':2}))
        labels.append('next_semester_assumption')
    return changed,labels


def csat_input(value):
    if value is None:return [],None
    if not isinstance(value,dict) or set(value)!={'source_kind','areas'}:raise RequestError('CSAT_SHAPE')
    if value['source_kind'] not in {'mock','scenario'}:raise RequestError('OFFICIAL_CSAT_EVIDENCE_NOT_SUPPORTED')
    areas=value['areas']
    if not isinstance(areas,dict) or areas.keys()-{'korean','math','english','social','science','history'}:raise RequestError('CSAT_AREA')
    return [dict(area=k,csat_grade=integer(v,1,9)) for k,v in sorted(areas.items())],value['source_kind']

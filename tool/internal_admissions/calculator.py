"""Offline, allowlisted admissions-rule interpreter. Never emits probabilities.

All values are decimal strings. A rule is only public-ready when its source,
review, official examples and publication gate have been independently verified.
This module performs no network/DB writes and accepts no executable expressions.
"""
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP, ROUND_DOWN, localcontext
import hashlib
import json

VERSION = 'internal-admissions-dsl-1'
class RuleError(ValueError):
    pass

def number(v):
    if isinstance(v, (float, bool)) or v is None:
        raise RuleError('DECIMAL_STRING_REQUIRED')
    try:
        d = Decimal(v)
    except (InvalidOperation, TypeError, ValueError):
        raise RuleError('INVALID_NUMBER') from None
    if not d.is_finite() or abs(d) > Decimal('1000000000'):
        raise RuleError('INVALID_NUMBER')
    return d

def digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, ensure_ascii=False, separators=(',', ':')).encode()).hexdigest()

def expression(node, values, depth=0):
    if depth > 20 or not isinstance(node, dict):
        raise RuleError('INVALID_EXPRESSION')
    op = node.get('op')
    if op == 'literal': return number(node['value'])
    if op == 'field':
        if node['name'] not in values or values[node['name']] is None:
            raise RuleError('MISSING_FIELD:' + node['name'])
        return number(values[node['name']])
    args = [expression(a, values, depth+1) for a in node.get('args', [])]
    if op == 'sum' and args: return sum(args, Decimal(0))
    if op == 'multiply' and len(args) == 2: return args[0] * args[1]
    if op == 'subtract' and len(args) == 2: return args[0] - args[1]
    if op == 'divide' and len(args) == 2:
        if not args[1]: raise RuleError('ZERO_DENOMINATOR')
        return args[0] / args[1]
    if op == 'round' and len(args) == 1:
        modes={'half_up':ROUND_HALF_UP, 'truncate':ROUND_DOWN}
        places=node.get('places')
        if type(places) is not int or not 0 <= places <= 8 or node.get('mode') not in modes:
            raise RuleError('ROUND_POLICY_REQUIRED')
        return args[0].quantize(Decimal(1).scaleb(-places), rounding=modes[node['mode']])
    if op == 'lookup' and len(args) == 1:
        table=node['table']; key=str(args[0].normalize())
        for k,v in table.items():
            if number(k) == args[0]: return number(v)
        raise RuleError('UNSUPPORTED_LOOKUP:'+key)
    if op == 'linear_points' and len(args) == 1:
        points=[(number(x),number(y)) for x,y in node['points']]
        if len(points)<2 or any(a[0]>=b[0] for a,b in zip(points,points[1:])):
            raise RuleError('INVALID_POINTS')
        x=args[0]
        for (x0,y0),(x1,y1) in zip(points,points[1:]):
            if x0<=x<=x1: return y0+(y1-y0)*(x-x0)/(x1-x0)
        raise RuleError('OUTSIDE_OFFICIAL_SCALE')
    raise RuleError('UNSUPPORTED_OPERATOR:'+str(op))

def calculate(rule, courses, *, admission_year, curriculum, input_revision, public=False):
    if rule.get('schema_version') != 1: raise RuleError('RULE_VERSION')
    if admission_year != rule['admission_year'] or curriculum != rule['curriculum']:
        raise RuleError('COHORT_MISMATCH')
    if public and not (rule.get('review_status') == 'verified' and rule.get('official_examples') == 'passed' and rule.get('publication_allowed') is True and rule.get('source_sha256')):
        raise RuleError('PUBLICATION_BLOCKED')
    if not input_revision: raise RuleError('INPUT_REVISION_REQUIRED')
    ids=[r['id'] for r in courses]
    if len(ids)!=len(set(ids)): raise RuleError('DUPLICATE_COURSE')
    included=[]; excluded=[]; missing=[]
    with localcontext() as ctx:
        ctx.prec=40
        for row in courses:
            if row.get('category') not in rule['categories']:
                excluded.append({'id':row['id'],'reason':'CATEGORY_NOT_INCLUDED'}); continue
            if row.get('scale') != rule['rank_scale']:
                missing.append({'id':row['id'],'reason':'SCHEME_UNSUPPORTED'}); continue
            try:
                weight=number(row.get(rule['weight_field']))
                if weight<=0: raise RuleError('NONPOSITIVE_WEIGHT')
                grade=number(row.get('grade'))
                if grade<1 or grade>rule['rank_scale'] or grade!=grade.to_integral_value():
                    raise RuleError('INVALID_GRADE')
                score=expression(rule['course_expression'],row)
                included.append({'id':row['id'],'score':str(score),'weight':str(weight)})
            except RuleError as e: missing.append({'id':row['id'],'reason':str(e)})
        if missing or not included:
            return {'status':'insufficient','missing':missing,'excluded':excluded,'value':None,'rule_revision':rule['revision'],'input_revision':input_revision}
        total=sum((number(r['weight']) for r in included),Decimal(0))
        mean=sum((number(r['score'])*number(r['weight']) for r in included),Decimal(0))/total
        result=expression(rule['result_expression'],{'weighted_mean':str(mean)})
        return {'status':'calculated','value':str(result),'weighted_mean':str(mean),'included':included,'excluded':excluded,'missing':[], 'rule_revision':rule['revision'],'rule_sha256':digest(rule),'input_revision':input_revision,'input_sha256':digest(courses),'calculator_version':VERSION,'official':public}

def csat_minimum(grades, *, subjects, count, maximum, source_kind):
    """Known complete inputs only; estimated mock scores remain a simulation."""
    if type(count) is not int or not 1<=count<=len(subjects) or len(set(subjects))!=len(subjects):
        raise RuleError('INVALID_CSAT_RULE')
    values=[]
    for s in subjects:
        if grades.get(s) is None: return {'status':'unknown','missing':s}
        v=number(grades[s])
        if v<1 or v>9 or v!=v.to_integral_value(): raise RuleError('INVALID_CSAT_GRADE')
        values.append(v)
    return {'status':'met' if sum(sorted(values)[:count])<=number(maximum) else 'not_met','simulation':source_kind!='official_confirmed'}

"""Bounded offline Rule DSL v2 runtime; no I/O except reading its checked-in schema.

Reuses v1 RuleError/provenance hashing without changing v1 behavior. Decimal
literals become exact rationals internally, so division is not silently rounded.
Only explicit round nodes may discard precision. Nonterminating unrounded output
is unknown. This is an engine foundation, not a complete university calculator.
"""
from dataclasses import dataclass
from decimal import Decimal, localcontext
from fractions import Fraction
from pathlib import Path
from types import MappingProxyType
from uuid import UUID
import copy
import json
import re

try:
    from .calculator import RuleError, digest, number
except ImportError:
    from calculator import RuleError, digest, number

VERSION = 'internal-admissions-dsl-2.0'
SCHEMA_PATH = Path(__file__).resolve().parents[2] / 'wiki/design/internal-lab-rule-v2.schema.json'
MAX_NODES, MAX_ROWS, MAX_DEPTH, MAX_STEPS = 10000, 500, 32, 200000
NUM_FIELDS = {'rank_grade','weight','earned_credits','academic_year','semester',
              'distribution_A','distribution_B','distribution_C','distribution_D','distribution_E','csat_grade'}
TEXT_FIELDS = {'achievement','completion','subject_revision_id','group_code','category','scheme_revision_id','area'}
CALC_FIELDS = {'calc_grade':'num','calc_achievement':'num','calc_score':'num','calc_selected':'bool'}
REF_TYPES = {'courses':'rows','csat':'rows','context.entry_year':'num','context.grade':'num',
             'context.semester':'num','applicant.graduation_year':'num',
             'applicant.domestic_semesters':'num','applicant.graduation_status':'str',
             'applicant.recommendation_status':'bool','applicant.school_type':'str',
             'applicant.rural_eligibility_status':'bool'}
APP_KEYS = {'admission_year','curriculum','university','campus','track','unit','applicant_scope'}
DECIMAL_TEXT = re.compile(r'^-?\d{1,20}(?:\.\d{1,16})?$')


def _document_budget(value):
    """Bound containers before recursive schema checking/copy/hash operations."""
    stack=[(value,0,frozenset())];nodes=0;size=0
    while stack:
        item,depth,ancestors=stack.pop();nodes+=1
        if depth>64 or nodes>300000:
            raise RuleError('DOCUMENT_BUDGET')
        if isinstance(item,(dict,list)):
            if id(item) in ancestors:raise RuleError('DOCUMENT_CYCLE')
            path=ancestors|{id(item)};size+=len(item)*8
            if isinstance(item,dict):
                if any(not isinstance(k,str) for k in item):raise RuleError('DOCUMENT_KEY')
                size+=sum(len(k.encode()) for k in item)
                stack.extend((v,depth+1,path) for v in item.values())
            else:stack.extend((v,depth+1,path) for v in item)
        elif isinstance(item,str):size+=len(item.encode())
        elif type(item) is int:
            if item.bit_length()>128:raise RuleError('DECIMAL_BUDGET')
            size+=40
        elif isinstance(item,Decimal):
            if not item.is_finite() or len(item.as_tuple().digits)>64 or abs(item.adjusted())>32:
                raise RuleError('DECIMAL_BUDGET')
            size+=64
        elif item is None or type(item)is bool:size+=5
        else:raise RuleError('EXACT_JSON_VALUE_REQUIRED')
        if size>4000000:raise RuleError('DOCUMENT_BUDGET')


def load_json(text):
    """JSON decimals retain exact spelling; Python float input is rejected."""
    if len(text.encode()) > 4000000:
        raise RuleError('DOCUMENT_BUDGET')
    def reject(value):
        raise RuleError('NONFINITE_NUMBER')
    try:
        value=json.loads(text, parse_float=Decimal, parse_constant=reject)
    except (RecursionError,ValueError) as error:
        raise RuleError('INVALID_JSON') from error
    _document_budget(value)
    return value


def _plain(value):
    if isinstance(value, Decimal):
        return format(value, 'f')
    if isinstance(value, dict):
        return {k:_plain(v) for k,v in value.items()}
    if isinstance(value, (tuple,list)):
        return [_plain(v) for v in value]
    return value


def _uuid(value):
    try:
        if not isinstance(value,str) or str(UUID(value)) != value:
            raise ValueError()
    except (ValueError, AttributeError):
        raise RuleError('UUID_REQUIRED') from None


def _numeric(value):
    if type(value) is int:
        value = str(value)
    if isinstance(value, Decimal):
        if not value.is_finite() or abs(value.adjusted()) > 32:
            raise RuleError('DECIMAL_BUDGET')
        value = format(value,'f')
    if not isinstance(value,str) or not DECIMAL_TEXT.fullmatch(value):
        raise RuleError('EXACT_DECIMAL_REQUIRED')
    return _bounded(Fraction(number(value)))


def _bounded(value):
    if abs(value) > 10**18 or value.numerator.bit_length() > 512 or value.denominator.bit_length() > 512:
        raise RuleError('NUMERIC_BUDGET')
    return value


def _decimal(value):
    denominator = value.denominator
    for prime in (2,5):
        while denominator % prime == 0:
            denominator //= prime
    if denominator != 1:
        return Unknown(frozenset({'NON_TERMINATING_DECIMAL_REQUIRES_ROUND'}))
    with localcontext() as context:
        context.prec = 1024
        return format(Decimal(value.numerator)/Decimal(value.denominator), 'f')


def _literal(value):
    if value is None:
        return Unknown(frozenset({'UNSPECIFIED_LITERAL'})), 'unknown'
    if type(value) is bool:
        return value, 'bool'
    if type(value) is int or isinstance(value,Decimal) or isinstance(value,str) and DECIMAL_TEXT.fullmatch(value):
        return _numeric(value), 'num'
    if isinstance(value,str):
        return value, 'str'
    raise RuleError('EXACT_LITERAL_REQUIRED')


@dataclass(frozen=True)
class Unknown:
    reasons: frozenset
    missing: frozenset = frozenset()
    unsupported: bool = False


def _merge(*values):
    unknown = [v for v in values if isinstance(v, Unknown)]
    return Unknown(frozenset().union(*(v.reasons for v in unknown)),
                   frozenset().union(*(v.missing for v in unknown)),
                   any(v.unsupported for v in unknown))


@dataclass(frozen=True)
class Binding:
    """Trusted catalog selection supplied by caller, never inferred from a score.

    Auth/tenant access and current source revocation must be checked by the
    caller before supplying this binding. This module has no catalog/network.
    """
    rule_revision: str
    source_asset_id: str
    source_sha256: str
    scheme_revision_id: str
    application: dict
    accepted_profiles: dict
    rank_scale: int
    source_stage: str = 'plan'
    source_active: bool = True
    source_checked: bool = False
    complete_total: bool = False
    publication_allowed: bool = False
    review_status: str = 'unverified'
    official_examples: str = 'not_tested'

    def __post_init__(self):
        for value in (self.source_asset_id, self.scheme_revision_id):
            _uuid(value)
        if (not isinstance(self.rule_revision,str) or not self.rule_revision or len(self.rule_revision)>100
            or not re.fullmatch('[0-9a-f]{64}',self.source_sha256)
            or self.rank_scale not in (5,9) or type(self.rank_scale) is not int
            or self.source_stage not in {'plan','final','correction','withdrawn'}):
            raise RuleError('INVALID_BINDING')
        if set(self.application) != APP_KEYS or any(v is None for k,v in self.application.items() if k!='campus'):
            raise RuleError('APPLICATION_SCOPE_REQUIRED')
        if any(type(v)is not bool for v in (self.source_active,self.source_checked,self.complete_total,self.publication_allowed)):
            raise RuleError('BOOLEAN_POLICY_REQUIRED')
        if type(self.application['admission_year']) is not int or not 2000 <= self.application['admission_year'] <= 2200:
            raise RuleError('APPLICATION_SCOPE_REQUIRED')
        if any(not isinstance(v,str) or not v or len(v)>200 for k,v in self.application.items() if k!='admission_year' and not (k=='campus' and v is None)):
            raise RuleError('APPLICATION_SCOPE_REQUIRED')
        if not self.accepted_profiles or self.scheme_revision_id not in self.accepted_profiles:
            raise RuleError('PROFILE_BINDING_REQUIRED')
        for key, scheme in self.accepted_profiles.items():
            _uuid(key)
            if scheme not in {f'rank{self.rank_scale}','achievement','pass','ungraded'}:
                raise RuleError('MIXED_RANK_SCALE')
        if self.accepted_profiles[self.scheme_revision_id] != f'rank{self.rank_scale}':
            raise RuleError('ANCHOR_SCHEME_MISMATCH')
        object.__setattr__(self,'application',MappingProxyType(dict(self.application)))
        object.__setattr__(self,'accepted_profiles',MappingProxyType(dict(self.accepted_profiles)))


def _shape(value, spec):
    """Checks the finite JSON Schema vocabulary used by the canonical v2 schema."""
    if 'const' in spec and (type(value) is not type(spec['const']) or value != spec['const']):
        raise RuleError('SCHEMA_CONST')
    if 'enum' in spec and value not in spec['enum']:
        raise RuleError('SCHEMA_ENUM')
    types = spec.get('type', [])
    types = [types] if isinstance(types,str) else types
    predicates = {'object':lambda v:isinstance(v,dict),'array':lambda v:isinstance(v,list),
                  'string':lambda v:isinstance(v,str),'boolean':lambda v:type(v)is bool,
                  'null':lambda v:v is None,'integer':lambda v:type(v)is int,
                  'number':lambda v:type(v)is int or isinstance(v,Decimal)}
    if types and not any(predicates[t](value) for t in types):
        raise RuleError('SCHEMA_TYPE')
    if isinstance(value,dict):
        if not set(spec.get('required',[])) <= value.keys():
            raise RuleError('SCHEMA_REQUIRED')
        properties = spec.get('properties',{})
        extra = spec.get('additionalProperties',True)
        if extra is False and value.keys()-properties.keys():
            raise RuleError('SCHEMA_EXTRA_FIELD')
        if len(value)>spec.get('maxProperties',10000):
            raise RuleError('SCHEMA_SIZE')
        for key,child in value.items():
            if not isinstance(key,str):
                raise RuleError('SCHEMA_KEY')
            if 'propertyNames' in spec:
                _shape(key,spec['propertyNames'])
            child_spec = properties.get(key,extra if isinstance(extra,dict) else {})
            _shape(child,child_spec)
    elif isinstance(value,list):
        if not spec.get('minItems',0)<=len(value)<=spec.get('maxItems',10000):
            raise RuleError('SCHEMA_SIZE')
        for item in value:
            _shape(item,spec.get('items',{}))
    elif isinstance(value,str):
        if not spec.get('minLength',0)<=len(value)<=spec.get('maxLength',1024):
            raise RuleError('SCHEMA_SIZE')
        if 'pattern' in spec and not re.fullmatch(spec['pattern'],value):
            raise RuleError('SCHEMA_PATTERN')
        if spec.get('format')=='uuid':
            _uuid(value)
    elif type(value)is int or isinstance(value,Decimal):
        if isinstance(value,Decimal) and not value.is_finite():
            raise RuleError('NONFINITE_NUMBER')
        if value < spec.get('minimum',-10**18) or value > spec.get('maximum',10**18):
            raise RuleError('SCHEMA_RANGE')


@dataclass(frozen=True)
class RowsType:
    domain: str
    calculated: frozenset = frozenset()


def _field_type(name):
    if name in NUM_FIELDS or name in CALC_FIELDS and CALC_FIELDS[name]=='num':
        return 'num'
    if name in TEXT_FIELDS:
        return 'str'
    if name == 'calc_selected':
        return 'bool'
    raise RuleError('FIELD_NOT_ALLOWED:'+str(name))


def _expect(actual, expected):
    if actual != expected and actual != 'unknown':
        raise RuleError('TYPE_MISMATCH')


class CompiledRule:
    def __init__(self, rule, binding):
        _document_budget(rule)
        self.binding = binding
        schema = json.loads(SCHEMA_PATH.read_text())
        # oneOf must not contain duplicate operator variants. Never mask a
        # schema defect by arbitrarily choosing the first match.
        variants = schema['properties']['nodes']['items']['oneOf']
        ops = {v['properties']['op']['const']:v for v in variants}
        if len(ops) != len(variants):
            raise RuleError('SCHEMA_DUPLICATE_OPERATOR')
        root = copy.deepcopy(schema)
        root['properties']['nodes']['items'] = {}
        _shape(rule,root)
        if len(json.dumps(_plain(rule),ensure_ascii=False).encode()) > 4000000:
            raise RuleError('DOCUMENT_BUDGET')
        for node in rule['nodes']:
            if not isinstance(node,dict) or node.get('op') not in ops:
                raise RuleError('UNSUPPORTED_OPERATOR')
            _shape(node,ops[node['op']])
        self._rule = copy.deepcopy(rule)
        self._nodes = {n['id']:n for n in self._rule['nodes']}
        if len(self._nodes)!=len(rule['nodes']):
            raise RuleError('DUPLICATE_NODE')
        if (rule['source_asset_id']!=binding.source_asset_id or
            rule['scheme_revision_id']!=binding.scheme_revision_id):
            raise RuleError('SOURCE_BINDING_MISMATCH')
        self.rule_sha256 = digest(_plain(rule))
        self._types, self._depths, self._row_fields = {}, {}, {}
        self._lookups = {}
        for key in self._nodes:
            self._compile(key,set())
        for name,key in self._outputs().items():
            if key not in self._nodes or self._nodes[key]['scope']!='dataset':
                raise RuleError('INVALID_OUTPUT_SCOPE')
            _expect(self._types[key], 'bool' if name in {'eligibility','csat_minimum'} else 'num')

    def _outputs(self):
        outputs = self._rule['outputs']
        return {**{k:v for k,v in outputs.items() if k!='components'},
                **{'component:'+k:v for k,v in outputs.get('components',{}).items()}}

    def _compile(self,key,path):
        if key not in self._nodes:
            raise RuleError('MISSING_REFERENCE')
        if key in path:
            raise RuleError('CYCLE')
        if len(path)>=MAX_DEPTH:
            raise RuleError('DEPTH_BUDGET')
        if key in self._types:
            if len(path)+self._depths[key] > MAX_DEPTH:
                raise RuleError('DEPTH_BUDGET')
            return self._types[key]
        node=self._nodes[key];op=node['op'];args=node['args'];params=node['params'];scope=node['scope']
        if op=='ref' and scope!='dataset' or op=='row_field' and scope!='row':
            raise RuleError('SCOPE_ESCAPE')
        children=[]
        for i,child in enumerate(args):
            if child not in self._nodes:
                raise RuleError('MISSING_REFERENCE')
            expected_scope='row' if op in {'map_rows','filter_where'} and i==1 else scope
            if self._nodes[child]['scope']!=expected_scope:
                raise RuleError('SCOPE_ESCAPE')
            children.append(self._compile(child,path|{key}))
        fields=set().union(*(self._row_fields[c] for c in args)) if args else set()
        result='unknown'
        if op=='const':
            _,result=_literal(params['value'])
        elif op=='ref':
            result=RowsType(params['path']) if REF_TYPES[params['path']]=='rows' else REF_TYPES[params['path']]
        elif op=='row_field':
            result=_field_type(params['field']);fields.add(params['field'])
        elif op in {'unknown','unsupported'}:
            pass
        elif op in {'filter','select_top','weighted_mean','sum','count','all','any','map_rows','filter_where'}:
            if scope!='dataset' or not isinstance(children[0],RowsType):
                raise RuleError('ROWS_REQUIRED')
            source=children[0]
            def available(name):
                typ=_field_type(name)
                if name.startswith('calc_') and name not in source.calculated:
                    raise RuleError('CALCULATED_FIELD_NOT_AVAILABLE')
                if name in {'csat_grade','area'} and source.domain!='csat' or name=='rank_grade' and source.domain!='courses':
                    raise RuleError('ROW_DOMAIN_MISMATCH')
                return typ
            if op in {'map_rows','filter_where'}:
                for name in self._row_fields[args[1]]:
                    available(name)
                if op=='map_rows':
                    _expect(children[1],CALC_FIELDS[params['output_field']])
                    result=RowsType(source.domain,source.calculated|{params['output_field']})
                else:
                    _expect(children[1],'bool');result=source
            elif op=='filter':
                _expect(available(params['field']),'str');result=source
            elif op=='select_top':
                _expect(available(params['field']),'num')
                for name in params['tie_fields']:
                    available(name)
                if params['count']>MAX_ROWS:
                    raise RuleError('ROW_BUDGET')
                result=source
            elif op=='weighted_mean':
                _expect(available(params['value_field']),'num');_expect(available(params['weight_field']),'num');result='num'
            elif op=='sum':
                _expect(available(params['field']),'num');result='num'
            elif op=='count':result='num'
            else:_expect(available(params['field']),'bool');result='bool'
        elif op=='lookup':
            if len(params['entries'])>500:
                raise RuleError('LOOKUP_BUDGET')
            table={};value_type=None;key_type=None
            for entry in params['entries']:
                k,kt=_literal(entry['key']);v,vt=_literal(entry['value'])
                if kt not in {'num','str'} or vt not in {'num','str'} or k in table:
                    raise RuleError('INVALID_LOOKUP')
                if key_type not in {None,kt} or value_type not in {None,vt}:
                    raise RuleError('LOOKUP_TYPE_MISMATCH')
                table[k]=v;key_type=kt;value_type=vt
            _expect(children[0],key_type);self._lookups[key]=table;result=value_type
        elif op in {'add','subtract','multiply','divide','min','max','round'}:
            for child in children:_expect(child,'num')
            result='num'
        elif op=='compare':
            known=[t for t in children if t!='unknown']
            if any(t not in {'num','str','bool'} for t in known) or len(set(known))>1:
                raise RuleError('COMPARE_TYPE_MISMATCH')
            if known and known[0]=='bool' and params['operator'] not in {'eq','ne'}:
                raise RuleError('BOOLEAN_ORDER_FORBIDDEN')
            result='bool'
        elif op in {'and','or','not'}:
            for child in children:_expect(child,'bool')
            result='bool'
        elif op=='if':
            _expect(children[0],'bool')
            left,right=children[1:]
            if left!='unknown' and right!='unknown' and left!=right:
                raise RuleError('BRANCH_TYPE_MISMATCH')
            result=right if left=='unknown' else left
        self._types[key]=result
        self._row_fields[key]=frozenset(fields)
        self._depths[key]=1+max((self._depths[c] for c in args),default=0)
        if self._depths[key]>MAX_DEPTH:raise RuleError('DEPTH_BUDGET')
        return result

    def evaluate(self,inputs,*,application,input_revision,public=False,node_budget=MAX_STEPS):
        if dict(application)!=dict(self.binding.application):
            raise RuleError('SOURCE_APPLICABILITY_MISMATCH')
        if not self.binding.source_active or self.binding.source_stage=='withdrawn':
            raise RuleError('SOURCE_WITHDRAWN')
        if public and not (self.binding.publication_allowed and self.binding.source_checked and
                           self.binding.source_stage in {'final','correction'} and
                           self.binding.review_status=='verified' and self.binding.official_examples=='passed'):
            raise RuleError('PUBLICATION_BLOCKED')
        if not isinstance(input_revision,str) or not input_revision or len(input_revision)>100:
            raise RuleError('INPUT_REVISION_REQUIRED')
        if type(node_budget)is not int or not 1<=node_budget<=MAX_STEPS:
            raise RuleError('NODE_BUDGET')
        runner=_Runner(self,inputs,node_budget)
        values={name:runner.eval(key) for name,key in self._outputs().items()}
        if not self.binding.complete_total and not isinstance(values['score'],Unknown):
            values['score']=Unknown(frozenset({'RULE_INCOMPLETE_TOTAL'}))
        serialized={name:_serialize(value) for name,value in values.items()}
        components={name.removeprefix('component:'):value for name,value in serialized.items() if name.startswith('component:')}
        score=serialized['score']
        status=('complete' if score['status']=='calculated' else
                'partial' if any(v['status']=='calculated' for v in components.values()) else
                'unsupported' if any(v['status']=='unsupported' for v in serialized.values()) else 'unavailable')
        return {'calculation_status':status,'score':score['value'],'score_result':score,
                'components':components,'eligibility':serialized['eligibility'],
                'csat_minimum':{**serialized['csat_minimum'],'simulation':inputs.get('csat_source_kind')!='official_confirmed'},
                'verification_scope':'supplied_facts_not_document_authentication','source_stage':self.binding.source_stage,
                'source_checked':self.binding.source_checked,'official':public,
                'rule_revision':self.binding.rule_revision,'rule_sha256':self.rule_sha256,
                'source_asset_id':self.binding.source_asset_id,'source_sha256':self.binding.source_sha256,
                'application':dict(self.binding.application),
                'binding_sha256':digest({k:dict(v) if isinstance(v,MappingProxyType) else v for k,v in vars(self.binding).items()}),
                'input_revision':input_revision,'input_sha256':digest(_plain(inputs)),
                'calculator_version':VERSION,'evaluated_nodes':runner.steps,'trace':runner.trace,
                'comparison':{'status':'unavailable','reason':'OUTCOME_NOT_AVAILABLE'},
                'prediction':{'status':'unavailable','reason':'MODEL_NOT_READY'}}


def _serialize(value):
    if isinstance(value,Fraction):
        value=_decimal(value)
    if isinstance(value,Unknown):
        return {'status':'unsupported' if value.unsupported else 'unknown','value':None,
                'reasons':sorted(value.reasons),'missing_fields':sorted(value.missing)}
    return {'status':'calculated','value':value,'reasons':[],'missing_fields':[]}


class _Runner:
    def __init__(self,compiled,inputs,budget):
        _document_budget(inputs)
        if not isinstance(inputs,dict) or inputs.keys()-{'courses','context','applicant','csat','csat_source_kind'}:
            raise RuleError('INPUT_SHAPE')
        if len(json.dumps(_plain(inputs),ensure_ascii=False).encode())>4000000:
            raise RuleError('INPUT_BUDGET')
        if inputs.get('csat_source_kind') not in {None,'official_confirmed','mock','scenario'}:
            raise RuleError('CSAT_SOURCE_KIND')
        for scope in ('context','applicant'):
            if scope in inputs:
                allowed={path.split('.')[1] for path in REF_TYPES if path.startswith(scope+'.')}
                if not isinstance(inputs[scope],dict) or inputs[scope].keys()-allowed:
                    raise RuleError('INPUT_SCOPE')
        self.c=compiled;self.inputs=copy.deepcopy(inputs);self.limit=budget;self.steps=0;self.cache={};self.trace=[]
        for domain in ('courses','csat'):
            rows=self.inputs.get(domain,[])
            if not isinstance(rows,list) or len(rows)>MAX_ROWS:raise RuleError('ROW_BUDGET')
            ids=set()
            for row in rows:
                if not isinstance(row,dict) or row.keys()-(NUM_FIELDS|TEXT_FIELDS|{'course_key','area'}):raise RuleError('INPUT_ROW')
                identifier=row.get('course_key' if domain=='courses' else 'area')
                if not isinstance(identifier,str) or not identifier or len(identifier)>100 or identifier in ids:
                    raise RuleError('DUPLICATE_OR_MISSING_ROW_ID')
                ids.add(identifier)
                if any(k.startswith('calc_') for k in row):raise RuleError('DERIVED_INPUT_FORBIDDEN')
                if domain=='courses':
                    scheme=self.c.binding.accepted_profiles.get(row.get('scheme_revision_id'))
                    if scheme is None:raise RuleError('RECORDING_PROFILE_MISMATCH')
                    rank=row.get('rank_grade')
                    if rank is not None:
                        if not scheme.startswith('rank'):raise RuleError('RANK_NOT_APPLICABLE')
                        n=_numeric(rank)
                        if n.denominator!=1 or not 1<=n<=self.c.binding.rank_scale:raise RuleError('RANK_RANGE')
                else:
                    if row.get('csat_grade') is not None:
                        n=_numeric(row['csat_grade'])
                        if n.denominator!=1 or not 1<=n<=9:raise RuleError('CSAT_RANGE')
                for key,value in row.items():
                    if key in NUM_FIELDS and value is not None:_numeric(value)
                    if key in TEXT_FIELDS and value is not None and not isinstance(value,str):raise RuleError('INPUT_TYPE')

    def _field(self,row,name):
        value=row.get(name)
        if value is None:return Unknown(frozenset({'MISSING_FIELD'}),frozenset({name}))
        if isinstance(value,(Unknown,Fraction)):return value
        typ=_field_type(name)
        if typ=='num':return _numeric(value)
        if typ=='bool' and type(value)is not bool or typ=='str' and not isinstance(value,str):
            raise RuleError('INPUT_TYPE')
        return value

    def _tick(self):
        self.steps+=1
        if self.steps>self.limit:raise RuleError('NODE_BUDGET_EXCEEDED')

    def eval(self,key,row=None,memo=None):
        self._tick()
        node=self.c._nodes[key];scope=node['scope'];op=node['op'];params=node['params'];args=node['args']
        cache=self.cache if scope=='dataset' else memo
        if scope=='row' and (row is None or memo is None):raise RuleError('ROW_CONTEXT_REQUIRED')
        if key in cache:return cache[key]
        def child(index):return self.eval(args[index],row,memo)
        details={}
        if op=='const':result=_literal(params['value'])[0]
        elif op in {'unknown','unsupported'}:
            result=Unknown(frozenset({params['reason']}),frozenset(params.get('missing_fields',[])),op=='unsupported')
        elif op=='row_field':result=self._field(row,params['field'])
        elif op=='ref':
            result=self.inputs
            for part in params['path'].split('.'):
                if not isinstance(result,dict) or part not in result or result[part] is None:
                    result=Unknown(frozenset({'MISSING_FIELD'}),frozenset({params['path']}));break
                result=result[part]
            typ=self.c._types[key]
            if not isinstance(result,Unknown) and not isinstance(typ,RowsType):
                if typ=='num':result=_numeric(result)
                elif typ=='bool' and type(result)is not bool or typ=='str' and not isinstance(result,str):raise RuleError('INPUT_TYPE')
        elif op=='if':
            condition=child(0)
            result=condition if isinstance(condition,Unknown) else child(1 if condition else 2)
        elif op in {'map_rows','filter_where'}:
            source=child(0)
            if isinstance(source,Unknown):result=source
            else:
                result=[];unknown=[]
                for source_row in source:
                    mapped=self.eval(args[1],source_row,{})
                    if op=='map_rows':result.append({**source_row,params['output_field']:mapped})
                    elif isinstance(mapped,Unknown):unknown.append(mapped)
                    elif mapped:result.append(source_row)
                if unknown:result=_merge(*unknown,Unknown(frozenset({'FILTER_MEMBERSHIP_UNKNOWN'})))
                details={'input_rows':len(source),'output_rows':len(result) if isinstance(result,list) else None}
        else:
            vals=[self.eval(arg,row,memo) for arg in args]
            if op in {'and','or'}:
                decisive=False if op=='and' else True
                result=decisive if any(v is decisive for v in vals) else _merge(*vals) if any(isinstance(v,Unknown) for v in vals) else not decisive
            elif any(isinstance(v,Unknown) for v in vals):result=_merge(*vals)
            elif op=='not':result=not vals[0]
            elif op=='lookup':result=self.c._lookups[key].get(vals[0],Unknown(frozenset({'LOOKUP_KEY_MISSING'})))
            elif op in {'add','subtract','multiply','divide','min','max'}:
                a,b=vals
                if op=='divide' and b==0:result=Unknown(frozenset({'ZERO_DENOMINATOR'}))
                else:result=_bounded({'add':lambda:a+b,'subtract':lambda:a-b,'multiply':lambda:a*b,
                                     'divide':lambda:a/b,'min':lambda:min(a,b),'max':lambda:max(a,b)}[op]())
            elif op=='round':
                value=vals[0];factor=10**params['scale'];scaled=value*factor
                sign=-1 if scaled<0 else 1;n,d=abs(scaled.numerator),scaled.denominator
                whole,remainder=divmod(n,d)
                if params['mode']=='half_up' and remainder*2>=d:whole+=1
                result=_bounded(Fraction(sign*whole,factor))
                details={'rounding_stage':params['stage'],'rounding_mode':params['mode'],'decimal_places':params['scale']}
            elif op=='compare':
                a,b=vals
                result={'eq':lambda:a==b,'ne':lambda:a!=b,'lt':lambda:a<b,'le':lambda:a<=b,'gt':lambda:a>b,'ge':lambda:a>=b}[params['operator']]()
            elif op=='count':result=Fraction(len(vals[0]))
            elif op=='filter':
                result=[];unknown=[]
                for r in vals[0]:
                    value=self._field(r,params['field'])
                    if isinstance(value,Unknown):unknown.append(value)
                    elif value in params['in']:result.append(r)
                if unknown:result=_merge(*unknown,Unknown(frozenset({'FILTER_MEMBERSHIP_UNKNOWN'})))
            elif op=='select_top':
                pairs=[(self._field(r,params['field']),r) for r in vals[0]]
                unknown=[v for v,_ in pairs if isinstance(v,Unknown)]
                if unknown:result=_merge(*unknown)
                else:
                    pairs.sort(key=lambda p:p[0],reverse=params['direction']=='desc');count=params['count']
                    tied=len(pairs)>count and pairs[count-1][0]==pairs[count][0]
                    if tied and params['tie_policy']!='include_all':
                        result=Unknown(frozenset({'TIE_POLICY_UNRESOLVED'}))
                    else:
                        if tied:
                            while count<len(pairs) and pairs[count][0]==pairs[count-1][0]:count+=1
                        result=[r for _,r in pairs[:count]]
            elif op in {'all','any'}:
                selected=[self._field(r,params['field']) for r in vals[0]]
                decisive=op=='any'
                result=Unknown(frozenset({'EMPTY_PREDICATE_SET'})) if not selected else decisive if any(v is decisive for v in selected) else _merge(*selected) if any(isinstance(v,Unknown) for v in selected) else not decisive
            elif op in {'sum','weighted_mean'}:
                numer=Fraction(0);denom=Fraction(0);missing=[];excluded=0;eligible=0
                for r in vals[0]:
                    value=self._field(r,params.get('field',params.get('value_field')))
                    weight=self._field(r,params['weight_field']) if op=='weighted_mean' else Fraction(1)
                    unknown=_merge(value,weight) if isinstance(value,Unknown) or isinstance(weight,Unknown) else None
                    if unknown:
                        missing.append(unknown);excluded+=1;continue
                    if op=='weighted_mean' and weight<=0:
                        missing.append(Unknown(frozenset({'NONPOSITIVE_WEIGHT'})));excluded+=1;continue
                    numer=_bounded(numer+value*weight);denom=_bounded(denom+weight);eligible+=1
                if missing and params['missing']=='unknown':result=_merge(*missing)
                elif not eligible:result=Unknown(frozenset({'EMPTY_AGGREGATE'}))
                elif op=='weighted_mean' and denom==0:result=Unknown(frozenset({'ZERO_DENOMINATOR'}))
                else:result=_bounded(numer/denom) if op=='weighted_mean' else numer
                details={'input_rows':len(vals[0]),'eligible_rows':eligible,'excluded_rows':excluded,
                         'exclusion_reasons':sorted(set().union(*(v.reasons for v in missing))) if missing else []}
            else:raise RuleError('UNSUPPORTED_OPERATOR')
        cache[key]=result
        if scope=='dataset':
            self.trace.append({'node':key,'operation':op,'source_locator':node['source_locator'],
                               'status':'unknown' if isinstance(result,Unknown) else 'evaluated',**details})
        return result


def compile_rule(rule, binding):
    return CompiledRule(rule,binding)

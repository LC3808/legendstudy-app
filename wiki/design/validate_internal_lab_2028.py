"""Design contract checks only: no backend, database, AI or student data access."""
import copy
import json
from decimal import Decimal
from pathlib import Path
from jsonschema import Draft202012Validator, FormatChecker

ROOT = Path(__file__).resolve().parent
API = json.loads((ROOT / 'internal-lab-openapi.json').read_text())
RULE_SCHEMA = json.loads((ROOT / 'internal-lab-rule-v2.schema.json').read_text())
EXAMPLE = json.loads((ROOT / 'internal-lab-2028-synthetic.json').read_text())
RESULTS = []

def check(name, condition):
    assert condition, name
    RESULTS.append({'case': name, 'result': 'PASS'})

def valid(name, value):
    schema = {'$ref': '#/components/schemas/' + name, 'components': API['components']}
    return not list(Draft202012Validator(schema, format_checker=FormatChecker()).iter_errors(value))

Draft202012Validator.check_schema(RULE_SCHEMA)
rule_validator = Draft202012Validator(RULE_SCHEMA, format_checker=FormatChecker())
check('v2_schema_example', not list(rule_validator.iter_errors(EXAMPLE['rule'])))

def graph_contract(rule):
    """Reference graph/scope checks; not a complete production type compiler."""
    nodes = {node['id']: node for node in rule['nodes']}
    if len(nodes) != len(rule['nodes']):
        return False
    def visit(key, path):
        if key not in nodes or key in path or len(path) > 32:
            return False
        node = nodes[key]
        if node['op'] == 'row_field' and node['scope'] != 'row':
            return False
        if node['op'] == 'ref' and node['scope'] != 'dataset':
            return False
        for position, child in enumerate(node['args']):
            if child not in nodes:
                return False
            expected = 'row' if node['op'] in ('map_rows', 'filter_where') and position == 1 else node['scope']
            if nodes[child]['scope'] != expected or not visit(child, path + [key]):
                return False
        return True
    return (all(visit(key, []) for key in nodes)
            and all(key in nodes and nodes[key]['scope'] == 'dataset' for key in [value for name,value in rule['outputs'].items() if name != 'components'] + list(rule['outputs'].get('components',{}).values())))

check('v2_graph_scopes', graph_contract(EXAMPLE['rule']))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'][0]['args'] = ['score']
check('cycle_even_if_schema_also_invalid', not graph_contract(bad))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'] += [copy.deepcopy(bad['nodes'][0])]
check('duplicate_node', not graph_contract(bad))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'][-1]['op'] = 'eval'
check('eval_forbidden', bool(list(rule_validator.iter_errors(bad))))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'][3]['args'][1] = 'missing'
check('missing_reference', not graph_contract(bad))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'][3]['args'][0] = 'rank'
check('row_escape_to_dataset', not graph_contract(bad))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'][1]['scope'] = 'dataset'
check('row_field_wrong_scope', bool(list(rule_validator.iter_errors(bad))) and not graph_contract(bad))
bad = copy.deepcopy(EXAMPLE['rule']); bad['nodes'] += [{'id':'unused','op':'not','scope':'dataset','args':['unused'],'params':{},'source_locator':'SYNTHETIC'}]
check('unreachable_cycle', not graph_contract(bad))

fixture = json.loads((ROOT / 'internal-lab-contract-fixtures.json').read_text())
course = copy.deepcopy(fixture['cases'][0]['payload']['courses'][0])
check('zero_real_score', valid('CourseFacts', course) and course['raw_score'] == 0)
not_completed = {**course, 'completion':'not_completed', 'earned_credits':0}
check('unearned_zero_not_unenrolled', valid('CourseFacts', not_completed))
student_record_incomplete = {**not_completed,'recording_context':{**course['recording_context'],'document_kind':'student_record'}}
check('student_record_incomplete_numeric_forbidden', not valid('CourseFacts', student_record_incomplete))
for key in ['weight','weight_kind','raw_score','maximum_score','course_mean','standard_deviation','rank_grade','achievement','achievement_distribution','enrollment_count']:
    student_record_incomplete[key] = None
check('student_record_incomplete_markers_preserved', valid('CourseFacts',student_record_incomplete))
check('negative_earned_credit', not valid('CourseFacts', {**course, 'earned_credits':-1}))
not_taken = {**course, 'completion':'not_taken', 'raw_score':None, 'rank_grade':None, 'achievement':None, 'earned_credits':None}
check('not_taken_empty_grades', valid('CourseFacts', not_taken))
check('not_taken_with_score', not valid('CourseFacts', {**not_taken,'raw_score':0}))
check('retaken_immutable_link', valid('CourseFacts', {**course,'completion':'retaken','replaces_course_key':'00000000-0000-4000-8000-000000000777'}))
# This is schema-only: the future command must also validate owner/history and cycles.
check('unrecognized_completion_rejected', not valid('CourseFacts', {**course,'completion':'guessed'}))
pass_course = {**course,'achievement':None,'rank_grade':None,'raw_score':None,'course_mean':None,'enrollment_count':None,'completion_mark':'P'}
check('P_separate_from_achievement', valid('CourseFacts', pass_course))
check('unknown_recording_field', not valid('CourseFacts', {**course,'recording_context':{**course['recording_context'],'force_rank':True}}))

# Independent reference oracle for a documented rounded distribution contract.
def distribution_ok(values):
    numbers = [Decimal(str(value)) for value in values]
    return len(numbers) == 5 and all(0 <= value <= 100 and value == value.quantize(Decimal('.1')) for value in numbers) and abs(sum(numbers)-100) <= Decimal('.05')*len(numbers)
check('distribution_99_9', distribution_ok([20,20,20,20,19.9]))
check('distribution_100_1', distribution_ok([20,20,20,20,20.1]))
check('distribution_100_3', not distribution_ok([20,20,20,20,20.3]))
check('distribution_missing_bucket', not distribution_ok([25,25,25,25]))

# Scalar reference arithmetic is not execution of the new DSL.
rank_points = {1:Decimal(70),2:Decimal(63),3:Decimal(45)}
ach_points = {'A':Decimal(30),'B':Decimal(27),'C':Decimal(20)}
rows = EXAMPLE['rows']
weighted = sum((rank_points[x['rank_grade']]+ach_points[x['achievement']])*Decimal(x['weight']) for x in rows)/sum(Decimal(x['weight']) for x in rows)
check('synthetic_grade_component_86_50', format(weighted,'.2f') == EXAMPLE['expected_component'])
check('partial_total_not_fabricated', EXAMPLE['expected_total'] is None)
# Counterexample to replacing an each-area condition with a sum condition.
check('each3_is_not_sum9', sum([1,3,5]) == 9 and not all(x <= 3 for x in [1,3,5]))
csat = {'exam_regime':'csat2028','source_kind':'scenario','exam_occurrence_id':None,'taken_on':'2027-11-01','areas':[{'area':'integrated_social','taken':True,'grade':9,'standard_score':None,'percentile':None},{'area':'integrated_science','taken':True,'grade':2,'standard_score':None,'percentile':None}]}
check('csat9_separate_from_school5', valid('Csat2028Snapshot',csat))
csat_bad=copy.deepcopy(csat);csat_bad['areas'][0]['grade']=10
check('csat_grade_over9', not valid('Csat2028Snapshot',csat_bad))
check('missing_outcome_gate_shape',valid('ComparisonGate',{'status':'outcome_not_available','reason_codes':['NO_2028_OUTCOMES'],'reference_revision_id':None}))
check('different_regime_gate_shape',valid('ComparisonGate',{'status':'incomparable_regime','reason_codes':['RANK9_VS_RANK5'],'reference_revision_id':None}))

result={'checked_on':'2026-12-12','scope':'JSON schema, reference DAG/scope checks and independent arithmetic only','cases':RESULTS,'passed':len(RESULTS),'rule_v2_runtime':'NOT_EVALUATED_BY_THIS_SCRIPT','database_execution':False,'production_changes':0,'student_data_used':False,'claude_result':'PENDING','cross_review':'NOT_STARTED'}
(ROOT/'internal-lab-2028-validation.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
print(json.dumps({key:value for key,value in result.items() if key!='cases'},ensure_ascii=False,indent=2))

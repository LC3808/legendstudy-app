import copy
from dataclasses import replace
from decimal import Decimal
import json
from pathlib import Path
import unittest

from calculator import RuleError
from rule_v2 import Binding, compile_rule, load_json, MAX_NODES, SCHEMA_PATH

ROOT=Path(__file__).resolve().parents[2]
U1=json.loads((ROOT/'wiki/design/internal-lab-2028-synthetic.json').read_text())
ID='00000000-0000-4000-8000-000000000001'
ALT='00000000-0000-4000-8000-000000000002'
APP=dict(admission_year=2028,curriculum='2022',university='synthetic-u1',campus='seoul',track='recommendation',unit='all',applicant_scope='rank5')

def binding(**kwargs):
    data=dict(rule_revision='synthetic-u1-v1',source_asset_id=ID,source_sha256='0'*64,scheme_revision_id=ID,
              application=APP,accepted_profiles={ID:'rank5'},rank_scale=5)
    data.update(kwargs)
    return Binding(**data)

def node(key,op,args=(),params=None,scope='dataset'):
    return dict(id=key,op=op,scope=scope,args=list(args),params=params or {},source_locator='SYNTHETIC ENGINE TEST')

def lit(key,value,scope='dataset'):
    return node(key,'const',params={'value':value},scope=scope)

def unknown(key='unknown'):
    return node(key,'unknown',params={'reason':'RULE_INCOMPLETE','missing_fields':['official_clause']})

def rule(nodes,score,*,eligibility='unknown',csat='unknown',component=None):
    return dict(dsl_version='2',source_asset_id=ID,scheme_revision_id=ID,nodes=[unknown(),*nodes],
        outputs=dict(score=score,eligibility=eligibility,csat_minimum=csat,components={'pilot':component or score}))

def run(r,inputs=None,b=None,**kwargs):
    return compile_rule(r,b or binding()).evaluate(inputs or {},application=APP,input_revision='synthetic-input-v1',**kwargs)

def rows(*values):
    return [dict(course_key=f'synthetic-{i}',scheme_revision_id=ID,rank_grade=v,weight='1') for i,v in enumerate(values)]

class RuleV2Tests(unittest.TestCase):
    def test_u1_real_dag_partial_example(self):
        records=[{**r,'course_key':f'synthetic-{i}','scheme_revision_id':ID} for i,r in enumerate(U1['rows'])]
        before=copy.deepcopy(records)
        result=run(U1['rule'],{'courses':records})
        self.assertEqual(Decimal(result['components']['grade_a']['value']),Decimal(U1['expected_component']))
        self.assertEqual(result['calculation_status'],'partial')
        self.assertIsNone(result['score'])
        self.assertFalse(result['official'])
        self.assertEqual(records,before)
        self.assertEqual(result['comparison']['reason'],'OUTCOME_NOT_AVAILABLE')
        self.assertEqual(result['prediction']['reason'],'MODEL_NOT_READY')
        self.assertTrue(result['csat_minimum']['simulation'])

    def test_all_schema_operators_unique_and_not_runs(self):
        variants=json.loads(SCHEMA_PATH.read_text())['properties']['nodes']['items']['oneOf']
        ops=[v['properties']['op']['const'] for v in variants]
        self.assertEqual(len(ops),27);self.assertEqual(len(ops),len(set(ops)))
        r=rule([lit('yes',True),node('no','not',['yes'])],'unknown',eligibility='no')
        self.assertIs(run(r)['eligibility']['value'],False)

    def test_zero_distinct_from_missing(self):
        r=rule([node('entry','ref',params={'path':'context.entry_year'})],'entry')
        self.assertEqual(run(r,{'context':{'entry_year':0}})['components']['pilot']['value'],'0')
        self.assertIsNone(run(r,{'context':{'entry_year':None}})['components']['pilot']['value'])

    def test_wrong_rank_profile_no_conversion(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('n','count',['courses'])],'n')
        with self.assertRaisesRegex(RuleError,'RECORDING_PROFILE'):run(r,{'courses':[{**rows(2)[0],'scheme_revision_id':ALT}]})
        with self.assertRaisesRegex(RuleError,'MIXED_RANK_SCALE'):binding(accepted_profiles={ID:'rank5',ALT:'rank9'})
        with self.assertRaisesRegex(RuleError,'RANK_RANGE'):run(r,{'courses':rows(6)})

    def test_rank9_branch_is_separate(self):
        app={**APP,'curriculum':'2015','applicant_scope':'rank9'}
        b=binding(application=app,rank_scale=9,accepted_profiles={ID:'rank9'})
        r=rule([node('courses','ref',params={'path':'courses'}),node('mean','weighted_mean',['courses'],{'value_field':'rank_grade','weight_field':'weight','missing':'unknown'})],'mean')
        result=compile_rule(r,b).evaluate({'courses':rows(8,9)},application=app,input_revision='r1')
        self.assertEqual(result['components']['pilot']['value'],'8.5')

    def test_nonrank_profile_does_not_become_rank_one(self):
        b=binding(accepted_profiles={ID:'rank5',ALT:'achievement'})
        r=rule([node('courses','ref',params={'path':'courses'}),node('mean','weighted_mean',['courses'],{'value_field':'rank_grade','weight_field':'weight','missing':'unknown'})],'mean')
        self.assertIsNone(run(r,{'courses':[{'course_key':'a','scheme_revision_id':ALT,'weight':'1','achievement':'A'}]},b)['components']['pilot']['value'])
        with self.assertRaisesRegex(RuleError,'RANK_NOT_APPLICABLE'):
            run(r,{'courses':[{'course_key':'a','scheme_revision_id':ALT,'rank_grade':'1'}]},b)

    def test_cycles_including_unreachable(self):
        for output in ('a','one'):
            r=rule([lit('one',1),node('a','add',['one','a'])],output)
            with self.assertRaisesRegex(RuleError,'CYCLE'):compile_rule(r,binding())

    def test_unreachable_invalid_type_checked(self):
        r=rule([lit('one',1),lit('text','A'),node('dead','add',['one','text'])],'one')
        with self.assertRaisesRegex(RuleError,'TYPE'):compile_rule(r,binding())

    def test_unreachable_valid_node_not_evaluated(self):
        r=rule([lit('one',1),lit('zero',0),node('dead','divide',['one','zero'])],'one')
        result=run(r)
        self.assertNotIn('dead',[t['node'] for t in result['trace']])

    def test_duplicate_and_missing_node(self):
        for r in [rule([lit('a',1),lit('a',2)],'a'),rule([node('a','add',['missing','unknown'])],'a')]:
            with self.assertRaises(RuleError):compile_rule(r,binding())

    def test_scope_escape(self):
        r=rule([node('rank','row_field',params={'field':'rank_grade'},scope='row')],'rank')
        with self.assertRaisesRegex(RuleError,'OUTPUT_SCOPE'):compile_rule(r,binding())
        r=rule([node('ctx','ref',params={'path':'context.grade'},scope='row')],'unknown')
        with self.assertRaisesRegex(RuleError,'SCOPE_ESCAPE'):compile_rule(r,binding())

    def test_calculated_field_cannot_escape_map_order(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('x','row_field',params={'field':'calc_score'},scope='row'),node('mapped','map_rows',['courses','x'],{'output_field':'calc_grade'}),node('n','count',['mapped'])],'n')
        with self.assertRaisesRegex(RuleError,'CALCULATED_FIELD_NOT_AVAILABLE'):compile_rule(r,binding())

    def test_map_rows_cannot_write_original(self):
        r=rule([node('courses','ref',params={'path':'courses'}),lit('one',1,'row'),node('mapped','map_rows',['courses','one'],{'output_field':'rank_grade'})],'unknown')
        with self.assertRaises(RuleError):compile_rule(r,binding())

    def test_map_filter_unknown_membership_not_silently_excluded(self):
        nodes=[node('courses','ref',params={'path':'courses'}),node('rank','row_field',params={'field':'rank_grade'},scope='row'),lit('two',2,'row'),node('eligible','compare',['rank','two'],{'operator':'le'},'row'),node('filtered','filter_where',['courses','eligible']),node('n','count',['filtered'])]
        r=rule(nodes,'n')
        self.assertEqual(run(r,{'courses':rows(1,3)})['components']['pilot']['value'],'1')
        result=run(r,{'courses':rows(1,None)})
        self.assertIn('FILTER_MEMBERSHIP_UNKNOWN',result['components']['pilot']['reasons'])

    def test_filter_groups(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('filtered','filter',['courses'],{'field':'group_code','in':['korean']}),node('n','count',['filtered'])],'n')
        data=rows(1,2);data[0]['group_code']='korean';data[1]['group_code']='math'
        self.assertEqual(run(r,{'courses':data})['components']['pilot']['value'],'1')

    def test_exact_division_then_round(self):
        r=rule([lit('one',1),lit('three',3),node('third','divide',['one','three']),node('result','round',['third'],{'scale':2,'mode':'half_up','stage':'synthetic_explicit'})],'result')
        self.assertEqual(run(r)['components']['pilot']['value'],'0.33')
        r['outputs']['components']['pilot']='third'
        self.assertIn('NON_TERMINATING_DECIMAL_REQUIRES_ROUND',run(r)['components']['pilot']['reasons'])

    def test_rounding_negative_and_intermediate_order(self):
        for mode,expected in [('half_up','-1.24'),('truncate','-1.23')]:
            r=rule([lit('x','-1.235'),node('rounded','round',['x'],{'scale':2,'mode':mode,'stage':'test'})],'rounded')
            self.assertEqual(run(r)['components']['pilot']['value'],expected)
        r=rule([lit('a','1.005'),node('early','round',['a'],{'scale':2,'mode':'half_up','stage':'per_course'}),lit('two',2),node('twice','multiply',['early','two'])],'twice')
        self.assertEqual(run(r)['components']['pilot']['value'],'2.02')

    def test_division_zero_unknown(self):
        r=rule([lit('one',1),lit('zero',0),node('result','divide',['one','zero'])],'result')
        self.assertEqual(run(r)['components']['pilot']['reasons'],['ZERO_DENOMINATOR'])

    def test_float_and_nonfinite_rejected(self):
        for value in [1.25,float('nan'),Decimal('NaN'),Decimal('Infinity')]:
            with self.assertRaises(RuleError):compile_rule(rule([lit('x',value)],'x'),binding())
        with self.assertRaises(RuleError):load_json('{"x": NaN}')
        self.assertEqual(load_json('{"x": 1.005}')['x'],Decimal('1.005'))

    def test_three_valued_logic(self):
        for op,known,expected in [('and',False,False),('or',True,True),('and',True,None),('or',False,None)]:
            r=rule([lit('known',known),node('result',op,['known','unknown'])],'unknown',eligibility='result')
            self.assertIs(run(r)['eligibility']['value'],expected)

    def test_if_is_lazy_and_typed(self):
        r=rule([lit('yes',True),lit('one',1),lit('zero',0),node('bad','divide',['one','zero']),node('choice','if',['yes','one','bad'])],'choice')
        self.assertEqual(run(r)['components']['pilot']['value'],'1')
        r['nodes'].append(lit('text','A'));r['nodes'][-2]['args'][-1]='text'
        with self.assertRaisesRegex(RuleError,'BRANCH_TYPE'):compile_rule(r,binding())

    def test_lookup_missing_and_duplicates(self):
        r=rule([lit('letter','B'),node('value','lookup',['letter'],{'entries':[{'key':'A','value':10}],'missing':'unknown'})],'value')
        self.assertIn('LOOKUP_KEY_MISSING',run(r)['components']['pilot']['reasons'])
        r['nodes'][-1]['params']['entries'].append({'key':'A','value':20})
        with self.assertRaisesRegex(RuleError,'INVALID_LOOKUP'):compile_rule(r,binding())

    def test_aggregation_missing_coverage(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('mean','weighted_mean',['courses'],{'value_field':'rank_grade','weight_field':'weight','missing':'exclude_with_coverage'})],'mean')
        result=run(r,{'courses':rows(1,None)})
        self.assertEqual(result['components']['pilot']['value'],'1')
        trace=next(t for t in result['trace'] if t['node']=='mean')
        self.assertEqual((trace['eligible_rows'],trace['excluded_rows']),(1,1))
        r['nodes'][-1]['params']['missing']='unknown'
        self.assertIsNone(run(r,{'courses':rows(1,None)})['components']['pilot']['value'])

    def test_zero_weight_empty_sum_and_zero_value(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('mean','weighted_mean',['courses'],{'value_field':'earned_credits','weight_field':'weight','missing':'unknown'})],'mean')
        data=rows(1);data[0]['earned_credits']='0'
        self.assertEqual(run(r,{'courses':data})['components']['pilot']['value'],'0')
        data[0]['weight']='0'
        self.assertIn('NONPOSITIVE_WEIGHT',run(r,{'courses':data})['components']['pilot']['reasons'])
        self.assertIn('EMPTY_AGGREGATE',run(r,{'courses':[]})['components']['pilot']['reasons'])

    def test_top_ties_and_explicit_include_all(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('top','select_top',['courses'],{'count':1,'field':'rank_grade','direction':'asc','tie_policy':'unsupported','tie_fields':[]}),node('n','count',['top'])],'n')
        self.assertIn('TIE_POLICY_UNRESOLVED',run(r,{'courses':rows(1,1,3)})['components']['pilot']['reasons'])
        r['nodes'][-2]['params']['tie_policy']='include_all'
        self.assertEqual(run(r,{'courses':rows(1,1,3)})['components']['pilot']['value'],'2')
        r['nodes'][-2]['params']['tie_policy']='official_tiebreak'
        self.assertIn('TIE_POLICY_UNRESOLVED',run(r,{'courses':rows(1,1,3)})['components']['pilot']['reasons'])

    def test_boolean_map_all_any(self):
        nodes=[node('courses','ref',params={'path':'courses'}),node('rank','row_field',params={'field':'rank_grade'},scope='row'),lit('three',3,'row'),node('condition','compare',['rank','three'],{'operator':'le'},'row'),node('marked','map_rows',['courses','condition'],{'output_field':'calc_selected'}),node('all_met','all',['marked'],{'field':'calc_selected'}),node('any_met','any',['marked'],{'field':'calc_selected'})]
        r=rule(nodes,'unknown',eligibility='all_met',csat='any_met')
        result=run(r,{'courses':rows(1,5)})
        self.assertIs(result['eligibility']['value'],False);self.assertIs(result['csat_minimum']['value'],True)

    def test_csat_scale9_on_rank5_binding(self):
        nodes=[node('areas','ref',params={'path':'csat'}),node('grade','row_field',params={'field':'csat_grade'},scope='row'),lit('nine',9,'row'),node('yes','compare',['grade','nine'],{'operator':'le'},'row'),node('marked','map_rows',['areas','yes'],{'output_field':'calc_selected'}),node('all_met','all',['marked'],{'field':'calc_selected'})]
        r=rule(nodes,'unknown',csat='all_met')
        result=run(r,{'csat':[{'area':'integrated_social','csat_grade':9}],'csat_source_kind':'scenario'})
        self.assertIs(result['csat_minimum']['value'],True);self.assertTrue(result['csat_minimum']['simulation'])
        with self.assertRaisesRegex(RuleError,'CSAT_RANGE'):run(r,{'csat':[{'area':'integrated_social','csat_grade':10}]})

    def test_arithmetic_min_max_sum(self):
        r=rule([lit('one',1),lit('two',2),node('low','min',['one','two']),node('high','max',['one','two']),node('delta','subtract',['high','low'])],'delta')
        self.assertEqual(run(r)['components']['pilot']['value'],'1')
        r=rule([node('courses','ref',params={'path':'courses'}),node('sum','sum',['courses'],{'field':'weight','missing':'unknown'})],'sum')
        self.assertEqual(run(r,{'courses':rows(1,2)})['components']['pilot']['value'],'2')

    def test_source_and_application_gates(self):
        r=rule([lit('one',1)],'one')
        for name,value in [('admission_year',2027),('campus','mirae'),('applicant_scope','rank9'),('unit','medicine')]:
            with self.assertRaisesRegex(RuleError,'SOURCE_APPLICABILITY'):
                compile_rule(r,binding()).evaluate({},application={**APP,name:value},input_revision='r1')
        with self.assertRaisesRegex(RuleError,'SOURCE_WITHDRAWN'):run(r,b=binding(source_active=False))
        with self.assertRaisesRegex(RuleError,'SOURCE_WITHDRAWN'):run(r,b=binding(source_stage='withdrawn'))
        r['source_asset_id']=ALT
        with self.assertRaisesRegex(RuleError,'SOURCE_BINDING'):compile_rule(r,binding())

    def test_publication_and_total_gates(self):
        r=rule([lit('one',1)],'one')
        with self.assertRaisesRegex(RuleError,'PUBLICATION_BLOCKED'):run(r,public=True)
        self.assertIsNone(run(r)['score'])
        b=binding(source_stage='final',source_checked=True,publication_allowed=True,review_status='verified',official_examples='passed',complete_total=True)
        self.assertEqual(run(r,b=b,public=True)['score'],'1')
        with self.assertRaisesRegex(RuleError,'BOOLEAN_POLICY'):binding(complete_total='yes')

    def test_deterministic_hash_and_binding_immutable(self):
        r=rule([lit('one',1)],'one');b=binding();compiled=compile_rule(r,b)
        before=compiled.evaluate({},application=APP,input_revision='r1')
        r['nodes'][-1]['params']['value']=2
        self.assertEqual(compiled.evaluate({},application=APP,input_revision='r1'),before)
        with self.assertRaises(TypeError):b.accepted_profiles[ALT]='rank9'

    def test_numeric_operator_and_node_budgets(self):
        r=rule([lit('huge',1000000000),node('square','multiply',['huge','huge']),node('cube','multiply',['square','huge'])],'cube')
        with self.assertRaisesRegex(RuleError,'NUMERIC_BUDGET'):run(r)
        r=rule([lit('one',1)],'one')
        with self.assertRaisesRegex(RuleError,'NODE_BUDGET_EXCEEDED'):run(r,node_budget=1)
        r['nodes']=r['nodes']*MAX_NODES
        with self.assertRaises(RuleError):compile_rule(r,binding())

    def test_depth_and_row_budgets(self):
        nodes=[lit('zero',0),lit('n0',1)]
        for i in range(1,34):nodes.append(node(f'n{i}','add',[f'n{i-1}','zero']))
        with self.assertRaisesRegex(RuleError,'DEPTH_BUDGET'):compile_rule(rule(nodes,'n33'),binding())
        r=rule([node('courses','ref',params={'path':'courses'}),node('n','count',['courses'])],'n')
        with self.assertRaisesRegex(RuleError,'ROW_BUDGET'):run(r,{'courses':rows(*([1]*501))})

    def test_input_derived_columns_duplicate_rows_and_untrusted_fields(self):
        r=rule([node('courses','ref',params={'path':'courses'}),node('n','count',['courses'])],'n')
        for data in [[rows(1)[0]]*2,[{**rows(1)[0],'calc_score':'100'}],[{**rows(1)[0],'private_note':'secret'}]]:
            with self.assertRaises(RuleError):run(r,{'courses':data})

    def test_wrong_arity_and_code_are_rejected(self):
        r=rule([node('bad','add',['unknown'])],'bad')
        with self.assertRaises(RuleError):compile_rule(r,binding())
        r=rule([node('bad','eval',params={'code':'anything'})],'bad')
        with self.assertRaises(RuleError):compile_rule(r,binding())

    def test_explicit_unsupported(self):
        r=rule([node('no','unsupported',params={'reason':'APPLICANT_BRANCH_UNSUPPORTED'})],'no')
        self.assertEqual(run(r)['calculation_status'],'unsupported')

    def test_empty_predicate_is_unknown_not_qualification(self):
        r=rule([node('courses','ref',params={'path':'courses'}),lit('yes',True,'row'),node('marked','map_rows',['courses','yes'],{'output_field':'calc_selected'}),node('all','all',['marked'],{'field':'calc_selected'})],'unknown',eligibility='all')
        self.assertIn('EMPTY_PREDICATE_SET',run(r,{'courses':[]})['eligibility']['reasons'])

    def test_document_depth_cycle_and_non_json_are_bounded(self):
        r=rule([lit('one',1)],'one')
        cyclic={};cyclic['loop']=cyclic
        for data in [cyclic,{'courses':float('nan')},{'context':{'private_name':'synthetic'}}]:
            with self.assertRaises(RuleError):run(r,data)
        deep=[];cursor=deep
        for _ in range(70):
            child=[];cursor.append(child);cursor=child
        r['nodes'][1]['params']['value']=deep
        with self.assertRaisesRegex(RuleError,'DOCUMENT_BUDGET'):compile_rule(r,binding())

    def test_binding_hash_changes_with_applicability_policy(self):
        r=rule([lit('one',1)],'one')
        a=run(r);b=run(r,b=binding(source_checked=True))
        self.assertEqual(a['rule_sha256'],b['rule_sha256'])
        self.assertNotEqual(a['binding_sha256'],b['binding_sha256'])

if __name__=='__main__':unittest.main()

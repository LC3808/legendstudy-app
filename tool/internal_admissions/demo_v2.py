"""Run the existing SYNTHETIC U1 grade-A slice; no full admissions score."""
import json
from pathlib import Path
try:
    from .rule_v2 import Binding, compile_rule
except ImportError:
    from rule_v2 import Binding, compile_rule


def demo():
    fixture=json.loads((Path(__file__).resolve().parents[2] / 'wiki/design/internal-lab-2028-synthetic.json').read_text())
    rule=fixture['rule']
    application=dict(admission_year=2028,curriculum='2022',university='synthetic-u1',
                     campus='seoul',track='recommendation',unit='group-a-only',applicant_scope='rank5')
    binding=Binding(rule_revision='synthetic-u1-grade-a-v1',source_asset_id=rule['source_asset_id'],
                    source_sha256='0'*64,scheme_revision_id=rule['scheme_revision_id'],application=application,
                    accepted_profiles={rule['scheme_revision_id']:'rank5'},rank_scale=5)
    courses=[{**row,'course_key':f'synthetic-{index}','scheme_revision_id':rule['scheme_revision_id']}
             for index,row in enumerate(fixture['rows'])]
    return compile_rule(rule,binding).evaluate({'courses':courses},application=application,input_revision='synthetic-transcript-v1')


if __name__=='__main__':
    result=demo()
    print(json.dumps({'example':'SYNTHETIC U1 grade-A only, not full official conversion',
                      'calculation_status':result['calculation_status'],'components':result['components'],
                      'total':result['score'],'official':result['official'],'evaluated_nodes':result['evaluated_nodes']},
                     ensure_ascii=False,indent=2))

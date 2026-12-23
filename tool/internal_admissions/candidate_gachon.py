"""Isolated institution-supplied candidate, NOT a verified service binding.

Adiga 2028 summary 4-3 PDF p12: medical/Oriental medicine/pharmacy keep all
ranked Korean/math/English/social/science courses; rank-point credit mean.
Original p6 now excludes social for the selected medical scope, contradicting this
aggregate candidate. Preserved only as a reproducible historical experiment. No catalog/SQL/public route exposes
this calculation. Prior years and rank5/rank9 remain separate bindings.
"""
from uuid import uuid5, NAMESPACE_URL
try:
 from .rules_2028 import Builder
 from .rule_v2 import Binding, compile_rule
except ImportError:
 from rules_2028 import Builder
 from rule_v2 import Binding, compile_rule
SHA='dfa690d57794ef96b8796c0a2179efc79cae9b342a0abccda01921fee02d722c'
SOURCE='https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000272120&fileSn=3'

def candidate(rank_scale=5):
 if rank_scale not in (5,9):raise ValueError('UNSUPPORTED_PROFILE')
 scheme=str(uuid5(NAMESPACE_URL,'gachon-candidate-rank'+str(rank_scale)))
 asset=str(uuid5(NAMESPACE_URL,SHA));app=dict(admission_year=2028,curriculum='2022' if rank_scale==5 else '2015',university='a9e38cdc-9593-4c60-b8a6-698133f48518',campus='not_original_verified',track='학생부우수자',unit='한의예과',applicant_scope='rank'+str(rank_scale))
 b=Builder(SOURCE+' PDF p12');rows=b.n('ref',path='courses')
 selected=b.n('filter',rows,field='group_code',**{'in':['국어','수학','영어','사회','과학']})
 table={1:100,2:99,3:98,4:80,5:30} if rank_scale==5 else {1:100,2:'99.4',3:99,4:'98.3',5:98,6:'97.2',7:85,8:'60.1',9:30}
 points=b.lookup('rank_grade',table);scored=b.n('map_rows',selected,points,output_field='calc_score')
 mean=b.n('weighted_mean',scored,value_field='calc_score',weight_field='weight',missing='unknown')
 display=b.n('round',mean,scale=4,mode='half_up',stage='display_only_not_official_final_rounding')
 c={'source':{'asset_id':asset},'scheme_revision_id':scheme}
 rule=b.finish(c,dict(score=b.unknown('ORIGINAL_SOURCE_CONFLICT_SOCIAL_GROUP'),eligibility=b.unknown('APPLICANT_DOCUMENTS_NOT_VERIFIED'),csat_minimum=b.unknown('OUTSIDE_THIS_CANDIDATE'),components={'institutional_rank_component':display}))
 binding=Binding(rule_revision='adiga-20261020-p12-candidate-v1-rank'+str(rank_scale),source_asset_id=asset,source_sha256=SHA,scheme_revision_id=scheme,application=app,accepted_profiles={scheme:'rank'+str(rank_scale)},rank_scale=rank_scale,source_checked=True,source_stage='plan')
 return compile_rule(rule,binding)

def evaluate(courses,rank_scale=5):
 engine=candidate(rank_scale)
 out=engine.evaluate({'courses':courses},application=engine.binding.application,input_revision='isolated-candidate-input')
 out.update(availability='ORIGINAL_SOURCE_CONFLICT_SOCIAL_GROUP',public_catalog_enabled=False,official=False)
 return out

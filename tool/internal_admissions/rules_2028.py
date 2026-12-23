"""Narrowly bound 2028 plan scopes. Arithmetic is executed only by Rule v2.

Source pages/hashes live in track_a_catalog.json. Display rounding is explicitly
NOT an official final-score rule. Undisclosed selection/deduction rules stay unknown.
"""
from functools import lru_cache
from itertools import combinations
from pathlib import Path
import copy
import json
try:
    from .rule_v2 import Binding, compile_rule
except ImportError:
    from rule_v2 import Binding, compile_rule

CATALOG_PATH = Path(__file__).resolve().parents[2] / 'data/internal_admissions/track_a_catalog.json'


def catalog():
    return json.loads(CATALOG_PATH.read_text())['catalog']


def entry(catalog_id):
    return next((c for c in catalog() if c['id'] == catalog_id), None)


class Builder:
    def __init__(self, source):
        self.nodes = []
        self.source = source

    def n(self, op, *args, scope='dataset', **params):
        key = f'n{len(self.nodes)}'
        self.nodes.append(dict(id=key, op=op, scope=scope, args=list(args), params=params,
                               source_locator=self.source))
        return key

    def const(self, value, scope='dataset'):
        return self.n('const', scope=scope, value=value)

    def unknown(self, reason, scope='dataset'):
        return self.n('unknown', scope=scope, reason=reason, missing_fields=[])

    def row(self, field):
        return self.n('row_field', scope='row', field=field)

    def cmp(self, a, operator, b, scope='dataset'):
        return self.n('compare', a, b, scope=scope, operator=operator)

    def lookup(self, field, table):
        return self.n('lookup', self.row(field), scope='row',
                      entries=[dict(key=k, value=v) for k, v in table.items()], missing='unknown')

    def area(self, rows, area):
        filtered = self.n('filter', rows, field='area', **{'in':[area]})
        return self.n('sum', filtered, field='csat_grade', missing='unknown')

    def fold(self, op, nodes):
        result = nodes[0]
        for node in nodes[1:]:
            result = self.n(op, result, node)
        return result

    def minimum(self, nodes, count, limit, must_include=None):
        choices=[]
        for indices in combinations(range(len(nodes)), count):
            if must_include is not None and not (set(indices) & must_include):
                continue
            choices.append(self.cmp(self.fold('add', [nodes[i] for i in indices]), 'le', self.const(limit)))
        return self.fold('or', choices)

    def finish(self, source, outputs):
        # Helpers may create unused alternatives. Emit only the actual executable DAG.
        by_id={n['id']:n for n in self.nodes}; needed=set()
        def visit(key):
            if key in needed:return
            needed.add(key)
            for arg in by_id[key]['args']:visit(arg)
        for key in [outputs['score'],outputs['eligibility'],outputs['csat_minimum'],*outputs['components'].values()]:visit(key)
        return dict(dsl_version='2', source_asset_id=source['source']['asset_id'],
                    scheme_revision_id=source['scheme_revision_id'],
                    nodes=[n for n in self.nodes if n['id'] in needed],outputs=outputs)


def build_rule(c):
    b=Builder(f"{c['source']['url']} PDF pages {c['source']['pdf_pages']}; {c['source']['revision']}")
    rows=b.n('ref', path='courses')
    csatrows=b.n('ref', path='csat')
    areas={a:b.area(csatrows,a) for a in ('korean','math','english','social','science','history')}
    total=b.unknown('FINAL_TOTAL_NOT_COMPUTABLE_FROM_PLAN_COMPONENT')
    eligibility=b.unknown('APPLICANT_DOCUMENTS_AND_RECOMMENDATION_NOT_VERIFIED')
    if c['key'].startswith('yonsei-seoul'):
        eligible=b.n('filter', rows, field='category', **{'in':['common','general','general_elective','career','career_elective']})
        rank=b.lookup('rank_grade',{1:70,2:63,3:45,4:25,5:0})
        achievement=b.lookup('achievement',{'A':30,'B':27,'C':20,'D':10,'E':0})
        points=b.n('add',rank,achievement,scope='row')
        scored=b.n('map_rows',eligible,points,output_field='calc_score')
        component=b.n('weighted_mean',scored,value_field='calc_score',weight_field='weight',missing='unknown')
        csat=b.n('and',b.minimum([areas[a] for a in ('korean','math','social','science')],2,4,{0,1}),
                 b.n('and',b.cmp(areas['english'],'le',b.const(3)),b.cmp(areas['history'],'le',b.const(4))))
        components={'grade_a':b.n('round',component,scale=4,mode='half_up',stage='display_only_not_official_final_rounding')}
    elif c['key'].startswith('yonsei-mirae'):
        eligible=b.n('filter',rows,field='group_code',**{'in':['국어','수학','영어','사회']})
        rank=b.lookup('rank_grade',{1:100,2:95,3:80,4:50,5:10})
        ach=b.row('achievement'); da=b.row('distribution_A'); db=b.row('distribution_B')
        high_a=b.cmp(da,'gt',b.const(40,'row'),'row')
        high_ab=b.cmp(b.n('add',da,db,scope='row'),'gt',b.const(70,'row'),'row')
        # Both demotion conditions applying to original A have no explicit chain rule.
        av=b.n('if',high_a,b.n('if',high_ab,b.unknown('DISTRIBUTION_CHAIN_UNSPECIFIED','row'),b.const(90,'row'),scope='row'),b.const(97,'row'),scope='row')
        bv=b.n('if',high_ab,b.const(76,'row'),b.const(90,'row'),scope='row')
        other=b.lookup('achievement',{'C':76,'D':40,'E':10})
        achieved=b.n('if',b.cmp(ach,'eq',b.const('A','row'),'row'),av,
                     b.n('if',b.cmp(ach,'eq',b.const('B','row'),'row'),bv,other,scope='row'),scope='row')
        per_course=b.n('add',b.n('multiply',rank,b.const('0.75','row'),scope='row'),
                       b.n('multiply',achieved,b.const('0.25','row'),scope='row'),scope='row')
        scored=b.n('map_rows',eligible,per_course,output_field='calc_score')
        mean=b.n('weighted_mean',scored,value_field='calc_score',weight_field='weight',missing='unknown')
        component=b.n('if',b.cmp(b.n('count',eligible),'le',b.const(16)),b.n('add',mean,b.const('0.75')),
                      b.unknown('TOP16_SELECTION_ORDER_NOT_PUBLISHED'))
        components={'curricular':b.n('round',component,scale=4,mode='half_up',stage='display_only_not_official_final_rounding')}
        # Inquiry is best ONE of social/science, not two separately selected areas.
        inquiry=b.n('min',areas['social'],areas['science'])
        csat=b.minimum([areas['korean'],areas['math'],areas['english'],inquiry],2,7)
    elif c['key'].startswith('konkuk-glocal'):
        group=b.n('filter',rows,field='group_code',**{'in':['국어','영어','수학','사회','한국사','역사','도덕']})
        eligible=b.n('filter',group,field='category',**{'in':['common','general','general_elective','career','career_elective']})
        rank=b.lookup('rank_grade',{1:5,2:4,3:3,4:'1.5',5:0})
        ach=b.lookup('achievement',{'A':5,'B':'4.5','C':4,'D':'2.5','E':0})
        points=b.n('add',rank,ach,scope='row')
        scored=b.n('map_rows',eligible,points,output_field='calc_score')
        mean=b.n('weighted_mean',scored,value_field='calc_score',weight_field='weight',missing='unknown')
        base=b.n('add',b.n('multiply',mean,b.const(70)),b.const(300))
        credits=b.n('sum',eligible,field='weight',missing='unknown')
        factor=b.n('subtract',b.const('0.96'),b.n('multiply',b.n('subtract',b.const(70),credits),b.const('0.002')))
        component=b.n('if',b.cmp(credits,'le',b.const(70)),b.n('multiply',base,factor),base)
        components={'curricular':b.n('round',component,scale=4,mode='half_up',stage='display_only_not_official_final_rounding')}
        csat=b.const(True) # Selected management scope has no CSAT minimum; not a claim about the applicant.
    elif c['key'].startswith('gachon-'):
        eligible=b.n('filter',rows,field='group_code',**{'in':['국어','수학','영어','과학']})
        points=b.lookup('rank_grade',{1:100,2:99,3:98,4:80,5:30})
        scored=b.n('map_rows',eligible,points,output_field='calc_score')
        mean=b.n('weighted_mean',scored,value_field='calc_score',weight_field='weight',missing='unknown')
        components={'curricular':b.n('round',mean,scale=4,mode='half_up',stage='display_only_not_official_final_rounding')}
        # 2028 integrated social and integrated science are separately listed areas.
        names=('korean','math','english','social','science') if c['key'].endswith('rural') else ('korean','math','english','science')
        csat=b.minimum([areas[a] for a in names],2,2)
    elif c['key'].startswith('dankook-'):
        eligible=b.n('filter',rows,field='group_code',**{'in':['국어','영어','수학','사회','과학','한국사']})
        points=b.lookup('rank_grade',{1:100,2:99,3:98,4:97,5:96,6:95,7:70,8:40,9:0})
        scored=b.n('map_rows',eligible,points,output_field='calc_score')
        mean=b.n('weighted_mean',scored,value_field='calc_score',weight_field='weight',missing='unknown')
        component=b.n('multiply',mean,b.const('0.95'))
        components={'curricular':b.n('round',component,scale=3,mode='half_up',stage='official_curricular_after_weight')}
        inquiry=b.n('min',areas['social'],areas['science'])
        csat=b.n('and',b.minimum([areas['korean'],areas['math'],areas['english'],inquiry],2,6),b.cmp(areas['history'],'ge',b.const(1)))
    else:
        components={'curricular':b.unknown('CONVERSION_TABLE_NOT_PUBLISHED')}
        science=b.n('if',b.cmp(areas['science'],'le',b.const(2)),b.const(1),areas['science'])
        english=b.n('if',b.cmp(areas['english'],'eq',b.const(2)),
                    b.unknown('ENGLISH_GRADE2_NATIONAL_CUMULATIVE_RATE_NOT_AVAILABLE'),areas['english'])
        csat=b.n('and',b.minimum([areas['korean'],areas['math'],english,areas['social'],science],3,7),
                 b.cmp(areas['history'],'le',b.const(4)))
    return b.finish(c,dict(score=total,eligibility=eligibility,csat_minimum=csat,components=components))


@lru_cache(maxsize=8)
def compiled(catalog_id):
    c=entry(catalog_id)
    if c is None:raise ValueError('CATALOG_NOT_FOUND')
    application=dict(admission_year=c['admission_year'],curriculum=c['curriculum'],university=c['university_id'],
                     campus=c['campus'],track=c['track'],unit=c['unit'],applicant_scope=c.get('applicant_scope',f"{c['curriculum']}-rank{c['rank_scale']}"))
    binding=Binding(rule_revision=c['rule_revision'],source_asset_id=c['source']['asset_id'],
                    source_sha256=c['source']['sha256'],scheme_revision_id=c['scheme_revision_id'],
                    application=application,accepted_profiles={c['scheme_revision_id']:f"rank{c['rank_scale']}"},rank_scale=c['rank_scale'],
                    source_checked=True,source_stage=c['source']['stage'])
    return compile_rule(build_rule(c),binding)

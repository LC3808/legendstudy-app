"""No network, provider, production DB or private student records."""
import copy
import json
from pathlib import Path
import tempfile
import unittest
import grade_estimation as g

ABSENT = {'A':'not_applicable','B':'absent','C':'absent'}

def row(year, **kw):
    value = dict(id=f'exam-{year}:physics_1:', exam_id=f'exam-{year}',
                 year=year, month=6, exam_type='evaluation_mock', school_grade=3,
                 curriculum='2015', subject='physics_1', elective='', max_score=50,
                 grade_system=9, assessment_method='relative',
                 bands=[[42,42],[36,36],[30,30],[24,24],[18,18],[12,12],[8,8],[4,4]],
                 revision=f'pin-{year}', sources=[{'url':'https://example.org/official', 'digest':f'hash-{year}'}])
    value.update(kw)
    return value

class EstimationTest(unittest.TestCase):
    def test_future_target_and_duplicate_exclusion(self):
        history = [row(y) for y in range(2020, 2027)]
        selected = g.prior_rows(row(2025), history + [row(2021)])
        self.assertEqual([r['year'] for r in selected], list(range(2020,2025)))

    def test_all_cohort_dimensions_are_strict(self):
        for field,value in [('school_grade',2),('curriculum','2022'),('exam_type','national_mock'),
                            ('month',9),('subject','chemistry_1'),('elective','미적'),
                            ('max_score',100),('grade_system',5),('assessment_method','absolute')]:
            with self.subTest(field=field):
                self.assertEqual(g.prior_rows(row(2025), [row(2024, **{field:value})]), [])

    def test_conflicting_duplicate_stops(self):
        with self.assertRaises(ValueError):
            g.prior_rows(row(2025), [row(2024),row(2024,revision='different')])

    def test_two_exams_same_cohort_year_stops(self):
        with self.assertRaises(ValueError):
            g.prior_rows(row(2025), [row(2024),row(2024,exam_id='another')])

    def test_precedence_never_falls_through_unknown_or_error(self):
        for step in 'ABC':
            for status in ['present','unknown','request_failed','blocked','missing']:
                state = ABSENT | {step:status}
                self.assertEqual(g.estimate(row(2026),[row(y) for y in range(2020,2026)],state)['blocked_reason'],
                                 'higher_priority_present_or_unresolved')

    def test_absolute_and_five_grade_block(self):
        for field,value in [('assessment_method','absolute'),('grade_system',5)]:
            self.assertFalse(g.estimate(row(2026,**{field:value}),[],ABSENT)['deployable_candidate'])

    def test_unknown_context_blocks(self):
        for field in g.COHORT_FIELDS:
            target=row(2026, **{field:None})
            self.assertIn('missing_context',g.estimate(target,[],ABSENT)['blocked_reason'])

    def test_elective_required_and_strict(self):
        for subject in ('korean','math'):
            self.assertEqual(g.estimate(row(2026,subject=subject),[],ABSENT)['blocked_reason'],
                             'unsupported_or_missing_elective')
        self.assertEqual(g.prior_rows(row(2026,subject='math',elective='미적'),
                                     [row(2025,subject='math',elective='확통')]), [])

    def test_source_intervals_preserved(self):
        a=row(2020); b=row(2021)
        a['bands'][0]=[40,44]; b['bands'][0]=[42,46]
        self.assertEqual(g.predict([a,b],'historical_median')[0],[41,45])
        self.assertEqual(g.grade_interval(43,[[41,45]]+a['bands'][1:]),[1,2])

    def test_decimal_boundary_exact(self):
        bands=row(2020)['bands'];bands[0]=[42.5,42.5]
        self.assertEqual(g.grade_interval('42.5',bands),[1,1])
        self.assertEqual(g.grade_interval('42.499999',bands),[2,2])
        self.assertEqual(g.grade_interval(0,bands),[9,9])

    def test_non_monotone_and_incomplete_block(self):
        for bands in ([[42,42]], [[1,1]]+row(2020)['bands'][1:]):
            self.assertIsNotNone(g.validate(row(2020,bands=bands)))

    def test_minimum_predeclared(self):
        result=g.estimate(row(2026),[row(y) for y in (2023,2024,2025)],ABSENT)
        self.assertFalse(result['deployable_candidate'])
        self.assertEqual(result['backtest']['prior_year_count'],3)

    def test_model_selection_and_outer_disjoint(self):
        audit=g.select_and_validate([row(y) for y in range(2021,2026)])
        self.assertEqual(audit['outer']['test_year'],2025)
        for candidate in audit['inner'].values():
            for fold in candidate['folds']:
                self.assertNotEqual(fold['test_exam_id'],audit['outer']['test_exam_id'])
                self.assertNotIn(fold['test_exam_id'],fold['training_exam_ids'])
                self.assertNotIn(audit['outer']['test_exam_id'],fold['training_exam_ids'])

    def test_outer_mutation_cannot_change_selection(self):
        history=[row(y) for y in range(2021,2026)]
        before=g.select_and_validate(history)
        history[-1]['bands']=[[max(0,x-10) for x in band] for band in history[-1]['bands']]
        after=g.select_and_validate(history)
        self.assertEqual(before['selected_model'],after['selected_model'])
        self.assertEqual(before['inner'],after['inner'])
        self.assertNotEqual(before['qualified'],after['qualified'])

    def test_target_truth_has_no_effect(self):
        history=[row(y) for y in range(2021,2026)]
        a=g.estimate(row(2026,bands=None),history,ABSENT)
        b=g.estimate(row(2026,bands=[[50,50]]*8),history+[row(2026),row(2030)],ABSENT)
        self.assertEqual(a['bands'],b['bands'])
        self.assertEqual(a['backtest'],b['backtest'])

    def test_quality_gate_and_no_population_accuracy_claim(self):
        history=[row(y) for y in range(2021,2026)]
        result=g.estimate(row(2026),history,ABSENT)
        self.assertTrue(result['deployable_candidate'])
        self.assertEqual(result['backtest']['outer']['metrics']['empirical_student_grade_agreement'],'NOT_TESTED')
        history[-1]['bands']=[[max(0,x-10) for x in band] for band in history[-1]['bands']]
        self.assertEqual(g.estimate(row(2026),history,ABSENT)['blocked_reason'],'outer_quality_gate_failed')

    def test_deterministic_no_mutation_and_pinned_revision(self):
        history=[row(y) for y in range(2021,2026)]; original=copy.deepcopy(history)
        a=g.estimate(row(2026),history,ABSENT)
        self.assertEqual(a,g.estimate(row(2026),list(reversed(history)),ABSENT))
        self.assertEqual(history,original)
        history[0]['revision']='new-source-version'
        self.assertNotEqual(a['revision'],g.estimate(row(2026),history,ABSENT)['revision'])

    def test_malformed_numeric_context_is_rejected(self):
        for field,value in [('year',True),('month',13),('max_score',float('nan')),
                            ('max_score',-1),('school_grade',0)]:
            self.assertIsNotNone(g.validate(row(2026)|{field:value}))
        bad=row(2026);bad['bands'][0]=[float('nan'),float('nan')]
        self.assertEqual(g.validate(bad),'invalid_numeric_boundary')

    def test_pooled_calibration_never_changes_target_cohort(self):
        history=[row(y, month=m, exam_id=f'{y}-{m}', id=f'{y}-{m}:physics_1:')
                 for y in (2021,2022,2023,2024,2025) for m in (6,9)]
        result=g.estimate_pooled(row(2026),history,ABSENT)
        self.assertTrue(result['deployable_candidate'])
        self.assertTrue(all(x.endswith('-6') for x in [r['exam_id'] for r in result['sources']]))
        self.assertTrue(all(x['year']<2026 for x in result['backtest']['calibration_sources']))
        for model in result['backtest']['inner'].values():
            self.assertTrue(all(f['test_year']<result['backtest']['outer_year'] for f in model['folds']))

    def test_pooled_heldout_change_does_not_select_model(self):
        history=[row(y, month=m, exam_id=f'{y}-{m}', id=f'{y}-{m}:physics_1:')
                 for y in (2021,2022,2023,2024,2025) for m in (6,9)]
        before=g.pooled_validate(row(2026),history)
        for r in history:
            if r['year']==2025:r['bands']=[[max(0,x-10) for x in band] for band in r['bands']]
        after=g.pooled_validate(row(2026),history)
        self.assertEqual(before['selected_model'],after['selected_model'])
        self.assertEqual(before['inner'],after['inner'])
        self.assertFalse(after['qualified'])

    def test_pooled_future_and_target_are_not_inputs(self):
        history=[row(y, month=m, exam_id=f'{y}-{m}', id=f'{y}-{m}:physics_1:')
                 for y in (2021,2022,2023,2024,2025) for m in (6,9)]
        a=g.estimate_pooled(row(2026),history,ABSENT)
        b=g.estimate_pooled(row(2026),history+[row(2026),row(2027)],ABSENT)
        self.assertEqual(a,b)

    def test_pooled_failed_month_not_hidden_in_average(self):
        history=[row(y, month=m, exam_id=f'{y}-{m}', id=f'{y}-{m}:physics_1:')
                 for y in (2021,2022,2023,2024,2025) for m in (6,9)]
        history[-1]['bands']=[[max(0,x-10) for x in band] for band in history[-1]['bands']]
        result=g.estimate_pooled(row(2026),history,ABSENT)
        self.assertFalse(result['deployable_candidate'])
        self.assertEqual(result['blocked_reason'],'family_outer_quality_gate_failed')

    def test_pooled_inner_ties_are_reported(self):
        history=[row(y, month=m, exam_id=f'{y}-{m}', id=f'{y}-{m}:physics_1:')
                 for y in (2023,2024,2025) for m in (6,9)]
        result=g.pooled_validate(row(2026),history)
        self.assertTrue(result['qualified'])
        self.assertFalse(result['selection_identifiable'])
        self.assertIn('not empirical superiority',result['selection_note'])

    def test_actual_v2_candidate_sources_remain_reproducible(self):
        root=Path(__file__).resolve().parents[1]
        rows,targets,_,_=g.load_inputs(root)
        for target,status in targets:
            r=g.estimate_pooled(target,rows,status)
            if not r['deployable_candidate']:continue
            self.assertEqual(status,ABSENT)
            self.assertEqual(r['confidence'],'LIMITED_FAMILY_CALIBRATION')
            self.assertTrue(all(v['year']<target['year'] for v in r['sources']))
            self.assertTrue(all(v['year']<target['year'] for v in r['backtest']['calibration_sources']))
            self.assertEqual(g.grade_interval(target['max_score'],r['bands']),[1,1])
            self.assertEqual(g.grade_interval(0,r['bands']),[9,9])

    def test_real_inputs_no_future_sources(self):
        root=Path(__file__).resolve().parents[1]
        rows,targets,pins,_=g.load_inputs(root)
        self.assertTrue(pins)
        for target,state in targets:
            for source in g.prior_rows(target,rows):
                self.assertLess(source['year'],target['year'])
                self.assertEqual(g.cohort(source),g.cohort(target))
                self.assertNotEqual(source['exam_id'],target['exam_id'])

if __name__=='__main__':unittest.main()

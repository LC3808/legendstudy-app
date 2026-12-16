import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_page.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_graphs.dart';

void main() {
  Map<String, dynamic> row({
    String metric = 'competition_ratio',
    Object? value = '3.2',
    int year = 2025,
    int table = 1,
    String status = 'reported',
  }) => {
    'metric_key': metric,
    'value': value,
    'value_status': status,
    'unit': '대1',
    'source_id': 'official',
    'route': {'university_id': 'u', 'campus': 'c', 'admission_year': year},
    'locator': {'section': 'results', 'table_index': table},
  };
  test('year gaps and conflicting observations are not interpolated', () {
    final a = row(year: 2023);
    final rows = [a, row(year: 2025, value: '0')];
    expect(admissionPublishedSeries(rows, a).map((p) => p.value), [
      3.2,
      null,
      0,
    ]);
    expect(
      admissionPublishedSeries([...rows, row(year: 2025)], a).last.value,
      isNull,
    );
  });
  test(
    'comparison excludes missing, mixed year/source table and invalid numbers',
    () {
      final anchor = row();
      final rows = [
        anchor,
        row(value: '0'),
        row(value: null),
        row(value: 'NaN'),
        row(value: '-1'),
        row(year: 2024),
        row(table: 2),
        row(status: 'unparsed'),
      ];
      expect(comparableAdmissionRows(rows, anchor).map((r) => r['value']), [
        '3.2',
        '0',
      ]);
    },
  );
  test(
    'grade, converted score and supplementary rank never inferred comparable',
    () {
      for (final key in [
        'school_grade_cut_70',
        'converted_score_cut_70',
        'supplementary_last_rank',
      ]) {
        final anchor = row(metric: key);
        expect(comparableAdmissionRows([anchor], anchor), isEmpty);
      }
    },
  );
  test('schema3 expansion preserves explicit comparison contract without enabling grade graphs', () {
    final contract = {
      'grade_regime': 'rank9',
      'curriculum': null,
      'denominator': 'registered_students',
      'rule_revision_id': null,
      'source_stage': 'published',
      'comparison_allowed': false,
      'blocked_reasons': ['HISTORICAL_REGIME_OR_RULE_NOT_COMPARABLE'],
    };
    final restored = expandAdmissionHistory({
      'schema_version': 3,
      'comparison_contracts': [contract],
      'routes': [
        {
          'id': 'r',
          'university_id': 'u',
          'campus': 'c',
          'admission_year': 2025,
        },
      ],
      'sources': [
        {'id': 's', 'source_sha256': 'hash'},
      ],
      'metric_units': {'school_grade_cut_70': '등급'},
      'metric_rows': [
        [
          0,
          'school_grade_cut_70',
          '2.4',
          'reported',
          0,
          'results',
          1,
          2,
          3,
          0,
          7,
        ],
      ],
    });
    final record = (restored['records'] as List).single as Map<String, dynamic>;
    expect(record['comparison_contract'], contract);
    expect((record['locator'] as Map)['pdf_page'], 7);
    expect(comparableAdmissionRows([record], record), isEmpty);
    expect(admissionPublishedSeries([record], record), isEmpty);
  });
  testWidgets(
    'recruitment-only context keeps graph controls visible and unavailable metric disabled',
    (t) async {
      final a = row(metric: 'recruitment_places');
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdmissionHistoryGraphs(records: [a], selected: [a]),
          ),
        ),
      );
      expect(find.text('공개 지표 비교'), findsOneWidget);
      final recruitment = t.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, '모집인원'),
      );
      final competition = t.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, '경쟁률'),
      );
      expect(recruitment.selected, isTrue);
      expect(competition.onSelected, isNull);
      expect(t.takeException(), isNull);
    },
  );
}

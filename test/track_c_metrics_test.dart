import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_graphs.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_page.dart';

void main() {
  test('minimum rates require a linked series and may not exceed 100', () {
    Map<String, dynamic> row(int y, String v, String? id) => {
      'route': {
        'admission_year': y,
        'campus': 'a',
        'university_id': 'u',
        'unit': 'b',
        'track': 'c',
        'phase': '수시',
        'selection_type': '교과',
        'applicant_scope': '지원자',
      },
      'metric_key': 'minimum_met_rate',
      'unit': '%',
      'source_url': 'https://example.org',
      'value_status': 'reported',
      'value': v,
      'comparison_contract': {'basis': '지원자', 'official_series_id': id},
    };
    final a = row(2025, '0', 'id');
    expect(admissionPublishedSeries([a, row(2026, '101', 'id')], a), isEmpty);
    expect(admissionPublishedSeries([a, row(2026, '80', null)], a), isEmpty);
    expect(admissionPublishedSeries([a, row(2026, '80', 'id')], a).length, 2);
  });
  const path = String.fromEnvironment('TRACK_C_LONG');
  if (path.isEmpty) return;
  final dtos = jsonDecode(File(path).readAsStringSync()) as List;
  List<Map<String, dynamic>> rows(dynamic d) =>
      expandAdmissionHistory(d as Map<String, dynamic>)['records']
          as List<Map<String, dynamic>>;
  const extra = String.fromEnvironment('TRACK_C_REGULAR');
  if (extra.isNotEmpty) {
    test(
      'regular observations preserve public populations without new series',
      () {
        final joined = jsonDecode(File(extra).readAsStringSync()) as List;
        expect(joined, hasLength(53));
        final all = joined
            .expand(rows)
            .where((r) => (r['route'] as Map)['phase'] == '정시');
        expect(all, hasLength(1060));
        expect(all.where((r) => r['value'] == null), hasLength(24));
        for (final dto in joined) {
          final items = rows(dto);
          final regular = items.where(
            (r) => (r['route'] as Map)['phase'] == '정시',
          );
          expect(regular, hasLength(20));
          for (final cell in regular) {
            final contract = cell['comparison_contract'] as Map;
            expect(contract['comparison_allowed'], isFalse);
            expect(contract['population'], isNotNull);
            expect(admissionPublishedSeries(items, cell), isEmpty);
          }
        }
      },
    );
  }
  test('long series retain recorded years and source boundaries', () {
    final counts = <int, int>{};
    for (final dto in dtos) {
      final r = rows(dto);
      for (final item in r.where(
        (e) => (e['route'] as Map)['admission_year'] == 2026,
      )) {
        final points = admissionPublishedSeries(r, item);
        if (points.isNotEmpty) {
          counts.update(points.length, (n) => n + 1, ifAbsent: () => 1);
        }
      }
    }
    expect(counts, {4: 94, 3: 2, 2: 112});
  });
  testWidgets('official detail opens with an exact source and definition', (
    t,
  ) async {
    final all = rows(dtos.first);
    final selected = all
        .where((e) => (e['route'] as Map)['admission_year'] == 2026)
        .toList();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [PublishedBreakdown(rows: selected, history: all)],
          ),
        ),
      ),
    );
    await t.tap(find.text('공식 지표 그래프'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('명목 경쟁률').first);
    await t.pumpAndSettle();
    final ratio = selected.singleWhere(
      (r) => r['metric_key'] == 'competition_ratio',
    );
    expect(
      find.textContaining('PDF ${(ratio['locator'] as Map)['pdf_page']}쪽'),
      findsOneWidget,
    );
    Navigator.of(t.element(find.byType(PublishedBreakdown))).pop();
    await t.pumpAndSettle();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AdmissionHistoryGraphs(records: all, selected: selected),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final year = find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? '').startsWith('2025  '),
    );
    await t.ensureVisible(year.first);
    await t.tap(year.first);
    await t.pumpAndSettle();
    expect(find.textContaining('adiga-0000066-2026'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

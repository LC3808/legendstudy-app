import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_pages.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_repository.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_scenario_page.dart';

import 'internal_admissions_ui_test.dart'
    show FakeAdmissionRepository, ReadOnlyGradeProbe;

List<AdmissionCatalog> actualCatalog() {
  final raw = jsonDecode(
    File('data/internal_admissions/track_a_catalog.json').readAsStringSync(),
  );
  return [
    for (final row in raw['catalog'] as List)
      AdmissionCatalog(Map<String, dynamic>.from(row as Map)),
  ];
}

void main() {
  Future<void> mount(WidgetTester t, Widget page, {double scale = 1}) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: page,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  test(
    'actual university-scope Gachon preserves null campus and display label',
    () {
      final row = actualCatalog().singleWhere(
        (r) => r.id == '74327593-6ffd-5a81-97fd-19182e6dd3fd',
      );
      expect(row.data['campus'], isNull);
      expect(row.data['scope_level'], 'university');
      expect(row.campus, '캠퍼스 미확인');
      expect(row.campusDisplay, '캠퍼스 미확인');
      expect(row.title, contains('캠퍼스 미확인'));
    },
  );
  testWidgets(
    'actual null-campus catalog renders and selects without inferred campus',
    (t) async {
      final row = actualCatalog().singleWhere(
        (r) => r.id == '74327593-6ffd-5a81-97fd-19182e6dd3fd',
      );
      await mount(t, AdmissionCatalogPage(catalog: [row]));
      expect(find.textContaining('캠퍼스 미확인'), findsWidgets);
      expect(t.takeException(), isNull);
    },
  );
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'actual Dankook rank9 disables only unsupported future form at $scale',
      (t) async {
        final row = actualCatalog().singleWhere(
          (r) => r.id == '2ab8ab4f-173f-5b1f-84b2-12428e4e772a',
        );
        expect(row.rankScale, 9);
        expect(row.nextSemesterSupported, isFalse);
        final grades = ReadOnlyGradeProbe();
        await mount(
          t,
          AdmissionScenarioPage(
            repository: FakeAdmissionRepository(),
            grades: grades,
            catalog: row,
          ),
          scale: scale,
        );
        await t.scrollUntilVisible(
          find.textContaining('이 전형은 다음 학기 성적 가정을 지원하지'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('다음 학기 성적 가정'), findsNothing);
        expect(find.text('다음 학년도'), findsNothing);
        expect(grades.unexpectedCalls, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
}

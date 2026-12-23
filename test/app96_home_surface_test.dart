import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/home/customization/home_grades.dart';
import 'package:legendstudy_app/features/home/presentation/home_components.dart';

List<Map<String, dynamic>> sampleGrades() => [
  {
    'group': 'overall',
    'scheme': 'rank9',
    'average': 2.75,
    'change': -0.5,
    'latest_term': {
      'academic_year': 2026,
      'semester': 2,
      'average': 2.25,
      'missing_count': 0,
    },
    'prior_term': {
      'academic_year': 2026,
      'semester': 1,
      'average': 2.75,
      'missing_count': 0,
    },
  },
  for (var i = 0; i < 4; i++)
    {
      'group': 'term:${2025 + i ~/ 2}:${1 + i ~/ 2}:${i % 2 + 1}',
      'scheme': 'rank9',
      'average': [3.5, 2.5, 2.75, 2.25][i],
      'eligible_count': 4,
      'missing_count': 0,
    },
];

void main() {
  test(
    'home sample uses four valid semesters',
    () => expect(sampleGrades().length, 5),
  );
  if (const bool.fromEnvironment('CAPTURE96')) {
    setUpAll(() async {
      for (final family in ['Roboto', 'Ahem', 'Pretendard']) {
        await (FontLoader(family)..addFont(
              File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                  .readAsBytes()
                  .then(ByteData.sublistView),
            ))
            .load();
      }
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    });
    for (final width in [360, 390]) {
      testWidgets('QA home grade snapshot $width', (t) async {
        t.view.devicePixelRatio = 2;
        t.view.physicalSize = Size(width * 2, 810);
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    HomeSection(
                      title: '나의 내신',
                      child: Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          title: GradeSnapshot(
                            sampleGrades(),
                            onInsights: () {},
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '/private/tmp/ls96shots/${const String.fromEnvironment("STAMP")}-$width.png',
          ),
        );
      });
    }
  }
}

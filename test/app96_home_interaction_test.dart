import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/home/customization/home_grades.dart';
import 'package:legendstudy_app/features/home/customization/home_insight.dart';
import 'package:legendstudy_app/features/essay/university_progress.dart';
import 'package:legendstudy_app/features/essay/shared_history.dart';

import 'app96_home_surface_test.dart' show sampleGrades;

void main() {
  test('home keeps missing and incomplete semesters empty', () {
    final metrics = sampleGrades()..removeAt(2);
    metrics[2]['missing_count'] = 1;
    expect(homeGradeTerms(metrics, 'rank9').map((e) => e.value), [
      3.5,
      null,
      null,
      2.25,
    ]);
  });
  testWidgets('APP96 term selection and study details with reduced motion', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: MediaQuery(
              data: const MediaQueryData(
                disableAnimations: true,
                textScaler: TextScaler.linear(2),
              ),
              child: SingleChildScrollView(
                child: SizedBox(
                  width: 328,
                  child: Column(
                    children: [
                      GradeSnapshot(sampleGrades()),
                      StudyMini(
                        const [0, 3600000, 0, 7200000, 0, 1800000, 3600000],
                        DateTime.utc(2026, 12, 23),
                        const {'weekly_minutes': 180, 'daily_minutes': 120},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('2026년 2학기'), findsOneWidget);
    await t.ensureVisible(find.text('25-2'));
    await t.tap(find.text('25-2'));
    await t.pumpAndSettle();
    expect(find.textContaining('2025년 2학기 · 2.50등급'), findsOneWidget);
    expect(find.textContaining('오늘 · 목표 50%'), findsOneWidget);
    await t.ensureVisible(find.text('화'));
    await t.tap(find.text('화'));
    await t.pumpAndSettle();
    expect(find.textContaining('12/22 공부'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  test('E5 counts completed questions and rewrites once', () {
    SharedEssayRecord run(String id, bool rewrite, String status) =>
        SharedEssayRecord(
          id: id,
          exam: true,
          math: false,
          examData: const {'university': 'A', 'exam_id': 'e'},
          at: DateTime.utc(2026),
          rewrite: rewrite,
          evaluations: [
            {'id': '$id/q', 'state': status},
          ],
        );
    final s = essayProgress([
      run('1', false, 'COMPLETED'),
      run('2', true, 'completed'),
      run('3', true, 'COMPLETED'),
    ])['A']!;
    expect(s.completed.length, 1);
    expect(s.rewritten.length, 1);
    expect(essayProgress([run('4', false, 'processing')]), isEmpty);
  });
}

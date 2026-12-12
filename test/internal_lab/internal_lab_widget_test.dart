import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_lab/application/providers.dart';
import 'package:legendstudy_app/features/internal_lab/data/fixture_repository.dart';
import 'package:legendstudy_app/features/internal_lab/presentation/analysis_page.dart';
import 'package:legendstudy_app/features/internal_lab/presentation/grade_edit_page.dart';
import 'package:legendstudy_app/features/internal_lab/presentation/internal_lab_home_page.dart';

Widget _wrap(Widget child, FixtureInternalLabRepository repo) => ProviderScope(
  overrides: [internalLabRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('home lists saved semesters from the backend', (tester) async {
    await tester.pumpWidget(
      _wrap(const InternalLabHomePage(), FixtureInternalLabRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('내신 LAB'), findsOneWidget);
    expect(find.text('2025학년도 1학년 1학기'), findsOneWidget);
    expect(find.text('성적 입력'), findsOneWidget);
    expect(find.text('성적 분석'), findsOneWidget);
  });

  testWidgets('home shows a true empty state with no fabricated grades',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        const InternalLabHomePage(),
        FixtureInternalLabRepository(seed: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('아직 입력한 내신 성적이 없어요.'), findsOneWidget);
    // No computed average (e.g. "2.00등급") is shown when there is no data —
    // guidance copy may still mention the word 등급.
    expect(find.textContaining(RegExp(r'\d\.\d\d등급')), findsNothing);
  });

  testWidgets('analysis renders the canonical 5등급 전체 average (2.00)',
      (tester) async {
    await tester.pumpWidget(
      _wrap(const GradeAnalysisPage(), FixtureInternalLabRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('5등급 요약'), findsOneWidget);
    expect(find.text('2.00등급'), findsWidgets);
    // The achievement-only 체육 course is noted, not merged into the average.
    expect(find.text('참고'), findsOneWidget);
  });

  testWidgets('new grade entry form bounds rank to the selected scheme',
      (tester) async {
    await tester.pumpWidget(
      _wrap(const GradeEditPage(), FixtureInternalLabRepository()),
    );
    await tester.pumpAndSettle();
    expect(find.text('과목 성적'), findsOneWidget);
    // Default scheme is 5등급 → rank dropdown offers 1~5.
    expect(find.text('석차등급 (1~5)'), findsOneWidget);
  });
}

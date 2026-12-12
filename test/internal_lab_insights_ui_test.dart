import 'dart:async';

import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/study/trends/study_trends.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights_page.dart';

class PendingInsightGrades extends MemoryGradeRepository {
  PendingInsightGrades() : super('owner-a');
  final pending = Completer<List<Map<String, dynamic>>>();
  int calls = 0;
  @override
  Future<List<Map<String, dynamic>>> metrics() {
    calls++;
    return pending.future;
  }
}

void main() {
  testWidgets('account A B A permanently discards pending grade insights', (
    tester,
  ) async {
    final auth = StreamController<AuthStatus>.broadcast();
    addTearDown(auth.close);
    final repo = PendingInsightGrades();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((_) => auth.stream),
          trendRemoteProvider.overrideWith((_, bounds) async => []),
        ],
        child: MaterialApp(home: LearningInsightsPage(repository: repo)),
      ),
    );
    auth.add(const AuthStatus('owner-a'));
    await tester.pump();
    await tester.pump();
    expect(repo.calls, 1);
    auth.add(const AuthStatus('owner-b'));
    await tester.pump();
    await tester.pump();
    auth.add(const AuthStatus('owner-a'));
    await tester.pump();
    await tester.pump();
    repo.pending.complete([
      {'group': 'overall', 'scheme': 'rank5', 'average': 1.23},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('로그인 상태를 다시 확인해 주세요.'), findsOneWidget);
    expect(find.textContaining('1.23'), findsNothing);
    expect(repo.calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('insights empty honest and accessible at 360px scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: LearningInsightsPage(
              repository: MemoryGradeRepository('synthetic'),
              preview: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('첫 기록을 기다려요'), findsOneWidget);
      expect(find.textContaining('2시간 15분'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('지금 공부 시작하기'), 400);
      await tester.tap(find.text('지금 공부 시작하기'));
      await tester.pump();
      expect(find.text('앱에서는 기존 학습 화면으로 연결돼요.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

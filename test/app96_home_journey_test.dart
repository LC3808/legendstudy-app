import 'dart:io';

import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/internal_grades/learning_insights_page.dart';
import 'package:legendstudy_app/features/study/trends/study_trends.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/home/customization/home_grades.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/home/customization/home_insight.dart';
import 'package:legendstudy_app/features/home/customization/home_configuration.dart';
import 'package:legendstudy_app/features/home/presentation/home_page.dart';
import 'package:legendstudy_app/features/home/day_event_providers.dart';
import 'package:legendstudy_app/features/home/domain/day_event.dart';
import 'package:legendstudy_app/features/essay/shared_history.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart';
import 'package:legendstudy_app/features/study/scoring/mock_result_history.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';

import 'app96_home_surface_test.dart' show sampleGrades;
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'support/home_test_support.dart';

class _Days extends DayEventsController {
  @override
  Future<List<DayEvent>> build() async => [
    DayEvent(
      label: '수학 시험',
      date: DateTime.now().add(const Duration(days: 8)),
      isPrimary: true,
    ),
  ];
}

void main() {
  const capture = bool.fromEnvironment('CAPTURE96');
  if (capture) {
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
  }
  testWidgets('personalized home preserves held card and navigable summaries', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final config = HomeConfiguration(
      [
        'school_grades',
        'study_summary',
        'csat_lab',
        'essay_lab',
        'dday',
        'university_news',
      ].map((id) => HomeCardChoice(id, true)),
    );
    final clock = TestClock()..advance(7 * 86400000 + 14400000);
    final repo = TestRepo('A');
    for (final i in [0, 1, 3, 4, 6]) {
      final end = clock.utc - i * 86400000;
      final duration = (i % 3 + 1) * 3600000;
      repo.rows.add(
        StudyRecord(
          id: 'd$i',
          synced: true,
          startedMs: end - duration,
          endedMs: end,
          segments: [ActiveSegment(0, duration)],
        ),
      );
    }
    final c = StudyController(clock, TestStore(), () => repo, ticking: false);
    c.identity('A', resolved: true);
    await c.settled;
    c.nowMs = clock.utc;
    var loads = 0;
    var attempts = 0;
    var offline = true;
    await t.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(const AuthStatus('A')),
          ),
          homeCacheProvider.overrideWithValue(MemoryHomeCache()),
          homeConfigurationProvider.overrideWith(
            (_) => Stream.value(
              HomeConfigurationState(config, confirmed: true, exists: true),
            ),
          ),
          internalCapabilitiesProvider.overrideWith(
            (_) async => {'grades': true, 'personal_insights': true},
          ),
          internalGradeRepositoryProvider.overrideWith(
            (_) => MemoryGradeRepository('A'),
          ),
          trendRemoteProvider.overrideWith((_, bounds) async {
            attempts++;
            if (offline) throw StateError('offline');
            return [];
          }),
          homeGradesProvider.overrideWith((_) async {
            loads++;
            return sampleGrades();
          }),
          dayEventsProvider.overrideWith(_Days.new),
          studyControllerProvider.overrideWith((_) => c),
          recentHomeMockProvider('A').overrideWith(
            (_) async => [
              for (var i = 0; i < 3; i++)
                MockResultRecord.fromJson({
                  'attempt_id': 'r$i',
                  'exam_id': 'e$i',
                  'exam_title': '국어 모의고사',
                  'subject_label': '국어',
                  'subject_id': 'k',
                  'exam_subject_id': 'k$i',
                  'answer_key_version_id': 's$i',
                  'paper_variant': 'odd',
                  'grade_level': 3,
                  'raw_score': 81 - i * 3,
                  'max_score': 100,
                  'grade_kind': 'confirmed',
                  'grade_best': 2 + i,
                  'grade_worst': 2 + i,
                  'submitted_at': DateTime.now()
                      .toUtc()
                      .subtract(Duration(days: i + 1))
                      .toIso8601String(),
                  'attempt_number': 1,
                }),
            ],
          ),
          sharedEssayHistoryProvider('A').overrideWith(
            (_) async => [
              SharedEssayRecord(
                id: 'e1',
                exam: true,
                math: false,
                examData: const {'university': '연세대학교', 'exam_id': 'exam1'},
                at: DateTime.utc(2026),
                rewrite: false,
                evaluations: const [
                  {'id': 'e1/q', 'state': 'COMPLETED'},
                ],
              ),
            ],
          ),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const Scaffold(body: HomePage()),
        ),
      ),
    );
    await t.pumpAndSettle();
    if (capture) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('/private/tmp/ls3-home/home-top.png'),
      );
    }
    expect(find.text('나의 학습 분석'), findsOneWidget);
    await t.tap(find.text('나의 학습 분석'));
    await t.pumpAndSettle();
    expect(find.byType(LearningInsightsPage), findsOneWidget);
    final periods = find.text('기간별 기록 더 보기');
    await t.scrollUntilVisible(
      periods,
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(periods);
    await t.pumpAndSettle();
    final retry = find.text('기록 다시 불러오기').last;
    await t.ensureVisible(retry);
    await t.pumpAndSettle();
    offline = false;
    await t.tap(retry);
    await t.pumpAndSettle();
    expect(find.text('기록 다시 불러오기'), findsNothing);
    expect(attempts, greaterThanOrEqualTo(2));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(loads, greaterThanOrEqualTo(2));
    for (final (i, key) in [
      'school_grades',
      'study_summary',
      'csat_lab',
      'essay_lab',
      'dday',
    ].indexed) {
      final card = find.byKey(ValueKey(key));
      await t.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(find.byKey(const ValueKey('university_news')), findsNothing);
      if (capture) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('/private/tmp/ls3-home/home-$i.png'),
        );
      }
    }
    expect(find.text('D-Day · 학교 일정'), findsOneWidget);
    expect(t.takeException(), isNull);
  }, skip: !const bool.fromEnvironment('APP96_QA'));
}

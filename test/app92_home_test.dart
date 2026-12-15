import 'package:legendstudy_app/features/study/scoring/scoring_models.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/home/customization/home_configuration.dart';
import 'package:legendstudy_app/features/home/customization/home_editor.dart';
import 'package:legendstudy_app/features/home/presentation/home_components.dart';
import 'package:legendstudy_app/features/learning/learning_repository.dart';
import 'package:legendstudy_app/features/learning/learning_widgets.dart';
import 'package:legendstudy_app/features/learning/school_rank_feed.dart';
import 'package:legendstudy_app/features/school/school_providers.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/presentation/study_page.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/wrong_notes/wrong_note_host.dart';

import 'app82_post_rc_ux_test.dart' show app, screen, percentile, rankPage;
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;
import 'learning_integration_test.dart' show school, SelectedSchool;
import 'practice_grade_test.dart' show sampleAttempt;
import 'support/home_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const render = bool.fromEnvironment('APP92_RENDER');
  setUpAll(() async {
    if (!render) return;
    await (FontLoader('CorePreview')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final width in [360, 390]) {
    testWidgets('APP92 editor, home, weekly and school ranks $width', (
      t,
    ) async {
      screen(t, width: width.toDouble(), height: width == 360 ? 800 : 844);
      final key = GlobalKey();
      Widget frame(Widget child) => RepaintBoundary(key: key, child: child);
      Future<void> snap(String name) async {
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (!render) return;
        await t.runAsync(() async {
          final pic =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await pic.toByteData(format: ui.ImageByteFormat.png);
          await File('build/app92-$width-$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          pic.dispose();
        });
      }

      final base = (app(const SizedBox()) as MaterialApp).theme!;
      final theme = base.copyWith(
        appBarTheme: base.appBarTheme.copyWith(
          titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
            fontFamily: 'CorePreview',
          ),
        ),
      );
      final cache = MemoryHomeCache();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (_) => Stream.value(const AuthStatus(null)),
            ),
            homeCacheProvider.overrideWithValue(cache),
          ],
          child: frame(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: theme,
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => openHomeEditor(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.drag(find.byType(ReorderableListView), const Offset(0, -550));
      await t.pumpAndSettle();
      final box = find.descendant(
        of: find.byKey(const ValueKey('csat_lab')),
        matching: find.byType(Checkbox),
      );
      expect(t.widget<Checkbox>(box).value, false);
      await t.tap(box);
      await snap('editor');
      expect(t.widget<Checkbox>(box).value, true);
      await t.tap(find.byType(FilledButton).last);
      await t.pumpAndSettle();
      expect(cache.values, isNotEmpty);
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      await t.drag(find.byType(ReorderableListView), const Offset(0, -550));
      await t.pumpAndSettle();
      expect(t.widget<Checkbox>(box).value, true);
      await t.pumpWidget(const SizedBox());
      final clock = TestClock()..advance(3 * 86400000 + 14400000);
      final repo = TestRepo('A');
      repo.rows.addAll([
        StudyRecord(
          id: 'demo',
          synced: true,
          startedMs: clock.utc - 7200000,
          endedMs: clock.utc,
          segments: [const ActiveSegment(0, 7200000)],
        ),
      ]);
      final c = StudyController(clock, TestStore(), () => repo, ticking: false);
      c.identity('A', resolved: true);
      await c.settled;
      c.nowMs = clock.utc;
      int calls = 0;
      final view = ValueNotifier<int>(0);
      addTearDown(view.dispose);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const HomeStudyCard(),
                  const SizedBox(height: 16),
                  const HomeSchoolRankCard(),
                  const SizedBox(height: 16),
                  ValueListenableBuilder(
                    valueListenable: view,
                    builder: (_, v, _) => HomeCsatCard(key: ValueKey(v)),
                  ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: '/study',
            builder: (_, _) => const Scaffold(body: StudyPage()),
          ),
          GoRoute(
            path: '/lab/csat-mock',
            builder: (_, _) => const Text('analysis'),
          ),
          GoRoute(path: '/wrong-notes', builder: (_, _) => const Text('notes')),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (_) => Stream.value(const AuthStatus('A')),
            ),
            studyControllerProvider.overrideWith((_) => c),
            wrongNoteEnabledProvider.overrideWithValue(true),
            learningSummaryProvider.overrideWith(
              (_) async => LearningSummary(7200000, 66000000, 453600000),
            ),
            learningRpcProvider.overrideWithValue((n, p) async {
              expect(n, 'my_study_percentile');
              expect(p['p_period'], 'week');
              calls++;
              return percentile();
            }),
            schoolSelectionProvider.overrideWith(() => SelectedSchool(school)),
            schoolRankPageRepositoryProvider.overrideWithValue(
              SchoolRankPageRepository((n, p) async => rankPage(p)),
            ),
          ],
          child: frame(
            MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: theme,
              routerConfig: router,
            ),
          ),
        ),
      );
      await snap('empty');
      expect(find.text('2시간 0분'), findsOneWidget);
      expect(find.textContaining('최근 채점'), findsNothing);
      expect(find.text('상위 8%'), findsOneWidget);
      expect(find.text('1위'), findsOneWidget);
      final sample = sampleAttempt(sameExam: true);
      c.attempts = [
        ScoringAttempt.fromJson({...sample.toJson(), 'subject': '경제'}),
      ];
      view.value++;
      await snap('record');
      expect(find.textContaining('최근 채점'), findsOneWidget);
      for (final label in ['성적 분석 ›', '오답노트']) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
        expect(
          find.text(label == '오답노트' ? 'notes' : 'analysis'),
          findsOneWidget,
        );
        router.pop();
        await t.pumpAndSettle();
      }
      expect(calls, 1);
      await t.tap(find.text('채점하기'));
      await t.pump();
      expect(c.mockSelected, true);
      c.selectMock(false);
      await snap('study');
      expect(find.text('상위 8%'), findsOneWidget);
    });
  }
}

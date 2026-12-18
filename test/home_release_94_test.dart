import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/home/presentation/home_components.dart';
import 'package:legendstudy_app/features/learning/learning_repository.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/domain/study_models.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';

import 'app82_post_rc_ux_test.dart' show app, screen, percentile;
import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_view.dart';
import 'package:legendstudy_app/features/personal/personal_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';

import 'badge_native_test.dart' as demo;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const render = bool.fromEnvironment('HOME_RENDER');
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
  for (final count in [0, 1, 2, 3, 5, 6]) {
    testWidgets('Home metrics and $count earned badges', (t) async {
      final width = count == 6 ? 320 : 440;
      screen(t, width: width.toDouble(), height: 410);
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
          await File('build/home94-$name.png')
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
      final clock = TestClock()..advance(3 * 86400000 + 14400000);
      final repo = TestRepo('A');
      if (count > 0) {
        repo.rows.add(
          StudyRecord(
            id: 'demo',
            synced: true,
            startedMs: clock.utc - 60000,
            endedMs: clock.utc,
            segments: [const ActiveSegment(0, 60000)],
          ),
        );
      }
      final c = StudyController(clock, TestStore(), () => repo, ticking: false)
        ..identity('A', resolved: true);
      await c.settled;
      c.nowMs = clock.utc;
      final badges = BadgeController('A', demo.FakeBadgeApi(), released: true)
        ..feed = BadgeFeed(
          enabled: true,
          policyStatus: 'APPROVED',
          items: demo.fixture().earned.take(count).toList(),
        );
      final name = count == 6 ? '아주긴닉네임의학생입니다' : '궁극의리뷰어';
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  HomeGreeting(
                    notificationEntry: IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.notifications_outlined),
                    ),
                    editEntry: IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.tune),
                    ),
                  ),
                  const HomeStudyCard(),
                ],
              ),
            ),
          ),
          for (final path in ['/study', '/badges'])
            GoRoute(path: path, builder: (_, _) => Text(path)),
        ],
      );
      addTearDown(router.dispose);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (_) => Stream.value(const AuthStatus('A')),
            ),
            currentProfileProvider.overrideWith(
              (_) async => UserProfile(id: 'A', displayName: name),
            ),
            studyControllerProvider.overrideWith((_) => c),
            learningRpcProvider.overrideWithValue((n, p) async => percentile()),
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith((_) => badges),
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
      await snap('$count');
      expect(find.text(count == 0 ? '0분' : '1분'), findsOneWidget);
      expect(find.text('개인 공부 순위'), findsOneWidget);
      expect(find.text('배지 보기'), findsNothing);
      if (render && count < 6) {
        expect(find.byType(BadgeView), findsNWidgets(count.clamp(0, 3)));
      }
      await t.tap(find.byTooltip('나의 배지'));
      await t.pumpAndSettle();
      expect(find.text('/badges'), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
      await t.tap(find.text('학습으로 이동'));
      await t.pumpAndSettle();
      expect(find.text('/study'), findsOneWidget);
    });
  }
}

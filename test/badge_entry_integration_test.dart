import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/app/legendstudy_app.dart';
import 'package:legendstudy_app/app/router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/content/content_providers.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/home/customization/home_editor.dart';
import 'package:legendstudy_app/features/notifications/presentation/notifications_page.dart';

import 'day5_shell_test.dart' show ShellContent;
import 'badge_native_test.dart' show FakeBadgeApi, fixture;
import 'support/onboarding_override.dart';

import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/presentation/study_page.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

const frame = Key('entry-capture');
void main() {
  final render = const String.fromEnvironment('BADGE_ENTRY_RENDER_DIR');
  setUpAll(() async {
    for (final channel in [
      'com.llfbandit.app_links/events',
      'com.llfbandit.app_links/messages',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
    }
    if (render.isNotEmpty) {
      await (FontLoader(
        'Roboto',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'Ahem',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'Pretendard',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    }
  });
  Future<void> capture(WidgetTester t, String name) async {
    if (render.isEmpty) return;
    final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(frame));
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(render).create(recursive: true);
      await File('$render/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final (width, scale) in [(390.0, 1.0), (320.0, 2.0)]) {
    testWidgets(
      'actual router header direct badge and theme restore $width $scale',
      (t) async {
        t.view.physicalSize = Size(width, 900);
        t.view.devicePixelRatio = 1;
        t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
        addTearDown(t.view.resetPadding);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final api = FakeBadgeApi()..result = fixture(celebration: true);
        final badges = BadgeController('review', api, released: true);
        await badges.refresh();
        final container = ProviderContainer(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(const AuthStatus('review')),
            ),
            contentRepositoryProvider.overrideWithValue(ShellContent()),
            onboardedProfileOverride,
            badgesReleaseProvider.overrideWithValue(true),
            badgeControllerProvider.overrideWith((ref) => badges),
          ],
        );
        addTearDown(container.dispose);
        await t.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: frame,
              child: render.isEmpty
                  ? const LegendStudyApp()
                  : MaterialApp.router(
                      theme: AppTheme.light.copyWith(
                        chipTheme: AppTheme.light.chipTheme.copyWith(
                          labelStyle: AppTheme.light.chipTheme.labelStyle
                              ?.copyWith(fontFamily: 'Pretendard'),
                        ),
                      ),
                      routerConfig: container.read(routerProvider),
                      debugShowCheckedModeBanner: false,
                    ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final badge = find.byType(BadgeHeaderIcon);
        expect(badge, findsOneWidget);
        final bell = t.getRect(find.byTooltip('알림'));
        final medal = t.getRect(badge);
        final edit = t.getRect(find.byTooltip('홈 편집'));
        expect(bell.right, lessThanOrEqualTo(medal.left));
        expect(medal.right, lessThanOrEqualTo(edit.left));
        expect(bell.center.dy, medal.center.dy);
        expect(api.requests, 1);
        expect(t.takeException(), isNull);
        await capture(t, 'home-header-${width.toInt()}');
        final previous = SystemChrome.latestStyle;
        await t.tap(badge);
        await t.pumpAndSettle();
        expect(
          container
              .read(routerProvider)
              .routerDelegate
              .currentConfiguration
              .last
              .matchedLocation,
          '/badges',
        );
        expect(find.byType(BadgeExperiencePage), findsOneWidget);
        expect(
          Theme.of(t.element(find.byType(BadgeCollectionPage))).brightness,
          Brightness.dark,
        );
        expect(api.acks, 0);
        expect(api.requests, 1);
        await capture(t, 'dark-direct-${width.toInt()}');
        await t.tap(find.byType(BackButton).first);
        await t.pumpAndSettle();
        expect(
          container
              .read(routerProvider)
              .routerDelegate
              .currentConfiguration
              .last
              .matchedLocation,
          '/home',
        );
        expect(
          Theme.of(t.element(find.byType(BadgeHeaderIcon))).brightness,
          Brightness.light,
        );
        expect(SystemChrome.latestStyle, previous);
        expect(badges.feed!.celebrations, isNotEmpty);
        await capture(t, 'home-restored-${width.toInt()}');
        await t.tap(find.byTooltip('홈 편집'));
        await t.pumpAndSettle();
        expect(find.byType(HomeEditor), findsOneWidget);
        container.read(routerProvider).pop();
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('알림'));
        await t.pumpAndSettle();
        expect(find.byType(NotificationsPage), findsOneWidget);
        expect(api.acks, 0);
        expect(api.requests, 1);
        container.read(routerProvider).go('/my/badges');
        await t.pumpAndSettle();
        expect(
          container
              .read(routerProvider)
              .routerDelegate
              .currentConfiguration
              .last
              .matchedLocation,
          '/badges',
        );
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('study finish remains durable with badge lookup failure', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final clock = TestClock(), store = TestStore(), repo = TestRepo('review');
    final study = StudyController(clock, store, () => repo, ticking: false);
    study.identity(null, resolved: true);
    await study.settled;
    final api = FakeBadgeApi()..fail = true;
    final badges = BadgeController('review', api, released: true);
    await badges.refresh();
    expect(badges.failed, true);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          studyControllerProvider.overrideWith((ref) => study),
          badgeControllerProvider.overrideWith((ref) => badges),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const RepaintBoundary(
            key: frame,
            child: Scaffold(body: SafeArea(child: StudyPage())),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('공부 시작'));
    await t.pumpAndSettle();
    clock.advance(600000);
    await study.tick();
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('종료'));
    await t.tap(find.text('종료'));
    await t.pumpAndSettle();
    expect(study.records.length, 1);
    expect(store.value['owners'], isNotEmpty);
    expect(badges.failed, true);
    expect(t.takeException(), isNull);
    await capture(t, 'study-finished');
    await t.pumpWidget(const SizedBox());
  });
}

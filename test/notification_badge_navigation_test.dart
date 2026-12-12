import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/notices/notices.dart';
import 'package:legendstudy_app/features/notifications/application/notification_center_controller.dart';
import 'package:legendstudy_app/features/notifications/data/notification_repository.dart';
import 'package:legendstudy_app/features/notifications/presentation/notifications_page.dart';

import 'badge_native_test.dart' show FakeBadgeApi, fixture;
import 'integrated_notification_center_test.dart'
    show Services, Private, notice, personal;

void main() {
  Future<
    ({
      ProviderContainer c,
      BadgeController badges,
      FakeBadgeApi api,
      GoRouter router,
      GlobalKey boundary,
    })
  >
  setup(WidgetTester t, Services s, Private p) async {
    final api = FakeBadgeApi()..result = fixture(celebration: true);
    final badges = BadgeController('A', api, released: true);
    await badges.refresh();
    final c = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AuthStatus('A')),
        ),
        noticeApiProvider.overrideWithValue(s),
        notificationRepositoryProvider.overrideWithValue(p),
        badgesReleaseProvider.overrideWithValue(true),
        badgeControllerProvider.overrideWith((ref) => badges),
      ],
    );
    c.listen(notificationCenterProvider, (_, _) {});
    final boundary = GlobalKey();
    final router = GoRouter(
      initialLocation: '/notifications',
      routes: [
        GoRoute(
          path: '/notifications',
          builder: (_, _) => Scaffold(
            appBar: AppBar(title: const Text('알림')),
            body: const NotificationsPage(),
          ),
        ),
        GoRoute(
          path: '/badges',
          builder: (_, _) => const BadgeExperiencePage(),
        ),
      ],
    );
    addTearDown(c.dispose);
    addTearDown(router.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp.router(
          theme: AppTheme.light.copyWith(
            textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Pretendard'),
          ),
          routerConfig: router,
          builder: (_, child) => RepaintBoundary(key: boundary, child: child!),
        ),
      ),
    );
    await t.pumpAndSettle();
    return (c: c, badges: badges, api: api, router: router, boundary: boundary);
  }

  testWidgets(
    'Personal read/all-read preserve independent shared celebration state',
    (t) async {
      final p = Private([personal('배지')]);
      final x = await setup(t, Services(), p);
      await x.c.read(notificationCenterProvider.notifier).markAllPersonalRead();
      await t.pumpAndSettle();
      expect(p.allMarks, 1);
      expect(x.api.acks, 0);
      expect(x.badges.feed!.celebrations.single.id, 'celebration-1');
      await t.tap(find.text('나의 소식 배지'));
      await t.pumpAndSettle();
      expect(
        GoRouterState.of(t.element(find.byType(BadgeExperiencePage))).uri.path,
        '/badges',
      );
      expect(find.byType(BadgeCollectionPage), findsOneWidget);
      expect(identical(x.c.read(badgeControllerProvider), x.badges), isTrue);
      // Navigation/read is not the explicit celebration confirmation.
      expect(x.api.acks, 0);
      expect(x.badges.feed!.celebrations, hasLength(1));
      expect(x.api.requests, 1);
      expect(x.router.canPop(), isTrue);
      x.router.pop();
      await t.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsOneWidget);
      expect(
        x.c.read(notificationCenterProvider).personal.items.single.isRead,
        isTrue,
      );
    },
  );

  testWidgets('Failed notification read does not acknowledge celebration', (
    t,
  ) async {
    final p = Private([personal('배지')])..owned = false;
    final x = await setup(t, Services(), p);
    final ok = await x.c
        .read(notificationCenterProvider.notifier)
        .markPersonalRead(p.rows.single.id);
    await t.pumpAndSettle();
    expect(ok, isFalse);
    expect(
      x.c.read(notificationCenterProvider).personal.items.single.isRead,
      isFalse,
    );
    expect(x.api.acks, 0);
    expect(x.badges.feed!.celebrations, hasLength(1));
  });

  testWidgets('Notice failure retries only notices and retains personal rows', (
    t,
  ) async {
    final s = Services([notice('복구')])..error = StateError('offline');
    final p = Private([personal('보존')]);
    await setup(t, s, p);
    expect(find.text('나의 소식 보존'), findsOneWidget);
    s.error = null;
    await t.tap(find.text('서비스 소식 다시 시도'));
    await t.pumpAndSettle();
    expect(s.calls, 2);
    expect(p.calls, 1);
    expect(find.text('서비스 복구'), findsOneWidget);
  });

  if (const bool.fromEnvironment('CENTER_RENDER')) {
    testWidgets('UI16–21 actual Flutter fixtures', (t) async {
      await (FontLoader(
        'Pretendard',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      // The production badge theme uses the platform's default family. Load
      // its Korean fallback in the test engine (which otherwise uses Ahem).
      await (FontLoader(
        'Roboto',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final s = Services([notice('업데이트', pinned: true), notice('새 학습자료')]);
      final p = Private([personal('배지 획득')]);
      final x = await setup(t, s, p);
      Future<void> snap(String name) async {
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.runAsync(() async {
          final image =
              await (x.boundary.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File(
            '/private/tmp/activation-notification-renders-20261202/$name.png',
          );
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await snap('UI16-center-all');
      await t.tap(find.byKey(const ValueKey('filter-service')));
      await snap('UI17-service');
      await t.tap(find.byKey(const ValueKey('filter-personal')));
      await snap('UI18-personal');
      await t.tap(find.text('나의 소식 배지 획득'));
      await snap('UI19-badge-destination');
      x.router.go('/notifications');
      await t.pumpAndSettle();
      p.error = StateError('network');
      await x.c.read(notificationCenterProvider.notifier).loadPersonal();
      await snap('UI20-partial-cache');
      p.error = null;
      p.rows = [];
      s.rows = [];
      await x.c.read(notificationCenterProvider.notifier).refresh();
      await snap('UI21-empty');
    });
  }
}

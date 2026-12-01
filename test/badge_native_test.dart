import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/badges/badge_catalog.dart';
import 'package:legendstudy_app/features/badges/badge_data.dart';
import 'package:legendstudy_app/features/badges/badge_pages.dart';
import 'package:legendstudy_app/features/badges/badge_view.dart';
import 'package:legendstudy_app/features/study/application/study_controller.dart';
import 'package:legendstudy_app/features/study/study_providers.dart';

import 'study_core_test.dart' show TestClock, TestStore, TestRepo;

Map<String, dynamic> row(
  String id, {
  String state = 'locked',
  double? progress = .25,
}) {
  final b = badgeReviewCatalog.firstWhere((b) => b.id == id);
  return {
    'badge_key': id,
    'metric_unit': b.category == BadgeCategory.streak
        ? 'days'
        : b.category == BadgeCategory.essay || id == 'start_first'
        ? 'count'
        : 'seconds',
    'title': b.name,
    'condition': b.condition,
    'state': b.isHold ? 'hold' : state,
    'threshold': 360000,
    'value': 90000,
    'progress': b.isHold ? null : progress,
    'award_id': state == 'earned' ? 'award-$id' : null,
    'achieved_at': state == 'earned' ? '2026-11-30T16:00:00Z' : null,
    'awarded_at': state == 'earned' ? '2026-12-01T01:00:00Z' : null,
    'source': 'live',
  };
}

BadgeFeed fixture({bool celebration = false}) => BadgeFeed.fromJson({
  'version': 'badge-v1',
  'enabled': true,
  'policy_status': 'APPROVED',
  'as_of': '2026-12-01T02:00:00Z',
  'items': [
    for (final b in badgeReviewCatalog)
      row(
        b.id,
        state: ['start_first', 'total_100'].contains(b.id)
            ? 'earned'
            : 'progress',
      ),
  ],
  'pending_celebrations': celebration
      ? [
          {
            'id': 'celebration-1',
            'badge_keys': ['start_first', 'total_100'],
            'source': 'backfill',
          },
        ]
      : <Map<String, dynamic>>[],
});

class FakeBadgeApi implements BadgeApi {
  int requests = 0, acks = 0;
  bool fail = false, ackFail = false;
  Completer<BadgeFeed>? pending;
  BadgeFeed result = fixture();
  @override
  Future<BadgeFeed> fetch() async {
    requests++;
    if (fail) throw StateError('network');
    return pending?.future ?? result;
  }

  @override
  Future<bool> acknowledge(String id) async {
    acks++;
    return !ackFail;
  }
}

void main() {
  test('actual isolated SQL projection matches Native contract', () {
    final feed = BadgeFeed.fromJson(
      jsonDecode(
        File('test/support/badge_backend_isolated_fixture.json')
            .readAsStringSync(),
      ),
    );
    expect(feed.enabled, true);
    expect(feed.items.length, 25);
    expect(feed.eligible.length, 24);
    expect(feed.earned, isNotEmpty);
    expect(feed.items.any((b) => b.revoked), true);
    expect(
      feed.items.singleWhere((b) => b.definition.id == 'total_100').threshold,
      360000,
    );
    expect(
      feed.items.singleWhere((b) => b.definition.id == 'total_100').metricUnit,
      'seconds',
    );
  });
  test('server-disabled and pending policy never expose fake progress', () {
    for (final enabled in [false, true]) {
      expect(
        BadgeFeed.fromJson({
          'version': 'badge-v1',
          'enabled': enabled,
          'policy_status': 'POLICY_APPROVAL_PENDING',
          'items': [row('total_100')],
          'pending_celebrations': <Map<String, dynamic>>[],
        }).items,
        isEmpty,
      );
    }
  });
  test('malformed response remains failure, HOLD excluded and prior award survives lowered progress', () {
    expect(
      () => BadgeFeed.fromJson({'items': <Map<String, dynamic>>[]}),
      throwsFormatException,
    );
    final feed = fixture();
    expect(feed.eligible.length, 24);
    expect(feed.earned.length, 2);
    final earned = UserBadge.fromJson(
      row('total_100', state: 'earned', progress: 0),
    );
    expect(earned.earned, true);
    expect(badgeVisualState(earned), BadgeVisualState.earned);
    expect(
      UserBadge.fromJson(row('essay_growth', state: 'earned', progress: 1))
          .hold,
      true,
    );
  });
  test(
    'controller dedupes request, preserves cache on failure and recovers',
    () async {
      final api = FakeBadgeApi()..pending = Completer();
      final c = BadgeController('a', api, released: true);
      final a = c.refresh(), b = c.refresh();
      expect(api.requests, 1);
      api.pending!.complete(fixture());
      await Future.wait([a, b]);
      expect(c.feed!.eligible.length, 24);
      api.pending = null;
      api.fail = true;
      await c.refresh();
      expect(c.cached, true);
      api.fail = false;
      await c.refresh();
      expect(c.failed, false);
      c.dispose();
    },
  );
  test('no request when signed out, unreleased, or disposed', () async {
    final api = FakeBadgeApi();
    for (final c in [
      BadgeController(null, api, released: true),
      BadgeController('a', api, released: false),
    ]) {
      await c.refresh();
      c.dispose();
    }
    final disposed = BadgeController('a', api, released: true)..dispose();
    await disposed.refresh();
    expect(api.requests, 0);
  });
  test(
    'late response cannot notify disposed previous account controller',
    () async {
      final api = FakeBadgeApi()..pending = Completer();
      final old = BadgeController('a', api, released: true);
      var updates = 0;
      old.addListener(() => updates++);
      final pending = old.refresh();
      old.dispose();
      api.pending!.complete(fixture());
      await pending;
      expect(updates, 1);
      expect(old.feed, isNull);
    },
  );
  test('celebration acknowledgement failure retains summary and success removes it', () async {
    final api = FakeBadgeApi()..result = fixture(celebration: true);
    final c = BadgeController('a', api, released: true);
    await c.refresh();
    api.ackFail = true;
    expect(await c.acknowledge('celebration-1'), false);
    expect(c.feed!.celebrations.length, 1);
    api.ackFail = false;
    expect(await c.acknowledge('celebration-1'), true);
    expect(c.feed!.celebrations, isEmpty);
    c.dispose();
  });
  test(
    'stale refresh cannot restore a successfully acknowledged celebration',
    () async {
      final api = FakeBadgeApi()..result = fixture(celebration: true);
      final c = BadgeController('a', api, released: true);
      await c.refresh();
      api.pending = Completer<BadgeFeed>();
      final refresh = c.refresh();
      await c.acknowledge('celebration-1');
      api.pending!.complete(fixture(celebration: true));
      await refresh;
      expect(c.feed!.celebrations, isEmpty);
      c.dispose();
    },
  );
  test('account switch and logout dispose previous cache', () async {
    final auth = StreamController<AuthStatus>();
    final api = FakeBadgeApi();
    final study = StudyController(
      TestClock(),
      TestStore(),
      () => TestRepo('a'),
      ticking: false,
    );
    final c = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => auth.stream),
        badgesReleaseProvider.overrideWithValue(true),
        badgeApiProvider.overrideWithValue(api),
        studyControllerProvider.overrideWith((ref) => study),
      ],
    );
    final sub = c.listen(badgeControllerProvider, (_, _) {});
    auth.add(const AuthStatus('a'));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    final a = c.read(badgeControllerProvider);
    await a.refresh();
    expect(a.feed!.items, isNotEmpty);
    api.result = const BadgeFeed.disabled();
    auth.add(const AuthStatus('b'));
    await Future<void>.delayed(Duration.zero);
    final b = c.read(badgeControllerProvider);
    expect(identical(a, b), false);
    await b.refresh();
    expect(b.feed!.items, isEmpty);
    auth.add(const AuthStatus(null));
    await Future<void>.delayed(Duration.zero);
    expect(c.read(badgeControllerProvider).owner, isNull);
    sub.close();
    c.dispose();
    await auth.close();
  });
  Future<void> mount(
    WidgetTester t,
    Widget child,
    BadgeController controller, {
    bool release = true,
    double scale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    await t.pumpWidget(
      ProviderScope(
        key: ObjectKey(controller),
        overrides: [
          badgesReleaseProvider.overrideWithValue(release),
          badgeControllerProvider.overrideWith((ref) => controller),
        ],
        child: MaterialApp(
          theme: brightness == Brightness.light
              ? AppTheme.light.copyWith(
                  textTheme: AppTheme.light.textTheme.apply(
                    fontFamily: 'Pretendard',
                  ),
                  chipTheme: AppTheme.light.chipTheme.copyWith(
                    labelStyle: AppTheme.light.chipTheme.labelStyle?.copyWith(
                      fontFamily: 'Pretendard',
                    ),
                  ),
                )
              : ThemeData(brightness: brightness, fontFamily: 'Pretendard'),
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              appBar: AppBar(title: const Text('나의 배지')),
              body: child,
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  testWidgets('request timeout ends loading and late response is ignored', (
    t,
  ) async {
    final api = FakeBadgeApi()..pending = Completer<BadgeFeed>();
    final c = BadgeController('a', api, released: true);
    unawaited(c.refresh());
    expect(c.loading, true);
    await t.pump(const Duration(seconds: 9));
    expect(c.loading, false);
    expect(c.failed, true);
    api.pending!.complete(fixture());
    await t.pump();
    expect(c.feed, isNull);
    api.pending = null;
    await c.refresh();
    expect(c.failed, false);
    expect(c.feed!.enabled, true);
    c.dispose();
  });
  testWidgets('unreleased route and entries hide functionality', (t) async {
    final c = BadgeController('a', FakeBadgeApi(), released: false);
    await mount(t, const BadgeCollectionPage(), c, release: false);
    expect(find.text('배지 컬렉션을 준비하고 있어요.'), findsOneWidget);
    await mount(
      t,
      const Column(children: [MyBadgeEntry(), HomeBadgeSummary()]),
      BadgeController('a', FakeBadgeApi(), released: false),
      release: false,
    );
    expect(find.text('나의 배지'), findsOneWidget);
    expect(find.text('배지 보기'), findsNothing);
  });
  testWidgets(
    'collection counts HOLD separately and supports category and detail',
    (t) async {
      final c = BadgeController('a', FakeBadgeApi(), released: true)
        ..feed = fixture();
      await mount(t, const BadgeCollectionPage(), c);
      expect(find.text('획득 2 / 24'), findsOneWidget);
      expect(find.text('준비 중인 배지는 전체 획득 목표에서 제외돼요.'), findsOneWidget);
      await t.tap(find.text('논술').first);
      await t.pumpAndSettle();
      expect(find.text('논술 성장 기록'), findsOneWidget);
      await t.tap(find.text('첫 논술 도전'));
      await t.pumpAndSettle();
      expect(find.byType(BadgeDetail), findsOneWidget);
      expect(find.text('실제 첫 첨삭 completed'), findsOneWidget);
    },
  );
  testWidgets(
    'detail shows exact KST achievement and registration separately',
    (t) async {
      final b = UserBadge.fromJson(
        row('total_100', state: 'earned', progress: .05),
      );
      await mount(
        t,
        BadgeDetail(badge: b),
        BadgeController('a', FakeBadgeApi(), released: true),
      );
      expect(find.text('달성일 2026.12.01'), findsOneWidget);
      expect(find.text('배지 등록일 2026.12.01'), findsOneWidget);
      expect(find.text('획득 완료'), findsOneWidget);
    },
  );
  testWidgets('backfill is one summary, ACK failure not dismissed', (t) async {
    final api = FakeBadgeApi()..ackFail = true;
    final c = BadgeController('a', api, released: true)
      ..feed = fixture(celebration: true);
    await mount(t, const BadgeCollectionPage(), c);
    expect(find.text('이전 학습 기록으로 배지 2개를 인정받았어요.'), findsOneWidget);
    await t.tap(find.text('확인'));
    await t.pumpAndSettle();
    expect(find.text('확인 상태를 저장하지 못했어요. 다시 확인을 눌러 주세요.'), findsOneWidget);
  });
  testWidgets(
    'small screen large text collection dark and detail no overflow',
    (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await mount(
        t,
        const BadgeCollectionPage(),
        BadgeController('a', FakeBadgeApi(), released: true)..feed = fixture(),
        scale: 2,
        brightness: Brightness.dark,
      );
      await t.drag(find.byType(ListView), const Offset(0, -600));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await mount(
        t,
        BadgeDetail(badge: fixture().items.first),
        BadgeController('a', FakeBadgeApi(), released: true),
        scale: 2,
      );
    },
  );
  const render = bool.fromEnvironment('BADGE_UI_RENDER');
  if (render) {
    testWidgets('render actual Native collection detail and summary', (
      t,
    ) async {
      await (FontLoader(
        'Pretendard',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final screen in ['collection', 'detail', 'celebration', 'home']) {
        final key = GlobalKey();
        final c = BadgeController('a', FakeBadgeApi(), released: true)
          ..feed = fixture(celebration: screen == 'celebration');
        final child = switch (screen) {
          'detail' => BadgeDetail(
            badge: c.feed!.items.firstWhere(
              (b) => b.definition.id == 'total_100',
            ),
          ),
          'home' => const Padding(
            padding: EdgeInsets.all(16),
            child: HomeBadgeSummary(),
          ),
          _ => const BadgeCollectionPage(),
        };
        await mount(
          t,
          RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: AppTheme.light.scaffoldBackgroundColor,
              child: child,
            ),
          ),
          c,
        );
        Future<void> capture(String name) async {
          await t.runAsync(() async {
            final image =
                await (key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final dir = Directory('/private/tmp/activation-badge-ui-renders')
              ..createSync(recursive: true);
            File('${dir.path}/$name.png')
                .writeAsBytesSync(data!.buffer.asUint8List());
            image.dispose();
          });
        }

        if (screen == 'celebration') {
          expect(find.text('이전 학습 기록으로 배지 2개를 인정받았어요.'), findsOneWidget);
          expect(find.byType(BadgeCelebrationBanner), findsOneWidget);
          await capture(screen);
          await t.tap(find.text('확인'));
          await t.pumpAndSettle();
          expect(find.byType(BadgeCelebrationBanner), findsNothing);
          expect(c.feed!.celebrations, isEmpty);
          await capture('celebration-acknowledged');
        } else {
          await capture(screen);
        }
      }
    });
  }
}

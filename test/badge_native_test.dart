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
  final metric = b.category == BadgeCategory.streak
      ? 'days'
      : b.category == BadgeCategory.essay || id == 'start_first'
      ? 'count'
      : 'seconds';
  final goal = metric == 'count'
      ? 1.0
      : double.parse(b.value.replaceAll(',', '')) *
            (metric == 'seconds' ? 3600 : 1);
  final value = progress == null
      ? null
      : metric == 'count'
      ? (state == 'earned' ? 1.0 : 0.0)
      : metric == 'days'
      ? (goal * progress).floorToDouble()
      : goal * progress;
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
    'threshold': b.isHold ? null : goal,
    'value': b.isHold ? null : value,
    'progress': b.isHold || value == null ? null : value / goal,
    'award_id': state == 'earned' ? 'award-$id' : null,
    'achieved_at': state == 'earned' ? '2026-11-30T16:00:00Z' : null,
    'awarded_at': state == 'earned' ? '2026-12-01T01:00:00Z' : null,
    'source': 'live',
  };
}

// Normal scenario: 20 completed 5-hour days across a calendar month = 100h.
// November 1–13 and 24–30: current streak 7, historical max 13. No essay completion. Correction exceptions use row().
Map<String, dynamic> normalRow(BadgeDefinition b) {
  final base = row(b.id);
  final goal = base['threshold'] as double?;
  final value = b.id == 'start_first'
      ? 1.0
      : b.id == 'start_hour' ||
            b.category == BadgeCategory.total ||
            b.category == BadgeCategory.month
      ? 360000.0
      : b.category == BadgeCategory.day
      ? 18000.0
      : b.category == BadgeCategory.streak
      ? 7.0
      : 0.0;
  final earned = goal != null && value >= goal;
  return {
    ...base,
    'value': b.isHold ? null : value,
    'progress': goal == null ? null : (value / goal).clamp(0.0, 1.0),
    'state': b.isHold
        ? 'hold'
        : earned
        ? 'earned'
        : 'progress',
    'achieved_at': earned ? '2026-11-30T06:00:00Z' : null,
    'awarded_at': earned ? '2026-11-30T06:00:00Z' : null,
    'award_id': earned ? 'award-${b.id}' : null,
  };
}

BadgeFeed fixture({
  bool celebration = false,
  String celebrationSource = 'backfill',
  List<String> celebrationKeys = const ['start_first', 'total_100'],
}) => BadgeFeed.fromJson({
  'version': 'badge-v1',
  'enabled': true,
  'policy_status': 'APPROVED',
  'as_of': '2026-11-30T06:00:00Z',
  'items': [for (final b in badgeReviewCatalog) normalRow(b)],
  'pending_celebrations': celebration
      ? [
          {
            'id': 'celebration-1',
            'badge_keys': celebrationKeys,
            'source': celebrationSource,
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
    expect(feed.earned.length, 14);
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
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              devicePixelRatio: const bool.fromEnvironment('BADGE_UI_RENDER')
                  ? 2
                  : 1,
            ),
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
  testWidgets('home shows only three recent earned badges', (t) async {
    final c = BadgeController('a', FakeBadgeApi(), released: true)
      ..feed = fixture();
    await mount(t, const HomeBadgeSummary(), c);
    expect(find.byType(BadgeView), findsNWidgets(3));
    expect(t.widget<BadgeView>(find.byType(BadgeView).first).size, 24);
    expect(find.textContaining('최근 획득'), findsNothing);
    expect(find.text('배지 보기'), findsNothing);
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
      expect(find.text('획득 14 / 24 · 58%'), findsOneWidget);
      expect(find.text('준비 중인 배지는 전체 획득 목표에서 제외돼요.'), findsNothing);
      await t.scrollUntilVisible(
        find.text('첫 논술 도전'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(find.text('첫 논술 도전'));
      await t.pumpAndSettle();
      await t.tap(find.text('첫 논술 도전'));
      await t.pumpAndSettle();
      expect(find.byType(BadgeDetail), findsOneWidget);
      expect(find.text('첫 논술 첨삭 완료'), findsWidgets);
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
  test('responsive grid has three mobile and four/six tablet columns', () {
    expect(badgeGridColumns(358, 1), 3);
    expect(badgeGridColumns(288, 1), 2);
    expect(badgeGridColumns(358, 1.5), 2);
    expect(badgeGridColumns(358, 2), 1);
    expect(badgeGridColumns(700, 1), 4);
    expect(badgeGridColumns(1100, 1), 6);
  });
  test(
    'next goal only comes from actual same category with higher threshold',
    () {
      final a = UserBadge.fromJson({...row('total_100'), 'threshold': 360000});
      final next = UserBadge.fromJson({
        ...row('total_300'),
        'threshold': 1080000,
      });
      final top = UserBadge.fromJson({
        ...row('total_1000'),
        'threshold': 3600000,
      });
      final other = UserBadge.fromJson({...row('day_1'), 'threshold': 500000});
      expect(nextBadgeGoal(a, [a, next, top, other]), next);
      expect(nextBadgeGoal(top, [a, next, top]), null);
      expect(nextBadgeGoal(a, [other]), null);
    },
  );
  testWidgets(
    'dedicated page and detail force dark without changing parent theme',
    (t) async {
      final c = BadgeController('a', FakeBadgeApi(), released: true)
        ..feed = fixture();
      await mount(
        t,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BadgeExperiencePage(),
              ),
            ),
            child: const Text('open'),
          ),
        ),
        c,
      );
      expect(
        Theme.of(t.element(find.text('open'))).brightness,
        Brightness.light,
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.byType(BadgeCollectionPage))).brightness,
        Brightness.dark,
      );
      expect(find.byType(AnnotatedRegion<SystemUiOverlayStyle>), findsWidgets);
      await t.tap(find.byTooltip('Back'));
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.text('open'))).brightness,
        Brightness.light,
      );
    },
  );
  testWidgets(
    'header new dot survives view and failed ACK then clears on confirmed ACK',
    (t) async {
      final api = FakeBadgeApi()..ackFail = true;
      final c = BadgeController('a', api, released: true)
        ..feed = fixture(celebration: true);
      await mount(
        t,
        Column(
          children: const [
            BadgeHeaderIcon(),
            Expanded(child: BadgeCollectionPage()),
          ],
        ),
        c,
      );
      expect(find.byKey(const ValueKey('badge-new-dot')), findsOneWidget);
      expect(api.acks, 0);
      await t.tap(find.text('확인'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('badge-new-dot')), findsOneWidget);
      api.ackFail = false;
      await t.tap(find.text('확인'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('badge-new-dot')), findsNothing);
    },
  );
  testWidgets(
    'MY summary shows only acquired badges and keeps HOLD out of denominator',
    (t) async {
      final c = BadgeController('a', FakeBadgeApi(), released: true)
        ..feed = fixture();
      await mount(t, const MyBadgeEntry(), c);
      expect(find.text('획득 14 / 24'), findsOneWidget);
      for (final view in t.widgetList<BadgeView>(find.byType(BadgeView))) {
        expect(view.lightSurface, isTrue);
      }
      expect(find.byType(BadgeView), findsNWidgets(4));
      for (final view in t.widgetList<BadgeView>(find.byType(BadgeView))) {
        expect(view.state, BadgeVisualState.earned);
      }
    },
  );
  testWidgets(
    'missing server and network failure remain distinct from disabled gate',
    (t) async {
      final missing = BadgeController('a', null, released: true);
      await missing.refresh();
      await mount(t, const BadgeCollectionPage(), missing);
      expect(find.text('배지 서비스를 아직 사용할 수 없어요.'), findsOneWidget);
      final network = BadgeController(
        'b',
        FakeBadgeApi()..fail = true,
        released: true,
      );
      await network.refresh();
      await mount(t, const BadgeCollectionPage(), network);
      expect(find.text('배지를 불러오지 못했어요.'), findsOneWidget);
      expect(find.text('배지 컬렉션을 준비하고 있어요.'), findsNothing);
    },
  );
  test('normal cumulative fixture and exception fixtures remain distinct', () {
    final f = fixture();
    final cumulative = f.items.where(
      (b) =>
          b.definition.category == BadgeCategory.total ||
          b.definition.id == 'start_hour',
    );
    for (final b in cumulative) {
      expect(b.value, 360000);
      expect(b.earned, b.threshold! <= 360000);
      expect(b.progress, (360000 / b.threshold!).clamp(0, 1));
    }
    expect(f.earned.length, 14);
    expect(f.eligible.length, 24);
    final corrected = UserBadge.fromJson(
      row('total_100', state: 'earned', progress: .05),
    );
    expect(corrected.earned, true);
    expect(corrected.progress, .05);
    final revoked = UserBadge.fromJson(
      row('total_100', state: 'revoked', progress: 1),
    );
    expect(revoked.earned, false);
    expect(badgeVisualState(revoked), BadgeVisualState.locked);
  });
  testWidgets(
    'student collection has no HOLD or repeated status text but accessible state',
    (t) async {
      final c = BadgeController('a', FakeBadgeApi(), released: true)
        ..feed = fixture();
      await mount(t, const BadgeCollectionPage(), c);
      expect(find.text('획득 완료'), findsNothing);
      expect(find.text('미획득'), findsNothing);
      expect(find.text('첫 공부 완료'), findsOneWidget);
      final semantics = t.ensureSemantics();
      expect(find.bySemanticsLabel(RegExp('첫걸음.*획득')), findsWidgets);
      await t.scrollUntilVisible(
        find.text('첫 논술 도전'),
        500,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('논술 성장 기록'), findsNothing);
      semantics.dispose();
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
        'Roboto',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final screen in [
        'all25',
        'active24-states',
        'collection',
        'detail',
        'locked-detail',
        'celebration',
        'single-live',
        'multiple-live',
        'home',
        'my',
        'tablet',
        'tablet-wide',
        'collection-full',
        'small',
      ]) {
        t.view.physicalSize = screen == 'active24-states'
            ? const Size(1000, 2400)
            : screen == 'all25'
            ? const Size(1000, 2200)
            : screen == 'collection-full'
            ? const Size(390, 4400)
            : screen == 'tablet-wide'
            ? const Size(1280, 1200)
            : screen == 'tablet'
            ? const Size(1024, 1200)
            : screen == 'small'
            ? const Size(320, 720)
            : const Size(390, 844);
        final key = GlobalKey();
        final c = BadgeController('a', FakeBadgeApi(), released: true)
          ..feed = fixture(
            celebration: screen == 'celebration' || screen.endsWith('-live'),
            celebrationSource: screen.endsWith('-live') ? 'live' : 'backfill',
            celebrationKeys: screen == 'single-live'
                ? ['start_first']
                : ['start_first', 'total_100'],
          );
        final child = switch (screen) {
          'active24-states' => ColoredBox(
            color: const Color(0xFF141619),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Wrap(
                spacing: 16,
                runSpacing: 20,
                children: [
                  for (final b in badgeReviewCatalog.where((b) => !b.isHold))
                    SizedBox(
                      width: 304,
                      height: 270,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              BadgeView(
                                badge: b,
                                state: BadgeVisualState.earned,
                                size: 140,
                              ),
                              BadgeView(
                                badge: b,
                                state: BadgeVisualState.locked,
                                size: 140,
                              ),
                            ],
                          ),
                          Text(
                            b.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            b.id,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          const Text(
                            '획득 / 미획득 · 합성 검수',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          'all25' => ColoredBox(
            color: const Color(0xFF141619),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Wrap(
                spacing: 16,
                runSpacing: 24,
                children: [
                  for (final b in badgeReviewCatalog)
                    SizedBox(
                      width: 174,
                      child: Column(
                        children: [
                          BadgeView(
                            badge: b,
                            state: b.isHold
                                ? BadgeVisualState.hold
                                : BadgeVisualState.earned,
                            size: 150,
                          ),
                          Text(
                            '${b.number}. ${b.name}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          Text(
                            '${b.id} · ${b.grade.name}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          'detail' || 'locked-detail' => BadgeDetail(
            peers: c.feed!.items,
            badge: c.feed!.items.firstWhere(
              (b) =>
                  b.definition.id ==
                  (screen == 'detail' ? 'total_100' : 'total_300'),
            ),
          ),
          'my' => const Padding(
            padding: EdgeInsets.all(16),
            child: MyBadgeEntry(),
          ),
          'home' => const Padding(
            padding: EdgeInsets.all(16),
            child: HomeBadgeSummary(),
          ),
          _ => const BadgeExperiencePage(),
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
            final dir = Directory(
              const String.fromEnvironment(
                'BADGE_UI_RENDER_DIR',
                defaultValue: '/private/tmp/activation-badge-ui-renders-v3',
              ),
            )..createSync(recursive: true);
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
          if (screen.endsWith('-live')) {
            final count = screen == 'single-live' ? 1 : 2;
            expect(find.text('새 배지 $count개를 획득했어요!'), findsOneWidget);
            expect(find.byType(BadgeCelebrationBanner), findsOneWidget);
            expect(
              t
                  .widgetList<BadgeView>(
                    find.descendant(
                      of: find.byType(BadgeCelebrationBanner),
                      matching: find.byType(BadgeView),
                    ),
                  )
                  .length,
              count,
            );
          }
          await capture(screen);
        }
      }
    });
  }
}

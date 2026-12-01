import 'dart:async';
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
import 'package:legendstudy_app/features/notices/notices.dart';
import 'package:legendstudy_app/features/notifications/application/notification_center_controller.dart';
import 'package:legendstudy_app/features/notifications/data/notification_repository.dart';
import 'package:legendstudy_app/features/notifications/domain/notification_models.dart';
import 'package:legendstudy_app/features/notifications/presentation/notifications_page.dart';

Notice notice(
  String id, {
  bool pinned = false,
  bool read = false,
  String category = 'update',
}) => Notice.fromJson({
  'notice_id': id,
  'title': '서비스 $id',
  'content': '## 새 학습자료 안내\n공식 기출 자료를 더 쉽게 확인할 수 있어요. [자료 보기](/materials)',
  'category': category,
  'is_pinned': pinned,
  'is_read': read,
  'updated_at': '2026-12-01T01:00:00Z',
  'published_at': '2026-12-01T01:00:00Z',
});
NoticeFeed notices(List<Notice> items, {int? total}) => NoticeFeed.fromJson({
  'items': items
      .map(
        (n) => {
          'notice_id': n.id,
          'title': n.title,
          'content': n.content,
          'category': n.category,
          'is_pinned': n.pinned,
          'is_read': n.read,
          'updated_at': n.updatedAt,
          'published_at': n.publishedAt,
        },
      )
      .toList(),
  'total': total ?? items.length,
  'unread': items.where((n) => !n.read).length,
});
UserNotification personal(
  String id, {
  String type = 'badge_earned',
  String target = 'badge',
  bool read = false,
}) => UserNotification(
  id: id,
  type: type,
  title: '나의 소식 $id',
  body: '학습 기록이 반영되었습니다.',
  target: NotificationTarget.fromServer(target),
  targetId: null,
  createdAt: DateTime.utc(2026, 12, 1, 3),
  isRead: read,
);
NotificationFeed personals(List<UserNotification> items) => NotificationFeed(
  items: items,
  unread: items.where((n) => !n.isRead).length,
  limit: 50,
  offset: 0,
);

class Services implements NoticeApi {
  Services([this.rows = const []]);
  List<Notice> rows;
  int calls = 0, marks = 0;
  Object? error;
  Future<NoticeFeed> Function(int)? response;
  @override
  Future<NoticeFeed> list(int offset) async {
    calls++;
    if (error != null) throw error!;
    if (response != null) return response!(offset);
    return notices(rows.skip(offset).take(20).toList(), total: rows.length);
  }

  @override
  Future<Notice?> detail(String id) async =>
      rows.where((n) => n.id == id).firstOrNull;
  @override
  Future<bool> markRead(Notice n) async {
    marks++;
    return true;
  }
}

class Private implements NotificationApi {
  Private([this.rows = const []]);
  List<UserNotification> rows;
  int calls = 0, marks = 0, allMarks = 0;
  Object? error;
  bool owned = true;
  Future<NotificationFeed> Function(int)? response;
  Future<void> Function()? allAction;
  @override
  Future<NotificationFeed> list({
    int limit = 50,
    int offset = 0,
    bool unreadOnly = false,
  }) async {
    calls++;
    if (error != null) throw error!;
    if (response != null) return response!(offset);
    return personals(rows.skip(offset).take(limit).toList());
  }

  @override
  Future<int> unreadCount() async => rows.where((n) => !n.isRead).length;
  @override
  Future<bool> markRead(String id) async {
    marks++;
    if (owned) {
      rows = [for (final n in rows) n.id == id ? n.copyWith(isRead: true) : n];
    }
    return owned;
  }

  @override
  Future<void> markAllRead() async {
    allMarks++;
    rows = [for (final n in rows) n.copyWith(isRead: true)];
    await allAction?.call();
  }
}

ProviderContainer container(Services s, Private p, {Stream<AuthStatus>? auth}) {
  final c = ProviderContainer(
    overrides: [
      authStateProvider.overrideWith(
        (ref) => auth ?? Stream.value(const AuthStatus('A')),
      ),
      noticeApiProvider.overrideWithValue(s),
      notificationRepositoryProvider.overrideWithValue(p),
    ],
  );
  c.listen(notificationCenterProvider, (_, _) {});
  addTearDown(c.dispose);
  return c;
}

Future<void> ready(ProviderContainer c) async {
  for (var i = 0; i < 100; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final s = c.read(notificationCenterProvider);
    if (!s.authPending && !s.notices.loading && !s.personal.loading) return;
  }
  throw StateError('center did not settle');
}

Future<ProviderContainer> mount(
  WidgetTester t,
  Services s,
  Private p, {
  double scale = 1,
  Stream<AuthStatus>? auth,
}) async {
  final c = container(s, p, auth: auth);
  final router = GoRouter(
    initialLocation: '/notifications',
    routes: [
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const Scaffold(body: NotificationsPage()),
      ),
      GoRoute(
        path: '/notices',
        builder: (_, _) => const Scaffold(body: Text('공지 보관함')),
      ),
      GoRoute(
        path: '/notices/:id',
        builder: (_, state) =>
            Scaffold(body: Text('공지 상세 ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/my/badges',
        builder: (_, _) => const Scaffold(body: Text('배지 컬렉션 준비 중')),
      ),
      GoRoute(
        path: '/lab',
        builder: (_, _) => const Scaffold(body: Text('논술 LAB')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return c;
}

void main() {
  test(
    'Independent source failures, cached content, retry and offsets',
    () async {
      final s = Services([notice('n')]);
      final p = Private([personal('p')]);
      final c = container(s, p);
      await ready(c);
      final ctrl = c.read(notificationCenterProvider.notifier);
      s.error = StateError('offline');
      await ctrl.loadNotices();
      expect(c.read(notificationCenterProvider).notices.cached, true);
      expect(c.read(notificationCenterProvider).notices.items.single.id, 'n');
      expect(p.calls, 1);
      s.error = null;
      await ctrl.loadNotices();
      expect(c.read(notificationCenterProvider).notices.cached, false);
      expect(p.calls, 1);
      p.error = StateError('private');
      await ctrl.loadPersonal();
      expect(c.read(notificationCenterProvider).personal.cached, true);
      expect(c.read(notificationCenterProvider).notices.items.single.id, 'n');
    },
  );
  test(
    'Independent pagination deduplicates IDs and respects server total',
    () async {
      final s = Services(List.generate(21, (i) => notice('s$i')));
      final p = Private(List.generate(51, (i) => personal('p$i')));
      final c = container(s, p);
      await ready(c);
      final ctrl = c.read(notificationCenterProvider.notifier);
      expect(c.read(notificationCenterProvider).notices.hasMore, true);
      expect(c.read(notificationCenterProvider).personal.hasMore, true);
      await Future.wait([
        ctrl.loadNotices(more: true),
        ctrl.loadPersonal(more: true),
      ]);
      expect(c.read(notificationCenterProvider).notices.items.length, 21);
      expect(c.read(notificationCenterProvider).personal.items.length, 51);
      expect(c.read(notificationCenterProvider).notices.hasMore, false);
      expect(c.read(notificationCenterProvider).personal.hasMore, false);
      await ctrl.loadPersonal(more: true);
      expect(p.calls, 2);
    },
  );
  test('Overlapping pages are deduplicated without offset guessing', () async {
    final s = Services();
    final p = Private()
      ..response = (offset) async => personals(
        offset == 0
            ? List.generate(50, (i) => personal('p$i'))
            : [personal('p49'), personal('p50')],
      );
    final c = container(s, p);
    await ready(c);
    await c.read(notificationCenterProvider.notifier).loadPersonal(more: true);
    final state = c.read(notificationCenterProvider);
    expect(state.personal.items.length, 51);
    expect(state.personal.nextOffset, 52);
  });
  test('Concurrent refreshes do not duplicate pending requests', () async {
    final s = Services();
    final p = Private();
    final c = container(s, p);
    await ready(c);
    final pending = Completer<NotificationFeed>();
    p.response = (_) => pending.future;
    final ctrl = c.read(notificationCenterProvider.notifier);
    final one = ctrl.loadPersonal();
    final two = ctrl.loadPersonal();
    expect(p.calls, 2);
    pending.complete(personals([]));
    await Future.wait([one, two]);
    expect(p.calls, 2);
  });
  test(
    'Personal all-read does not mark notices; new arrival remains unread',
    () async {
      final s = Services([notice('n')]);
      final p = Private([personal('p')]);
      final c = container(s, p);
      await ready(c);
      p.allAction = () async {
        p.rows.add(personal('new'));
      };
      await c.read(notificationCenterProvider.notifier).markAllPersonalRead();
      expect(s.marks, 0);
      expect(p.allMarks, 1);
      expect(c.read(notificationCenterProvider).personal.unread, 1);
      expect(
        c.read(notificationCenterProvider).notices.items.single.read,
        false,
      );
    },
  );
  test('Rejected owned read remains unread and exposes save error', () async {
    final s = Services();
    final p = Private([personal('p')])..owned = false;
    final c = container(s, p);
    await ready(c);
    expect(
      await c.read(notificationCenterProvider.notifier).markPersonalRead('p'),
      false,
    );
    expect(
      c.read(notificationCenterProvider).personal.items.single.isRead,
      false,
    );
    expect(c.read(notificationCenterProvider).readError, true);
  });
  test(
    'Account switch drops memory and late response cannot cross accounts',
    () async {
      final auth = StreamController<AuthStatus>();
      addTearDown(auth.close);
      final old = Completer<NotificationFeed>();
      final s = Services();
      final p = Private()..response = (_) => old.future;
      final c = container(s, p, auth: auth.stream);
      auth.add(const AuthStatus('A'));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      p.response = (_) async => personals([personal('B')]);
      auth.add(const AuthStatus('B'));
      await ready(c);
      expect(c.read(notificationCenterProvider).owner, 'B');
      expect(c.read(notificationCenterProvider).personal.items.single.id, 'B');
      old.complete(personals([personal('A')]));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(c.read(notificationCenterProvider).personal.items.single.id, 'B');
      auth.add(const AuthStatus(null));
      await ready(c);
      expect(c.read(notificationCenterProvider).personal.items, isEmpty);
      expect(c.read(notificationCenterProvider).signedOut, true);
    },
  );
  test('Same account token refresh does not refetch', () async {
    final auth = StreamController<AuthStatus>();
    addTearDown(auth.close);
    final s = Services();
    final p = Private();
    final c = container(s, p, auth: auth.stream);
    auth.add(const AuthStatus('A'));
    await ready(c);
    auth.add(const AuthStatus('A'));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(s.calls, 1);
    expect(p.calls, 1);
  });
  test(
    'Unknown notification and legacy DTO remain safe; badge new route explicit',
    () {
      final row = UserNotification.fromJson({
        'id': 'b',
        'type': 'badge_earned',
        'target_type': 'badge',
        'title': 'Badge',
        'body': 'one',
      });
      expect(row.target.route, '/my/badges');
      expect(NotificationTarget.fromServer('future').route, null);
      expect(
        noticePreview('## 제목\n**핵심** [자료](https://example.test)'),
        '제목 핵심 자료',
      );
    },
  );
  testWidgets(
    'First view shows update summary, pin and both sources; filters are local',
    (t) async {
      final s = Services([notice('pin', pinned: true)]);
      final p = Private([personal('p')]);
      final c = await mount(t, s, p);
      expect(find.text('서비스 pin'), findsOneWidget);
      expect(find.textContaining('공식 기출 자료를 더 쉽게'), findsOneWidget);
      expect(find.text('고정'), findsOneWidget);
      expect(find.text('나의 소식 p'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('filter-service')));
      await t.pumpAndSettle();
      expect(find.text('나의 소식 p'), findsNothing);
      await t.tap(find.byKey(const ValueKey('filter-personal')));
      await t.pumpAndSettle();
      expect(find.text('서비스 pin'), findsNothing);
      expect(find.text('나의 소식 p'), findsOneWidget);
      expect(s.calls, 1);
      expect(p.calls, 1);
      expect(c.read(notificationCenterProvider).personal.unread, 1);
    },
  );
  for (final which in ['notice', 'personal', 'both']) {
    testWidgets('$which failure has correct independent visible content', (
      t,
    ) async {
      final s = Services([notice('ok')]);
      final p = Private([personal('ok')]);
      if (which != 'personal') s.error = StateError('down');
      if (which != 'notice') p.error = StateError('down');
      await mount(t, s, p);
      expect(find.text('새로운 알림이 없습니다.'), findsNothing);
      expect(
        find.text('서비스 ok'),
        which == 'personal' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('나의 소식 ok'),
        which == 'notice' ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('알림센터를 불러오지 못했습니다.'),
        which == 'both' ? findsOneWidget : findsNothing,
      );
      await t.pump(const Duration(seconds: 60));
      expect(s.calls, 1);
      expect(p.calls, 1);
    });
  }
  testWidgets('Successful 0 from both sources is empty, not an error', (
    t,
  ) async {
    await mount(t, Services(), Private());
    expect(find.text('새로운 알림이 없습니다.'), findsOneWidget);
    expect(find.textContaining('다시 시도'), findsNothing);
  });
  testWidgets('Timeout is finite; retry only failed lane', (t) async {
    final delayed = Completer<NotificationFeed>();
    final s = Services([notice('visible')]);
    final p = Private()..response = (_) => delayed.future;
    final c = container(s, p);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: Scaffold(body: NotificationsPage())),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 20));
    expect(find.text('서비스 visible'), findsOneWidget);
    await t.pump(const Duration(seconds: 9));
    await t.pump();
    expect(find.text('나의 알림을 불러오지 못했습니다.'), findsOneWidget);
    p.response = (_) async => personals([]);
    await t.tap(find.byKey(const ValueKey('retry-나의 알림')));
    await t.pumpAndSettle();
    expect(p.calls, 2);
    expect(s.calls, 1);
    delayed.complete(personals([personal('late')]));
    await t.pump();
    expect(find.text('나의 소식 late'), findsNothing);
  });
  testWidgets('Cached failure is labeled; stale source stays visible', (
    t,
  ) async {
    final s = Services([notice('cached')]);
    final p = Private();
    final c = await mount(t, s, p);
    s.error = StateError('offline');
    await c.read(notificationCenterProvider.notifier).loadNotices();
    await t.pumpAndSettle();
    expect(find.text('서비스 cached'), findsOneWidget);
    expect(find.textContaining('이전 내용을 표시'), findsOneWidget);
  });
  testWidgets(
    'Notice tap preserves existing detail route; personal badge route exists',
    (t) async {
      final s = Services([notice('n')]);
      final p = Private([personal('b')]);
      await mount(t, s, p);
      await t.tap(find.text('서비스 n'));
      await t.pumpAndSettle();
      expect(find.text('공지 상세 n'), findsOneWidget);
    },
  );
  testWidgets('Badge notification navigates only to fixed new route', (
    t,
  ) async {
    final p = Private([personal('b')]);
    await mount(t, Services(), p);
    await t.tap(find.text('나의 소식 b'));
    await t.pumpAndSettle();
    expect(find.text('배지 컬렉션 준비 중'), findsOneWidget);
    expect(p.marks, 1);
  });
  testWidgets('360px, 2x text scale lays out without overflow', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await mount(
      t,
      Services([notice('긴 공지 제목을 확인하세요', pinned: true)]),
      Private([personal('b')]),
      scale: 2,
    );
    expect(t.takeException(), isNull);
  });
  const render = bool.fromEnvironment('CENTER_RENDER');
  if (render) {
    testWidgets('Actual Flutter center fixture renders', (t) async {
      await (FontLoader(
        'Pretendard',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      final services = Services([
        notice('업데이트', pinned: true),
        notice('자료', category: 'general'),
      ]);
      final priv = Private([personal('획득')]);
      final c = container(services, priv);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            theme: AppTheme.light.copyWith(
              textTheme: AppTheme.light.textTheme.apply(
                fontFamily: 'Pretendard',
              ),
            ),
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                appBar: AppBar(title: const Text('알림')),
                body: const NotificationsPage(),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> snap(String name) async {
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary)
                  .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File(
            '/private/tmp/activation-notification-renders/$name.png',
          );
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await snap('center-all');
      await t.tap(find.byKey(const ValueKey('filter-service')));
      await snap('center-service');
      await t.tap(find.byKey(const ValueKey('filter-personal')));
      await snap('center-personal');
      await t.tap(find.byKey(const ValueKey('filter-all')));
      priv.error = StateError('offline');
      await c.read(notificationCenterProvider.notifier).loadPersonal();
      await snap('center-partial-cache');
    });
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:legendstudy_app/features/home/presentation/day_target_card.dart';

import 'school_schedule_test.dart' as ui;
import 'day_event_test.dart' show FakeDayEventRepository;
import 'meal_community_test.dart' as review;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/home/calendar_preferences.dart';

class Cache extends CalendarPreferenceStore {
  final values = <String, String>{};
  bool fail = false;
  @override
  Future<String?> read(String owner) async => values[owner];
  @override
  Future<void> write(String owner, String value) async {
    if (fail) throw StateError('Disk unavailable');
    values[owner] = value;
  }
}

class Server {
  Map<String, dynamic>? document;
  int saves = 0;
  bool offline = false, conflict = false, loseReply = false;
  Completer<void>? waitRead;
  Future<Object?> rpc(String name, Map<String, dynamic> args) async {
    if (offline) throw StateError('Offline');
    if (name == 'my_home_configuration') {
      await waitRead?.future;
      return document == null ? null : jsonDecode(jsonEncode(document));
    }
    expect(name, 'save_my_home_configuration');
    final config = args['p_config'] as Map;
    final change = config['calendar_change'] as Map;
    if (conflict) {
      conflict = false;
      document = {
        ...document!,
        'revision': (document!['revision'] as int) + 1,
        'calendar_preferences': {
          'hidden': ['other-device'],
          'pins': <String, dynamic>{},
          'examPins': <String>[],
        },
      };
      throw const PostgrestException(
        message: 'Configuration changed',
        code: '40001',
      );
    }
    if (args['p_revision'] != (document?['revision'] ?? 0)) {
      throw const PostgrestException(
        message: 'Configuration changed',
        code: '40001',
      );
    }
    final previous = document?['calendar_preferences'];
    final value = change['kind'] == 'import'
        ? previous ?? change['value']
        : jsonDecode(
            encodeCalendar(
              applyCalendarChoice(
                decodeCalendar(previous == null ? null : jsonEncode(previous)),
                change['kind'] as String,
                change['id'] as String,
                change['value'],
              ),
            ),
          );
    document = {
      'config_version': 1,
      'revision': (document?['revision'] as int? ?? 0) + 1,
      'cards': document?['cards'] ?? config['initial_cards'],
      'calendar_preferences': value,
    };
    saves++;
    if (loseReply) {
      loseReply = false;
      throw StateError('Response lost');
    }
    return jsonDecode(jsonEncode(document));
  }
}

void main() {
  test(
    'two independent devices share pins hides removals and restore',
    () async {
      final server = Server();
      final a = SyncedCalendarPreferenceStore(
        rpc: server.rpc,
        currentOwner: () => 'a',
        cache: Cache(),
      );
      final b = SyncedCalendarPreferenceStore(
        rpc: server.rpc,
        currentOwner: () => 'a',
        cache: Cache(),
      );
      await a.read('a');
      await b.read('a');
      await a.change('a', 'school_pin', 'school:x', {'EVENT_NM': '기말고사'});
      expect(
        decodeCalendar(await b.read('a')).schoolPins.containsKey('school:x'),
        isTrue,
      );
      await b.change('a', 'exam_pin', 'evaluation-2026-06-04', true);
      await a.change('a', 'hide', 'csat-2028', true);
      final loaded = decodeCalendar(await b.read('a'));
      expect(loaded.examPins, {'evaluation-2026-06-04'});
      expect(loaded.hidden, {'csat-2028'});
      await b.change('a', 'school_pin', 'school:x', null);
      await b.change('a', 'exam_pin', 'evaluation-2026-06-04', false);
      await b.change('a', 'hide', 'csat-2028', false);
      final restored = decodeCalendar(await a.read('a'));
      expect(restored.schoolPins, isEmpty);
      expect(restored.examPins, isEmpty);
      expect(restored.hidden, isEmpty);
    },
  );
  test('first import preserves device choices but later stale cache cannot resurrect', () async {
    final server = Server(), cache = Cache();
    cache.values['a'] = encodeCalendar(
      const CalendarPreferences(hidden: {'csat-2028'}),
    );
    final a = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => 'a',
      cache: cache,
    );
    expect(decodeCalendar(await a.read('a')).hidden, {'csat-2028'});
    await a.change('a', 'hide', 'csat-2028', false);
    final stale = Cache()
      ..values['a'] = encodeCalendar(
        const CalendarPreferences(hidden: {'csat-2028'}),
      );
    final b = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => 'a',
      cache: stale,
    );
    expect(decodeCalendar(await b.read('a')).hidden, isEmpty);
  });
  test('CAS retry re-reads and preserves another device choice', () async {
    final server = Server();
    final store = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => 'a',
      cache: Cache(),
    );
    await store.read('a');
    server.conflict = true;
    final value = decodeCalendar(
      await store.change('a', 'exam_pin', 'mock', true),
    );
    expect(value.hidden, {'other-device'});
    expect(value.examPins, {'mock'});
  });
  test('lost response retry does not duplicate school choice', () async {
    final server = Server();
    final store = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => 'a',
      cache: Cache(),
    );
    await store.read('a');
    server.loseReply = true;
    await expectLater(
      store.change('a', 'exam_pin', 'mock', true),
      throwsStateError,
    );
    final value = decodeCalendar(
      await store.change('a', 'exam_pin', 'mock', true),
    );
    expect(value.examPins, {'mock'});
  });
  test('offline read/write never claim local-only synchronization', () async {
    final server = Server();
    final cache = Cache();
    final store = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => 'a',
      cache: cache,
    );
    await store.read('a');
    final saved = cache.values['a'];
    server.offline = true;
    await expectLater(
      store.change('a', 'hide', 'csat-2028', true),
      throwsStateError,
    );
    await expectLater(store.read('a'), throwsStateError);
    expect(cache.values['a'], saved);
  });
  test(
    'late response after account switch cannot import or cache wrong account',
    () async {
      final server = Server()..waitRead = Completer<void>();
      final cache = Cache();
      var owner = 'a';
      final store = SyncedCalendarPreferenceStore(
        rpc: server.rpc,
        currentOwner: () => owner,
        cache: cache,
      );
      final read = store.read('a');
      final expectation = expectLater(read, throwsStateError);
      owner = 'b';
      server.waitRead!.complete();
      await expectation;
      expect(server.saves, 0);
      expect(cache.values, isEmpty);
    },
  );
  test('missing deployment fails closed and confirmed server save survives cache failure', () async {
    final legacy = SyncedCalendarPreferenceStore(
      rpc: (_, args) async => {'revision': 1, 'cards': <dynamic>[]},
      currentOwner: () => 'a',
      cache: Cache(),
    );
    await expectLater(legacy.read('a'), throwsStateError);
    final server = Server();
    final cache = Cache()..fail = true;
    final store = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => 'a',
      cache: cache,
    );
    await store.read('a');
    expect(
      decodeCalendar(await store.change('a', 'hide', 'csat-2028', true)).hidden,
      {'csat-2028'},
    );
  });
  test(
    'guest refresh stays session-only and never calls server store',
    () async {
      final cache = Cache();
      final c = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AuthStatus(null)),
          ),
          calendarPreferenceStoreProvider.overrideWithValue(cache),
        ],
      );
      addTearDown(c.dispose);
      c.listen(authStateProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await c.read(calendarPreferencesProvider.future);
      await c.read(calendarPreferencesProvider.notifier).pinExam('mock', true);
      c.invalidate(calendarPreferencesProvider);
      expect((await c.read(calendarPreferencesProvider.future)).examPins, {
        'mock',
      });
      expect(cache.values, isEmpty);
    },
  );
  test(
    'unset legacy server cannot silently save Home instead of calendar',
    () async {
      var writes = 0;
      final store = SyncedCalendarPreferenceStore(
        currentOwner: () => 'a',
        cache: Cache(),
        rpc: (name, args) async {
          if (name == 'my_home_configuration') return null;
          final config = args['p_config'] as Map;
          expect(config.containsKey('cards'), isFalse);
          if (!config.containsKey('cards')) {
            throw const PostgrestException(
              message: 'Invalid configuration',
              code: '22023',
            );
          }
          writes++;
          return null;
        },
      );
      await expectLater(store.read('a'), throwsA(isA<PostgrestException>()));
      expect(writes, 0);
    },
  );
  testWidgets('calendar reentry and app resume fetch another device changes', (
    t,
  ) async {
    final server = Server();
    final a = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => review.user,
      cache: Cache(),
    );
    final b = SyncedCalendarPreferenceStore(
      rpc: server.rpc,
      currentOwner: () => review.user,
      cache: Cache(),
    );
    await ui.mount(
      t,
      ui.Schedules(),
      ui.Profiles(),
      FakeDayEventRepository(() => review.user),
      store: a,
    );
    final c = ProviderScope.containerOf(t.element(find.byType(DayTargetCard)));
    await b.change(review.user, 'hide', 'csat-2028', true);
    await t.tap(find.byKey(const Key('day-school-expand')));
    await t.pumpAndSettle();
    expect(c.read(calendarPreferencesProvider).value!.hidden, {'csat-2028'});
    await b.change(review.user, 'hide', 'csat-2028', false);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(c.read(calendarPreferencesProvider).value!.hidden, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
}

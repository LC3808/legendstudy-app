import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'customization/home_configuration.dart'
    show HomeRpc, HomeConfiguration, homeConfigurationProvider;

import '../../core/supabase/supabase_providers.dart';

/// Existing per-account display preferences. School pins never create day_targets.
/// Guests are session-only. Signed-in choices use the existing Home revision RPCs.
class CalendarPreferences {
  const CalendarPreferences({
    this.hidden = const {},
    this.schoolPins = const {},
    this.examPins = const {},
  });
  final Set<String> hidden;
  final Set<String> examPins;
  final Map<String, Map<String, dynamic>> schoolPins;
}

class CalendarPreferenceStore {
  late final prefs = SharedPreferencesAsync();
  Future<String?> read(String owner) =>
      prefs.getString('home.calendar.v1.$owner');
  Future<void> write(String owner, String value) =>
      prefs.setString('home.calendar.v1.$owner', value);
  Future<String?> change(
    String owner,
    String kind,
    String id,
    Object? value,
  ) async {
    final next = applyCalendarChoice(
      decodeCalendar(await read(owner)),
      kind,
      id,
      value,
    );
    final raw = encodeCalendar(next);
    await write(owner, raw);
    return raw;
  }
}

// Reuse the device format as a cache and one-time import source only.
final calendarPreferenceStoreProvider = Provider<CalendarPreferenceStore>((
  ref,
) {
  final auth = ref.watch(authStateProvider);
  final owner = auth.value?.userId;
  if (owner == null || auth.isLoading || auth.hasError) {
    return CalendarPreferenceStore();
  }
  return SyncedCalendarPreferenceStore(
    rpc: (name, args) async {
      final client = ref.read(supabaseClientProvider);
      if (client == null) throw StateError('Backend unavailable');
      final result = await client.rpc<dynamic>(name, params: args);
      if (name == 'save_my_home_configuration' && ref.mounted) {
        ref.invalidate(homeConfigurationProvider);
      }
      return result;
    },
    currentOwner: () => ref.read(authStateProvider).value?.userId,
  );
});

CalendarPreferences decodeCalendar(String? raw) {
  if (raw == null) return const CalendarPreferences();
  final value = jsonDecode(raw) as Map;
  return CalendarPreferences(
    hidden: (value['hidden'] as List).cast<String>().toSet(),
    examPins: ((value['examPins'] as List?) ?? []).cast<String>().toSet(),
    schoolPins: (value['pins'] as Map).map(
      (k, v) => MapEntry(k as String, Map<String, dynamic>.from(v as Map)),
    ),
  );
}

String encodeCalendar(CalendarPreferences value) => jsonEncode({
  'hidden': value.hidden.toList(),
  'pins': value.schoolPins,
  'examPins': value.examPins.toList(),
});
CalendarPreferences applyCalendarChoice(
  CalendarPreferences value,
  String kind,
  String id,
  Object? choice,
) {
  final hidden = {...value.hidden},
      exams = {...value.examPins},
      pins = {...value.schoolPins};
  if (kind == 'hide') {
    hidden.remove(id);
    if (choice == true) hidden.add(id);
  } else if (kind == 'exam_pin') {
    hidden.remove(id);
    exams.remove(id);
    if (choice == true) exams.add(id);
  } else {
    hidden.remove(id);
    pins.remove(id);
    if (choice != null) pins[id] = Map<String, dynamic>.from(choice as Map);
  }
  return CalendarPreferences(hidden: hidden, examPins: exams, schoolPins: pins);
}

class SyncedCalendarPreferenceStore extends CalendarPreferenceStore {
  SyncedCalendarPreferenceStore({
    required this.rpc,
    required this.currentOwner,
    CalendarPreferenceStore? cache,
  }) : cache = cache ?? CalendarPreferenceStore();
  final HomeRpc rpc;
  final String? Function() currentOwner;
  final CalendarPreferenceStore cache;
  void check(String owner) {
    if (currentOwner() != owner) throw StateError('Account changed');
  }

  Future<Map<String, dynamic>?> fetch(String owner) async {
    check(owner);
    final raw = await rpc(
      'my_home_configuration',
      {},
    ).timeout(const Duration(seconds: 8));
    check(owner);
    if (raw == null) return null;
    final value = Map<String, dynamic>.from(raw as Map);
    if (!value.containsKey('calendar_preferences')) {
      throw StateError('Calendar sync unavailable');
    }
    return value;
  }

  Future<String> saveChange(String owner, Map<String, Object?> change) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final current = await fetch(owner);
      try {
        check(owner);
        final raw = await rpc('save_my_home_configuration', {
          'p_revision': current?['revision'] ?? 0,
          'p_config': {
            'config_version': 1,
            'initial_cards': HomeConfiguration.defaults().toJson()['cards'],
            'calendar_change': change,
          },
        }).timeout(const Duration(seconds: 8));
        check(owner);
        if (raw is! Map || raw['calendar_preferences'] is! Map) {
          throw StateError('Save not confirmed');
        }
        final result = jsonEncode(raw['calendar_preferences']);
        decodeCalendar(result);
        try {
          await cache.write(owner, result);
        } catch (_) {
          /* Confirmed server write wins. */
        }
        check(owner);
        return result;
      } on PostgrestException catch (e) {
        if (e.code != '40001' || attempt == 2) rethrow;
      }
    }
    throw StateError('Configuration changed');
  }

  @override
  Future<String?> read(String owner) async {
    final current = await fetch(owner);
    if (current?['calendar_preferences'] == null) {
      String? local;
      try {
        local = await cache.read(owner);
      } catch (_) {
        /* Cache is optional. */
      }
      check(owner);
      final value = decodeCalendar(local);
      return saveChange(owner, {
        'kind': 'import',
        'value': jsonDecode(encodeCalendar(value)),
      });
    }
    final value = jsonEncode(current!['calendar_preferences']);
    decodeCalendar(value);
    try {
      await cache.write(owner, value);
    } catch (_) {
      /* Cache is optional. */
    }
    check(owner);
    return value;
  }

  @override
  Future<String?> change(String owner, String kind, String id, Object? value) =>
      saveChange(owner, {'kind': kind, 'id': id, 'value': value});
}

final calendarPreferencesProvider =
    AsyncNotifierProvider<CalendarPreferencesController, CalendarPreferences>(
      CalendarPreferencesController.new,
    );

class CalendarPreferencesController extends AsyncNotifier<CalendarPreferences> {
  CalendarPreferences _guest = const CalendarPreferences();
  @override
  Future<CalendarPreferences> build() async {
    final auth = ref.watch(authStateProvider);
    _generation++;
    final owner = auth.value?.userId;
    if (auth.isLoading) return const CalendarPreferences();
    if (auth.hasError) throw StateError('Authentication unavailable');
    if (owner == null) return _guest;
    _guest = const CalendarPreferences();
    return decodeCalendar(
      await ref.read(calendarPreferenceStoreProvider).read(owner),
    );
  }

  Future<void> _queue = Future.value();
  int _generation = 0;
  Future<void> _change(String kind, String id, Object? choice) {
    final owner = ref.read(authStateProvider).value?.userId;
    final generation = _generation;
    final operation = _queue.catchError((Object _) {}).then((_) async {
      if (!ref.mounted ||
          generation != _generation ||
          ref.read(authStateProvider).value?.userId != owner) {
        return;
      }
      final value = await future;
      if (!ref.mounted ||
          generation != _generation ||
          ref.read(authStateProvider).value?.userId != owner) {
        return;
      }
      final next = owner == null
          ? applyCalendarChoice(value, kind, id, choice)
          : decodeCalendar(
              await ref
                  .read(calendarPreferenceStoreProvider)
                  .change(owner, kind, id, choice),
            );
      if (!ref.mounted || ref.read(authStateProvider).value?.userId != owner) {
        return;
      }
      if (generation != _generation) {
        if (owner != null) ref.invalidateSelf();
        return;
      }
      if (owner == null) {
        _guest = next;
      }
      state = AsyncData(next);
      if (kind == 'school_pin' &&
          !value.schoolPins.containsKey(id) &&
          next.schoolPins.containsKey(id)) {
        ref
            .read(usageActionsProvider)
            .feature(AnalyticsEvents.schoolSchedulePin);
      }
    });
    _queue = operation;
    return operation;
  }

  Future<void> hide(String id, bool hidden) => _change('hide', id, hidden);
  Future<void> pinExam(String id, bool pinned) =>
      _change('exam_pin', id, pinned);
  Future<void> pin(String id, Map<String, dynamic>? source) =>
      _change('school_pin', id, source);
}

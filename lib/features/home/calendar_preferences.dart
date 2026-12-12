import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/supabase/supabase_providers.dart';

/// Presentation metadata only. Dates remain in the existing day_targets collection.
/// Guest choices are session-only; account choices are isolated on this device.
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
}

final calendarPreferenceStoreProvider = Provider(
  (ref) => CalendarPreferenceStore(),
);
final calendarPreferencesProvider =
    AsyncNotifierProvider<CalendarPreferencesController, CalendarPreferences>(
      CalendarPreferencesController.new,
    );

class CalendarPreferencesController extends AsyncNotifier<CalendarPreferences> {
  @override
  Future<CalendarPreferences> build() async {
    final auth = ref.watch(authStateProvider);
    _generation++;
    final owner = auth.value?.userId;
    if (auth.isLoading || owner == null) return const CalendarPreferences();
    final raw = await ref.read(calendarPreferenceStoreProvider).read(owner);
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

  Future<void> _queue = Future.value();
  int _generation = 0;
  Future<void> _change(
    CalendarPreferences Function(CalendarPreferences) change,
  ) {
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
      final next = change(value);
      if (owner != null) {
        await ref
            .read(calendarPreferenceStoreProvider)
            .write(
              owner,
              jsonEncode({
                'hidden': next.hidden.toList(),
                'pins': next.schoolPins,
                'examPins': next.examPins.toList(),
              }),
            );
      }
      if (!ref.mounted ||
          generation != _generation ||
          ref.read(authStateProvider).value?.userId != owner) {
        return;
      }
      state = AsyncData(next);
    });
    _queue = operation;
    return operation;
  }

  Future<void> hide(String id, bool hidden) => _change(
    (value) => CalendarPreferences(
      hidden: {...value.hidden}
        ..remove(id)
        ..addAll(hidden ? [id] : []),
      schoolPins: value.schoolPins,
      examPins: value.examPins,
    ),
  );

  Future<void> pinExam(String id, bool pinned) => _change(
    (value) => CalendarPreferences(
      hidden: {...value.hidden}..remove(id),
      schoolPins: value.schoolPins,
      examPins: {...value.examPins}
        ..remove(id)
        ..addAll(pinned ? [id] : []),
    ),
  );

  Future<void> pin(String id, Map<String, dynamic>? source) => _change((value) {
    final pins = {...value.schoolPins}..remove(id);
    if (source != null) pins[id] = source;
    return CalendarPreferences(
      hidden: {...value.hidden}..remove(id),
      schoolPins: pins,
      examPins: value.examPins,
    );
  });
}

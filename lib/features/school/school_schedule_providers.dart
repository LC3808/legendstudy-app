import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'domain/school_schedule.dart';
import 'school_providers.dart';

/// Reuses the NEIS transport. Unused month entries expire after a ten-minute retention window;
/// the school pair is part of the key so another school cannot reuse its rows.
final schoolScheduleProvider = FutureProvider.autoDispose
    .family<List<SchoolScheduleEvent>, (String, String, String)>((
      ref,
      key,
    ) async {
      final keep = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 10), keep.close);
      ref.onDispose(timer.cancel);
      final repository = ref.watch(schoolRepositoryProvider);
      if (repository is! SchoolScheduleRepository) {
        throw StateError('School schedules unavailable');
      }
      try {
        return await (repository as SchoolScheduleRepository).schedule(
          key.$1,
          key.$2,
          key.$3,
        );
      } catch (_) {
        keep.close();
        rethrow;
      }
    }, retry: (_, _) => null);

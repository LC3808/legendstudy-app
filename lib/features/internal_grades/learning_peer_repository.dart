import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Published aggregates only. No user rows or caller-selected cohort filters.
class PeerStudySummary {
  PeerStudySummary.fromJson(Map<String, dynamic> value)
    : status = value['status'] as String,
      periodStart = DateTime.parse(value['period_start'] as String),
      periodEnd = DateTime.parse(value['period_end'] as String),
      sampleCountBucket = value['sample_count_bucket'] as int?,
      meanWeeklyMinutes = value['mean_weekly_minutes'] as int?,
      medianWeeklyMinutes = value['median_weekly_minutes'] as int?,
      cohort = value['cohort'] == null
          ? null
          : Map<String, dynamic>.unmodifiable(
              Map<String, dynamic>.from(value['cohort'] as Map),
            ) {
    if (![
          'disabled',
          'not_published',
          'suppressed',
          'ready',
        ].contains(status) ||
        periodEnd.difference(periodStart).inDays != 28 ||
        value['rule_version'] != 'fixed_peer_v1') {
      throw const FormatException('PEER_CONTRACT');
    }
    if (status == 'ready') {
      if (sampleCountBucket == null ||
          sampleCountBucket! < 30 ||
          sampleCountBucket! % 10 != 0 ||
          meanWeeklyMinutes == null ||
          meanWeeklyMinutes! < 0 ||
          meanWeeklyMinutes! % 30 != 0 ||
          medianWeeklyMinutes == null ||
          medianWeeklyMinutes! < 0 ||
          medianWeeklyMinutes! % 30 != 0 ||
          cohort == null) {
        throw const FormatException('PEER_CONTRACT');
      }
    } else if (sampleCountBucket != null ||
        meanWeeklyMinutes != null ||
        medianWeeklyMinutes != null ||
        cohort != null) {
      throw const FormatException('PEER_SUPPRESSION');
    }
  }
  final String status;
  final DateTime periodStart, periodEnd;
  final int? sampleCountBucket, meanWeeklyMinutes, medianWeeklyMinutes;
  final Map<String, dynamic>? cohort;
}

class LearningPeerRepository {
  LearningPeerRepository(this.client, {this.enabled = false})
    : owner = client.auth.currentUser?.id {
    _subscription = client.auth.onAuthStateChange.listen((event) {
      if (event.session?.user.id != owner) _invalidated = true;
    });
  }
  final SupabaseClient client;
  final String? owner;
  final bool enabled;
  late final StreamSubscription<AuthState> _subscription;
  bool _invalidated = false;
  void _check() {
    if (_invalidated || owner == null || client.auth.currentUser?.id != owner) {
      throw StateError('ACCOUNT_CHANGED');
    }
  }

  Future<PeerStudySummary?> read() async {
    _check();
    if (!enabled) return null;
    final result = await client.rpc<Map<String, dynamic>>(
      'internal_learning_peer_summary',
    );
    _check();
    return PeerStudySummary.fromJson(result);
  }

  void dispose() {
    _invalidated = true;
    unawaited(_subscription.cancel());
  }
}

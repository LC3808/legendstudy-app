import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase/supabase_providers.dart';
import '../study/study_providers.dart';
import 'badge_catalog.dart';
import 'university_badge_data.dart';

/// Release gate is independent of installation and server policy approval.
const badgesReleaseEnabled = bool.fromEnvironment('BADGES_RELEASE_ENABLED');
final badgesReleaseProvider = Provider<bool>((ref) => badgesReleaseEnabled);
const badgeRequestTimeout = Duration(seconds: 8);

class UserBadge {
  UserBadge(
    this.definition, {
    required this.state,
    required this.threshold,
    required this.value,
    required this.progress,
    this.achievedAt,
    this.awardedAt,
    this.awardId,
    this.source = 'live',
    required this.metricUnit,
  });
  final BadgeDefinition definition;
  final String state, source, metricUnit;
  final double? threshold, value, progress;
  final DateTime? achievedAt, awardedAt;
  final String? awardId;
  bool get earned => state == 'earned' && awardId != null;
  bool get hold => definition.isHold || state == 'hold';
  bool get revoked => state == 'revoked';
  factory UserBadge.fromJson(Map<String, dynamic> json) {
    final id = json['badge_key'];
    final local = badgeReviewCatalog.where((b) => b.id == id).firstOrNull;
    if (local == null ||
        json['condition'] is! String ||
        json['state'] is! String) {
      throw const FormatException('Invalid badge item');
    }
    double? number(String key) {
      final n = json[key];
      if (n == null) return null;
      if (n is! num || !n.isFinite || n < 0) {
        throw const FormatException('Invalid badge metric');
      }
      return n.toDouble();
    }

    DateTime? date(String key) {
      final d = json[key];
      if (d == null) return null;
      if (d is! String || DateTime.tryParse(d) == null) {
        throw const FormatException('Invalid badge date');
      }
      return DateTime.parse(d);
    }

    final metricUnit = json['metric_unit'];
    if (!{'seconds', 'days', 'count'}.contains(metricUnit)) {
      throw const FormatException('Invalid badge metric unit');
    }
    final state = json['state'] as String;
    if (!{
      'locked',
      'progress',
      'earned',
      'hold',
      'revoked',
      'pending',
    }.contains(state)) {
      throw const FormatException('Invalid badge state');
    }
    final definition = BadgeDefinition(
      number: local.number,
      id: local.id,
      name: json['title'] is String ? json['title'] as String : local.name,
      category: local.category,
      grade: local.grade,
      condition: json['condition'] as String,
      value: local.value,
      unit: local.unit,
    );
    final p = number('progress');
    final award = json['award_id'] as String?;
    if (state == 'earned' && (award == null || award.isEmpty)) {
      throw const FormatException('Earned badge missing award');
    }
    return UserBadge(
      definition,
      metricUnit: metricUnit as String,
      state: local.isHold ? 'hold' : state,
      threshold: number('threshold'),
      value: number('value'),
      progress: local.isHold ? null : p?.clamp(0, 1),
      achievedAt: date('achieved_at'),
      awardedAt: date('awarded_at'),
      awardId: award,
      source: json['source'] as String? ?? 'live',
    );
  }
}

class BadgeCelebration {
  const BadgeCelebration(this.id, this.badgeKeys, this.source);
  final String id, source;
  final List<String> badgeKeys;
}

class BadgeFeed {
  const BadgeFeed({
    required this.enabled,
    required this.policyStatus,
    this.items = const [],
    this.celebrations = const [],
    this.asOf,
    this.universities = const UniversityBadgeFeed(),
  });
  const BadgeFeed.disabled()
    : this(enabled: false, policyStatus: 'POLICY_APPROVAL_PENDING');
  final bool enabled;
  final String policyStatus;
  final List<UserBadge> items;
  final List<BadgeCelebration> celebrations;
  final DateTime? asOf;
  final UniversityBadgeFeed universities;
  Iterable<UserBadge> get eligible => items.where((b) => !b.hold);
  Iterable<UserBadge> get earned => eligible.where((b) => b.earned);

  /// University Collection and essay_growth remain HOLD. Do not expose their
  /// celebrations or ACK a mixed batch whose hidden awards were not displayed.
  /// The original feed/history stays intact for a future approved release.
  Iterable<BadgeCelebration> get studentCelebrations {
    final visible = earned.map((b) => b.definition.id).toSet();
    return celebrations.where(
      (c) => c.badgeKeys.isNotEmpty && c.badgeKeys.every(visible.contains),
    );
  }

  factory BadgeFeed.fromJson(Object? data) {
    if (data is! Map<String, dynamic> ||
        data['version'] != 'badge-v1' ||
        data['enabled'] is! bool ||
        data['items'] is! List ||
        data['pending_celebrations'] is! List) {
      throw const FormatException('Invalid badge response');
    }
    if (data['enabled'] != true || data['policy_status'] != 'APPROVED') {
      return const BadgeFeed.disabled();
    }
    final items = (data['items'] as List)
        .map((e) => UserBadge.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    if (items.map((b) => b.definition.id).toSet().length != items.length) {
      throw const FormatException('Duplicate badge');
    }
    final universities = UniversityBadgeFeed.fromJson(
      data['university_collection'],
    );
    final earned =
        items.where((b) => b.earned).map((b) => b.definition.id).toSet()
          ..addAll(universities.earned.map((b) => b.badgeKey));
    final celebrations = <BadgeCelebration>[];
    for (final raw in data['pending_celebrations'] as List) {
      final j = Map<String, dynamic>.from(raw as Map);
      if (j['id'] is! String || j['badge_keys'] is! List) {
        throw const FormatException('Invalid celebration');
      }
      final keys = (j['badge_keys'] as List)
          .whereType<String>()
          .where(earned.contains)
          .toSet()
          .toList();
      if (keys.isNotEmpty) {
        celebrations.add(
          BadgeCelebration(
            j['id'] as String,
            keys,
            j['source'] as String? ?? 'live',
          ),
        );
      }
    }
    return BadgeFeed(
      enabled: true,
      policyStatus: 'APPROVED',
      items: items,
      celebrations: celebrations,
      universities: universities,
      asOf: DateTime.tryParse(data['as_of'] as String? ?? ''),
    );
  }
}

abstract class BadgeApi {
  Future<BadgeFeed> fetch();
  Future<bool> acknowledge(String id);
}

class SupabaseBadgeApi implements BadgeApi {
  const SupabaseBadgeApi(this.client);
  final SupabaseClient client;
  @override
  Future<BadgeFeed> fetch() async => BadgeFeed.fromJson(
    await client.rpc<Object?>('my_badges').retry(enabled: false),
  );
  @override
  Future<bool> acknowledge(String id) async => await client
      .rpc<bool>('badge_celebration_ack', params: {'p_id': id})
      .retry(enabled: false);
}

final badgeApiProvider = Provider<BadgeApi?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseBadgeApi(client);
});

enum BadgeFailureKind { unavailable, timeout, invalidResponse, request }

class BadgeController extends ChangeNotifier {
  BadgeController(this.owner, this.api, {required this.released});
  final String? owner;
  final BadgeApi? api;
  final bool released;
  BadgeFeed? feed;
  BadgeFailureKind? failureKind;
  bool loading = false, failed = false, ackFailed = false;
  bool _alive = true;
  Future<void>? _loading;
  final Set<String> _acking = {};
  final Set<String> _acknowledged = {};
  bool get cached => failed && feed != null;
  Future<void> refresh() {
    if (!_alive) return Future.value();
    if (_loading != null) return _loading!;
    if (!released || owner == null) {
      feed = const BadgeFeed.disabled();
      return Future.value();
    }
    return _loading = _load();
  }

  Future<void> _load() async {
    loading = true;
    failed = false;
    failureKind = null;
    notifyListeners();
    try {
      if (api == null) throw const BackendUnavailable('Badges unavailable');
      final next = await api!.fetch().timeout(badgeRequestTimeout);
      if (_alive) {
        feed = BadgeFeed(
          enabled: next.enabled,
          policyStatus: next.policyStatus,
          items: next.items,
          universities: next.universities,
          asOf: next.asOf,
          celebrations: next.celebrations
              .where((c) => !_acknowledged.contains(c.id))
              .toList(),
        );
      }
    } catch (error) {
      if (_alive) {
        failed = true;
        failureKind =
            error is BackendUnavailable ||
                (error is PostgrestException &&
                    {'PGRST202', '42883'}.contains(error.code))
            ? BadgeFailureKind.unavailable
            : error is TimeoutException
            ? BadgeFailureKind.timeout
            : error is FormatException
            ? BadgeFailureKind.invalidResponse
            : BadgeFailureKind.request;
      }
    } finally {
      if (_alive) {
        loading = false;
        _loading = null;
        notifyListeners();
      }
    }
  }

  Future<bool> acknowledge(String id) async {
    if (!_alive ||
        !released ||
        owner == null ||
        api == null ||
        !_acking.add(id)) {
      return false;
    }
    ackFailed = false;
    try {
      final ok = await api!.acknowledge(id).timeout(badgeRequestTimeout);
      if (!_alive) return false;
      if (!ok) {
        ackFailed = true;
        notifyListeners();
        return false;
      }
      _acknowledged.add(id);
      final current = feed;
      if (current != null) {
        feed = BadgeFeed(
          enabled: current.enabled,
          policyStatus: current.policyStatus,
          items: current.items,
          universities: current.universities,
          celebrations: current.celebrations.where((e) => e.id != id).toList(),
          asOf: current.asOf,
        );
      }
      notifyListeners();
      return true;
    } catch (_) {
      if (_alive) {
        ackFailed = true;
        notifyListeners();
      }
      return false;
    } finally {
      _acking.remove(id);
    }
  }

  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }
}

final badgeControllerProvider = ChangeNotifierProvider<BadgeController>((ref) {
  final owner = ref.watch(
    authStateProvider.select(
      (v) => v.isLoading || v.hasError || v.value?.failure != null
          ? null
          : v.value?.userId,
    ),
  );
  final released = ref.watch(badgesReleaseProvider);
  final controller = BadgeController(
    owner,
    ref.watch(badgeApiProvider),
    released: released,
  );
  // A fresh owner gets a fresh controller. No previous account cache is reused.
  unawaited(Future<void>.microtask(controller.refresh));
  if (released && owner != null) {
    // One projection refresh after a changed, server-acknowledged study set.
    // No client grant, timer coupling or new polling schedule.
    ref.listen(
      studyControllerProvider.select(
        (s) => s.ready && !s.guest
            ? (s.records.where((r) => r.synced).map((r) => r.id).toList()
                    ..sort())
                  .join(',')
            : null,
      ),
      (previous, next) {
        if (previous != null && next != null && next != previous) {
          unawaited(controller.refresh());
        }
      },
    );
  }
  return controller;
});

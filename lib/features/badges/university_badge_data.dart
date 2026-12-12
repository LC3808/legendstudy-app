import '../essay/university_catalog.dart';

/// Candidate contract. Catalog membership alone never enables a university badge.
/// Identity is the existing Registry UUID; no duplicated university master.
class UniversityBadge {
  const UniversityBadge({
    required this.universityId,
    this.awardId,
    this.achievedAt,
    this.completedCount = 0,
    this.state = 'locked',
  });
  final String universityId;
  final String state;
  final String? awardId;
  final DateTime? achievedAt;
  final int completedCount;
  Map<String, dynamic> get university => essayUniversityCatalog.singleWhere(
    (u) => u['universityId'] == universityId,
  );
  String get name => university['name'] as String;
  String get sourceId => university['sourceUniversityId'] as String;
  String get badgeKey => 'university:$universityId';
  bool get earned => state == 'earned' && awardId != null;
  factory UniversityBadge.fromJson(Map<String, dynamic> j) {
    final id = j['university_id'];
    if (id is! String ||
        !essayUniversityCatalog.any((u) => u['universityId'] == id)) {
      throw const FormatException('Unknown university identity');
    }
    final award = j['award_id'];
    final state = j['state'];
    if (!{'locked', 'earned', 'revoked'}.contains(state) ||
        (state == 'locked' && award != null) ||
        (state != 'locked' && award == null)) {
      throw const FormatException('Invalid award state');
    }
    final date = j['achieved_at'];
    final count = j['completed_count'];
    if (count is! int ||
        count < 0 ||
        (award != null && (award is! String || award.isEmpty)) ||
        (date != null &&
            (date is! String || DateTime.tryParse(date) == null)) ||
        (award == null && date != null)) {
      throw const FormatException('Invalid university award');
    }
    // Historical achieved_at may be unknown; never substitute issue time.
    return UniversityBadge(
      universityId: id,
      state: state as String,
      awardId: award as String?,
      achievedAt: date == null ? null : DateTime.parse(date as String),
      completedCount: count,
    );
  }
}

class UniversityBadgeFeed {
  const UniversityBadgeFeed({this.enabled = false, this.items = const []});
  final bool enabled;
  final List<UniversityBadge> items;
  Iterable<UniversityBadge> get earned => items.where((b) => b.earned);
  factory UniversityBadgeFeed.fromJson(Object? value) {
    if (value == null) {
      return const UniversityBadgeFeed(); // Compatible with v1.
    }
    if (value is! Map ||
        value['version'] != 'university-badge-v1' ||
        value['enabled'] is! bool) {
      throw const FormatException('Invalid university collection');
    }
    if (value['enabled'] != true || value['policy_status'] != 'APPROVED') {
      return const UniversityBadgeFeed();
    }
    if (value['items'] is! List) {
      throw const FormatException('Invalid university items');
    }
    final rows = (value['items'] as List)
        .map(
          (r) => UniversityBadge.fromJson(Map<String, dynamic>.from(r as Map)),
        )
        .toList();
    if (rows.map((r) => r.universityId).toSet().length != rows.length) {
      throw const FormatException('Duplicate university badge');
    }
    return UniversityBadgeFeed(enabled: true, items: List.unmodifiable(rows));
  }
}

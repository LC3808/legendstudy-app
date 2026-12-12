import 'package:supabase_flutter/supabase_flutter.dart';

class GradeCourse {
  const GradeCourse({
    required this.id,
    required this.revision,
    required this.context,
    required this.values,
  });
  factory GradeCourse.fromJson(Map<String, dynamic> j) => GradeCourse(
    id: j['id'] as String,
    revision: (j['revision'] as num).toInt(),
    context: Map<String, dynamic>.from(j['context'] as Map),
    values: Map<String, dynamic>.from(j['values'] as Map),
  );
  final String id;
  final int revision;
  final Map<String, dynamic> context, values;
}

abstract class GradeRepository {
  String? get owner;
  Future<List<GradeCourse>> list();
  Future<GradeCourse> save({
    required String id,
    required int expectedRevision,
    required String requestId,
    required Map<String, dynamic> context,
    required Map<String, dynamic> values,
  });
  Future<void> remove({
    required String id,
    required int expectedRevision,
    required String requestId,
  });
  Future<List<Map<String, dynamic>>> metrics();
}

class SupabaseGradeRepository implements GradeRepository {
  SupabaseGradeRepository(this.client) : owner = client.auth.currentUser?.id;
  final SupabaseClient client;
  @override
  final String? owner;
  void _check() {
    if (owner == null || owner != client.auth.currentUser?.id) {
      throw StateError('ACCOUNT_CHANGED');
    }
  }

  Future<dynamic> _call(String name, [Map<String, dynamic>? params]) async {
    _check();
    final result = await client.rpc<dynamic>(name, params: params);
    _check();
    return result;
  }

  @override
  Future<List<GradeCourse>> list() async =>
      ((await _call('internal_grade_list')) as List)
          .map((e) => GradeCourse.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
  @override
  Future<GradeCourse> save({
    required String id,
    required int expectedRevision,
    required String requestId,
    required Map<String, dynamic> context,
    required Map<String, dynamic> values,
  }) async => GradeCourse.fromJson(
    Map<String, dynamic>.from(
      await _call('internal_grade_save', {
        'p_id': id,
        'p_expected': expectedRevision,
        'p_request': requestId,
        'p_context': context,
        'p_values': values,
      }) as Map,
    ),
  );
  @override
  Future<void> remove({
    required String id,
    required int expectedRevision,
    required String requestId,
  }) async {
    await _call('internal_grade_remove', {
      'p_id': id,
      'p_expected': expectedRevision,
      'p_request': requestId,
    });
  }

  @override
  Future<List<Map<String, dynamic>>> metrics() async =>
      ((await _call('internal_grade_metrics')) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
}

/// Explicit preview repository. Never selected by a production fallback.
class MemoryGradeRepository implements GradeRepository {
  MemoryGradeRepository(this.owner);
  @override
  final String? owner;
  final Map<String, GradeCourse> _rows = {};
  final Map<String, String> _requests = {};
  @override
  Future<List<GradeCourse>> list() async => _rows.values.toList();
  @override
  Future<GradeCourse> save({
    required String id,
    required int expectedRevision,
    required String requestId,
    required Map<String, dynamic> context,
    required Map<String, dynamic> values,
  }) async {
    if (owner == null) throw StateError('AUTH_REQUIRED');
    final signature = '$id/$expectedRevision/$context/$values';
    if (_requests.containsKey(requestId)) {
      if (_requests[requestId] != signature) throw StateError('REQUEST_REUSED');
      final receipt = _receipts[requestId];
      if (receipt == null) throw StateError('RECORD_DELETED');
      return receipt;
    }
    validateGrade(context, values);
    if (_deleted.contains(id)) throw StateError('RECORD_DELETED');
    if ((_rows[id]?.revision ?? 0) != expectedRevision) {
      throw StateError('REVISION_CONFLICT');
    }
    final row = GradeCourse(
      id: id,
      revision: expectedRevision + 1,
      context: Map.unmodifiable(context),
      values: Map.unmodifiable(values),
    );
    _rows[id] = row;
    _requests[requestId] = signature;
    _receipts[requestId] = row;
    return row;
  }

  final Map<String, GradeCourse> _receipts = {};
  final Set<String> _deleted = {};
  @override
  Future<void> remove({
    required String id,
    required int expectedRevision,
    required String requestId,
  }) async {
    if (owner == null) throw StateError('AUTH_REQUIRED');
    final sig = 'delete/$id/$expectedRevision';
    if (_requests.containsKey(requestId)) {
      if (_requests[requestId] != sig) throw StateError('REQUEST_REUSED');
      return;
    }
    if (_rows[id]?.revision != expectedRevision) {
      throw StateError('REVISION_CONFLICT');
    }
    _rows.remove(id);
    _deleted.add(id);
    _requests[requestId] = sig;
    _receipts.removeWhere((_, v) => v.id == id);
  }

  @override
  Future<List<Map<String, dynamic>>> metrics() async =>
      gradeMetrics(_rows.values);
}

void validateGrade(Map<String, dynamic> c, Map<String, dynamic> v) {
  bool integer(dynamic n, int lo, int hi) =>
      n is num && n.isFinite && n == n.roundToDouble() && n >= lo && n <= hi;
  if (!integer(c['entry_year'], 1900, 2200) ||
      !integer(c['academic_year'], 1900, 2200) ||
      !integer(c['grade'], 1, 3) ||
      !integer(c['semester'], 1, 2)) {
    throw const FormatException('ACADEMIC_CONTEXT');
  }
  for (final k in ['school_office', 'school_code', 'curriculum']) {
    if (c[k] is! String || (c[k] as String).trim().isEmpty) {
      throw const FormatException('ACADEMIC_CONTEXT');
    }
  }
  if (v['subject_name'] is! String ||
      (v['subject_name'] as String).trim().isEmpty) {
    throw const FormatException('SUBJECT_REQUIRED');
  }
  final scheme = v['scheme'];
  if (!['2015', '2022'].contains(c['curriculum'])) {
    throw const FormatException('UNSUPPORTED_CURRICULUM');
  }
  if (((c['entry_year'] as num) >= 2025) != (c['curriculum'] == '2022')) {
    throw const FormatException('COHORT_REVIEW_REQUIRED');
  }
  if (scheme == 'rank5' && c['curriculum'] != '2022' ||
      scheme == 'rank9' && c['curriculum'] != '2015') {
    throw const FormatException('SCHEME_CONTEXT');
  }
  if (v['category'] == 'career' &&
      c['curriculum'] == '2015' &&
      scheme != 'achievement') {
    throw const FormatException('CAREER_ACHIEVEMENT_ONLY');
  }
  if (!['rank5', 'rank9', 'achievement'].contains(scheme)) {
    throw const FormatException('SCHEME');
  }
  if ((c['curriculum'] == '2022' || scheme == 'achievement') &&
      v['stddev'] != null) {
    throw const FormatException('FIELD_NOT_APPLICABLE');
  }
  if (v['rank_grade'] != null &&
      (scheme == 'achievement' ||
          !integer(v['rank_grade'], 1, scheme == 'rank5' ? 5 : 9))) {
    throw const FormatException('GRADE_RANGE');
  }
  for (final k in [
    'credits',
    'units',
    'raw_score',
    'maximum_score',
    'mean',
    'stddev',
  ]) {
    final n = v[k];
    if (n != null &&
        (n is! num ||
            !n.isFinite ||
            n < 0 ||
            n > 100000 ||
            (n * 100 - (n * 100).round()).abs() > 0.0000001 ||
            (['credits', 'units', 'maximum_score'].contains(k) && n == 0))) {
      throw const FormatException('NUMERIC_RANGE');
    }
  }
  if (v['credits'] != null && v['units'] != null) {
    throw const FormatException('WEIGHT_AMBIGUOUS');
  }
  if (v['raw_score'] != null &&
      v['maximum_score'] != null &&
      (v['raw_score'] as num) > (v['maximum_score'] as num)) {
    throw const FormatException('SCORE_RANGE');
  }
  if (v['enrollment_count'] != null &&
      !integer(v['enrollment_count'], 1, 100000)) {
    throw const FormatException('ENROLLMENT_RANGE');
  }

  if (v['achievement_distribution'] != null) {
    final d = v['achievement_distribution'];
    if (d is! Map) throw const FormatException('DISTRIBUTION');
    num total = 0;
    for (final e in d.entries) {
      if (!['A', 'B', 'C', 'D', 'E'].contains(e.key) ||
          e.value is! num ||
          !(e.value as num).isFinite ||
          (e.value as num) < 0 ||
          (e.value as num) > 100) {
        throw const FormatException('DISTRIBUTION');
      }
      total += e.value as num;
    }
    if ((total - 100).abs() > 0.000001) {
      throw const FormatException('DISTRIBUTION_TOTAL');
    }
  }
  if (v['achievement'] != null &&
      !['A', 'B', 'C', 'D', 'E', 'P'].contains(v['achievement'])) {
    throw const FormatException('ACHIEVEMENT');
  }
}

/// Preview only; production renders the server numeric result. Decimal input
/// weights are converted to hundredths, and display rounds half-up to 2 places.
List<Map<String, dynamic>> gradeMetrics(Iterable<GradeCourse> courses) {
  final groups = <String, List<GradeCourse>>{};
  for (final r in courses) {
    final scheme = r.values['scheme'].toString();
    for (final key in [
      'overall',
      'grade:${r.context['grade']}',
      'term:${r.context['academic_year']}:${r.context['grade']}:${r.context['semester']}',
      'subject:${r.values['subject_group'] ?? '미분류'}',
      if (['국어', '영어', '수학', '사회', '과학'].contains(r.values['subject_group']))
        'major',
    ]) {
      groups.putIfAbsent('$scheme|$key', () => []).add(r);
    }
  }
  return groups.entries.map((e) {
    int numerator = 0, denominator = 0, eligible = 0;
    num credits = 0, units = 0;
    for (final r in e.value) {
      final v = r.values;
      credits += (v['credits'] as num?) ?? 0;
      units += (v['units'] as num?) ?? 0;
      final weight = v['credits'] ?? v['units'];
      if (v['rank_grade'] != null && weight != null) {
        final w = ((weight as num) * 100).round();
        numerator += (v['rank_grade'] as num).toInt() * w;
        denominator += w;
        eligible++;
      }
    }
    return <String, dynamic>{
      'scheme': e.key.split('|').first,
      'group': e.key.split('|').last,
      'count': e.value.length,
      'eligible_count': eligible,
      'missing_count': e.value.length - eligible,
      'credits': credits,
      'units': units,
      'average': denominator == 0
          ? null
          : ((numerator * 100 * 2 + denominator) ~/ (2 * denominator)) / 100,
      'method': 'weighted_rank_v1',
    };
  }).toList();
}

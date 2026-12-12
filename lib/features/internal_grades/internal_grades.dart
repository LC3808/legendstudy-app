import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _freezeMap(Map<String, dynamic> value) =>
    Map<String, dynamic>.unmodifiable(
      value.map((key, item) => MapEntry(key, _freeze(item))),
    );
dynamic _freeze(dynamic value) {
  if (value is Map) return _freezeMap(Map<String, dynamic>.from(value));
  if (value is List) return List<dynamic>.unmodifiable(value.map(_freeze));
  return value;
}

dynamic _canonical(dynamic value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return {for (final key in keys) key: _canonical(value[key])};
  }
  if (value is List) return value.map(_canonical).toList();
  return value;
}

class GradeCourse {
  GradeCourse({
    required this.id,
    required this.revision,
    required Map<String, dynamic> context,
    required Map<String, dynamic> values,
  }) : context = _freezeMap(context),
       values = _freezeMap(values);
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
  void dispose() {}
}

class SupabaseGradeRepository implements GradeRepository {
  SupabaseGradeRepository(this.client) : owner = client.auth.currentUser?.id {
    _auth = client.auth.onAuthStateChange.listen((event) {
      if (event.session?.user.id != owner) _invalidated = true;
    });
  }
  late final StreamSubscription<AuthState> _auth;
  bool _invalidated = false;
  @override
  void dispose() {
    _invalidated = true;
    unawaited(_auth.cancel());
  }

  final SupabaseClient client;
  @override
  final String? owner;
  void _check() {
    if (_invalidated || owner == null || owner != client.auth.currentUser?.id) {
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
  @override
  void dispose() {}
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
    final signature = jsonEncode(
      _canonical([id, expectedRevision, context, values]),
    );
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
    final old = _rows[id];
    if (old != null &&
        [
          'academic_year',
          'grade',
          'semester',
        ].any((key) => old.context[key] != context[key])) {
      throw StateError('TERM_IDENTITY_IMMUTABLE');
    }
    final replacement = (values['replaces_course_key'] as String?)
        ?.toLowerCase();
    if (replacement != null) {
      if (replacement == id ||
          !_rows.containsKey(replacement) ||
          _rows[replacement]!.context['curriculum'] != context['curriculum']) {
        throw StateError('REPLACEMENT_SCOPE');
      }
      final seen = <String>{id};
      String? target = replacement;
      while (target != null) {
        if (!seen.add(target)) throw StateError('REPLACEMENT_CYCLE');
        target = _rows[target]?.values['replaces_course_key'] as String?;
      }
      if (_rows.values.any(
        (r) => r.id != id && r.values['replaces_course_key'] == replacement,
      )) {
        throw StateError('REPLACEMENT_CONFLICT');
      }
    }
    if (_rows.values.any(
      (r) =>
          r.id != id &&
          r.values['replaces_course_key'] == id &&
          r.context['curriculum'] != context['curriculum'],
    )) {
      throw StateError('REPLACEMENT_SCOPE');
    }
    final row = GradeCourse(
      id: id,
      revision: expectedRevision + 1,
      context: Map.unmodifiable(context),
      values: normalizeGradeValues(context, values),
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

String gradeProfile(Map<String, dynamic> values) =>
    values['course_profile'] as String? ??
    switch (values['scheme']) {
      'achievement' => 'achievement_ae',
      'pass' => 'liberal_arts',
      'ungraded' => 'outside_school',
      _ => 'standard',
    };

Map<String, dynamic> normalizeGradeValues(
  Map<String, dynamic> context,
  Map<String, dynamic> values,
) {
  final rc = Map<String, dynamic>.from(
    values['recording_context'] as Map? ?? const {},
  );
  final distribution = values['achievement_distribution'] as Map?;
  return {
    ...values,
    'assessment_scheme_revision': 2,
    'course_profile': gradeProfile(values),
    'completion_status': values['completion_status'] ?? 'unknown',
    'recording_context': {
      ...rc,
      'document_kind': rc['document_kind'] ?? 'internal_report',
      'delivery': rc['delivery'] ?? 'regular',
      'record_academic_year':
          rc['record_academic_year'] ?? context['academic_year'],
    },
    if (values['replaces_course_key'] != null)
      'replaces_course_key': (values['replaces_course_key'] as String)
          .toLowerCase(),
    'distribution_validation': distribution == null
        ? 'absent'
        : context['curriculum'] == '2022'
        ? (distribution.length == 5 ? 'rounded_complete' : 'incomplete')
        : 'exact_total',
  };
}

void validateGrade(Map<String, dynamic> c, Map<String, dynamic> v) {
  Never fail(String code) => throw FormatException(code);
  bool integer(dynamic n, int lo, int hi) =>
      n is num && n.isFinite && n == n.roundToDouble() && n >= lo && n <= hi;
  if (!integer(c['entry_year'], 1900, 2200) ||
      !integer(c['academic_year'], 1900, 2200) ||
      !integer(c['grade'], 1, 3) ||
      !integer(c['semester'], 1, 2)) {
    fail('ACADEMIC_CONTEXT');
  }
  for (final k in ['school_office', 'school_code', 'curriculum']) {
    if (c[k] is! String ||
        (c[k] as String).trim().isEmpty ||
        (c[k] as String).trim().length > 64) {
      fail('ACADEMIC_CONTEXT');
    }
  }
  if ((c['academic_year'] as num) < (c['entry_year'] as num)) {
    fail('ACADEMIC_CONTEXT');
  }
  if (v['subject_name'] is! String ||
      (v['subject_name'] as String).trim().isEmpty ||
      (v['subject_name'] as String).trim().length > 100) {
    fail('SUBJECT_REQUIRED');
  }
  final scheme = v['scheme'];
  if (!['rank5', 'rank9', 'achievement', 'pass', 'ungraded'].contains(scheme)) {
    fail('SCHEME');
  }
  if (!['2015', '2022'].contains(c['curriculum'])) {
    fail('UNSUPPORTED_CURRICULUM');
  }
  if (v['course_profile'] != null && v['course_profile'] is! String) {
    fail('COURSE_PROFILE');
  }
  final profile = gradeProfile(v);
  final rawContext = v['recording_context'];
  if (rawContext != null && rawContext is! Map) fail('RECORDING_CONTEXT');
  final rc = rawContext as Map? ?? const <String, dynamic>{};
  final delivery = rc['delivery'] ?? 'regular';
  final doc = rc['document_kind'] ?? 'internal_report';
  if (!['regular', 'joint', 'online', 'outside'].contains(delivery) ||
      !['student_record', 'internal_report'].contains(doc)) {
    fail('RECORDING_CONTEXT');
  }
  if (rc['record_academic_year'] != null &&
      rc['record_academic_year'] != c['academic_year']) {
    fail('RECORDING_CONTEXT');
  }
  for (final k in ['exception_evidence', 'notes']) {
    if (rc[k] != null &&
        (rc[k] is! String || (rc[k] as String).length > 1000)) {
      fail('RECORDING_CONTEXT');
    }
  }
  final evidence = (rc['exception_evidence'] as String? ?? '').trim();
  if (((c['entry_year'] as num) >= 2025) != (c['curriculum'] == '2022') &&
      evidence.isEmpty) {
    fail('COHORT_REVIEW_REQUIRED');
  }
  if ((c['academic_year'] as num) < (c['curriculum'] == '2022' ? 2025 : 2018)) {
    fail('RECORDING_YEAR_UNSUPPORTED');
  }
  if (scheme == 'rank5' && c['curriculum'] != '2022' ||
      scheme == 'rank9' && c['curriculum'] != '2015') {
    fail('SCHEME_CONTEXT');
  }
  if (!((['rank5', 'rank9'].contains(scheme) && profile == 'standard') ||
      (scheme == 'achievement' &&
          ['achievement_ae', 'achievement_ac'].contains(profile)) ||
      (scheme == 'pass' && profile == 'liberal_arts') ||
      (scheme == 'ungraded' && profile == 'outside_school'))) {
    fail('COURSE_PROFILE');
  }
  if (v['category'] == 'career' &&
      c['curriculum'] == '2015' &&
      scheme != 'achievement') {
    fail('CAREER_ACHIEVEMENT_ONLY');
  }
  if ((profile == 'achievement_ae' && c['curriculum'] == '2022' ||
          ['joint', 'online'].contains(delivery)) &&
      evidence.isEmpty) {
    fail('EXCEPTION_EVIDENCE_REQUIRED');
  }
  if (['joint', 'online'].contains(delivery) &&
      ['rank5', 'rank9'].contains(scheme)) {
    fail('DELIVERY_RANK_NOT_RECORDED');
  }
  if ((delivery == 'outside') != (profile == 'outside_school')) {
    fail('COURSE_PROFILE');
  }
  if (v['replaces_course_key'] != null &&
      (v['replaces_course_key'] is! String ||
          !RegExp(
            r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
          ).hasMatch(v['replaces_course_key'] as String))) {
    fail('REPLACEMENT_KEY');
  }
  final completion = v['completion_status'] ?? 'unknown';
  if (![
    'unknown',
    'completed',
    'not_taken',
    'not_completed',
    'retaken',
    'substituted',
  ].contains(completion)) {
    fail('COMPLETION_STATUS');
  }
  if (['retaken', 'substituted'].contains(completion) &&
      v['replaces_course_key'] == null) {
    fail('REPLACEMENT_REQUIRED');
  }
  if (v['replaces_course_key'] != null &&
      !['retaken', 'substituted'].contains(completion)) {
    fail('REPLACEMENT_STATUS');
  }
  if (v['completion_mark'] != null &&
      (scheme != 'pass' ||
          v['completion_mark'] != 'P' ||
          ['not_taken', 'not_completed'].contains(completion))) {
    fail('COMPLETION_MARK');
  }
  if ((c['curriculum'] == '2022' || profile != 'standard') &&
      v['stddev'] != null) {
    fail('FIELD_NOT_APPLICABLE');
  }
  if (v['rank_grade'] != null &&
      (!['rank5', 'rank9'].contains(scheme) ||
          !integer(v['rank_grade'], 1, scheme == 'rank5' ? 5 : 9))) {
    fail('GRADE_RANGE');
  }
  for (final k in [
    'credits',
    'units',
    'earned_credits',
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
      fail('NUMERIC_RANGE');
    }
  }
  if (v['credits'] != null && v['units'] != null) fail('WEIGHT_AMBIGUOUS');
  if (v['earned_credits'] != null &&
      v['credits'] != null &&
      (v['earned_credits'] as num) > (v['credits'] as num)) {
    fail('EARNED_CREDITS_RANGE');
  }
  if (v['raw_score'] != null &&
      v['maximum_score'] != null &&
      (v['raw_score'] as num) > (v['maximum_score'] as num)) {
    fail('SCORE_RANGE');
  }
  if (v['enrollment_count'] != null) {
    if (!integer(v['enrollment_count'], 1, 100000)) fail('ENROLLMENT_RANGE');
    if (c['curriculum'] == '2022' &&
        (v['enrollment_count'] as num) <= 5 &&
        scheme == 'rank5' &&
        v['rank_grade'] == null &&
        evidence.isEmpty) {
      fail('EXCEPTION_EVIDENCE_REQUIRED');
    }
  }
  if (v['achievement'] != null &&
      (!['A', 'B', 'C', 'D', 'E'].contains(v['achievement']) ||
          profile == 'achievement_ac' &&
              !['A', 'B', 'C'].contains(v['achievement']))) {
    fail('ACHIEVEMENT');
  }
  if (['achievement_ac', 'liberal_arts', 'outside_school'].contains(profile)) {
    for (final k in [
      'raw_score',
      'maximum_score',
      'mean',
      'stddev',
      'enrollment_count',
      'rank_grade',
      'achievement_distribution',
    ]) {
      if (v[k] != null) fail('FIELD_NOT_APPLICABLE');
    }
  }
  if (['liberal_arts', 'outside_school'].contains(profile) &&
      v['achievement'] != null) {
    fail('FIELD_NOT_APPLICABLE');
  }
  if (completion == 'not_taken' ||
      completion == 'not_completed' && doc == 'student_record') {
    for (final k in [
      'credits',
      'units',
      'earned_credits',
      'raw_score',
      'maximum_score',
      'mean',
      'stddev',
      'enrollment_count',
      'rank_grade',
      'achievement',
      'achievement_distribution',
      'completion_mark',
    ]) {
      if (v[k] != null) fail('COMPLETION_FIELDS_NOT_RECORDED');
    }
  }
  final d = v['achievement_distribution'];
  if (d != null) {
    if (d is! Map || d.isEmpty) fail('DISTRIBUTION');
    num total = 0;
    for (final e in d.entries) {
      final n = e.value;
      final precision = c['curriculum'] == '2022' ? 10 : 100;
      if (!['A', 'B', 'C', 'D', 'E'].contains(e.key) ||
          n is! num ||
          !n.isFinite ||
          n < 0 ||
          n > 100 ||
          (n * precision - (n * precision).round()).abs() > 0.0000001) {
        fail('DISTRIBUTION');
      }
      total += n;
    }
    if (c['curriculum'] == '2022') {
      if (d.length == 5 && (total - 100).abs() > 0.2500001 ||
          d.length < 5 && total > 100.2500001) {
        fail('DISTRIBUTION_TOTAL');
      }
    } else if ((total - 100).abs() > 0.000001) {
      fail('DISTRIBUTION_TOTAL');
    }
  }
  if (jsonEncode(c).length > 4096 || jsonEncode(v).length > 8192) {
    fail('INPUT_TOO_LARGE');
  }
}

/// Preview only; production renders the server numeric result. Decimal input
/// weights are converted to hundredths, and display rounds half-up to 2 places.
List<Map<String, dynamic>> gradeMetrics(Iterable<GradeCourse> courses) {
  final groups = <String, List<GradeCourse>>{};
  final rows = courses.toList();
  final replaced = rows
      .map((r) => r.values['replaces_course_key'])
      .whereType<String>()
      .toSet();
  for (final r in rows) {
    if (replaced.contains(r.id) ||
        [
          'not_taken',
          'not_completed',
        ].contains(r.values['completion_status'])) {
      continue;
    }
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
      'group': e.key.substring(e.key.indexOf('|') + 1),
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

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'internal_grades.dart';

/// Explicit isolated preview transport. Production never selects this class.
/// Uses the same RPC names and parameter/response contracts as Supabase.
class ReviewGradeRepository implements GradeRepository {
  ReviewGradeRepository(String url, {http.Client? client})
    : base = Uri.parse(url),
      _client = client ?? http.Client() {
    if (base.scheme != 'http' ||
        !['127.0.0.1', 'localhost', '10.0.2.2'].contains(base.host) ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        (base.path.isNotEmpty && base.path != '/')) {
      throw ArgumentError(
        'Only the isolated loopback review server is allowed',
      );
    }
  }
  final Uri base;
  final http.Client _client;
  bool _closed = false;
  @override
  String get owner => '00000000-0000-0000-0000-000000000001';

  Future<dynamic> _call(
    String name, [
    Map<String, dynamic> params = const {},
  ]) async {
    if (_closed) throw StateError('ACCOUNT_CHANGED');
    final request = http.Request('POST', base.resolve('/rpc/$name'))
      ..followRedirects = false
      ..headers.addAll({
        'Content-Type': 'application/json',
        'X-Lab-Review': 'synthetic-review-only',
      })
      ..body = jsonEncode(params);
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 35));
    if (_closed) throw StateError('ACCOUNT_CHANGED');
    if (response.statusCode >= 300 && response.statusCode < 400) {
      throw StateError('REVIEW_SERVER_REDIRECT');
    }
    final body = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw StateError(
        body is Map ? '${body['error']}' : 'REVIEW_SERVER_ERROR',
      );
    }
    return body;
  }

  @override
  Future<List<GradeCourse>> saveBatch({
    required String requestId,
    required List<GradeSaveInput> items,
  }) async =>
      ((await _call('internal_grade_save_batch', {
            'p_request': requestId,
            'p_items': items.map((i) => i.toJson()).toList(),
          })) as List)
          .map((r) => GradeCourse.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
  @override
  Future<GradeDraft> getDraft() async => GradeDraft.fromJson(
    Map<String, dynamic>.from(await _call('internal_grade_draft_get') as Map),
  );
  @override
  Future<GradeDraft> saveDraft({
    required int expectedRevision,
    required String requestId,
    required Map<String, dynamic> payload,
  }) async => GradeDraft.fromJson(
    Map<String, dynamic>.from(
      await _call('internal_grade_draft_save', {
        'p_request': requestId,
        'p_expected': expectedRevision,
        'p_payload': payload,
      }) as Map,
    ),
  );
  @override
  Future<GradeDraft> removeDraft({
    required int expectedRevision,
    required String requestId,
  }) async => GradeDraft.fromJson(
    Map<String, dynamic>.from(
      await _call('internal_grade_draft_remove', {
        'p_request': requestId,
        'p_expected': expectedRevision,
      }) as Map,
    ),
  );

  @override
  Future<List<GradeCourse>> list() async =>
      ((await _call('internal_grade_list')) as List)
          .map((r) => GradeCourse.fromJson(Map<String, dynamic>.from(r as Map)))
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
          .map((r) => Map<String, dynamic>.from(r as Map))
          .toList();

  @override
  void dispose() {
    _closed = true;
    _client.close();
  }
}

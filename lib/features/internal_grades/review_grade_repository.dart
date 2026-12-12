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
    final response = await _client
        .post(
          base.resolve('/rpc/$name'),
          headers: {
            'Content-Type': 'application/json',
            'X-Lab-Review': 'synthetic-review-only',
          },
          body: jsonEncode(params),
        )
        .timeout(const Duration(seconds: 35));
    if (_closed) throw StateError('ACCOUNT_CHANGED');
    final body = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw StateError(
        body is Map ? '${body['error']}' : 'REVIEW_SERVER_ERROR',
      );
    }
    return body;
  }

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
          })
          as Map,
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

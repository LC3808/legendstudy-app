import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> admissionSnapshot(Map<String, dynamic> value) =>
    Map.unmodifiable(value.map((k, v) => MapEntry(k, _freeze(v))));
dynamic _freeze(dynamic value) {
  if (value is Map) return admissionSnapshot(Map<String, dynamic>.from(value));
  if (value is List) return List<dynamic>.unmodifiable(value.map(_freeze));
  return value;
}

class AdmissionCatalog {
  AdmissionCatalog(Map<String, dynamic> json) : data = admissionSnapshot(json);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  String get universityId => data['university_id'] as String;
  String get university => data['university_name'] as String;
  // Display only: an unresolved university scope is never assigned a campus.
  String get campus =>
      data['campus'] as String? ??
      data['campus_display_label'] as String? ??
      '캠퍼스 미확인';
  String get campusDisplay => data['campus'] == null ? campus : '$campus캠퍼스';
  bool get nextSemesterSupported => data['next_semester_supported'] != false;
  String get unit => data['unit'] as String;
  String get track => data['track'] as String;
  int get year => (data['admission_year'] as num).toInt();
  int get rankScale => (data['rank_scale'] as num).toInt();
  String get curriculum => data['curriculum'] as String;
  Map<String, dynamic> get source =>
      Map<String, dynamic>.from(data['source'] as Map? ?? {});
  String get title => '$university · $campus';
  String get subtitle => '$year학년도 · $unit · $track';
}

class AdmissionGoal {
  AdmissionGoal(Map<String, dynamic> json) : data = admissionSnapshot(json);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  int get revision => (data['revision'] as num).toInt();
  String get catalogId => data['catalog_id'] as String;
  AdmissionCatalog get catalog =>
      AdmissionCatalog(Map<String, dynamic>.from(data['catalog'] as Map));
}

class AdmissionScenario {
  AdmissionScenario(Map<String, dynamic> json) : data = admissionSnapshot(json);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  int get revision => (data['revision'] as num).toInt();
  String get catalogId => data['catalog_id'] as String;
  Map<String, dynamic> get payload =>
      Map<String, dynamic>.from(data['payload'] as Map);
  List<Map<String, dynamic>> get baselineRevisions => [
    for (final row in data['baseline_revisions'] as List? ?? [])
      Map<String, dynamic>.from(row as Map),
  ];
}

class AdmissionAnalysis {
  AdmissionAnalysis(Map<String, dynamic> json) : data = admissionSnapshot(json);
  final Map<String, dynamic> data;
  Map<String, dynamic> get actual =>
      Map<String, dynamic>.from(data['actual'] as Map? ?? {});
  Map<String, dynamic>? get scenario => data['scenario'] is Map
      ? Map<String, dynamic>.from(data['scenario'] as Map)
      : null;
  List<Map<String, dynamic>> get improvements => [
    for (final row in data['improvements'] as List? ?? [])
      Map<String, dynamic>.from(row as Map),
  ];
  Map<String, dynamic> get csat =>
      Map<String, dynamic>.from((data['csat'] ?? actual['csat']) as Map? ?? {});
}

abstract class AdmissionRepository {
  String? get owner;
  bool get preview => false;
  Future<List<AdmissionCatalog>> catalog();
  Future<List<AdmissionGoal>> goals();
  Future<AdmissionGoal> saveGoal({
    required String id,
    required int expectedRevision,
    required String requestId,
    required String catalogId,
  });
  Future<void> removeGoal({
    required String id,
    required int expectedRevision,
    required String requestId,
  });
  Future<List<AdmissionScenario>> scenarios(String catalogId);
  Future<AdmissionScenario> saveScenario({
    required String id,
    required int expectedRevision,
    required String requestId,
    required String catalogId,
    required Map<String, dynamic> payload,
  });
  Future<void> removeScenario({
    required String id,
    required int expectedRevision,
    required String requestId,
  });
  Future<AdmissionAnalysis> analyze(
    String catalogId, {
    Map<String, dynamic>? scenario,
    Map<String, dynamic>? csat,
  });
  void dispose();
}

/// APP and WEB share SQL goal contracts and the same authenticated rule service.
/// No client-side conversion engine or predicted admission probability exists.
class ServerAdmissionRepository extends AdmissionRepository {
  ServerAdmissionRepository.production(
    SupabaseClient client, {
    required String serviceUrl,
    http.Client? transport,
  }) : _supabase = client,
       _http = transport ?? http.Client(),
       owner = client.auth.currentUser?.id,
       _base = serviceUrl.isEmpty ? null : Uri.parse(serviceUrl),
       preview = false {
    if (_base != null &&
        (_base.scheme != 'https' ||
            _base.host.isEmpty ||
            _base.userInfo.isNotEmpty ||
            _base.hasQuery ||
            _base.hasFragment)) {
      throw ArgumentError(
        'Admissions service requires a configured HTTPS origin',
      );
    }
    _auth = client.auth.onAuthStateChange.listen((e) {
      if (e.session?.user.id != owner) _invalid = true;
    });
  }
  ServerAdmissionRepository.review(String url, {http.Client? transport})
    : _supabase = null,
      _http = transport ?? http.Client(),
      owner = '00000000-0000-0000-0000-000000000001',
      _base = Uri.parse(url),
      preview = true {
    if (_base!.scheme != 'http' ||
        !['127.0.0.1', 'localhost', '10.0.2.2'].contains(_base.host) ||
        _base.userInfo.isNotEmpty ||
        _base.hasQuery ||
        _base.hasFragment ||
        !['', '/'].contains(_base.path)) {
      throw ArgumentError('Only explicit isolated loopback preview is allowed');
    }
  }
  final SupabaseClient? _supabase;
  final http.Client _http;
  final Uri? _base;
  StreamSubscription<AuthState>? _auth;
  bool _invalid = false;
  @override
  final String? owner;
  @override
  final bool preview;
  void _check() {
    if (_invalid ||
        owner == null ||
        (!preview && _supabase?.auth.currentUser?.id != owner)) {
      throw StateError('ACCOUNT_CHANGED');
    }
  }

  Future<dynamic> _call(
    String name, [
    Map<String, dynamic> params = const {},
  ]) async {
    _check();
    final snapshot = admissionSnapshot(params);
    if (!preview && name != 'internal_admissions_analyze') {
      if (name == 'internal_admissions_goal_save' &&
          params['p_expected'] == 0) {
        await _supabase!
            .from('profiles')
            .upsert({'id': owner}, onConflict: 'id', ignoreDuplicates: true);
        _check();
      }
      final result = await _supabase!.rpc<dynamic>(name, params: snapshot);
      _check();
      return result;
    }
    if (_base == null) throw StateError('ADMISSIONS_SERVICE_UNAVAILABLE');
    final token = _supabase?.auth.currentSession?.accessToken;
    if (!preview && (token == null || token.isEmpty)) {
      throw StateError('AUTH_REQUIRED');
    }
    final request = http.Request('POST', _base.resolve('/rpc/$name'))
      ..followRedirects = false;
    request.headers.addAll({
      'Content-Type': 'application/json',
      if (preview) 'X-Lab-Review': 'synthetic-review-only',
      if (!preview) 'Authorization': 'Bearer $token',
    });
    request.body = jsonEncode(snapshot);
    final response = await http.Response.fromStream(
      await _http.send(request).timeout(const Duration(seconds: 35)),
    ).timeout(const Duration(seconds: 35));
    _check();
    if (response.statusCode >= 300 && response.statusCode < 400) {
      throw StateError('REDIRECT_REJECTED');
    }
    final data = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw StateError(
        data is Map
            ? '${data['error'] ?? data['code'] ?? 'ADMISSIONS_UNAVAILABLE'}'
            : 'ADMISSIONS_UNAVAILABLE',
      );
    }
    return data;
  }

  @override
  Future<List<AdmissionCatalog>> catalog() async => [
    for (final row in await _call('internal_admissions_catalog') as List)
      AdmissionCatalog(Map<String, dynamic>.from(row as Map)),
  ];
  @override
  Future<List<AdmissionGoal>> goals() async => [
    for (final row in await _call('internal_admissions_goal_list') as List)
      AdmissionGoal(Map<String, dynamic>.from(row as Map)),
  ];
  @override
  Future<AdmissionGoal> saveGoal({
    required String id,
    required int expectedRevision,
    required String requestId,
    required String catalogId,
  }) async => AdmissionGoal(
    Map<String, dynamic>.from(
      await _call('internal_admissions_goal_save', {
        'p_id': id,
        'p_expected': expectedRevision,
        'p_request': requestId,
        'p_catalog_id': catalogId,
      }) as Map,
    ),
  );
  @override
  Future<void> removeGoal({
    required String id,
    required int expectedRevision,
    required String requestId,
  }) async {
    await _call('internal_admissions_goal_remove', {
      'p_id': id,
      'p_expected': expectedRevision,
      'p_request': requestId,
    });
  }

  @override
  Future<List<AdmissionScenario>> scenarios(String catalogId) async => [
    for (final row in await _call('internal_admissions_scenario_list', {
      'p_catalog_id': catalogId,
    }) as List)
      AdmissionScenario(Map<String, dynamic>.from(row as Map)),
  ];
  @override
  Future<AdmissionScenario> saveScenario({
    required String id,
    required int expectedRevision,
    required String requestId,
    required String catalogId,
    required Map<String, dynamic> payload,
  }) async => AdmissionScenario(
    Map<String, dynamic>.from(
      await _call('internal_admissions_scenario_save', {
        'p_id': id,
        'p_expected': expectedRevision,
        'p_request': requestId,
        'p_catalog_id': catalogId,
        'p_payload': payload,
      }) as Map,
    ),
  );
  @override
  Future<void> removeScenario({
    required String id,
    required int expectedRevision,
    required String requestId,
  }) async {
    await _call('internal_admissions_scenario_remove', {
      'p_id': id,
      'p_expected': expectedRevision,
      'p_request': requestId,
    });
  }

  @override
  Future<AdmissionAnalysis> analyze(
    String catalogId, {
    Map<String, dynamic>? scenario,
    Map<String, dynamic>? csat,
  }) async => AdmissionAnalysis(
    Map<String, dynamic>.from(
      await _call('internal_admissions_analyze', {
        'p_catalog_id': catalogId,
        'p_scenario': scenario,
        'p_csat': csat,
      }) as Map,
    ),
  );
  @override
  void dispose() {
    _invalid = true;
    unawaited(_auth?.cancel());
    _http.close();
  }
}

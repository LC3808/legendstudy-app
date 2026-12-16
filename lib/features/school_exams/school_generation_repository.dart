import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;

import 'school_exam_generation.dart';
import 'school_exams.dart';

class SchoolGenerationSource {
  SchoolGenerationSource(Map<String, dynamic> json)
    : data = Map<String, dynamic>.unmodifiable(json);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  String get text => data['text'] as String;
  int get number => data['number'] as int;
  String get subject => data['subject'] as String;
  Map<String, dynamic> reference() => {
    'id': id,
    'revision': data['revision'],
    'content_revision': data['content_revision'],
    'rights_revision': (data['rights'] as Map)['revision'],
    'sha256': data['sha256'],
  };
}

class SchoolGenerationJob {
  SchoolGenerationJob(Map<String, dynamic> json)
    : data = Map<String, dynamic>.unmodifiable(json);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  String get state => data['state'] as String;
  bool get canRetry => data['retry_allowed'] == true;
  String get label => switch (state) {
    'queued' => '생성 대기',
    'running' => '응용 문제 생성 중',
    'validating' => '정답·해설 확인 중',
    'completed' => '정답·해설 확인 완료',
    'failed' => '문항 검증에 실패했어요',
    'reconciling' => '처리 결과를 확인하고 있어요',
    'revoked' => '원본이 변경되어 결과를 닫았어요',
    _ => '작업 상태를 확인해 주세요',
  };
}

abstract class SchoolGenerationRepository {
  bool get preview => false;
  bool get multiSubject => false;
  bool get enabled => false;
  Future<List<SchoolGenerationSource>> sources();
  Future<SchoolGenerationJob> submit(Map<String, dynamic> request);
  Future<SchoolGenerationJob> status(String id);
  Future<SchoolGenerationJob> run(String id);
  Future<SchoolGenerationJob> retry(String id);
  Future<SchoolExamGenerationResult> result(String id);
  void dispose() {}
}

/// No operational capability is implied. Callers must deliberately inject the
/// loopback review adapter; there is no default paid/provider execution route.
class UnavailableSchoolGenerationRepository extends SchoolGenerationRepository {
  Never _off() => throw StateError('GENERATION_UNAVAILABLE');
  @override
  Future<List<SchoolGenerationSource>> sources() async => _off();
  @override
  Future<SchoolGenerationJob> submit(Map<String, dynamic> request) async =>
      _off();
  @override
  Future<SchoolGenerationJob> status(String id) async => _off();
  @override
  Future<SchoolGenerationJob> run(String id) async => _off();
  @override
  Future<SchoolGenerationJob> retry(String id) async => _off();
  @override
  Future<SchoolExamGenerationResult> result(String id) async => _off();
}

class ReviewSchoolGenerationRepository extends SchoolGenerationRepository {
  ReviewSchoolGenerationRepository(
    String url, {
    http.Client? transport,
    this.multiSubject = false,
  }) : _base = Uri.parse(url),
       _http = transport ?? http.Client() {
    if (_base.scheme != 'http' ||
        !['127.0.0.1', 'localhost', '10.0.2.2'].contains(_base.host) ||
        _base.userInfo.isNotEmpty ||
        _base.hasQuery ||
        _base.hasFragment ||
        !['', '/'].contains(_base.path)) {
      throw ArgumentError(
        'School generation review requires a loopback origin',
      );
    }
  }
  @override
  final bool multiSubject;
  final Uri _base;
  final http.Client _http;
  bool _disposed = false;
  @override
  bool get preview => true;
  @override
  bool get enabled => !_disposed;
  void _active() {
    if (_disposed) throw StateError('REPOSITORY_DISPOSED');
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> payload,
  ) async {
    _active();
    final response = await _http
        .post(
          _base.resolve('/school-generation/${multiSubject ? 'v2/' : ''}$path'),
          headers: {
            'Content-Type': 'application/json',
            'X-Lab-Review': 'synthetic-review-only',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 30));
    _active();
    if (response.bodyBytes.length > 2 * 1024 * 1024) {
      throw const FormatException('GENERATION_RESPONSE_LIMIT');
    }
    final value =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw StateError(value['error']?.toString() ?? 'GENERATION_FAILED');
    }
    return value;
  }

  @override
  Future<List<SchoolGenerationSource>> sources() async {
    final value = await _post('catalog', {});
    if (value['enabled'] != true ||
        value['synthetic'] != true ||
        value['production_ready'] != false) {
      throw StateError('GENERATION_UNAVAILABLE');
    }
    return [
      for (final v in value['sources'] as List)
        SchoolGenerationSource(Map<String, dynamic>.from(v as Map)),
    ];
  }

  @override
  Future<SchoolGenerationJob> submit(Map<String, dynamic> request) async =>
      SchoolGenerationJob(await _post('jobs', request));
  Future<SchoolGenerationJob> _job(String id, String action) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('INVALID_JOB_ID');
    }
    return SchoolGenerationJob(await _post('jobs/$id/$action', {}));
  }

  @override
  Future<SchoolGenerationJob> status(String id) => _job(id, 'status');
  @override
  Future<SchoolGenerationJob> run(String id) => _job(id, 'run');
  @override
  Future<SchoolGenerationJob> retry(String id) => _job(id, 'retry');
  @override
  Future<SchoolExamGenerationResult> result(String id) async {
    if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('INVALID_JOB_ID');
    }
    return decodeSchoolGenerationResult(await _post('jobs/$id/result', {}));
  }

  @override
  void dispose() {
    _disposed = true;
    _http.close();
  }
}

SchoolExamGenerationResult decodeSchoolGenerationResult(
  Map<String, dynamic> value,
) {
  final validation = value['validation'] as Map?;
  final linear =
      value['review_status'] == 'private_validation_passed' &&
      validation?['status'] == 'passed' &&
      validation?['checker'] == 'independent-linear-exact-v1';
  final authored =
      value['review_status'] == 'private_fixture_review' &&
      value['content_contract'] == 'school-content-v2' &&
      validation?['status'] == 'fixture_checked' &&
      validation?['model_semantic'] == 'not_run' &&
      validation?['publication_allowed'] == false &&
      validation?['checker'] == 'school-content-structural-reference-v2';
  if (value['domain'] != 'school_exam' ||
      value['schema_version'] != 1 ||
      value['synthetic'] != true ||
      value['publication'] != 'private_review_only' ||
      !(linear || authored)) {
    throw const FormatException('GENERATION_VALIDATION_REQUIRED');
  }
  final documents = value['documents'] as List;
  if (documents.length != 2) {
    throw const FormatException('SEPARATE_PDFS_REQUIRED');
  }
  SchoolExamGeneratedPdf document(String role, SchoolExamPdfRole type) {
    final json = Map<String, dynamic>.from(
      documents.where((d) => d['role'] == role).single as Map,
    );
    final encoded = json['data_base64'] as String;
    if (encoded.length > 1500000) {
      throw const FormatException('GENERATION_RESPONSE_LIMIT');
    }
    final bytes = base64Decode(encoded);
    if (json['byte_size'] != bytes.length ||
        json['mime'] != 'application/pdf') {
      throw const FormatException('INVALID_GENERATED_PDF');
    }
    return SchoolExamGeneratedPdf(
      role: type,
      sha256: json['sha256'] as String,
      file: SchoolExamFile(
        json['name'] as String,
        bytes,
        json['mime'] as String,
        json['page_count'] as int,
        role: role,
      ),
    );
  }

  final result = SchoolExamGenerationResult(
    generationId: value['generation_id'] as String,
    engineVersion: value['engine_version'] as String,
    synthetic: true,
    question: document('question', SchoolExamPdfRole.question),
    answerExplanation: document(
      'answer_explanation',
      SchoolExamPdfRole.answerExplanation,
    ),
    items: [
      for (final i in value['items'] as List)
        SchoolExamGeneratedItem(
          id: i['id'] as String,
          number: i['number'] as int,
          questionPage: i['question_page'] as int,
          answerPage: i['answer_page'] as int,
          sources: [
            for (final s in i['sources'] as List)
              SchoolExamSourceReference(
                occurrenceId: s['occurrence_id'] as String,
                revision: s['revision'] as int,
                sha256: s['sha256'] as String,
                page: s['page'] as int,
              ),
          ],
        ),
    ],
  );
  result.validate();
  return result;
}

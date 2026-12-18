import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'school_exam_synthetic_pdf.dart';

// Comparison keys never replace the original subject on a submission.
String examSubjectKey(String label) => label
    .toLowerCase()
    .replaceAll(RegExp(r'[\s·ㆍ・]+'), '')
    .replaceAll(RegExp('[Ⅰⅰ]'), '1')
    .replaceAll(RegExp('[Ⅱⅱ]'), '2');

bool supportsExamGeneration(String label) =>
    RegExp(r'^(공통)?(국어|영어|수학)[ⅠⅡ12]?$')
        .hasMatch(label.replaceAll(RegExp(r'\s+'), ''));

Iterable<String> examSubjects(String query, Iterable<String> names) sync* {
  final seen = <String>{};
  final filter = examSubjectKey(query);
  for (final name in names) {
    final k = examSubjectKey(name);
    if (k.isNotEmpty && k.contains(filter) && seen.add(k)) yield name.trim();
  }
}

class SchoolExamFile {
  SchoolExamFile(
    this.name,
    this.bytes,
    this.mime,
    this.pageCount, {
    this.role = 'question',
  });
  final String role;
  String get roleLabel =>
      const {
        'question': '문제지',
        'lesson': '개인 수업 자료',
        'answer': '정답표',
        'explanation': '해설',
        'answer_explanation': '정답·해설',
      }[role] ??
      '자료';
  final String name, mime;
  final Uint8List bytes;
  final int pageCount;
  String get hash => sha256.convert(bytes).toString();
  bool get isPdf => mime == 'application/pdf';
  static Future<SchoolExamFile> inspect(String name, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
      throw const FormatException('파일은 20MB 이하로 선택해 주세요.');
    }
    final pdf =
        bytes.length > 5 && String.fromCharCodes(bytes.take(5)) == '%PDF-';
    if (pdf) {
      final doc = await PdfDocument.openData(bytes, sourceName: name);
      try {
        if (doc.isEncrypted || doc.pages.isEmpty || doc.pages.length > 40) {
          throw const FormatException('암호 없는 40쪽 이하 PDF를 선택해 주세요.');
        }
        return SchoolExamFile(name, bytes, 'application/pdf', doc.pages.length);
      } finally {
        doc.dispose();
      }
    }
    final png =
        bytes.length > 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71;
    final jpeg =
        bytes.length > 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) throw const FormatException('JPEG, PNG 또는 PDF만 지원해요.');
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      if (descriptor.width * descriptor.height > 40000000) {
        throw const FormatException('이미지 해상도가 너무 커요.');
      }
    } finally {
      descriptor.dispose();
      buffer.dispose();
    }
    return SchoolExamFile(name, bytes, png ? 'image/png' : 'image/jpeg', 1);
  }
}

const lessonKinds = {
  'print': '유인물·프린트',
  'textbook': '교과서',
  'activity': '학습 활동지',
  'supplement': '부교재',
  'scope': '시험 범위 안내',
  'answer': '정답지',
};

class SchoolExamDraft {
  SchoolExamDraft({
    required this.metadata,
    required this.files,
    this.role = 'question',
    String? requestId,
  }) : requestId = requestId ?? const Uuid().v4();
  final Map<String, dynamic> metadata;
  final List<SchoolExamFile> files;
  final String role, requestId;
  void validate() {
    if (role == 'lesson') {
      final kinds = metadata['kinds'];
      if ((metadata['subject']?.toString().trim() ?? '').isEmpty ||
          kinds is! List<String> ||
          kinds.length != files.length ||
          kinds.any((kind) => !lessonKinds.containsKey(kind))) {
        throw const FormatException('과목과 수업 자료 유형을 확인해 주세요.');
      }
    } else {
      for (final key in [
        'office_code',
        'school_code',
        'school_name',
        'exam_name',
        'subject',
        'curriculum',
      ]) {
        if ((metadata[key]?.toString().trim() ?? '').isEmpty) {
          throw const FormatException('시험 정보를 모두 확인해 주세요.');
        }
      }
      if (![
        'midterm',
        'final',
        'performance',
        'other',
      ].contains(metadata['exam_type'])) {
        throw const FormatException('시험 유형을 확인해 주세요.');
      }
    }
    if (!['question', 'answer', 'explanation', 'lesson'].contains(role) ||
        files.isEmpty ||
        files.length > 40 ||
        files.fold<int>(0, (s, f) => s + f.pageCount) > 40 ||
        files.fold<int>(0, (s, f) => s + f.bytes.length) > 80 * 1024 * 1024) {
      throw const FormatException('자료는 총 40쪽, 80MB 이하로 등록해 주세요.');
    }
    if (files.map((f) => f.hash).toSet().length != files.length) {
      throw const FormatException('같은 파일이 중복되어 있어요.');
    }
    if (role == 'lesson') return;
    final year = metadata['academic_year'],
        grade = metadata['grade'],
        semester = metadata['semester'];
    if (year is! int ||
        year < 2000 ||
        year > 2200 ||
        grade is! int ||
        grade < 1 ||
        grade > 3 ||
        semester is! int ||
        semester < 1 ||
        semester > 2) {
      throw const FormatException('학년도·학년·학기를 확인해 주세요.');
    }
  }
}

class SchoolExamRecord {
  SchoolExamRecord(this.data);
  final Map<String, dynamic> data;
  String get id => data['id'] as String;
  int get revision => (data['revision'] as num?)?.toInt() ?? 1;
  String get title => data['exam_name'] as String? ?? '시험지';
  String get school => data['school_name'] as String? ?? '';
  String get subject => data['subject'] as String? ?? '';
  bool get synthetic => data['synthetic'] == true;
  String get roleLabel =>
      data['missing_page'] == true || data['contribution'] == 'missing_page'
      ? '누락 페이지'
      : const {
              'question': '문제지',
              'lesson': '개인 수업 자료',
              'answer': '정답표',
              'explanation': '해설',
            }[data['material_role']] ??
            '시험 자료';
  String get status => data['status'] as String? ?? 'quarantined';
  bool get canWithdraw => data['can_withdraw'] == true;
  String get statusLabel =>
      {
        'uploading': '업로드 중',
        'review_pending': '검수 대기',
        'quarantined': '파일·개인정보 확인 대기',
        'approved': '공개 검수 완료',
        'withdrawn': '철회됨',
      }[status] ??
      status;
}

abstract class SchoolExamRepository {
  String? get owner;
  bool get synthetic => false;
  Future<List<SchoolExamRecord>> search(
    Map<String, dynamic> filters, {
    bool own = false,
  });
  Future<void> submit(SchoolExamDraft draft);
  Future<void> withdraw(SchoolExamRecord record);
  Future<List<SchoolExamFile>> read(SchoolExamRecord record);
}

class SchoolExamVersion {
  SchoolExamVersion(
    this.kind,
    this.bucket,
    this.path,
    this.hash,
    this.pages,
    this.ordinal,
  );
  final String kind, bucket, path, hash;
  final int pages;
  final int? ordinal;
  static const labels = {
    'scanned': '스캔 보정본',
    'clean': '자동 정제본',
    'digital2': '디지털 시험지 · 2단',
    'digital1': '학습용 시험지 · 1단',
  };
  String get label =>
      labels[kind]! + (ordinal == null ? '' : ' · ${ordinal! + 1}번째 파일');
  factory SchoolExamVersion.fromMap(Map<String, dynamic> row) {
    final value = SchoolExamVersion(
      row['kind'] as String,
      row['bucket'] as String,
      row['path'] as String,
      row['sha256'] as String,
      row['page_count'] as int,
      row['ordinal'] as int?,
    );
    if (!labels.containsKey(value.kind) ||
        value.pages < 1 ||
        value.pages > 40 ||
        value.bucket !=
            (value.kind == 'clean'
                ? 'school-exam-public'
                : 'school-exam-private') ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(value.hash) ||
        !RegExp(r'^[A-Za-z0-9/_-]+\.pdf$').hasMatch(value.path)) {
      throw const FormatException('자료 정보를 확인할 수 없어요.');
    }
    return value;
  }
  Future<SchoolExamFile> verify(Uint8List bytes) async {
    if (sha256.convert(bytes).toString() != hash) {
      throw StateError('SOURCE_HASH_MISMATCH');
    }
    final file = await SchoolExamFile.inspect(label, bytes);
    if (!file.isPdf || file.pageCount != pages) {
      throw StateError('INVALID_MANIFEST');
    }
    return file;
  }
}

abstract interface class SchoolVersionReader {
  Future<List<SchoolExamVersion>> versions(SchoolExamRecord record);
  Future<SchoolExamFile> fetchVersion(
    SchoolExamRecord record,
    SchoolExamVersion file,
  );
}

class SupabaseSchoolExamRepository extends SchoolExamRepository
    implements SchoolVersionReader {
  @override
  Future<List<SchoolExamVersion>> versions(SchoolExamRecord record) async {
    if (!record.canWithdraw || record.status == 'withdrawn') return [];
    checkOwner();
    final rows = await client.rpc<dynamic>(
      'school_exam_private_versions',
      params: {'p_id': record.id},
    );
    checkOwner();
    final result = [
      for (final row in rows as List)
        SchoolExamVersion.fromMap(row as Map<String, dynamic>),
    ];
    const order = ['digital2', 'digital1', 'scanned', 'clean'];
    result.sort((a, b) {
      final cmp = order.indexOf(a.kind).compareTo(order.indexOf(b.kind));
      return cmp != 0 ? cmp : (a.ordinal ?? 0).compareTo(b.ordinal ?? 0);
    });
    return result;
  }

  @override
  Future<SchoolExamFile> fetchVersion(
    SchoolExamRecord record,
    SchoolExamVersion file,
  ) async {
    final fresh = await versions(record);
    final current = fresh.singleWhere(
      (v) => v.path == file.path && v.hash == file.hash && v.kind == file.kind,
    );
    checkOwner();
    final bytes = await client.storage
        .from(current.bucket)
        .download(current.path);
    checkOwner();
    final result = await current.verify(bytes);
    checkOwner();
    return result;
  }

  SupabaseSchoolExamRepository(this.client)
    : _owner = client.auth.currentUser?.id;
  final SupabaseClient client;
  final String? _owner;
  @override
  String? get owner => _owner;
  void checkOwner() {
    if (_owner == null || client.auth.currentUser?.id != _owner) {
      throw StateError('ACCOUNT_CHANGED');
    }
  }

  @override
  Future<List<SchoolExamRecord>> search(
    Map<String, dynamic> filters, {
    bool own = false,
  }) async {
    if (own) checkOwner();
    final result = await client.rpc<dynamic>(
      'school_exam_search',
      params: {'p_filters': filters, 'p_own': own},
    );
    if (own) checkOwner();
    return (result as List)
        .map((e) => SchoolExamRecord(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> submit(SchoolExamDraft draft) async {
    await upload(draft);
  }

  Future<String> upload(SchoolExamDraft draft) async {
    checkOwner();
    draft.validate();
    final manifest = [
      for (var i = 0; i < draft.files.length; i++)
        {
          'hash': draft.files[i].hash,
          'mime': draft.files[i].mime,
          'size': draft.files[i].bytes.length,
          'page_count': draft.files[i].pageCount,
          'ordinal': i,
        },
    ];
    final result = Map<String, dynamic>.from(
      await client.rpc<Map<String, dynamic>>(
        'school_exam_begin_upload',
        params: {
          'p_request': draft.requestId,
          'p_metadata': draft.metadata,
          'p_role': draft.role,
          'p_files': manifest,
        },
      ),
    );
    checkOwner();
    if (result['complete'] == true) return result['id'] as String;
    final paths = (result['paths'] as List).cast<String>();
    for (var i = 0; i < paths.length; i++) {
      checkOwner();
      // No upsert: immutable source names. A retry may encounter the same object.
      try {
        await client.storage
            .from('school-exam-private')
            .uploadBinary(
              paths[i],
              draft.files[i].bytes,
              fileOptions: FileOptions(
                contentType: draft.files[i].mime,
                upsert: false,
              ),
            );
      } on StorageException catch (e) {
        if (e.statusCode != '409' && e.error != 'Duplicate') rethrow;
      }
    }
    checkOwner();
    await client.rpc<dynamic>(
      'school_exam_finish_upload',
      params: {'p_request': draft.requestId},
    );
    checkOwner();
    return result['id'] as String;
  }

  @override
  Future<void> withdraw(SchoolExamRecord record) async {
    checkOwner();
    await client.rpc<dynamic>(
      'school_exam_withdraw',
      params: {'p_id': record.id, 'p_revision': record.revision},
    );
    checkOwner();
  }

  @override
  Future<List<SchoolExamFile>> read(SchoolExamRecord record) async {
    final rows = await client.rpc<dynamic>(
      'school_exam_files',
      params: {'p_id': record.id},
    );
    final result = <SchoolExamFile>[];
    if ((rows as List).length > 40) throw StateError('ASSET_LIMIT');
    var totalBytes = 0, totalPages = 0;
    for (final row in rows) {
      final bucket = row['bucket'] as String;
      if (!['school-exam-private', 'school-exam-public'].contains(bucket)) {
        throw StateError('INVALID_MANIFEST');
      }
      if (bucket == 'school-exam-private') checkOwner();
      final bytes = await client.storage
          .from(bucket)
          .download(row['path'] as String);
      if (bucket == 'school-exam-private') checkOwner();
      totalBytes += bytes.length;
      if (totalBytes > 80 * 1024 * 1024) throw StateError('ASSET_LIMIT');
      if (row['sha256'] != sha256.convert(bytes).toString()) {
        throw StateError('SOURCE_HASH_MISMATCH');
      }
      final checked = await SchoolExamFile.inspect(
        '자료 ${result.length + 1}',
        bytes,
      );
      if (bucket == 'school-exam-private') checkOwner();
      if (checked.mime != row['mime'] ||
          checked.pageCount != row['page_count']) {
        throw StateError('INVALID_MANIFEST');
      }
      totalPages += checked.pageCount;
      if (totalPages > 40) throw StateError('ASSET_LIMIT');
      final role = row['material_role'] as String? ?? 'question';
      final label =
          const {
            'question': '문제지',
            'lesson': '개인 수업 자료',
            'answer': '정답표',
            'explanation': '해설',
          }[role] ??
          '자료';
      result.add(
        SchoolExamFile(
          '$label-${result.length + 1}.${checked.isPdf
              ? 'pdf'
              : checked.mime == 'image/png'
              ? 'png'
              : 'jpg'}',
          bytes,
          checked.mime,
          checked.pageCount,
          role: role,
        ),
      );
    }
    return result;
  }
}

/// Explicitly injected QA data; never selected by a production default.
class SyntheticSchoolExamRepository extends SchoolExamRepository {
  @override
  final String owner = 'synthetic-owner';
  @override
  bool get synthetic => true;
  final List<SchoolExamRecord> records = [];
  final Map<String, List<SchoolExamFile>> files = {};
  final Set<String> requests = {};
  SyntheticSchoolExamRepository() {
    records.add(
      SchoolExamRecord({
        'id': 'fixture-public',
        'revision': 1,
        'school_name': '합성 검수학교',
        'office_code': 'SYNTH',
        'school_code': '001',
        'exam_name': '합성 중간고사 — 실제 기출 아님',
        'subject': '수학',
        'grade': 1,
        'semester': 1,
        'academic_year': 2026,
        'exam_type': 'midterm',
        'status': 'approved',
        'synthetic': true,
      }),
    );
  }
  @override
  Future<List<SchoolExamRecord>> search(
    Map<String, dynamic> filters, {
    bool own = false,
  }) async => records
      .where(
        (r) =>
            (own ? r.id != 'fixture-public' : r.status == 'approved') &&
            filters.entries.every(
              (e) =>
                  e.value == null ||
                  e.value == '' ||
                  (e.key == 'subject'
                      ? examSubjectKey(r.subject)
                            .contains(examSubjectKey(e.value.toString()))
                      : e.key == 'school_name'
                      ? (r.data[e.key]?.toString().toLowerCase() ?? '')
                            .contains(e.value.toString().toLowerCase())
                      : r.data[e.key]?.toString() == e.value.toString()),
            ),
      )
      .toList();
  @override
  Future<void> submit(SchoolExamDraft draft) async {
    draft.validate();
    if (!requests.add(draft.requestId)) return;
    records.add(
      SchoolExamRecord({
        ...draft.metadata,
        'material_role': draft.role,
        'can_withdraw': true,
        'id': draft.requestId,
        'revision': 1,
        'synthetic': true,
        'status': 'quarantined',
      }),
    );
    files[draft.requestId] = [
      for (final file in draft.files)
        SchoolExamFile(
          file.name,
          file.bytes,
          file.mime,
          file.pageCount,
          role: draft.role,
        ),
    ];
  }

  @override
  Future<void> withdraw(SchoolExamRecord record) async {
    record.data['status'] = 'withdrawn';
    record.data['revision'] = record.revision + 1;
    files.remove(record.id);
  }

  @override
  Future<List<SchoolExamFile>> read(SchoolExamRecord record) async {
    if (record.status == 'withdrawn') throw StateError('WITHDRAWN');
    if (record.id == 'fixture-public' && files.containsKey(record.id)) {
      return files[record.id]!;
    }
    if (record.id == 'fixture-public') {
      return [
        SchoolExamFile(
          '합성-문제지.pdf',
          syntheticSchoolExamPdf(answers: false),
          'application/pdf',
          1,
        ),
        SchoolExamFile(
          '합성-정답해설.pdf',
          syntheticSchoolExamPdf(answers: true),
          'application/pdf',
          1,
          role: 'answer_explanation',
        ),
      ];
    }
    return files[record.id] ?? [];
  }
}

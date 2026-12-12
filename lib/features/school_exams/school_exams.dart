import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SchoolExamFile {
  SchoolExamFile(this.name, this.bytes, this.mime, this.pageCount);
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
    if (!['question', 'answer', 'explanation'].contains(role) ||
        files.isEmpty ||
        files.length > 40 ||
        files.fold<int>(0, (s, f) => s + f.pageCount) > 40 ||
        files.fold<int>(0, (s, f) => s + f.bytes.length) > 80 * 1024 * 1024) {
      throw const FormatException('자료는 총 40쪽, 80MB 이하로 등록해 주세요.');
    }
    if (files.map((f) => f.hash).toSet().length != files.length) {
      throw const FormatException('같은 파일이 중복되어 있어요.');
    }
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
  String get status => data['status'] as String? ?? 'quarantined';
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

class SupabaseSchoolExamRepository extends SchoolExamRepository {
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
    if (result['complete'] == true) return;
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
    for (final row in (rows as List)) {
      final bucket = row['bucket'] as String;
      final bytes = await client.storage
          .from(bucket)
          .download(row['path'] as String);
      if (bucket == 'school-exam-private') checkOwner();
      result.add(
        await SchoolExamFile.inspect('자료 ${result.length + 1}', bytes),
      );
      if (bucket == 'school-exam-private') checkOwner();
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
                  r.data[e.key].toString().contains(e.value.toString()),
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
        'id': draft.requestId,
        'revision': 1,
        'synthetic': true,
        'status': 'quarantined',
      }),
    );
    files[draft.requestId] = List.of(draft.files);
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
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 600, 800),
        ui.Paint()..color = const ui.Color(0xffffffff),
      );
      final text = ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 24))
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xff17233b)))
        ..addText(
          'SYNTHETIC QA ONLY — NOT A SCHOOL EXAM\n\nMath sample\n\n1. 2 + 3 = ?\n\nAnswer: 5\n\nPermission-reviewed synthetic fixture',
        );
      final paragraph = text.build()
        ..layout(const ui.ParagraphConstraints(width: 540));
      canvas.drawParagraph(paragraph, const ui.Offset(30, 40));
      final picture = recorder.endRecording();
      final image = await picture.toImage(600, 800);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      return [
        SchoolExamFile(
          'synthetic-qa.png',
          data!.buffer.asUint8List(),
          'image/png',
          1,
        ),
      ];
    }
    return files[record.id] ?? [];
  }
}

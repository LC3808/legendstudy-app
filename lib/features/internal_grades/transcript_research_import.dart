import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'internal_grades.dart';
import 'transcript_table.dart';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);

void _requireUuid(String value) {
  if (!_uuid.hasMatch(value)) {
    throw const FormatException('OPAQUE_UUID_REQUIRED');
  }
}

String _digest(Object value) =>
    sha256.convert(utf8.encode(jsonEncode(value))).toString();

Map<String, dynamic> _freeze(Map<String, dynamic> value) {
  dynamic freeze(dynamic v) {
    if (v is Map) {
      final keys = v.keys.cast<String>().toList()..sort();
      return Map<String, dynamic>.unmodifiable({
        for (final k in keys) k: freeze(v[k]),
      });
    }
    if (v is List) {
      return List<dynamic>.unmodifiable(v.map(freeze));
    }
    if (v == null || v is String || v is bool || v is num && v.isFinite) {
      return v;
    }
    throw const FormatException('UNSUPPORTED_VALUE');
  }

  return freeze(value) as Map<String, dynamic>;
}

/// An analytical link within one explicitly chosen research dataset. This is
/// neither an auth.users identity nor a proof of anonymization. The caller must
/// reuse the SAME opaque participant key for the same student across semesters.
/// Never derive that key from a name, school, grade, phone number or email.
class ResearchSubjectLink {
  const ResearchSubjectLink._(this.datasetId, this.subjectId);
  final String datasetId, subjectId;
}

/// Only reviewed typed fields cross this boundary. Raw OCR, cells, image bytes,
/// dedicated name/auth fields, reported means and arbitrary metadata are rejected.
/// Reviewers must remove any identifiers misread into allowed subject text; this
/// schema is not an anonymization or automatic PII-detection guarantee.
class ResearchConfirmedCourse {
  ResearchConfirmedCourse._(
    this.courseKey,
    this.context,
    this.values,
    this.sourcePages,
  );

  factory ResearchConfirmedCourse.fromTable({
    required String courseKey,
    required Map<String, dynamic> context,
    required TranscriptTableRow row,
    required bool confirmed,
  }) {
    if (row.source.isEmpty || row.source.any((cell) => !cell.region.valid)) {
      throw StateError('SOURCE_REVIEW_REQUIRED');
    }
    return ResearchConfirmedCourse.fromReviewedValues(
      courseKey: courseKey,
      context: context,
      confirmed: confirmed,
      values: {
        ...row.toGradeValues(confirmed: confirmed),
        'field_states': {
          for (final e in row.fields.entries) e.key: e.value.state.name,
        },
      },
      sourcePages: row.source.map((c) => c.region.page).toSet().toList(),
    );
  }

  factory ResearchConfirmedCourse.fromReviewedValues({
    required String courseKey,
    required Map<String, dynamic> context,
    required Map<String, dynamic> values,
    required bool confirmed,
    List<int> sourcePages = const [],
  }) {
    if (!confirmed) throw StateError('REVIEW_REQUIRED');
    _requireUuid(courseKey);
    const contextKeys = {
      'entry_year',
      'academic_year',
      'grade',
      'semester',
      'school_office',
      'school_code',
      'curriculum',
    };
    const valueKeys = {
      'subject_name',
      'subject_group',
      'category',
      'scheme',
      'credits',
      'units',
      'raw_score',
      'maximum_score',
      'mean',
      'stddev',
      'rank_grade',
      'achievement',
      'enrollment_count',
      'achievement_distribution',
      'field_states',
    };
    if (context.keys.any((k) => !contextKeys.contains(k)) ||
        values.keys.any((k) => !valueKeys.contains(k))) {
      throw const FormatException('UNSUPPORTED_FIELD');
    }
    final c = _freeze(context), v = _freeze(values);
    if (jsonEncode(c).length > 4096 || jsonEncode(v).length > 8192) {
      throw const FormatException('INPUT_TOO_LARGE');
    }
    final states = v['field_states'];
    if (states != null &&
        (states is! Map ||
            states.entries.any(
              (e) =>
                  !valueKeys.contains(e.key) ||
                  e.key == 'field_states' ||
                  !{'value', 'blank', 'notTaken'}.contains(e.value) ||
                  (e.value == 'value') != (v[e.key] != null),
            ))) {
      throw const FormatException('FIELD_STATE');
    }
    if (sourcePages.any((p) => p < 0 || p >= 20)) {
      throw const FormatException('SOURCE_PAGE');
    }
    for (final key in ['subject_name', 'subject_group']) {
      if (v[key] != null &&
          (v[key] is! String || (v[key] as String).length > 200)) {
        throw const FormatException('SUBJECT_TEXT');
      }
    }
    if (v['category'] != null &&
        !{'general', 'career', 'convergence'}.contains(v['category'])) {
      throw const FormatException('CATEGORY');
    }
    validateGrade(c, v);
    return ResearchConfirmedCourse._(
      courseKey,
      c,
      v,
      List.unmodifiable(sourcePages.toSet().toList()..sort()),
    );
  }
  final String courseKey;
  final List<int> sourcePages;
  final Map<String, dynamic> context, values;
  Map<String, dynamic> get _payload => {
    'course_key': courseKey,
    'context': context,
    'values': values,
    'source_pages': sourcePages,
  };
}

class ResearchTranscriptRevision {
  ResearchTranscriptRevision._({
    required this.subject,
    required this.transcriptId,
    required this.revision,
    required this.sourceSha256,
    required this.sourceRevision,
    required this.engineVersion,
    required this.confirmedAt,
    required this.recordedAt,
    required this.publishedOn,
    required List<ResearchConfirmedCourse> courses,
    required this.contentHash,
  }) : courses = List.unmodifiable(courses);
  final ResearchSubjectLink subject;
  final String transcriptId,
      sourceSha256,
      sourceRevision,
      engineVersion,
      contentHash;
  final int revision;
  final DateTime confirmedAt, recordedAt;
  final DateTime? publishedOn;
  final List<ResearchConfirmedCourse> courses;
  String get verificationScope =>
      'reviewer_confirmed_not_document_authentication';
}

class _Receipt {
  const _Receipt(this.signature, this.revision);
  final String signature;
  final ResearchTranscriptRevision revision;
}

/// Ephemeral, synchronous LOCAL STAGING ONLY. No file/DB/network persistence or
/// account mapping. Revisions retain academic context and confirmed facts, not
/// derived averages. dispose() erases and closes the instance; restart loses all
/// staged records and erasure markers. A future persistent importer must persist
/// its deletion markers and enforce the same constraints server-side.
class ResearchTranscriptStaging {
  ResearchTranscriptStaging({
    required this.datasetId,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _requireUuid(datasetId);
  }
  final String datasetId;
  final DateTime Function() _clock;
  final Map<String, List<ResearchTranscriptRevision>> _histories = {};
  final Map<String, _Receipt> _requests = {};
  final Set<String> _erasedSubjects = {};
  bool _closed = false;

  void _open() {
    if (_closed) throw StateError('STAGING_CLOSED');
  }

  void _scope(ResearchSubjectLink subject) {
    _open();
    if (subject.datasetId != datasetId) throw StateError('DATASET_MISMATCH');
  }

  ResearchSubjectLink linkSubject({required String participantKey}) {
    _open();
    _requireUuid(participantKey);
    return ResearchSubjectLink._(
      datasetId,
      _digest(['research-subject-v1', datasetId, participantKey]),
    );
  }

  ResearchTranscriptRevision stage({
    required ResearchSubjectLink subject,
    required String transcriptId,
    required String requestId,
    required int expectedRevision,
    required String sourceSha256,
    required String sourceRevision,
    required String engineVersion,
    required DateTime confirmedAt,
    DateTime? publishedOn,
    required List<ResearchConfirmedCourse> courses,
  }) {
    _scope(subject);
    if (_erasedSubjects.contains(subject.subjectId)) {
      throw StateError('SUBJECT_ERASED');
    }
    for (final key in [transcriptId, requestId, sourceRevision]) {
      _requireUuid(key);
    }
    if (expectedRevision < 0 ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sourceSha256) ||
        !RegExp(r'^[a-zA-Z0-9._-]{1,80}$').hasMatch(engineVersion) ||
        courses.isEmpty ||
        courses.length > 200) {
      throw const FormatException('IMPORT_INPUT');
    }
    if (courses.map((c) => c.courseKey).toSet().length != courses.length) {
      throw const FormatException('DUPLICATE_COURSE_KEY');
    }
    final ordered = courses.toList()
      ..sort((a, b) => a.courseKey.compareTo(b.courseKey));
    final contentHash = _digest(ordered.map((c) => c._payload).toList());
    final signature = _digest([
      subject.subjectId,
      transcriptId,
      expectedRevision,
      sourceSha256,
      sourceRevision,
      engineVersion,
      confirmedAt.toUtc().toIso8601String(),
      publishedOn?.toUtc().toIso8601String(),
      contentHash,
    ]);
    final receipt = _requests[requestId];
    if (receipt != null) {
      if (receipt.signature != signature) throw StateError('REQUEST_REUSED');
      return receipt.revision;
    }
    final history = _histories[transcriptId] ?? [];
    if (history.isNotEmpty &&
        history.last.subject.subjectId != subject.subjectId) {
      throw StateError('SUBJECT_LINK_CONFLICT');
    }
    if (history.length != expectedRevision) {
      throw StateError('REVISION_CONFLICT');
    }
    // Explicit source revision identity is immutable. Corrected content needs a
    // new source revision. No identity is inferred from the source hash.
    for (final revisions in _histories.values) {
      for (final old in revisions) {
        if (old.subject.subjectId == subject.subjectId &&
            old.sourceRevision == sourceRevision) {
          if (old.sourceSha256 != sourceSha256 ||
              old.contentHash != contentHash) {
            throw StateError('SOURCE_REVISION_CONFLICT');
          }
          throw StateError('DUPLICATE_SOURCE_REVISION');
        }
      }
    }
    final next = ResearchTranscriptRevision._(
      subject: subject,
      transcriptId: transcriptId,
      revision: expectedRevision + 1,
      sourceSha256: sourceSha256,
      sourceRevision: sourceRevision,
      engineVersion: engineVersion,
      confirmedAt: confirmedAt.toUtc(),
      recordedAt: _clock().toUtc(),
      publishedOn: publishedOn?.toUtc(),
      courses: ordered,
      contentHash: contentHash,
    );
    _histories[transcriptId] = [...history, next];
    _requests[requestId] = _Receipt(signature, next);
    return next;
  }

  List<ResearchTranscriptRevision> history(ResearchSubjectLink subject) {
    _scope(subject);
    return List.unmodifiable(
      _histories.values
          .expand((v) => v)
          .where((v) => v.subject.subjectId == subject.subjectId),
    );
  }

  List<ResearchTranscriptRevision> current(ResearchSubjectLink subject) {
    _scope(subject);
    return List.unmodifiable(
      _histories.values
          .map((v) => v.last)
          .where((v) => v.subject.subjectId == subject.subjectId),
    );
  }

  void eraseSubject(ResearchSubjectLink subject) {
    _scope(subject);
    _histories.removeWhere(
      (_, v) => v.first.subject.subjectId == subject.subjectId,
    );
    _requests.removeWhere(
      (_, v) => v.revision.subject.subjectId == subject.subjectId,
    );
    _erasedSubjects.add(subject.subjectId);
  }

  void dispose() {
    _histories.clear();
    _requests.clear();
    _erasedSubjects.clear();
    _closed = true;
  }
}

// 내신 LAB repository contract — the APP/WEB boundary onto Codex's
// `/v1/internal-lab/{operation}` JSON contract. Implemented today by an
// in-memory fixture backend (preview/tests only); a Supabase RPC implementation
// is wired here once `il_*_v1` functions are deployed. Screens depend only on
// this interface, never on a concrete backend.

import 'models.dart';
import 'scheme.dart';

/// Raised when a save/delete's `expected_revision` no longer matches the server
/// head (HTTP 409 REVISION_CONFLICT). Carries the current server revision so the
/// UI can show a compare-and-resave flow instead of auto-overwriting.
class RevisionConflict implements Exception {
  const RevisionConflict(this.currentRevision);
  final int currentRevision;
  @override
  String toString() => 'RevisionConflict(current=$currentRevision)';
}

/// A validation failure returned for a specific field path (HTTP 422), e.g. a
/// rank outside the scheme bound or a scheme/context mismatch. The UI moves
/// focus to the field and preserves the draft.
class FieldValidationError implements Exception {
  const FieldValidationError(this.message, {this.fieldPath});
  final String message;
  final String? fieldPath;
  @override
  String toString() => 'FieldValidationError($fieldPath: $message)';
}

/// Input for `transcript_save`. A mutation always sends the full snapshot (no
/// partial PATCH), with a `request_id` for idempotency and `expected_revision`
/// for CAS (0 on first create).
class TranscriptSaveInput {
  const TranscriptSaveInput({
    required this.requestId,
    required this.transcriptId,
    required this.expectedRevision,
    required this.context,
    required this.courses,
    required this.sourceKind,
    required this.allCellsCompared,
    required this.sameStudentTerm,
    required this.comparisonIssuesAcknowledged,
    this.sourceAssetId,
  });

  final String requestId;
  final String transcriptId;
  final int expectedRevision;
  final GradeContext context;
  final List<CourseFacts> courses;
  final SourceKind sourceKind;
  final String? sourceAssetId;
  final bool allCellsCompared;
  final bool sameStudentTerm;
  final bool comparisonIssuesAcknowledged;

  Map<String, Object?> toJson() => {
    'request_id': requestId,
    'transcript_id': transcriptId,
    'expected_revision': expectedRevision,
    'context': context.toJson(),
    'courses': courses.map((c) => c.toJson()).toList(),
    'source_asset_id': sourceAssetId,
    'source_kind': sourceKind.wire,
    'confirmation': {
      'all_cells_compared': allCellsCompared,
      'same_student_term': sameStudentTerm,
      'comparison_issues_acknowledged': comparisonIssuesAcknowledged,
    },
  };
}

abstract interface class InternalLabRepository {
  /// Resolved schemes the input form can target (5등급/9등급/성취도/P 등).
  Future<List<GradeScheme>> schemes();

  /// Subject catalog rows (catalog_list kind=subject).
  Future<List<CatalogItem>> subjects({String? query});

  /// Owner's saved semester snapshots, newest first (transcript_list).
  Future<List<Transcript>> transcriptList();

  /// Save/replace one semester snapshot (transcript_save). Throws
  /// [RevisionConflict] on a stale `expected_revision`.
  Future<Transcript> transcriptSave(TranscriptSaveInput input);

  /// Erase one snapshot (transcript_delete). Throws [RevisionConflict] on stale
  /// `expected_revision`.
  Future<void> transcriptDelete({
    required String requestId,
    required String transcriptId,
    required int expectedRevision,
  });

  /// Canonical analysis over a pinned set of transcript revisions
  /// (grade_analysis). Numbers shown to the user come only from this response.
  Future<GradeAnalysis> gradeAnalysis({
    required List<TranscriptRef> refs,
    required List<String> subjectGroups,
    required DateTime asOf,
  });
}

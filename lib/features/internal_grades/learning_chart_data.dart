import '../study/domain/study_models.dart';
import '../study/trends/study_trends.dart';
import '../study/scoring/mock_result_history.dart';
import '../wrong_notes/wrong_notes.dart';
import 'lab_presentation.dart';
import 'learning_insights.dart';

/// Explicit review-only source injection. Product widgets ignore it unless preview=true.
class LearningInsightPreviewData {
  LearningInsightPreviewData({
    required this.asOfMs,
    List<StudyRecord> studyRecords = const [],
    List<MockResultRecord> mockResults = const [],
    List<WrongNote> reviewNotes = const [],
    Map<String, dynamic>? goal,
  }) : studyRecords = List.unmodifiable(studyRecords),
       mockResults = List.unmodifiable(mockResults),
       reviewNotes = List.unmodifiable(reviewNotes),
       goal = goal == null ? null : Map.unmodifiable(goal);
  final int asOfMs;
  final List<StudyRecord> studyRecords;
  final List<MockResultRecord> mockResults;
  final List<WrongNote> reviewNotes;
  final Map<String, dynamic>? goal;
}

class LearningTimeBucket {
  const LearningTimeBucket(
    this.label,
    this.startMs,
    this.endMs,
    this.milliseconds,
  );
  final String label;
  final int startMs, endMs;

  /// null means no observed interval. A legitimate numerical zero stays zero.
  final int? milliseconds;
}

/// Uses the canonical interval union; completed local/cloud copies are deduped.
List<LearningTimeBucket> learningWeeklyBuckets(
  List<StudyRecord> input,
  int nowMs,
) {
  final selected = selectLearningRecords(input, nowMs).records;
  final current = monday(koreanDay(nowMs));
  return List.generate(4, (i) {
    final date = current.subtract(Duration(days: (3 - i) * 7));
    final start = dayStartMs(date);
    final end = (start + 7 * 86400000).clamp(0, nowMs);
    final has =
        start < end &&
        selected.any(
          (r) => r.segments.any(
            (s) => r.startedMs + s.start < end && r.startedMs + s.end > start,
          ),
        );
    return LearningTimeBucket(
      i == 3 ? '이번 주' : '${date.month}/${date.day} 주',
      start,
      end,
      has ? studyBuckets(selected, [(start, end)]).single : null,
    );
  });
}

Map<String, int> learningSubjectShares(List<StudyRecord> input, int nowMs) {
  final selected = selectLearningRecords(input, nowMs).records;
  return Map.unmodifiable(
    studySubjectTotals(selected, dayStartMs(monday(koreanDay(nowMs))), nowMs),
  );
}

class LearningMockSeries {
  const LearningMockSeries({
    required this.key,
    required this.label,
    required this.basis,
    required this.points,
    required this.sourceIds,
  });
  final String key, label, basis;
  final List<LabGradePoint> points;
  final List<String> sourceIds;
  int get recordedCount => points.where((p) => p.value != null).length;
}

/// Calendar gaps and unsupported/conflicting exam observations break the line.
/// Each series retains one subject, school grade, official basis, scale and paper.
List<LearningMockSeries> learningMockSeries(
  List<MockResultRecord> rows,
  int nowMs, {
  bool historyComplete = true,
}) {
  if (!historyComplete) return const [];
  final today = koreanDay(nowMs);
  final firstMonth = DateTime.utc(today.year, today.month - 5);
  final groups = <String, List<MockResultRecord>>{};
  for (final r in rows) {
    final date = DateTime.tryParse(r.examDate ?? '');
    if (date == null ||
        date.isBefore(firstMonth) ||
        date.isAfter(today) ||
        r.submittedAt.millisecondsSinceEpoch > nowMs ||
        r.attemptNumber != 1 ||
        r.subjectId == null ||
        r.gradeLevel == null ||
        r.academicYear == null ||
        r.gradeCount != 9 ||
        !['official_absolute', 'official_raw'].contains(r.basis['method'])) {
      continue;
    }
    final key =
        '${r.subjectId}/${r.academicYear}/${r.gradeLevel}/${r.basis['method']}/${r.gradeCount}/${r.variant}';
    (groups[key] ??= []).add(r);
  }
  final series = <LearningMockSeries>[];
  for (final entry in groups.entries) {
    final byExam = <String, MockResultRecord>{}, conflicting = <String>{};
    for (final r in entry.value) {
      final old = byExam[r.examId];
      if (old != null &&
          (old.best != r.best ||
              old.worst != r.worst ||
              old.gradeKind != r.gradeKind ||
              old.examDate != r.examDate)) {
        conflicting.add(r.examId);
      }
      byExam.putIfAbsent(r.examId, () => r);
    }
    final conflictDates = <String, MockResultRecord>{};
    for (final r in entry.value.where((r) => conflicting.contains(r.examId))) {
      conflictDates.putIfAbsent('${r.examId}/${r.examDate}', () => r);
    }
    final samples = [
      ...byExam.values.where((r) => !conflicting.contains(r.examId)),
      ...conflictDates.values,
    ]..sort((a, b) => a.examDate!.compareTo(b.examDate!));
    final dateCounts = <String, int>{};
    for (final r in samples) {
      dateCounts.update(r.examDate!, (n) => n + 1, ifAbsent: () => 1);
    }
    final points = <LabGradePoint>[];
    for (var i = 0; i < 6; i++) {
      final month = DateTime.utc(firstMonth.year, firstMonth.month + i);
      final inMonth = samples.where((r) {
        final d = DateTime.parse(r.examDate!);
        return d.year == month.year && d.month == month.month;
      }).toList();
      if (inMonth.isEmpty) {
        points.add(LabGradePoint('${month.month}월', null, points.length));
      } else {
        for (final r in inMonth) {
          final date = DateTime.parse(r.examDate!);
          final value =
              !conflicting.contains(r.examId) &&
                  dateCounts[r.examDate] == 1 &&
                  r.gradeKind == 'confirmed' &&
                  r.best == r.worst
              ? r.best?.toDouble()
              : null;
          points.add(
            LabGradePoint('${date.month}/${date.day}', value, points.length),
          );
        }
      }
    }
    if (!points.any((p) => p.value != null)) continue;
    final r = samples.last;
    series.add(
      LearningMockSeries(
        key: entry.key,
        label:
            '${r.subject ?? '과목'} · 고${r.gradeLevel} · ${r.academicYear}학년도${r.variantLabel.isEmpty ? '' : ' · ${r.variantLabel}'}',
        basis: r.basis['method'] == 'official_absolute'
            ? '9등급제 · 공식 절대평가 · 첫 채점'
            : '9등급제 · 공식 등급컷 · 첫 채점',
        points: List.unmodifiable(points),
        sourceIds: List.unmodifiable(entry.value.map((r) => r.id).toSet()),
      ),
    );
  }
  series.sort((a, b) => a.label.compareTo(b.label));
  return List.unmodifiable(series);
}

class LearningReviewSummary {
  const LearningReviewSummary(this.total, this.reviewed, this.pending);
  final int? total, reviewed, pending;
  bool get complete => total != null;
}

/// Existing active note state, not a fabricated event count or mastery score.
LearningReviewSummary learningReviewSummary(
  List<WrongNote> input, {
  required bool complete,
}) {
  if (!complete) return const LearningReviewSummary(null, null, null);
  final notes = <String, WrongNote>{};
  for (final n in input) {
    final key = '${n.keyId}:${n.number}';
    final previous = notes[key];
    if (previous != null &&
        previous.revision == n.revision &&
        (previous.reviewed != n.reviewed || previous.hidden != n.hidden)) {
      return const LearningReviewSummary(null, null, null);
    }
    if (previous == null || n.revision > previous.revision) notes[key] = n;
  }
  final active = notes.values.where((n) => !n.hidden).toList();
  final reviewed = active.where((n) => n.reviewed).length;
  return LearningReviewSummary(
    active.length,
    reviewed,
    active.length - reviewed,
  );
}

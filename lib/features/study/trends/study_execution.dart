import '../../internal_grades/analysis_evidence.dart';
import '../domain/study_models.dart';
import 'study_trends.dart';

/// Read-only S2–S5 projection. A plan belongs to its completion date, whereas
/// time spent is split at midnight. Never prorate a plan across calendar days.
class StudyExecution {
  const StudyExecution._(
    this.history,
    this.start,
    this.asOf,
    this.days,
    this.streak,
    this.subjects,
    this.records,
    this.planned,
    this.planMs,
    this.executedMs,
  );
  final List<StudyRecord> history;
  final int start, asOf;
  List<AnalysisEvidence> get evidence {
    final period = '$start~$asOf KST';
    final ids = records.map((r) => (r.id, null));
    return [
      observe('S1', days.fold<int>(0, (a, b) => a + b), period, ids),
      observe('S2', activeDays, period, ids),
      observe(
        'S3',
        streak,
        '$asOf KST · 30일 상한',
        history.map((r) => (r.id, null)),
      ),
      for (final e in subjects.entries)
        observe('S4', e.value, '$period · ${e.key}', ids),
      observe('S5', percent, period, planned.map((r) => (r.id, null))),
    ];
  }

  final List<int> days;
  final int? streak;
  final Map<String, int> subjects;
  final List<StudyRecord> records, planned;
  final int? planMs, executedMs;
  int get activeDays => days.where((v) => v > 0).length;
  int? get percent =>
      planMs == null ? null : (executedMs! * 100 / planMs!).round();
  static const rule = 'study_execution_v1';

  factory StudyExecution.from(List<StudyRecord> input, int asOf) {
    final today = dayStartMs(koreanDay(asOf));
    const day = 86400000;
    final start = today - 27 * day;
    final all = {for (final r in input) r.id: r}.values
        .where(
          (r) =>
              r.includeInStudyTotal &&
              r.endedMs <= asOf &&
              r.endedMs > today - 30 * day,
        )
        .toList();
    final totals = studyBuckets(all, [
      for (var i = 30; i >= 0; i--) (today - i * day, today - (i - 1) * day),
    ]);
    final streak = totals.reversed
        .skip(totals.last == 0 ? 1 : 0)
        .take(30)
        .takeWhile((d) => d > 0)
        .length;
    final records = all.where((r) => r.endedMs > start).toList();
    final planned = records.where((r) => (r.plannedSeconds ?? 0) > 0).toList();
    return StudyExecution._(
      all,
      start,
      asOf,
      totals.sublist(3),
      streak == 0 ? null : streak,
      studySubjectTotals(records, start, asOf),
      records,
      planned,
      planned.isEmpty
          ? null
          : planned.fold<int>(0, (sum, r) => sum + r.plannedSeconds! * 1000),
      planned.isEmpty
          ? null
          : studyBuckets(planned, [(start - day, asOf)]).single,
    );
  }
}

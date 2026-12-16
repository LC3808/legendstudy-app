import 'dart:convert';

import '../study/domain/study_models.dart';
import '../study/trends/study_trends.dart';

/// Read-only derivation of existing Learning facts. No parallel event store.
class LearningInsightSnapshot {
  const LearningInsightSnapshot({
    required this.asOfMs,
    required this.totalMs,
    required this.dailyMs,
    required this.subjectMs,
    required this.recordCount,
    required this.excludedCount,
    required this.comment,
  });
  final int asOfMs, totalMs, recordCount, excludedCount;
  final List<int> dailyMs;
  final Map<String, int> subjectMs;
  final String comment;
  int get expiresAtMs => asOfMs + 5 * 60 * 1000;
  String get source => 'study_sessions';
  String get ruleVersion => 'personal_study_v1';
  bool get hasRecords => recordCount > 0;
}

class LearningRecordSelection {
  LearningRecordSelection(List<StudyRecord> records, this.excludedCount)
    : records = List.unmodifiable(records);
  final List<StudyRecord> records;
  final int excludedCount;
}

LearningRecordSelection selectLearningRecords(
  List<StudyRecord> input,
  int nowMs,
) {
  final byId = <String, StudyRecord>{};
  final conflicts = <String>{};
  var excluded = 0;
  for (final record in input) {
    try {
      record.validate();
    } on FormatException {
      excluded++;
      continue;
    }
    final old = byId[record.id];
    if (old != null &&
        jsonEncode(old.payload()) != jsonEncode(record.payload())) {
      conflicts.add(record.id);
    }
    byId[record.id] = record;
  }
  excluded += conflicts.length;
  for (final id in conflicts) {
    byId.remove(id);
  }
  final eligible = <StudyRecord>[];
  for (final record in byId.values) {
    if (record.endedMs > nowMs ||
        (record.mode == 'mock_exam' && !record.includeInStudyTotal)) {
      excluded++;
      continue;
    }
    eligible.add(record);
  }
  return LearningRecordSelection(eligible, excluded);
}

LearningInsightSnapshot learningInsight(
  List<StudyRecord> input,
  int nowMs, {
  int days = 7,
}) {
  if (![1, 7, 30].contains(days)) throw ArgumentError.value(days);
  final day = koreanDay(nowMs);
  final start = dayStartMs(day.subtract(Duration(days: days - 1)));
  final end = nowMs;
  final selection = selectLearningRecords(input, nowMs);
  var excluded = selection.excludedCount;
  final records = <StudyRecord>[];
  for (final record in selection.records) {
    if (record.endedMs > nowMs ||
        record.startedMs >= end ||
        record.endedMs <= start ||
        (record.mode == 'mock_exam' && !record.includeInStudyTotal)) {
      excluded++;
      continue;
    }
    records.add(record);
  }
  final dates = [
    for (var i = days - 1; i >= 0; i--) day.subtract(Duration(days: i)),
  ];
  final daily = studyBuckets(records, [
    for (final d in dates)
      (
        dayStartMs(d),
        dayStartMs(d.add(const Duration(days: 1))).clamp(start, end),
      ),
  ]);
  final total = studyBuckets(records, [(start, end)]).single;
  final activeDays = daily.where((n) => n > 0).length;
  final comment = records.isEmpty
      ? '아직 이 기간의 공부 기록이 없어요. 타이머로 첫 기록을 남겨 보세요.'
      : activeDays < 3
      ? '기록이 더 쌓이면 꾸준히 공부한 날과 과목별 시간을 함께 살펴볼 수 있어요.'
      : '최근 $days일 중 $activeDays일에 공부를 기록했어요. 다음 공부도 이어 가세요.';
  return LearningInsightSnapshot(
    asOfMs: nowMs,
    totalMs: total,
    dailyMs: List.unmodifiable(daily),
    subjectMs: Map.unmodifiable(studySubjectTotals(records, start, end)),
    recordCount: records.length,
    excludedCount: excluded,
    comment: comment,
  );
}

String recordedStudyDuration(int ms) {
  if (ms < 60000) return '1분 미만';
  final minutes = ms ~/ 60000;
  return minutes < 60 ? '$minutes분' : '${minutes ~/ 60}시간 ${minutes % 60}분';
}

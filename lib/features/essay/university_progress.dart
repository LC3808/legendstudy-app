import '../internal_grades/analysis_evidence.dart';
import 'shared_history.dart';

/// Completed exam questions only. The browse catalog lists metadata even for
/// evaluationReady=false; it is not a valid denominator for progress.
class EssayProgress {
  final completed = <String>{}, rewritten = <String>{};
  final runs = <String>{};
  AnalysisEvidence get evidence => observe(
    'E5',
    completed.length,
    '조회된 완료 기록',
    runs.map((id) => (id, null)),
    samples: completed.length,
    partial: true,
  );
  DateTime? latest;
}

Map<String, EssayProgress> essayProgress(List<SharedEssayRecord> rows) {
  final byUniversity = <String, EssayProgress>{};
  for (final row in rows) {
    final name = row.examData['university'], exam = row.examData['exam_id'];
    if (name is! String ||
        name.trim().isEmpty ||
        exam is! String ||
        exam.isEmpty) {
      continue;
    }
    for (final e in row.evaluations) {
      if (e['state']?.toString().toUpperCase() != 'COMPLETED') continue;
      final id = e['id'];
      final q =
          e['question_id'] ??
          (row.exam && id is String && id.startsWith('${row.id}/')
              ? id.split('/').last
              : null);
      if (q is! String || q.isEmpty) continue;
      final progress = byUniversity.putIfAbsent(name.trim(), EssayProgress.new);
      progress.runs.add(row.id);
      progress.completed.add('$exam/$q');
      if (row.rewrite) progress.rewritten.add('$exam/$q');
      if (progress.latest == null || row.at.isAfter(progress.latest!)) {
        progress.latest = row.at;
      }
    }
  }
  return byUniversity;
}

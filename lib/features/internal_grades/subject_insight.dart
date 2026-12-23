import 'package:flutter/material.dart';

import '../study/domain/study_models.dart';
import '../study/scoring/mock_result_history.dart';
import '../study/trends/study_trends.dart';
import '../wrong_notes/wrong_notes.dart';
import 'learning_insights.dart';

class SubjectInsight extends StatefulWidget {
  const SubjectInsight({
    required this.metrics,
    required this.records,
    required this.now,
    required this.mocks,
    required this.notes,
    required this.go,
    required this.partial,
    super.key,
  });
  final List<Map<String, dynamic>> metrics;
  final List<StudyRecord> records;
  final int now;
  final List<MockResultRecord> mocks;
  final List<WrongNote>? notes;
  final ValueChanged<String> go;
  final bool partial;
  @override
  State<SubjectInsight> createState() => _SubjectState();
}

class _SubjectState extends State<SubjectInsight> {
  String? selected;
  @override
  Widget build(BuildContext context) {
    final day = koreanDay(widget.now);
    final start = day.subtract(const Duration(days: 6));
    final time = studySubjectTotals(
      selectLearningRecords(widget.records, widget.now).records,
      dayStartMs(start),
      widget.now,
    );
    final grades = <String, List<Map<String, dynamic>>>{};
    for (final row in widget.metrics) {
      final group = row['group'];
      if (group is String &&
          group.startsWith('subject:') &&
          ['rank5', 'rank9'].contains(row['scheme']) &&
          row['average'] is num &&
          row['missing_count'] == 0 &&
          (row['eligible_count'] as num? ?? 0) > 0) {
        (grades[group.substring(8)] ??= []).add(row);
      }
    }
    final subjects = {
      ...grades.keys,
      ...time.keys,
      for (final m in widget.mocks)
        if (m.subject != null) m.subject!,
      for (final n in widget.notes ?? <WrongNote>[]) n.subject,
    }..removeAll(['미분류', '과목 겹침', '']);
    if (subjects.isEmpty) return const SizedBox.shrink();
    final key = subjects.contains(selected) ? selected! : subjects.first;
    final exams =
        widget.mocks
            .where((m) => m.subject == key && m.examDate != null)
            .toList()
          ..sort((a, b) => b.examDate!.compareTo(a.examDate!));
    final notes = widget.notes
        ?.where((n) => n.subject == key && !n.hidden && !n.scoreDeleted)
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('과목별로 살펴보기', style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 6,
              children: [
                for (final s in subjects)
                  ChoiceChip(
                    label: Text(s),
                    selected: key == s,
                    onSelected: (_) => setState(() => selected = s),
                  ),
              ],
            ),
            Text(
              '${start.month}/${start.day} ~ ${day.month}/${day.day} · ${time[key] == null ? "공부 기록 없음" : studyDuration(time[key]!)}',
            ),
            for (final row in grades[key] ?? const <Map<String, dynamic>>[])
              Text(
                '누적 내신 · ${row["scheme"] == "rank5" ? 5 : 9}등급제 · ${(row["average"] as num).toStringAsFixed(2)}등급',
              ),
            for (final m in exams.take(2))
              Text(
                '${m.examDate} · ${m.title} · 원점수 ${m.rawScore}/${m.maxScore}점',
              ),
            if (notes != null)
              Text(
                '조회한 오답 ${notes.length}개 · 미복습 ${notes.where((n) => !n.reviewed).length}개',
              ),
            if (widget.partial)
              const Text('일부 기록만 확인했어요. 전체 기록은 각 LAB에서 확인하세요.'),
            Wrap(
              children: [
                for (final e in {
                  '/lab/csat-mock': '수능 LAB',
                  if (notes != null) '/wrong-notes': '오답노트 전체',
                  '/materials': '자료 찾기',
                  '/study': '공부 시작',
                }.entries)
                  TextButton(
                    onPressed: () => widget.go(e.key),
                    child: Text(e.value),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../study/domain/study_models.dart';
import '../study/scoring/mock_result_history.dart';
import '../study/trends/study_trends.dart';
import '../wrong_notes/wrong_notes.dart';
import 'learning_insights.dart';
import 'analysis_evidence.dart';
import 'learning_insight_summary.dart';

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
    final period = '${start.month}/${start.day} ~ ${day.month}/${day.day}';
    final study = observe('X1', time[key], period, [
      ('study_subject_totals/$key', null),
    ], partial: widget.partial);
    final reviewed = observe(
      'X2',
      notes?.where((n) => n.reviewed).length,
      '오답 기록',
      (notes ?? <WrongNote>[]).map(
        (n) => ('${n.keyId}/${n.number}', n.revision.toString()),
      ),
      partial: widget.partial,
    );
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
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                '$key · ${study.value == null ? "공부 기록 없음" : studyDuration(study.value!.toInt())}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '$period · 최근 7일',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            for (final row in grades[key] ?? const <Map<String, dynamic>>[])
              Text(
                '누적 내신 · ${row["scheme"] == "rank5" ? 5 : 9}등급제 · ${(row["average"] as num).toStringAsFixed(2)}등급',
              ),
            for (final m in exams.take(2))
              Text(
                '${m.examDate} · ${m.title} · 원점수 ${m.rawScore}/${m.maxScore}점',
              ),
            for (final c in mockLearningChanges(exams, widget.now).take(2))
              Text('${c.period} · 공식 첫 채점 ${c.previous} → ${c.current}등급'),
            if (notes != null && notes.isNotEmpty)
              ExpansionTile(
                title: const Text('문항별 배점과 복습 상태'),
                children: [
                  for (final n in notes.take(5))
                    ListTile(
                      title: Text(
                        '${n.title} · ${n.number}번 · ${n.pointsLabel}',
                      ),
                      subtitle: Text(
                        '오답 ${n.answeredCount}회 · 미응답 ${n.unansweredCount}회 · ${n.reviewed ? "복습 완료" : "아직 복습하지 않은 문제"}',
                      ),
                      onTap: () => widget.go(
                        Uri(
                          path: '/wrong-notes',
                          queryParameters: n.attemptId == null
                              ? null
                              : {'attempt': n.attemptId!},
                        ).toString(),
                      ),
                    ),
                  const Text('최근 오답 5문항까지 보여요. 다시 풀기 결과는 수능 LAB에서 확인하세요.'),
                ],
              ),
            if (notes != null)
              Text(
                '오답 기록 ${notes.length}문항 · 아직 복습하지 않은 문제 ${notes.length - (reviewed.value ?? 0)}문항',
              ),
            if (widget.partial)
              const Text('일부 기록만 확인했어요. 전체 기록은 각 LAB에서 확인하세요.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => widget.go('/study'),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('공부 시작'),
                ),
                OutlinedButton(
                  onPressed: () => widget.go(
                    Uri(
                      path: '/materials',
                      queryParameters: {'q': key},
                    ).toString(),
                  ),
                  child: const Text('자료 찾기'),
                ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('관련 LAB과 오답노트'),
              children: [
                Wrap(
                  children: [
                    for (final e in {
                      '/lab/school-record': '내신 LAB',
                      '/lab/csat-mock': '수능 LAB',
                      '/lab/essay/growth': '논술 성장과 보완점',
                      '/lab/admissions': '목표 대학 준비와 일정',
                      if (notes != null) '/wrong-notes': '오답노트 전체',
                    }.entries)
                      TextButton(
                        onPressed: () => widget.go(e.key),
                        child: Text(e.value),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

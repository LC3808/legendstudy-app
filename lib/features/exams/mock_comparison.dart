import 'package:flutter/material.dart';

import '../internal_grades/analysis_evidence.dart';

import '../lab/manual_score/manual_score_models.dart';
import '../study/scoring/mock_result_history.dart';
import '../study/scoring/scoring_models.dart';
import 'mock_loss.dart';
import '../wrong_notes/review_timeline.dart';
import '../wrong_notes/wrong_notes.dart';

typedef _Scope = ({String id, String name, int? grade, num max, bool manual});
typedef _Mark = ({
  (String, String?) source,
  DateTime at,
  String title,
  num raw,
  String grade,
  MockResultRecord? record,
});

class MockRanges extends StatelessWidget {
  const MockRanges({
    super.key,
    required this.rows,
    required this.manual,
    required this.open,
  });
  final List<MockResultRecord> rows;
  final Iterable<ManualRecord> manual;
  final ValueChanged<MockResultRecord> open;
  @override
  Widget build(BuildContext context) {
    final groups = <_Scope, List<_Mark>>{};
    for (final r in rows) {
      final key = (
        id: r.subjectId ?? r.examSubjectId,
        name: r.subject ?? '영역 미확인',
        grade: r.gradeLevel,
        max: r.maxScore,
        manual: false,
      );
      groups.putIfAbsent(key, () => []).add((
        source: (r.id, r.revision),
        at: r.submittedAt,
        title: '${r.title} · ${r.attemptNumber}회',
        raw: r.rawScore,
        grade: r.gradeLabel,
        record: r,
      ));
    }
    for (final r in manual) {
      final raw = r.input.rawScore;
      if (raw == null) continue;
      final key = (
        id: r.subjectId,
        name: r.input.subjectLabel,
        grade: r.gradeLevel as int?,
        max: r.input.maxScore,
        manual: true,
      );
      groups.putIfAbsent(key, () => []).add((
        source: (r.id, r.revision.toString()),
        at: r.submittedAt,
        title: r.title,
        raw: raw,
        grade: r.grade.fullLabel,
        record: null,
      ));
    }
    if (groups.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      title: const Text('영역별 원점수 범위'),
      subtitle: const Text('현재 목록 · 입력·제출 순서'),
      children: [
        const Text('시험마다 난이도가 달라요. 점수 범위는 현재 목록의 최저점과 최고점이에요.'),
        for (final entry in groups.entries) _series(entry.key, entry.value),
      ],
    );
  }

  Widget _series(_Scope scope, List<_Mark> marks) {
    marks.sort((a, b) => a.at.compareTo(b.at));
    final scores = marks.map((e) => e.raw).toList()..sort();
    final spread = observe(
      'M2',
      marks.length < 2 ? null : scores.last - scores.first,
      '${marks.first.at.toUtc()} ~ ${marks.last.at.toUtc()}',
      marks.map((m) => m.source),
      partial: true,
    );
    final delta = marks.last.raw - marks.first.raw;
    return ExpansionTile(
      title: Text(
        '${scope.name} · ${scope.manual ? "직접 입력" : "자동채점"} · ${scope.max}점 만점${scope.grade == null ? "" : " · 고${scope.grade}"}',
      ),
      subtitle: Text(
        marks.length < 2
            ? '기록 1회 · 변화 비교 대기'
            : '${marks.length}회 · ${scores.first}~${scores.last}점${marks.first.at == marks.last.at ? "" : " · 처음 대비 ${delta > 0 ? "+" : ""}${num.parse(delta.toStringAsFixed(3))}점"}',
      ),
      children: [
        if (spread.value != null)
          Text(
            '최대 차이 ${num.parse(spread.value!.toStringAsFixed(3))}점 · 분석 대상 ${spread.samples}회',
          ),
        for (final m in marks)
          ListTile(
            title: Text(m.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${m.raw}점 · ${m.grade}'),
                LinearProgressIndicator(value: m.raw / scope.max),
              ],
            ),
            onTap: m.record == null ? null : () => open(m.record!),
            trailing: m.record == null ? null : const Icon(Icons.chevron_right),
          ),
      ],
    );
  }
}

bool priorPaper(MockResultRecord a, MockResultRecord b) =>
    a.id != b.id &&
    a.submittedAt.isBefore(b.submittedAt) &&
    a.examId == b.examId &&
    a.examSubjectId == b.examSubjectId &&
    a.variant == b.variant &&
    a.keyId == b.keyId &&
    a.maxScore == b.maxScore;

/// The immutable key version and original question number identify legacy
/// questions. Modern keys additionally carry the unique question id.
List<AnswerReview>? recovered(ScoreResult old, ScoreResult current) {
  if (old.answers.length != current.answers.length) return null;
  final result = <AnswerReview>[];
  for (final a in old.answers) {
    final b = current.answers[a.number - 1];
    if (a.questionId != b.questionId ||
        a.answerType != b.answerType ||
        a.points != b.points ||
        a.allCredit != b.allCredit ||
        a.acceptedAnswers.length != b.acceptedAnswers.length ||
        !a.acceptedAnswers.every(b.acceptedAnswers.contains)) {
      return null;
    }
    if (!a.isCorrect && b.isCorrect) result.add(b);
  }
  return result;
}

class MockComparison extends StatefulWidget {
  const MockComparison({
    super.key,
    required this.record,
    required this.current,
    required this.history,
    required this.fetch,
    this.notes,
  });
  final WrongNoteRepository? notes;
  final MockResultRecord record;
  final ScoringAttempt current;
  final List<MockResultRecord> history;
  final Future<ScoringAttempt> Function(MockResultRecord) fetch;
  @override
  State<MockComparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<MockComparison> {
  MockResultRecord? chosen;
  ScoringAttempt? previous;
  bool loading = false, failed = false;
  Future<void> choose(MockResultRecord r) async {
    setState(() {
      chosen = r;
      previous = null;
      loading = true;
      failed = false;
    });
    try {
      final value = await widget.fetch(r);
      if (mounted) setState(() => previous = value);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.record;
    final candidates = widget.history
        .where(
          (r) =>
              priorPaper(r, now) ||
              (r.submittedAt.isBefore(now.submittedAt) &&
                  r.examId != now.examId &&
                  r.subjectId != null &&
                  r.subjectId == now.subjectId &&
                  r.gradeLevel != null &&
                  r.gradeLevel == now.gradeLevel &&
                  r.maxScore == now.maxScore &&
                  r.subject == now.subject),
        )
        .toList();
    if (candidates.isEmpty) {
      return const ListTile(
        title: Text('다시 풀기 결과와 배점별 비교'),
        subtitle: Text('현재 목록에 비교할 이전 응시가 없어요.'),
      );
    }
    return ExpansionTile(
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: const Text('다시 풀기 결과와 배점별 비교'),
      subtitle: const Text('현재 목록에서 이전 응시 하나를 선택하세요.'),
      children: [
        for (final r in candidates)
          ListTile(
            selected: chosen == r,
            selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
            trailing: chosen == r
                ? const Icon(Icons.check, semanticLabel: '선택됨')
                : null,
            title: Text('${r.title} · ${r.attemptNumber}회차'),
            subtitle: Text(
              priorPaper(r, now) ? '같은 시험지 · 다시 맞힌 문항 확인' : '다른 시험 · 배점별 감점 확인',
            ),
            onTap: loading ? null : () => choose(r),
          ),
        if (loading) const LinearProgressIndicator(),
        if (failed) const Text('이전 응시를 불러오지 못했어요. 다시 선택해주세요.'),
        if (previous != null) ...comparison(previous!, widget.current),
      ],
    );
  }

  List<Widget> comparison(ScoringAttempt old, ScoringAttempt now) {
    final a = old.result!, b = now.result!;
    final items = <Widget>[];
    if (priorPaper(chosen!, widget.record)) {
      final restored =
          old.draft.availability.scoringVersion ==
              now.draft.availability.scoringVersion
          ? recovered(a, b)
          : null;
      final recovery = observe(
        'M7',
        restored?.length,
        '${chosen!.submittedAt} ~ ${widget.record.submittedAt}',
        [(old.id, chosen!.revision), (now.id, widget.record.revision)],
        comparison: true,
      );
      if (restored == null) {
        return [const Text('채점 기준이 달라 문항별 비교가 어려워요.')];
      } else {
        final retry = [
          for (final q in a.answers)
            if (!q.isCorrect) b.answers[q.number - 1],
        ];
        items.add(
          Text(
            '다시 풀기 결과 · ${chosen!.rawScore}점 → ${widget.record.rawScore}점',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        );
        items.add(
          Text(
            '이전 오답·미응답 ${retry.length}문항 중 ${recovery.value}문항에서 ${sumScores(restored.map((q) => q.points))}점을 얻었어요.',
          ),
        );
        for (final group in {
          '다시 맞힌 문항': restored,
          '다시 틀린 문항': retry.where((q) => !q.isCorrect && q.submitted != null),
          '미응답': retry.where((q) => !q.isCorrect && q.submitted == null),
        }.entries) {
          items.add(
            Text(
              '${group.key} · ${group.value.length}문항${group.value.isEmpty ? "" : " · ${group.value.map((q) => q.number).join(", ")}번"}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: switch (group.key) {
                  '다시 맞힌 문항' => AnswerStatus.earned.color,
                  '다시 틀린 문항' => AnswerStatus.wrong.color,
                  _ => AnswerStatus.blank.color,
                },
              ),
            ),
          );
        }
      }
      final notes = widget.notes;
      final prior = chosen!;
      if (notes is SupabaseWrongNoteRepository) {
        items.add(
          ReviewTimeline(
            key: ValueKey((prior.id, widget.record.id, notes.owner)),
            before: prior.submittedAt,
            after: widget.record.submittedAt,
            load: () => fetchReviewSteps(notes, prior, widget.record, a, b),
          ),
        );
      }
    }
    final points =
        a.answers
            .map((q) => q.points)
            .toSet()
            .intersection(b.answers.map((q) => q.points).toSet())
            .toList()
          ..sort();
    if (points.isEmpty) items.add(const Text('공통 배점이 없어요.'));
    for (final p in points) {
      final first = LossSummary(a.answers.where((q) => q.points == p));
      final second = LossSummary(b.answers.where((q) => q.points == p));
      items.add(
        ListTile(
          title: Text(
            '$p점 문항${first.loss > 0 && second.loss > 0 ? " · 두 번 모두 감점" : ""}',
          ),
          subtitle: Text('이전 ${first.label}\n이번 ${second.label}'),
        ),
      );
    }
    return items;
  }
}

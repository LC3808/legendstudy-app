import 'package:flutter/material.dart';

import '../internal_grades/analysis_evidence.dart';

import '../study/scoring/mock_result_history.dart';
import '../study/scoring/scoring_models.dart';
import 'wrong_notes.dart';

typedef ReviewStep = ({int number, DateTime reviewedAt, String status});
typedef ReviewEvent = ({int number, int revision, String state, DateTime time});

/// Only called for two detail snapshots verified against the same immutable
/// answer key and scoring rules. Review state alone cannot establish timing.
List<ReviewStep> reviewSteps({
  required DateTime before,
  required DateTime after,
  required List<AnswerReview> original,
  required List<AnswerReview> retry,
  required Iterable<ReviewEvent> events,
}) {
  final last = <int, ReviewEvent>{};
  for (final e in events) {
    if (!e.time.isAfter(before) || !e.time.isBefore(after)) continue;
    if ((last[e.number]?.revision ?? 0) < e.revision) last[e.number] = e;
  }
  return [
    for (final q in original)
      if (!q.isCorrect && last[q.number]?.state == 'reviewed')
        (
          number: q.number,
          reviewedAt: last[q.number]!.time,
          status: retry[q.number - 1].isCorrect
              ? '다시 맞힌 문제'
              : retry[q.number - 1].submitted == null
              ? '미응답'
              : '다시 틀린 문제',
        ),
  ]..sort((a, b) => a.reviewedAt.compareTo(b.reviewedAt));
}

Future<List<ReviewStep>> fetchReviewSteps(
  SupabaseWrongNoteRepository repo,
  MockResultRecord prior,
  MockResultRecord current,
  ScoreResult old,
  ScoreResult retry,
) async {
  repo.checkOwner();
  final filter = WrongNoteFilter(examId: prior.examId, attemptId: prior.id);
  final visible = await repo.list('all', filter: filter);
  if (visible.length == 50) {
    visible.addAll(await repo.list('all', filter: filter, after: visible.last));
  }
  final eligible = old.answers
      .where(
        (q) =>
            !q.isCorrect &&
            visible.any(
              (n) => matchesAttempt(n, (
                owner: repo.owner!,
                attemptId: prior.id,
                examId: prior.examId,
                keyId: prior.keyId,
                subjectId: prior.examSubjectId,
                variant: prior.variant.trim(),
                number: q.number,
                submitted: q.submitted,
              )),
            ),
      )
      .toList();
  if (eligible.isEmpty) return [];
  repo.checkOwner();
  final rows = await repo.client
      .from('wrong_note_review_events')
      .select('question_number,revision,state,recorded_at')
      .eq('user_id', repo.owner!)
      .eq('answer_key_version_id', prior.keyId)
      .inFilter('question_number', eligible.map((a) => a.number).toList())
      .gt('recorded_at', prior.submittedAt.toUtc().toIso8601String())
      .lt('recorded_at', current.submittedAt.toUtc().toIso8601String())
      .limit(101);
  repo.checkOwner();
  // Refuse a truncated event history: later revisions may revoke review.
  if (rows.length > 100) throw const FormatException('REVIEW_WINDOW_TOO_LARGE');
  return reviewSteps(
    before: prior.submittedAt,
    after: current.submittedAt,
    original: eligible,
    retry: retry.answers,
    events: rows.map(
      (r) => (
        number: r['question_number'] as int,
        revision: r['revision'] as int,
        state: r['state'] as String,
        time: DateTime.parse(r['recorded_at'] as String),
      ),
    ),
  );
}

String _kst(DateTime time) =>
    time.toUtc().add(const Duration(hours: 9)).toString().substring(0, 19);

class ReviewTimeline extends StatefulWidget {
  const ReviewTimeline({
    super.key,
    required this.before,
    required this.after,
    required this.load,
  });
  final DateTime before, after;
  final Future<List<ReviewStep>> Function() load;
  @override
  State<ReviewTimeline> createState() => _TimelineState();
}

class _TimelineState extends State<ReviewTimeline> {
  bool loading = false;
  List<ReviewStep>? steps;
  String? error;

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
      steps = null;
    });
    try {
      final data = await widget.load();
      if (mounted) setState(() => steps = data);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? '복습 이력 범위를 확인할 수 없어요.'
              : '복습 이력을 불러오지 못했어요.',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = this.steps;
    final missed = steps == null
        ? null
        : observe(
            'M8',
            steps.where((s) => s.status == '다시 틀린 문제').length,
            '${widget.before} ~ ${widget.after}',
            steps.map((s) => ('review/${s.number}/${s.reviewedAt}', null)),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.history),
          onPressed: loading ? null : load,
          label: Text(
            steps == null && error == null ? '복습 후 다시 틀린 문제 보기' : '복습 이력 새로고침',
          ),
        ),
        if (loading)
          const LinearProgressIndicator()
        else if (error != null)
          Text(error!)
        else if (steps != null) ...[
          Text('이전 응시 · ${_kst(widget.before)} KST'),
          if (steps.isEmpty)
            const Text('두 응시 사이 복습 완료가 확인된 활성 오답이 없어요.')
          else ...[
            for (final s in steps)
              Text('${s.number}번 · ${_kst(s.reviewedAt)} 복습 → ${s.status}'),
            Text(
              '복습 ${steps.length}문항 중 다시 틀린 문제 ${missed?.value}개 · 미응답 ${steps.where((s) => s.status == "미응답").length}개',
            ),
          ],
          Text('다시 풀기 · ${_kst(widget.after)} KST'),
        ],
      ],
    );
  }
}

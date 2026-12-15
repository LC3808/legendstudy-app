import '../../analytics/usage_actions.dart';
import '../../analytics/domain/analytics_events.dart';
import '../../wrong_notes/wrong_note_host.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'scoring_display_title.dart';
import 'scoring_models.dart';
import 'exam_title_banner.dart';
import 'practice_grade.dart';
import 'mock_result_history.dart';

/// Presentation only; the immutable score, answer and provenance stay intact.
class ScoringResultView extends StatelessWidget {
  const ScoringResultView({
    super.key,
    required this.attempt,
    required this.guest,
    this.sessionChanges,
    this.canReadResult,
    this.storedResult,
    this.gradeMessage,
  });
  final MockResultRecord? storedResult;
  final String? gradeMessage;
  final ScoringAttempt attempt;
  final bool guest;
  final Listenable? sessionChanges;
  final bool Function()? canReadResult;

  void openAnswers(BuildContext context, [int? number]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScoringAnswersPage(
          attempt: attempt,
          initialQuestion: number,
          sessionChanges: sessionChanges,
          canReadResult: canReadResult,
        ),
      ),
    );
  }

  Widget numbers(
    BuildContext context,
    String label,
    List<int> values,
    Color color,
  ) {
    if (values.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTokens.sectionTitle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in values)
                Semantics(
                  label: '$label $n번, 답안 확인',
                  button: true,
                  child: ExcludeSemantics(
                    child: OutlinedButton(
                      key: ValueKey('review-jump-$n'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: color,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => openAnswers(context, n),
                      child: Text('$n번'),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final score = attempt.result!;
    // Version-pinned resolver enforces official A/B before external C and
    // backtested internal D. Stored authenticated projections stay authoritative.
    final referenceGrade = PracticeGrade.forAttempt(attempt);
    final grade =
        gradeMessage ??
        storedResult?.gradeLabel ??
        referenceGrade?.label ??
        (score.hasGradeBasis && score.grade != null
            ? score.gradeLabel
            : '등급 산출 준비 중');
    final cuts =
        gradeMessage != null || storedResult?.gradeKind == 'unavailable'
        ? <(int, num, num)>[]
        : storedResult?.cutoffRows ??
              [
                for (final (i, b)
                    in (referenceGrade?.thresholds ?? const <List<num>>[])
                        .indexed)
                  if (b.length == 2) (i + 1, b.first, b.last),
              ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExamTitleBanner(title: attempt.title, subject: attempt.subject),
        if (storedResult?.examContext.isNotEmpty == true)
          Text(storedResult!.examContext, style: AppTokens.caption),
        const SizedBox(height: 20),
        Container(
          key: const Key('score-summary-banner'),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            border: Border.all(color: AppTokens.cardBorder, width: 1.25),
            boxShadow: AppTokens.majorSurfaceShadow,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Metric(
                      '원점수',
                      '${score.rawScore} / ${score.maxScore}점',
                      '${score.rawScore}',
                      ' / ${score.maxScore}점',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _GradeMetric(grade)),
                ],
              ),
              const Divider(height: 32),
              Row(
                children: [
                  Expanded(
                    child: _ResultStat(
                      '정답',
                      '${score.correctCount} / ${score.answers.length}',
                      AppTokens.info,
                    ),
                  ),
                  Expanded(
                    child: _ResultStat(
                      '오답',
                      '${score.wrong.length}',
                      AppTokens.dangerInk,
                    ),
                  ),
                  Expanded(
                    child: _ResultStat(
                      '미응답',
                      '${score.unanswered.length}',
                      AppTokens.textSecondary,
                    ),
                  ),
                ],
              ),
              if (cuts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Material(
                  color: Colors.transparent,
                  child: ExpansionTile(
                    onExpansionChanged: (open) {
                      if (open) {
                        UsageActions.record(
                          context,
                          AnalyticsEvents.resultCutoffView,
                        );
                      }
                    },
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(
                      top: BorderSide(color: AppTokens.cardBorder),
                    ),
                    collapsedShape: const Border(
                      top: BorderSide(color: AppTokens.cardBorder),
                    ),
                    title: const Text('적용 등급컷'),
                    children: [
                      for (final (g, l, h) in cuts)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 4,
                          ),
                          child: Row(
                            children: [
                              Text('$g등급'),
                              const Spacer(),
                              Text(
                                l == h ? '$l점' : '$l~$h점',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => openAnswers(context),
          icon: const Icon(Icons.fact_check_outlined),
          label: const Text('답안 확인'),
          style: FilledButton.styleFrom(
            backgroundColor: AppTokens.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 52),
          ),
        ),
        if (!guest) WrongNoteEntry(attemptId: attempt.id, label: '오답노트 확인'),
        numbers(context, '틀린 문제', score.wrong, AppTokens.dangerInk),
        numbers(context, '미응답 문제', score.unanswered, AppTokens.textSecondary),
      ],
    );
  }
}

class _GradeMetric extends StatelessWidget {
  const _GradeMetric(this.grade);
  final String grade;
  @override
  Widget build(BuildContext context) {
    final m = RegExp(r'^(예상 |실제 |추정 )?([0-9~]+)등급$').firstMatch(grade);
    if (m == null) {
      return Text(
        grade,
        textAlign: TextAlign.center,
        style: AppTokens.sectionTitle,
      );
    }
    return _Metric('${m[1] ?? ""}등급', grade, m[2]!, '등급');
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.description, this.value, this.unit);
  final String label, description, value, unit;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label, $description',
    excludeSemantics: true,
    child: Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTokens.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              text: value,
              style: const TextStyle(
                color: AppTokens.primary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
              children: [
                TextSpan(
                  text: unit,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _ResultStat extends StatelessWidget {
  const _ResultStat(this.label, this.value, this.color);
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: TextStyle(
          color: color,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class ScoringAnswersPage extends StatefulWidget {
  const ScoringAnswersPage({
    super.key,
    required this.attempt,
    this.initialQuestion,
    this.sessionChanges,
    this.canReadResult,
  });
  final ScoringAttempt attempt;
  final int? initialQuestion;
  final Listenable? sessionChanges;
  final bool Function()? canReadResult;
  @override
  State<ScoringAnswersPage> createState() => _ScoringAnswersPageState();
}

class _ScoringAnswersPageState extends State<ScoringAnswersPage> {
  final anchors = <int, GlobalKey>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = anchors[widget.initialQuestion]?.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: 0.05);
    });
  }

  Widget page(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('답안 확인')),
    body: SafeArea(
      child: widget.canReadResult?.call() == false
          ? const Center(child: Text('이 계정의 결과를 확인할 수 없어요.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    scoringResultTitle(
                      widget.attempt.title,
                      widget.attempt.subject,
                    ),
                    style: AppTokens.sectionTitle,
                  ),
                  const SizedBox(height: 16),
                  const _AnswerLine([
                    '문항 · 결과',
                    '내 답',
                    '정답',
                    '배점',
                  ], header: true),
                  for (final review in widget.attempt.result!.answers)
                    Padding(
                      key: anchors.putIfAbsent(
                        review.number,
                        () => GlobalKey(),
                      ),
                      padding: const EdgeInsets.only(bottom: 2),
                      child: _AnswerCard(review),
                    ),
                ],
              ),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) => widget.sessionChanges == null
      ? page(context)
      : ListenableBuilder(
          listenable: widget.sessionChanges!,
          builder: (context, _) => page(context),
        );
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard(this.review);
  final AnswerReview review;
  @override
  Widget build(BuildContext context) {
    final a = review;
    final label = a.allCredit
        ? '전원 정답'
        : a.submitted == null
        ? '미응답'
        : a.isCorrect
        ? '정답'
        : '오답';
    final color = a.isCorrect
        ? AppTokens.info
        : a.submitted == null
        ? AppTokens.textSecondary
        : AppTokens.dangerInk;
    final own = a.submitted == null ? '미응답' : a.formatAnswer(a.submitted);
    return Semantics(
      label:
          '${a.number}번, 내 답 $own, 정답 ${a.correctLabel}, $label, 배점 ${a.points}점',
      child: ExcludeSemantics(
        child: _AnswerLine([
          '${a.number}번 · $label',
          own,
          a.correctLabel,
          '${a.points}점',
        ], color: color),
      ),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine(
    this.cells, {
    this.header = false,
    this.color = AppTokens.textSecondary,
  });
  final List<String> cells;
  final bool header;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 46),
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
    decoration: BoxDecoration(
      color: header ? Colors.transparent : color.withValues(alpha: 0.045),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        for (final (i, text) in cells.indexed)
          Expanded(
            flex: i == 0 ? 5 : 3,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: header ? FontWeight.w600 : FontWeight.w700,
                fontSize: header ? 13 : 15,
                color: header || i == 3
                    ? AppTokens.textSecondary
                    : i == 2
                    ? AppTokens.info
                    : color,
              ),
            ),
          ),
      ],
    ),
  );
}

import '../../exams/mock_loss.dart';
import '../../exams/classified_practice.dart';
import '../../analytics/usage_actions.dart';
import '../../analytics/domain/analytics_events.dart';
import '../../wrong_notes/wrong_note_host.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import 'scoring_display_title.dart';
import 'scoring_models.dart';
import 'exam_title_banner.dart';
import 'practice_grade.dart';
import 'mock_result_history.dart';

const _qaAnalysis = bool.fromEnvironment('APP96_QA');
const _correctInk = _qaAnalysis ? AppTokens.analysisCorrect : AppTokens.info;
const _wrongInk = _qaAnalysis ? AppTokens.analysisLoss : AppTokens.dangerInk;
const _blankInk = _qaAnalysis
    ? AppTokens.analysisMissing
    : AppTokens.textSecondary;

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
    final scope = guest
        ? null
        : ProviderScope.containerOf(context, listen: false);
    final owner = scope != null && scope.read(wrongNoteEnabledProvider)
        ? scope.read(wrongNoteRepositoryProvider)?.owner
        : null;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScoringAnswersPage(
          attempt: attempt,
          initialQuestion: number,
          owner: owner,
          record: storedResult,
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
    final largeStats =
        _qaAnalysis && MediaQuery.textScalerOf(context).scale(20) > 26;
    final correct = _ResultStat(
      '정답',
      '${score.correctCount} / ${score.answers.length}',
      _correctInk,
    );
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
    final raw = _Metric(
      '원점수',
      '${score.rawScore} / ${score.maxScore}점',
      '${score.rawScore}',
      ' / ${score.maxScore}점',
    );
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
              if (largeStats && grade == '등급 산출 준비 중') ...[
                Center(child: raw),
                const SizedBox(height: 6),
                Center(child: _GradeMetric(grade)),
              ] else
                Row(
                  children: [
                    Expanded(child: raw),
                    const SizedBox(width: 12),
                    Expanded(child: _GradeMetric(grade)),
                  ],
                ),
              const Divider(height: 32),
              if (largeStats) ...[
                Center(child: correct),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  if (!largeStats) Expanded(child: correct),
                  Expanded(
                    child: _ResultStat(
                      '오답',
                      '${score.wrong.length}',
                      _wrongInk,
                    ),
                  ),
                  Expanded(
                    child: _ResultStat(
                      '미응답',
                      '${score.unanswered.length}',
                      _blankInk,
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
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  textAlign: TextAlign.end,
                                  l == h ? '$l점' : '$l~$h점',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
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
        if (!guest && const bool.fromEnvironment('APP96_QA'))
          MockLossPanel(
            score: score,
            onQuestion: (n) => openAnswers(context, n),
          )
        else ...[
          numbers(context, '틀린 문제', score.wrong, AppTokens.dangerInk),
          numbers(context, '미응답 문제', score.unanswered, AppTokens.textSecondary),
        ],
        if (!guest &&
            const bool.fromEnvironment('APP96_QA') &&
            const bool.fromEnvironment('APP96_M9'))
          ClassifiedPractice(
            key: ValueKey(attempt.id),
            attempt: attempt.id,
            onAnswer: (n) => openAnswers(context, n),
          ),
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
        style: _qaAnalysis && grade == '등급 산출 준비 중'
            ? AppTokens.caption
            : AppTokens.sectionTitle,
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
              style: TextStyle(
                color: !_qaAnalysis
                    ? AppTokens.primary
                    : label.startsWith('예상') || label.startsWith('추정')
                    ? AppTokens.analysisForecast
                    : AppTokens.analysisActual,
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
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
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
    this.owner,
    this.record,
    this.sessionChanges,
    this.canReadResult,
  });
  final ScoringAttempt attempt;
  final int? initialQuestion;
  final String? owner;
  final MockResultRecord? record;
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
    final number = widget.initialQuestion;
    if (const bool.fromEnvironment('APP96_QA') &&
        number != null &&
        number >= 1 &&
        number <= widget.attempt.result!.answers.length) {
      final answer = widget.attempt.result!.answers[number - 1];
      if (!answer.isCorrect) filter = answer.submitted == null ? 2 : 1;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = anchors[widget.initialQuestion]?.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: 0.05);
    });
  }

  int filter = 0;
  Widget page(BuildContext context) {
    if (widget.canReadResult?.call() == false) {
      return Scaffold(
        appBar: AppBar(title: const Text('답안 확인')),
        body: const Center(child: Text('이 계정의 결과를 확인할 수 없어요.')),
      );
    }
    final score = widget.attempt.result!;
    final visible = score.answers.where(
      (a) => switch (filter) {
        1 => a.submitted != null && !a.isCorrect,
        2 => a.submitted == null,
        _ => true,
      },
    );
    final title = scoringDisplayTitle(widget.attempt.title);
    final sub = [
      if (widget.record?.gradeLevel != null)
        scoringExamContext(title, gradeLevel: widget.record!.gradeLevel),
      widget.attempt.subject ?? '',
    ].where((s) => s.isNotEmpty).join(' · ');
    final media = MediaQuery.of(context);
    final large = media.textScaler.scale(14) > 17 || media.size.width < 350;
    final scrollHeader =
        media.size.height < 580 || media.textScaler.scale(14) > 21;
    final top = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: AppTokens.sectionTitle),
        if (sub.isNotEmpty) Text(sub, style: AppTokens.body),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final (name, count, color) in [
              ('정답', score.correctCount, _correctInk),
              ('오답', score.wrong.length, _wrongInk),
              ('미응답', score.unanswered.length, _blankInk),
            ])
              Text(
                '$name $count',
                style: AppTokens.body.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, label) in [
              '전체 ${score.answers.length}',
              '오답 ${score.wrong.length}',
              '미응답 ${score.unanswered.length}',
            ].indexed)
              ChoiceChip(
                key: ValueKey('answers-filter-$i'),
                selected: filter == i,
                showCheckmark: false,
                selectedColor: AppTokens.primary,
                side: BorderSide(
                  color: filter == i ? AppTokens.primary : AppTokens.cardBorder,
                ),
                label: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: filter == i ? Colors.white : AppTokens.textSecondary,
                  ),
                ),
                labelPadding: const EdgeInsets.symmetric(horizontal: 5),
                onSelected: (_) {
                  if (filter == i) return;
                  setState(() => filter = i);
                  if (scroll.hasClients) scroll.jumpTo(0);
                },
              ),
          ],
        ),
        const SizedBox(height: 6),
        _AnswerLine(large: large, links: widget.owner != null),
      ],
    );
    final list = SingleChildScrollView(
      controller: scroll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (scrollHeader) top,
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Text(
                filter == 1 ? '틀린 문항이 없어요.' : '모든 문항에 답했어요.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final review in visible)
            Padding(
              key: anchors.putIfAbsent(review.number, () => GlobalKey()),
              padding: EdgeInsets.zero,
              child: _AnswerLine(
                large: large,
                links: widget.owner != null,
                answer: review,
                onOpen: () => open(review),
              ),
            ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('답안 확인')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!scrollHeader) top,
              Expanded(child: list),
            ],
          ),
        ),
      ),
    );
  }

  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void open(AnswerReview a) {
    if (a.isCorrect ||
        widget.owner == null ||
        widget.canReadResult?.call() == false) {
      return;
    }
    final attempt = widget.attempt;
    final key = attempt.draft.availability;
    final record = widget.record;
    if (key.answerKeyVersionId == null ||
        key.paperVariant == null ||
        (record != null &&
            (record.id != attempt.id ||
                record.keyId != key.answerKeyVersionId ||
                record.examSubjectId != key.examSubjectId ||
                record.variant != key.paperVariant))) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('이 응시의 오답을 확인할 수 없어요.')));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WrongNoteHost(
          attemptId: attempt.id,
          target: (
            owner: widget.owner!,
            attemptId: attempt.id,
            examId: record?.examId,
            keyId: key.answerKeyVersionId!,
            subjectId: key.examSubjectId,
            variant: key.paperVariant!.trim(),
            number: a.number,
            submitted: a.submitted,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.sessionChanges == null
      ? page(context)
      : ListenableBuilder(
          listenable: widget.sessionChanges!,
          builder: (context, _) => page(context),
        );
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({
    required this.large,
    required this.links,
    this.answer,
    this.onOpen,
  });
  final bool large, links;
  final AnswerReview? answer;
  final VoidCallback? onOpen;
  @override
  Widget build(BuildContext context) {
    final a = answer;
    final status = a == null
        ? ''
        : a.allCredit
        ? '전원 정답'
        : a.isCorrect
        ? '정답'
        : a.submitted == null
        ? '미응답'
        : '오답';
    final color = a == null
        ? AppTokens.textSecondary
        : a.isCorrect
        ? _correctInk
        : a.submitted == null
        ? _blankInk
        : _wrongInk;
    final own = a == null
        ? '내 답'
        : a.submitted == null
        ? '미응답'
        : a.formatAnswer(a.submitted);
    final symbol = a == null
        ? '문항'
        : '${a.number}번 ${a.isCorrect
              ? '○'
              : a.submitted == null
              ? '–'
              : '×'}';
    final cells = [
      symbol,
      own,
      a?.correctLabel ?? '정답',
      a == null ? '배점' : '${a.points}점',
    ];
    final values = Row(
      children: [
        for (final (i, text) in cells.indexed)
          Expanded(
            flex: i == 0 ? 13 : 11,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: a == null || i == 3
                    ? FontWeight.w500
                    : FontWeight.w700,
                fontSize: a == null
                    ? 13
                    : i == 3
                    ? 14
                    : 16,
                color: a == null || i == 3
                    ? AppTokens.textSecondary
                    : i == 2
                    ? AppTokens.info
                    : color,
              ),
            ),
          ),
      ],
    );
    final info = a == null
        ? values
        : Semantics(
            label:
                '${a.number}번, 내 답 $own, 정답 ${a.correctLabel}, $status, 배점 ${a.points}점',
            excludeSemantics: true,
            child: values,
          );
    final action = links && a != null && !a.isCorrect
        ? TextButton(
            key: ValueKey('note-${a.number}'),
            onPressed: onOpen,
            style: TextButton.styleFrom(
              foregroundColor: AppTokens.primary,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 2),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    '오답노트',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                ),
                Icon(Icons.chevron_right, size: 18),
              ],
            ),
          )
        : null;
    return Container(
      constraints: BoxConstraints(minHeight: a == null ? 36 : 56),
      padding: EdgeInsets.symmetric(vertical: large ? 6 : 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: a == null
            ? AppTokens.primary.withValues(alpha: 0.055)
            : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: AppTokens.cardBorder.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: large
          ? Column(
              children: [
                info,
                if (action != null)
                  Align(alignment: Alignment.centerRight, child: action),
              ],
            )
          : Row(
              children: [
                Expanded(child: info),
                if (links) SizedBox(width: 88, child: action),
              ],
            ),
    );
  }
}

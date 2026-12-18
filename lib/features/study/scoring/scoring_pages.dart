import 'mock_result_history.dart';
import '../../lab/mock_results_panel.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../application/study_controller.dart';
import '../domain/study_models.dart';
import 'scoring_models.dart';
import 'scoring_result_view.dart';
import 'scoring_display_title.dart';

Future<void> confirmScoringSubmit(
  BuildContext context,
  StudyController c,
) async {
  final id = c.draft?.id, epoch = c.viewGeneration;
  final blank = c.draft?.answers?.unanswered ?? 0;
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('시험을 제출할까요?'),
      content: Text(blank > 0 ? '아직 답하지 않은 문제가 $blank개 있어요.' : '모든 문항에 답했어요.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('돌아가기'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('제출하고 채점하기'),
        ),
      ],
    ),
  );
  if (yes == true && c.viewGeneration == epoch && c.draft?.id == id) {
    await c.end();
  }
}

class AnswerEntryPage extends StatefulWidget {
  const AnswerEntryPage({super.key, required this.study});
  final StudyController study;
  @override
  State<AnswerEntryPage> createState() => _AnswerEntryPageState();
}

class _AnswerEntryPageState extends State<AnswerEntryPage> {
  late final epoch = widget.study.viewGeneration;
  final anchors = <int, GlobalKey>{};
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.study,
    builder: (context, _) {
      final c = widget.study, d = c.draft;
      if (epoch != c.viewGeneration) {
        return const Scaffold(
          body: SafeArea(
            child: Center(child: Text('계정이 변경되었어요. 학습 화면으로 돌아가 주세요.')),
          ),
        );
      }
      if (d?.answers == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('시험 결과')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: c.attempts.isEmpty
                  ? const Text('시험 기록을 확인해 주세요.')
                  : ScoringAttemptView(study: c, id: c.attempts.last.id),
            ),
          ),
        );
      }
      final draft = d!.answers!,
          enabled =
              d.phase == TimerPhase.running &&
              !d.frozen &&
              !c.busy &&
              !c.recovery;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            scoringDisplayTitle(d.mock!.title),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  children: [
                    Semantics(
                      label: '남은 시간',
                      value:
                          '${(c.remainingMs.clamp(0, 43200000) / 60000).ceil()}분',
                      liveRegion: false,
                      child: ExcludeSemantics(
                        child: Text(
                          timerDigits(c.remainingMs.clamp(0, 43200000)),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    Text('답안 ${draft.answered} / ${draft.answers.length}'),
                    if (d.frozen)
                      const Text('시험 시간이 끝났어요.')
                    else if (d.phase == TimerPhase.paused)
                      const Text('일시정지 중'),
                    if (d.frozen) Text('미응답 ${draft.unanswered}문항'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: LinearProgressIndicator(
                  value: draft.answered / draft.answers.length,
                  semanticsLabel:
                      '답안 입력 ${draft.answered} / ${draft.answers.length}문항',
                ),
              ),
              TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (ctx) => SafeArea(
                    child: SizedBox(
                      height: MediaQuery.sizeOf(ctx).height * .65,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          children: [
                            for (var n = 1; n <= draft.answers.length; n++)
                              Semantics(
                                label:
                                    '$n번 ${draft.answers[n - 1] == null ? '미응답' : '답변함'}',
                                button: true,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(56, 48),
                                  ),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    final target = anchors[n]?.currentContext;
                                    if (target != null) {
                                      Scrollable.ensureVisible(
                                        target,
                                        duration: Duration.zero,
                                      );
                                    }
                                  },
                                  child: Text(
                                    '$n${draft.answers[n - 1] == null ? ' ·' : ' ✓'}',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('문항 바로가기'),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    children: [
                      for (var n = 1; n <= draft.answers.length; n++)
                        Column(
                          key: anchors.putIfAbsent(n, () => GlobalKey()),
                          children: [
                            if ((n - 1) % 5 == 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '$n–${(n + 4).clamp(1, draft.answers.length)}번',
                                    style: const TextStyle(
                                      color: AppTokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            Row(
                              children: [
                                SizedBox(
                                  width: 32,
                                  child: Text(
                                    '$n',
                                    maxLines: 1,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                if (draft.questions[n - 1].answerType ==
                                    'numeric')
                                  Expanded(
                                    child: NumericAnswerField(
                                      key: ValueKey('numeric-$n'),
                                      number: n,
                                      value: draft.answers[n - 1],
                                      enabled: enabled,
                                      onChanged: (v) async {
                                        await c.selectAnswer(n, v);
                                        if (c.draft?.answers?.answers[n - 1] !=
                                            v) {
                                          throw StateError(
                                            'Answer not persisted',
                                          );
                                        }
                                      },
                                    ),
                                  )
                                else
                                  for (var choice = 1; choice <= 5; choice++)
                                    Expanded(
                                      child: Semantics(
                                        label: '$n번, $choice번 선택지',
                                        selected:
                                            draft.answers[n - 1] == choice,
                                        enabled: enabled,
                                        button: true,
                                        child: ExcludeSemantics(
                                          child: TextButton(
                                            key: ValueKey('answer-$n-$choice'),
                                            style: TextButton.styleFrom(
                                              minimumSize: const Size(48, 48),
                                              padding: EdgeInsets.zero,
                                              foregroundColor:
                                                  AppTokens.textPrimary,
                                              disabledForegroundColor:
                                                  AppTokens.textSecondary,
                                            ),
                                            onPressed: enabled
                                                ? () => c.selectAnswer(
                                                    n,
                                                    draft.answers[n - 1] ==
                                                            choice
                                                        ? null
                                                        : choice,
                                                  )
                                                : null,
                                            child: Container(
                                              key: ValueKey(
                                                'answer-mark-$n-$choice',
                                              ),
                                              alignment: Alignment.center,
                                              width:
                                                  (32 *
                                                          MediaQuery.textScalerOf(
                                                            context,
                                                          ).scale(1))
                                                      .clamp(32, 44),
                                              height:
                                                  (32 *
                                                          MediaQuery.textScalerOf(
                                                            context,
                                                          ).scale(1))
                                                      .clamp(32, 44),
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color:
                                                    draft.answers[n - 1] ==
                                                        choice
                                                    ? AppTokens.primary
                                                    : null,
                                                border: Border.all(
                                                  color:
                                                      draft.answers[n - 1] ==
                                                          choice
                                                      ? AppTokens.primary
                                                      : AppTokens.cardBorder,
                                                ),
                                              ),
                                              child: Text(
                                                '$choice',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  height: 1.1,
                                                  fontWeight:
                                                      draft.answers[n - 1] ==
                                                          choice
                                                      ? FontWeight.w700
                                                      : FontWeight.w400,
                                                  color:
                                                      draft.answers[n - 1] ==
                                                          choice
                                                      ? Colors.white
                                                      : AppTokens.textPrimary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                            const Divider(height: 1),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    if (!d.frozen)
                      OutlinedButton(
                        onPressed: c.busy
                            ? null
                            : d.phase == TimerPhase.running
                            ? c.pause
                            : c.canResume
                            ? c.resume
                            : null,
                        child: Text(
                          d.phase == TimerPhase.running ? '일시정지' : '계속하기',
                        ),
                      ),
                    FilledButton(
                      onPressed: c.busy || c.recovery
                          ? null
                          : () => confirmScoringSubmit(context, c),
                      child: const Text('제출하고 채점하기'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class ScoringAttemptView extends StatelessWidget {
  const ScoringAttemptView({super.key, required this.study, required this.id});
  final StudyController study;
  final String id;
  @override
  Widget build(BuildContext context) {
    if (study.draft?.answers != null) {
      return const Text('시험을 제출한 뒤 결과를 확인할 수 있어요.');
    }
    final matches = study.attempts.where((a) => a.id == id);
    if (matches.isEmpty) return const Text('이 계정의 결과를 찾을 수 없어요.');
    final a = matches.single, score = a.result;
    if (score == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(scoringResultTitle(a.title, a.subject)),
          Text(
            a.outcome == ScoringOutcome.stale
                ? '채점 기준이 업데이트되었어요. 답안과 시험 기록은 보관되어 있어요. 새 시험을 선택해 다시 응시할 수 있어요.'
                : study.scoringBusy
                ? '채점 중'
                : '채점 결과를 불러오지 못했어요.',
          ),
          Text('답안 ${a.draft.answered} / ${a.draft.answers.length}'),
          ExpansionTile(
            title: const Text('보관한 답안 보기'),
            children: [
              for (var i = 0; i < a.draft.answers.length; i++)
                ListTile(
                  title: Text('${i + 1}번 · ${a.draft.answers[i] ?? '미응답'}'),
                ),
            ],
          ),
          if (a.outcome == ScoringOutcome.pending)
            TextButton(
              onPressed: study.scoringBusy ? null : () => study.sync(),
              child: const Text('채점 다시 시도'),
            ),
        ],
      );
    }
    final epoch = study.viewGeneration;
    Widget result(MockResultRecord? stored, String? gradeMessage) =>
        ScoringResultView(
          attempt: a,
          guest: study.guest,
          storedResult: stored,
          gradeMessage: gradeMessage,
          sessionChanges: study,
          canReadResult: () =>
              study.viewGeneration == epoch &&
              study.attempts.any((row) => row.id == a.id),
        );
    if (study.signedInOwner == null) return result(null, null);
    return MockResultSyncNotice(
      key: ValueKey(a.id),
      attemptId: a.id,
      owner: study.signedInOwner!,
      resultBuilder: result,
    );
  }
}

class ScoringHistory extends StatelessWidget {
  const ScoringHistory({super.key, required this.study});
  final StudyController study;
  @override
  Widget build(BuildContext context) => study.draft != null
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (study.attempts.isNotEmpty) const Text('시험 채점 결과'),
            for (final attempt in study.attempts.reversed)
              TextButton(
                onPressed: () {
                  final epoch = study.viewGeneration;
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ListenableBuilder(
                        listenable: study,
                        builder: (context, _) => Scaffold(
                          appBar: AppBar(title: const Text('시험 결과')),
                          body: SafeArea(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: epoch != study.viewGeneration
                                  ? const Text('계정이 변경되었어요.')
                                  : ScoringAttemptView(
                                      study: study,
                                      id: attempt.id,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
                child: Text(
                  '${scoringResultTitle(attempt.title, attempt.subject)} · ${attempt.result == null ? '채점 확인' : '${attempt.result!.rawScore} / ${attempt.result!.maxScore}점'}',
                ),
              ),
          ],
        );
}

/// The same controller command owns numeric and MCQ edits, including deadline,
/// pause, recovery and durable-write checks. Empty differs from numeric zero.
class NumericAnswerField extends StatefulWidget {
  const NumericAnswerField({
    super.key,
    required this.number,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });
  final int number;
  final int? value;
  final bool enabled;
  final Future<void> Function(int?) onChanged;
  @override
  State<NumericAnswerField> createState() => _NumericAnswerFieldState();
}

class _NumericAnswerFieldState extends State<NumericAnswerField> {
  late final TextEditingController input = TextEditingController(
    text: widget.value?.toString() ?? '',
  );
  int pendingWrites = 0;
  int editGeneration = 0;
  String? error;
  @override
  void didUpdateWidget(covariant NumericAnswerField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (pendingWrites == 0 &&
        (oldWidget.value != widget.value || !widget.enabled)) {
      input.text = widget.value?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: input,
    enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [
      TextInputFormatter.withFunction(
        (oldValue, newValue) => RegExp(r'^[0-9]{0,3}$').hasMatch(newValue.text)
            ? newValue
            : oldValue,
      ),
    ],
    decoration: InputDecoration(
      labelText: '${widget.number}번 단답형',
      hintText: '0~999',
      errorText: error,
    ),
    onChanged: (text) async {
      final value = text.isEmpty ? null : int.parse(text);
      // Serial controller persistence is reused; no second draft writer.
      pendingWrites++;
      final edit = ++editGeneration;
      error = null;
      try {
        await widget.onChanged(value);
      } catch (_) {
        if (mounted && edit == editGeneration) {
          input.text = widget.value?.toString() ?? '';
          error = '저장하지 못했어요. 다시 입력해 주세요.';
        }
      } finally {
        pendingWrites--;
        if (mounted) {
          setState(() {
            if (!widget.enabled) input.text = widget.value?.toString() ?? '';
          });
        }
      }
    },
  );
}

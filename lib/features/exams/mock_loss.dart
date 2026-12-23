import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../internal_grades/analysis_evidence.dart';

import '../study/scoring/scoring_models.dart';

enum AnswerStatus {
  earned('득점', '✓', AppTokens.analysisCorrect),
  wrong('오답', '×', AppTokens.analysisLoss),
  blank('미응답', '–', AppTokens.analysisMissing);

  const AnswerStatus(this.label, this.symbol, this.color);
  final String label, symbol;
  final Color color;

  static String result(AnswerReview a) => a.allCredit
      ? '전원 정답'
      : a.isCorrect
      ? '정답'
      : of(a).label;

  static AnswerStatus of(AnswerReview a) => a.isCorrect
      ? earned
      : a.submitted == null
      ? blank
      : wrong;
}

/// The score contract verifies awarded_points against accepted and all-credit
/// answers. A blank receiving full credit stays in the earned bucket.
class LossSummary {
  LossSummary(Iterable<AnswerReview> items) : answers = items.toList() {
    for (final a in answers) {
      final status = AnswerStatus.of(a);
      units[status] = units[status]! + scoreUnits(a.points);
    }
  }
  final List<AnswerReview> answers;
  final units = {for (final s in AnswerStatus.values) s: 0};
  int get total => units.values.fold(0, (a, b) => a + b);
  int get loss => total - units[AnswerStatus.earned]!;
  String get percent => total == 0
      ? '–'
      : (((loss * 1000 + total ~/ 2) ~/ total) / 10).toStringAsFixed(1);
  String get label =>
      '감점 ${scoreValue(loss)} / ${scoreValue(total)}점 · 감점률 $percent%';
  List<AnswerReview> get missed => answers.where((a) => !a.isCorrect).toList();
}

class MockLossPanel extends StatefulWidget {
  const MockLossPanel({
    super.key,
    required this.score,
    required this.onQuestion,
  });
  final ScoreResult score;
  final ValueChanged<int> onQuestion;
  @override
  State<MockLossPanel> createState() => _MockLossPanelState();
}

class _MockLossPanelState extends State<MockLossPanel> {
  bool table = false, segments = false;
  String selected = '전체';
  final questions = GlobalKey();
  void filter(String label) {
    setState(() => selected = selected == label ? '전체' : label);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = questions.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: .1);
    });
  }

  @override
  void didUpdateWidget(MockLossPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.score != widget.score) selected = '전체';
  }

  @override
  Widget build(BuildContext context) {
    final answers = widget.score.answers;
    final total = LossSummary(answers);
    final period =
        widget.score.submittedAt?.toUtc().toIso8601String() ?? '현재 응시';
    Iterable<(String, String?)> inputs(List<AnswerReview> list) => list.map(
      (q) => (
        q.questionId ?? 'answer/${q.number}',
        widget.score.keySource?.version.toString(),
      ),
    );
    final blank = observe(
      'M4',
      widget.score.unanswered.length,
      period,
      inputs(answers),
    );
    final creditedBlanks = answers
        .where((q) => q.submitted == null && q.isCorrect)
        .length;
    final groups = <String, List<AnswerReview>>{};
    for (final a in answers) {
      final start = (a.number - 1) ~/ 5 * 5 + 1;
      final name = segments
          ? '$start~${(start + 4).clamp(1, answers.length)}번'
          : '${scoreText(a.points)}점 문항';
      groups.putIfAbsent(name, () => []).add(a);
    }
    final buttonGap = MediaQuery.textScalerOf(context).scale(16) > 24
        ? '\n'
        : ' ';
    final combined = creditedBlanks == 0 ? '오답·미응답' : '감점된 오답·미응답';
    final filters = {
      '전체': answers,
      combined: total.missed,
      for (final s in AnswerStatus.values)
        s.label: answers.where((a) => AnswerStatus.of(a) == s).toList(),
      for (final g in groups.entries) g.key: LossSummary(g.value).missed,
    };
    final shown = filters[selected]!;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('오답 분석', style: Theme.of(context).textTheme.titleMedium),
                OutlinedButton.icon(
                  onPressed: () => setState(() => table = !table),
                  icon: Icon(
                    table ? Icons.bar_chart : Icons.table_rows_outlined,
                  ),
                  label: Text(table ? '그래프 보기' : '표 보기'),
                ),
              ],
            ),
            Wrap(
              spacing: 16,
              children: [
                for (final entry in {
                  '득점': total.units[AnswerStatus.earned]!,
                  '총 감점': total.loss,
                }.entries)
                  Text(
                    '${entry.key} ${scoreValue(entry.value)}점',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: entry.key == '득점'
                          ? AnswerStatus.earned.color
                          : AnswerStatus.wrong.color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            Text('${scoreValue(total.total)}점 만점 · 감점률 ${total.percent}%'),
            if (!table)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Row(
                    children: [
                      for (final s in AnswerStatus.values)
                        if (total.units[s]! > 0)
                          Expanded(
                            flex: total.units[s]!,
                            child: ColoredBox(
                              color: s.color,
                              child: const SizedBox(height: 16),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final s in AnswerStatus.values)
                  ChoiceChip(
                    showCheckmark: true,
                    selected: selected == s.label,
                    label: Text(
                      '${s.symbol} ${s.label}${s == AnswerStatus.earned ? "" : " 감점"} ${scoreValue(total.units[s]!)}점',
                      style: TextStyle(color: s.color),
                    ),
                    onSelected: (on) => filter(s.label),
                  ),
              ],
            ),
            Text(
              '미응답 ${blank.value}문항 중 ${filters[AnswerStatus.blank.label]!.length}문항 감점${creditedBlanks == 0 ? "" : " · 전원 정답 $creditedBlanks문항은 득점에 포함"}',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                ),
                onPressed: total.missed.isEmpty ? null : () => filter(combined),
                child: Text(
                  '$combined$buttonGap${total.missed.length}문항 보기',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const Divider(),
            Wrap(
              spacing: 6,
              children: [
                for (final bySegment in [false, true])
                  ChoiceChip(
                    selected: segments == bySegment,
                    label: Text(bySegment ? '5문항 구간별' : '배점별'),
                    onSelected: (_) => setState(() {
                      segments = bySegment;
                      selected = '전체';
                    }),
                  ),
              ],
            ),
            Text(
              segments ? '구간별 오답 분석' : '배점별 오답 분석',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Text('감점률은 해당 문항의 총 배점 중 감점된 비율이에요.'),
            for (final g in groups.entries)
              Builder(
                builder: (context) {
                  final summary = LossSummary(g.value);
                  final loss = observe(
                    segments ? 'M5' : 'M3',
                    summary.loss / 1000,
                    '$period · ${g.key}',
                    inputs(summary.answers),
                  );
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    selected: selected == g.key,
                    title: Text(g.key),
                    trailing: selected == g.key
                        ? const Icon(Icons.check)
                        : null,
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(summary.label),
                        Text(
                          '${summary.answers.length}문항 중 ${summary.missed.length}문항 감점',
                        ),
                        if (!table)
                          TweenAnimationBuilder<double>(
                            duration: duration,
                            tween: Tween(
                              begin: 0.0,
                              end: loss.value! * 1000 / summary.total,
                            ),
                            builder: (_, value, _) => LinearProgressIndicator(
                              value: value,
                              minHeight: 6,
                              color: AnswerStatus.wrong.color,
                            ),
                          ),
                      ],
                    ),
                    onTap: () => filter(g.key),
                  );
                },
              ),
            const Divider(),
            Wrap(
              key: questions,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '$selected${groups.containsKey(selected) ? " 감점" : ""} · ${shown.length}문항',
                ),
                if (selected != '전체')
                  TextButton(
                    onPressed: () => setState(() => selected = '전체'),
                    child: const Text('전체 보기'),
                  ),
              ],
            ),
            if (shown.isEmpty) const Text('해당하는 문항이 없어요.'),
            if (shown.isNotEmpty) const Text('번호를 선택해 내 답과 정답을 확인하세요.'),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final a in shown)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AnswerStatus.of(a).color,
                      backgroundColor: AnswerStatus.of(a).color
                          .withValues(alpha: .09),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      side: BorderSide(
                        color: AnswerStatus.of(a).color.withValues(alpha: .4),
                      ),
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: () => widget.onQuestion(a.number),
                    child: Text(
                      table
                          ? '${a.number}번 · ${a.points}점 · ${AnswerStatus.result(a)}'
                          : '${a.number} ${AnswerStatus.of(a).symbol}',
                      semanticsLabel:
                          '${a.number}번 ${a.points}점 ${AnswerStatus.result(a)}',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

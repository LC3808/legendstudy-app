import 'package:flutter/material.dart';

import '../internal_grades/analysis_evidence.dart';

import '../study/scoring/scoring_models.dart';

enum AnswerStatus {
  earned('획득', '✓', Color(0xFF2563EB)),
  wrong('제출 오답', '×', Color(0xFFB45309)),
  blank('미응답', '–', Color(0xFF475569));

  const AnswerStatus(this.label, this.symbol, this.color);
  final String label, symbol;
  final Color color;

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
  String get label =>
      '손실 ${scoreValue(loss)} / ${scoreValue(total)}점 · ${((loss * 1000 + total ~/ 2) ~/ total) / 10}%';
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
    final groups = <String, List<AnswerReview>>{};
    for (final a in answers) {
      final start = (a.number - 1) ~/ 5 * 5 + 1;
      final name = segments
          ? '$start~${(start + 4).clamp(1, answers.length)}번'
          : '${scoreText(a.points)}점 문항';
      groups.putIfAbsent(name, () => []).add(a);
    }
    final filters = {
      '전체': answers,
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
                Text(
                  '점수 손실 분석',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                TextButton.icon(
                  onPressed: () => setState(() => table = !table),
                  icon: Icon(
                    table ? Icons.bar_chart : Icons.table_rows_outlined,
                  ),
                  label: Text(table ? '그래프 보기' : '표 보기'),
                ),
              ],
            ),
            Text(total.label),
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
                    showCheckmark: false,
                    selected: selected == s.label,
                    label: Text(
                      '${s.symbol} ${s.label} ${scoreValue(total.units[s]!)}점',
                      style: TextStyle(color: s.color),
                    ),
                    onSelected: (on) =>
                        setState(() => selected = on ? s.label : '전체'),
                  ),
              ],
            ),
            Text('미응답 ${blank.value}문항 · 전원 정답은 획득에 포함'),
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
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(summary.label),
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
                    onTap: () => setState(
                      () => selected = selected == g.key ? '전체' : g.key,
                    ),
                  );
                },
              ),
            const Divider(),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '$selected${groups.containsKey(selected) ? " 손실" : ""} · ${shown.length}문항',
                ),
                if (selected != '전체')
                  TextButton(
                    onPressed: () => setState(() => selected = '전체'),
                    child: const Text('전체 보기'),
                  ),
              ],
            ),
            if (shown.isNotEmpty) const Text('번호를 선택해 내 답과 정답을 확인하세요.'),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final a in shown)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AnswerStatus.of(a).color,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: () => widget.onQuestion(a.number),
                    child: Text(
                      table
                          ? '${a.number}번 · ${a.points}점 · ${AnswerStatus.of(a).label}'
                          : '${a.number} ${AnswerStatus.of(a).symbol}',
                      semanticsLabel:
                          '${a.number}번 ${a.points}점 ${AnswerStatus.of(a).label}',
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

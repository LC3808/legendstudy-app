import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../study/domain/study_models.dart';
import 'lab_presentation.dart';
import 'learning_chart_data.dart';
import 'learning_insights.dart';

String _time(int ms) => ms == 0 ? '0분' : recordedStudyDuration(ms);
String _share(int value, int total) => total == 0 || value == 0
    ? '0%'
    : value / total < .01
    ? '1% 미만'
    : '${(value / total * 100).round()}%';

class LearningStudyGraphs extends StatelessWidget {
  const LearningStudyGraphs({
    super.key,
    required this.records,
    required this.nowMs,
  });
  final List<StudyRecord> records;
  final int nowMs;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: LabSpace.gap),
      Text('최근 4주 공부시간', style: LabText.card),
      const SizedBox(height: LabSpace.gap),
      LearningWeeklyBars(buckets: learningWeeklyBuckets(records, nowMs)),
      const SizedBox(height: LabSpace.caption),
      const Text('이번 주는 오늘까지 · — 기록 없음', style: AppTokens.caption),
      const SizedBox(height: LabSpace.section),
      Text('이번 주 과목 비중', style: LabText.card),
      const SizedBox(height: LabSpace.gap),
      LearningSubjectDonut(totals: learningSubjectShares(records, nowMs)),
      const SizedBox(height: LabSpace.gap),
    ],
  );
}

class LearningWeeklyBars extends StatelessWidget {
  const LearningWeeklyBars({super.key, required this.buckets});
  final List<LearningTimeBucket> buckets;
  @override
  Widget build(BuildContext context) {
    final max = buckets.map((b) => b.milliseconds ?? 0).fold<int>(1, math.max);
    return Column(
      children: [
        SizedBox(
          height: 112,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final b in buckets)
                Expanded(
                  child: Semantics(
                    excludeSemantics: true,
                    label:
                        '${b.label} ${b.milliseconds == null ? '기록 없음' : _time(b.milliseconds!)}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: b.milliseconds == null
                          ? const Align(
                              alignment: Alignment.bottomCenter,
                              child: Text('—', style: AppTokens.caption),
                            )
                          : b.milliseconds == 0
                          ? const Align(
                              alignment: Alignment.bottomCenter,
                              child: Text('0', style: AppTokens.caption),
                            )
                          : Container(
                              height: (b.milliseconds! / max * 108).clamp(
                                4,
                                108,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: LabSpace.caption),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final b in buckets)
              Expanded(
                child: Text(
                  b.label,
                  style: AppTokens.caption,
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
        const SizedBox(height: LabSpace.gap),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final b in buckets)
              Text(
                '${b.label} ${b.milliseconds == null ? '—' : _time(b.milliseconds!)}',
                style: AppTokens.caption,
              ),
          ],
        ),
      ],
    );
  }
}

const _colors = [
  AppTokens.primary,
  Color(0xFF0F766E),
  Color(0xFF7C3AED),
  Color(0xFFB45309),
  Color(0xFFBE185D),
  Color(0xFF475569),
  Color(0xFF0369A1),
  Color(0xFF4D7C0F),
];

class LearningSubjectDonut extends StatelessWidget {
  const LearningSubjectDonut({super.key, required this.totals});
  final Map<String, int> totals;
  @override
  Widget build(BuildContext context) {
    final rows = totals.entries.toList()
      ..sort((a, b) {
        final order = b.value.compareTo(a.value);
        return order == 0 ? a.key.compareTo(b.key) : order;
      });
    final total = rows.fold<int>(0, (a, b) => a + b.value);
    if (rows.isEmpty) {
      return const Text(
        '과목을 선택해 공부하면 비중을 볼 수 있어요.',
        style: AppTokens.secondary,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: '이번 주 과목별 공부시간 합계 ${_time(total)}',
          excludeSemantics: true,
          child: Center(
            child: SizedBox(
              width: 168,
              height: 168,
              child: CustomPaint(
                painter: _SubjectRing(rows.map((r) => r.value).toList()),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (MediaQuery.textScalerOf(context).scale(12) < 20) ...[
                        const Text('이번 주', style: AppTokens.caption),
                        const SizedBox(height: 6),
                      ],
                      SizedBox(
                        width: 124,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 4,
                          children: [
                            for (final part in _time(total).split(' '))
                              Text(part, style: AppTokens.cardTitle),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: LabSpace.gap),
        for (var i = 0; i < rows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              label:
                  '${rows[i].key} ${_time(rows[i].value)} ${_share(rows[i].value, total).replaceAll('%', '퍼센트')}',
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5, right: 10),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _colors[i % _colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(child: Text(rows[i].key, style: AppTokens.body)),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '${_share(rows[i].value, total)} · ${_time(rows[i].value)}',
                      style: AppTokens.secondary,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SubjectRing extends CustomPainter {
  _SubjectRing(this.values);
  final List<int> values;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;
    paint.color = AppTokens.groupBorder;
    canvas.drawOval(rect.deflate(10), paint);
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return;
    var angle = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      paint.color = _colors[i % _colors.length];
      canvas.drawArc(rect.deflate(10), angle, sweep, false, paint);
      angle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _SubjectRing old) => old.values != values;
}

class LearningMockGraph extends StatefulWidget {
  const LearningMockGraph({
    super.key,
    required this.series,
    required this.historyComplete,
  });
  final List<LearningMockSeries> series;
  final bool historyComplete;
  @override
  State<LearningMockGraph> createState() => _LearningMockGraphState();
}

class _LearningMockGraphState extends State<LearningMockGraph> {
  String? selected;
  @override
  Widget build(BuildContext context) {
    if (!widget.historyComplete) {
      return const Text(
        '전체 모의고사 기록을 확인하지 못해 추이를 표시하지 않았어요.',
        style: AppTokens.secondary,
      );
    }
    if (widget.series.isEmpty) {
      return const Text(
        '비교 가능한 공식 기준의 첫 채점 기록이 아직 없어요.',
        style: AppTokens.secondary,
      );
    }
    final current =
        widget.series.where((s) => s.key == selected).firstOrNull ??
        widget.series.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.series.length > 1)
          DropdownButtonFormField<String>(
            key: ValueKey(current.key),
            initialValue: current.key,
            isExpanded: true,
            itemHeight: null,
            selectedItemBuilder: (context) => [
              for (final s in widget.series)
                Text(
                  s.label.split(' · ').take(2).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
            decoration: const InputDecoration(labelText: '과목과 평가 기준'),
            items: [
              for (final s in widget.series)
                DropdownMenuItem(
                  value: s.key,
                  child: Text(
                    '${s.label} · ${s.basis.contains('절대') ? '절대평가' : '등급컷'}',
                    softWrap: true,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => selected = v),
          ),
        if (widget.series.length == 1) Text(current.label, style: LabText.card),
        const SizedBox(height: LabSpace.caption),
        if (widget.series.length > 1)
          Text(current.label, style: AppTokens.caption),
        Text(current.basis, style: AppTokens.caption),
        const SizedBox(height: LabSpace.gap),
        LayoutBuilder(
          builder: (context, bounds) {
            final width = math.max(
              bounds.maxWidth,
              current.points.length *
                  MediaQuery.textScalerOf(context).scale(48),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: SizedBox(
                    width: width,
                    child: LabGradeTrend(points: current.points, rankScale: 9),
                  ),
                ),
                if (width > bounds.maxWidth) ...[
                  const SizedBox(height: LabSpace.caption),
                  const Text(
                    '가로로 넘겨 이전 기록을 볼 수 있어요.',
                    style: AppTokens.caption,
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: LabSpace.gap),
        const Text(
          '최근 6개월 기록 순서 · 1등급에 가까울수록 좋아요.\n— 미기록 또는 비교할 수 없는 기록',
          style: AppTokens.caption,
        ),
      ],
    );
  }
}

class LearningReviewCard extends StatelessWidget {
  const LearningReviewCard({
    super.key,
    required this.summary,
    required this.onReview,
  });
  final LearningReviewSummary summary;
  final VoidCallback onReview;
  @override
  Widget build(BuildContext context) => LabSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          !summary.complete
              ? '복습 기록 확인이 필요해요'
              : summary.total == 0
              ? '보관 중인 오답이 없어요'
              : summary.pending == 0
              ? '보관된 오답에 모두 복습 완료를 표시했어요'
              : '복습할 오답 ${summary.pending}개',
          style: LabText.card,
        ),
        if (summary.complete && summary.total! > 0) ...[
          const SizedBox(height: LabSpace.caption),
          Text(
            '보관 중 ${summary.total}개 · 복습 완료 표시 ${summary.reviewed}개',
            style: AppTokens.secondary,
          ),
        ],
        const SizedBox(height: LabSpace.gap),
        OutlinedButton.icon(
          onPressed: onReview,
          icon: const Icon(Icons.auto_stories_outlined),
          label: const Text('오답 복습 이어가기'),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../study/domain/study_models.dart';
import '../study/scoring/mock_result_history.dart';
import 'learning_chart_data.dart';
import 'learning_history_charts.dart';
import '../study/trends/study_trends.dart';
import 'lab_presentation.dart';
import 'learning_insight_summary.dart';
import 'learning_insights.dart';

/// Presentation of existing, owner-scoped calculations. A missing day is a gap.
class LearningInsightPresentation extends StatelessWidget {
  const LearningInsightPresentation({
    super.key,
    required this.summary,
    required this.records,
    required this.onStart,
    this.compact = false,
    this.loading = false,
    this.academicError = false,
    this.onRefresh,
    this.mockResults = const [],
    this.mockHistoryComplete = true,
    this.reviewSummary,
    this.onReview,
  });
  final LearningOverviewSummary summary;
  final List<StudyRecord> records;
  final VoidCallback onStart;
  final VoidCallback? onRefresh;
  final bool compact, loading, academicError;
  final List<MockResultRecord> mockResults;
  final bool mockHistoryComplete;
  final LearningReviewSummary? reviewSummary;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final changes = [...summary.gradeChanges, ...summary.mockChanges];
    final today = summary.todayMs;
    final goal = summary.dailyGoalPercent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('오늘 공부', style: AppTokens.secondary),
                  ),
                  if (onRefresh != null)
                    IconButton(
                      tooltip: '학습 요약 새로고침',
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: LabSpace.caption),
              if (today == null)
                Text('첫 기록을 기다려요', style: LabText.section)
              else
                Semantics(
                  label: '오늘 공부 ${recordedStudyDuration(today)}',
                  excludeSemantics: true,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final part in recordedStudyDuration(
                        today,
                      ).split(' '))
                        Text(part, style: LabText.time),
                    ],
                  ),
                ),
              const SizedBox(height: LabSpace.gap),
              if (compact)
                Text(
                  summary.weekMs == null
                      ? '공부를 시작하고 나의 흐름을 확인해요.'
                      : '이번 주 ${recordedStudyDuration(summary.weekMs!)}',
                  style: AppTokens.secondary,
                )
              else ...[
                if (goal != null) ...[
                  Text(
                    goal >= 100 ? '오늘 목표 달성!' : '오늘 목표 ${goal.floor()}%',
                    style: AppTokens.cardTitle.copyWith(
                      color: AppTokens.primaryInk,
                    ),
                  ),
                  const SizedBox(height: LabSpace.caption),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (goal / 100).clamp(0, 1),
                      minHeight: 7,
                      semanticsLabel: '오늘 목표 ${goal.floor()}% 달성',
                      semanticsValue: '${goal.clamp(0, 100).floor()}%',
                      backgroundColor: AppTokens.primarySoft,
                    ),
                  ),
                  const SizedBox(height: LabSpace.gap),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, LabSpace.primaryButton),
                    ),
                    onPressed: onStart,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('지금 공부 시작하기'),
                  ),
                ),
              ],
              if (const bool.fromEnvironment('APP96_QA') &&
                  !loading &&
                  summary.weekMs != null)
                TextButton(
                  onPressed: () => showLabDetails(
                    context,
                    '공부 시간 집계 근거',
                    Text(
                      [
                        '한국 시간 기준 월요일 0시부터 조회 시점까지 기록된 공부 시간입니다.',
                        '이번 주 ${recordedStudyDuration(summary.weekMs!)}',
                        if (summary.priorComparableMs case final int prior)
                          '지난주 같은 시간대 ${recordedStudyDuration(prior)}'
                        else
                          '지난주 같은 기간에 비교할 기록이 없어요.',
                        '겹치는 시간은 한 번만 세고, 기록이 없는 기간은 비교에서 제외합니다.',
                      ].join('\n'),
                    ),
                  ),
                  child: const Text('공부 시간 집계 근거'),
                ),
            ],
          ),
        ),
        if (!compact) ...[
          const SizedBox(height: LabSpace.section),
          const LabSectionHeader('이번 주의 흐름'),
          LabSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.weekMs == null
                      ? '아직 기록이 없어요'
                      : recordedStudyDuration(summary.weekMs!),
                  style: LabText.section,
                ),
                if (summary.weeklyChangeMs case final int delta) ...[
                  const SizedBox(height: LabSpace.caption),
                  Text(
                    delta == 0
                        ? '지난주 같은 기간과 같아요'
                        : '지난주 같은 기간보다 ${recordedStudyDuration(delta.abs())} ${delta > 0 ? '더' : '덜'} 공부했어요',
                    style: AppTokens.secondary,
                  ),
                ],
                const SizedBox(height: LabSpace.gap),
                LearningWeekBars(records: records, asOfMs: summary.asOfMs),
                if (summary.streakDays case final int days) ...[
                  const SizedBox(height: LabSpace.gap),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      const Icon(
                        Icons.local_fire_department_outlined,
                        color: AppTokens.primaryInk,
                      ),
                      Text(
                        '$days일${summary.streakCapped ? ' 이상' : ''} 연속',
                        style: LabText.card,
                      ),
                      const Text('최근 30일', style: AppTokens.caption),
                    ],
                  ),
                ],
                if (summary.weeklyGoalPercent case final double percent) ...[
                  const SizedBox(height: LabSpace.gap),
                  Text(
                    percent >= 100
                        ? '이번 주 목표도 달성했어요!'
                        : '주간 목표 ${percent.floor()}%',
                    style: AppTokens.secondary,
                  ),
                  const SizedBox(height: LabSpace.caption),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (percent / 100).clamp(0, 1),
                      minHeight: 6,
                      backgroundColor: AppTokens.primarySoft,
                      semanticsLabel: '주간 목표 ${percent.floor()}% 달성',
                      semanticsValue: '${percent.clamp(0, 100).floor()}%',
                    ),
                  ),
                ],
              ],
            ),
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('주차·과목별 기록'),
            children: [
              LearningStudyGraphs(records: records, nowMs: summary.asOfMs),
            ],
          ),
          if (mockResults.isNotEmpty || !mockHistoryComplete) ...[
            const SizedBox(height: LabSpace.section),
            const LabSectionHeader('모의고사 성적 추이'),
            LabSurface(
              child: LearningMockGraph(
                series: learningMockSeries(
                  mockResults,
                  summary.asOfMs,
                  historyComplete: mockHistoryComplete,
                ),
                historyComplete: mockHistoryComplete,
              ),
            ),
          ],
          if (changes.isNotEmpty) ...[
            const SizedBox(height: LabSpace.section),
            const LabSectionHeader('성적의 변화'),
            _Change(change: changes.first),
            if (changes.length > 1)
              ExpansionTile(
                title: const Text('다른 성적 변화 보기'),
                children: [
                  for (final change in changes.skip(1))
                    Padding(
                      padding: const EdgeInsets.only(bottom: LabSpace.gap),
                      child: _Change(change: change),
                    ),
                ],
              ),
          ],
          if (summary.recommendations.isNotEmpty) ...[
            const SizedBox(height: LabSpace.section),
            const LabSectionHeader('다음 공부는 이렇게'),
            LabSurface(
              color: AppTokens.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${summary.recommendations.first.subject}에 시간을 더해 보세요',
                    style: LabText.card,
                  ),
                  const SizedBox(height: LabSpace.caption),
                  Text(
                    summary.recommendations.first.recordedMs == null
                        ? '이번 주 공부 기록이 아직 없어요.'
                        : '이번 주 ${recordedStudyDuration(summary.recommendations.first.recordedMs!)} 공부했어요.',
                    style: AppTokens.secondary,
                  ),
                  const SizedBox(height: LabSpace.gap),
                  OutlinedButton.icon(
                    onPressed: onStart,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('공부하러 가기'),
                  ),
                  TextButton(
                    onPressed: () => showLabDetails(
                      context,
                      '추천 근거',
                      Text(
                        '${summary.recommendations.first.scheme == 'rank5' ? '5' : '9'}등급제에 입력한 교과 중 '
                        '${summary.recommendations.first.subject} 평균등급이 ${summary.recommendations.first.average.toStringAsFixed(2)}로 가장 높아요. '
                        '공부시간만으로 성적 향상을 단정하지 않아요.',
                      ),
                    ),
                    child: const Text('추천 근거'),
                  ),
                ],
              ),
            ),
          ],
          if (reviewSummary != null && onReview != null) ...[
            const SizedBox(height: LabSpace.section),
            const LabSectionHeader('오답을 내 것으로'),
            LearningReviewCard(summary: reviewSummary!, onReview: onReview!),
          ],
          if (loading)
            const Padding(
              padding: EdgeInsets.only(top: LabSpace.gap),
              child: LinearProgressIndicator(),
            ),
          if (academicError)
            const Padding(
              padding: EdgeInsets.only(top: LabSpace.gap),
              child: Text(
                '일부 성적을 불러오지 못했어요. 새로고침해 주세요.',
                style: AppTokens.caption,
              ),
            ),
        ],
      ],
    );
  }
}

class _Change extends StatelessWidget {
  const _Change({required this.change});
  final AcademicInsightChange change;
  @override
  Widget build(BuildContext context) => LabSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(change.label, style: AppTokens.secondary),
        const SizedBox(height: LabSpace.caption),
        Text(
          change.exam ? '공식 기준 첫 채점' : '입력한 최근 두 학기 평균',
          style: AppTokens.caption,
        ),
        const SizedBox(height: LabSpace.gap),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _number(change.previous),
              style: LabText.score.copyWith(color: AppTokens.textSecondary),
            ),
            const Icon(
              Icons.arrow_forward_rounded,
              color: AppTokens.textSecondary,
            ),
            Text(
              '${_number(change.current)}등급',
              style: LabText.score.copyWith(color: AppTokens.primaryInk),
            ),
          ],
        ),
        const SizedBox(height: LabSpace.caption),
        Text(
          change.change < 0
              ? '등급이 좋아졌어요'
              : change.change == 0
              ? '등급을 유지했어요'
              : '다음 공부 계획을 세워 보세요',
          style: AppTokens.cardTitle,
        ),
        TextButton(
          onPressed: () => showLabDetails(
            context,
            '성적 비교 기준',
            Text(
              const bool.fromEnvironment('APP96_QA') &&
                      change.sourceIds.length == 2
                  ? [
                      change.evidence.detail,
                      if (change.exam)
                        '채점 등급만으로 대학의 표준점수·탐구 백분위를 대신할 수 없어요.'
                      else
                        '교과 평균에는 대학별 반영 과목과 출결·봉사 점수가 적용되지 않아요.',
                    ].join('\n')
                  : change.basis,
            ),
          ),
          child: const Text('비교 기준'),
        ),
      ],
    ),
  );
  String _number(num n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toStringAsFixed(2);
}

class LearningWeekBars extends StatelessWidget {
  const LearningWeekBars({
    super.key,
    required this.records,
    required this.asOfMs,
  });
  final List<StudyRecord> records;
  final int asOfMs;
  @override
  Widget build(BuildContext context) {
    final start = monday(koreanDay(asOfMs));
    final selected = selectLearningRecords(records, asOfMs).records;
    final bounds = List.generate(7, (i) {
      final from = dayStartMs(start.add(Duration(days: i)));
      return (from, (from + 86400000).clamp(0, asOfMs));
    });
    final totals = <int?>[
      for (final b in bounds)
        b.$1 >= b.$2 ||
                !selected.any(
                  (r) => r.segments.any(
                    (s) =>
                        r.startedMs + s.start < b.$2 &&
                        r.startedMs + s.end > b.$1,
                  ),
                )
            ? null
            : studyBuckets(selected, [b]).single,
    ];
    final maximum = totals.whereType<int>().fold<int>(
      1,
      (a, b) => a > b ? a : b,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 112,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Semantics(
                    excludeSemantics: true,
                    label:
                        '${['월', '화', '수', '목', '금', '토', '일'][i]}요일 ${totals[i] == null ? '기록 없음' : recordedStudyDuration(totals[i]!)}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: totals[i] == null
                          ? const Align(
                              alignment: Alignment.bottomCenter,
                              child: Text('—', style: AppTokens.caption),
                            )
                          : Container(
                              height: (totals[i]! / maximum * 108).clamp(
                                4,
                                108,
                              ),
                              decoration: BoxDecoration(
                                color: i == koreanDay(asOfMs).weekday - 1
                                    ? AppTokens.primary
                                    : AppTokens.primary.withValues(alpha: .35),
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
          children: [
            for (final d in ['월', '화', '수', '목', '금', '토', '일'])
              Expanded(
                child: Center(child: Text(d, style: AppTokens.caption)),
              ),
          ],
        ),
        const SizedBox(height: LabSpace.caption),
        const Text('— 기록 없음', style: AppTokens.caption),
      ],
    );
  }
}

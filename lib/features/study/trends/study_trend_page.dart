import 'shared_goal.dart';
import 'study_calendar.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/shell_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../study_providers.dart';
import '../domain/study_models.dart';
import 'study_trends.dart';
import 'study_bar_chart.dart';
import 'study_goals.dart';

class StudyTrendPage extends ConsumerStatefulWidget {
  const StudyTrendPage({super.key});
  @override
  ConsumerState<StudyTrendPage> createState() => _StudyTrendPageState();
}

class _StudyTrendPageState extends ConsumerState<StudyTrendPage> {
  TrendPeriod period = TrendPeriod.daily;
  @override
  Widget build(BuildContext context) {
    final study = ref.watch(studyControllerProvider);
    final day = koreanDay(study.nowMs);
    final range = (
      dayStartMs(DateTime.utc(day.year, day.month - 5)),
      dayStartMs(day.add(const Duration(days: 1))),
    );
    final remote = ref.watch(trendRemoteProvider(range));
    if (!study.ready) return const Center(child: CircularProgressIndicator());
    return ShellPage(
      children: [
        Row(
          children: [
            const Expanded(child: AppHeader(title: '학습 통계')),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: '공부 추이 새로고침',
                onPressed: () => ref.invalidate(trendRemoteProvider(range)),
                icon: const Icon(Icons.refresh),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final p in TrendPeriod.values)
              ChoiceChip(
                label: Text(switch (p) {
                  TrendPeriod.daily => '일별',
                  TrendPeriod.weekly => '주별',
                  TrendPeriod.monthly => '월별',
                }),
                selected: p == period,
                onSelected: (_) => setState(() => period = p),
              ),
          ],
        ),
        const SizedBox(height: 16),
        remote.when(
          skipLoadingOnReload: false,
          skipLoadingOnRefresh: false,
          loading: () =>
              const LinearProgressIndicator(semanticsLabel: '공부 추이 불러오는 중'),
          error: (_, _) => ErrorState(
            message: '공부 추이의 전체 기록을 확인하지 못했어요.',
            onRetry: () => ref.invalidate(trendRemoteProvider(range)),
          ),
          data: (rows) {
            final records =
                {
                      for (final r in rows) r.id: r,
                      for (final r in study.records) r.id: r,
                    }.values
                    .where(
                      (r) => r.includeInStudyTotal && r.endedMs <= study.nowMs,
                    )
                    .toList();
            final dates = trendDates(period, day);
            final totals = studyBuckets(
              records,
              [
                for (final d in dates)
                  (dayStartMs(d), dayStartMs(trendEnd(period, d))),
              ],
              draft: study.recovery ? null : study.draft,
              offset: study.offset,
            );
            final tomorrow = dayStartMs(day.add(const Duration(days: 1)));
            const personalized = bool.fromEnvironment('APP96_QA');
            final summary = studyBuckets(
              records,
              [
                (dayStartMs(day), tomorrow),
                (dayStartMs(monday(day)), tomorrow),
                (
                  dayStartMs(
                    personalized
                        ? day.subtract(const Duration(days: 29))
                        : DateTime.utc(day.year, day.month),
                  ),
                  tomorrow,
                ),
                (
                  dayStartMs(monday(day).subtract(const Duration(days: 7))),
                  dayStartMs(monday(day)),
                ),
              ],
              draft: study.recovery ? null : study.draft,
              offset: study.offset,
            );
            final subjects = studySubjectTotals(
              records,
              dayStartMs(dates.last),
              dayStartMs(trendEnd(period, dates.last)),
              draft: study.recovery ? null : study.draft,
              offset: study.offset,
            );
            final max = totals.fold<int>(0, (a, b) => a > b ? a : b);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader('공부시간 합계', topPadding: 0),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final stacked =
                              constraints.maxWidth < 290 ||
                              MediaQuery.textScalerOf(context).scale(16) > 22;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final entry in [
                                ('오늘', summary[0], AppTokens.primary),
                                ('이번 주', summary[1], AppTokens.analysisActual),
                                (
                                  personalized ? '최근 30일' : '이번 달',
                                  summary[2],
                                  AppTokens.analysisActual,
                                ),
                              ].indexed)
                                SizedBox(
                                  width: entry.$1 == 0 || stacked
                                      ? constraints.maxWidth
                                      : (constraints.maxWidth - 12) / 2,
                                  child: Semantics(
                                    container: true,
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: entry.$2.$3.withValues(
                                          alpha: .06,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entry.$2.$1,
                                            style: AppTokens.secondary,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            studyDuration(entry.$2.$2),
                                            style:
                                                (entry.$1 == 0
                                                        ? AppTokens.hero
                                                        : AppTokens
                                                              .sectionTitle)
                                                    .copyWith(
                                                      color: entry.$2.$3,
                                                    ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '현재까지 누적된 공부시간이에요.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader('공부시간 변화', topPadding: 0),
                      Text(
                        '${dates.first.month}.${dates.first.day} ~ ${day.month}.${day.day}',
                      ),
                      StudyBarChart(
                        observedOnly: const bool.fromEnvironment('APP96_QA'),
                        dailyDetails: period == TrendPeriod.daily,
                        labels: trendLabels(period, dates),
                        descriptions: dates
                            .map((d) => '${d.year}.${d.month}.${d.day}')
                            .toList(),
                        totals: totals,
                      ),
                      if (max == 0) const Text('아직 공부 기록이 없어요.'),
                      const Divider(),
                      if (const bool.fromEnvironment('APP96_QA')) ...[
                        StudyCalendar(
                          records,
                          day,
                          asOf: study.nowMs,
                          key: ValueKey(study.signedInOwner),
                        ),
                        const Divider(),
                      ],
                      Text(trendComment(records, day, period)),
                      const SizedBox(height: 8),
                      const Text(
                        '완료된 기간의 총 공부시간을 비교해요. 이번 기간과 진행 중인 기록은 비교에서 제외해요.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LsCard(
                  level: LsSurfaceLevel.flat,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader('이번 주 살펴보기', topPadding: 0),
                      _TimeRow(
                        label: '하루 평균',
                        value: studyDuration(summary[1] ~/ day.weekday),
                        detail: '월요일~오늘 기준',
                      ),
                      const Divider(height: 1),
                      _TimeRow(
                        label: '지난주 전체',
                        value: studyDuration(summary[3]),
                        detail: '지난 월요일~일요일',
                      ),
                      const Divider(height: 1),
                      _TimeRow(
                        label: '지난주 전체 대비',
                        value:
                            '${summary[1] >= summary[3] ? '+' : '-'}${studyDuration((summary[1] - summary[3]).abs())}',
                        detail: '이번 주 현재까지',
                        accent: AppTokens.primary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '진행 중인 이번 주와 완료된 지난주를 비교해요.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LsCard(
                  child: StudyGoals(
                    study: study,
                    today: summary[0],
                    week: summary[1],
                  ),
                ),
                if (const bool.fromEnvironment('APP96_QA') &&
                    const bool.fromEnvironment('APP96_GOALS') &&
                    study.signedInOwner != null)
                  SharedStudyGoal(
                    study,
                    study.signedInOwner!,
                    key: ValueKey((study.signedInOwner, study.viewGeneration)),
                  ),
                const SizedBox(height: 16),
                LsCard(
                  level: LsSurfaceLevel.flat,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(switch (period) {
                        TrendPeriod.daily => '오늘의 과목별 공부시간',
                        TrendPeriod.weekly => '이번 주 과목별 공부시간',
                        TrendPeriod.monthly => '이번 달 과목별 공부시간',
                      }, topPadding: 0),
                      Text('${dates.last.month}/${dates.last.day}부터 오늘까지'),
                      for (final entry in subjects.entries)
                        Text('${entry.key} · ${studyDuration(entry.value)}'),
                      if (subjects.containsKey('과목 겹침'))
                        const Text('다른 기기의 서로 다른 과목이 겹친 시간은 한 번만 별도로 계산해요.'),
                      if (subjects.isEmpty) const Text('아직 과목별 공부 기록이 없어요.'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Labels and values remain paired even at large accessibility text sizes.
class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.value,
    this.detail,
    this.accent,
  });
  final String label;
  final String value;
  final String? detail;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = accent ?? theme.colorScheme.onSurface;
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth < 250 ||
                MediaQuery.textScalerOf(context).scale(16) > 22;
            final caption = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 4),
                  Text(detail!, style: theme.textTheme.bodySmall),
                ],
              ],
            );
            final amount = Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [caption, const SizedBox(height: 8), amount],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: caption),
                const SizedBox(width: 12),
                Flexible(child: amount),
              ],
            );
          },
        ),
      ),
    );
  }
}

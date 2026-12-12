import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../lab/mock_results_panel.dart';
import '../study/domain/study_models.dart';
import '../study/scoring/mock_result_history.dart';
import '../study/study_providers.dart';
import '../study/trends/study_trends.dart';
import 'internal_grades.dart';
import 'learning_insights.dart';
import 'learning_insight_summary.dart';

/// Shared native summary for the LAB home and insight page. Preview uses no
/// production provider; source overrides are reserved for synthetic UI tests.
final learningLocalRecordsProvider = Provider<List<StudyRecord>>((ref) {
  final study = ref.watch(studyControllerProvider);
  final auth = ref.watch(authStateProvider);
  return study.ready &&
          study.authReady &&
          !auth.isLoading &&
          !auth.hasError &&
          auth.value?.userId != null &&
          study.signedInOwner == auth.value?.userId
      ? study.records
      : const [];
});

final learningStudyGoalProvider = Provider<Map<String, dynamic>?>(
  (ref) => ref.watch(studyControllerProvider).studyGoal,
);

class LearningOverviewCard extends ConsumerStatefulWidget {
  const LearningOverviewCard({
    super.key,
    required this.repository,
    this.preview = false,
    this.nowMs,
    this.summaryOverride,
    this.gradeMetrics,
    this.loadGrades = true,
  });
  final GradeRepository repository;
  final bool preview, loadGrades;
  final List<Map<String, dynamic>>? gradeMetrics;
  final int? nowMs;
  final LearningOverviewSummary? summaryOverride;
  @override
  ConsumerState<LearningOverviewCard> createState() => _LearningOverviewState();
}

class _LearningOverviewState extends ConsumerState<LearningOverviewCard> {
  late int nowMs;
  bool expired = false,
      loading = true,
      academicError = false,
      historyComplete = true;
  int generation = 0;
  List<Map<String, dynamic>> metrics = [];
  List<MockResultRecord> mocks = [];
  @override
  void initState() {
    super.initState();
    nowMs = widget.nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (!widget.preview) {
      ref.listenManual(authStateProvider, (_, next) {
        if (expired || !mounted) return;
        if (next.hasError ||
            (!next.isLoading &&
                next.value?.userId != widget.repository.owner)) {
          setState(() {
            expired = true;
            generation++;
            metrics = [];
            mocks = [];
          });
        } else if (!next.isLoading && valid && loading) {
          load();
        }
      });
    }
    if (!widget.preview) {
      ref.listenManual(learningLocalRecordsProvider, (_, next) {
        if (mounted && valid && widget.nowMs == null) {
          setState(() => nowMs = DateTime.now().millisecondsSinceEpoch);
        }
      });
    }
    if (valid) load();
  }

  bool get valid =>
      !expired &&
      (widget.preview ||
          (widget.repository.owner != null &&
              !ref.read(authStateProvider).isLoading &&
              !ref.read(authStateProvider).hasError &&
              ref.read(authStateProvider).value?.userId ==
                  widget.repository.owner));
  Future<void> load() async {
    final token = ++generation;
    List<Map<String, dynamic>> grades = [];
    List<MockResultRecord> results = [];
    var failed = false, complete = true;
    try {
      grades = widget.loadGrades
          ? await widget.repository.metrics()
          : (widget.gradeMetrics ?? []);
    } catch (_) {
      failed = true;
    }
    if (!mounted || token != generation || !valid) return;
    if (!widget.preview) {
      try {
        final source = ref.read(mockResultRepositoryProvider)();
        if (source.owner != widget.repository.owner) {
          throw StateError('ACCOUNT_CHANGED');
        }
        var query = const MockResultQuery();
        for (var page = 0; page < 5; page++) {
          final rows = await source.results(query);
          if (!mounted || token != generation || !valid) return;
          results.addAll(rows);
          if (rows.length < 21) break;
          if (page == 4) {
            complete = false;
            break;
          }
          query = MockResultQuery(
            beforeAt: rows.last.submittedAt,
            beforeId: rows.last.id,
          );
        }
      } catch (_) {
        failed = true;
        complete = false;
      }
    }
    if (mounted && token == generation && valid) {
      setState(() {
        metrics = widget.loadGrades ? grades : (widget.gradeMetrics ?? []);
        mocks = results;
        academicError = failed;
        historyComplete = complete;
        loading = false;
      });
    }
  }

  @override
  void didUpdateWidget(covariant LearningOverviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository.owner != widget.repository.owner) {
      expired = true;
      generation++;
      metrics = [];
      mocks = [];
      return;
    }
    if (!widget.loadGrades) metrics = widget.gradeMetrics ?? [];
    if (widget.nowMs != null && widget.nowMs != oldWidget.nowMs && valid) {
      nowMs = widget.nowMs!;
      load();
    }
  }

  @override
  void dispose() {
    generation++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.preview) {
      ref.watch(authStateProvider);
      if (!valid) return const SizedBox.shrink();
    }
    final range = (
      dayStartMs(koreanDay(nowMs).subtract(const Duration(days: 29))),
      nowMs,
    );
    final records = widget.preview
        ? const AsyncData<List<StudyRecord>>([])
        : ref.watch(trendRemoteProvider(range));
    final local = widget.preview
        ? <StudyRecord>[]
        : ref.watch(learningLocalRecordsProvider);
    final goal = widget.preview ? null : ref.watch(learningStudyGoalProvider);
    return records.when(
      skipLoadingOnReload: false,
      skipLoadingOnRefresh: false,
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: LinearProgressIndicator(),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.all(16),
        child: Text('공부 기록을 불러오지 못했어요. 다시 확인해 주세요.'),
      ),
      data: (rows) {
        final summary =
            widget.summaryOverride ??
            buildLearningOverview(
              [...rows, ...local],
              nowMs,
              goal: goal,
              gradeMetrics: metrics,
              mockResults: mocks,
              mockHistoryComplete: historyComplete,
            );
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTokens.surface,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(color: AppTokens.groupBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('나의 학습 흐름', style: AppTokens.sectionTitle),
              if (!widget.preview && widget.nowMs == null)
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: '학습 요약 새로고침',
                    onPressed: () {
                      if (!valid) return;
                      setState(() {
                        nowMs = DateTime.now().millisecondsSinceEpoch;
                        loading = true;
                      });
                      load();
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                '오늘 기록 ${summary.todayMs == null ? '아직 없음' : recordedStudyDuration(summary.todayMs!)}',
                style: AppTokens.cardTitle,
              ),
              const SizedBox(height: 8),
              Text(
                '이번 주 기록 ${summary.weekMs == null ? '아직 없음' : recordedStudyDuration(summary.weekMs!)}',
              ),
              if (summary.weeklyChangeMs case final int difference)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    difference == 0
                        ? '지난주 같은 기간과 기록 시간이 같아요.'
                        : '지난주 같은 기간보다 ${recordedStudyDuration(difference.abs())} ${difference > 0 ? '더' : '덜'} 기록했어요.',
                  ),
                ),
              if (summary.streakDays case final int days)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '최근 30일 기준 $days일${summary.streakCapped ? ' 이상' : ''} 연속 공부를 기록했어요.',
                  ),
                ),
              for (final goal in [
                ('오늘 목표', summary.dailyGoalPercent),
                ('이번 주 목표', summary.weeklyGoalPercent),
              ])
                if (goal.$2 case final double percent)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${goal.$1} ${percent.floor()}%'),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: (percent / 100).clamp(0, 1),
                        ),
                      ],
                    ),
                  ),
              if (summary.dailyGoalPercent == null &&
                  summary.weeklyGoalPercent == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('공부시간 목표는 학습 현황에서 설정할 수 있어요.'),
                ),
              if (loading && widget.summaryOverride == null)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
              for (final change in [
                ...summary.gradeChanges,
                ...summary.mockChanges,
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${change.label} · ${change.previous} → ${change.current}등급\n${change.basis}',
                  ),
                ),
              for (final suggestion in summary.recommendations)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${suggestion.message}\n${suggestion.scheme == 'rank5' ? '5' : '9'}등급제 입력 교과 중 높은 평균등급 ${suggestion.average.toStringAsFixed(2)} · 이번 주 ${suggestion.recordedMs == null ? '과목 기록 없음' : recordedStudyDuration(suggestion.recordedMs!)}',
                  ),
                ),
              if (academicError)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('일부 성적 기록을 불러오지 못해 비교를 생략했어요.'),
                ),
              const SizedBox(height: 12),
              const Text(
                '기록한 시간만 비교해요. 공부시간만으로 성적 향상을 단정하지 않아요.',
                style: AppTokens.caption,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: widget.preview ? null : () => context.go('/study'),
                child: const Text('공부 기록 이어가기'),
              ),
            ],
          ),
        );
      },
    );
  }
}

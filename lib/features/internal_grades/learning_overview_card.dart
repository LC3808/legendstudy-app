import 'subject_insight.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../lab/mock_results_panel.dart';
import '../study/domain/study_models.dart';
import '../study/scoring/mock_result_history.dart';
import '../study/study_providers.dart';
import '../wrong_notes/wrong_note_host.dart';
import '../wrong_notes/wrong_notes.dart';
import 'learning_chart_data.dart';
import '../study/trends/study_trends.dart';
import 'internal_grades.dart';
import 'learning_insight_summary.dart';
import 'learning_insight_presentation.dart';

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
    this.compact = false,
    this.previewData,
  }) : assert(preview || previewData == null);
  final GradeRepository repository;
  final bool preview, loadGrades, compact;
  final List<Map<String, dynamic>>? gradeMetrics;
  final int? nowMs;
  final LearningOverviewSummary? summaryOverride;
  final LearningInsightPreviewData? previewData;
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
  List<WrongNote>? subjectNotes;
  bool incompleteNotes = false;
  LearningReviewSummary? review;
  @override
  void initState() {
    super.initState();
    nowMs =
        widget.nowMs ??
        (widget.preview ? widget.previewData?.asOfMs : null) ??
        DateTime.now().millisecondsSinceEpoch;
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
            subjectNotes = null;
            review = null;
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
    List<MockResultRecord> results = widget.preview
        ? (widget.previewData?.mockResults ?? [])
        : [];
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
    if (!mounted || token != generation || !valid) return;
    List<WrongNote>? loadedNotes = widget.previewData?.reviewNotes;
    bool partialNotes = false;
    LearningReviewSummary? latestReview =
        widget.preview && widget.previewData != null
        ? learningReviewSummary(widget.previewData!.reviewNotes, complete: true)
        : null;
    if (!widget.preview &&
        !widget.compact &&
        ref.read(wrongNoteEnabledProvider)) {
      final notes = <WrongNote>[];
      var allNotes = true;
      try {
        final source = ref.read(wrongNoteRepositoryProvider);
        if (source == null || source.owner != widget.repository.owner) {
          throw StateError('ACCOUNT_CHANGED');
        }
        WrongNote? after;
        for (var page = 0; page < 5; page++) {
          final rows = await source.list('all', after: after);
          if (!mounted || token != generation || !valid) return;
          notes.addAll(rows);
          if (rows.length < 50) break;
          if (page == 4) {
            allNotes = false;
            break;
          }
          after = rows.last;
        }
      } catch (_) {
        allNotes = false;
      }
      loadedNotes = notes;
      partialNotes = !allNotes;
      latestReview = learningReviewSummary(notes, complete: allNotes);
    }
    if (mounted && token == generation && valid) {
      setState(() {
        metrics = widget.loadGrades ? grades : (widget.gradeMetrics ?? []);
        mocks = results;
        academicError = failed;
        historyComplete = complete;
        subjectNotes = loadedNotes;
        incompleteNotes = partialNotes;
        review = latestReview;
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
      subjectNotes = null;
      review = null;
      return;
    }
    if (!widget.loadGrades) metrics = widget.gradeMetrics ?? [];
    if (widget.preview &&
        oldWidget.previewData != widget.previewData &&
        valid) {
      nowMs = widget.nowMs ?? widget.previewData?.asOfMs ?? nowMs;
      load();
    }
    if (oldWidget.compact != widget.compact && valid) load();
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
        ? AsyncData<List<StudyRecord>>(widget.previewData?.studyRecords ?? [])
        : ref.watch(trendRemoteProvider(range));
    final local = widget.preview
        ? <StudyRecord>[]
        : ref.watch(learningLocalRecordsProvider);
    final goal = widget.preview
        ? widget.previewData?.goal
        : ref.watch(learningStudyGoalProvider);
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
        final view = LearningInsightPresentation(
          summary: summary,
          records: [...rows, ...local],
          compact: widget.compact,
          mockResults: mocks,
          mockHistoryComplete: historyComplete,
          reviewSummary: review,
          onReview: () => _go('/wrong-notes'),
          loading: loading && widget.summaryOverride == null,
          academicError: academicError,
          onStart: () => _go('/study'),
          onRefresh: widget.nowMs != null
              ? null
              : () {
                  if (!valid) return;
                  setState(() {
                    nowMs = DateTime.now().millisecondsSinceEpoch;
                    loading = true;
                  });
                  load();
                },
        );
        if (!const bool.fromEnvironment('APP96_QA') ||
            widget.compact ||
            loading) {
          return view;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SubjectInsight(
              metrics: metrics,
              records: [...rows, ...local],
              now: nowMs,
              mocks: mocks,
              notes: subjectNotes,
              go: _go,
              partial: incompleteNotes || academicError || !historyComplete,
            ),
            view,
          ],
        );
      },
    );
  }

  void _go(String route) {
    if (widget.preview) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('앱에서는 기존 학습 화면으로 연결돼요.')));
    } else {
      context.go(route);
    }
  }
}

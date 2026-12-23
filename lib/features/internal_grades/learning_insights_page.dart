import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../study/domain/study_models.dart';
import '../study/trends/study_trends.dart';
import 'internal_grades.dart';
import 'learning_insights.dart';
import 'learning_overview_card.dart';
import 'lab_presentation.dart';
import 'learning_chart_data.dart';

class LearningInsightsPage extends ConsumerStatefulWidget {
  const LearningInsightsPage({
    super.key,
    required this.repository,
    this.preview = false,
    this.previewData,
  }) : assert(preview || previewData == null);
  final GradeRepository repository;
  final bool preview;
  final LearningInsightPreviewData? previewData;
  @override
  ConsumerState<LearningInsightsPage> createState() => _LearningInsightsState();
}

class _LearningInsightsState extends ConsumerState<LearningInsightsPage> {
  int days = 7;
  late int asOfMs;
  List<Map<String, dynamic>>? grades;
  bool gradeError = false;
  int generation = 0;
  bool expired = false, loadingGrades = false;
  @override
  void initState() {
    super.initState();
    asOfMs =
        (widget.preview ? widget.previewData?.asOfMs : null) ??
        DateTime.now().millisecondsSinceEpoch;
    if (!widget.preview) {
      ref.listenManual(authStateProvider, (_, next) {
        if (!mounted || expired) return;
        if (next.hasError ||
            (!next.isLoading &&
                next.value?.userId != widget.repository.owner)) {
          setState(() {
            expired = true;
            generation++;
            grades = null;
          });
        } else if (!next.isLoading &&
            _valid &&
            grades == null &&
            !loadingGrades) {
          _loadGrades();
        }
      });
    }
    if (_valid) _loadGrades();
  }

  Future<void> _loadGrades() async {
    if (!_valid || loadingGrades) return;
    loadingGrades = true;
    final token = ++generation;
    try {
      final result = await widget.repository.metrics();
      if (mounted && token == generation && _valid) {
        setState(() {
          grades = result;
          gradeError = false;
        });
      }
    } catch (_) {
      if (mounted && token == generation && _valid) {
        setState(() => gradeError = true);
      }
    } finally {
      loadingGrades = false;
    }
  }

  bool get _valid {
    if (expired) return false;
    if (widget.preview) return true;
    final auth = ref.read(authStateProvider);
    return widget.repository.owner != null &&
        !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner;
  }

  @override
  void dispose() {
    generation++;
    super.dispose();
  }

  void _go(String route) {
    if (widget.preview) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('앱에서는 기존 학습 화면으로 연결돼요.')));
    } else {
      GoRouter.of(context).go(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.preview) {
      final auth = ref.watch(authStateProvider);
      if (expired ||
          widget.repository.owner == null ||
          auth.isLoading ||
          auth.hasError ||
          auth.value?.userId != widget.repository.owner) {
        return const Scaffold(body: Center(child: Text('로그인 상태를 다시 확인해 주세요.')));
      }
    }
    final day = koreanDay(asOfMs);
    final range = (dayStartMs(day.subtract(const Duration(days: 29))), asOfMs);
    final remote = widget.preview
        ? AsyncData<List<StudyRecord>>(widget.previewData?.studyRecords ?? [])
        : ref.watch(trendRemoteProvider(range));
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('나의 학습 분석', maxLines: 2, softWrap: true),
          actions: [
            IconButton(
              tooltip: '새로고침',
              icon: const Icon(Icons.refresh),
              onPressed: () {
                if (!widget.preview) ref.invalidate(trendRemoteProvider(range));
                setState(
                  () => asOfMs =
                      (widget.preview ? widget.previewData?.asOfMs : null) ??
                      DateTime.now().millisecondsSinceEpoch,
                );
                _loadGrades();
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(LabSpace.page),
          children: [
            LearningOverviewCard(
              repository: widget.repository,
              preview: widget.preview,
              previewData: widget.previewData,
              nowMs: asOfMs,
              gradeMetrics: grades,
              loadGrades: false,
            ),
            const SizedBox(height: LabSpace.section),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('기간별 기록 더 보기', style: LabText.card),
              children: [
                const SizedBox(height: LabSpace.caption),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in [1, 7, 30])
                      ChoiceChip(
                        label: Text(d == 1 ? '오늘' : '최근 $d일'),
                        selected: days == d,
                        onSelected: (_) => setState(() => days = d),
                      ),
                  ],
                ),
                const SizedBox(height: LabSpace.gap),
                remote.when(
                  skipLoadingOnRefresh: false,
                  skipLoadingOnReload: false,
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => TextButton(
                    onPressed: () => ref.invalidate(trendRemoteProvider(range)),
                    child: const Text('기록 다시 불러오기'),
                  ),
                  data: (records) {
                    final local = widget.preview
                        ? <StudyRecord>[]
                        : ref.watch(learningLocalRecordsProvider);
                    final snapshot = learningInsight(
                      [...records, ...local],
                      asOfMs,
                      days: days,
                    );
                    return LabSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            snapshot.hasRecords
                                ? recordedStudyDuration(snapshot.totalMs)
                                : '아직 기록이 없어요',
                            style: LabText.section,
                          ),
                          const SizedBox(height: LabSpace.gap),
                          Text(snapshot.comment, style: AppTokens.secondary),
                          for (final entry in snapshot.subjectMs.entries)
                            Padding(
                              padding: const EdgeInsets.only(top: LabSpace.gap),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 16,
                                runSpacing: 8,
                                children: [
                                  Text(entry.key),
                                  Text(
                                    recordedStudyDuration(entry.value),
                                    style: AppTokens.cardTitle,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: LabSpace.gap),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('기록과 분석 기준'),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: LabSpace.gap),
                  child: Text(
                    '완료된 타이머 기록을 사용하고, 겹친 시간은 한 번만 계산해요. 빈 날짜는 기록이 없는 날이에요. '
                    '공부시간만으로 성적 향상을 단정하지 않아요.\n'
                    '조회 기준: ${DateTime.fromMillisecondsSinceEpoch(asOfMs).toLocal()}',
                  ),
                ),
              ],
            ),
            if (gradeError)
              const Padding(
                padding: EdgeInsets.only(top: LabSpace.gap),
                child: Text(
                  '성적 기록을 불러오지 못했어요. 새로고침해 주세요.',
                  style: AppTokens.caption,
                ),
              ),
            const SizedBox(height: LabSpace.section),
            OutlinedButton.icon(
              onPressed: () => _go('/wrong-notes'),
              icon: const Icon(Icons.auto_stories_outlined),
              label: const Text('오답노트 복습하기'),
            ),
            const SizedBox(height: LabSpace.button),
            TextButton(
              onPressed: () => _go('/lab/csat-mock'),
              child: const Text('모의고사 기록 보기'),
            ),
          ],
        ),
      ),
    );
  }
}

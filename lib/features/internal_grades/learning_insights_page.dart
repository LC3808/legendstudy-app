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

class LearningInsightsPage extends ConsumerStatefulWidget {
  const LearningInsightsPage({
    super.key,
    required this.repository,
    this.preview = false,
  });
  final GradeRepository repository;
  final bool preview;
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
    asOfMs = DateTime.now().millisecondsSinceEpoch;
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
        ? const AsyncData<List<StudyRecord>>([])
        : ref.watch(trendRemoteProvider(range));
    return Scaffold(
      appBar: AppBar(
        title: const Text('학습 인사이트'),
        actions: [
          IconButton(
            tooltip: '새로고침',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (!widget.preview) ref.invalidate(trendRemoteProvider(range));
              setState(() => asOfMs = DateTime.now().millisecondsSinceEpoch);
              _loadGrades();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        children: [
          LearningOverviewCard(
            repository: widget.repository,
            preview: widget.preview,
            nowMs: asOfMs,
            gradeMetrics: grades,
            loadGrades: false,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: [
              for (final d in [1, 7, 30])
                ChoiceChip(
                  label: Text(d == 1 ? '오늘' : '최근 $d일'),
                  selected: days == d,
                  onSelected: (_) => setState(() => days = d),
                ),
            ],
          ),
          const SizedBox(height: 16),
          remote.when(
            skipLoadingOnRefresh: false,
            skipLoadingOnReload: false,
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('공부 기록을 불러오지 못했어요.'),
                  TextButton(
                    onPressed: () => ref.invalidate(trendRemoteProvider(range)),
                    child: const Text('다시 시도'),
                  ),
                ],
              ),
            ),
            data: (records) {
              final snapshot = learningInsight(records, asOfMs, days: days);
              final maximum = snapshot.dailyMs.fold<int>(
                1,
                (a, b) => a > b ? a : b,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('내가 기록한 공부시간', style: AppTokens.cardTitle),
                        const SizedBox(height: 12),
                        Text(
                          snapshot.hasRecords
                              ? recordedStudyDuration(snapshot.totalMs)
                              : '첫 기록을 기다려요',
                          style: AppTokens.hero,
                        ),
                        const SizedBox(height: 16),
                        Text(snapshot.comment),
                        if (snapshot.hasRecords) ...[
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 90,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (
                                  var i = 0;
                                  i < snapshot.dailyMs.length;
                                  i++
                                )
                                  Expanded(
                                    child: Semantics(
                                      label:
                                          '${days - i - 1}일 전 ${snapshot.dailyMs[i] == 0 ? '기록 없음' : recordedStudyDuration(snapshot.dailyMs[i])}',
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        child: Container(
                                          height: snapshot.dailyMs[i] == 0
                                              ? 3
                                              : 80 *
                                                    snapshot.dailyMs[i] /
                                                    maximum,
                                          decoration: BoxDecoration(
                                            color: snapshot.dailyMs[i] == 0
                                                ? AppTokens.groupBorder
                                                : AppTokens.primary,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '기록된 시간만 집계해요. 빈 날짜는 기록이 없는 날이에요.',
                            style: AppTokens.caption,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (snapshot.subjectMs.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '어떤 과목을 공부했나요?',
                            style: AppTokens.sectionTitle,
                          ),
                          const SizedBox(height: 12),
                          for (final entry in snapshot.subjectMs.entries)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 16,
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
                    ),
                  ],
                  const SizedBox(height: 12),
                  ExpansionTile(
                    title: const Text('기록과 분석 기준'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          '완료된 공부 타이머 기록을 사용해요. 같은 시간에 겹친 기록은 한 번만 계산해요. 기록된 시간이 실제 전체 공부시간을 뜻하지는 않아요.\n'
                          '조회 기준: ${DateTime.fromMillisecondsSinceEpoch(snapshot.asOfMs).toLocal()}\n'
                          '5분이 지나면 새로고침해 주세요. 다른 학생과의 비교는 충분한 자료가 확보된 뒤 제공해요.'
                          '${snapshot.excludedCount > 0 ? '\n선택 기간 밖·제외 설정·충돌 기록 ${snapshot.excludedCount}건은 집계하지 않았어요.' : ''}',
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          const Text('성적과 함께 살펴보기', style: AppTokens.sectionTitle),
          const SizedBox(height: 12),
          if (gradeError)
            const Text('성적 분석을 불러오지 못했어요.')
          else if (grades == null)
            const LinearProgressIndicator()
          else if (!grades!.any(
            (g) => g['group'] == 'overall' && g['average'] != null,
          ))
            const Text('성적을 등록하면 교과별 평균도 함께 확인할 수 있어요.')
          else
            _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final metric in grades!.where(
                    (g) =>
                        g['group'].toString().startsWith('subject:') &&
                        g['average'] != null,
                  ))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        '${metric['group'].toString().substring(8)} · ${metric['scheme'] == 'rank5' ? '5등급제' : '9등급제'} 평균 ${(metric['average'] as num).toStringAsFixed(2)}등급',
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    '공부시간과 성적은 서로 다른 기록이에요. 시간만으로 성적 향상이나 합격 가능성을 판단하지 않아요.',
                    style: AppTokens.caption,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => _go('/study'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('지금 공부 시작하기'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _go('/wrong-notes'),
            icon: const Icon(Icons.auto_stories_outlined),
            label: const Text('오답노트 복습하기'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _go('/lab/csat-mock'),
            child: const Text('모의고사 기록 보기'),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppTokens.surface,
      border: Border.all(color: AppTokens.groupBorder),
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
    ),
    child: child,
  );
}

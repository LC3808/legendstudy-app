import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../study/application/study_controller.dart';
import '../study/scoring/mock_result_history.dart';
import '../study/scoring/scoring_models.dart';
import '../study/scoring/scoring_display_title.dart';
import '../study/scoring/scoring_pages.dart';
import '../study/scoring/scoring_repository.dart';
import '../study/scoring/scoring_result_view.dart';
import '../study/study_providers.dart';

final mockResultRepositoryProvider =
    Provider<MockResultHistoryRepository Function()>((ref) {
      final factory = ref.watch(scoringRepositoryProvider);
      return () {
        final repository = factory();
        if (repository is! MockResultHistoryRepository) {
          throw const ScoringFailure();
        }
        return repository as MockResultHistoryRepository;
      };
    });

/// Owner-keyed lifetime: changing accounts discards cursors, rows and requests.
class MockResultsPanel extends ConsumerStatefulWidget {
  const MockResultsPanel({super.key, required this.owner, required this.study});
  final String owner;
  final StudyController study;
  @override
  ConsumerState<MockResultsPanel> createState() => _MockResultsPanelState();
}

class _MockResultsPanelState extends ConsumerState<MockResultsPanel> {
  List<MockResultRecord> rows = [];
  final cursors = <MockResultRecord?>[null];
  Map<String, String> subjects = {};
  Set<int> years = {};
  List<int> grades = [];
  bool filterFailed = false, filtersLoading = false;
  int? year, grade;
  String? subject;
  bool loading = true, failed = false, hasNext = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      load();
      loadSubjects();
    });
  }

  Future<void> loadSubjects() async {
    if (!mounted || filtersLoading) return;
    setState(() => filtersLoading = true);
    try {
      final repository = ref.read(mockResultRepositoryProvider)();
      if (repository.owner != widget.owner) throw const ScoringFailure();
      final filters = await repository.filters();
      if (!mounted) return;
      setState(() {
        subjects = filters.subjects;
        years = filters.years.toSet();
        grades = filters.grades;
        filterFailed = false;
      });
    } catch (_) {
      if (mounted) setState(() => filterFailed = true);
    } finally {
      if (mounted) setState(() => filtersLoading = false);
    }
  }

  Future<void> load() async {
    if (!mounted) return;
    final epoch = ++generation;
    setState(() {
      loading = true;
      failed = false;
      rows = [];
    });
    try {
      final repository = ref.read(mockResultRepositoryProvider)();
      if (repository.owner != widget.owner) throw const ScoringFailure();
      final cursor = cursors.last;
      final loaded = await repository.results(
        MockResultQuery(
          year: year,
          gradeLevel: grade,
          subjectId: subject,
          beforeAt: cursor?.submittedAt,
          beforeId: cursor?.id,
        ),
      );
      if (!mounted || epoch != generation) return;
      setState(() {
        hasNext = loaded.length > 20;
        rows = loaded.take(20).toList();
      });
    } catch (_) {
      if (mounted && epoch == generation) setState(() => failed = true);
    } finally {
      if (mounted && epoch == generation) setState(() => loading = false);
    }
  }

  void filter(void Function() change) {
    change();
    cursors
      ..clear()
      ..add(null);
    load();
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<MockResultRecord>>{};
    for (final row in rows) {
      grouped.putIfAbsent(row.examId, () => []).add(row);
    }
    final sortedYears = years.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('자동채점한 성적을 계정에 저장하고 시험별로 모아 보여드려요.'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            DropdownButton<int>(
              key: const Key('score-year-filter'),
              value: year,
              hint: const Text('시행 연도 전체'),
              items: [
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('시행 연도 전체'),
                ),
                for (final v in sortedYears)
                  DropdownMenuItem(value: v, child: Text('$v년')),
              ],
              onChanged: loading ? null : (v) => filter(() => year = v),
            ),
            DropdownButton<int>(
              key: const Key('score-grade-filter'),
              value: grade,
              hint: const Text('학년 전체'),
              items: [
                const DropdownMenuItem<int>(value: null, child: Text('학년 전체')),
                for (final v in grades)
                  DropdownMenuItem(value: v, child: Text('고$v')),
              ],
              onChanged: loading ? null : (v) => filter(() => grade = v),
            ),
            DropdownButton<String>(
              key: const Key('score-subject-filter'),
              value: subject,
              hint: const Text('과목 전체'),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('과목 전체'),
                ),
                for (final v in subjects.entries)
                  DropdownMenuItem(value: v.key, child: Text(v.value)),
              ],
              onChanged: loading ? null : (v) => filter(() => subject = v),
            ),
          ],
        ),
        if (filterFailed)
          TextButton(
            onPressed: filtersLoading ? null : loadSubjects,
            child: const Text('필터를 불러오지 못했어요. 다시 시도'),
          ),
        if (loading)
          const LinearProgressIndicator()
        else if (failed) ...[
          const Text('저장된 성적을 불러오지 못했어요. 기기의 기존 기록은 보존되어 있어요.'),
          TextButton(onPressed: load, child: const Text('다시 시도')),
          if (widget.study.signedInOwner == widget.owner)
            ScoringHistory(study: widget.study),
        ] else ...[
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('이 조건에 맞는 저장된 성적이 없어요.'),
            ),
          for (final group in grouped.values)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      scoringDisplayTitle(group.first.title),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(group.first.examContext),
                    for (final record in group)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${record.subject ?? '과목 미확인'}${record.variantLabel.isEmpty ? '' : ' · ${record.variantLabel}'}',
                        ),
                        subtitle: Text(
                          '${record.rawScore} / ${record.maxScore}점 · ${record.gradeLabel}\n${record.attemptNumber}회차',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MockResultDetailPage(
                              owner: widget.owner,
                              record: record,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: cursors.length > 1
                    ? () {
                        cursors.removeLast();
                        load();
                      }
                    : null,
                child: const Text('이전'),
              ),
              Text('${cursors.length}페이지'),
              TextButton(
                onPressed: hasNext
                    ? () {
                        cursors.add(rows.last);
                        load();
                      }
                    : null,
                child: const Text('다음'),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () {
              cursors
                ..clear()
                ..add(null);
              load();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('성적 새로고침'),
          ),
        ],
      ],
    );
  }
}

class MockResultDetailPage extends ConsumerStatefulWidget {
  const MockResultDetailPage({
    super.key,
    required this.owner,
    required this.record,
  });
  final String owner;
  final MockResultRecord record;
  @override
  ConsumerState<MockResultDetailPage> createState() =>
      _MockResultDetailPageState();
}

class _MockResultDetailPageState extends ConsumerState<MockResultDetailPage> {
  ScoringAttempt? attempt;
  bool loading = true, failed = false;
  final readable = ValueNotifier<bool>(true);
  @override
  void initState() {
    super.initState();
    Future.microtask(load);
  }

  @override
  void dispose() {
    readable.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (!mounted || !readable.value) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final repository = ref.read(mockResultRepositoryProvider)();
      if (repository.owner != widget.owner) throw const ScoringFailure();
      final result = await repository.resultDetail(widget.record);
      if (mounted && readable.value) setState(() => attempt = result);
    } catch (_) {
      if (mounted && readable.value) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    final allowed =
        !auth.isLoading && !auth.hasError && auth.value?.userId == widget.owner;
    ref.listen(authStateProvider, (_, next) {
      if (next.isLoading ||
          next.hasError ||
          next.value?.userId != widget.owner) {
        readable.value = false;
      }
    });
    return Scaffold(
      appBar: AppBar(title: const Text('시험 결과')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: !allowed || !readable.value
              ? const Text('계정이 변경되었어요.')
              : loading
              ? const LinearProgressIndicator()
              : failed
              ? Column(
                  children: [
                    const Text('성적 상세를 불러오지 못했어요.'),
                    TextButton(onPressed: load, child: const Text('다시 시도')),
                  ],
                )
              : ScoringResultView(
                  attempt: attempt!,
                  guest: false,
                  storedResult: widget.record,
                  sessionChanges: readable,
                  canReadResult: () =>
                      mounted &&
                      readable.value &&
                      ref.read(authStateProvider).value?.userId == widget.owner,
                ),
        ),
      ),
    );
  }
}

/// Read confirmation only. A failed projection read never resubmits answers.
class MockResultSyncNotice extends ConsumerStatefulWidget {
  const MockResultSyncNotice({
    super.key,
    required this.attemptId,
    required this.owner,
    this.resultBuilder,
  });
  final Widget Function(MockResultRecord?, String?)? resultBuilder;
  final String attemptId, owner;
  @override
  ConsumerState<MockResultSyncNotice> createState() =>
      _MockResultSyncNoticeState();
}

class _MockResultSyncNoticeState extends ConsumerState<MockResultSyncNotice> {
  bool loading = true, failed = false;
  MockResultRecord? record;
  @override
  void initState() {
    super.initState();
    Future.microtask(load);
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final repository = ref.read(mockResultRepositoryProvider)();
      if (repository.owner != widget.owner) throw const ScoringFailure();
      final rows = await repository.results(
        MockResultQuery(attemptId: widget.attemptId),
      );
      if (rows.length > 1) throw const ScoringFailure();
      if (mounted) setState(() => record = rows.isEmpty ? null : rows.single);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authStateProvider);
    if (auth.isLoading || auth.hasError || auth.value?.userId != widget.owner) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.resultBuilder != null)
          widget.resultBuilder!(
            record,
            record != null
                ? null
                : loading
                ? '등급 확인 중'
                : failed
                ? '등급 조회 실패 · 원점수는 보존되어 있어요.'
                : '등급 정보 연결 대기',
          ),
        if (loading)
          const Text('수능 LAB 반영 확인 중')
        else if (failed) ...[
          const Text('채점 결과는 유지돼요. 수능 LAB 반영 여부를 확인하지 못했어요.'),
          TextButton(onPressed: load, child: const Text('저장 상태 다시 확인')),
        ] else if (record == null) ...[
          const Text('채점 기록은 보존되어 있어요. 수능 LAB 성적 연결을 기다리고 있어요.'),
          TextButton(onPressed: load, child: const Text('반영 상태 다시 확인')),
        ] else
          Text('수능 LAB 저장 확인 · ${record!.gradeLabel}'),
        TextButton(
          onPressed: () {
            final router = GoRouter.of(context);
            // Results can be an imperative route above the tab shell.
            // Remove that overlay before switching to the LAB branch.
            Navigator.of(
              context,
              rootNavigator: true,
            ).popUntil((route) => route.isFirst);
            router.go('/lab/scores');
          },
          child: const Text('수능 LAB 성적 기록 보기'),
        ),
      ],
    );
  }
}

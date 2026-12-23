import '../exams/mock_comparison.dart';
import '../exams/repeated_loss.dart';
import 'manual_score/manual_score_controller.dart';
import 'manual_score/manual_score_models.dart';
import 'manual_score/manual_score_widgets.dart';
import 'manual_score/manual_score_entry_page.dart';
import '../wrong_notes/wrong_note_host.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/compact_filter.dart';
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
  const MockResultsPanel({
    super.key,
    required this.owner,
    required this.study,
    this.inLab = false,
  });
  final bool inLab;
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
      if (!widget.inLab || cursors.length == 1) rows = [];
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
        rows = [...rows, ...loaded.take(20)];
      });
    } catch (_) {
      if (mounted && epoch == generation) setState(() => failed = true);
    } finally {
      if (mounted && epoch == generation) setState(() => loading = false);
    }
  }

  void openDetail(MockResultRecord record) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MockResultDetailPage(
          owner: widget.owner,
          record: record,
          history: rows,
        ),
      ),
    );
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
    final manual = widget.inLab ? ref.watch(manualRecordsProvider) : null;
    final saved = manual?.asData?.value ?? const <ManualRecord>[];
    final entered = <String, List<ManualRecord>>{};
    final options = {
      for (final r in saved)
        r.subjectId: ['국어', '수학'].contains(r.input.group)
            ? r.input.group
            : r.input.subjectLabel,
      ...subjects,
    };
    if (subject != null && !options.containsKey(subject)) {
      options[subject!] = '선택 과목';
    }
    final levels = {
      ...grades,
      if (grade != null) grade!,
      for (final r in saved) r.gradeLevel,
    }.toList()..sort();
    for (final r in saved) {
      if ((year == null || year == r.year) &&
          (grade == null || grade == r.gradeLevel) &&
          (subject == null || subject == r.subjectId)) {
        entered.putIfAbsent(r.examId, () => []).add(r);
      }
    }
    final ids = {...grouped.keys, ...entered.keys}.toList();
    DateTime latest(String id) {
      final a = grouped[id]?.first.submittedAt,
          b = entered[id]?.first.submittedAt;
      return a == null
          ? b!
          : b == null || a.isAfter(b)
          ? a
          : b;
    }

    ids.sort((a, b) => latest(b).compareTo(latest(a)));
    final filtered = year != null || grade != null || subject != null;
    final sortedYears = {
      ...years,
      if (year != null) year!,
      for (final r in saved) r.year,
    }.toList()..sort((a, b) => b.compareTo(a));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.inLab) ...[
          Row(
            children: [
              const Expanded(
                child: Text('나의 성적 기록', style: AppTokens.sectionTitle),
              ),
              IconButton(
                tooltip: '성적 새로고침',
                icon: const Icon(Icons.refresh),
                onPressed: loading
                    ? null
                    : () {
                        ref.invalidate(manualRecordsProvider);
                        filter(() {
                          year = null;
                          grade = null;
                          subject = null;
                        });
                        loadSubjects();
                      },
              ),
            ],
          ),
          if (manual!.hasError)
            TextButton(
              onPressed: () => ref.invalidate(manualRecordsProvider),
              child: const Text('직접 입력 성적 다시 불러오기'),
            ),
          if (manual.isLoading) const LinearProgressIndicator(),
        ] else ...[
          const WrongNoteEntry(),
          const Text('자동채점한 성적을 시험별로 모아 보여드려요.', style: AppTokens.secondary),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            CompactFilter<int>(
              key: const Key('score-year-filter'),
              value: year,
              hint: const Text('연도 전체'),
              items: [
                const DropdownMenuItem<int>(value: null, child: Text('연도 전체')),
                for (final v in sortedYears)
                  DropdownMenuItem(value: v, child: Text('$v년')),
              ],
              onChanged: loading ? null : (v) => filter(() => year = v),
            ),
            CompactFilter<int>(
              key: const Key('score-grade-filter'),
              value: grade,
              hint: const Text('학년 전체'),
              items: [
                const DropdownMenuItem<int>(value: null, child: Text('학년 전체')),
                for (final v in levels)
                  DropdownMenuItem(value: v, child: Text('고$v')),
              ],
              onChanged: loading ? null : (v) => filter(() => grade = v),
            ),
            CompactFilter<String>(
              key: const Key('score-subject-filter'),
              value: subject,
              hint: const Text('과목 전체'),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('과목 전체'),
                ),
                for (final v in options.entries)
                  DropdownMenuItem(value: v.key, child: Text(v.value)),
              ],
              onChanged: loading ? null : (v) => filter(() => subject = v),
            ),
          ],
        ),
        if (widget.inLab) const SizedBox(height: 12),
        if (const bool.fromEnvironment('APP96_QA') &&
            widget.inLab &&
            !loading &&
            !failed)
          MockRanges(
            rows: rows,
            manual: entered.values.expand((m) => m),
            open: openDetail,
          ),
        if (const bool.fromEnvironment('APP96_QA') &&
            widget.inLab &&
            !loading &&
            !failed)
          RepeatedLossPanel(
            key: ValueKey((widget.owner, generation)),
            rows: rows,
            open: openDetail,
            fetch: (r) async {
              final repository = ref.read(mockResultRepositoryProvider)();
              if (repository.owner != widget.owner) {
                throw const ScoringFailure();
              }
              final result = await repository.resultDetail(r);
              if (!mounted ||
                  ref.read(mockResultRepositoryProvider)().owner !=
                      widget.owner) {
                throw const ScoringFailure();
              }
              return result;
            },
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
          if (rows.isEmpty && widget.study.signedInOwner == widget.owner)
            ScoringHistory(study: widget.study),
        ],
        if (!loading &&
            !failed &&
            ids.isEmpty &&
            (manual == null || manual.hasValue))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Icon(
                  Icons.assessment_outlined,
                  size: 36,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  filtered ? '선택한 조건에 해당하는 성적이 없어요.' : '아직 저장된 성적이 없어요.',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                if (!filtered)
                  Text(
                    widget.inLab
                        ? '시험을 보거나 점수를 입력하면 여기에 쌓여요.'
                        : '모의고사를 채점하면\n시험별 성적을 확인할 수 있어요.',
                    textAlign: TextAlign.center,
                    style: AppTokens.secondary,
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: filtered
                      ? () => filter(() {
                          year = null;
                          grade = null;
                          subject = null;
                        })
                      : () {
                          widget.study.selectMock(true);
                          context.go('/study');
                        },
                  child: Text(filtered ? '필터 초기화' : '모의고사 시작하기'),
                ),
              ],
            ),
          ),
        for (final id in ids)
          for (final group in [grouped[id] ?? const <MockResultRecord>[]])
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      entered[id]?.first.title ??
                          (group.first.academicYear != null &&
                                  RegExp('수능|대학수학능력시험')
                                      .hasMatch(group.first.title) &&
                                  !group.first.title.contains('모의')
                              ? '${group.first.academicYear}학년도 수능'
                              : scoringDisplayTitle(group.first.title)),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (group.isNotEmpty && group.first.examContext.isNotEmpty)
                      Text(group.first.examContext, style: AppTokens.caption),
                    const SizedBox(height: 8),
                    for (final r in entered[id] ?? const <ManualRecord>[]) ...[
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ManualScoreEntryPage(
                              edit: r,
                              owner: widget.owner,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.input.displayLabel,
                                  style: AppTokens.cardTitle,
                                ),
                              ),
                              Flexible(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (r.input.hasRaw)
                                      Text(
                                        '${scoreText(r.input.rawScore!)} / ${scoreText(r.input.maxScore)}점',
                                        style: AppTokens.cardTitle,
                                      ),
                                    ManualGradeBadge(r.grade),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, size: 20),
                            ],
                          ),
                        ),
                      ),
                      if (r != entered[id]!.last || group.isNotEmpty)
                        const Divider(height: 1),
                    ],
                    for (final record in group) ...[
                      if (record != group.first) const Divider(height: 1),
                      _ScoreRecordRow(
                        record: record,
                        emphasize: widget.inLab,
                        onTap: () => openDetail(record),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        if (widget.inLab && hasNext && !loading && !failed)
          TextButton(
            onPressed: () {
              cursors.add(rows.last);
              load();
            },
            child: const Text('더보기'),
          ),
        if (!widget.inLab) ...[
          if (cursors.length > 1 || hasNext)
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
          if (rows.isNotEmpty)
            TextButton(
              onPressed: () {
                widget.study.selectMock(true);
                context.go('/study');
              },
              child: const Text('모의고사로 가기'),
            ),
          if (rows.isNotEmpty)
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

/// Keeps scores comparable while allowing large accessibility text to reflow.
class _ScoreRecordRow extends StatelessWidget {
  const _ScoreRecordRow({
    required this.record,
    required this.onTap,
    required this.emphasize,
  });
  final bool emphasize;
  final MockResultRecord record;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(
        builder: (context, box) {
          final stacked = MediaQuery.textScalerOf(context).scale(14) > 20;
          const qa = bool.fromEnvironment('APP96_QA');
          final submittedDay = record.submittedAt
              .toUtc()
              .add(const Duration(hours: 9))
              .toIso8601String()
              .split('T')
              .first;
          final identity = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${record.subject ?? '과목 미확인'}${record.variantLabel.isEmpty ? '' : ' · ${record.variantLabel}'}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (qa) Text('응시일 $submittedDay', style: AppTokens.caption),
              Text('${record.attemptNumber}회차', style: AppTokens.caption),
            ],
          );
          final result = Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${record.rawScore} / ${record.maxScore}점',
                style: emphasize
                    ? AppTokens.cardTitle
                    : Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                record.gradeLabel,
                style:
                    qa &&
                        record.gradeKind == 'unavailable' &&
                        record.actualGrade == null
                    ? AppTokens.caption
                    : TextStyle(
                        color: !qa
                            ? Theme.of(context).colorScheme.primary
                            : record.gradeKind == 'estimated' &&
                                  record.actualGrade == null
                            ? AppTokens.analysisForecast
                            : AppTokens.analysisActual,
                        fontSize: emphasize ? 16 : 13,
                        fontWeight: emphasize ? FontWeight.w700 : null,
                      ),
              ),
            ],
          );
          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: identity),
                    const Icon(Icons.chevron_right, size: 20),
                  ],
                ),
                const SizedBox(height: 8),
                result,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: identity),
              result,
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 20),
            ],
          );
        },
      ),
    ),
  );
}

class MockResultDetailPage extends ConsumerStatefulWidget {
  const MockResultDetailPage({
    super.key,
    required this.owner,
    this.history = const [],
    required this.record,
  });
  final String owner;
  final List<MockResultRecord> history;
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
      appBar: AppBar(title: const Text('시험 결과 · 자동채점')),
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
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ScoringResultView(
                      attempt: attempt!,
                      guest: false,
                      storedResult: widget.record,
                      sessionChanges: readable,
                      canReadResult: () =>
                          mounted &&
                          readable.value &&
                          ref.read(authStateProvider).value?.userId ==
                              widget.owner,
                    ),
                    if (const bool.fromEnvironment('APP96_QA'))
                      MockComparison(
                        record: widget.record,
                        current: attempt!,
                        history: widget.history,
                        notes:
                            ref.watch(wrongNoteEnabledProvider) &&
                                ref.watch(wrongNoteRepositoryProvider)?.owner ==
                                    widget.owner
                            ? ref.watch(wrongNoteRepositoryProvider)
                            : null,
                        fetch: (record) async {
                          final repo = ref.read(mockResultRepositoryProvider)();
                          if (!readable.value || repo.owner != widget.owner) {
                            throw const ScoringFailure();
                          }
                          final value = await repo.resultDetail(record);
                          if (!mounted ||
                              !readable.value ||
                              repo.owner != widget.owner) {
                            throw const ScoringFailure();
                          }
                          return value;
                        },
                      ),
                  ],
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

import '../school_exams/school_exams_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../personal/personal_providers.dart';

import 'internal_grades.dart';
import 'grade_pages.dart'
    show GradeAnalysis, GradeRecordsPage, gradeSchemeLabel;
import 'grade_batch_page.dart';
import 'grade_registration_page.dart';
import 'lab_presentation.dart';
import 'transcript_capture_page.dart';

/// Selectively adapts c211e9a0's native action-card/coverage presentation.
/// Metrics and persistence remain in the canonical GradeRepository.
class GradeHome extends ConsumerStatefulWidget {
  const GradeHome({
    super.key,
    required this.repository,
    this.schoolExams,
    this.studyInsights,
    this.targetPage,
    this.learningSummary,
    this.targetSummary,
  });
  final GradeRepository repository;
  final Widget? schoolExams, studyInsights, targetPage, learningSummary;
  final String? targetSummary;
  @override
  ConsumerState<GradeHome> createState() => _GradeHomeState();
}

class _GradeHomeState extends ConsumerState<GradeHome> {
  List<GradeCourse> records = [];
  List<Map<String, dynamic>> metrics = [];
  bool loading = true, metricError = false, recordError = false, locked = false;
  String? scheme;
  int generation = 0;
  bool get active {
    if (!mounted || locked) return false;
    if (widget.repository is! SupabaseGradeRepository) return true;
    final auth = ref.read(authStateProvider);
    return !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner;
  }

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void didUpdateWidget(covariant GradeHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      records = [];
      metrics = [];
      locked = false;
      refresh();
    }
  }

  Future<void> refresh() async {
    final token = ++generation;
    final repository = widget.repository;
    setState(() {
      loading = true;
      metricError = false;
      recordError = false;
    });
    List<GradeCourse>? nextRecords;
    List<Map<String, dynamic>>? nextMetrics;
    await Future.wait([
      repository.list().then((v) => nextRecords = v).catchError((Object _) {
        return <GradeCourse>[];
      }),
      repository.metrics().then((v) => nextMetrics = v).catchError((Object _) {
        return <Map<String, dynamic>>[];
      }),
    ]);
    if (!active || token != generation) return;
    setState(() {
      loading = false;
      recordError = nextRecords == null;
      metricError = nextMetrics == null;
      records = nextRecords ?? [];
      metrics = nextMetrics ?? [];
      records.sort(
        (a, b) =>
            '${b.context['academic_year']}:${b.context['semester']}'.compareTo(
              '${a.context['academic_year']}:${a.context['semester']}',
            ),
      );
    });
  }

  Map<String, dynamic>? initialContext() {
    if (records.isNotEmpty) return records.first.context;
    if (widget.repository is! SupabaseGradeRepository) return null;
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile == null || profile.id != widget.repository.owner) return null;
    return {
      'grade': profile.gradeLevel,
      'school_office': profile.neisOfficeCode,
      'school_code': profile.neisSchoolCode,
    };
  }

  Future<bool> manual({List<Map<String, dynamic>>? values}) async {
    if (!active) return false;
    return await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => GradeBatchPage(
              repository: widget.repository,
              initialRows: values,
              initialContext: initialContext(),
            ),
          ),
        ) ??
        false;
  }

  Future<void> afterSave(bool saved) async {
    if (!mounted || !active) return;
    await refresh();
    if (saved && mounted && active) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GradeAnalysis(repository: widget.repository),
        ),
      );
    }
  }

  Future<void> capture(TranscriptCaptureSource source) async {
    if (!active || widget.repository.owner == null) return;
    final repository = widget.repository;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (captureContext) => TranscriptCapturePage(
          owner: repository.owner!,
          enforceAuth: repository is SupabaseGradeRepository,
          initialSource: source,
          initialScheme: initialContext()?['curriculum'] == '2015'
              ? 'rank9'
              : 'rank5',
          onApplyBatch: (context, values) async {
            final saved = await manual(values: values);
            if (saved && captureContext.mounted) {
              Navigator.pop(captureContext, true);
            }
            return saved;
          },
          onManualEntry: () async {
            final saved = await manual();
            if (saved && captureContext.mounted) {
              Navigator.pop(captureContext, true);
            }
          },
        ),
      ),
    );
    if (mounted) await afterSave(saved ?? false);
  }

  Future<void> chooseRegistration() async {
    final action = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const GradeRegistrationPage()),
    );
    if (!mounted || action == null || !active) return;
    if (action == 'manual') {
      await afterSave(await manual());
    } else {
      await capture(TranscriptCaptureSource.values.byName(action));
    }
  }

  Future<void> open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted && active) await refresh();
  }

  Widget feature(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback action,
  ) => LabSurface(
    outlined: true,
    child: InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTokens.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppTokens.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: LabText.card),
                const SizedBox(height: 8),
                Text(subtitle, style: AppTokens.secondary),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (widget.repository is SupabaseGradeRepository) {
      final auth = ref.watch(authStateProvider);
      ref.watch(currentProfileProvider);
      if (auth.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (auth.hasError || auth.value?.userId != widget.repository.owner) {
        locked = true;
      }
    }
    if (locked) return const Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.'));
    final overall = metrics.where((r) => r['group'] == 'overall').toList();
    final selected =
        overall.where((r) => r['scheme'] == scheme).firstOrNull ??
        overall.where((r) => r['scheme'] == 'rank5').firstOrNull ??
        overall.firstOrNull;
    final average = selected?['average'];
    final change = selected?['change'];
    return LabPageTheme(
      child: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.all(LabSpace.page),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Row(
              children: [
                Expanded(child: Text('내신 LAB', style: LabText.title)),
                IconButton(
                  tooltip: '성적 새로고침',
                  onPressed: loading ? null : refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 24),
            LabSurface(
              emphasized: true,
              color: AppTokens.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('나의 내신', style: AppTokens.cardTitle),
                      ),
                      if (selected != null)
                        Text(
                          gradeSchemeLabel(selected['scheme']),
                          style: AppTokens.caption,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (loading)
                    const LinearProgressIndicator()
                  else if (metricError) ...[
                    const Text('성적을 불러오지 못했어요.'),
                    TextButton(onPressed: refresh, child: const Text('다시 시도')),
                  ] else ...[
                    Text(
                      average is num
                          ? '${average.toStringAsFixed(2)}등급'
                          : selected == null
                          ? '첫 성적을 등록해 보세요'
                          : '성적 확인이 필요해요',
                      style: average is num
                          ? LabText.score.copyWith(color: AppTokens.primaryInk)
                          : LabText.section,
                    ),
                    const SizedBox(height: 12),
                    if (change is num)
                      Text(
                        change < 0
                            ? '최근 두 학기 · ${change.abs().toStringAsFixed(2)}등급 개선'
                            : change == 0
                            ? '최근 두 학기 성적을 유지했어요'
                            : '다음 학기 목표를 세워 보세요',
                        style: AppTokens.body.copyWith(
                          color: change < 0
                              ? const Color(0xFF167343)
                              : AppTokens.textSecondary,
                        ),
                      )
                    else
                      Text(
                        selected == null
                            ? '아는 과목부터 차근차근 시작해요.'
                            : '${selected['eligible_count']}과목의 누적 평균',
                        style: AppTokens.secondary,
                      ),
                    if (overall.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final row in overall)
                              ChoiceChip(
                                label: Text(gradeSchemeLabel(row['scheme'])),
                                selected: row == selected,
                                onSelected: (_) => setState(
                                  () => scheme = row['scheme'].toString(),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: loading
                        ? null
                        : () => capture(TranscriptCaptureSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('성적표 촬영'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      TextButton(
                        onPressed: loading ? null : chooseRegistration,
                        child: const Text('사진 · PDF 불러오기'),
                      ),
                      TextButton(
                        onPressed: loading
                            ? null
                            : () async => afterSave(await manual()),
                        child: const Text('직접 입력'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (records.isNotEmpty) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: AppTokens.cardBorder,
                    width: 1.2,
                  ),
                ),
                onPressed: () =>
                    open(GradeAnalysis(repository: widget.repository)),
                icon: const Icon(Icons.bar_chart),
                label: const Text('성적 분석 보기'),
              ),
            ],
            const SizedBox(height: LabSpace.section),
            if (widget.targetPage != null)
              feature(
                '목표 대학 · 입시 분석',
                widget.targetSummary ?? '목표 대학을 선택하고 다음 학기를 준비해요.',
                Icons.school_outlined,
                () => open(widget.targetPage!),
              )
            else
              const Text('목표 대학 분석을 준비하고 있어요.', style: AppTokens.secondary),
            const SizedBox(height: LabSpace.section),
            if (widget.schoolExams == null)
              const Text('우리 학교 시험 대비 · 준비 중', style: AppTokens.secondary)
            else if (widget.schoolExams is SchoolExamsPage)
              SchoolExamMenu(onOpen: (page) => open(page))
            else
              feature(
                '우리 학교 시험 대비',
                '문제지 · 정답과 해설',
                Icons.menu_book_outlined,
                () => open(widget.schoolExams!),
              ),
            const SizedBox(height: LabSpace.section),
            LabSectionHeader('나의 학습 인사이트'),
            if (widget.learningSummary != null)
              widget.learningSummary!
            else
              const Text('학습 인사이트를 준비하고 있어요.', style: AppTokens.secondary),
            if (widget.studyInsights != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: AppTokens.cardBorder,
                    width: 1.2,
                  ),
                ),
                onPressed: () => open(widget.studyInsights!),
                child: const Text('학습 현황 보기'),
              ),
            ],
            const SizedBox(height: LabSpace.section),
            feature(
              '학기별 성적 관리',
              recordError
                  ? '성적 목록을 다시 확인해 주세요.'
                  : '${records.map((r) => '${r.context['academic_year']}:${r.context['semester']}').toSet().length}개 학기 · ${records.length}과목',
              Icons.edit_note_outlined,
              () => open(
                Scaffold(
                  appBar: AppBar(title: const Text('학기별 성적 관리')),
                  body: GradeRecordsPage(
                    repository: widget.repository,
                    schoolExams: widget.schoolExams,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

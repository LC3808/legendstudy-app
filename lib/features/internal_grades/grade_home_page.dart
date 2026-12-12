import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../personal/personal_providers.dart';
import '../school_exams/school_exams_page.dart';
import 'internal_grades.dart';
import 'grade_pages.dart'
    show GradeAnalysis, GradeRecordsPage, gradeSchemeLabel;
import 'grade_batch_page.dart';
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
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ListTile(
                title: Text('성적 등록', style: AppTokens.sectionTitle),
                subtitle: Text('편한 방법을 골라 주세요.'),
              ),
              for (final entry in const {
                'camera': '성적표 촬영',
                'gallery': '사진 불러오기',
                'pdf': 'PDF 불러오기',
                'manual': '직접 입력',
              }.entries)
                ListTile(
                  leading: Icon(
                    entry.key == 'manual'
                        ? Icons.edit_note
                        : entry.key == 'pdf'
                        ? Icons.picture_as_pdf_outlined
                        : entry.key == 'camera'
                        ? Icons.camera_alt_outlined
                        : Icons.photo_library_outlined,
                  ),
                  title: Text(entry.value),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(c, entry.key),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null || !active) return;
    if (action == 'manual') {
      await afterSave(await manual());
    } else {
      await capture(TranscriptCaptureSource.values.byName(action));
    }
  }

  Widget card({required Widget child, Color? color}) => Container(
    margin: const EdgeInsets.only(bottom: AppTokens.space16),
    padding: const EdgeInsets.all(AppTokens.space20),
    decoration: BoxDecoration(
      color: color ?? AppTokens.surface,
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      boxShadow: AppTokens.majorSurfaceShadow,
    ),
    child: child,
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
    final overall = metrics.where((row) => row['group'] == 'overall').toList();
    final selected =
        overall.where((row) => row['scheme'] == scheme).firstOrNull ??
        overall.where((row) => row['scheme'] == 'rank5').firstOrNull ??
        overall.firstOrNull;
    final average = selected?['average'];
    final change = selected?['change'];
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Row(
            children: [
              const Expanded(child: Text('내신 LAB', style: AppTokens.pageTitle)),
              IconButton(
                tooltip: '성적 새로고침',
                onPressed: loading ? null : refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('나의 성적에서 다음 목표까지', style: AppTokens.secondary),
          const SizedBox(height: 24),
          card(
            color: AppTokens.primarySoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('나의 누적 내신', style: AppTokens.cardTitle),
                const SizedBox(height: 12),
                if (loading)
                  const LinearProgressIndicator()
                else if (metricError) ...[
                  const Text('성적 요약을 불러오지 못했어요.'),
                  TextButton(onPressed: refresh, child: const Text('다시 시도')),
                ] else ...[
                  Text(
                    average is num
                        ? '${average.toStringAsFixed(2)}등급'
                        : selected == null
                        ? '아직 등록한 성적이 없어요'
                        : '평균을 계산할 정보가 부족해요.',
                    style: average is num
                        ? AppTokens.hero.copyWith(
                            fontSize: 40,
                            color: AppTokens.primaryInk,
                          )
                        : AppTokens.sectionTitle,
                  ),
                  const SizedBox(height: 8),
                  if (selected != null)
                    Text(
                      '${gradeSchemeLabel(selected['scheme'])} · ${selected['eligible_count']}과목 반영',
                      style: AppTokens.caption,
                    ),
                  if (overall.length > 1)
                    Wrap(
                      spacing: 8,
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
                  const SizedBox(height: 12),
                  if (change is num)
                    Text(
                      change < 0
                          ? '최근 두 학기 · ${change.abs().toStringAsFixed(2)}등급 개선'
                          : change == 0
                          ? '최근 두 학기 평균 등급이 같아요'
                          : '최근 두 학기 · 평균 등급 ${change.toStringAsFixed(2)} 증가',
                      style: AppTokens.secondary,
                    )
                  else
                    const Text(
                      '다음 성적을 등록하면 변화를 확인할 수 있어요.',
                      style: AppTokens.secondary,
                    ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: loading
                      ? null
                      : () => capture(TranscriptCaptureSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('성적표 촬영'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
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
                if (records.isNotEmpty)
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            GradeAnalysis(repository: widget.repository),
                      ),
                    ),
                    child: const Text('성적 분석 보기'),
                  ),
              ],
            ),
          ),
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('대학 입시 분석', style: AppTokens.sectionTitle),
                const SizedBox(height: 8),
                Text(
                  widget.targetSummary ?? '등록된 목표가 없어요.',
                  style: AppTokens.secondary,
                ),
                if (widget.targetPage != null)
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => widget.targetPage!,
                      ),
                    ),
                    child: const Text('목표 대학 · 학과 선택 및 분석'),
                  ),
              ],
            ),
          ),
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.menu_book_outlined, color: AppTokens.primaryInk),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text('우리 학교 시험 대비', style: AppTokens.sectionTitle),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  '학교 기출문제를 찾아보고, 시험지를 나눠요.',
                  style: AppTokens.secondary,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          widget.schoolExams ?? const SchoolExamsPage(),
                    ),
                  ),
                  child: const Text('기출문제 · 시험지 공유'),
                ),
              ],
            ),
          ),
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('나의 학습 인사이트', style: AppTokens.sectionTitle),
                const SizedBox(height: 8),
                const Text(
                  '오늘의 공부와 성적 변화를 함께 확인해요.',
                  style: AppTokens.secondary,
                ),
                if (widget.learningSummary != null) ...[
                  const SizedBox(height: 12),
                  widget.learningSummary!,
                ],
                if (widget.studyInsights != null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => widget.studyInsights!,
                      ),
                    ),
                    child: const Text('학습 현황 보기'),
                  ),
                ] else
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('연결된 학습 기록이 없어요.', style: AppTokens.caption),
                  ),
              ],
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('학기별 성적 관리'),
            subtitle: Text(
              recordError
                  ? '성적 목록을 다시 확인해 주세요.'
                  : '${records.map((r) => '${r.context['academic_year']}:${r.context['semester']}').toSet().length}개 학기 · ${records.length}과목',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('학기별 성적 관리')),
                    body: GradeRecordsPage(
                      repository: widget.repository,
                      schoolExams: widget.schoolExams,
                    ),
                  ),
                ),
              );
              if (mounted) await refresh();
            },
          ),
        ],
      ),
    );
  }
}

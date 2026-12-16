import '../universities/presentation/university_mark.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../internal_grades/internal_grades.dart';
import '../internal_grades/lab_presentation.dart';
import '../internal_grades/grade_pages.dart' show GradeRecordsPage;
import '../profile/presentation/aspirations_page.dart';
import '../school_exams/school_exams_page.dart';
import '../universities/application/university_providers.dart';
import 'admission_repository.dart';
import 'admission_history_page.dart';
import 'admission_charts.dart';
import 'admission_scenario_page.dart';

String admissionError(Object error) {
  final value = error.toString();
  if (value.contains('ACCOUNT_CHANGED') || value.contains('AUTH_REQUIRED')) {
    return '계정이 변경됐어요. 다시 진입해 주세요.';
  }
  if (value.contains('CATALOG_NOT_FOUND') ||
      value.contains('CATALOG_REVISION_MISMATCH')) {
    return '공식 기준이 변경되었거나 확인이 필요해요. 목표 전형을 다시 선택해 주세요.';
  }
  if (value.contains('REVISION_CONFLICT')) {
    return '다른 화면에서 목표가 바뀌었어요. 새로고침해 주세요.';
  }
  if (value.contains('GOAL_ALREADY_EXISTS')) return '이미 등록한 목표 전형이에요.';
  if (value.contains('ACTUAL_CONTEXT_REQUIRED')) return '먼저 실제 학기 성적을 등록해 주세요.';
  if (value.contains('TERM_OUTSIDE_ADMISSIONS_SCOPE')) {
    return '이 전형은 3학년 1학기까지 반영해요.';
  }
  if (value.contains('NEXT_SEMESTER_REQUIRED')) {
    return '가장 최근 성적의 다음 학기를 선택해 주세요.';
  }
  if (value.contains('GOAL_LIMIT')) return '등록할 수 있는 목표 수를 확인해 주세요.';
  if (value.contains('SCENARIO') || value.contains('FUTURE_TERM')) {
    return '다음 학기의 학년·학기와 목표 성적을 확인해 주세요.';
  }
  if (value.contains('CSAT')) return '수능 영역별 목표 등급을 확인해 주세요.';
  return '지금 결과를 확인하지 못했어요. 입력은 유지했어요. 다시 시도해 주세요.';
}

String admissionScore(Object? value) {
  if (value == null) return '—';
  final n = num.tryParse(value.toString());
  if (n == null || !n.isFinite) return '—';
  return n.toStringAsFixed(2);
}

Map<String, dynamic>? primaryComponent(Map<String, dynamic> result) {
  final parts = result['components'];
  if (parts is! Map) return null;
  final primary = result['primary_component_id'];
  final row = parts[primary];
  return row is Map ? Map<String, dynamic>.from(row) : null;
}

String admissionGap(AdmissionCatalog catalog, Map<String, dynamic>? component) {
  final reasons = component?['reasons']?.toString() ?? '';
  if (catalog.data['availability'] == 'csat_only') {
    return '대학의 최종 모집요강에서 환산표를 공개하면 점수를 계산할 수 있어요. 지금은 수능 최저 목표를 확인해 보세요.';
  }
  if (reasons.contains('RULE_PROFILE_MISMATCH')) {
    return '이 전형의 현재 산식은 5등급제용이에요. 9등급제 성적은 일반 내신 분석에서 확인할 수 있어요.';
  }
  if (reasons.contains('TOP16_SELECTION_ORDER')) {
    return '16개 반영 과목의 선정 세부 기준이 확인되면 계산할 수 있어요.';
  }
  if (reasons.contains('DISTRIBUTION_CHAIN')) {
    return '성취도 조정이 겹치는 경우의 공식 기준을 확인하고 있어요.';
  }
  return '과목 유형·성취도와 공식 산식의 확인 상태를 살펴보세요.';
}

Widget admissionCard(Widget child, {Color? color}) =>
    LabSurface(color: color, child: child);

Widget admissionHeading(AdmissionCatalog catalog) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      '${catalog.year}학년도 · ${catalog.campusDisplay}',
      style: AppTokens.caption,
    ),
    const SizedBox(height: AppTokens.space8),
    Text(catalog.university, style: LabText.title),
    const SizedBox(height: AppTokens.space8),
    Text(catalog.unit, style: AppTokens.cardTitle),
    const SizedBox(height: AppTokens.space4),
    Text(catalog.track, style: AppTokens.secondary),
  ],
);

Future<void> admissionDetails(BuildContext context, AdmissionCatalog catalog) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('공식 자료와 계산 범위', style: LabText.section),
            const SizedBox(height: AppTokens.space16),
            const Text(
              '교과 환산점수는 현재 확인된 교과 반영 항목의 점수예요. 전형 총점이나 합격 가능성을 뜻하지 않아요.',
              style: AppTokens.body,
            ),
            if (catalog.data['component_notice'] != null) ...[
              const SizedBox(height: AppTokens.space16),
              Text(
                catalog.data['component_notice'].toString(),
                style: AppTokens.secondary,
              ),
            ],
            const SizedBox(height: AppTokens.space16),
            Text(
              catalog.source['title']?.toString() ?? '공식 전형 자료',
              style: AppTokens.cardTitle,
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              '${catalog.year}학년도 · ${catalog.rankScale}등급제 · 시행계획 기준',
              style: AppTokens.secondary,
            ),
            if (catalog.source['published_on'] != null) ...[
              const SizedBox(height: AppTokens.space8),
              Text(
                '자료 게시 ${catalog.source['published_on']}',
                style: AppTokens.caption,
              ),
            ],
            if (catalog.source['checked_on'] != null) ...[
              const SizedBox(height: AppTokens.space8),
              Text(
                '자료 확인 ${catalog.source['checked_on']}',
                style: AppTokens.caption,
              ),
            ],
            const SizedBox(height: AppTokens.space16),
            const Text(
              '공식 기준이 확인되지 않은 항목은 점수에 넣지 않아요. 최종 모집요강에서 반영 방법이 달라질 수 있어요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: AppTokens.space12),
            const Text(
              '과목별 개선 효과는 기존 과목을 한 등급 높였을 때 표시 점수가 얼마나 달라지는지 계산한 값이에요. 실제 성적은 바꾸지 않아요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: AppTokens.space24),
            OutlinedButton.icon(
              onPressed: () async {
                final uri = Uri.tryParse(
                  catalog.source['url']?.toString() ?? '',
                );
                if (uri != null && uri.scheme == 'https') {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              icon: const Icon(Icons.open_in_new),
              label: const Text('공식 자료 열기'),
            ),
          ],
        ),
      ),
    );

class AdmissionGoalsPage extends ConsumerStatefulWidget {
  const AdmissionGoalsPage({
    super.key,
    required this.repository,
    required this.grades,
    this.schoolExams,
    this.analysisEnabled = true,
  });
  final AdmissionRepository repository;
  final GradeRepository grades;
  final bool analysisEnabled;
  final Widget? schoolExams;
  @override
  ConsumerState<AdmissionGoalsPage> createState() => _AdmissionGoalsState();
}

class _AdmissionGoalsState extends ConsumerState<AdmissionGoalsPage> {
  List<AdmissionGoal> goals = [];
  List<AdmissionCatalog> catalog = [];
  bool loading = true, locked = false;
  String? error;
  int generation = 0;
  bool get active {
    if (!mounted || locked) return false;
    if (widget.repository.preview) return true;
    final auth = ref.read(authStateProvider);
    return !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner &&
        widget.repository.owner != null;
  }

  @override
  void initState() {
    super.initState();
    if (!widget.repository.preview) {
      ref.listenManual(authStateProvider, (_, next) {
        if (next.hasError ||
            (!next.isLoading &&
                next.value?.userId != widget.repository.owner)) {
          setState(() {
            locked = true;
            goals = [];
            catalog = [];
            generation++;
          });
        }
      });
    }
    reload();
  }

  Future<void> reload() async {
    if (!active) return;
    final token = ++generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await Future.wait<dynamic>([
        widget.repository.goals(),
        widget.repository.catalog(),
      ]);
      if (active && token == generation) {
        setState(() {
          goals = data[0] as List<AdmissionGoal>;
          catalog = data[1] as List<AdmissionCatalog>;
        });
      }
    } catch (e) {
      if (active && token == generation) {
        setState(() => error = admissionError(e));
      }
    } finally {
      if (mounted && token == generation) setState(() => loading = false);
    }
  }

  Future<void> add() async {
    final selected = await Navigator.of(context).push<AdmissionCatalog>(
      MaterialPageRoute(
        builder: (_) => AdmissionCatalogPage(
          catalog: catalog,
          preview: widget.repository.preview,
        ),
      ),
    );
    if (selected == null || !active) return;
    final id = const Uuid().v4(), request = const Uuid().v4();
    // Save command remains fixed inside retry dialog; ambiguous responses never create new goals.
    while (active) {
      try {
        await widget.repository.saveGoal(
          id: id,
          expectedRevision: 0,
          requestId: request,
          catalogId: selected.id,
        );
        if (!widget.repository.preview) {
          ref.invalidate(interestedUniversitiesProvider);
        }
        await reload();
        return;
      } catch (e) {
        if (!mounted || !active) return;
        final retry = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('목표 저장 확인'),
            content: Text(admissionError(e)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('닫기'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('다시 시도'),
              ),
            ],
          ),
        );
        if (retry != true) return;
      }
    }
  }

  Future<void> remove(AdmissionGoal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('이 전형 목표를 지울까요?'),
        content: const Text(
          '이 전형에 저장한 성적 목표와 수정 이력도 삭제돼요. 관심 대학과 실제 성적은 유지돼요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('목표 삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !active) return;
    try {
      await widget.repository.removeGoal(
        id: goal.id,
        expectedRevision: goal.revision,
        requestId: const Uuid().v4(),
      );
      await reload();
    } catch (e) {
      if (active) setState(() => error = admissionError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (locked) {
      return const Scaffold(
        body: Center(child: Text('계정이 변경됐어요. 다시 진입해 주세요.')),
      );
    }
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('목표 대학', maxLines: 2, softWrap: true),
          actions: [
            IconButton(
              onPressed: reload,
              tooltip: '목표 새로고침',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppTokens.space20),
          children: [
            Text('나의 목표', style: LabText.title),
            const SizedBox(height: AppTokens.space8),
            const Text('전형별 환산점수를 확인해 보세요.', style: AppTokens.secondary),
            const SizedBox(height: AppTokens.space32),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                child: Text(
                  error!,
                  style: const TextStyle(color: AppTokens.dangerInk),
                ),
              ),
            for (final goal in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                child: admissionCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${goal.catalog.year}학년도 · ${goal.catalog.campus}',
                                  style: AppTokens.caption,
                                ),
                                const SizedBox(height: AppTokens.space8),
                                universityLabel(
                                  context,
                                  goal.catalog.universityId,
                                  Text(
                                    goal.catalog.university,
                                    style: LabText.section,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => remove(goal),
                            tooltip: '목표 삭제',
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space12),
                      Text(goal.catalog.unit, style: AppTokens.cardTitle),
                      const SizedBox(height: AppTokens.space8),
                      Text(goal.catalog.track, style: AppTokens.secondary),
                      const SizedBox(height: AppTokens.space20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            LabSpace.primaryButton,
                          ),
                        ),
                        onPressed: !widget.analysisEnabled
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AdmissionAnalysisPage(
                                    repository: widget.repository,
                                    grades: widget.grades,
                                    catalog: goal.catalog,
                                    schoolExams: widget.schoolExams,
                                  ),
                                ),
                              ),
                        child: Text(
                          widget.analysisEnabled ? '환산점수 보기' : '환산점수 · 준비 중',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!loading && error == null && goals.isEmpty) ...[
              admissionCard(
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 36,
                      color: AppTokens.primary,
                    ),
                    SizedBox(height: AppTokens.space16),
                    Text('어느 대학을 목표로 할까요?', style: AppTokens.sectionTitle),
                    SizedBox(height: AppTokens.space8),
                    Text('대학과 전형을 선택해 시작하세요.', style: AppTokens.secondary),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
            ],
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(LabSpace.primaryButton),
              ),
              onPressed: loading || catalog.isEmpty ? null : add,
              icon: const Icon(Icons.add),
              label: const Text('목표 대학 · 학과 선택'),
            ),
            if (!widget.repository.preview) ...[
              const SizedBox(height: AppTokens.space12),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('관심 대학 관리')),
                      body: const AspirationsPage(),
                    ),
                  ),
                ),
                child: const Text('관심 대학 관리'),
              ),
            ],
            const SizedBox(height: AppTokens.space32),
            const Text('공식 반영 기준이 확인된 전형을 제공해요.', style: AppTokens.caption),
          ],
        ),
      ),
    );
  }
}

class AdmissionCatalogPage extends StatefulWidget {
  const AdmissionCatalogPage({
    super.key,
    required this.catalog,
    this.preview = false,
  });
  final List<AdmissionCatalog> catalog;
  final bool preview;
  @override
  State<AdmissionCatalogPage> createState() => _AdmissionCatalogState();
}

class _AdmissionCatalogState extends State<AdmissionCatalogPage> {
  String query = '';
  String? university, campus, unit;
  int? scale;
  @override
  Widget build(BuildContext context) {
    final matches = widget.catalog
        .where(
          (r) =>
              [
                r.university,
                r.campus,
                r.unit,
                r.track,
              ].join(' ').contains(query.trim()) &&
              (university == null || r.universityId == university) &&
              (campus == null || r.campus == campus) &&
              (unit == null || r.unit == unit) &&
              (scale == null || r.rankScale == scale),
        )
        .toList();
    final universities = {
      for (final r in widget.catalog) r.universityId: r.university,
    };
    final camps = widget.catalog
        .where((r) => university == null || r.universityId == university)
        .map((r) => r.campus)
        .toSet();
    final units = widget.catalog
        .where(
          (r) =>
              (university == null || r.universityId == university) &&
              (campus == null || r.campus == campus),
        )
        .map((r) => r.unit)
        .toSet();
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('목표 대학 선택', maxLines: 2, softWrap: true),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: '대학 · 학과 검색',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(
                top: AppTokens.space12,
                bottom: AppTokens.space16,
              ),
              title: const Text('상세 조건', style: AppTokens.cardTitle),
              subtitle: university == null && campus == null && unit == null
                  ? null
                  : const Text('선택한 조건 적용 중'),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: university,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '대학'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('전체 대학')),
                    for (final e in universities.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setState(() {
                    university = v;
                    campus = null;
                    unit = null;
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('campus-$university'),
                  initialValue: campus,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '캠퍼스'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('전체 캠퍼스')),
                    for (final c in camps)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) => setState(() {
                    campus = v;
                    unit = null;
                  }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('unit-$university-$campus'),
                  initialValue: unit,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '학과 · 모집단위'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('전체 모집단위')),
                    for (final u in units)
                      DropdownMenuItem(
                        value: u,
                        child: Text(u, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => unit = v),
                ),
                const SizedBox(height: 12),
              ],
            ),
            const SizedBox(height: AppTokens.space16),
            Wrap(
              spacing: 8,
              children: [
                for (final item in <int?>[null, 5, 9])
                  ChoiceChip(
                    label: Text(item == null ? '전체' : '$item등급제'),
                    selected: scale == item,
                    onSelected: (_) => setState(() => scale = item),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (matches.isEmpty)
              const Text(
                '이 조건의 전형은 아직 없어요. 다른 조건으로 찾아보세요.',
                style: AppTokens.secondary,
              ),
            for (final choice in matches)
              Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space16),
                child: admissionCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${choice.year}학년도 · ${choice.campus}',
                        style: AppTokens.caption,
                      ),
                      const SizedBox(height: AppTokens.space8),
                      universityLabel(
                        context,
                        choice.universityId,
                        Text(choice.university, style: LabText.section),
                        selected: university == choice.universityId,
                      ),
                      const SizedBox(height: AppTokens.space12),
                      Text(choice.unit, style: AppTokens.cardTitle),
                      const SizedBox(height: AppTokens.space8),
                      Text(choice.track, style: AppTokens.secondary),
                      const SizedBox(height: AppTokens.space20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            LabSpace.primaryButton,
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, choice),
                        child: const Text('이 전형 선택'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AdmissionAnalysisPage extends ConsumerStatefulWidget {
  const AdmissionAnalysisPage({
    super.key,
    required this.repository,
    required this.grades,
    required this.catalog,
    this.schoolExams,
  });
  final AdmissionRepository repository;
  final GradeRepository grades;
  final AdmissionCatalog catalog;
  final Widget? schoolExams;
  @override
  ConsumerState<AdmissionAnalysisPage> createState() =>
      _AdmissionAnalysisState();
}

class _AdmissionAnalysisState extends ConsumerState<AdmissionAnalysisPage> {
  AdmissionAnalysis? result;
  String? error;
  bool loading = true, expired = false;
  int generation = 0;
  bool get active {
    if (!mounted || expired) return false;
    if (widget.repository.preview) return true;
    final auth = ref.read(authStateProvider);
    return !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner;
  }

  @override
  void initState() {
    super.initState();
    if (!widget.repository.preview) {
      ref.listenManual(authStateProvider, (_, next) {
        if (next.hasError ||
            (!next.isLoading &&
                next.value?.userId != widget.repository.owner)) {
          setState(() {
            expired = true;
            result = null;
            generation++;
          });
        }
      });
    }
    load();
  }

  Future<void> load() async {
    if (!active) return;
    final token = ++generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await widget.repository.analyze(widget.catalog.id);
      if (active && token == generation) setState(() => result = r);
    } catch (e) {
      if (active && token == generation) {
        setState(() => error = admissionError(e));
      }
    } finally {
      if (mounted && token == generation) setState(() => loading = false);
    }
  }

  void route(String path) {
    if (widget.repository.preview) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('앱에서는 기존 학습 화면으로 연결돼요.')));
    } else {
      GoRouter.of(context).go(path);
    }
  }

  Widget improvementRow(Map<String, dynamic> item, int index) {
    final delta = item['delta'];
    final known = result!.improvements
        .where((r) => r['component_id'] == item['component_id'])
        .map((r) => double.tryParse('${r['delta']}'))
        .whereType<double>()
        .where((n) => n.isFinite && n > 0);
    final maximum = known.fold<double>(0, (a, b) => a > b ? a : b);
    final name = Text(
      item['subject_name']?.toString() ?? '과목 확인',
      style: AppTokens.cardTitle,
    );
    final value = Text(
      delta == null ? '확인 필요' : '+${admissionScore(delta)}점',
      style: AppTokens.sectionTitle.copyWith(color: AppTokens.primaryInk),
    );
    final large = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppTokens.space12),
            child: Text(
              '${index + 1}'.padLeft(2, '0'),
              style: AppTokens.caption,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (large) ...[
                  name,
                  const SizedBox(height: AppTokens.space8),
                ] else
                  Row(
                    children: [
                      Expanded(child: name),
                      const SizedBox(width: AppTokens.space12),
                      value,
                    ],
                  ),
                const SizedBox(height: AppTokens.space8),
                Text(
                  '${item['from_grade']}등급 → ${item['to_grade']}등급',
                  style: AppTokens.secondary,
                ),
                if (large) ...[const SizedBox(height: AppTokens.space8), value],
                AdmissionImprovementBar(
                  value: double.tryParse('$delta'),
                  maximum: maximum,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (expired) {
      return const Scaffold(
        body: Center(child: Text('계정이 변경됐어요. 다시 진입해 주세요.')),
      );
    }
    final actual = result?.actual ?? <String, dynamic>{};
    final component = primaryComponent(actual);
    final improvements = result?.improvements ?? [];
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('대학별 성적 분석', maxLines: 2, softWrap: true),
          actions: [
            IconButton(
              onPressed: load,
              tooltip: '환산 새로고침',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppTokens.space20),
          children: [
            admissionHeading(widget.catalog),
            const SizedBox(height: AppTokens.space32),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              Text(error!, style: const TextStyle(color: AppTokens.dangerInk)),
            if (!loading && result != null) ...[
              LabSurface(
                emphasized: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('교과 환산점수', style: AppTokens.cardTitle),
                        ),
                        IconButton(
                          onPressed: () =>
                              admissionDetails(context, widget.catalog),
                          tooltip: '환산점수 안내',
                          icon: const Icon(Icons.info_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Text(
                      component?['value'] == null
                          ? '확인 필요'
                          : '${admissionScore(component!['value'])}점',
                      style: component?['value'] == null
                          ? LabText.section
                          : LabText.score.copyWith(color: AppTokens.primaryInk),
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Text(
                      component?['value'] == null
                          ? admissionGap(widget.catalog, component)
                          : '교과 부분점수',
                      style: AppTokens.secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(LabSpace.primaryButton),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdmissionScenarioPage(
                      repository: widget.repository,
                      grades: widget.grades,
                      catalog: widget.catalog,
                    ),
                  ),
                ),
                icon: const Icon(Icons.tune),
                label: const Text('목표 성적 시뮬레이션'),
              ),
              if (!widget.catalog.nextSemesterSupported) ...[
                const SizedBox(height: LabSpace.caption),
                const Text(
                  '이 전형은 다음 학기 성적 가정을 지원하지 않아요. 기존 과목의 한 등급 개선 효과는 아래에서 확인할 수 있어요.',
                  style: AppTokens.secondary,
                ),
              ],
              const SizedBox(height: AppTokens.space32),
              Text('개선 우선순위', style: LabText.section),
              const SizedBox(height: AppTokens.space8),
              const Text('한 등급 올렸을 때의 환산점수 변화', style: AppTokens.secondary),
              const SizedBox(height: AppTokens.space16),
              if (improvements.isEmpty)
                const Text(
                  '반영 과목의 성적을 등록하면 확인할 수 있어요.',
                  style: AppTokens.secondary,
                )
              else
                admissionCard(
                  Column(
                    children: [
                      for (final (index, item) in improvements.indexed) ...[
                        if (index > 0) const Divider(height: 1),
                        improvementRow(item, index),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: AppTokens.space24),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        widget.schoolExams ?? const SchoolExamsPage(),
                  ),
                ),
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('취약 과목 기출로 연습하기'),
              ),
              const SizedBox(height: AppTokens.space12),
              OutlinedButton.icon(
                onPressed: () => route('/study'),
                icon: const Icon(Icons.timer_outlined),
                label: const Text('공부 시작하기'),
              ),
              const SizedBox(height: AppTokens.space32),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('성적 확인 · 더 학습하기', style: AppTokens.cardTitle),
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('성적 정보 확인')),
                          body: GradeRecordsPage(repository: widget.grades),
                        ),
                      ),
                    ),
                    child: const Text('성취도 · 과목 유형 확인하기'),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TextButton(
                    onPressed: () => route('/wrong-notes'),
                    child: const Text('오답노트 복습'),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  TextButton(
                    onPressed: () => route('/lab/csat-mock'),
                    child: const Text('수능 LAB 확인'),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space12),
              TextButton.icon(
                onPressed: () => admissionDetails(context, widget.catalog),
                icon: const Icon(Icons.info_outline),
                label: const Text('공식 자료와 계산 범위'),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdmissionHistoryPage(
                      title: widget.catalog.title,
                      history: Map<String, dynamic>.from(
                        result!.data['public_history'] as Map? ?? {},
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.history_edu),
                label: const Text('공개 입결 보기'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

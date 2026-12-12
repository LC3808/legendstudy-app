import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../internal_grades/internal_grades.dart';
import '../internal_grades/grade_pages.dart' show GradeRecordsPage;
import '../profile/presentation/aspirations_page.dart';
import '../school_exams/school_exams_page.dart';
import '../universities/application/university_providers.dart';
import 'admission_repository.dart';
import 'admission_scenario_page.dart';

String admissionError(Object error) {
  final value = error.toString();
  if (value.contains('ACCOUNT_CHANGED') || value.contains('AUTH_REQUIRED')) {
    return '계정이 변경됐어요. 다시 진입해 주세요.';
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

Widget admissionCard(Widget child, {Color? color}) => Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: color ?? AppTokens.surface,
    border: Border.all(color: AppTokens.groupBorder),
    borderRadius: BorderRadius.circular(AppTokens.radiusLg),
  ),
  child: Material(type: MaterialType.transparency, child: child),
);

class AdmissionGoalsPage extends ConsumerStatefulWidget {
  const AdmissionGoalsPage({
    super.key,
    required this.repository,
    required this.grades,
    this.schoolExams,
  });
  final AdmissionRepository repository;
  final GradeRepository grades;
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
        content: const Text('관심 대학과 실제 성적은 유지돼요.'),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('대학 입시 분석'),
        actions: [
          IconButton(
            onPressed: reload,
            tooltip: '목표 새로고침',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('목표에 가까워지는 다음 한 걸음', style: AppTokens.sectionTitle),
          const SizedBox(height: 8),
          const Text(
            '목표 대학과 전형을 고르면 내 성적의 반영 방법을 확인할 수 있어요.',
            style: AppTokens.secondary,
          ),
          const SizedBox(height: 20),
          if (loading) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                error!,
                style: const TextStyle(color: AppTokens.dangerInk),
              ),
            ),
          for (final goal in goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: admissionCard(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            goal.catalog.title,
                            style: AppTokens.sectionTitle,
                          ),
                        ),
                        IconButton(
                          onPressed: () => remove(goal),
                          tooltip: '목표 삭제',
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Text(goal.catalog.unit, style: AppTokens.cardTitle),
                    Text(
                      '${goal.catalog.year}학년도 · ${goal.catalog.track} · ${goal.catalog.rankScale}등급제',
                      style: AppTokens.secondary,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdmissionAnalysisPage(
                              repository: widget.repository,
                              grades: widget.grades,
                              catalog: goal.catalog,
                              schoolExams: widget.schoolExams,
                            ),
                          ),
                        ),
                        child: const Text('내 환산점수 · 개선 방향 보기'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!loading && error == null && goals.isEmpty)
            admissionCard(
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.school_outlined,
                    size: 36,
                    color: AppTokens.primary,
                  ),
                  SizedBox(height: 12),
                  Text('첫 목표를 등록해 보세요.', style: AppTokens.sectionTitle),
                  SizedBox(height: 8),
                  Text('대학·학과·전형별로 성적을 함께 살펴봐요.'),
                ],
              ),
              color: AppTokens.primarySoft,
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: loading || catalog.isEmpty ? null : add,
            icon: const Icon(Icons.add),
            label: const Text('목표 대학 · 학과 선택'),
          ),
          if (!widget.repository.preview)
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('관심 대학 관리')),
                    body: const AspirationsPage(),
                  ),
                ),
              ),
              child: const Text('전체 대학에서 관심 대학 관리'),
            ),
          const SizedBox(height: 16),
          const Text(
            '공식 규칙이 확인된 전형부터 분석을 제공해요. 합격선이나 합격 확률을 대신 만들지 않아요.',
            style: AppTokens.caption,
          ),
        ],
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
    return Scaffold(
      appBar: AppBar(title: const Text('목표 대학 선택')),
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
              for (final c in camps) DropdownMenuItem(value: c, child: Text(c)),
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
          Wrap(
            spacing: 8,
            children: [
              for (final item in <int?>[null, 5, 9])
                ChoiceChip(
                  label: Text(item == null ? '전체 평가체계' : '$item등급제'),
                  selected: scale == item,
                  onSelected: (_) => setState(() => scale = item),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (matches.isEmpty)
            const Text('이 조건의 공식 환산 규칙을 아직 준비하지 못했어요. 다른 조건으로 찾아보세요.'),
          for (final choice in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: admissionCard(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(choice.title, style: AppTokens.cardTitle),
                    Text(choice.unit),
                    Text(
                      '${choice.year}학년도 · ${choice.track} · ${choice.rankScale}등급제',
                      style: AppTokens.secondary,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, choice),
                      child: const Text('이 전형을 목표로 선택'),
                    ),
                  ],
                ),
              ),
            ),
        ],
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('대학별 성적 분석'),
        actions: [
          IconButton(
            onPressed: load,
            tooltip: '환산 새로고침',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.catalog.title, style: AppTokens.sectionTitle),
          Text(
            '${widget.catalog.unit} · ${widget.catalog.track}',
            style: AppTokens.secondary,
          ),
          const SizedBox(height: 20),
          if (loading) const LinearProgressIndicator(),
          if (error != null)
            Text(error!, style: const TextStyle(color: AppTokens.dangerInk)),
          if (!loading && result != null) ...[
            admissionCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    component?['label']?.toString() ?? '교과 환산점수',
                    style: AppTokens.cardTitle,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    component?['value'] == null
                        ? '확인이 필요해요'
                        : '${admissionScore(component!['value'])}점',
                    style: AppTokens.hero,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    component?['value'] == null
                        ? admissionGap(widget.catalog, component)
                        : '입력한 성적과 공식 산식으로 계산한 교과 점수예요.',
                    style: AppTokens.secondary,
                  ),
                  if (actual['score'] == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        '전형 총점·합격 가능성과는 달라요.',
                        style: AppTokens.caption,
                      ),
                    ),
                ],
              ),
              color: AppTokens.primarySoft,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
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
              label: const Text('다음 학기 목표 성적 시뮬레이션'),
            ),
            const SizedBox(height: 24),
            const Text('어떤 과목부터 개선할까요?', style: AppTokens.sectionTitle),
            const SizedBox(height: 8),
            const Text(
              '같은 과목을 한 등급 높였다고 가정한 교과 점수 변화예요. 실제 성적은 바꾸지 않아요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: 12),
            if (improvements.isEmpty)
              const Text('반영 과목과 성적 정보가 충분해지면 개선 방향을 보여드려요.'),
            for (final item in improvements)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: admissionCard(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['subject_name']?.toString() ?? '과목 확인',
                        style: AppTokens.cardTitle,
                      ),
                      Text('${item['from_grade']}등급 → ${item['to_grade']}등급'),
                      Text(
                        item['delta'] == null
                            ? '변화량 확인 필요'
                            : '+${admissionScore(item['delta'])}점',
                        style: AppTokens.sectionTitle,
                      ),
                      if (item['delta'] != null)
                        const Text(
                          '이 전형의 반영 비중을 고려한 변화예요.',
                          style: AppTokens.caption,
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => widget.schoolExams ?? const SchoolExamsPage(),
                ),
              ),
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('우리 학교 기출로 연습하기'),
            ),
            TextButton(
              onPressed: () => route('/study'),
              child: const Text('학습 타이머 시작'),
            ),
            TextButton(
              onPressed: () => route('/wrong-notes'),
              child: const Text('오답노트 복습'),
            ),
            TextButton(
              onPressed: () => route('/lab/csat-mock'),
              child: const Text('수능 LAB 확인'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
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
            ExpansionTile(
              title: const Text('공식 자료와 계산 범위'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.catalog.source['title']?.toString() ??
                            '공식 전형 자료',
                      ),
                      Text(
                        '${widget.catalog.year}학년도 · ${widget.catalog.rankScale}등급제',
                      ),
                      const Text(
                        '입결이 없으면 합격선·확률을 만들지 않아요. 확인되지 않은 요소는 점수에 임의로 채우지 않아요.',
                      ),
                      TextButton(
                        onPressed: () async {
                          final uri = Uri.tryParse(
                            widget.catalog.source['url']?.toString() ?? '',
                          );
                          if (uri != null && uri.scheme == 'https') {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        child: const Text('공식 자료 열기'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

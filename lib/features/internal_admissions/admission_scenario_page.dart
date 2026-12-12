import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../internal_grades/internal_grades.dart';
import '../internal_grades/lab_presentation.dart';
import 'admission_pages.dart'
    show
        admissionCard,
        admissionScore,
        admissionError,
        primaryComponent,
        admissionHeading,
        admissionDetails;
import 'admission_repository.dart';
import 'admission_charts.dart';

/// A hypothesis editor. The only write-capable repository exposed here is the
/// admissions repository; actual academic records are read only.
class AdmissionScenarioPage extends ConsumerStatefulWidget {
  const AdmissionScenarioPage({
    super.key,
    required this.repository,
    required this.grades,
    required this.catalog,
  });
  final AdmissionRepository repository;
  final GradeRepository grades;
  final AdmissionCatalog catalog;
  @override
  ConsumerState<AdmissionScenarioPage> createState() => _ScenarioState();
}

class _CoursePlan {
  _CoursePlan()
    : name = TextEditingController(),
      credits = TextEditingController();
  final TextEditingController name, credits;
  final a = TextEditingController(), b = TextEditingController();
  final extraDistribution = <String, dynamic>{};
  String group = '국어', category = 'general', achievement = 'A';
  int rank = 2;
  Map<String, dynamic> json(int scale) => {
    'subject_name': name.text.trim(),
    'subject_group': group,
    'category': category,
    'scheme': 'rank$scale',
    'credits': credits.text.trim(),
    'rank_grade': rank,
    'achievement': achievement,
    if (extraDistribution.isNotEmpty ||
        a.text.trim().isNotEmpty ||
        b.text.trim().isNotEmpty)
      'achievement_distribution': {
        ...extraDistribution,
        if (a.text.trim().isNotEmpty) 'A': a.text.trim(),
        if (b.text.trim().isNotEmpty) 'B': b.text.trim(),
      },
  };
  void dispose() {
    for (final c in [name, credits, a, b]) {
      c.dispose();
    }
  }
}

class _ScenarioState extends ConsumerState<AdmissionScenarioPage> {
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  final year = TextEditingController();
  final title = TextEditingController(text: '다음 학기 목표');
  AdmissionScenario? saved;
  Map<String, dynamic>? pendingSave, pendingDelete;
  bool baselineChanged = false;
  List<String> preservedImprovements = [];
  bool get editingLocked =>
      busy || pendingSave != null || pendingDelete != null;
  final plans = <_CoursePlan>[];
  final csatGrades = <String, int?>{
    'korean': null,
    'math': null,
    'english': null,
    'social': null,
    'science': null,
    'history': null,
  };
  int grade = 2, semester = 1, generation = 0;
  bool loading = true,
      busy = false,
      expired = false,
      futureEnabled = true,
      csatEnabled = false;
  String? error;
  AdmissionAnalysis? result;
  bool get active =>
      mounted &&
      !expired &&
      (widget.repository.preview ||
          (!ref.read(authStateProvider).isLoading &&
              !ref.read(authStateProvider).hasError &&
              ref.read(authStateProvider).value?.userId ==
                  widget.repository.owner &&
              widget.repository.owner != null));

  @override
  void initState() {
    super.initState();
    futureEnabled = widget.catalog.nextSemesterSupported;
    if (!futureEnabled) title.text = '성적 목표';
    if (!widget.repository.preview) {
      ref.listenManual(authStateProvider, (_, next) {
        if (mounted &&
            (next.hasError ||
                (!next.isLoading &&
                    next.value?.userId != widget.repository.owner))) {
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
    final token = ++generation;
    try {
      final records = await widget.grades.list();
      final stored = await widget.repository.scenarios(widget.catalog.id);
      if (!active || token != generation) return;
      records.sort((a, b) => term(b).compareTo(term(a)));
      if (records.isNotEmpty) {
        final latest = records.first.context;
        final latestGrade = (latest['grade'] as num).toInt();
        final latestSemester = (latest['semester'] as num).toInt();
        grade = latestGrade + (latestSemester == 2 ? 1 : 0);
        semester = latestSemester == 1 ? 2 : 1;
        year.text =
            ((latest['academic_year'] as num).toInt() +
                    (latestSemester == 2 ? 1 : 0))
                .toString();
        if (grade > 3) {
          grade = 3;
          futureEnabled = false;
        }
      } else {
        // No guessed academic year/grade from today's date. User supplies context.
        year.text = '';
        grade = 1;
      }
      if (stored.isNotEmpty) {
        saved = stored.single;
        restore(saved!.payload);
        final current = {for (final row in records) row.id: row.revision};
        baselineChanged =
            current.length != saved!.baselineRevisions.length ||
            saved!.baselineRevisions.any(
              (r) => current[r['id']] != r['revision'],
            );
      }
      if (plans.isEmpty) plans.add(_CoursePlan());
    } catch (e) {
      if (active) error = admissionError(e);
    } finally {
      if (active && token == generation) setState(() => loading = false);
    }
  }

  void restore(Map<String, dynamic> payload) {
    title.text = payload['title'] as String;
    final scenario = payload['scenario'] as Map?;
    preservedImprovements = List<String>.from(
      scenario?['improve_course_ids'] as List? ?? [],
    );
    final future = scenario?['next_semester'] as Map?;
    futureEnabled = future != null;
    if (future != null) {
      final ctx = future['context'] as Map;
      year.text = '${ctx['academic_year']}';
      grade = (ctx['grade'] as num).toInt();
      semester = (ctx['semester'] as num).toInt();
      for (final row in future['courses'] as List) {
        final p = _CoursePlan();
        p.name.text = row['subject_name'] as String;
        p.credits.text = '${row['credits']}';
        p.group = row['subject_group'] as String;
        p.category = row['category'] as String;
        p.rank = (row['rank_grade'] as num).toInt();
        p.achievement = row['achievement'] as String;
        final distribution = row['achievement_distribution'] as Map? ?? {};
        for (final key in ['C', 'D', 'E']) {
          if (distribution.containsKey(key)) {
            p.extraDistribution[key] = distribution[key];
          }
        }
        p.a.text = '${distribution['A'] ?? ''}';
        p.b.text = '${distribution['B'] ?? ''}';
        plans.add(p);
      }
    }
    final csat = payload['csat'] as Map?;
    csatEnabled = csat != null;
    for (final key in csatGrades.keys) {
      csatGrades[key] = ((csat?['areas'] as Map?)?[key] as num?)?.toInt();
    }
  }

  Map<String, dynamic> payload() => {
    'title': title.text.trim(),
    'scenario': futureEnabled || preservedImprovements.isNotEmpty
        ? {
            if (preservedImprovements.isNotEmpty)
              'improve_course_ids': preservedImprovements,
            if (futureEnabled)
              'next_semester': {
                'context': {
                  'academic_year': int.parse(year.text),
                  'grade': grade,
                  'semester': semester,
                },
                'courses': plans
                    .map((p) => p.json(widget.catalog.rankScale))
                    .toList(),
              },
          }
        : null,
    'csat': csatEnabled
        ? {
            'source_kind': 'scenario',
            'areas': {
              for (final e in csatGrades.entries)
                if (e.value != null) e.key: e.value,
            },
          }
        : null,
  };

  bool valid() {
    if (futureEnabled && !widget.catalog.nextSemesterSupported) {
      setState(() => error = '이 전형에서 지원하지 않는 다음 학기 가정을 먼저 빼 주세요.');
      return false;
    }
    if (!form.currentState!.validate()) return false;
    if (!futureEnabled && !csatEnabled && preservedImprovements.isEmpty) {
      setState(() => error = '목표 성적 또는 수능 목표를 입력해 주세요.');
      return false;
    }
    if (csatEnabled && csatGrades.values.every((v) => v == null)) {
      setState(() => error = '수능 목표 등급을 한 영역 이상 입력해 주세요.');
      return false;
    }
    return true;
  }

  Future<void> saveTarget() async {
    if (!active || busy || pendingDelete != null) return;
    if (pendingSave == null) {
      if (!valid()) return;
      pendingSave = admissionSnapshot({
        'id': saved?.id ?? const Uuid().v4(),
        'expected': saved?.revision ?? 0,
        'request': const Uuid().v4(),
        'payload': payload(),
      });
    }
    final command = pendingSave!;
    final token = ++generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final next = await widget.repository.saveScenario(
        id: command['id'] as String,
        expectedRevision: command['expected'] as int,
        requestId: command['request'] as String,
        catalogId: widget.catalog.id,
        payload: Map<String, dynamic>.from(command['payload'] as Map),
      );
      if (!active || token != generation) return;
      setState(() {
        saved = next;
        pendingSave = null;
        baselineChanged = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('목표를 저장했어요.')));
      }
    } catch (e) {
      if (active && token == generation) {
        setState(() => error = admissionError(e));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> deleteTarget() async {
    if (!active || busy || saved == null || pendingSave != null) return;
    if (pendingDelete == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('저장한 목표를 삭제할까요?'),
          content: const Text('목표와 수정 이력이 삭제돼요. 실제 성적은 유지돼요.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('삭제'),
            ),
          ],
        ),
      );
      if (confirmed != true || !active) return;
      pendingDelete = {
        'id': saved!.id,
        'expected': saved!.revision,
        'request': const Uuid().v4(),
      };
    }
    final command = pendingDelete!;
    final token = ++generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.repository.removeScenario(
        id: command['id'] as String,
        expectedRevision: command['expected'] as int,
        requestId: command['request'] as String,
      );
      if (!active || token != generation) return;
      setState(() {
        saved = null;
        pendingDelete = null;
        baselineChanged = false;
      });
    } catch (e) {
      if (active && token == generation) {
        setState(() => error = admissionError(e));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> reloadTarget() async {
    if (!active || busy) return;
    setState(() {
      pendingSave = null;
      pendingDelete = null;
      saved = null;
      result = null;
      error = null;
      loading = true;
      for (final p in plans) {
        p.dispose();
      }
      plans.clear();
    });
    await load();
  }

  int term(GradeCourse c) =>
      (c.context['academic_year'] as num).toInt() * 10 +
      (c.context['semester'] as num).toInt();
  void changed() => setState(() {
    result = null;
    error = null;
    generation++;
  });
  Future<void> calculate() async {
    if (!active || editingLocked || !valid()) return;
    final input = payload();
    final token = ++generation;
    setState(() {
      busy = true;
      error = null;
      result = null;
    });
    try {
      final next = await widget.repository.analyze(
        widget.catalog.id,
        scenario: input['scenario'] as Map<String, dynamic>?,
        csat: input['csat'] as Map<String, dynamic>?,
      );
      if (active && token == generation) {
        setState(() => result = next);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (active && token == generation && scroll.hasClients) {
            scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (active && token == generation) {
        setState(() => error = admissionError(e));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    year.dispose();
    title.dispose();
    for (final p in plans) {
      p.dispose();
    }
    super.dispose();
  }

  Widget choice<T>(
    String label,
    T value,
    List<T> values,
    String Function(T) title,
    void Function(T) onChange,
  ) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final v in values) DropdownMenuItem(value: v, child: Text(title(v))),
    ],
    onChanged: editingLocked
        ? null
        : (v) {
            if (v != null) {
              onChange(v);
              changed();
            }
          },
  );
  Widget responsivePair(Widget first, Widget second) =>
      MediaQuery.textScalerOf(context).scale(14) > 20
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            const SizedBox(height: LabSpace.field),
            second,
          ],
        )
      : Row(
          children: [
            Expanded(child: first),
            const SizedBox(width: LabSpace.field),
            Expanded(child: second),
          ],
        );

  String? positive(String? v) {
    final n = num.tryParse(v ?? '');
    return n == null || !n.isFinite || n <= 0 || n > 30
        ? '0보다 큰 학점을 입력해 주세요.'
        : null;
  }

  String? percent(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = num.tryParse(v);
    return n == null || !n.isFinite || n < 0 || n > 100
        ? '0~100 사이 비율을 입력하세요.'
        : null;
  }

  Widget planCard(int index, _CoursePlan p) => admissionCard(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('목표 과목 ${index + 1}', style: LabText.card)),
            if (plans.length > 1)
              IconButton(
                tooltip: '목표 과목 삭제',
                onPressed: editingLocked
                    ? null
                    : () {
                        setState(() {
                          plans.remove(p);
                          result = null;
                          generation++;
                        });
                        p.dispose();
                      },
                icon: const Icon(Icons.close),
              ),
          ],
        ),
        const SizedBox(height: LabSpace.field),
        TextFormField(
          controller: p.name,
          enabled: !editingLocked,
          decoration: const InputDecoration(
            labelText: '과목명',
            hintText: '예: 수학',
          ),
          textInputAction: TextInputAction.next,
          onChanged: (_) => changed(),
          validator: (v) =>
              v == null || v.trim().isEmpty ? '과목명을 입력해 주세요.' : null,
        ),
        const SizedBox(height: LabSpace.field),
        responsivePair(
          choice(
            '목표 등급',
            p.rank,
            List.generate(widget.catalog.rankScale, (i) => i + 1),
            (v) => '$v등급',
            (v) => p.rank = v,
          ),
          TextFormField(
            controller: p.credits,
            enabled: !editingLocked,
            decoration: const InputDecoration(labelText: '학점'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onChanged: (_) => changed(),
            validator: positive,
          ),
        ),
        const SizedBox(height: LabSpace.field),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(top: LabSpace.field),
          title: const Text('과목 상세', style: AppTokens.cardTitle),
          subtitle: Text(
            '${p.group} · ${{'common': '공통', 'general': '일반선택', 'career': '진로선택', 'convergence': '융합선택', 'physical_education': '체육', 'arts': '예술'}[p.category]} · 성취도 ${p.achievement}',
            style: AppTokens.caption,
          ),
          children: [
            choice(
              '교과',
              p.group,
              [
                '국어',
                '수학',
                '영어',
                '사회',
                '과학',
                '한국사',
                '기타',
                if (![
                  '국어',
                  '수학',
                  '영어',
                  '사회',
                  '과학',
                  '한국사',
                  '기타',
                ].contains(p.group))
                  p.group,
              ],
              (v) => v,
              (v) => p.group = v,
            ),
            const SizedBox(height: LabSpace.field),
            choice(
              '과목 유형',
              p.category,
              [
                'common',
                'general',
                'career',
                'convergence',
                'physical_education',
                'arts',
                if (![
                  'common',
                  'general',
                  'career',
                  'convergence',
                  'physical_education',
                  'arts',
                ].contains(p.category))
                  p.category,
              ],
              (v) =>
                  {
                    'common': '공통',
                    'general': '일반선택',
                    'career': '진로선택',
                    'convergence': '융합선택',
                    'physical_education': '체육',
                    'arts': '예술',
                  }[v] ??
                  v,
              (v) => p.category = v,
            ),
            const SizedBox(height: LabSpace.field),
            choice(
              '목표 성취도',
              p.achievement,
              ['A', 'B', 'C', 'D', 'E'],
              (v) => v,
              (v) => p.achievement = v,
            ),
            const SizedBox(height: LabSpace.field),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: LabSpace.field),
              title: const Text('성취도 분포 가정 (선택)', style: AppTokens.cardTitle),
              children: [
                const Text('모르는 비율은 비워 두세요.', style: AppTokens.secondary),
                const SizedBox(height: LabSpace.field),
                TextFormField(
                  controller: p.a,
                  enabled: !editingLocked,
                  decoration: const InputDecoration(labelText: 'A 비율 (%)'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => changed(),
                  validator: percent,
                ),
                const SizedBox(height: LabSpace.field),
                TextFormField(
                  controller: p.b,
                  enabled: !editingLocked,
                  decoration: const InputDecoration(labelText: 'B 비율 (%)'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => changed(),
                  validator: percent,
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  Widget resultCard(
    Map<String, dynamic>? actual,
    Map<String, dynamic>? forecast,
  ) => admissionCard(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('목표를 이루면', style: LabText.card)),
            IconButton(
              onPressed: () => admissionDetails(context, widget.catalog),
              tooltip: '시뮬레이션 점수 안내',
              icon: const Icon(Icons.info_outline),
            ),
          ],
        ),
        const SizedBox(height: LabSpace.gap),
        Text(
          forecast?['value'] == null
              ? '확인 필요'
              : '${admissionScore(forecast!['value'])}점',
          style: forecast?['value'] == null
              ? LabText.section
              : LabText.score.copyWith(color: AppTokens.primaryInk),
        ),
        const SizedBox(height: LabSpace.gap),
        Text(
          '현재 ${admissionScore(actual?['value'])}점',
          style: AppTokens.secondary,
        ),
        const SizedBox(height: LabSpace.caption),
        const Text('교과 환산점수 · 전형 총점은 아니에요', style: AppTokens.caption),
        if (forecast?['value'] == null) ...[
          const SizedBox(height: LabSpace.gap),
          const Text('반영 기간·과목 유형·성취도를 확인해 주세요.', style: AppTokens.secondary),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final actual = result == null ? null : primaryComponent(result!.actual);
    final forecast = result?.scenario == null
        ? null
        : primaryComponent(result!.scenario!);
    final csat = result?.csat ?? {};
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('성적 시뮬레이션', maxLines: 2, softWrap: true),
        ),
        body: expired
            ? const Center(child: Text('계정이 변경됐어요. 다시 진입해 주세요.'))
            : loading
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: form,
                child: ListView(
                  controller: scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(LabSpace.page),
                  children: [
                    admissionHeading(widget.catalog),
                    const SizedBox(height: LabSpace.section),
                    if (result != null) ...[
                      if (futureEnabled ||
                          preservedImprovements.isNotEmpty) ...[
                        resultCard(actual, forecast),
                        const SizedBox(height: LabSpace.gap),
                        admissionCard(
                          AdmissionComparisonChart(
                            actual: result!.actual,
                            target: result!.scenario ?? {},
                          ),
                        ),
                      ],
                      if (csatEnabled) ...[
                        if (futureEnabled) const SizedBox(height: LabSpace.gap),
                        admissionCard(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('수능 최저 목표', style: LabText.card),
                              const SizedBox(height: LabSpace.gap),
                              Text(switch (csat['status']) {
                                'met' => '목표 등급은 기준을 충족해요',
                                'not_met' => '목표 등급을 조정해 보세요',
                                'not_required' => '이 모집단위는 수능 최저를 적용하지 않아요',
                                _ => '확인할 정보가 더 필요해요',
                              }, style: LabText.section),
                              const SizedBox(height: LabSpace.gap),
                              const Text(
                                '실제 수능 성적이 아닌 가정 결과예요.',
                                style: AppTokens.secondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: LabSpace.section),
                    ],
                    if (saved != null) ...[
                      Text(
                        '저장한 목표 · 수정 ${saved!.revision}',
                        style: LabText.card,
                      ),
                      const SizedBox(height: LabSpace.caption),
                      const Text(
                        '계산할 때는 현재 실제 성적을 함께 반영해요.',
                        style: AppTokens.secondary,
                      ),
                      if (baselineChanged)
                        const Text(
                          '저장 후 실제 성적이 달라졌어요. 다시 계산해 주세요.',
                          style: AppTokens.secondary,
                        ),
                      const SizedBox(height: LabSpace.section),
                    ],
                    TextFormField(
                      controller: title,
                      enabled: !editingLocked,
                      decoration: const InputDecoration(labelText: '목표 이름'),
                      maxLength: 60,
                      onChanged: (_) => changed(),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? '목표 이름을 입력해 주세요.'
                          : null,
                    ),
                    const SizedBox(height: LabSpace.section),
                    Text(
                      widget.catalog.nextSemesterSupported
                          ? '다음 학기 목표를 정해 보세요'
                          : '목표 가정을 확인해 보세요',
                      style: LabText.section,
                    ),
                    const SizedBox(height: LabSpace.caption),
                    const Text(
                      '실제 성적은 유지돼요. 저장한 목표는 다음에도 불러올 수 있어요.',
                      style: AppTokens.secondary,
                    ),
                    const SizedBox(height: LabSpace.gap),
                    if (preservedImprovements.isNotEmpty) ...[
                      Text(
                        '기존 과목 ${preservedImprovements.length}개의 한 등급 개선 가정을 함께 불러왔어요.',
                        style: AppTokens.secondary,
                      ),
                      TextButton(
                        onPressed: editingLocked
                            ? null
                            : () {
                                preservedImprovements = [];
                                changed();
                              },
                        child: const Text('기존 과목 개선 가정 빼기'),
                      ),
                    ],
                    if (!widget.catalog.nextSemesterSupported) ...[
                      const Text(
                        '이 전형은 다음 학기 성적 가정을 지원하지 않아요. 기존 과목의 개선 효과는 입시 분석에서 확인할 수 있어요.',
                        style: AppTokens.secondary,
                      ),
                      if (futureEnabled)
                        TextButton(
                          onPressed: editingLocked
                              ? null
                              : () {
                                  futureEnabled = false;
                                  changed();
                                },
                          child: const Text('저장된 다음 학기 가정 빼기'),
                        ),
                    ],
                    if (widget.catalog.nextSemesterSupported)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          '다음 학기 성적 가정',
                          style: AppTokens.cardTitle,
                        ),
                        value: futureEnabled,
                        onChanged: editingLocked
                            ? null
                            : (v) {
                                futureEnabled = v;
                                changed();
                              },
                      ),
                    if (futureEnabled &&
                        widget.catalog.nextSemesterSupported) ...[
                      const SizedBox(height: LabSpace.field),
                      TextFormField(
                        controller: year,
                        enabled: !editingLocked,
                        decoration: const InputDecoration(labelText: '다음 학년도'),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => changed(),
                        validator: (v) => int.tryParse(v ?? '') == null
                            ? '학년도를 입력해 주세요.'
                            : null,
                      ),
                      const SizedBox(height: LabSpace.field),
                      responsivePair(
                        choice(
                          '학년',
                          grade,
                          [1, 2, 3],
                          (v) => '$v학년',
                          (v) => grade = v,
                        ),
                        choice(
                          '학기',
                          semester,
                          [1, 2],
                          (v) => '$v학기',
                          (v) => semester = v,
                        ),
                      ),
                      const SizedBox(height: LabSpace.section),
                      for (final (index, p) in plans.indexed)
                        Padding(
                          key: ObjectKey(p),
                          padding: const EdgeInsets.only(bottom: LabSpace.gap),
                          child: planCard(index, p),
                        ),
                      OutlinedButton.icon(
                        onPressed: editingLocked || plans.length >= 30
                            ? null
                            : () {
                                plans.add(_CoursePlan());
                                changed();
                              },
                        icon: const Icon(Icons.add),
                        label: const Text('목표 과목 추가'),
                      ),
                    ],
                    const SizedBox(height: LabSpace.section),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('수능 목표 입력', style: AppTokens.cardTitle),
                      subtitle: const Text('목표 등급으로 기준을 확인해요.'),
                      value: csatEnabled,
                      onChanged: editingLocked
                          ? null
                          : (v) {
                              csatEnabled = v;
                              changed();
                            },
                    ),
                    if (csatEnabled) ...[
                      const SizedBox(height: LabSpace.field),
                      for (final e in csatGrades.entries)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: LabSpace.field,
                          ),
                          child: DropdownButtonFormField<int>(
                            initialValue: e.value,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: {
                                'korean': '국어',
                                'math': '수학',
                                'english': '영어',
                                'social': '사회탐구',
                                'science': '과학탐구',
                                'history': '한국사',
                              }[e.key],
                            ),
                            items: [
                              const DropdownMenuItem<int>(
                                value: null,
                                child: Text('미입력'),
                              ),
                              for (var i = 1; i <= 9; i++)
                                DropdownMenuItem(value: i, child: Text('$i등급')),
                            ],
                            onChanged: editingLocked
                                ? null
                                : (v) {
                                    csatGrades[e.key] = v;
                                    changed();
                                  },
                          ),
                        ),
                    ],
                    const SizedBox(height: LabSpace.section),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: LabSpace.gap),
                        child: Text(
                          error!,
                          style: const TextStyle(color: AppTokens.dangerInk),
                        ),
                      ),
                    FilledButton(
                      onPressed: editingLocked
                          ? null
                          : () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              calculate();
                            },
                      child: Text(busy ? '계산하고 있어요' : '시뮬레이션 실행'),
                    ),
                    const SizedBox(height: LabSpace.button),
                    OutlinedButton(
                      onPressed: busy || pendingDelete != null
                          ? null
                          : saveTarget,
                      child: Text(
                        pendingSave == null ? '목표 저장' : '같은 요청으로 저장 재시도',
                      ),
                    ),
                    if (saved != null) ...[
                      const SizedBox(height: LabSpace.button),
                      TextButton(
                        onPressed: busy || pendingSave != null
                            ? null
                            : deleteTarget,
                        child: Text(
                          pendingDelete == null ? '저장한 목표 삭제' : '삭제 재시도',
                        ),
                      ),
                    ],
                    if (error != null &&
                        pendingSave == null &&
                        pendingDelete == null)
                      TextButton(
                        onPressed: busy ? null : reloadTarget,
                        child: const Text('서버에서 다시 불러오기'),
                      ),
                    if (pendingSave != null || pendingDelete != null) ...[
                      const Text(
                        '응답을 확인하지 못했어요. 같은 요청으로 재시도하거나 서버에 저장된 목표를 다시 불러오세요.',
                        style: AppTokens.secondary,
                      ),
                      TextButton(
                        onPressed: busy ? null : reloadTarget,
                        child: const Text('서버에서 다시 불러오기'),
                      ),
                    ],
                    const SizedBox(height: LabSpace.gap),
                  ],
                ),
              ),
      ),
    );
  }
}

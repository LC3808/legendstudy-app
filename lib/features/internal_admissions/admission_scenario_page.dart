import 'package:flutter/material.dart';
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
    if (a.text.trim().isNotEmpty || b.text.trim().isNotEmpty)
      'achievement_distribution': {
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
      plans.add(_CoursePlan());
    } catch (e) {
      if (active) error = admissionError(e);
    } finally {
      if (active && token == generation) setState(() => loading = false);
    }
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
    if (!active || busy || !form.currentState!.validate()) return;
    if (!futureEnabled && !csatEnabled) {
      setState(() => error = '목표 성적 또는 수능 목표를 입력해 주세요.');
      return;
    }
    final token = ++generation;
    setState(() {
      busy = true;
      error = null;
      result = null;
    });
    try {
      final next = await widget.repository.analyze(
        widget.catalog.id,
        scenario: futureEnabled
            ? {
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
        csat: csatEnabled
            ? {
                'source_kind': 'scenario',
                'areas': {
                  for (final e in csatGrades.entries)
                    if (e.value != null) e.key: e.value,
                },
              }
            : null,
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
    onChanged: busy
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
    return n == null || !n.isFinite || n <= 0 || n > 20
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
                onPressed: busy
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
          enabled: !busy,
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
            enabled: !busy,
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
              ['국어', '수학', '영어', '사회', '과학', '한국사', '기타'],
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
              ],
              (v) => {
                'common': '공통',
                'general': '일반선택',
                'career': '진로선택',
                'convergence': '융합선택',
                'physical_education': '체육',
                'arts': '예술',
              }[v]!,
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
                  enabled: !busy,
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
                  enabled: !busy,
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
                      if (futureEnabled) resultCard(actual, forecast),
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
                    Text('다음 학기 목표를 정해 보세요', style: LabText.section),
                    const SizedBox(height: LabSpace.caption),
                    const Text(
                      '실제 성적은 유지돼요. 입력한 가정은 이 화면에서만 사용해요.',
                      style: AppTokens.secondary,
                    ),
                    const SizedBox(height: LabSpace.gap),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '다음 학기 성적 가정',
                        style: AppTokens.cardTitle,
                      ),
                      value: futureEnabled,
                      onChanged: busy
                          ? null
                          : (v) {
                              futureEnabled = v;
                              changed();
                            },
                    ),
                    if (futureEnabled) ...[
                      const SizedBox(height: LabSpace.field),
                      TextFormField(
                        controller: year,
                        enabled: !busy,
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
                        onPressed: busy || plans.length >= 30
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
                      onChanged: busy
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
                            onChanged: busy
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
                      onPressed: busy
                          ? null
                          : () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              calculate();
                            },
                      child: Text(busy ? '계산하고 있어요' : '시뮬레이션 실행'),
                    ),
                    const SizedBox(height: LabSpace.gap),
                  ],
                ),
              ),
      ),
    );
  }
}

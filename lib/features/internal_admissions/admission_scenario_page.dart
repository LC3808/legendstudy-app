import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../internal_grades/internal_grades.dart';
import 'admission_pages.dart'
    show admissionCard, admissionScore, admissionError, primaryComponent;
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
      if (active && token == generation) setState(() => result = next);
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
          children: [first, const SizedBox(height: 12), second],
        )
      : Row(
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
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

  @override
  Widget build(BuildContext context) {
    final actual = result == null ? null : primaryComponent(result!.actual);
    final forecast = result?.scenario == null
        ? null
        : primaryComponent(result!.scenario!);
    final csat = result?.csat ?? {};
    return Scaffold(
      appBar: AppBar(title: const Text('목표 성적 시뮬레이션')),
      body: expired
          ? const Center(child: Text('계정이 변경됐어요. 다시 진입해 주세요.'))
          : loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(widget.catalog.title, style: AppTokens.sectionTitle),
                  Text(widget.catalog.subtitle, style: AppTokens.secondary),
                  const SizedBox(height: 16),
                  const Text(
                    '다음 학기의 목표를 직접 정해 보세요. 실제 성적은 그대로 유지돼요.',
                    style: AppTokens.cardTitle,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '이 화면의 목표는 계산용 가정이며, 화면을 닫으면 초기화돼요.',
                    style: AppTokens.caption,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('다음 학기 성적 가정'),
                    value: futureEnabled,
                    onChanged: busy
                        ? null
                        : (v) {
                            futureEnabled = v;
                            changed();
                          },
                  ),
                  if (futureEnabled) ...[
                    TextFormField(
                      controller: year,
                      enabled: !busy,
                      decoration: const InputDecoration(labelText: '다음 학년도'),
                      keyboardType: TextInputType.number,
                      onChanged: (_) => changed(),
                      validator: (v) => int.tryParse(v ?? '') == null
                          ? '학년도를 입력해 주세요.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: choice(
                            '학년',
                            grade,
                            [1, 2, 3],
                            (v) => '$v학년',
                            (v) => grade = v,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: choice(
                            '학기',
                            semester,
                            [1, 2],
                            (v) => '$v학기',
                            (v) => semester = v,
                          ),
                        ),
                      ],
                    ),
                    for (final (index, p) in plans.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: admissionCard(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '목표 과목 ${index + 1}',
                                      style: AppTokens.cardTitle,
                                    ),
                                  ),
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
                              TextFormField(
                                controller: p.name,
                                enabled: !busy,
                                decoration: const InputDecoration(
                                  labelText: '과목명',
                                ),
                                onChanged: (_) => changed(),
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? '과목명을 입력해 주세요.'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              choice(
                                '교과',
                                p.group,
                                ['국어', '수학', '영어', '사회', '과학', '한국사', '기타'],
                                (v) => v,
                                (v) => p.group = v,
                              ),
                              const SizedBox(height: 12),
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
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: p.credits,
                                enabled: !busy,
                                decoration: const InputDecoration(
                                  labelText: '학점',
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => changed(),
                                validator: positive,
                              ),
                              const SizedBox(height: 12),
                              responsivePair(
                                choice(
                                  '목표 등급',
                                  p.rank,
                                  List.generate(
                                    widget.catalog.rankScale,
                                    (i) => i + 1,
                                  ),
                                  (v) => '$v등급',
                                  (v) => p.rank = v,
                                ),
                                choice(
                                  '목표 성취도',
                                  p.achievement,
                                  ['A', 'B', 'C', 'D', 'E'],
                                  (v) => v,
                                  (v) => p.achievement = v,
                                ),
                              ),
                              ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                title: const Text('성취도 분포 가정 (선택)'),
                                children: [
                                  const Text(
                                    '대학 산식에 필요한 경우에만 입력하세요. 모르는 비율은 비워 두세요.',
                                  ),
                                  TextFormField(
                                    controller: p.a,
                                    enabled: !busy,
                                    decoration: const InputDecoration(
                                      labelText: 'A 비율 (%)',
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    onChanged: (_) => changed(),
                                    validator: percent,
                                  ),
                                  TextFormField(
                                    controller: p.b,
                                    enabled: !busy,
                                    decoration: const InputDecoration(
                                      labelText: 'B 비율 (%)',
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    onChanged: (_) => changed(),
                                    validator: percent,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    TextButton.icon(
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
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('수능 최저 목표 확인'),
                    subtitle: const Text('실제 수능 결과가 아닌 목표 등급으로 확인해요.'),
                    value: csatEnabled,
                    onChanged: busy
                        ? null
                        : (v) {
                            csatEnabled = v;
                            changed();
                          },
                  ),
                  if (csatEnabled) ...[
                    for (final e in csatGrades.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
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
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        error!,
                        style: const TextStyle(color: AppTokens.danger),
                      ),
                    ),
                  FilledButton(
                    onPressed: busy ? null : calculate,
                    child: Text(busy ? '계산하고 있어요' : '시뮬레이션 실행'),
                  ),
                  if (result != null) ...[
                    const SizedBox(height: 24),
                    admissionCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('시뮬레이션 결과', style: AppTokens.sectionTitle),
                          const SizedBox(height: 12),
                          Text(
                            forecast?['value'] == null
                                ? '추가 확인이 필요해요'
                                : '${admissionScore(forecast!['value'])}점',
                            style: AppTokens.hero,
                          ),
                          if (forecast?['value'] != null)
                            Text(
                              forecast?['label']?.toString() ?? '공식 교과 환산점수',
                            ),
                          Text(
                            '현재 ${admissionScore(actual?['value'])}점',
                            style: AppTokens.secondary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            forecast?['value'] == null
                                ? '반영 기간·과목 유형·성취도와 분포를 확인해 주세요.'
                                : '미래 성적을 가정한 결과예요. 합격선이나 합격 확률이 아니에요.',
                            style: AppTokens.caption,
                          ),
                        ],
                      ),
                      color: AppTokens.primarySoft,
                    ),
                    if (csatEnabled) ...[
                      const SizedBox(height: 16),
                      admissionCard(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '수능 최저 목표',
                              style: AppTokens.sectionTitle,
                            ),
                            Text(switch (csat['status']) {
                              'met' => '입력한 목표는 기준을 충족해요',
                              'not_met' => '목표 등급을 조금 더 높여 보세요',
                              _ => '기준을 확인할 정보가 더 필요해요',
                            }, style: AppTokens.cardTitle),
                            if (csat['summary'] is String)
                              Text(csat['summary'] as String),
                            const Text(
                              '지원 자격·탐구 조합과 최종 모집요강도 함께 확인하세요.',
                              style: AppTokens.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';

import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../school/presentation/school_search_picker.dart';
import 'internal_grades.dart';
import 'lab_presentation.dart';
import 'grade_pages.dart' show gradeSaveError;

/// Shared-context, multi-course form adapted from Claude c211e9a0 GradeEditPage.
/// Reuses the existing GradeRepository/GradeSaveInput; these are view drafts only.
class GradeBatchPage extends ConsumerStatefulWidget {
  const GradeBatchPage({
    super.key,
    required this.repository,
    this.initialRows,
    this.initialContext,
  });
  final GradeRepository repository;
  final List<Map<String, dynamic>>? initialRows;
  final Map<String, dynamic>? initialContext;
  @override
  ConsumerState<GradeBatchPage> createState() => _GradeBatchState();
}

class _CourseInput {
  _CourseInput({
    String? id,
    this.expectedRevision = 0,
    Map<String, dynamic>? values,
    String scheme = 'rank5',
  }) : id = id ?? const Uuid().v4(),
       values = Map<String, dynamic>.from(values ?? {}) {
    this.values.putIfAbsent('scheme', () => scheme);
    for (final key in textKeys) {
      Object? value = this.values[key];
      if (key.startsWith('distribution_')) {
        value =
            (this.values['achievement_distribution'] as Map?)?[key.substring(
              13,
            )];
      }
      fields[key] = TextEditingController(text: value?.toString() ?? '');
    }
  }
  final String id;
  final int expectedRevision;
  final Map<String, dynamic> values;
  final fields = <String, TextEditingController>{};
  final focus = FocusNode();
  bool detailed = false;
  String? weightSelection;
  String weightKey(String curriculum) =>
      weightSelection ??
      (fields['units']!.text.isNotEmpty
          ? 'units'
          : fields['credits']!.text.isNotEmpty
          ? 'credits'
          : curriculum == '2015'
          ? 'units'
          : 'credits');
  static const textKeys = [
    'subject_name',
    'credits',
    'units',
    'rank_grade',
    'achievement',
    'raw_score',
    'maximum_score',
    'mean',
    'stddev',
    'enrollment_count',
    'earned_credits',
    'distribution_A',
    'distribution_B',
    'distribution_C',
    'distribution_D',
    'distribution_E',
  ];
  String get scheme => values['scheme'] as String;
  Map<String, dynamic> serialize() {
    final result = Map<String, dynamic>.from(values);
    for (final key in textKeys.where((k) => !k.startsWith('distribution_'))) {
      final text = fields[key]!.text.trim();
      if (['subject_name', 'achievement'].contains(key)) {
        result[key] = text.isEmpty ? null : text;
      } else {
        final value = text.isEmpty ? null : num.tryParse(text);
        if (text.isNotEmpty && (value == null || !value.isFinite)) {
          throw const FormatException('NUMERIC_RANGE');
        }
        result[key] = value;
      }
    }
    final distribution = <String, num>{};
    for (final letter in ['A', 'B', 'C', 'D', 'E']) {
      final text = fields['distribution_$letter']!.text.trim();
      if (text.isEmpty) continue;
      final value = num.tryParse(text);
      if (value == null || !value.isFinite) {
        throw const FormatException('DISTRIBUTION');
      }
      distribution[letter] = value;
    }
    result['achievement_distribution'] = distribution.isEmpty
        ? null
        : distribution;
    result.putIfAbsent('category', () => 'general');
    result.putIfAbsent('subject_group', () => '기타');
    return result;
  }

  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    focus.dispose();
  }
}

class _GradeBatchState extends ConsumerState<GradeBatchPage> {
  final form = GlobalKey<FormState>();
  final contextFields = <String, TextEditingController>{};
  final rows = <_CourseInput>[];
  List<GradeCourse> recent = [];
  String? office, school, error, draftError;
  String defaultScheme = 'rank5';
  bool choosingDraft = false;
  bool loading = true,
      saving = false,
      locked = false,
      contextExpanded = true,
      dirty = false;
  int draftRevision = 0, generation = 0;
  String batchRequest = const Uuid().v4(), draftRequest = const Uuid().v4();
  Timer? debounce;
  Future<void>? draftOperation;
  ({
    int expected,
    String request,
    Map<String, dynamic> payload,
    int generation,
  })?
  pendingDraft;
  ({String request, List<GradeSaveInput> items})? pendingBatch;
  bool get editingLocked => saving || pendingBatch != null;
  String? lastSavedAt;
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
    for (final key in [
      'entry_year',
      'academic_year',
      'grade',
      'semester',
      'curriculum',
    ]) {
      contextFields[key] = TextEditingController();
    }
    load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    for (final field in contextFields.values) {
      field.dispose();
    }
    for (final row in rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      final list = await widget.repository.list();
      final draft = await widget.repository.getDraft();
      if (!mounted || !active) return;
      recent = list
        ..sort(
          (a, b) => '${b.context['academic_year']}:${b.context['semester']}'
              .compareTo(
                '${a.context['academic_year']}:${a.context['semester']}',
              ),
        );
      draftRevision = draft.revision;
      Map<String, dynamic>? payload = draft.payload;
      if (payload != null &&
          (payload['rows'] as List).isNotEmpty &&
          (payload['rows'] as List).every(
            (raw) =>
                raw['expected_revision'] == 0 &&
                recent.any((saved) => saved.id == raw['id']),
          )) {
        try {
          final removed = await widget.repository.removeDraft(
            expectedRevision: draftRevision,
            requestId: const Uuid().v4(),
          );
          draftRevision = removed.revision;
        } catch (_) {
          /* Known saved row IDs cannot be duplicated. */
        }
        if (!mounted || !active) return;
        payload = null;
        lastSavedAt = '이전 입력의 저장을 확인했어요.';
      }
      if (payload != null && widget.initialRows != null) {
        setState(() => choosingDraft = true);
        final replace = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (c) => AlertDialog(
            title: const Text('작성 중인 성적이 있어요'),
            content: const Text('이번 인식 결과를 입력하려면 이전 임시저장을 교체해야 해요.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('기존 작성 계속'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: const Text('이번 결과 사용'),
              ),
            ],
          ),
        );
        if (!active) return;
        choosingDraft = false;
        if (replace == true) payload = null;
      }
      final shared = payload == null
          ? (widget.initialContext ??
                (recent.isEmpty ? <String, dynamic>{} : recent.first.context))
          : Map<String, dynamic>.from(payload['context'] as Map);
      for (final entry in contextFields.entries) {
        entry.value.text = shared[entry.key]?.toString() ?? '';
      }
      office = shared['school_office'] as String?;
      school = shared['school_code'] as String?;
      defaultScheme = shared['curriculum'] == '2015' ? 'rank9' : 'rank5';
      contextExpanded =
          office == null ||
          school == null ||
          contextFields.values.any((f) => f.text.isEmpty);
      if (payload != null) {
        for (final raw in payload['rows'] as List) {
          final row = Map<String, dynamic>.from(raw as Map);
          rows.add(
            _CourseInput(
              id: row['id'] as String,
              expectedRevision: (row['expected_revision'] as num).toInt(),
              values: Map<String, dynamic>.from(row['values'] as Map),
              scheme: defaultScheme,
            ),
          );
        }
        lastSavedAt = '임시저장을 불러왔어요';
      } else {
        for (final values in widget.initialRows ?? <Map<String, dynamic>>[]) {
          rows.add(_CourseInput(values: values, scheme: defaultScheme));
        }
      }
      if (rows.isEmpty) rows.add(_CourseInput(scheme: defaultScheme));
      setState(() => loading = false);
      if (payload == null && widget.initialRows?.isNotEmpty == true) changed();
    } catch (_) {
      if (active) {
        setState(() {
          loading = false;
          error = '입력 정보를 불러오지 못했어요. 다시 시도해 주세요.';
        });
      }
    }
  }

  Map<String, dynamic> academicContext() {
    for (final entry in contextFields.entries) {
      if (entry.key != 'curriculum' &&
          entry.value.text.trim().isNotEmpty &&
          int.tryParse(entry.value.text.trim()) == null) {
        throw const FormatException('ACADEMIC_CONTEXT');
      }
    }
    return {
      for (final entry in contextFields.entries)
        if (entry.value.text.trim().isNotEmpty)
          entry.key: entry.key == 'curriculum'
              ? entry.value.text.trim()
              : int.tryParse(entry.value.text.trim()),
      if (office != null) 'school_office': office,
      if (school != null) 'school_code': school,
    };
  }

  Map<String, dynamic> payload() => {
    'version': 1,
    'context': academicContext(),
    'rows': [
      for (final row in rows)
        {
          'id': row.id,
          'expected_revision': row.expectedRevision,
          'values': row.serialize(),
        },
    ],
  };
  void changed() {
    if (loading || editingLocked || !active) return;
    generation++;
    batchRequest = const Uuid().v4();
    draftRequest = const Uuid().v4();
    setState(() {
      dirty = true;
      draftError = null;
    });
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 700), persistDraft);
  }

  Future<void> persistDraft() async {
    if (!active || !dirty || saving) return;
    if (draftOperation != null) {
      await draftOperation;
      if (active && dirty && !saving) await persistDraft();
      return;
    }
    final done = Completer<void>();
    draftOperation = done.future;
    var applied = false;
    try {
      pendingDraft ??= (
        expected: draftRevision,
        request: draftRequest,
        payload: Map<String, dynamic>.from(
          jsonDecode(jsonEncode(payload())) as Map,
        ),
        generation: generation,
      );
      final command = pendingDraft!;
      final saved = await widget.repository.saveDraft(
        expectedRevision: command.expected,
        requestId: command.request,
        payload: command.payload,
      );
      if (!active) return;
      setState(() {
        draftRevision = saved.revision;
        pendingDraft = null;
        dirty = command.generation != generation;
        lastSavedAt = '임시저장됨';
        draftError = null;
      });
      applied = true;
    } catch (failure) {
      // A known validation/CAS rejection did not commit. Unknown transport loss
      // retains the exact command until its receipt is recovered.
      if (failure is FormatException ||
          failure is StateError ||
          failure is PostgrestException) {
        pendingDraft = null;
      }
      if (active) {
        setState(() => draftError = '임시저장하지 못했어요. 작성 내용은 이 화면에 남아 있어요.');
      }
    } finally {
      draftOperation = null;
      done.complete();
    }
    if (applied && active && dirty && !saving) await persistDraft();
  }

  Future<void> saveAll() async {
    if (!active ||
        saving ||
        (pendingBatch == null && !form.currentState!.validate())) {
      return;
    }
    if (office == null || school == null) {
      setState(() {
        error = '학교를 선택해 주세요.';
        contextExpanded = true;
      });
      return;
    }
    debounce?.cancel();
    if (draftOperation != null) await draftOperation;
    if (!active) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      for (final row in rows) {
        if (row.scheme == 'achievement' &&
            row.values['course_profile'] == null) {
          throw const FormatException('COURSE_PROFILE');
        }
      }
      final shared = academicContext();
      final items = [
        for (final row in rows)
          GradeSaveInput(
            id: row.id,
            expectedRevision: row.expectedRevision,
            context: shared,
            values: row.serialize(),
          ),
      ];
      pendingBatch ??= (request: batchRequest, items: items);
      await widget.repository.saveBatch(
        requestId: pendingBatch!.request,
        items: pendingBatch!.items,
      );
      if (mounted && active) {
        UsageActions.recordLab(
          context,
          AnalyticsEvents.gradeBatchSave,
          localKey: pendingBatch!.request,
        );
      }
      pendingBatch = null;
      if (!active) return;
      try {
        await widget.repository.removeDraft(
          expectedRevision: draftRevision,
          requestId: const Uuid().v4(),
        );
      } catch (_) {
        /* Saved grades remain successful; a stale draft cannot duplicate the same row IDs. */
      }
      if (mounted && active) {
        setState(() => dirty = false);
        Navigator.pop(context, true);
      }
    } catch (failure) {
      final definite =
          failure is FormatException ||
          failure is StateError ||
          failure is PostgrestException;
      if (definite) pendingBatch = null;
      if (active) {
        setState(() {
          error = definite
              ? gradeSaveError(failure)
              : '저장 응답을 확인하지 못했어요. 입력은 보존했어요. 같은 요청을 다시 확인해 주세요.';
          if (failure.toString().contains('ACADEMIC_CONTEXT')) {
            contextExpanded = true;
          }
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void importPrevious() {
    final terms = <String, List<GradeCourse>>{};
    for (final row in recent.where(
      (r) => r.context['curriculum'] == contextFields['curriculum']!.text,
    )) {
      terms
          .putIfAbsent(
            '${row.context['academic_year']}학년도 ${row.context['grade']}학년 ${row.context['semester']}학기',
            () => [],
          )
          .add(row);
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('과목명 불러오기'),
              subtitle: Text('성적과 학점은 복사하지 않아요.'),
            ),
            for (final term in terms.entries)
              ListTile(
                title: Text(term.key),
                subtitle: Text('${term.value.length}과목'),
                onTap: () {
                  if (!active) return;
                  setState(() {
                    if (rows.length == 1 &&
                        rows.first.fields['subject_name']!.text.isEmpty) {
                      rows.removeAt(0).dispose();
                    }
                    for (final row in term.value) {
                      if (rows.length >= 100) break;
                      rows.add(
                        _CourseInput(
                          scheme: defaultScheme,
                          values: {
                            'subject_name': row.values['subject_name'],
                            'subject_group': row.values['subject_group'],
                            'category': row.values['category'],
                            'scheme': row.values['scheme'],
                            if (row.values['course_profile'] != null)
                              'course_profile': row.values['course_profile'],
                          },
                        ),
                      );
                    }
                  });
                  changed();
                  Navigator.pop(c);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget contextInput(String key, String label) => Padding(
    padding: const EdgeInsets.only(bottom: LabSpace.field),
    child: TextFormField(
      key: ValueKey('batch-$key'),
      controller: contextFields[key],
      enabled: !editingLocked,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
      validator: (v) => int.tryParse(v ?? '') == null ? '입력해 주세요.' : null,
      onChanged: (v) {
        if (key == 'entry_year') {
          final year = int.tryParse(v);
          if (year != null && v.length == 4) {
            contextFields['curriculum']!.text = year >= 2025 ? '2022' : '2015';
            defaultScheme = year >= 2025 ? 'rank5' : 'rank9';
            for (final row in rows) {
              if (row.fields['rank_grade']!.text.isEmpty &&
                  ['rank5', 'rank9'].contains(row.scheme)) {
                row.values['scheme'] = defaultScheme;
              }
            }
          }
        }
        changed();
      },
    ),
  );
  Widget dropdown(
    String label,
    String? selected,
    Map<String, String> choices,
    ValueChanged<String?> change, {
    String? key,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: LabSpace.field),
    child: DropdownButtonFormField<String>(
      key: ValueKey(key ?? '$label-$selected'),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      validator: (value) =>
          label == '성취도 범위' && value == null ? '성적표의 범위를 선택해 주세요.' : null,
      items: [
        for (final e in choices.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: editingLocked ? null : change,
    ),
  );
  Widget numberField(_CourseInput row, String key, String label) => Padding(
    padding: const EdgeInsets.only(bottom: LabSpace.field),
    child: TextFormField(
      key: ValueKey('${row.id}-$key'),
      controller: row.fields[key],
      enabled: !editingLocked,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      scrollPadding: const EdgeInsets.only(bottom: 120),
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => changed(),
      validator: (v) => (v ?? '').isNotEmpty && num.tryParse(v!) == null
          ? '숫자를 확인해 주세요.'
          : null,
    ),
  );
  Widget courseCard(_CourseInput row, int index) {
    final scheme = row.scheme;
    final weightKey = row.weightKey(contextFields['curriculum']!.text);
    final isRank = ['rank5', 'rank9'].contains(scheme);
    final group = row.values['subject_group'] as String? ?? '기타';
    final options = recent
        .map((r) => r.values['subject_name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toSet();
    return Card(
      margin: const EdgeInsets.only(bottom: LabSpace.gap),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(LabSpace.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('과목 ${index + 1}', style: AppTokens.cardTitle),
                ),
                IconButton(
                  tooltip: '과목 행 삭제',
                  onPressed: editingLocked || rows.length == 1
                      ? null
                      : () {
                          setState(() => rows.remove(row));
                          row.dispose();
                          changed();
                        },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            RawAutocomplete<String>(
              textEditingController: row.fields['subject_name'],
              focusNode: row.focus,
              optionsBuilder: (text) =>
                  options.where((name) => name.contains(text.text)),
              onSelected: (value) {
                row.fields['subject_name']!.text = value;
                changed();
              },
              fieldViewBuilder: (context, controller, focus, submit) =>
                  TextFormField(
                    key: ValueKey('batch-subject-$index'),
                    controller: controller,
                    focusNode: focus,
                    enabled: !editingLocked,
                    decoration: const InputDecoration(
                      labelText: '과목명',
                      hintText: '예: 국어',
                    ),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? '과목명을 입력해 주세요.' : null,
                    onChanged: (_) => changed(),
                  ),
              optionsViewBuilder: (context, select, items) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 3,
                  child: SizedBox(
                    width: 260,
                    height: 140,
                    child: ListView(
                      children: [
                        for (final name in items)
                          ListTile(
                            title: Text(name),
                            onTap: () => select(name),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final fields = <Widget>[
                  if (isRank)
                    dropdown(
                      '등급',
                      row.fields['rank_grade']!.text.isEmpty
                          ? null
                          : row.fields['rank_grade']!.text,
                      {
                        '': '미입력',
                        for (var n = 1; n <= (scheme == 'rank5' ? 5 : 9); n++)
                          '$n': '$n등급',
                      },
                      (v) {
                        row.fields['rank_grade']!.text = v ?? '';
                        changed();
                      },
                      key:
                          'batch-rank-$index-${row.fields['rank_grade']!.text}',
                    ),
                  if (scheme == 'achievement')
                    dropdown(
                      '성취도',
                      row.fields['achievement']!.text.isEmpty
                          ? null
                          : row.fields['achievement']!.text,
                      {
                        '': '미입력',
                        for (final grade
                            in row.values['course_profile'] == 'achievement_ac'
                                ? ['A', 'B', 'C']
                                : ['A', 'B', 'C', 'D', 'E'])
                          grade: grade,
                      },
                      (v) {
                        row.fields['achievement']!.text = v ?? '';
                        changed();
                      },
                    ),
                  if (scheme == 'pass')
                    dropdown(
                      '이수 표시',
                      row.values['completion_mark'] as String?,
                      const {'': '미입력', 'P': 'P · 이수'},
                      (v) {
                        row.values['completion_mark'] = v == '' ? null : v;
                        changed();
                      },
                    ),
                  numberField(
                    row,
                    weightKey,
                    weightKey == 'units' ? '이수단위' : '학점',
                  ),
                ];
                final sideBySide =
                    isRank &&
                    constraints.maxWidth >= 260 &&
                    MediaQuery.textScalerOf(context).scale(16) < 24;
                if (sideBySide) {
                  return Row(
                    key: ValueKey('batch-grade-weight-row-$index'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: fields.first),
                      const SizedBox(width: 12),
                      Expanded(child: fields.last),
                    ],
                  );
                }
                return Column(
                  key: ValueKey('batch-grade-weight-stack-$index'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: fields,
                );
              },
            ),
            ExpansionTile(
              key: PageStorageKey('details-${row.id}'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 16),
              title: const Text('교과 · 상세 항목'),
              onExpansionChanged: (v) => row.detailed = v,
              children: [
                dropdown(
                  '교과',
                  group,
                  {
                    for (final g in {'국어', '수학', '영어', '사회', '과학', '기타', group})
                      g: g,
                  },
                  (v) {
                    row.values['subject_group'] = v;
                    changed();
                  },
                ),
                dropdown(
                  '학점 / 이수단위',
                  weightKey,
                  const {'credits': '학점', 'units': '이수단위'},
                  (v) {
                    row.weightSelection = v;
                    changed();
                  },
                ),
                if (row.fields['credits']!.text.isNotEmpty &&
                    row.fields['units']!.text.isNotEmpty) ...[
                  const Text('두 값이 함께 입력되어 있어요. 성적표에 없는 항목을 비워 주세요.'),
                  numberField(
                    row,
                    weightKey == 'credits' ? 'units' : 'credits',
                    weightKey == 'credits' ? '이수단위' : '학점',
                  ),
                ],
                dropdown(
                  '과목 구분',
                  row.values['category'] as String? ?? 'general',
                  const {
                    'general': '공통·일반',
                    'career': '진로선택',
                    'convergence': '융합선택',
                  },
                  (v) {
                    row.values['category'] = v;
                    changed();
                  },
                ),
                dropdown(
                  '이수 상태',
                  row.values['completion_status'] as String? ?? 'unknown',
                  const {
                    'unknown': '확인 필요',
                    'completed': '이수',
                    'not_taken': '미수강',
                    'not_completed': '미이수',
                  },
                  (v) {
                    row.values['completion_status'] = v;
                    changed();
                  },
                ),
                if ([
                  'not_taken',
                  'not_completed',
                ].contains(row.values['completion_status']))
                  TextButton(
                    onPressed: editingLocked
                        ? null
                        : () {
                            for (final entry in row.fields.entries.where(
                              (e) => e.key != 'subject_name',
                            )) {
                              entry.value.clear();
                            }
                            row.values['completion_mark'] = null;
                            changed();
                          },
                    child: const Text('미기재 성적 항목 비우기'),
                  ),
                numberField(row, 'earned_credits', '취득 학점 (선택)'),
                dropdown(
                  '평가 방식',
                  scheme,
                  const {
                    'rank5': '5등급제',
                    'rank9': '9등급제',
                    'achievement': '성취도',
                    'pass': '이수 여부(P)',
                    'ungraded': '등급 미기재',
                  },
                  (v) {
                    row.values['scheme'] = v;
                    row.fields['rank_grade']!.clear();
                    row.fields['achievement']!.clear();
                    row.values['course_profile'] = v == 'achievement'
                        ? null
                        : v == 'pass'
                        ? 'liberal_arts'
                        : v == 'ungraded'
                        ? 'outside_school'
                        : 'standard';
                    if (v == 'ungraded') {
                      row.values['recording_context'] = {'delivery': 'outside'};
                    }
                    changed();
                  },
                ),
                if (scheme == 'achievement')
                  dropdown(
                    '성취도 범위',
                    row.values['course_profile'] as String?,
                    const {'achievement_ac': 'A~C', 'achievement_ae': 'A~E'},
                    (v) {
                      row.values['course_profile'] = v;
                      changed();
                    },
                  ),
                if (isRank ||
                    row.values['course_profile'] == 'achievement_ae') ...[
                  numberField(row, 'raw_score', '원점수'),
                  numberField(row, 'maximum_score', '만점'),
                  numberField(row, 'mean', '과목 평균'),
                  if (contextFields['curriculum']!.text == '2015' && isRank)
                    numberField(row, 'stddev', '표준편차'),
                  numberField(row, 'enrollment_count', '수강자 수'),
                  for (final letter in ['A', 'B', 'C', 'D', 'E'])
                    numberField(
                      row,
                      'distribution_$letter',
                      '성취도 $letter 비율 (%)',
                    ),
                ],
                if (row.values['course_profile'] == 'achievement_ae' &&
                    contextFields['curriculum']!.text == '2022')
                  TextFormField(
                    initialValue:
                        (row.values['recording_context']
                                as Map?)?['exception_evidence']
                            ?.toString(),
                    enabled: !editingLocked,
                    decoration: const InputDecoration(
                      labelText: '학교에서 확인한 예외 기재 근거',
                    ),
                    onChanged: (v) {
                      row.values['recording_context'] = {
                        ...?row.values['recording_context'] as Map?,
                        'exception_evidence': v,
                      };
                      changed();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> leave(bool didPop) async {
    if (didPop || editingLocked || !active) return;
    debounce?.cancel();
    await persistDraft();
    if (!mounted || !active) return;
    if (dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('작성 내용을 저장하지 못했어요'),
          content: const Text('이 화면을 나가면 마지막 변경 내용을 잃을 수 있어요.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('계속 작성'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('나가기'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    setState(() => dirty = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository is SupabaseGradeRepository) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (auth.hasError || auth.value?.userId != widget.repository.owner) {
        locked = true;
        debounce?.cancel();
      }
    }
    if (locked) {
      return const Scaffold(
        body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')),
      );
    }
    return LabPageTheme(
      child: PopScope<bool>(
        canPop: !editingLocked && !dirty,
        onPopInvokedWithResult: (didPop, result) => leave(didPop),
        child: Scaffold(
          appBar: AppBar(title: const Text('성적 등록')),
          body: loading
              ? choosingDraft
                    ? const Center(child: Text('작성 기록을 확인하고 있어요.'))
                    : const Center(child: CircularProgressIndicator())
              : Form(
                  key: form,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(AppTokens.pagePadding),
                    children: [
                      Text('이번 학기 성적', style: LabText.title),
                      const SizedBox(height: 8),
                      const Text(
                        '과목과 등급을 입력해 주세요.',
                        style: AppTokens.secondary,
                      ),
                      const SizedBox(height: 32),
                      Card(
                        margin: const EdgeInsets.only(bottom: LabSpace.section),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusLg,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(LabSpace.card),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      contextExpanded
                                          ? '학기 정보'
                                          : '${contextFields['academic_year']!.text}학년도 · ${contextFields['grade']!.text}학년 ${contextFields['semester']!.text}학기',
                                      style: AppTokens.cardTitle,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: editingLocked
                                        ? null
                                        : () => setState(
                                            () => contextExpanded =
                                                !contextExpanded,
                                          ),
                                    child: Text(contextExpanded ? '접기' : '변경'),
                                  ),
                                ],
                              ),
                              if (contextExpanded) ...[
                                contextInput('entry_year', '입학 연도'),
                                contextInput('academic_year', '학년도'),
                                for (final k in ['grade', 'semester'])
                                  dropdown(
                                    k == 'grade' ? '학년' : '학기',
                                    contextFields[k]!.text.isEmpty
                                        ? null
                                        : contextFields[k]!.text,
                                    {
                                      for (
                                        var n = 1;
                                        n <= (k == 'grade' ? 3 : 2);
                                        n++
                                      )
                                        '$n': '$n${k == 'grade' ? '학년' : '학기'}',
                                    },
                                    (v) {
                                      contextFields[k]!.text = v ?? '';
                                      changed();
                                    },
                                    key: 'batch-$k',
                                  ),
                                if (school != null)
                                  const Text('이전 기록의 학교가 선택되어 있어요.'),
                                SchoolSearchPicker(
                                  enabled: !editingLocked,
                                  onChanged: (value) {
                                    if (!active) return;
                                    office = value?.officeCode;
                                    school = value?.schoolCode;
                                    changed();
                                  },
                                ),
                                ExpansionTile(
                                  title: const Text('교육과정 확인 · 예외 변경'),
                                  children: [
                                    dropdown(
                                      '교육과정',
                                      contextFields['curriculum']!.text.isEmpty
                                          ? null
                                          : contextFields['curriculum']!.text,
                                      const {
                                        '2022': '2022 교육과정 · 5등급',
                                        '2015': '2015 교육과정 · 9등급',
                                      },
                                      (v) {
                                        contextFields['curriculum']!.text = v!;
                                        defaultScheme = v == '2015'
                                            ? 'rank9'
                                            : 'rank5';
                                        changed();
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (recent.isNotEmpty)
                        TextButton.icon(
                          onPressed: editingLocked ? null : importPrevious,
                          icon: const Icon(Icons.history),
                          label: const Text('이전 학기 과목명 불러오기'),
                        ),
                      const SizedBox(height: 16),
                      for (var index = 0; index < rows.length; index++)
                        courseCard(rows[index], index),
                      OutlinedButton.icon(
                        onPressed: editingLocked || rows.length >= 100
                            ? null
                            : () {
                                setState(
                                  () => rows.add(
                                    _CourseInput(scheme: defaultScheme),
                                  ),
                                );
                                changed();
                              },
                        icon: const Icon(Icons.add),
                        label: const Text('과목 추가'),
                      ),
                      const SizedBox(height: 16),
                      if (rows.isEmpty && error != null)
                        TextButton(
                          onPressed: load,
                          child: const Text('다시 불러오기'),
                        ),
                      if (error != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            error!,
                            style: const TextStyle(color: AppTokens.dangerInk),
                          ),
                        ),
                      if (draftError != null)
                        TextButton(
                          onPressed: saving ? null : persistDraft,
                          child: Text('$draftError 다시 시도'),
                        )
                      else
                        Text(
                          dirty
                              ? '작성 중 · 잠시 후 임시저장'
                              : lastSavedAt ?? '작성한 내용은 임시저장돼요.',
                          style: AppTokens.caption,
                        ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: saving || rows.isEmpty ? null : saveAll,
                        child: Text(
                          saving
                              ? '저장 중…'
                              : pendingBatch != null
                              ? '저장 결과 다시 확인'
                              : '${rows.length}과목 저장하고 분석 보기',
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

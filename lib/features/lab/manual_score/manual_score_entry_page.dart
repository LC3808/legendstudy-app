import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../exams/domain/exam_name.dart';
import '../../study/scoring/scoring_models.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../study/study_providers.dart';
import '../../study/scoring/scoring_repository.dart';
import '../../study/scoring/scoring_display_title.dart';
import 'manual_score_controller.dart';
import 'manual_score_models.dart';

String manualTitle(ScoringPaper p) {
  if (p.examType == 'csat' && p.academicYear != null) {
    return '${p.academicYear}학년도 수능';
  }
  return examName({
        'exam_type': p.examType,
        'academic_year': p.academicYear,
        'exam_month': p.month,
        'year': p.year,
        'grade_level': p.grade,
      }) ??
      scoringDisplayTitle(p.title);
}

List<ScoringPaper> manualPapers(List<ScoringPaper> papers) {
  final result = <String, ScoringPaper>{};
  for (final p in papers) {
    final a = p.availability;
    if (!a.available || p.examId == null || a.maxScore == null) continue;
    final variant = a.paperVariant!.split(' · ').first;
    final elective =
        ['국어', '수학'].contains(p.group) &&
        !['공통', '홀수형', '짝수형'].contains(variant);
    final label = elective ? variant : p.subjectLabel;
    final key =
        '${p.examId}:${p.subjectId ?? p.availability.examSubjectId}:${elective ? variant : ""}';
    if (result.containsKey(key) && !a.paperVariant!.endsWith('홀수형')) continue;
    result[key] = ScoringPaper(
      a,
      manualTitle(p),
      examId: p.examId,
      subjectLabel: label,
      year: p.year,
      grade: p.grade,
      month: p.month,
      academicYear: p.academicYear,
      examType: p.examType,
      subjectCode: p.subjectCode,
      subjectCategory: p.subjectCategory,
      subjectId: p.subjectId,
    );
  }
  return result.values.toList();
}

final manualScorePapersProvider =
    FutureProvider.autoDispose<List<ScoringPaper>>(
      (ref) async => manualPapers(
        await ref.watch(scoringRepositoryProvider)().availablePapers(),
      ),
    );

const _groupOrder = ['국어', '수학', '영어', '한국사', '탐구', '기타'];

String _paperKey(ScoringPaper p) =>
    '${p.availability.examSubjectId}:${p.availability.paperVariant}';

class ManualScoreEntryPage extends ConsumerStatefulWidget {
  const ManualScoreEntryPage({super.key, this.edit, this.owner});
  final ManualRecord? edit;
  final String? owner;
  @override
  ConsumerState<ManualScoreEntryPage> createState() =>
      _ManualScoreEntryPageState();
}

class _ManualScoreEntryPageState extends ConsumerState<ManualScoreEntryPage> {
  late final String? owner =
      widget.owner ?? ref.read(authStateProvider).asData?.value.userId;
  String? lastPayload;
  String requestId = const Uuid().v4();
  late final editing = widget.edit?.input.copy();
  int? year, grade, month;
  String? examId;
  String csatForm = '홀수형';
  bool saving = false;

  // 선택 상태: 국어/수학은 단일 선택과목, 탐구는 최대 2개(examSubjectId 집합).
  final Map<String, String?> _singleElective = {}; // group -> examSubjectId
  final Set<String> _inquiry = {}; // 탐구 선택 examSubjectIds
  final Map<String, ManualSubjectInput> _inputs = {}; // examSubjectId -> input

  List<ScoringPaper> _subjectsOf(List<ScoringPaper> papers, String id) =>
      papers.where((p) => p.examIdentity == id).toList();

  ManualSubjectInput _inputFor(ScoringPaper p) => _inputs.putIfAbsent(
    _paperKey(p),
    () => ManualSubjectInput(
      examSubjectId: p.availability.examSubjectId,
      subjectLabel: p.subjectLabel ?? '과목',
      group: p.group,
      maxScore: p.availability.maxScore ?? 0,
      paperVariant: p.availability.paperVariant,
    ),
  );

  /// 지금 입력 대상으로 보이는(=행이 렌더되는) 과목들.
  List<ScoringPaper> _activeSubjects(List<ScoringPaper> subjects) {
    final out = <ScoringPaper>[];
    for (final g in _groupOrder) {
      final inGroup = subjects.where((p) => p.group == g).toList();
      if (inGroup.isEmpty) continue;
      if (g == '탐구') {
        out.addAll(inGroup.where((p) => _inquiry.contains(_paperKey(p))));
      } else if ((g == '국어' || g == '수학') && inGroup.length > 1) {
        final chosen = _singleElective[g];
        out.addAll(inGroup.where((p) => _paperKey(p) == chosen));
      } else {
        out.addAll(inGroup); // 영어/한국사/기타, 또는 선택과목이 없는 단일 과목
      }
    }
    return out;
  }

  void _resetExam() {
    examId = null;
    csatForm = '홀수형';
    _singleElective.clear();
    _inquiry.clear();
  }

  Future<void> _save(List<ScoringPaper> subjects) async {
    final active = _activeSubjects(subjects)
        .map(
          (p) =>
              _inputFor(p)
                  .copy(csatForm: p.examType == 'csat' ? csatForm : null),
        )
        .toList();
    await _submit(active);
  }

  Future<void> _submit(List<ManualSubjectInput> active) async {
    if (saving ||
        owner == null ||
        ref.read(authStateProvider).asData?.value.userId != owner) {
      return;
    }
    if (active.any((i) => !i.rawInRange)) {
      _snack('원점수를 만점 범위 안에서 입력해 주세요.');
      return;
    }
    final payload = jsonEncode(
      active.where((i) => i.entered).map((i) => i.toJson()).toList(),
    );
    if (payload != lastPayload) requestId = const Uuid().v4();
    lastPayload = payload;
    final submission = ManualScoreSubmission(
      examContentItemId: widget.edit?.examId ?? examId!,
      requestId: requestId,
      edit: widget.edit,
      subjects: active,
    );
    if (submission.isEmpty) return;
    await _write((controller) => controller.submit(submission));
  }

  Future<void> _write(
    Future<void> Function(ManualScoreController) action,
  ) async {
    if (saving || ref.read(authStateProvider).asData?.value.userId != owner) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await action(ref.read(manualScoreControllerProvider));
      if (!mounted) return;
      ref.invalidate(manualRecordsProvider);
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) _snack('변경을 저장하지 못했어요. 연결과 최신 기록을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('직접 입력한 성적을 삭제할까요?'),
        content: Text('${widget.edit!.title} · ${editing!.displayLabel}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await _write((c) => c.remove(widget.edit!));
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(authStateProvider);
    final edit = widget.edit;
    return Scaffold(
      appBar: AppBar(title: Text(edit == null ? '점수 입력' : '성적 상세 · 직접 입력')),
      body: SafeArea(
        child: owner == null || current.asData?.value.userId != owner
            ? const Center(child: Text('로그인 상태를 확인해 주세요.'))
            : AbsorbPointer(
                absorbing: saving,
                child: edit == null
                    ? ref
                          .watch(manualScorePapersProvider)
                          .when(
                            loading: () => const Center(
                              child: CircularProgressIndicator(),
                            ),
                            error: (_, _) => _Retry(
                              onRetry: () =>
                                  ref.invalidate(manualScorePapersProvider),
                            ),
                            data: (papers) => papers.isEmpty
                                ? const Center(child: Text('입력 가능한 시험이 없어요.'))
                                : _body(papers),
                          )
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Text(edit.title, style: AppTokens.sectionTitle),
                          const SizedBox(height: 16),
                          Text(
                            editing!.displayLabel,
                            style: AppTokens.cardTitle,
                          ),
                          if (edit.grade.visible) Text(edit.grade.valueLabel),
                          const SizedBox(height: 20),
                          _fields(editing!),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: saving || !editing!.entered
                                ? null
                                : () => _submit([editing!]),
                            child: const Text('수정 저장'),
                          ),
                          TextButton(
                            onPressed: saving ? null : _delete,
                            child: const Text('삭제'),
                          ),
                        ],
                      ),
              ),
      ),
    );
  }

  Widget _body(List<ScoringPaper> papers) {
    final subjects = examId == null
        ? const <ScoringPaper>[]
        : _subjectsOf(papers, examId!);
    final active = _activeSubjects(subjects);
    final title = examId == null
        ? ''
        : scoringDisplayTitle(
            papers.firstWhere((p) => p.examIdentity == examId).title,
          );
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppTokens.space20),
            children: [
              _ExamPicker(
                papers: papers,
                year: year,
                grade: grade,
                month: month,
                examId: examId,
                onChanged: (y, g, m, e) => setState(() {
                  year = y;
                  grade = g;
                  month = m;
                  if (e != examId) {
                    _resetExam();
                    examId = e;
                  }
                }),
              ),
              if (examId != null) ...[
                const SizedBox(height: AppTokens.space8),
                Text(title, style: AppTokens.sectionTitle),
                const SizedBox(height: AppTokens.space4),
                Text('응시한 과목의 점수나 등급을 입력하세요.', style: AppTokens.secondary),
                const SizedBox(height: AppTokens.space16),
                if (subjects.any((p) => p.examType == 'csat')) ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: '홀수형', label: Text('홀수형')),
                      ButtonSegment(value: '짝수형', label: Text('짝수형')),
                    ],
                    selected: {csatForm},
                    onSelectionChanged: saving
                        ? null
                        : (forms) => setState(() => csatForm = forms.single),
                  ),
                  const SizedBox(height: AppTokens.space16),
                ],
                ..._subjectGroups(subjects),
              ],
            ],
          ),
        ),
        if (examId != null)
          _SaveBar(
            count: active
                .where((p) => _inputFor(p).entered && _inputFor(p).rawInRange)
                .length,
            saving: saving,
            enabled: active.any(
              (p) => _inputFor(p).entered && _inputFor(p).rawInRange,
            ),
            onSave: () => _save(subjects),
          ),
      ],
    );
  }

  List<Widget> _subjectGroups(List<ScoringPaper> subjects) {
    final widgets = <Widget>[];
    for (final g in _groupOrder) {
      final inGroup = subjects.where((p) => p.group == g).toList();
      if (inGroup.isEmpty) continue;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.space8),
          child: Text(g, style: AppTokens.cardTitle),
        ),
      );
      if (g == '탐구') {
        widgets.add(
          _ElectiveChips(
            papers: inGroup,
            selected: _inquiry,
            maxSelect: 2,
            onToggle: (id) => setState(() {
              if (_inquiry.contains(id)) {
                _inquiry.remove(id);
              } else if (_inquiry.length < 2) {
                _inquiry.add(id);
              } else {
                _snack('탐구는 최대 2과목까지 선택할 수 있어요.');
              }
            }),
          ),
        );
        for (final p in inGroup.where((p) => _inquiry.contains(_paperKey(p)))) {
          widgets.add(_subjectRow(p));
        }
      } else if ((g == '국어' || g == '수학') && inGroup.length > 1) {
        widgets.add(
          _ElectiveChips(
            papers: inGroup,
            selected: <String?>{_singleElective[g]},
            maxSelect: 1,
            onToggle: (id) => setState(
              () => _singleElective[g] = _singleElective[g] == id ? null : id,
            ),
          ),
        );
        final chosen = _singleElective[g];
        for (final p in inGroup.where((p) => _paperKey(p) == chosen)) {
          widgets.add(_subjectRow(p));
        }
      } else {
        for (final p in inGroup) {
          widgets.add(_subjectRow(p));
        }
      }
      widgets.add(const SizedBox(height: AppTokens.space16));
    }
    return widgets;
  }

  Widget _subjectRow(ScoringPaper p) {
    final input = _inputFor(p);
    return Padding(
      key: ValueKey('subject-${_paperKey(p)}'),
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (input.subjectLabel != p.group &&
              !['국어', '수학'].contains(p.group)) ...[
            Text(input.subjectLabel, style: AppTokens.body),
            const SizedBox(height: 12),
          ],
          _fields(input),
        ],
      ),
    );
  }

  Widget _fields(ManualSubjectInput input) {
    final raw = _RawScoreField(
      input: input,
      onChanged: (v) => setState(() => input.rawScore = v),
    );
    final grade = _GradeField(
      value: input.grade,
      onChanged: (v) => setState(() => input.grade = v),
    );
    if (MediaQuery.textScalerOf(context).scale(16) > 21) {
      return Column(children: [raw, const SizedBox(height: 16), grade]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: raw),
        const SizedBox(width: 16),
        Expanded(child: grade),
      ],
    );
  }
}

class _ExamPicker extends StatelessWidget {
  const _ExamPicker({
    required this.papers,
    required this.year,
    required this.grade,
    required this.month,
    required this.examId,
    required this.onChanged,
  });
  final List<ScoringPaper> papers;
  final int? year, grade, month;
  final String? examId;
  final void Function(int? y, int? g, int? m, String? e) onChanged;

  List<int> _values(
    Iterable<ScoringPaper> rows,
    int? Function(ScoringPaper) f,
  ) =>
      rows.map((p) => f(p) ?? 0).toSet().toList()
        ..sort((a, b) => b.compareTo(a));

  Widget _picker<T>(
    String label,
    T? value,
    List<(T, String)> options,
    void Function(T) changed,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.space12),
    child: DropdownButtonFormField<T>(
      key: ValueKey((label, value)),
      initialValue: value,
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
      items: [
        for (final o in options)
          DropdownMenuItem(
            value: o.$1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Align(alignment: Alignment.centerLeft, child: Text(o.$2)),
            ),
          ),
      ],
      onChanged: (v) {
        if (v != null) changed(v);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final years = _values(papers, (p) => p.year);
    final yr = papers.where((p) => (p.year ?? 0) == year);
    final gr = yr.where((p) => (p.grade ?? 0) == grade);
    final mr = gr.where((p) => (p.month ?? 0) == month).toList();
    final exams = mr.map((p) => p.examIdentity).toSet().toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _picker<int>('연도', year, [
          for (final v in years) (v, v == 0 ? '연도 정보 없음' : '$v년'),
        ], (v) => onChanged(v, null, null, null)),
        if (year != null)
          _picker<int>('학년', grade, [
            for (final v in _values(yr, (p) => p.grade))
              (v, v == 0 ? '학년 정보 없음' : '고$v'),
          ], (v) => onChanged(year, v, null, null)),
        if (grade != null)
          _picker<int>(
            '월',
            month,
            [
              for (final v in _values(gr, (p) => p.month))
                (v, v == 0 ? '월 정보 없음' : '$v월'),
            ],
            (v) {
              final ids = gr
                  .where((p) => (p.month ?? 0) == v)
                  .map((p) => p.examIdentity)
                  .toSet();
              onChanged(year, grade, v, ids.length == 1 ? ids.single : null);
            },
          ),
        if (month != null && exams.length > 1)
          _picker<String>('시험 구분', examId, [
            for (final id in exams)
              (
                id,
                scoringDisplayTitle(
                  mr.firstWhere((p) => p.examIdentity == id).title,
                ),
              ),
          ], (v) => onChanged(year, grade, month, v)),
      ],
    );
  }
}

class _ElectiveChips extends StatelessWidget {
  const _ElectiveChips({
    required this.papers,
    required this.selected,
    required this.maxSelect,
    required this.onToggle,
  });
  final List<ScoringPaper> papers;
  final Set<String?> selected;
  final int maxSelect;
  final void Function(String id) onToggle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppTokens.space12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          maxSelect > 1 ? '응시한 과목을 선택하세요 (최대 $maxSelect개)' : '선택과목을 고르세요',
          style: AppTokens.caption,
        ),
        const SizedBox(height: AppTokens.space4),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          children: [
            for (final p in papers)
              ChoiceChip(
                label: Text(p.subjectLabel ?? '과목'),
                selected: selected.contains(_paperKey(p)),
                onSelected: (_) => onToggle(_paperKey(p)),
              ),
          ],
        ),
      ],
    ),
  );
}

/// 원점수 입력(소수점 허용, 숫자 키보드). 만점 접미사 표시.
class _RawScoreField extends StatefulWidget {
  const _RawScoreField({required this.input, required this.onChanged});
  final ManualSubjectInput input;
  final void Function(double?) onChanged;
  @override
  State<_RawScoreField> createState() => _RawScoreFieldState();
}

class _RawScoreFieldState extends State<_RawScoreField> {
  late final TextEditingController _c = TextEditingController(
    text: _format(widget.input.rawScore),
  );
  String _format(double? v) =>
      v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : '$v');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final max = widget.input.maxScore;
    final over = !widget.input.rawInRange;
    return TextField(
      controller: _c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        TextInputFormatter.withFunction(
          (oldV, newV) =>
              RegExp(r'^(?:\d{1,4}(\.\d{0,3})?)?$').hasMatch(newV.text)
              ? newV
              : oldV,
        ),
      ],
      decoration: InputDecoration(
        labelText: '원점수',
        suffixText: '/ ${scoreText(max)}',
        isDense: true,
        errorText: over ? '0~$max' : null,
      ),
      onChanged: (t) => widget.onChanged(t.isEmpty ? null : double.tryParse(t)),
    );
  }
}

/// 등급 선택(1~9). "선택 안 함" 기본.
class _GradeField extends StatelessWidget {
  const _GradeField({required this.value, required this.onChanged});
  final int? value;
  final void Function(int?) onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int?>(
    initialValue: value,
    isDense: true,
    isExpanded: true,
    decoration: const InputDecoration(labelText: '등급', isDense: true),
    items: [
      const DropdownMenuItem<int?>(value: null, child: Text('선택 안 함')),
      for (var g = 1; g <= 9; g++)
        DropdownMenuItem<int?>(value: g, child: Text('$g등급')),
    ],
    onChanged: onChanged,
  );
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.count,
    required this.saving,
    required this.enabled,
    required this.onSave,
  });
  final int count;
  final bool saving, enabled;
  final VoidCallback onSave;
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppTokens.surface,
      border: Border(top: BorderSide(color: AppTokens.cardBorder)),
    ),
    padding: const EdgeInsets.fromLTRB(
      AppTokens.space20,
      AppTokens.space12,
      AppTokens.space20,
      AppTokens.space12,
    ),
    child: SafeArea(
      top: false,
      child: Row(
        children: [
          Expanded(
            child: Text(
              count > 0 ? '입력한 과목 $count개' : '응시한 과목을 입력하세요',
              style: AppTokens.secondary,
            ),
          ),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: enabled && !saving ? onSave : null,
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('저장'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('시험 목록을 불러오지 못했어요.'),
        const SizedBox(height: AppTokens.space12),
        OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

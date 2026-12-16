// 수능 LAB — 점수 직접 입력 화면 (Claude: 입력 UI/UX)
//
// 시험을 먼저 고르고(연도→학년→월→시험), 여러 과목을 한 화면에서 입력한다.
// 과목별 원점수(소수점 허용) + 등급(1~9, 선택). 둘 다 미입력한 과목은 저장 제외.
// 국어·수학 선택과목과 탐구는 해당 시험의 실제 과목 체계에서 고른다(불필요한 전체
// 나열 없음). 저장/등급 산출은 Codex(manualScoreControllerProvider).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../study/study_providers.dart';
import '../../study/scoring/scoring_repository.dart';
import '../../study/scoring/scoring_display_title.dart';
import 'manual_score_controller.dart';
import 'manual_score_models.dart';

/// 직접 입력 대상 카탈로그(현재는 채점 가능 시험을 재사용). GAP(Codex): 답안키
/// 유무와 무관하게 exam_subjects·만점만으로 더 넓은 카탈로그를 제공하면 교체.
final manualScorePapersProvider = FutureProvider.autoDispose<List<ScoringPaper>>(
  (ref) => ref.watch(scoringRepositoryProvider)().availablePapers(),
);

const _groupOrder = ['국어', '수학', '영어', '한국사', '탐구', '기타'];

class ManualScoreEntryPage extends ConsumerStatefulWidget {
  const ManualScoreEntryPage({super.key});
  @override
  ConsumerState<ManualScoreEntryPage> createState() =>
      _ManualScoreEntryPageState();
}

class _ManualScoreEntryPageState extends ConsumerState<ManualScoreEntryPage> {
  int? year, grade, month;
  String? examId;
  bool saving = false;

  // 선택 상태: 국어/수학은 단일 선택과목, 탐구는 최대 2개(examSubjectId 집합).
  final Map<String, String?> _singleElective = {}; // group -> examSubjectId
  final Set<String> _inquiry = {}; // 탐구 선택 examSubjectIds
  final Map<String, ManualSubjectInput> _inputs = {}; // examSubjectId -> input

  List<ScoringPaper> _subjectsOf(List<ScoringPaper> papers, String id) =>
      papers.where((p) => p.examIdentity == id).toList();

  ManualSubjectInput _inputFor(ScoringPaper p) => _inputs.putIfAbsent(
    p.availability.examSubjectId,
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
        out.addAll(
          inGroup.where((p) => _inquiry.contains(p.availability.examSubjectId)),
        );
      } else if ((g == '국어' || g == '수학') && inGroup.length > 1) {
        final chosen = _singleElective[g];
        out.addAll(
          inGroup.where((p) => p.availability.examSubjectId == chosen),
        );
      } else {
        out.addAll(inGroup); // 영어/한국사/기타, 또는 선택과목이 없는 단일 과목
      }
    }
    return out;
  }

  void _resetExam() {
    examId = null;
    _singleElective.clear();
    _inquiry.clear();
    _inputs.clear();
  }

  Future<void> _save(List<ScoringPaper> subjects, String title) async {
    final active = _activeSubjects(subjects)
        .map((p) => _inputFor(p))
        .toList();
    final submission = ManualScoreSubmission(
      examContentItemId: examId!,
      examTitle: title,
      subjects: active,
    );
    if (submission.isEmpty) {
      _snack('응시한 과목의 점수를 입력해 주세요.');
      return;
    }
    if (active.any((i) => i.entered && !i.rawInRange)) {
      _snack('원점수를 만점 범위 안에서 입력해 주세요.');
      return;
    }
    setState(() => saving = true);
    final result = await ref
        .read(manualScoreControllerProvider)
        .submit(submission);
    if (!mounted) return;
    setState(() => saving = false);
    if (result.ok) {
      _snack('성적을 저장했어요.');
      Navigator.of(context).maybePop();
    } else {
      _snack(result.message ?? '저장하지 못했어요.');
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final papersAsync = ref.watch(manualScorePapersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('점수 입력')),
      body: SafeArea(
        child: papersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Retry(
            onRetry: () => ref.invalidate(manualScorePapersProvider),
          ),
          data: (papers) => _body(papers),
        ),
      ),
    );
  }

  Widget _body(List<ScoringPaper> papers) {
    final subjects = examId == null ? const <ScoringPaper>[] : _subjectsOf(papers, examId!);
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
                Text('응시한 과목의 점수만 입력하세요. 등급은 선택이에요.',
                    style: AppTokens.secondary),
                const SizedBox(height: AppTokens.space16),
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
            onSave: () => _save(subjects, title),
          ),
      ],
    );
  }

  List<Widget> _subjectGroups(List<ScoringPaper> subjects) {
    final widgets = <Widget>[];
    for (final g in _groupOrder) {
      final inGroup = subjects.where((p) => p.group == g).toList();
      if (inGroup.isEmpty) continue;
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.space8),
        child: Text(g, style: AppTokens.cardTitle),
      ));
      if (g == '탐구') {
        widgets.add(_ElectiveChips(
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
        ));
        for (final p in inGroup.where(
          (p) => _inquiry.contains(p.availability.examSubjectId),
        )) {
          widgets.add(_subjectRow(p));
        }
      } else if ((g == '국어' || g == '수학') && inGroup.length > 1) {
        widgets.add(_ElectiveChips(
          papers: inGroup,
          selected: <String?>{_singleElective[g]},
          maxSelect: 1,
          onToggle: (id) => setState(
            () => _singleElective[g] = _singleElective[g] == id ? null : id,
          ),
        ));
        final chosen = _singleElective[g];
        for (final p in inGroup.where(
          (p) => p.availability.examSubjectId == chosen,
        )) {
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
      key: ValueKey('subject-${p.availability.examSubjectId}'),
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(top: AppTokens.space12),
              child: Text(
                input.subjectLabel,
                style: AppTokens.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            flex: 3,
            child: _RawScoreField(
              input: input,
              onChanged: (v) => setState(() => input.rawScore = v),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            flex: 3,
            child: _GradeField(
              value: input.grade,
              onChanged: (v) => setState(() => input.grade = v),
            ),
          ),
        ],
      ),
    );
  }
}

/// 연도 → 학년 → 월 → 시험 캐스케이딩 선택.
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

  List<int> _values(Iterable<ScoringPaper> rows, int? Function(ScoringPaper) f) =>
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
      initialValue: value,
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        for (final o in options)
          DropdownMenuItem(
            value: o.$1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(o.$2),
              ),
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
        _picker<int>(
          '연도',
          year,
          [for (final v in years) (v, v == 0 ? '연도 정보 없음' : '$v년')],
          (v) => onChanged(v, null, null, null),
        ),
        if (year != null)
          _picker<int>(
            '학년',
            grade,
            [
              for (final v in _values(yr, (p) => p.grade))
                (v, v == 0 ? '학년 정보 없음' : '고$v'),
            ],
            (v) => onChanged(year, v, null, null),
          ),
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
          _picker<String>(
            '시험 구분',
            examId,
            [
              for (final id in exams)
                (
                  id,
                  scoringDisplayTitle(
                    mr.firstWhere((p) => p.examIdentity == id).title,
                  ),
                ),
            ],
            (v) => onChanged(year, grade, month, v),
          ),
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
                selected: selected.contains(p.availability.examSubjectId),
                onSelected: (_) => onToggle(p.availability.examSubjectId),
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
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        TextInputFormatter.withFunction(
          (oldV, newV) =>
              RegExp(r'^\d{0,4}(\.\d{0,2})?$').hasMatch(newV.text)
              ? newV
              : oldV,
        ),
      ],
      decoration: InputDecoration(
        labelText: '원점수',
        suffixText: '/ $max',
        isDense: true,
        errorText: over ? '0~$max' : null,
      ),
      onChanged: (t) =>
          widget.onChanged(t.isEmpty ? null : double.tryParse(t)),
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

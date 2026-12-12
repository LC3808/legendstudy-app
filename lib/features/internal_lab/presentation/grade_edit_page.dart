// C/D. 성적 입력(간편)·상세. 한 학기 snapshot 단위로 과목을 입력/수정한다.
// scheme별 미적용 필드는 이유와 함께 숨기고, 값을 몰래 변환하지 않는다(9↔5 금지).
// 저장은 전체 snapshot + expected_revision(CAS) + request_id(멱등).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../application/providers.dart';
import '../data/fixtures.dart';
import '../domain/internal_lab_repository.dart';
import '../domain/models.dart';
import '../domain/scheme.dart';
import '../internal_lab.dart';
import 'widgets.dart';

class _CourseDraft {
  _CourseDraft({required this.id, this.schemeRevisionId = kScheme5Id});
  final String id; // local list identity (not the saved course_key)
  String? courseKey; // preserved across edit so analysis refs stay stable
  String subjectLabel = '';
  String schemeRevisionId;
  Completion completion = Completion.completed;
  double? weight;
  int? rankGrade;
  String? achievement;
  double? rawScore;
  double? maximumScore;
  double? courseMean;
  double? standardDeviation;
  int? enrollmentCount;
  String category = 'common';
  String? subjectGroupLabel;

  factory _CourseDraft.fromCourse(CourseFacts c) {
    final d = _CourseDraft(id: const Uuid().v4(), schemeRevisionId: c.schemeRevisionId)
      ..courseKey = c.courseKey
      ..subjectLabel = c.subjectLabel
      ..completion = c.completion
      ..weight = c.weight
      ..rankGrade = c.rankGrade
      ..achievement = c.achievement
      ..rawScore = c.rawScore
      ..maximumScore = c.maximumScore
      ..courseMean = c.courseMean
      ..standardDeviation = c.standardDeviation
      ..enrollmentCount = c.enrollmentCount
      ..category = c.categoryLabel ?? 'common'
      ..subjectGroupLabel = c.subjectGroupLabel;
    return d;
  }
}

class GradeEditPage extends ConsumerStatefulWidget {
  const GradeEditPage({super.key, this.initial});
  final Transcript? initial;
  @override
  ConsumerState<GradeEditPage> createState() => _GradeEditPageState();
}

class _GradeEditPageState extends ConsumerState<GradeEditPage> {
  final _formKey = GlobalKey<FormState>();
  late int _entryYear;
  late int _academicYear;
  late int _grade;
  late int _semester;
  late String _schoolName;
  late String _defaultSchemeId;
  bool _detailed = false;
  bool _saving = false;
  late List<_CourseDraft> _courses;
  String? _transcriptId;
  int _expectedRevision = 0;
  String? _contextKey;

  @override
  void initState() {
    super.initState();
    final t = widget.initial;
    if (t != null) {
      _transcriptId = t.id;
      _expectedRevision = t.revision;
      _contextKey = t.context.contextKey;
      _entryYear = t.context.entryYear;
      _academicYear = t.context.academicYear;
      _grade = t.context.grade;
      _semester = t.context.semester;
      _schoolName = t.context.schoolNameSnapshot;
      _courses = t.courses.map(_CourseDraft.fromCourse).toList();
      _defaultSchemeId = _courses.isNotEmpty
          ? _courses.first.schemeRevisionId
          : kScheme5Id;
    } else {
      _entryYear = 2025;
      _academicYear = 2025;
      _grade = 1;
      _semester = 1;
      _schoolName = kInternalLabPreviewDefaultSchool;
      _defaultSchemeId = kScheme5Id;
      _courses = [_CourseDraft(id: const Uuid().v4())];
    }
  }

  @override
  Widget build(BuildContext context) {
    final schemesAsync = ref.watch(internalLabSchemesProvider);
    return schemesAsync.when(
      loading: () =>
          const ShellPage(children: [Center(child: CircularProgressIndicator())]),
      error: (e, _) => ShellPage(children: [InternalLabUnavailable(error: e)]),
      data: (schemes) => _form(context, schemes),
    );
  }

  GradeScheme _scheme(List<GradeScheme> schemes, String id) =>
      schemes.firstWhere((s) => s.revisionId == id, orElse: () => schemes.first);

  Widget _form(BuildContext context, List<GradeScheme> schemes) {
    return Form(
      key: _formKey,
      child: ShellPage(
        children: [
          if (kInternalLabPreview) const PreviewExampleBanner(),
          SectionHeader(widget.initial == null ? '학기 정보' : '학기 정보 수정', topPadding: 0),
          _contextCard(schemes),
          Padding(
            padding: const EdgeInsets.only(top: AppTokens.space24, bottom: AppTokens.space8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('과목 성적', style: AppTokens.sectionTitle),
                  ),
                ),
                const Text('상세 입력', style: AppTokens.secondary),
                const SizedBox(width: AppTokens.space8),
                Switch(
                  value: _detailed,
                  onChanged: (v) => setState(() => _detailed = v),
                ),
              ],
            ),
          ),
          for (var i = 0; i < _courses.length; i++) ...[
            _courseCard(schemes, i),
            const SizedBox(height: AppTokens.space12),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(
              () => _courses.add(_CourseDraft(id: const Uuid().v4(), schemeRevisionId: _defaultSchemeId)),
            ),
            icon: const Icon(Icons.add),
            label: const Text('과목 추가'),
          ),
          const SizedBox(height: AppTokens.space24),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _saving ? null : () => _save(schemes),
              child: Text(_saving ? '저장 중…' : '저장'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contextCard(List<GradeScheme> schemes) => LsCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          initialValue: _schoolName,
          decoration: const InputDecoration(labelText: '학교명'),
          onChanged: (v) => _schoolName = v,
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? '학교명을 입력해 주세요.' : null,
        ),
        const SizedBox(height: AppTokens.space12),
        Row(
          children: [
            Expanded(
              child: _intDropdown(
                label: '학년도',
                value: _academicYear,
                values: const [2023, 2024, 2025, 2026, 2027, 2028],
                onChanged: (v) => setState(() => _academicYear = v),
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: _intDropdown(
                label: '학년',
                value: _grade,
                values: const [1, 2, 3],
                onChanged: (v) => setState(() => _grade = v),
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: _intDropdown(
                label: '학기',
                value: _semester,
                values: const [1, 2],
                onChanged: (v) => setState(() => _semester = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        DropdownButtonFormField<String>(
          initialValue: _defaultSchemeId,
          decoration: const InputDecoration(labelText: '기본 평가 방식'),
          items: [
            for (final s in schemes)
              DropdownMenuItem(value: s.revisionId, child: Text(s.label)),
          ],
          onChanged: (v) {
            if (v == null) return;
            setState(() {
              _defaultSchemeId = v;
              _entryYear =
                  _scheme(schemes, v).key == SchemeKey.rank9 ? 2024 : 2025;
            });
          },
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          '학기마다 평가 방식이 다를 수 있어요. 과목별로도 바꿀 수 있고, 등급은 방식에 맞는 범위로만 입력돼요.',
          style: AppTokens.caption,
        ),
      ],
    ),
  );

  Widget _courseCard(List<GradeScheme> schemes, int index) {
    final draft = _courses[index];
    final scheme = _scheme(schemes, draft.schemeRevisionId);
    return LsCard(
      key: ValueKey(draft.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: draft.subjectLabel,
                  decoration: const InputDecoration(labelText: '과목명'),
                  onChanged: (v) {
                    draft.subjectLabel = v;
                    draft.subjectGroupLabel = fixtureSubjectGroup(v);
                  },
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? '과목명을 입력해 주세요.' : null,
                ),
              ),
              if (_courses.length > 1)
                IconButton(
                  tooltip: '과목 삭제',
                  icon: const Icon(Icons.close, size: AppTokens.iconDense),
                  onPressed: () => setState(() => _courses.removeAt(index)),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: draft.schemeRevisionId,
                  decoration: const InputDecoration(labelText: '평가 방식'),
                  items: [
                    for (final s in schemes)
                      DropdownMenuItem(value: s.revisionId, child: Text(s.label)),
                  ],
                  onChanged: (v) => setState(() {
                    if (v == null) return;
                    draft.schemeRevisionId = v;
                    final sc = _scheme(schemes, v);
                    if (!sc.allowsRank) draft.rankGrade = null;
                    if (!sc.hasAchievement) draft.achievement = null;
                  }),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: DropdownButtonFormField<Completion>(
                  initialValue: draft.completion,
                  decoration: const InputDecoration(labelText: '이수 상태'),
                  items: const [
                    DropdownMenuItem(value: Completion.completed, child: Text('이수')),
                    DropdownMenuItem(value: Completion.notTaken, child: Text('미수강')),
                    DropdownMenuItem(value: Completion.notCompleted, child: Text('미이수')),
                    DropdownMenuItem(value: Completion.retaken, child: Text('재이수')),
                  ],
                  onChanged: (v) => setState(() {
                    draft.completion = v ?? Completion.completed;
                    if (draft.completion == Completion.notTaken) {
                      draft.rankGrade = null;
                      draft.achievement = null;
                      draft.rawScore = null;
                    }
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: _numStr(draft.weight),
                  decoration: const InputDecoration(labelText: '학점/단위'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (v) => draft.weight = double.tryParse(v),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(child: _gradeInput(draft, scheme)),
            ],
          ),
          if (draft.completion == Completion.completed &&
              !scheme.allowsRank &&
              scheme.hasAchievement)
            Padding(
              padding: const EdgeInsets.only(top: AppTokens.space8),
              child: Text(
                '${scheme.label} 과목은 석차등급을 기재하지 않아 성취도만 입력해요.',
                style: AppTokens.caption,
              ),
            ),
          if (_detailed && scheme.allowsRawScore) ...[
            const SizedBox(height: AppTokens.space12),
            const Divider(),
            _detailFields(draft, scheme),
          ],
        ],
      ),
    );
  }

  Widget _gradeInput(_CourseDraft draft, GradeScheme scheme) {
    if (draft.completion == Completion.notTaken ||
        draft.completion == Completion.notCompleted) {
      return InputDecorator(
        decoration: const InputDecoration(labelText: '등급/성취도'),
        child: Text(draft.completion.label, style: AppTokens.secondary),
      );
    }
    if (scheme.allowsRank) {
      return DropdownButtonFormField<int>(
        initialValue: draft.rankGrade,
        decoration: InputDecoration(labelText: '석차등급 (1~${scheme.rankMax})'),
        items: [
          for (var r = 1; r <= (scheme.rankMax ?? 9); r++)
            DropdownMenuItem(value: r, child: Text('$r등급')),
        ],
        onChanged: (v) => setState(() => draft.rankGrade = v),
      );
    }
    if (scheme.hasAchievement) {
      return DropdownButtonFormField<String>(
        initialValue: draft.achievement,
        decoration: const InputDecoration(labelText: '성취도'),
        items: [
          for (final a in scheme.achievementLevels)
            DropdownMenuItem(value: a, child: Text(a)),
        ],
        onChanged: (v) => setState(() => draft.achievement = v),
      );
    }
    return InputDecorator(
      decoration: const InputDecoration(labelText: '이수'),
      child: Text('P', style: AppTokens.secondary),
    );
  }

  Widget _detailFields(_CourseDraft draft, GradeScheme scheme) => Column(
    children: [
      if (scheme.hasAchievement && scheme.allowsRank) ...[
        const SizedBox(height: AppTokens.space8),
        DropdownButtonFormField<String>(
          initialValue: draft.achievement,
          decoration: const InputDecoration(labelText: '성취도 (선택)'),
          items: [
            for (final a in scheme.achievementLevels)
              DropdownMenuItem(value: a, child: Text(a)),
          ],
          onChanged: (v) => draft.achievement = v,
        ),
      ],
      const SizedBox(height: AppTokens.space8),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              initialValue: _numStr(draft.rawScore),
              decoration: const InputDecoration(labelText: '원점수'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => draft.rawScore = double.tryParse(v),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: TextFormField(
              initialValue: _numStr(draft.maximumScore),
              decoration: const InputDecoration(labelText: '만점'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => draft.maximumScore = double.tryParse(v),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppTokens.space8),
      Row(
        children: [
          Expanded(
            child: TextFormField(
              initialValue: _numStr(draft.courseMean),
              decoration: const InputDecoration(labelText: '과목평균'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => draft.courseMean = double.tryParse(v),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: TextFormField(
              initialValue: draft.enrollmentCount?.toString() ?? '',
              decoration: const InputDecoration(labelText: '수강자수'),
              keyboardType: TextInputType.number,
              onChanged: (v) => draft.enrollmentCount = int.tryParse(v),
            ),
          ),
        ],
      ),
      if (scheme.requiresStdDev) ...[
        const SizedBox(height: AppTokens.space8),
        TextFormField(
          initialValue: _numStr(draft.standardDeviation),
          decoration: const InputDecoration(labelText: '표준편차'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (v) => draft.standardDeviation = double.tryParse(v),
        ),
      ],
    ],
  );

  Widget _intDropdown({
    required String label,
    required int value,
    required List<int> values,
    required ValueChanged<int> onChanged,
  }) => DropdownButtonFormField<int>(
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final v in values) DropdownMenuItem(value: v, child: Text('$v')),
    ],
    onChanged: (v) => v == null ? null : onChanged(v),
  );

  String _numStr(double? v) =>
      v == null ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toString());

  Future<void> _save(List<GradeScheme> schemes) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final curriculumId =
        _scheme(schemes, _defaultSchemeId).key == SchemeKey.rank9
        ? kCurriculum2015
        : kCurriculum2022;
    final ctx = GradeContext(
      contextKey: _contextKey ?? const Uuid().v4(),
      entryYear: _entryYear,
      academicYear: _academicYear,
      grade: _grade,
      semester: _semester,
      officeCode: 'MANUAL',
      schoolCode: 'MANUAL',
      schoolNameSnapshot: _schoolName.trim(),
      curriculumId: curriculumId,
    );
    final courses = <CourseFacts>[];
    for (final d in _courses) {
      final isTaken = d.completion == Completion.completed;
      courses.add(
        CourseFacts(
          courseKey: d.courseKey ?? const Uuid().v4(),
          subjectLabel: d.subjectLabel.trim(),
          schemeRevisionId: d.schemeRevisionId,
          weightKind: d.weight == null ? null : WeightKind.credits,
          weight: d.weight,
          rawScore: isTaken ? d.rawScore : null,
          maximumScore: d.maximumScore,
          rankGrade: isTaken ? d.rankGrade : null,
          achievement: isTaken ? d.achievement : null,
          courseMean: d.courseMean,
          standardDeviation: d.standardDeviation,
          enrollmentCount: d.enrollmentCount,
          completion: d.completion,
          subjectGroupLabel: d.subjectGroupLabel,
          categoryLabel: d.category,
          recordingContext: RecordingContext(
            academicYear: _academicYear,
            category: d.category,
            delivery: 'regular',
            documentKind: 'manual',
          ),
        ),
      );
    }
    final input = TranscriptSaveInput(
      requestId: const Uuid().v4(),
      transcriptId: _transcriptId ?? const Uuid().v4(),
      expectedRevision: _expectedRevision,
      context: ctx,
      courses: courses,
      sourceKind: SourceKind.manual,
      allCellsCompared: false,
      sameStudentTerm: true,
      comparisonIssuesAcknowledged: false,
    );
    try {
      await ref.read(internalLabRepositoryProvider).transcriptSave(input);
      ref.invalidate(transcriptsProvider);
      ref.invalidate(gradeAnalysisProvider);
      ref.invalidate(semesterTrendProvider);
      messenger.showSnackBar(const SnackBar(content: Text('성적을 저장했어요.')));
      if (router.canPop()) router.pop();
    } on FieldValidationError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on RevisionConflict {
      ref.invalidate(transcriptsProvider);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('이 학기 성적이 다른 곳에서 바뀌었어요. 최신 내용을 확인한 뒤 다시 저장해 주세요.'),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('저장하지 못했어요.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// Default school label prefilled only in the preview build.
const String kInternalLabPreviewDefaultSchool =
    kInternalLabPreview ? '예시 고등학교' : '';

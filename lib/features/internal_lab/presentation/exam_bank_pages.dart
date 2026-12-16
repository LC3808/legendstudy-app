// 학교별 시험지 DB — 학생 화면 (2차, 2026-12-16).
//
// B. 학교별 기출(자료 있음) / C. (자료 없음)
// D. 시험지 등록 + E. 다중 페이지 스캔·보정 (한 흐름, 2단계)
// F. 등록 완료·포인트
// G. 시험지 상세·열람
// H. AI 응용 문제 설정 + I. 생성 결과·PDF
// J. 나의 제공 자료·응용 문제
//
// 모든 수치·자료는 Backend(grade/exam/points RPC)만을 원천으로 하며, 검수판에서는
// fixture 예시임을 배너로 표시한다. 포인트/가격은 정책 미확정이라 숫자를 지어내지 않는다.
// Storage id·registry 등 내부 식별자는 학생 화면에 노출하지 않는다.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../application/providers.dart';
import '../domain/exam_bank.dart';
import '../data/exam_bank_fixtures.dart';
import '../internal_lab.dart';
import 'widgets.dart';

String _requestId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 20)}';

// ─────────────────────────────────────────────────────────────────────────
// B / C. 학교별 기출문제
// ─────────────────────────────────────────────────────────────────────────

class SchoolExamsPage extends ConsumerStatefulWidget {
  const SchoolExamsPage({super.key});
  @override
  ConsumerState<SchoolExamsPage> createState() => _SchoolExamsPageState();
}

class _SchoolExamsPageState extends ConsumerState<SchoolExamsPage> {
  // 검수판 기본 학교 = 예시 고등학교. production은 프로필 학교로 대체(후속).
  String _schoolCode = kExampleSchoolCode;
  String _schoolName = kExampleSchoolName;
  int? _year;
  int? _grade;
  int? _semester;
  ExamType? _type;

  ExamQuery get _query => ExamQuery(
        schoolCode: _schoolCode,
        academicYear: _year,
        grade: _grade,
        semester: _semester,
        examType: _type,
      );

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(examSearchProvider(_query));
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(
          title: '학교별 기출문제',
          subtitle: '우리 학교 시험지를 찾아 보고, 응용 문제도 만들어 보세요.',
        ),
        _SchoolSelector(
          schoolName: _schoolName,
          onPick: (code, name) => setState(() {
            _schoolCode = code;
            _schoolName = name;
          }),
        ),
        const SizedBox(height: AppTokens.space12),
        _ExamFilters(
          year: _year,
          grade: _grade,
          semester: _semester,
          type: _type,
          onChanged: (y, g, s, t) => setState(() {
            _year = y;
            _grade = g;
            _semester = s;
            _type = t;
          }),
        ),
        const SizedBox(height: AppTokens.space16),
        results.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space16),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (items) => items.isEmpty
              ? _NoExamsCard(schoolName: _schoolName)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final exam in items) ...[
                      _ExamCard(exam: exam),
                      const SizedBox(height: AppTokens.space12),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _SchoolSelector extends StatelessWidget {
  const _SchoolSelector({required this.schoolName, required this.onPick});
  final String schoolName;
  final void Function(String code, String name) onPick;
  @override
  Widget build(BuildContext context) => LsCard(
        child: Row(
          children: [
            const Icon(Icons.location_city_outlined, size: AppTokens.iconSize),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('학교', style: AppTokens.caption),
                  const SizedBox(height: 2),
                  Text(schoolName, style: AppTokens.cardTitle),
                ],
              ),
            ),
            TextButton(
              // 실제 학교 검색은 NEIS SchoolSearchPicker 재사용(Backend 연동 시).
              onPressed: kInternalLabPreview
                  ? () => onPick(kExampleSchoolCode, kExampleSchoolName)
                  : null,
              child: const Text('다른 학교'),
            ),
          ],
        ),
      );
}

class _ExamFilters extends StatelessWidget {
  const _ExamFilters({
    required this.year,
    required this.grade,
    required this.semester,
    required this.type,
    required this.onChanged,
  });
  final int? year, grade, semester;
  final ExamType? type;
  final void Function(int? y, int? g, int? s, ExamType? t) onChanged;

  @override
  Widget build(BuildContext context) => LsCard(
        child: Wrap(
          spacing: AppTokens.space12,
          runSpacing: AppTokens.space8,
          children: [
            _dropdown<int>('연도', year, const [2024, 2025],
                (v) => '$v학년도', (v) => onChanged(v, grade, semester, type)),
            _dropdown<int>('학년', grade, const [1, 2, 3],
                (v) => '$v학년', (v) => onChanged(year, v, semester, type)),
            _dropdown<int>('학기', semester, const [1, 2],
                (v) => '$v학기', (v) => onChanged(year, grade, v, type)),
            _dropdown<ExamType>('유형', type, ExamType.values,
                (v) => v.label, (v) => onChanged(year, grade, semester, v)),
          ],
        ),
      );

  Widget _dropdown<T>(String label, T? value, List<T> options,
          String Function(T) labelOf, ValueChanged<T?> onChanged) =>
      SizedBox(
        width: 150,
        child: DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label, isDense: true),
          items: [
            DropdownMenuItem<T>(value: null, child: Text('$label 전체')),
            for (final o in options)
              DropdownMenuItem<T>(value: o, child: Text(labelOf(o))),
          ],
          onChanged: onChanged,
        ),
      );
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.exam});
  final Exam exam;
  @override
  Widget build(BuildContext context) {
    final roles = <String>[
      if (exam.hasQuestion) '시험지',
      if (exam.hasAnswer) '정답',
      if (exam.hasExplanation) '해설',
    ];
    return LsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${exam.examName} · ${exam.subjectLabel}', style: AppTokens.cardTitle),
          const SizedBox(height: 2),
          Text(
            '${exam.academicYear}학년도 · ${exam.termLabel} · ${exam.examType.label}',
            style: AppTokens.caption,
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            children: [for (final r in roles) _Pill(r)],
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.description_outlined, size: AppTokens.iconDense),
                  label: const Text('시험지 보기'),
                  onPressed: () =>
                      context.push('/lab/school-record/exams/detail', extra: exam),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.auto_awesome_outlined, size: AppTokens.iconDense),
                  label: const Text('응용 문제 만들기'),
                  onPressed: () =>
                      context.push('/lab/school-record/exams/generate', extra: exam),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space8, vertical: AppTokens.space4),
        decoration: BoxDecoration(
          color: AppTokens.primarySoft,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        ),
        child: Text(label, style: AppTokens.caption.copyWith(color: AppTokens.textPrimary)),
      );
}

/// C. 자료 없음 — 등록·포인트를 자연스럽게 안내. 가상 시험지는 표시하지 않는다.
class _NoExamsCard extends StatelessWidget {
  const _NoExamsCard({required this.schoolName});
  final String schoolName;
  @override
  Widget build(BuildContext context) => LsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.menu_book_outlined, size: AppTokens.iconSize),
            const SizedBox(height: AppTokens.space8),
            Text('$schoolName 시험지가 아직 없어요.', style: AppTokens.cardTitle),
            const SizedBox(height: AppTokens.space8),
            Text(
              '우리 학교 시험지를 처음으로 올려 보세요. 등록한 자료는 다른 친구들도 무료로 보고, '
              '자료 제공에는 포인트 보상이 준비되고 있어요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: AppTokens.space16),
            FilledButton.icon(
              icon: const Icon(Icons.add_a_photo_outlined, size: AppTokens.iconDense),
              label: const Text('시험지 등록하기'),
              onPressed: () => context.push('/lab/school-record/exams/upload'),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────
// D + E. 시험지 등록 · 스캔/보정 (2단계 한 흐름)
// ─────────────────────────────────────────────────────────────────────────

class _ScanPage {
  _ScanPage(this.id, this.role);
  final int id;
  final MaterialRole role; // question | answer
  bool showOriginal = false;
}

class ExamUploadFlowPage extends ConsumerStatefulWidget {
  const ExamUploadFlowPage({super.key});
  @override
  ConsumerState<ExamUploadFlowPage> createState() => _ExamUploadFlowPageState();
}

class _ExamUploadFlowPageState extends ConsumerState<ExamUploadFlowPage> {
  int _step = 0; // 0 = 정보·페이지 추가(D), 1 = 스캔 확인(E)
  int _seq = 0;
  bool _saving = false;

  // 프로필 자동 채움(검수판은 예시). production은 프로필에서 학교·학년 주입.
  int? _year = 2025;
  int? _grade = 1;
  int? _semester = 1;
  ExamType _type = ExamType.midterm;
  final TextEditingController _subject = TextEditingController();

  final List<_ScanPage> _pages = <_ScanPage>[];
  bool get _hasAnswer => _pages.any((p) => p.role == MaterialRole.answer);
  int get _questionCount => _pages.where((p) => p.role == MaterialRole.question).length;

  @override
  void dispose() {
    _subject.dispose();
    super.dispose();
  }

  void _addPages(MaterialRole role, int n) {
    setState(() {
      for (var i = 0; i < n; i++) {
        _pages.add(_ScanPage(++_seq, role));
      }
    });
  }

  Future<void> _submit() async {
    setState(() => _saving = true);
    final repo = ref.read(examBankRepositoryProvider);
    try {
      final upload = await repo.upload(
        requestId: _requestId(),
        metadata: UploadMetadata(
          subjectLabel: _subject.text.trim().isEmpty ? '과목 미지정' : _subject.text.trim(),
          schoolCode: kExampleSchoolCode,
          schoolName: kExampleSchoolName,
          academicYear: _year,
          grade: _grade,
          semester: _semester,
          examType: _type,
          examName: '${_semester ?? ''}학기 ${_type.label}',
        ),
        questionPageCount: _questionCount,
        answerPageCount: _pages.where((p) => p.role == MaterialRole.answer).length,
      );
      ref.invalidate(myUploadsProvider);
      ref.invalidate(pointsBalanceProvider);
      if (!mounted) return;
      context.pushReplacement('/lab/school-record/exams/complete', extra: upload);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is Exception ? '등록하지 못했어요.' : '$e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(
          title: '시험지 등록',
          subtitle: '사진을 찍거나 PDF를 불러오면, 자동으로 깨끗하게 정리해 드려요.',
        ),
        StepProgressBar(
          steps: const ['정보 · 페이지', '스캔 확인', '완료'],
          activeIndex: _step,
        ),
        const SizedBox(height: AppTokens.space16),
        if (_step == 0) ..._infoStep() else ..._scanStep(),
      ],
    );
  }

  // D. 정보 + 페이지 추가
  List<Widget> _infoStep() => [
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('시험 정보', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space4),
              Text('학교·학년은 프로필에서 자동으로 가져와요.', style: AppTokens.caption),
              const SizedBox(height: AppTokens.space12),
              Wrap(
                spacing: AppTokens.space12,
                runSpacing: AppTokens.space8,
                children: [
                  _num('연도', _year, const [2024, 2025], (v) => setState(() => _year = v)),
                  _num('학년', _grade, const [1, 2, 3], (v) => setState(() => _grade = v)),
                  _num('학기', _semester, const [1, 2], (v) => setState(() => _semester = v)),
                  SizedBox(
                    width: 150,
                    child: DropdownButtonFormField<ExamType>(
                      initialValue: _type,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: '시험 유형', isDense: true),
                      items: [
                        for (final t in ExamType.values)
                          DropdownMenuItem(value: t, child: Text(t.label)),
                      ],
                      onChanged: (v) => setState(() => _type = v ?? _type),
                    ),
                  ),
                  SizedBox(
                    width: 312,
                    child: TextField(
                      controller: _subject,
                      decoration: const InputDecoration(
                        labelText: '과목',
                        hintText: '예: 공통수학1',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('시험지 페이지', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space4),
              Text('여러 장을 연속으로 추가할 수 있어요. $_questionCount장 추가됨.',
                  style: AppTokens.caption),
              const SizedBox(height: AppTokens.space12),
              Wrap(
                spacing: AppTokens.space8,
                runSpacing: AppTokens.space8,
                children: [
                  _addBtn(Icons.photo_camera_outlined, '사진 촬영',
                      () => _addPages(MaterialRole.question, 1)),
                  _addBtn(Icons.photo_library_outlined, '사진 불러오기',
                      () => _addPages(MaterialRole.question, 2)),
                  _addBtn(Icons.picture_as_pdf_outlined, 'PDF 불러오기',
                      () => _addPages(MaterialRole.question, 3)),
                ],
              ),
              if (kInternalLabPreview) ...[
                const SizedBox(height: AppTokens.space8),
                Text('검수판에서는 예시 페이지가 추가돼요. 실제 촬영은 기기 카메라를 사용해요.',
                    style: AppTokens.caption.copyWith(color: AppTokens.primaryInk)),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        FilledButton(
          onPressed: _questionCount == 0 ? null : () => setState(() => _step = 1),
          child: const Text('다음: 스캔 확인'),
        ),
      ];

  // E. 스캔/보정 확인
  List<Widget> _scanStep() => [
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('자동 보정 결과', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space4),
              Text('문서 영역·기울기·밝기를 자동으로 정리했어요. 순서를 바꾸거나 다시 찍을 수 있어요.',
                  style: AppTokens.caption),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (oldI, newI) => setState(() {
            final p = _pages.removeAt(oldI);
            _pages.insert(newI, p);
          }),
          children: [
            for (var i = 0; i < _pages.length; i++)
              _ScanTile(
                key: ValueKey(_pages[i].id),
                index: i,
                page: _pages[i],
                onDelete: () => setState(() => _pages.removeAt(i)),
                onToggleOriginal: () =>
                    setState(() => _pages[i].showOriginal = !_pages[i].showOriginal),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        OutlinedButton.icon(
          icon: const Icon(Icons.fact_check_outlined, size: AppTokens.iconDense),
          label: Text(_hasAnswer ? '정답지 페이지 추가' : '정답지 등록 (선택)'),
          onPressed: () => _addPages(MaterialRole.answer, 1),
        ),
        const SizedBox(height: AppTokens.space16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _saving ? null : () => setState(() => _step = 0),
                child: const Text('이전'),
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: FilledButton(
                onPressed: _saving || _questionCount == 0 ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('등록하기'),
              ),
            ),
          ],
        ),
      ];

  Widget _num(String label, int? v, List<int> opts, ValueChanged<int?> on) => SizedBox(
        width: 92,
        child: DropdownButtonFormField<int>(
          initialValue: v,
          isExpanded: true,
          decoration: InputDecoration(labelText: label, isDense: true),
          items: [for (final o in opts) DropdownMenuItem(value: o, child: Text('$o'))],
          onChanged: on,
        ),
      );

  Widget _addBtn(IconData icon, String label, VoidCallback onTap) => OutlinedButton.icon(
        icon: Icon(icon, size: AppTokens.iconDense),
        label: Text(label),
        onPressed: onTap,
      );
}

class _ScanTile extends StatelessWidget {
  const _ScanTile({
    required this.index,
    required this.page,
    required this.onDelete,
    required this.onToggleOriginal,
    super.key,
  });
  final int index;
  final _ScanPage page;
  final VoidCallback onDelete;
  final VoidCallback onToggleOriginal;

  @override
  Widget build(BuildContext context) {
    final isAnswer = page.role == MaterialRole.answer;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: LsCard(
        level: LsSurfaceLevel.nested,
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              child: const Icon(Icons.drag_handle, size: AppTokens.iconDense),
            ),
            const SizedBox(width: AppTokens.space12),
            Container(
              width: 44,
              height: 56,
              decoration: BoxDecoration(
                color: page.showOriginal ? AppTokens.primarySoft : AppTokens.background,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                border: Border.all(color: AppTokens.cardBorder),
              ),
              child: Icon(
                isAnswer ? Icons.fact_check_outlined : Icons.description_outlined,
                size: AppTokens.iconDense,
                color: AppTokens.textSecondary,
              ),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${isAnswer ? '정답지' : '시험지'} 페이지 ${index + 1}',
                      style: AppTokens.cardTitle),
                  const SizedBox(height: 2),
                  Text(page.showOriginal ? '원본 보기' : '자동 보정됨',
                      style: AppTokens.caption),
                ],
              ),
            ),
            IconButton(
              tooltip: page.showOriginal ? '보정본' : '원본',
              icon: Icon(page.showOriginal ? Icons.auto_fix_high : Icons.image_outlined,
                  size: AppTokens.iconDense),
              onPressed: onToggleOriginal,
            ),
            IconButton(
              tooltip: '삭제',
              icon: const Icon(Icons.delete_outline, size: AppTokens.iconDense),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// F. 등록 완료 · 포인트
// ─────────────────────────────────────────────────────────────────────────

class UploadCompletePage extends ConsumerWidget {
  const UploadCompletePage({required this.upload, super.key});
  final Upload upload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(pointsBalanceProvider);
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(title: '등록 완료'),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.check_circle_outline,
                  size: AppTokens.iconSize, color: AppTokens.success),
              const SizedBox(height: AppTokens.space8),
              Text('시험지를 등록했어요. 고마워요!', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space8),
              Text(
                '${upload.schoolName} · ${upload.examName} · ${upload.pageCount}장'
                '${upload.hasAnswerSheet ? ' · 정답지 포함' : ''}',
                style: AppTokens.secondary,
              ),
              const SizedBox(height: AppTokens.space4),
              Text('확인이 끝나면 다른 친구들이 무료로 볼 수 있어요.', style: AppTokens.caption),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('포인트', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space8),
              _RewardRow(rewardState: upload.rewardState),
              const Divider(height: AppTokens.space24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('보유 포인트', style: AppTokens.secondary),
                  balance.when(
                    loading: () => const Text('…'),
                    error: (_, __) => const Text('확인 필요'),
                    data: (b) => Text(
                      b.confirmed && b.balance != null ? '${b.balance}P' : '정책 확정 후 반영',
                      style: AppTokens.cardTitle,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        OutlinedButton(
          onPressed: () => context.push('/lab/school-record/exams/mine'),
          child: const Text('나의 제공 자료 보기'),
        ),
        const SizedBox(height: AppTokens.space8),
        TextButton(
          onPressed: () => context.go('/lab/school-record/exams'),
          child: const Text('학교별 기출로 돌아가기'),
        ),
      ],
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({required this.rewardState});
  final RewardState rewardState;
  @override
  Widget build(BuildContext context) {
    final (text, detail) = switch (rewardState) {
      RewardState.pending => ('지급 예정', '자료 확인이 끝나면 포인트가 지급돼요. 지급량은 정책 확정 후 안내돼요.'),
      RewardState.awarded => ('지급 완료', '자료 제공 포인트가 적립됐어요.'),
      RewardState.reversed => ('회수됨', '자료가 기준에 맞지 않아 포인트가 회수됐어요.'),
      RewardState.notEligible => ('확인 중', '아직 지급 대상이 아니에요. 확인 후 안내해 드릴게요.'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: AppTokens.cardTitle.copyWith(color: AppTokens.primaryInk)),
        const SizedBox(height: 2),
        Text(detail, style: AppTokens.caption),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// G. 시험지 상세 · 열람
// ─────────────────────────────────────────────────────────────────────────

class ExamDetailPage extends StatelessWidget {
  const ExamDetailPage({required this.exam, super.key});
  final Exam exam;

  @override
  Widget build(BuildContext context) {
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        AppHeader(title: exam.examName, subtitle: '${exam.schoolName} · ${exam.subjectLabel}'),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _metaRow('학교', exam.schoolName),
              _metaRow('시험', '${exam.examName} · ${exam.examType.label}'),
              _metaRow('과목', exam.subjectLabel),
              _metaRow('시행', '${exam.academicYear}학년도 · ${exam.termLabel}'),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('자료', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space4),
              Text('열람과 다운로드는 무료예요.', style: AppTokens.caption),
              const SizedBox(height: AppTokens.space12),
              _DocRow(label: '시험지', available: exam.hasQuestion),
              if (exam.hasAnswer) _DocRow(label: '정답', available: true),
              if (exam.hasExplanation) _DocRow(label: '해설', available: true),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        FilledButton.icon(
          icon: const Icon(Icons.auto_awesome_outlined, size: AppTokens.iconDense),
          label: const Text('응용 문제 만들기'),
          onPressed: () => context.push('/lab/school-record/exams/generate', extra: exam),
        ),
      ],
    );
  }

  Widget _metaRow(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 64, child: Text(k, style: AppTokens.caption)),
            Expanded(child: Text(v, style: AppTokens.body)),
          ],
        ),
      );
}

class _DocRow extends StatelessWidget {
  const _DocRow({required this.label, required this.available});
  final String label;
  final bool available;
  @override
  Widget build(BuildContext context) {
    // 실제 PDF는 Backend가 제공하며, 기존 PdfViewer를 재사용한다. Backend 미연동
    // 동안에는 가짜 PDF를 보여주지 않고 '연동 후 제공'으로 명확히 구분한다.
    final enabled = available && !kInternalLabPreview;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space4),
      child: Row(
        children: [
          const Icon(Icons.picture_as_pdf_outlined, size: AppTokens.iconDense),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$label PDF', style: AppTokens.body),
                if (!available)
                  Text('아직 없음', style: AppTokens.caption)
                else if (kInternalLabPreview)
                  Text('Backend 연동 후 열람 가능 (검수용)', style: AppTokens.caption),
              ],
            ),
          ),
          TextButton(
            onPressed: enabled ? () {} : null,
            child: const Text('열람'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// H + I. AI 응용 문제 설정 · 생성 결과
// ─────────────────────────────────────────────────────────────────────────

class GenerationSetupPage extends ConsumerStatefulWidget {
  const GenerationSetupPage({required this.exam, super.key});
  final Exam exam;
  @override
  ConsumerState<GenerationSetupPage> createState() => _GenerationSetupPageState();
}

class _GenerationSetupPageState extends ConsumerState<GenerationSetupPage> {
  Difficulty _difficulty = Difficulty.standard;
  int _count = 10;
  final TextEditingController _range = TextEditingController();
  bool _starting = false;

  @override
  void dispose() {
    _range.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    final repo = ref.read(examBankRepositoryProvider);
    try {
      final quote = await repo.quote(examId: widget.exam.id, difficulty: _difficulty);
      final job = await repo.requestGeneration(
        requestId: _requestId(),
        quoteId: quote.quoteId,
        spec: GenerationSpec(
          sourceExamId: widget.exam.id,
          subjectLabel: widget.exam.subjectLabel,
          difficulty: _difficulty,
          questionCount: _count,
          rangeDescription: _range.text.trim().isEmpty ? null : _range.text.trim(),
        ),
      );
      ref.invalidate(myGenerationsProvider);
      if (!mounted) return;
      context.pushReplacement('/lab/school-record/exams/result', extra: job);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _starting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e is Exception ? '시작하지 못했어요.' : '$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(
          title: 'AI 응용 문제 만들기',
          subtitle: '몇 가지만 고르면, 이 시험지를 바탕으로 비슷한 문제를 만들어 드려요.',
        ),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('기준 시험지', style: AppTokens.caption),
              const SizedBox(height: 2),
              Text('${widget.exam.examName} · ${widget.exam.subjectLabel}',
                  style: AppTokens.cardTitle),
              Text('${widget.exam.academicYear}학년도 · ${widget.exam.termLabel}',
                  style: AppTokens.caption),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('난이도', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space8),
              SegmentedButton<Difficulty>(
                segments: const [
                  ButtonSegment(value: Difficulty.basic, label: Text('기본')),
                  ButtonSegment(value: Difficulty.standard, label: Text('실전')),
                  ButtonSegment(value: Difficulty.advanced, label: Text('심화')),
                ],
                selected: {_difficulty},
                onSelectionChanged: (s) => setState(() => _difficulty = s.first),
              ),
              const SizedBox(height: AppTokens.space16),
              Text('문항 수', style: AppTokens.cardTitle),
              const SizedBox(height: AppTokens.space8),
              Wrap(
                spacing: AppTokens.space8,
                children: [
                  for (final n in const [5, 10, 20])
                    ChoiceChip(
                      label: Text('$n문항'),
                      selected: _count == n,
                      onSelected: (_) => setState(() => _count = n),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.space16),
              TextField(
                controller: _range,
                decoration: const InputDecoration(
                  labelText: '시험 범위 (선택)',
                  hintText: '예: 1~3단원',
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        const _FreePremiumNote(),
        const SizedBox(height: AppTokens.space16),
        FilledButton(
          onPressed: _starting ? null : _start,
          child: _starting
              ? const SizedBox(
                  height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('응용 문제 만들기'),
        ),
      ],
    );
  }
}

class _FreePremiumNote extends StatelessWidget {
  const _FreePremiumNote();
  @override
  Widget build(BuildContext context) => LsCard(
        level: LsSurfaceLevel.nested,
        child: Row(
          children: [
            const Icon(Icons.info_outline, size: AppTokens.iconDense),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Text(
                '시험지 검색·열람·다운로드는 무료예요. AI 응용 문제는 앞으로 구독 또는 '
                '자료 기여 포인트로 이용해요. 가격·포인트는 아직 확정되지 않았어요.',
                style: AppTokens.caption,
              ),
            ),
          ],
        ),
      );
}

/// I. 생성 결과. 진행 중에는 job_status를 폴링하고, 완료되면 다운로드를 제공한다.
class GenerationResultPage extends ConsumerStatefulWidget {
  const GenerationResultPage({required this.job, super.key});
  final Job job;
  @override
  ConsumerState<GenerationResultPage> createState() => _GenerationResultPageState();
}

class _GenerationResultPageState extends ConsumerState<GenerationResultPage> {
  late Job _job = widget.job;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    if (!_job.state.isTerminal) _poll();
  }

  Future<void> _poll() async {
    if (_polling) return;
    _polling = true;
    final repo = ref.read(examBankRepositoryProvider);
    while (mounted && !_job.state.isTerminal) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      try {
        final next = await repo.jobStatus(_job.id);
        if (!mounted) return;
        setState(() => _job = next);
      } on Object {
        break;
      }
    }
    ref.invalidate(myGenerationsProvider);
    _polling = false;
  }

  @override
  Widget build(BuildContext context) {
    final done = _job.state == JobState.succeeded;
    final failed = _job.state == JobState.failed || _job.state == JobState.cancelled;
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(title: 'AI 응용 문제'),
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!done && !failed) ...[
                Text('문제를 만들고 있어요…', style: AppTokens.cardTitle),
                const SizedBox(height: AppTokens.space12),
                LinearProgressIndicator(value: _job.progress),
                const SizedBox(height: AppTokens.space8),
                Text(
                  _job.totalUnits == null
                      ? '잠시만 기다려 주세요.'
                      : '${_job.completedUnits}/${_job.totalUnits}문항',
                  style: AppTokens.caption,
                ),
              ] else if (failed) ...[
                Text('생성하지 못했어요.', style: AppTokens.cardTitle),
                const SizedBox(height: AppTokens.space8),
                Text('잠시 후 다시 시도해 주세요.', style: AppTokens.secondary),
              ] else ...[
                const Icon(Icons.check_circle_outline,
                    size: AppTokens.iconSize, color: AppTokens.success),
                const SizedBox(height: AppTokens.space8),
                Text('응용 문제가 준비됐어요.', style: AppTokens.cardTitle),
                const SizedBox(height: AppTokens.space4),
                Text('${_job.questionCount ?? ''}문항 · ${_job.difficulty?.label ?? ''} · A4 인쇄용 PDF',
                    style: AppTokens.caption),
              ],
            ],
          ),
        ),
        if (done) ...[
          const SizedBox(height: AppTokens.space16),
          _DownloadRow(label: '문제지 다운로드', available: _job.hasQuestionSheet),
          const SizedBox(height: AppTokens.space8),
          _DownloadRow(label: '정답·해설 다운로드', available: _job.hasAnswerSheet),
          const SizedBox(height: AppTokens.space16),
          OutlinedButton(
            onPressed: () => context.push('/lab/school-record/exams/mine'),
            child: const Text('나의 응용 문제 보기'),
          ),
        ],
      ],
    );
  }
}

class _DownloadRow extends StatelessWidget {
  const _DownloadRow({required this.label, required this.available});
  final String label;
  final bool available;
  @override
  Widget build(BuildContext context) {
    final enabled = available && !kInternalLabPreview;
    return LsCard(
      level: LsSurfaceLevel.nested,
      child: Row(
        children: [
          const Icon(Icons.download_outlined, size: AppTokens.iconDense),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTokens.body),
                if (kInternalLabPreview)
                  Text('Backend 연동 후 다운로드 가능 (검수용)', style: AppTokens.caption),
              ],
            ),
          ),
          FilledButton(
            onPressed: enabled ? () {} : null,
            child: const Text('PDF'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// J. 나의 제공 자료 · 응용 문제
// ─────────────────────────────────────────────────────────────────────────

class MyContributionsPage extends ConsumerWidget {
  const MyContributionsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uploads = ref.watch(myUploadsProvider);
    final jobs = ref.watch(myGenerationsProvider);
    final balance = ref.watch(pointsBalanceProvider);
    return ShellPage(
      children: [
        if (kInternalLabPreview) const PreviewExampleBanner(),
        const AppHeader(title: '나의 자료 · 응용 문제'),
        LsCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('보유 포인트', style: AppTokens.secondary),
              balance.when(
                loading: () => const Text('…'),
                error: (_, __) => const Text('확인 필요'),
                data: (b) => Text(
                  b.confirmed && b.balance != null ? '${b.balance}P' : '정책 확정 후 반영',
                  style: AppTokens.cardTitle,
                ),
              ),
            ],
          ),
        ),
        SectionHeader('제공한 자료'),
        uploads.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (items) => items.isEmpty
              ? const EmptyState('아직 제공한 자료가 없어요.')
              : Column(
                  children: [for (final u in items) _UploadRow(upload: u)],
                ),
        ),
        SectionHeader('나의 응용 문제'),
        jobs.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (items) {
            final done = items.where((j) => j.state == JobState.succeeded).toList();
            return done.isEmpty
                ? const EmptyState('아직 만든 응용 문제가 없어요.')
                : Column(children: [for (final j in done) _JobRow(job: j)]);
          },
        ),
      ],
    );
  }
}

class _UploadRow extends StatelessWidget {
  const _UploadRow({required this.upload});
  final Upload upload;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.space8),
        child: LsCard(
          level: LsSurfaceLevel.nested,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${upload.examName} · ${upload.subjectLabel}',
                        style: AppTokens.cardTitle),
                    const SizedBox(height: 2),
                    Text('${upload.schoolName} · ${upload.pageCount}장', style: AppTokens.caption),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(upload.statusLabel, style: AppTokens.caption),
                  Text(upload.rewardState.label,
                      style: AppTokens.caption.copyWith(color: AppTokens.primaryInk)),
                ],
              ),
            ],
          ),
        ),
      );
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.job});
  final Job job;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppTokens.space8),
        child: LsCard(
          level: LsSurfaceLevel.nested,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(job.title ?? '응용 문제', style: AppTokens.cardTitle),
                    const SizedBox(height: 2),
                    Text('${job.questionCount ?? ''}문항 · ${job.difficulty?.label ?? ''}',
                        style: AppTokens.caption),
                  ],
                ),
              ),
              TextButton(
                onPressed: () =>
                    context.push('/lab/school-record/exams/result', extra: job),
                child: const Text('열기'),
              ),
            ],
          ),
        ),
      );
}

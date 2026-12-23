import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../school/presentation/school_search_picker.dart';

import 'package:go_router/go_router.dart';

import 'internal_grades.dart';
import 'grade_home_page.dart';
import 'grade_explorer.dart';
import 'lab_presentation.dart';
import 'learning_insights_page.dart';
import 'grade_batch_page.dart';
import '../universities/application/university_providers.dart';
import '../internal_admissions/admission_repository.dart';
import '../internal_admissions/admission_pages.dart';
import 'learning_overview_card.dart';
export 'grade_home_page.dart' show GradeHome;

const internalLabEnabled = bool.fromEnvironment('INTERNAL_LAB_ENABLED');

final internalCapabilitiesProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
      if (!internalLabEnabled) return {};
      final client = ref.watch(supabaseClientProvider);
      if (client == null) return {};
      final result = await client.rpc<Map<String, dynamic>>(
        'internal_lab_capabilities',
      );
      return result;
    });

final internalGradeRepositoryProvider = Provider.autoDispose<GradeRepository>((
  ref,
) {
  ref.watch(authStateProvider.select((value) => value.value?.userId));
  final repository = SupabaseGradeRepository(
    ref.watch(supabaseClientProvider)!,
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final internalAdmissionRepositoryProvider =
    Provider.autoDispose<AdmissionRepository>((ref) {
      ref.watch(authStateProvider.select((value) => value.value?.userId));
      final repository = ServerAdmissionRepository.production(
        ref.watch(supabaseClientProvider)!,
        serviceUrl: const String.fromEnvironment('INTERNAL_ADMISSIONS_API_URL'),
      );
      ref.onDispose(repository.dispose);
      return repository;
    });

String gradeSchemeLabel(Object? scheme) => switch (scheme) {
  'rank5' => '5등급제',
  'rank9' => '9등급제',
  'pass' => '이수 여부(P)',
  'ungraded' => '등급 미기재',
  _ => '성취도 전용',
};

String gradeSaveError(Object failure) {
  final text = failure.toString();
  const messages = {
    'OCR_SOURCE_DUPLICATE': '이미 등록한 성적표의 과목이 있어요. 저장된 성적을 확인해 주세요.',
    'TERM_IDENTITY_IMMUTABLE':
        '저장한 성적의 학년도·학년·학기는 바꿀 수 없어요. 다른 학기 성적은 새로 입력해 주세요.',
    'ACADEMIC_CONTEXT': '입학 연도·학년도·학년·학기·학교를 확인해 주세요.',
    'UNSUPPORTED_CURRICULUM': '교육과정은 성적표에 따라 2015 또는 2022로 입력해 주세요.',
    'COHORT_REVIEW_REQUIRED': '입학 연도와 교육과정이 맞지 않아요. 성적표의 당시 정보를 확인해 주세요.',
    'SCHEME_CONTEXT': '2022 교육과정은 5등급, 2015 교육과정은 9등급 기록을 확인해 주세요.',
    'GRADE_RANGE': '석차등급은 5등급제에서 1~5, 9등급제에서 1~9의 정수로 입력해 주세요.',
    'WEIGHT_AMBIGUOUS': '학점과 이수단위 중 성적표에 있는 한 항목만 입력해 주세요.',
    'NUMERIC_RANGE': '점수·학점은 소수 둘째 자리까지 입력하세요. 학점·이수단위·만점은 0보다 커야 해요.',
    'SCORE_RANGE': '원점수가 만점보다 커요. 성적표를 다시 확인해 주세요.',
    'DISTRIBUTION': '성취도 분포의 항목과 합계를 성적표와 대조해 주세요.',
    'ENROLLMENT_RANGE': '수강자 수는 1명 이상의 정수로 입력해 주세요.',
    'ACHIEVEMENT': '이 과목에 기재된 성취도 범위를 확인해 주세요.',
    'EXCEPTION_EVIDENCE_REQUIRED':
        '예외 기재 확인이 필요해요. 상세 입력에서 실제 학교 확인 근거를 적어 주세요.',
    'RECORDING_CONTEXT': '상세 입력의 자료 종류·운영 방식·기재 근거를 확인해 주세요.',
    'REPLACEMENT': '재이수·대체이수의 대상 성적과 상태를 확인해 주세요.',
    'COMPLETION_FIELDS_NOT_RECORDED':
        '미수강 또는 학생부 미이수 기록에는 점수·학점·성취도·P를 입력하지 않아요. 해당 항목을 비워 주세요.',
    'PROFILE': '과목 기재 유형과 평가체계를 함께 확인해 주세요.',
    'COMPLETION': '이수 상태·P 표시·취득 학점을 성적표와 대조해 주세요.',
    'FIELD_NOT_APPLICABLE': '이 교육과정·평가체계에 기재하지 않는 값이 있어요. 상세 입력을 확인해 주세요.',
    'REVISION_CONFLICT':
        '다른 기기에서 수정한 성적이에요. 입력값은 유지했어요. 목록으로 돌아가 새 기록을 확인해 주세요.',
    'ACCOUNT_CHANGED': '계정이 변경되었어요. 다시 진입해 주세요.',
  };
  for (final item in messages.entries) {
    if (text.contains(item.key)) return item.value;
  }
  return '저장하지 못했어요. 입력값은 유지했어요. 연결과 평가 항목을 확인하고 다시 시도해 주세요.';
}

class InternalLabEntry extends ConsumerWidget {
  const InternalLabEntry({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final client = ref.watch(supabaseClientProvider);
    final caps = ref.watch(internalCapabilitiesProvider);
    if (caps.isLoading) return const Center(child: CircularProgressIndicator());
    final enabled = caps.value ?? const <String, dynamic>{};
    if (!internalLabEnabled || enabled['grades'] != true) {
      return const Center(child: Text('내신 LAB 서비스를 준비하고 있어요.'));
    }
    if (auth.isLoading) return const Center(child: CircularProgressIndicator());
    if (auth.hasError || client == null) {
      return const Center(child: Text('로그인 상태를 확인하지 못했어요. 잠시 후 다시 시도해 주세요.'));
    }
    if (auth.value?.userId == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('개인 성적을 관리하려면 로그인해 주세요.'),
            TextButton(
              onPressed: () => context.go('/my'),
              child: const Text('MY에서 로그인'),
            ),
          ],
        ),
      );
    }
    final targets = ref.watch(interestedUniversitiesProvider);
    return GradeHome(
      targetSummary: targets.hasError
          ? '목표 정보를 불러오지 못했어요.'
          : targets.isLoading
          ? '목표 정보를 확인하고 있어요.'
          : targets.value?.isNotEmpty == true
          ? targets.value!.map((item) => item.displayLabel).join(' · ')
          : null,
      targetPage: enabled['targets'] != true
          ? null
          : AdmissionGoalsPage(
              analysisEnabled:
                  enabled['admissions_analysis'] == true &&
                  const String.fromEnvironment('INTERNAL_ADMISSIONS_API_URL')
                      .startsWith('https://'),
              repository: ref.watch(internalAdmissionRepositoryProvider),
              grades: ref.watch(internalGradeRepositoryProvider),
            ),
      learningSummary: enabled['personal_insights'] != true
          ? null
          : LearningOverviewCard(
              compact: true,
              repository: ref.watch(internalGradeRepositoryProvider),
            ),
      key: ValueKey(auth.value!.userId),
      repository: ref.watch(internalGradeRepositoryProvider),
      studyInsights: enabled['personal_insights'] != true
          ? null
          : LearningInsightsPage(
              repository: ref.watch(internalGradeRepositoryProvider),
            ),
    );
  }
}

class GradeRecordsPage extends ConsumerStatefulWidget {
  const GradeRecordsPage({
    super.key,
    required this.repository,
    this.schoolExams,
  });
  final GradeRepository repository;
  final Widget? schoolExams;
  @override
  ConsumerState<GradeRecordsPage> createState() => _GradeRecordsState();
}

class _GradeRecordsState extends ConsumerState<GradeRecordsPage> {
  List<GradeCourse> rows = [];
  bool busy = true, accountInvalidated = false;
  int generation = 0;
  String? error, selectedTerm;
  bool get sessionValid {
    if (accountInvalidated) return false;
    if (widget.repository is! SupabaseGradeRepository) return true;
    final auth = ref.read(authStateProvider);
    return !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner;
  }

  @override
  void didUpdateWidget(covariant GradeRecordsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      rows = [];
      selectedTerm = null;
      accountInvalidated = false;
      refresh();
    }
  }

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    final current = ++generation;
    final repository = widget.repository;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final next = await repository.list();
      if (mounted && current == generation && sessionValid) {
        next.sort((a, b) => termKey(b).compareTo(termKey(a)));
        setState(() {
          rows = next;
          if (!rows.any((r) => termKey(r) == selectedTerm)) selectedTerm = null;
        });
      }
    } catch (_) {
      if (mounted && current == generation && sessionValid) {
        setState(() => error = '성적을 불러오지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
      }
    } finally {
      if (mounted && current == generation) setState(() => busy = false);
    }
  }

  Future<void> edit([GradeCourse? course]) async {
    if (!sessionValid) return;
    final repository = widget.repository;
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => course == null
            ? GradeBatchPage(repository: repository)
            : GradeEditor(repository: repository, course: course),
      ),
    );
    if (mounted) await refresh();
  }

  String termKey(GradeCourse row) =>
      '${row.context['academic_year']}:${row.context['grade']}:${row.context['semester']}';
  String termLabel(String key) {
    final p = key.split(':');
    return '${p[0]}학년도 · ${p[1]}학년 ${p[2]}학기';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository is SupabaseGradeRepository) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
    }
    if (!sessionValid) {
      accountInvalidated = true;
      return const Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.'));
    }
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(LabSpace.page),
        children: [
          Text('내신 LAB', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('학기를 선택해 성적을 관리해요.', style: AppTokens.secondary),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: busy ? null : () => edit(),
            icon: const Icon(Icons.add),
            label: const Text('성적 입력'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: busy
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          GradeAnalysis(repository: widget.repository),
                    ),
                  ),
            child: const Text('성적 분석'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: widget.schoolExams == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => widget.schoolExams!,
                    ),
                  ),
            child: Text(
              widget.schoolExams == null
                  ? '우리 학교 기출문제 · 준비 중'
                  : '우리 학교 기출문제 · 업로드',
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  '학기별 성적',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: '성적 새로고침',
                onPressed: busy ? null : refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          if (rows.isNotEmpty) ...[
            Text(
              '입력 ${rows.length}과목 · 기록한 학기 ${rows.map(termKey).toSet().length}개',
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('term-filter-$selectedTerm'),
              initialValue: selectedTerm ?? 'all',
              isExpanded: true,
              decoration: const InputDecoration(labelText: '조회할 학기'),
              items: [
                const DropdownMenuItem(value: 'all', child: Text('전체 학기')),
                for (final key in rows.map(termKey).toSet())
                  DropdownMenuItem(value: key, child: Text(termLabel(key))),
              ],
              onChanged: (value) =>
                  setState(() => selectedTerm = value == 'all' ? null : value),
            ),
            const SizedBox(height: 12),
          ],
          if (busy) const LinearProgressIndicator(),
          if (error != null) ...[
            Text(error!),
            TextButton(onPressed: refresh, child: const Text('다시 시도')),
          ],
          if (!busy && error == null && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('아직 입력한 성적이 없어요. 아는 항목부터 입력해 주세요.'),
            ),
          for (final row in rows.where(
            (r) => selectedTerm == null || termKey(r) == selectedTerm,
          ))
            Card(
              child: ListTile(
                isThreeLine: true,
                title: Text(row.values['subject_name']?.toString() ?? '과목'),
                subtitle: Text(
                  "${row.context['academic_year']}학년도 · ${row.context['grade']}학년 ${row.context['semester']}학기\n${gradeSchemeLabel(row.values['scheme'])} · ${row.values['rank_grade'] ?? row.values['achievement'] ?? row.values['completion_mark'] ?? '미입력'}",
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => edit(row),
              ),
            ),
        ],
      ),
    );
  }
}

class GradeEditor extends ConsumerStatefulWidget {
  const GradeEditor({
    super.key,
    required this.repository,
    this.course,
    this.initialValues,
  });
  final GradeRepository repository;
  final GradeCourse? course;

  /// Only explicitly reviewed typed values; never raw OCR or image bytes.
  final Map<String, dynamic>? initialValues;
  @override
  ConsumerState<GradeEditor> createState() => _GradeEditorState();
}

class _GradeEditorState extends ConsumerState<GradeEditor> {
  static const _fieldGap = AppTokens.space20;

  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  late String id;
  String request = const Uuid().v4();
  String scheme = 'rank5', group = '국어', category = 'general';
  bool busy = false, detail = false, accountInvalidated = false;
  bool get sessionValid {
    if (accountInvalidated) return false;
    if (widget.repository is! SupabaseGradeRepository) return true;
    final auth = ref.read(authStateProvider);
    return !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner;
  }

  void changed() => request = const Uuid().v4();
  String? error,
      office,
      school,
      courseProfile,
      completionStatus,
      completionMark;
  String? delivery, documentKind, replacementCourse;
  Future<List<GradeCourse>>? replacementChoices;
  static const labels = {
    'exception_evidence': '예외 기재 확인 근거',
    'earned_credits': '실제 취득 학점',
    'entry_year': '입학 연도',
    'academic_year': '학년도',
    'grade': '학년',
    'semester': '학기',
    'curriculum': '교육과정 (예: 2022)',
    'subject_name': '과목명',
    'credits': '학점',
    'units': '이수단위',
    'rank_grade': '석차등급',
    'achievement': '성취도',
    'raw_score': '원점수',
    'maximum_score': '만점',
    'mean': '과목 평균',
    'stddev': '표준편차',
    'enrollment_count': '수강자 수',
    'distribution_A': '성취도 A 비율 (%)',
    'distribution_B': '성취도 B 비율 (%)',
    'distribution_C': '성취도 C 비율 (%)',
    'distribution_D': '성취도 D 비율 (%)',
    'distribution_E': '성취도 E 비율 (%)',
  };
  @override
  void initState() {
    super.initState();
    final c = widget.course;
    final initial = c?.values ?? widget.initialValues ?? <String, dynamic>{};
    id = c?.id ?? const Uuid().v4();
    for (final key in labels.keys) {
      Object? initialValue = c?.context[key] ?? initial[key];
      if (key.startsWith('distribution_')) {
        initialValue =
            (initial['achievement_distribution'] as Map?)?[key.substring(13)];
      }
      if (key == 'exception_evidence') {
        initialValue = (initial['recording_context'] as Map?)?[key];
      }
      fields[key] = TextEditingController(
        text: (initialValue ?? '').toString(),
      );
    }
    scheme = initial['scheme'] as String? ?? 'rank5';
    group = initial['subject_group'] as String? ?? '국어';
    category = initial['category'] as String? ?? 'general';
    courseProfile = initial['course_profile'] as String?;
    completionStatus = initial['completion_status'] as String?;
    completionMark = initial['completion_mark'] as String?;
    delivery = (initial['recording_context'] as Map?)?['delivery'] as String?;
    documentKind =
        (initial['recording_context'] as Map?)?['document_kind'] as String?;
    replacementCourse = initial['replaces_course_key'] as String?;
    if (['retaken', 'substituted'].contains(completionStatus)) {
      replacementChoices = widget.repository.list();
    }
    office = c?.context['school_office'] as String?;
    school = c?.context['school_code'] as String?;
  }

  @override
  void dispose() {
    for (final f in fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  Widget field(String key, {bool required = false, bool numeric = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: _fieldGap),
        child: TextFormField(
          key: ValueKey(key),
          controller: fields[key],
          enabled: !busy && !(widget.course != null && key == 'academic_year'),
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          decoration: InputDecoration(labelText: labels[key]),
          validator: (v) {
            if (required && (v ?? '').trim().isEmpty) return '입력해 주세요.';
            if (numeric &&
                (v ?? '').trim().isNotEmpty &&
                (num.tryParse(v!) == null || !num.parse(v).isFinite)) {
              return '유효한 숫자를 입력해 주세요.';
            }
            return null;
          },
        ),
      );
  Object? value(String key, {bool text = false}) {
    final s = fields[key]!.text.trim();
    return s.isEmpty
        ? null
        : text
        ? s
        : num.parse(s);
  }

  Future<void> save({bool another = false}) async {
    if (!sessionValid || busy || !form.currentState!.validate()) return;
    if (office == null || school == null) {
      setState(() => error = '학교를 다시 선택해 주세요.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.repository.save(
        id: id,
        expectedRevision: widget.course?.revision ?? 0,
        requestId: request,
        context: {
          ...?widget.course?.context,
          for (final k in ['entry_year', 'academic_year', 'grade', 'semester'])
            k: value(k),
          'curriculum': value('curriculum', text: true),
          'school_office': office,
          'school_code': school,
        },
        values: {
          ...?widget.course?.values,
          ...?widget.initialValues,
          'subject_name': value('subject_name', text: true),
          'subject_group': group,
          'category': category,
          'scheme': scheme,
          if (courseProfile != null) 'course_profile': courseProfile,
          if (completionStatus != null) 'completion_status': completionStatus,
          'completion_mark': completionMark,
          'earned_credits': value('earned_credits'),
          'replaces_course_key': replacementCourse,
          if (delivery != null ||
              documentKind != null ||
              fields['exception_evidence']!.text.trim().isNotEmpty ||
              widget.course?.values['recording_context'] != null ||
              widget.initialValues?['recording_context'] != null)
            'recording_context': {
              ...?((widget.course?.values['recording_context'] ??
                      widget.initialValues?['recording_context'])
                  as Map?),
              if (delivery != null) 'delivery': delivery,
              if (documentKind != null) 'document_kind': documentKind,
              'exception_evidence': value('exception_evidence', text: true),
            },
          for (final k in [
            'credits',
            'units',
            'raw_score',
            'maximum_score',
            'mean',
            'enrollment_count',
          ])
            k: value(k),
          'rank_grade': ['rank5', 'rank9'].contains(scheme)
              ? value('rank_grade')
              : null,
          'stddev':
              fields['curriculum']!.text.trim() == '2022' ||
                  scheme == 'achievement'
              ? null
              : value('stddev'),
          'achievement': ['pass', 'ungraded'].contains(scheme)
              ? null
              : value('achievement', text: true),
          'achievement_distribution':
              fields.entries.any(
                (e) =>
                    e.key.startsWith('distribution_') &&
                    e.value.text.trim().isNotEmpty,
              )
              ? {
                  for (final label in ['A', 'B', 'C', 'D', 'E'])
                    if (value('distribution_$label') != null)
                      label: value('distribution_$label'),
                }
              : null,
        },
      );
      if (!mounted || !sessionValid) return;
      if (another) {
        setState(() {
          id = const Uuid().v4();
          request = const Uuid().v4();
          courseProfile = completionStatus = completionMark =
              replacementCourse = null;
          replacementChoices = null;
          for (final k in labels.keys.where(
            (k) => ![
              'entry_year',
              'academic_year',
              'grade',
              'semester',
              'curriculum',
            ].contains(k),
          )) {
            fields[k]!.clear();
          }
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('저장했어요. 다음 과목을 입력해 주세요.')));
      } else {
        Navigator.pop(context, true);
      }
    } catch (failure) {
      if (mounted && sessionValid) {
        setState(() => error = gradeSaveError(failure));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove() async {
    if (!sessionValid || busy) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('성적을 삭제할까요?'),
        content: const Text('이 성적과 정정 기록이 삭제되고 분석에서 제외돼요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted || !sessionValid) return;
    setState(() => busy = true);
    try {
      await widget.repository.remove(
        id: id,
        expectedRevision: widget.course!.revision,
        requestId: const Uuid().v4(),
      );
      if (mounted && sessionValid) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => error = '삭제하지 못했어요. 목록을 새로 불러온 뒤 다시 시도해 주세요.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository is SupabaseGradeRepository) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
    }
    if (!sessionValid) {
      accountInvalidated = true;
      return const Scaffold(
        body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')),
      );
    }
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.course == null ? '성적 입력' : '성적 정정')),
        body: Form(
          key: form,
          onChanged: () => setState(changed),
          child: ListView(
            padding: const EdgeInsets.all(LabSpace.page),
            children: [
              const Text('아는 항목부터 입력하세요.'),
              const SizedBox(height: 16),
              Text(
                '1. 학년 · 학기 선택',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (widget.course != null) const Text('다른 학기는 새 성적으로 등록'),
              for (final k in ['entry_year', 'academic_year'])
                field(k, required: true),
              for (final k in ['grade', 'semester'])
                Padding(
                  padding: const EdgeInsets.only(bottom: _fieldGap),
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(k),
                    initialValue: fields[k]!.text.isEmpty
                        ? null
                        : fields[k]!.text,
                    decoration: InputDecoration(labelText: labels[k]),
                    items: [
                      for (var n = 1; n <= (k == 'grade' ? 3 : 2); n++)
                        DropdownMenuItem(
                          value: '$n',
                          child: Text('$n${k == 'grade' ? '학년' : '학기'}'),
                        ),
                    ],
                    validator: (v) => v == null ? '선택해 주세요.' : null,
                    onChanged: busy || widget.course != null
                        ? null
                        : (v) => setState(() {
                            fields[k]!.text = v!;
                            changed();
                          }),
                  ),
                ),
              field('curriculum', required: true, numeric: false),
              Text('당시 학교: ${school ?? '미선택'}'),
              SchoolSearchPicker(
                enabled: !busy,
                onChanged: (s) {
                  if (!mounted || !sessionValid) return;
                  setState(() {
                    changed();
                    office = s?.officeCode;
                    school = s?.schoolCode;
                  });
                },
              ),
              const Text('성적표에 기재된 학교'),
              const SizedBox(height: 24),
              Text(
                '2. 과목 성적 입력',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: scheme,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '성적표 평가체계'),
                items: const [
                  DropdownMenuItem(value: 'rank5', child: Text('5등급제')),
                  DropdownMenuItem(value: 'rank9', child: Text('9등급제')),
                  DropdownMenuItem(value: 'achievement', child: Text('성취도 전용')),
                  DropdownMenuItem(value: 'pass', child: Text('이수 여부(P)')),
                  DropdownMenuItem(value: 'ungraded', child: Text('등급 미기재')),
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        scheme = v!;
                        changed();
                      }),
              ),
              const SizedBox(height: AppTokens.space12),
              const Text('성적표의 교육과정·평가체계를 선택하세요.'),
              const SizedBox(height: LabSpace.field),
              DropdownButtonFormField<String>(
                initialValue: group,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '교과'),
                items: [
                  for (final g in <String>{
                    '국어',
                    '영어',
                    '수학',
                    '사회',
                    '과학',
                    '기타',
                    group,
                  })
                    DropdownMenuItem(value: g, child: Text(g)),
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        group = v!;
                        changed();
                      }),
              ),
              const SizedBox(height: _fieldGap),
              DropdownButtonFormField<String>(
                initialValue: category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '과목 구분'),
                items: const [
                  DropdownMenuItem(value: 'general', child: Text('공통·일반')),
                  DropdownMenuItem(value: 'career', child: Text('진로선택')),
                  DropdownMenuItem(value: 'convergence', child: Text('융합선택')),
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        category = v!;
                        changed();
                      }),
              ),
              const SizedBox(height: _fieldGap),
              field('subject_name', required: true, numeric: false),
              const Text('학점 또는 이수단위 중 성적표에 있는 한 항목만 입력하세요.'),
              const SizedBox(height: LabSpace.field),
              field('credits'),
              field('units'),
              if (scheme == 'rank5' || scheme == 'rank9') ...[
                Text(scheme == 'rank5' ? '5등급제 · 1~5등급' : '9등급제 · 1~9등급'),
                const SizedBox(height: LabSpace.field),
                field('rank_grade'),
              ],
              if (!['pass', 'ungraded'].contains(scheme))
                field('achievement', numeric: false),
              DropdownButtonFormField<String>(
                key: const ValueKey('course_profile'),
                initialValue: courseProfile,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '과목 기재 유형'),
                items: [
                  for (final e in const {
                    'standard': '석차등급 기재 과목',
                    'achievement_ae': '성취도 A~E 과목',
                    'achievement_ac': '성취도 A~C 과목',
                    'liberal_arts': '교양 · 이수 여부',
                    'outside_school': '학교 밖 교육',
                  }.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                validator: (v) =>
                    !['rank5', 'rank9'].contains(scheme) && v == null
                    ? '성적표의 기재 유형을 선택해 주세요.'
                    : null,
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        courseProfile = v;
                        changed();
                      }),
              ),
              const SizedBox(height: _fieldGap),
              DropdownButtonFormField<String>(
                key: const ValueKey('completion_status'),
                initialValue: completionStatus,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '이수 상태 (선택)'),
                items: [
                  for (final e in const {
                    'completed': '이수',
                    'not_taken': '미수강',
                    'not_completed': '미이수',
                    'retaken': '재이수',
                    'substituted': '대체이수',
                    'unknown': '확인 필요',
                  }.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        completionStatus = v;
                        if (!['retaken', 'substituted'].contains(v)) {
                          replacementCourse = null;
                        }
                        changed();
                        if (['retaken', 'substituted'].contains(v)) {
                          replacementChoices ??= widget.repository.list();
                        }
                      }),
              ),
              if (['retaken', 'substituted'].contains(completionStatus)) ...[
                const SizedBox(height: _fieldGap),
                FutureBuilder<List<GradeCourse>>(
                  future: replacementChoices,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Text('이전 성적을 불러오지 못했어요. 목록을 새로 확인해 주세요.');
                    }
                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    final choices = snapshot.data!
                        .where(
                          (r) =>
                              r.id != id &&
                              r.context['curriculum'] ==
                                  fields['curriculum']!.text.trim(),
                        )
                        .toList();
                    return DropdownButtonFormField<String>(
                      initialValue: replacementCourse,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: '재이수·대체 대상 성적',
                      ),
                      items: [
                        for (final r in choices)
                          DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              '${r.context['academic_year']}학년도 ${r.context['semester']}학기 · ${r.values['subject_name']}',
                            ),
                          ),
                        if (replacementCourse != null &&
                            !choices.any((r) => r.id == replacementCourse))
                          DropdownMenuItem(
                            value: replacementCourse,
                            child: const Text('기존 연결 성적'),
                          ),
                      ],
                      validator: (v) => v == null ? '대상 성적을 선택해 주세요.' : null,
                      onChanged: busy
                          ? null
                          : (v) => setState(() {
                              replacementCourse = v;
                              changed();
                            }),
                    );
                  },
                ),
              ],
              if (scheme == 'pass') ...[
                const SizedBox(height: _fieldGap),
                DropdownButtonFormField<String>(
                  initialValue: completionMark,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '성적표의 이수 표시'),
                  items: const [
                    DropdownMenuItem(value: 'P', child: Text('P · 이수')),
                    DropdownMenuItem(value: '', child: Text('표시 없음')),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          completionMark = v == '' ? null : v;
                          changed();
                        }),
                ),
              ],
              const SizedBox(height: AppTokens.space12),
              const Text('성적표의 이수 상태 선택 · 미기재 점수는 빈칸'),
              SwitchListTile(
                title: const Text('상세 입력'),
                value: detail,
                onChanged: busy ? null : (v) => setState(() => detail = v),
              ),
              const SizedBox(height: LabSpace.field),
              if (detail)
                for (final k in [
                  'earned_credits',
                  'raw_score',
                  'maximum_score',
                  'mean',
                  'stddev',
                  'enrollment_count',
                ])
                  if (k != 'stddev' ||
                      (fields['curriculum']!.text.trim() != '2022' &&
                          scheme != 'achievement'))
                    field(k),
              if (detail) ...[
                DropdownButtonFormField<String>(
                  initialValue: documentKind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '확인한 자료'),
                  items: const [
                    DropdownMenuItem(
                      value: 'student_record',
                      child: Text('학교생활기록부'),
                    ),
                    DropdownMenuItem(
                      value: 'internal_report',
                      child: Text('학교 내부 성적표'),
                    ),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          documentKind = v;
                          changed();
                        }),
                ),
                const SizedBox(height: _fieldGap),
                DropdownButtonFormField<String>(
                  initialValue: delivery,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '수업 운영 방식'),
                  items: const [
                    DropdownMenuItem(value: 'regular', child: Text('일반 수업')),
                    DropdownMenuItem(value: 'joint', child: Text('공동교육과정')),
                    DropdownMenuItem(value: 'online', child: Text('온라인학교')),
                    DropdownMenuItem(value: 'outside', child: Text('학교 밖 교육')),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          delivery = v;
                          changed();
                        }),
                ),
                const SizedBox(height: AppTokens.space12),
                const Text('예외 기재: 학교 확인 근거 입력'),
                const SizedBox(height: LabSpace.field),
                field('exception_evidence', numeric: false),
                const Text('성적표에 기재된 성취도 분포를 그대로 입력하세요. 없는 항목은 비워 두세요.'),
                const SizedBox(height: LabSpace.field),
                for (final label in ['A', 'B', 'C', 'D', 'E'])
                  field('distribution_$label'),
              ],
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (busy) const LinearProgressIndicator(),
              FilledButton(
                onPressed: busy ? null : () => save(),
                child: const Text('저장'),
              ),
              const SizedBox(height: 12),
              if (widget.course == null)
                OutlinedButton(
                  onPressed: busy ? null : () => save(another: true),
                  child: const Text('저장하고 다음 과목 입력'),
                ),
              const SizedBox(height: 12),
              if (widget.course != null)
                TextButton(
                  onPressed: busy ? null : remove,
                  child: const Text('성적 삭제'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class GradeAnalysis extends ConsumerStatefulWidget {
  const GradeAnalysis({super.key, required this.repository});
  final GradeRepository repository;
  @override
  ConsumerState<GradeAnalysis> createState() => _GradeAnalysisState();
}

class _GradeAnalysisState extends ConsumerState<GradeAnalysis> {
  late Future<List<Map<String, dynamic>>> result;
  bool accountInvalidated = false;
  String scheme = 'rank5', section = 'overall';
  bool get sessionValid {
    if (accountInvalidated) return false;
    if (widget.repository is! SupabaseGradeRepository) return true;
    final auth = ref.read(authStateProvider);
    return !auth.isLoading &&
        !auth.hasError &&
        auth.value?.userId == widget.repository.owner;
  }

  @override
  void initState() {
    super.initState();
    result = widget.repository.metrics();
  }

  @override
  void didUpdateWidget(covariant GradeAnalysis oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      accountInvalidated = false;
      result = widget.repository.metrics();
    }
  }

  Future<void> refresh() async {
    if (!sessionValid) return;
    final next = widget.repository.metrics();
    setState(() => result = next);
    try {
      await next;
    } catch (_) {
      /* FutureBuilder displays the retry state. */
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository is SupabaseGradeRepository) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
    }
    if (!sessionValid) {
      accountInvalidated = true;
      return const Scaffold(
        body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')),
      );
    }
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('성적 분석', maxLines: 2, softWrap: true),
          actions: [
            IconButton(
              tooltip: '분석 새로고침',
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: result,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('분석을 불러오지 못했어요.'),
                    TextButton(onPressed: refresh, child: const Text('다시 시도')),
                  ],
                ),
              );
            }
            final data = snapshot.data ?? [];
            final available = data.map((r) => r['scheme'].toString()).toSet();
            final selected = data.where((r) => r['scheme'] == scheme).toList();
            final overall = selected
                .where((r) => r['group'] == 'overall')
                .firstOrNull;
            final terms =
                selected
                    .where((r) => r['group'].toString().startsWith('term:'))
                    .toList()
                  ..sort(
                    (a, b) =>
                        a['group'].toString().compareTo(b['group'].toString()),
                  );
            final rank = scheme == 'rank5' || scheme == 'rank9';
            final scale = scheme == 'rank5' ? 5 : 9;
            final points = <LabGradePoint>[];
            for (final row in terms) {
              final parts = row['group'].toString().split(':');
              if (parts.length == 4) {
                final order = int.parse(parts[1]) * 2 + int.parse(parts[3]);
                if (points.isNotEmpty && order > points.last.order + 1) {
                  points.add(LabGradePoint('기록 없음', null, order - 1));
                }
                points.add(
                  LabGradePoint(
                    '${parts[2]}학년 ${parts[3]}학기',
                    (row['average'] as num?)?.toDouble(),
                    order,
                  ),
                );
              }
            }
            final rows =
                selected
                    .where(
                      (r) => switch (section) {
                        'subject' =>
                          r['group'] == 'major' ||
                              r['group'].toString().startsWith('subject:'),
                        'term' => r['group'].toString().startsWith('term:'),
                        _ => r['group'].toString().startsWith('grade:'),
                      },
                    )
                    .toList()
                  ..sort(
                    (a, b) =>
                        a['group'].toString().compareTo(b['group'].toString()),
                  );
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(LabSpace.page),
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey('analysis-scheme-$scheme'),
                    initialValue: scheme,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: '평가체계'),
                    items: [
                      for (final value in <String>{
                        'rank5',
                        'rank9',
                        ...available,
                      })
                        DropdownMenuItem(
                          value: value,
                          child: Text(gradeSchemeLabel(value)),
                        ),
                    ],
                    onChanged: (v) => setState(() {
                      scheme = v!;
                      if (section == 'explore' &&
                          !['rank5', 'rank9'].contains(scheme)) {
                        section = 'overall';
                      }
                    }),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final item in {
                        'overall': '전체 · 학년',
                        'subject': '교과별',
                        'term': '학기 추이',
                        if (const bool.fromEnvironment('APP96_QA') && rank)
                          'explore': '교과 분석 · 시뮬레이터',
                      }.entries)
                        ChoiceChip(
                          label: Text(item.value),
                          selected: section == item.key,
                          onSelected: (_) => setState(() => section = item.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (section == 'overall') ...[
                    LabSurface(
                      color: AppTokens.primarySoft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('전체 평균등급', style: AppTokens.cardTitle),
                          const SizedBox(height: 16),
                          Text(
                            overall?['average'] is num
                                ? '${(overall!['average'] as num).toStringAsFixed(2)}등급'
                                : '아직 성적이 없어요',
                            style: overall?['average'] is num
                                ? LabText.score
                                : LabText.section,
                          ),
                          const SizedBox(height: 12),
                          if (overall?['change'] is num)
                            Text(
                              (overall!['change'] as num) < 0
                                  ? '최근 두 학기 · ${(-(overall['change'] as num)).toStringAsFixed(2)}등급 개선'
                                  : (overall['change'] as num) == 0
                                  ? '최근 두 학기 성적을 유지했어요'
                                  : '최근 두 학기 · ${(overall['change'] as num).toStringAsFixed(2)}등급 악화',
                              style: AppTokens.secondary,
                            )
                          else if (overall != null)
                            Text(
                              '${overall['eligible_count']}과목 반영',
                              style: AppTokens.secondary,
                            ),
                        ],
                      ),
                    ),
                    if (rank && points.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      LabSectionHeader('학기별 변화'),
                      LabSurface(
                        child: LabGradeTrend(points: points, rankScale: scale),
                      ),
                    ],
                  ],
                  if (section == 'term' && rank && points.isNotEmpty)
                    LabSurface(
                      child: LabGradeTrend(points: points, rankScale: scale),
                    ),
                  SizedBox(height: section == 'explore' ? 0 : 32),
                  if (section == 'explore' &&
                      rank &&
                      const bool.fromEnvironment('APP96_QA'))
                    GradeExplorer(
                      key: ValueKey((result, scheme)),
                      repository: widget.repository,
                      scheme: scheme,
                      overall: overall,
                    )
                  else ...[
                    LabSectionHeader(
                      section == 'subject'
                          ? '교과별 평균'
                          : section == 'term'
                          ? '학기별 성적'
                          : '학년별 평균',
                    ),
                    if (rows.isEmpty)
                      const Text(
                        '성적을 등록하면 분석을 볼 수 있어요.',
                        style: AppTokens.secondary,
                      ),
                    if (rows.isNotEmpty)
                      LabSurface(
                        child: Column(
                          children: [
                            for (final (i, row) in rows.indexed) ...[
                              if (i > 0)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Divider(color: AppTokens.groupBorder),
                                ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      label(row['group'].toString()),
                                      style: AppTokens.cardTitle,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    row['average'] is num
                                        ? '${(row['average'] as num).toStringAsFixed(2)}등급'
                                        : '—',
                                    style: LabText.card,
                                  ),
                                ],
                              ),
                              if (section == 'subject' &&
                                  rank &&
                                  row['average'] is num) ...[
                                const SizedBox(height: 12),
                                Semantics(
                                  label:
                                      '${label(row['group'].toString())} 평균 ${(row['average'] as num).toStringAsFixed(2)}등급',
                                  child: ExcludeSemantics(
                                    child: LinearProgressIndicator(
                                      value:
                                          ((scale - (row['average'] as num)) /
                                                  (scale - 1))
                                              .clamp(0, 1)
                                              .toDouble(),
                                      minHeight: 8,
                                      borderRadius: BorderRadius.circular(8),
                                      backgroundColor: AppTokens.primarySoft,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () => showLabDetails(
                      context,
                      '계산 기준 확인',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '등급이 낮을수록 높은 성적이에요. 학점 또는 이수단위로 가중평균하며 5등급과 9등급은 따로 분석해요. 미입력 학기는 그래프에서 연결하지 않아요.',
                          ),
                          const SizedBox(height: 16),
                          for (final row in selected)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: LabSpace.field,
                              ),
                              child: Text(
                                '${label(row['group'].toString())}: 입력 ${row['count']} · 반영 ${row['eligible_count']} · 제외 ${row['missing_count']}과목',
                              ),
                            ),
                        ],
                      ),
                    ),
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('계산 기준 확인'),
                  ),
                  const SizedBox(height: 32),
                  OutlinedButton(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('성적 관리')),
                            body: GradeRecordsPage(
                              repository: widget.repository,
                            ),
                          ),
                        ),
                      );
                      if (mounted && sessionValid) await refresh();
                    },
                    child: const Text('성적 입력 · 정정'),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  String label(String value) {
    if (value == 'overall') return '전체';
    if (value == 'major') return '주요 교과';
    if (value.startsWith('grade:')) return '${value.split(':').last}학년';
    if (value.startsWith('subject:')) return value.substring(8);
    if (value.startsWith('term:')) {
      final p = value.split(':');
      return '${p[1]}학년도 ${p[2]}학년 ${p[3]}학기';
    }
    return value;
  }
}

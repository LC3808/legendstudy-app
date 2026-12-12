import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import '../school/presentation/school_search_picker.dart';
import '../school_exams/school_exams_page.dart';
import 'internal_grades.dart';
import 'transcript_capture_page.dart';

const internalLabEnabled = bool.fromEnvironment('INTERNAL_LAB_ENABLED');

class InternalLabEntry extends ConsumerWidget {
  const InternalLabEntry({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final client = ref.watch(supabaseClientProvider);
    if (!internalLabEnabled) {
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
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SchoolExamsPage(),
                ),
              ),
              child: const Text('무료 학교 기출문제 보기'),
            ),
          ],
        ),
      );
    }
    return GradeHome(
      key: ValueKey(auth.value!.userId),
      repository: SupabaseGradeRepository(client),
    );
  }
}

class GradeHome extends StatefulWidget {
  const GradeHome({super.key, required this.repository, this.schoolExams});
  final GradeRepository repository;
  final Widget? schoolExams;
  @override
  State<GradeHome> createState() => _GradeHomeState();
}

class _GradeHomeState extends State<GradeHome> {
  List<GradeCourse> rows = [];
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final next = await widget.repository.list();
      if (mounted) setState(() => rows = next);
    } catch (_) {
      if (mounted) {
        setState(() => error = '성적을 불러오지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit([GradeCourse? course]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GradeEditor(repository: widget.repository, course: course),
      ),
    );
    if (mounted) await refresh();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('내신 LAB', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('학기별 기록을 쌓고 같은 평가체계 안에서 변화를 확인하세요.'),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: busy ? null : () => edit(),
        icon: const Icon(Icons.add),
        label: const Text('성적 입력'),
      ),
      OutlinedButton.icon(
        onPressed: busy
            ? null
            : () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TranscriptCapturePage(
                      owner: widget.repository.owner!,
                      enforceAuth: widget.repository is SupabaseGradeRepository,
                      onApply: (context, values) async =>
                          await Navigator.of(context).push<bool>(
                            MaterialPageRoute<bool>(
                              builder: (_) => GradeEditor(
                                repository: widget.repository,
                                initialValues: values,
                              ),
                            ),
                          ) ??
                          false,
                    ),
                  ),
                );
                if (mounted) await refresh();
              },
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('성적표 사진 · PDF 입력'),
      ),
      OutlinedButton(
        onPressed: busy
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => GradeAnalysis(repository: widget.repository),
                ),
              ),
        child: const Text('성적 분석'),
      ),
      OutlinedButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => widget.schoolExams ?? const SchoolExamsPage(),
          ),
        ),
        child: const Text('우리 학교 기출문제 · 업로드'),
      ),
      const SizedBox(height: 20),
      Text('학기별 성적', style: Theme.of(context).textTheme.titleLarge),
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
      for (final row in rows)
        Card(
          child: ListTile(
            isThreeLine: true,
            title: Text(row.values['subject_name']?.toString() ?? '과목'),
            subtitle: Text(
              "${row.context['academic_year']}학년도 · ${row.context['grade']}학년 ${row.context['semester']}학기\n${row.values['scheme'] == 'rank5'
                  ? '5등급제'
                  : row.values['scheme'] == 'rank9'
                  ? '9등급제'
                  : '성취도 전용'} · ${row.values['rank_grade'] ?? row.values['achievement'] ?? '미입력'} · 정정 ${row.revision}",
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => edit(row),
          ),
        ),
      const Divider(),
      const Text('대학별 공식 환산 · 응용 문제 · 기여 포인트'),
      const Text('공식 자료와 계산 검증을 준비하고 있어요. 현재 이용·결제·포인트 지급은 제공하지 않아요.'),
    ],
  );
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
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  late String id;
  String request = const Uuid().v4();
  String scheme = 'rank5', group = '국어', category = 'general';
  bool busy = false, detail = false;
  String? error, office, school;
  static const labels = {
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
      fields[key] = TextEditingController(
        text:
            (key.startsWith('distribution_')
                    ? ((initial['achievement_distribution'] as Map?)?[key
                              .substring(13)] ??
                          '')
                    : (c?.context[key] ?? initial[key] ?? ''))
                .toString(),
      );
    }
    scheme = initial['scheme'] as String? ?? 'rank5';
    group = initial['subject_group'] as String? ?? '국어';
    category = initial['category'] as String? ?? 'general';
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
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          key: ValueKey(key),
          controller: fields[key],
          enabled: !busy,
          keyboardType: numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          decoration: InputDecoration(
            labelText: labels[key],
            helperText: required ? null : '모르면 비워 두세요',
          ),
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
    if (!form.currentState!.validate()) return;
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
          for (final k in ['entry_year', 'academic_year', 'grade', 'semester'])
            k: value(k),
          'curriculum': value('curriculum', text: true),
          'school_office': office,
          'school_code': school,
        },
        values: {
          'subject_name': value('subject_name', text: true),
          'subject_group': group,
          'category': category,
          'scheme': scheme,
          for (final k in [
            'credits',
            'units',
            'raw_score',
            'maximum_score',
            'mean',
            'enrollment_count',
          ])
            k: value(k),
          'rank_grade': scheme == 'achievement' ? null : value('rank_grade'),
          'stddev':
              fields['curriculum']!.text.trim() == '2022' ||
                  scheme == 'achievement'
              ? null
              : value('stddev'),
          'achievement': value('achievement', text: true),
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
      if (!mounted) return;
      if (another) {
        setState(() {
          id = const Uuid().v4();
          request = const Uuid().v4();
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
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              '저장하지 못했어요. 평가 항목을 확인해 주세요. 다른 기기에서 수정했다면 목록을 새로 불러와 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove() async {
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
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.repository.remove(
        id: id,
        expectedRevision: widget.course!.revision,
        requestId: const Uuid().v4(),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => error = '삭제하지 못했어요. 목록을 새로 불러온 뒤 다시 시도해 주세요.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.repository is SupabaseGradeRepository &&
          ref.watch(authStateProvider).value?.userId != widget.repository.owner
      ? const Scaffold(body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')))
      : Scaffold(
          appBar: AppBar(
            title: Text(widget.course == null ? '성적 입력' : '성적 정정'),
          ),
          body: Form(
            key: form,
            onChanged: () {
              request = const Uuid().v4();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('아는 항목부터 입력하세요. 비워 둔 값은 0으로 계산하지 않아요.'),
                const SizedBox(height: 16),
                for (final k in [
                  'entry_year',
                  'academic_year',
                  'grade',
                  'semester',
                ])
                  field(k, required: true),
                field('curriculum', required: true, numeric: false),
                Text('당시 학교: ${school ?? '미선택'}'),
                SchoolSearchPicker(
                  enabled: !busy,
                  onChanged: (s) => setState(() {
                    office = s?.officeCode;
                    school = s?.schoolCode;
                  }),
                ),
                const Text('학교를 바꿔도 이전 성적의 학교 기록은 유지돼요.'),
                DropdownButtonFormField<String>(
                  initialValue: scheme,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '성적표 평가체계'),
                  items: const [
                    DropdownMenuItem(value: 'rank5', child: Text('5등급제')),
                    DropdownMenuItem(value: 'rank9', child: Text('9등급제')),
                    DropdownMenuItem(
                      value: 'achievement',
                      child: Text('성취도 전용'),
                    ),
                  ],
                  onChanged: busy ? null : (v) => setState(() => scheme = v!),
                ),
                const Text('입학 연도만으로 자동 환산하지 않아요. 성적표의 교육과정과 평가체계를 확인하세요.'),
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
                  onChanged: busy ? null : (v) => setState(() => group = v!),
                ),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '과목 구분'),
                  items: const [
                    DropdownMenuItem(value: 'general', child: Text('공통·일반')),
                    DropdownMenuItem(value: 'career', child: Text('진로선택')),
                    DropdownMenuItem(value: 'convergence', child: Text('융합선택')),
                  ],
                  onChanged: busy ? null : (v) => setState(() => category = v!),
                ),
                field('subject_name', required: true, numeric: false),
                field('credits'),
                field('units'),
                if (scheme != 'achievement') field('rank_grade'),
                field('achievement', numeric: false),
                SwitchListTile(
                  title: const Text('상세 입력'),
                  value: detail,
                  onChanged: busy ? null : (v) => setState(() => detail = v),
                ),
                if (detail)
                  for (final k in [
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
                  const Text('성적표에 성취도 분포가 있으면 입력하세요. 입력한 비율의 합계는 100%여야 해요.'),
                  for (final label in ['A', 'B', 'C', 'D', 'E'])
                    field('distribution_$label'),
                ],
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (busy) const LinearProgressIndicator(),
                FilledButton(
                  onPressed: busy ? null : () => save(),
                  child: const Text('저장'),
                ),
                if (widget.course == null)
                  OutlinedButton(
                    onPressed: busy ? null : () => save(another: true),
                    child: const Text('저장하고 다음 과목 입력'),
                  ),
                if (widget.course != null)
                  TextButton(
                    onPressed: busy ? null : remove,
                    child: const Text('성적 삭제'),
                  ),
              ],
            ),
          ),
        );
}

class GradeAnalysis extends ConsumerStatefulWidget {
  const GradeAnalysis({super.key, required this.repository});
  final GradeRepository repository;
  @override
  ConsumerState<GradeAnalysis> createState() => _GradeAnalysisState();
}

class _GradeAnalysisState extends ConsumerState<GradeAnalysis> {
  late Future<List<Map<String, dynamic>>> result;
  @override
  void initState() {
    super.initState();
    result = widget.repository.metrics();
  }

  @override
  Widget build(BuildContext context) =>
      widget.repository is SupabaseGradeRepository &&
          ref.watch(authStateProvider).value?.userId != widget.repository.owner
      ? const Scaffold(body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')))
      : Scaffold(
          appBar: AppBar(title: const Text('성적 분석')),
          body: FutureBuilder<List<Map<String, dynamic>>>(
            future: result,
            builder: (context, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('분석을 불러오지 못했어요.'),
                      TextButton(
                        onPressed: () => setState(
                          () => result = widget.repository.metrics(),
                        ),
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    '학점·이수단위 가중 평균',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    '같은 평가체계끼리 계산해요. 성취도 전용·등급 또는 가중치 누락 과목은 등급 평균에서 제외해요. 대학별 환산점수가 아니에요.',
                  ),
                  const SizedBox(height: 16),
                  ...metricWidgets(s.data ?? []),
                ],
              );
            },
          ),
        );
  List<Widget> metricWidgets(List<Map<String, dynamic>> data) => [
    if (data.isEmpty) const Text('분석할 성적이 아직 없어요.'),
    for (final row in data)
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${label(row['group'].toString())} · ${row['scheme'] == 'rank5'
                    ? '5등급'
                    : row['scheme'] == 'rank9'
                    ? '9등급'
                    : '성취도 전용'}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                row['average'] == null
                    ? '등급 평균 산출 불가'
                    : '평균 ${row['average']}등급',
              ),
              Text(
                '입력 ${row['count']}과목 · 계산 ${row['eligible_count']}과목 · 제외 ${row['missing_count']}과목',
              ),
              Text('학점 ${row['credits']} · 이수단위 ${row['units']}'),
            ],
          ),
        ),
      ),
  ];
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

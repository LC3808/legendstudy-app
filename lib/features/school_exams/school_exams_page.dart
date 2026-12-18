import 'dart:ui' as ui;

import '../feedback/presentation/feedback_page.dart';

import 'package:flutter/foundation.dart' show compute, Uint8List, listEquals;
import 'package:image/image.dart' as img;

import '../internal_grades/grade_pages.dart'
    show internalGradeRepositoryProvider;
import '../personal/personal_providers.dart';
import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../internal_grades/lab_presentation.dart';
import 'school_exams.dart';
import 'exam_header.dart';
import 'school_exam_download.dart';
import '../school/domain/school.dart';
import '../school/presentation/school_search_picker.dart';
import '../school/school_providers.dart';
part 'ink_preview.dart';

Widget _schoolPage({
  required PreferredSizeWidget appBar,
  required Widget body,
}) => LabPageTheme(
  child: Scaffold(
    appBar: appBar,
    body: SafeArea(top: false, child: body),
  ),
);

class _SchoolFieldPair extends StatelessWidget {
  const _SchoolFieldPair(this.first, this.second);
  final Widget first, second;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      if (size.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(16) > 23) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            const SizedBox(height: LabSpace.field),
            second,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: LabSpace.button),
          Expanded(child: second),
        ],
      );
    },
  );
}

class _SchoolBadge extends StatelessWidget {
  const _SchoolBadge(this.label, {this.highlight = false});
  final String label;
  final bool highlight;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: highlight ? AppTokens.primarySoft : AppTokens.background,
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
    ),
    child: Text(
      label,
      style: AppTokens.caption.copyWith(
        color: highlight ? AppTokens.primaryInk : AppTokens.textSecondary,
      ),
    ),
  );
}

const _schoolFixture = Padding(
  padding: EdgeInsets.only(bottom: LabSpace.gap),
  child: Text('합성 검수자료 · 실제 기출 아님', style: AppTokens.caption),
);

String _schoolTitle(SchoolExamRecord row) =>
    row.synthetic ? row.title.replaceFirst(' — 실제 기출 아님', '') : row.title;

String _schoolTerm(SchoolExamRecord row) => [
  if (row.data['academic_year'] != null) '${row.data['academic_year']}학년도',
  if (row.data['grade'] != null) '${row.data['grade']}학년',
  if (row.data['semester'] != null) '${row.data['semester']}학기',
].join(' · ');

// Active taxonomy is a suggestion source, never a registration allowlist.
final _examCatalog = FutureProvider.autoDispose((ref) async {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return <Map<String, dynamic>>[];
  return await client
      .from('subjects')
      .select('id,name,category,curriculum_version')
      .eq('is_active', true)
      .order('sort_order');
});

Iterable<String> _catalogNames(WidgetRef ref, {String? curriculum}) {
  final entries = ref.watch(_examCatalog).value ?? [];
  return entries
      .where(
        (x) =>
            curriculum == null ||
            x['curriculum_version'] == null ||
            x['curriculum_version'].toString() == curriculum,
      )
      .map((x) => x['name'] as String);
}

class SchoolExamsPage extends ConsumerStatefulWidget {
  const SchoolExamsPage({
    super.key,
    this.repository,
    this.uploadsOnly = false,
    this.initialSchool,
    this.downloadService,
    this.generationPage,
  });
  final Widget? generationPage;
  final School? initialSchool;
  final SchoolExamDownloadService? downloadService;
  final SchoolExamRepository? repository;
  final bool uploadsOnly;
  @override
  ConsumerState<SchoolExamsPage> createState() => _SchoolExamsPageState();
}

class _SchoolExamsPageState extends ConsumerState<SchoolExamsPage> {
  SchoolExamRepository? repo;
  List<SchoolExamRecord> rows = [];
  bool loading = true;
  String? error;
  final filterFocus = FocusNode();
  final school = TextEditingController(),
      subject = TextEditingController(),
      year = TextEditingController();
  int? grade, semester;
  String? examType;
  School? selectedSchool;
  @override
  void initState() {
    super.initState();
    if (widget.initialSchool != null) {
      selectedSchool = widget.initialSchool;
      school.text = selectedSchool!.name;
      _initialSchool = false;
    }
    Future.microtask(load);
  }

  @override
  void dispose() {
    school.dispose();
    filterFocus.dispose();
    subject.dispose();
    year.dispose();
    super.dispose();
  }

  bool _initialSchool = true, _privateLocked = false;
  int _loadGeneration = 0;
  Future<void> load() async {
    if (!mounted) return;
    final generation = ++_loadGeneration;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (_initialSchool && widget.repository == null && !widget.uploadsOnly) {
        _initialSchool = false;
        try {
          final selected = await ref.read(schoolSelectionProvider.future);
          if (!mounted || generation != _loadGeneration) return;
          selectedSchool = selected;
          if (selected != null) school.text = selected.name;
        } catch (_) {
          // Public search is independent from a profile/default-school failure.
        }
      }
      final client = widget.repository == null
          ? ref.read(supabaseClientProvider)
          : null;
      repo =
          widget.repository ??
          (client == null ? null : SupabaseSchoolExamRepository(client));
      if (repo == null) throw StateError('NOT_CONFIGURED');
      final result = await repo!.search({
        'office_code': selectedSchool?.officeCode,
        'school_code': selectedSchool?.schoolCode,
        'school_name': school.text.trim(),
        'subject': subject.text.trim(),
        'academic_year': int.tryParse(year.text),
        'grade': grade,
        'semester': semester,
        'exam_type': examType,
      }, own: widget.uploadsOnly);
      if (mounted && generation == _loadGeneration) {
        setState(() => rows = result);
      }
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() => error = '자료를 불러오지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
      }
    } finally {
      if (mounted && generation == _loadGeneration) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalogNames(ref);
    if (widget.uploadsOnly && repo != null && !repo!.synthetic) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (auth.value?.userId != repo!.owner) _privateLocked = true;
      if (_privateLocked) {
        return const Scaffold(body: Center(child: Text('계정이 변경되어 자료를 닫았어요.')));
      }
    }
    ref.listen(authStateProvider, (_, next) {
      if (widget.repository == null) {
        setState(() {
          rows = [];
          repo = null;
          selectedSchool = null;
          school.clear();
          _initialSchool = true;
        });
        load();
      }
    });
    Widget filter<T>(
      String label,
      T? value,
      Map<T, String> choices,
      ValueChanged<T?> change,
    ) => DropdownButtonFormField<T>(
      key: ValueKey('school-filter-$label-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem<T>(value: null, child: const Text('전체')),
        for (final e in choices.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: change,
    );
    return _schoolPage(
      appBar: AppBar(
        title: Text(
          widget.uploadsOnly ? '내 업로드' : '학교별 기출문제',
          maxLines: 2,
          softWrap: true,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(LabSpace.page),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (widget.repository?.synthetic == true) _schoolFixture,
          if (!widget.uploadsOnly) ...[
            TextField(
              controller: school,
              textInputAction: TextInputAction.next,
              onChanged: (_) => selectedSchool = null,
              decoration: const InputDecoration(
                labelText: '학교',
                hintText: '학교 이름으로 검색',
                prefixIcon: Icon(Icons.school_outlined),
              ),
            ),
            if (widget.repository?.synthetic != true) ...[
              const SizedBox(height: LabSpace.caption),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('학교 찾아서 선택', style: AppTokens.secondary),
                children: [
                  SchoolSearchPicker(
                    inlineSearch: true,
                    onChanged: (value) {
                      setState(() {
                        selectedSchool = value;
                        school.text = value?.name ?? '';
                      });
                    },
                  ),
                ],
              ),
            ],
            const SizedBox(height: LabSpace.field),
            _SchoolFieldPair(
              TextField(
                controller: year,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '학년도',
                  hintText: '전체',
                ),
              ),
              filter<int>('학년', grade, const {
                1: '1학년',
                2: '2학년',
                3: '3학년',
              }, (v) => setState(() => grade = v)),
            ),
            const SizedBox(height: LabSpace.field),
            Autocomplete<String>(
              textEditingController: subject,
              focusNode: filterFocus,
              optionsBuilder: (value) => examSubjects(value.text, [
                ...catalog,
                ...rows.map((r) => r.subject),
              ]),
              onSelected: (_) {
                filterFocus.unfocus();
                load();
              },
              fieldViewBuilder: (_, controller, focus, submit) => TextField(
                controller: controller,
                focusNode: focus,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: '과목',
                  hintText: '전체 과목 · 과목명 검색',
                ),
                onSubmitted: (_) {
                  focus.unfocus();
                  load();
                },
              ),
            ),
            const SizedBox(height: LabSpace.field),
            ExpansionTile(
              title: const Text('상세 필터'),
              tilePadding: EdgeInsets.zero,
              children: [
                _SchoolFieldPair(
                  filter<int>('학기', semester, const {
                    1: '1학기',
                    2: '2학기',
                  }, (v) => setState(() => semester = v)),
                  filter<String>('시험 유형', examType, const {
                    'midterm': '중간고사',
                    'final': '기말고사',
                    'performance': '수행평가',
                    'other': '기타',
                  }, (v) => setState(() => examType = v)),
                ),
                const SizedBox(height: LabSpace.field),
              ],
            ),
            FilledButton.icon(
              onPressed: loading
                  ? null
                  : () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      load();
                    },
              icon: const Icon(Icons.search),
              label: const Text('검색'),
            ),
            const SizedBox(height: LabSpace.section),
            LabSectionHeader(
              '기출 자료',
              action: const _SchoolBadge('무료', highlight: true),
            ),
          ] else ...[
            const LabSectionHeader('검수 현황'),
          ],
          if (widget.uploadsOnly && repo is SupabaseSchoolExamRepository)
            _Library(repository: repo! as SupabaseSchoolExamRepository),
          if (loading) const LinearProgressIndicator(),
          if (error != null) ...[
            Text(error!, style: AppTokens.secondary),
            const SizedBox(height: LabSpace.button),
            OutlinedButton(onPressed: load, child: const Text('다시 시도')),
          ],
          if (!loading && error == null && rows.isEmpty)
            LabSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.uploadsOnly ? '아직 올린 자료가 없어요' : '자료가 아직 없어요',
                    style: LabText.card,
                  ),
                  const SizedBox(height: LabSpace.caption),
                  Text(
                    widget.uploadsOnly
                        ? '시험지를 올리면 여기에서 검수 상태를 볼 수 있어요.'
                        : '학교나 시험 조건을 바꿔 찾아보세요.',
                    style: AppTokens.secondary,
                  ),
                ],
              ),
            ),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: LabSpace.gap),
              child: LabSurface(
                padding: EdgeInsets.zero,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  onTap: () => open(row),
                  child: Padding(
                    padding: const EdgeInsets.all(LabSpace.card),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.school, style: AppTokens.caption),
                        const SizedBox(height: LabSpace.caption),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _schoolTitle(row),
                                style: LabText.card,
                              ),
                            ),
                            const SizedBox(width: LabSpace.caption),
                            const Icon(Icons.chevron_right, size: 20),
                          ],
                        ),
                        const SizedBox(height: LabSpace.caption),
                        Text(
                          '${row.subject} · ${_schoolTerm(row)} · ${row.roleLabel}',
                          style: AppTokens.secondary,
                        ),
                        if (!widget.uploadsOnly) ...[
                          const SizedBox(height: 12),
                          _ExamActions(
                            row: row,
                            repository: repo!,
                            view: () => open(row),
                            download: () => open(row, download: true),
                          ),
                        ],
                        if (widget.uploadsOnly) ...[
                          const SizedBox(height: LabSpace.button),
                          _SchoolBadge(
                            row.statusLabel,
                            highlight: row.status == 'approved',
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: LabSpace.section),
          if (!widget.uploadsOnly &&
              widget.generationPage != null &&
              rows.any((r) => supportsExamGeneration(r.subject))) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => widget.generationPage!),
              ),
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('응용 문제 만들기'),
            ),
            const SizedBox(height: LabSpace.button),
          ],
          OutlinedButton.icon(
            onPressed: repo?.owner == null
                ? null
                : () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SchoolExamUploadPage(repository: repo!),
                      ),
                    );
                    load();
                  },
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('시험지 업로드', maxLines: 2, softWrap: true),
          ),
          if (!widget.uploadsOnly && repo?.owner != null) ...[
            const SizedBox(height: LabSpace.button),
            TextButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SchoolExamsPage(
                      repository: repo,
                      uploadsOnly: true,
                      downloadService: widget.downloadService,
                    ),
                  ),
                );
                load();
              },
              child: const Text('내 업로드 · 검수 상태'),
            ),
          ],
          if (repo?.owner == null) ...[
            const SizedBox(height: LabSpace.caption),
            const Text('자료 업로드는 로그인 후 이용할 수 있어요.', style: AppTokens.caption),
          ],
        ],
      ),
    );
  }

  bool _saving = false;
  Future<void> open(SchoolExamRecord row, {bool download = false}) async {
    if (_saving) return;
    _saving = download;
    try {
      final capturedRepo = repo!;
      final downloader = widget.downloadService ?? SchoolExamDownloadService();
      final files = await capturedRepo.read(row);
      if (repo != capturedRepo || !mounted) return;
      if (download && files.length == 1 && files.single.isPdf) {
        final result = await downloader.saveFreshPdf(files.single);
        if (mounted && repo == capturedRepo) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(_saveMessage(result))));
        }
        return;
      }
      UsageActions.recordLab(context, AnalyticsEvents.schoolExamOpen);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SchoolExamReadPage(
            record: row,
            files: files,
            repository: capturedRepo,
            downloadService: widget.downloadService,
          ),
        ),
      );
      if (mounted) await load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              download
                  ? '파일을 저장하지 못했어요. 자료 권한과 연결을 확인해 주세요.'
                  : '접근 권한이 없거나 철회된 자료예요.',
            ),
          ),
        );
      }
    } finally {
      _saving = false;
    }
  }
}

class SchoolExamUploadPage extends ConsumerStatefulWidget {
  const SchoolExamUploadPage({
    super.key,
    required this.repository,
    this.pickFiles,
    this.headerReader,
  });
  final Future<List<SchoolExamFile>> Function(String)? pickFiles;
  final Future<Map<String, String>> Function(SchoolExamFile)? headerReader;
  final SchoolExamRepository repository;
  @override
  ConsumerState<SchoolExamUploadPage> createState() =>
      _SchoolExamUploadPageState();
}

class _SchoolExamUploadPageState extends ConsumerState<SchoolExamUploadPage> {
  final form = GlobalKey<FormState>();
  final fields = {
    for (final k in [
      'office_code',
      'school_code',
      'school_name',
      'exam_name',
      'subject',
      'curriculum',
      'subject_original',
      'subject_group',
      'execution_year',
      'publisher',
      'textbook',
      'scope',
      'exam_date',
    ])
      k: TextEditingController(),
  };
  final year = TextEditingController();
  final files = <SchoolExamFile>[];
  bool removeInk = true;
  final headers = <String, Map<String, String>>{};
  Future<Map<String, String>> readOne(SchoolExamFile file) async {
    if (headers.containsKey(file.hash)) return headers[file.hash]!;
    final result =
        await (widget.headerReader?.call(file) ??
                readExamHeader(
                  file,
                  catalogRows.map((e) => e['name'] as String),
                  () => file.isPdf
                      ? firstPagePreview(file, size: 2200)
                      : compute(_recognitionBytes, file.bytes),
                ))
            .timeout(const Duration(seconds: 20));
    if (mounted && !locked) headers[file.hash] = result;
    return result;
  }

  int? grade, semester;
  final subjectFocus = FocusNode();
  final recent = <String, Set<String>>{};
  Future<void> loadSubjects() async {
    try {
      final rows = await ref.read(internalGradeRepositoryProvider).list();
      if (!mounted || locked) return;
      setState(() {
        for (final row in rows) {
          final name = row.values['subject_name']?.toString().trim() ?? '';
          final version = row.context['curriculum']?.toString().trim() ?? '';
          if (name.isNotEmpty) (recent[version] ??= <String>{}).add(name);
        }
      });
    } catch (_) {
      /* Manual entry remains available. */
    }
  }

  String? type;
  String role = 'question';
  bool confirmed = false, busy = false, locked = false;
  @override
  void initState() {
    super.initState();

    if (!widget.repository.synthetic) {
      Future.microtask(loadSubjects);
      Future.microtask(() async {
        try {
          final school = await ref.read(schoolSelectionProvider.future);
          if (!mounted || locked) return;
          final level = (await ref.read(currentProfileProvider.future))
              ?.gradeLevel;
          if (!mounted || locked) return;
          setState(() {
            profileSchool = school;
            if (level != null && level >= 1 && level <= 3) {
              profileGrade = level;
              if (grade == null && !edited.contains('grade')) grade = level;
            }
            if (school != null &&
                valueOf('school_name').isEmpty &&
                !edited.contains('school_name')) {
              fill('school_name', school.name, school: school);
            }
          });
        } catch (_) {
          /* Manual NEIS selection remains available. */
        }
      });
    }
  }

  Map<String, String> detected = {};
  final automatic = <String>{}, edited = <String>{};
  List<School> foundSchools = [];
  School? profileSchool;
  int? profileGrade;
  String? scannedHash;
  bool reading = false;
  int sequence = 0;
  String valueOf(String key) => switch (key) {
    'grade' => grade?.toString() ?? '',
    'semester' => semester?.toString() ?? '',
    'exam_type' => type ?? '',
    'academic_year' => year.text.trim(),
    _ => fields[key]?.text.trim() ?? '',
  };
  void change(String key) {
    edited.add(key);
    automatic.remove(key);
    pending = null;
    confirmed = false;
    if (key == 'subject' && automatic.remove('subject_group')) {
      fields['subject_group']!.clear();
    }
  }

  void suggestGroup() {
    if (edited.contains('subject_group') ||
        valueOf('subject_group').isNotEmpty) {
      return;
    }
    final group = examGroup(valueOf('subject'), standard);
    if (group != null) {
      fill('subject_group', group);
      automatic.add('subject_group');
    }
  }

  void fill(String key, String value, {School? school}) {
    switch (key) {
      case 'grade':
        grade = int.tryParse(value);
      case 'semester':
        semester = int.tryParse(value);
      case 'exam_type':
        type = value.isEmpty ? null : value;
      case 'academic_year':
        year.text = value;
      case 'school_name':
        fields['school_name']!.text = school?.name ?? '';
        fields['office_code']!.text = school?.officeCode ?? '';
        fields['school_code']!.text = school?.schoolCode ?? '';
      default:
        fields[key]?.text = value;
    }
  }

  ExamCatalog get catalogRows => ref.read(_examCatalog).value ?? [];
  Map<String, dynamic>? get standard {
    final matches = subjectMatches(
      valueOf('subject'),
      valueOf('curriculum'),
      catalogRows,
    );
    return matches.length == 1 ? matches.single : null;
  }

  void refreshFirst({bool sortPhotos = false}) {
    confirmed = false;
    pending = null;
    final first = files.firstOrNull;
    if (first?.hash == scannedHash) return;
    final run = ++sequence;
    scannedHash = first?.hash;
    for (final k in automatic) {
      fill(k, '');
    }
    automatic.clear();
    if (!edited.contains('grade')) grade = profileGrade;
    if (!edited.contains('school_name')) {
      fill('school_name', '', school: profileSchool);
    }
    detected = {};
    foundSchools = [];
    reading = first != null;
    if (first != null) recognize(first, run, sortPhotos);
  }

  Future<void> recognize(SchoolExamFile file, int run, bool sortPhotos) async {
    var result = <String, String>{};
    var schools = <School>[];
    try {
      result = Map.of(await readOne(file))
        ..removeWhere((k, _) => k.startsWith('_'));
      if (sortPhotos && files.length > 1 && files.every((f) => !f.isPdf)) {
        final batch = List.of(files);
        final readings = <Map<String, String>>[];
        for (final item in batch) {
          if (!mounted || locked || run != sequence) return;
          final row = await readOne(item);
          // Continue so a missing footer does not hide later page diagnostics.
          readings.add(row);
        }
        final order = readings.length == batch.length
            ? printedOrder(readings)
            : null;
        if (order != null &&
            mounted &&
            !locked &&
            run == sequence &&
            listEquals(files, batch)) {
          final sorted = order.map((i) => batch[i]).toList();
          files
            ..clear()
            ..addAll(sorted);
          scannedHash = files.first.hash;
          result = Map.of(readings[order.first])
            ..removeWhere((k, _) => k.startsWith('_'));
          final school = readings[order.last]['school_name'];
          if (school != null) result.putIfAbsent('school_name', () => school);
        }
      }
      if (!mounted || locked || run != sequence) return;
      final name = result['school_name'];
      if (name != null &&
          name != valueOf('school_name') &&
          !widget.repository.synthetic) {
        final rows = await ref
            .read(schoolRepositoryProvider)
            .search(name)
            .timeout(const Duration(seconds: 5));
        schools = rows.where((s) => s.name == name).toList();
      }
    } catch (_) {
      /* Manual entry stays available, including on OCR timeout. */
    }
    if (!mounted || locked || run != sequence) return;
    setState(() {
      reading = false;
      detected = {...result};
      foundSchools = schools;
      for (final e in detected.entries) {
        if (valueOf(e.key).isNotEmpty || edited.contains(e.key)) continue;
        if (e.key == 'school_name' && schools.length != 1) continue;
        if (e.key == 'subject_group' &&
            valueOf('subject').isNotEmpty &&
            examSubjectKey(valueOf('subject')) !=
                examSubjectKey(result['subject'] ?? '')) {
          continue;
        }
        fill(e.key, e.value, school: schools.firstOrNull);
        automatic.add(e.key);
      }
      if (!edited.contains('subject_original') && result['subject'] != null) {
        fill('subject_original', result['subject']!);
        automatic.add('subject_original');
      }
      suggestGroup();
      pending = null;
      confirmed = false;
    });
  }

  static const labels = {
    'grade': '학년',
    'semester': '학기',
    'academic_year': '학년도',
    'exam_type': '시험 유형',
    'exam_name': '시험명',
    'curriculum': '교육과정',
    'execution_year': '시행 연도',
    'subject_group': '교과군',
    'subject': '과목',
  };
  List<Widget> suggestions() {
    final chips = <Widget>[];
    void offer(String k, String v, {School? school, String? caption}) {
      if (v == valueOf(k) &&
          (school == null ||
              school.schoolCode == valueOf('school_code') &&
                  school.officeCode == valueOf('office_code'))) {
        return;
      }
      chips.add(
        ActionChip(
          label: Text(
            caption ?? '${labels[k]} · ${examTypeNames[v] ?? v}',
            softWrap: true,
          ),
          onPressed: busy
              ? null
              : () => setState(() {
                  change(k);
                  fill(k, v, school: school);
                  if (k == 'subject') suggestGroup();
                }),
        ),
      );
    }

    for (final e in detected.entries) {
      if (labels.containsKey(e.key)) offer(e.key, e.value);
    }
    for (final s in foundSchools) {
      offer(
        'school_name',
        s.name,
        school: s,
        caption: '${s.name} · ${s.address}',
      );
    }
    if (profileSchool != null &&
        detected['school_name'] != null &&
        !foundSchools.any((s) => s.identity == profileSchool!.identity)) {
      offer(
        'school_name',
        profileSchool!.name,
        school: profileSchool,
        caption: '내 학교 · ${profileSchool!.name}',
      );
    }
    if (profileGrade != null &&
        detected['grade'] != null &&
        detected['grade'] != '$profileGrade') {
      offer('grade', '$profileGrade', caption: '내 학년 · $profileGrade학년');
    }
    final pageWarning =
        files.length > 1 &&
            files.every((f) => !f.isPdf && headers.containsKey(f.hash))
        ? printedPageWarning([for (final file in files) headers[file.hash]!])
        : null;
    final query = valueOf('subject');
    if (standard == null && query.isNotEmpty) {
      for (final r in subjectMatches(
        query,
        valueOf('curriculum'),
        catalogRows,
        suggest: true,
      ).take(5)) {
        offer('subject', r['name'] as String, caption: '과목 · ${r['name']}');
      }
    }
    return [
      if (!reading && pageWarning != null && role != 'missing_page')
        Text(pageWarning, style: AppTokens.secondary),
      if (reading) ...[
        const LinearProgressIndicator(),
        Text(
          files.length > 1 ? '시험 정보와 쪽 번호를 읽고 있어요.' : '첫 페이지에서 시험 정보를 읽고 있어요.',
        ),
      ],
      if (!reading && files.isNotEmpty)
        Text(
          detected.isEmpty ? '빈 항목만 직접 입력해 주세요.' : '인식한 항목을 확인하고 빈칸을 채워 주세요.',
          style: AppTokens.secondary,
        ),
      if (detected['school_name'] != null &&
          foundSchools.isEmpty &&
          detected['school_name'] != valueOf('school_name'))
        Text('시험지의 ${detected['school_name']}을 학교 검색에서 확인해 주세요.'),
      if (chips.isNotEmpty) ...[
        const Text('바꿀 항목만 선택하세요.', style: AppTokens.secondary),
        Wrap(spacing: 6, runSpacing: 4, children: chips),
      ],
    ];
  }

  String? error;
  SchoolExamDraft? pending;
  @override
  void dispose() {
    subjectFocus.dispose();
    for (final c in fields.values) {
      c.dispose();
    }
    year.dispose();
    super.dispose();
  }

  Future<void> dropPage(int i, int page) async {
    final f = files[i];
    setState(() => busy = true);
    try {
      final src = await PdfDocument.openData(f.bytes, sourceName: f.hash);
      try {
        final dst = await PdfDocument.createNew(sourceName: '${f.hash}-$page');
        try {
          dst.pages = List.of(src.pages)..removeAt(page);
          final data = await dst.encodePdf();
          if (!mounted || locked) return;
          final next = SchoolExamFile(
            f.name,
            data,
            f.mime,
            f.pageCount - 1,
            role: f.role,
          );
          if (files.any((x) => x.hash == next.hash)) {
            throw const FormatException();
          }
          setState(() {
            files[i] = next;
            refreshFirst();
          });
        } finally {
          await dst.dispose();
        }
      } finally {
        await src.dispose();
      }
    } catch (_) {
      if (mounted) setState(() => error = '이 쪽을 삭제하지 못했어요. 원본을 유지했어요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(String kind, [int? replace]) async {
    setState(() => busy = true);
    try {
      final added = await (widget.pickFiles ?? _pickFiles)(kind);
      if (!mounted || locked) return;
      if (added.isEmpty) return;
      final all = [...files];
      if (replace != null) {
        all[replace] = added.single;
      } else {
        all.addAll(added);
      }
      if (all.fold<int>(0, (n, f) => n + f.pageCount) > 40 ||
          all.fold<int>(0, (n, f) => n + f.bytes.length) > 80 * 1024 * 1024) {
        throw const FormatException('전체 40쪽, 80MB 제한을 확인해 주세요.');
      }
      if (all.map((f) => f.hash).toSet().length != all.length) {
        throw const FormatException('동일한 파일이 이미 있어요.');
      }
      setState(() {
        files
          ..clear()
          ..addAll(all);
        if (all.length > 1 || replace != null) scannedHash = null;
        refreshFirst(sortPhotos: true);
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : '파일을 읽지 못했어요. 형식과 손상 여부를 확인해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (reading || !confirmed || !form.currentState!.validate()) return;
    if (valueOf('execution_year').isNotEmpty &&
        !RegExp(r'^20[0-9]{2}$').hasMatch(valueOf('execution_year'))) {
      setState(() => error = '추가 정보의 시행 연도를 네 자리로 입력해 주세요.');
      return;
    }
    if (grade == null ||
        semester == null ||
        type == null ||
        valueOf('school_code').isEmpty ||
        valueOf('exam_name').isEmpty ||
        valueOf('subject').isEmpty ||
        valueOf('curriculum').isEmpty ||
        int.tryParse(year.text) == null) {
      setState(() => error = '학교와 시험 정보의 빈 항목을 확인해 주세요.');
      return;
    }
    setState(() => busy = true);
    try {
      pending ??= SchoolExamDraft(
        metadata: {
          for (final e in fields.entries)
            if (e.key != 'subject_original') e.key: e.value.text.trim(),
          if (role == 'missing_page') 'contribution': 'missing_page',
          'remove_ink': removeInk,
          'subject_ocr': detected['subject'],
          'subject_original': valueOf('subject_original').isEmpty
              ? null
              : valueOf('subject_original'),
          'standard_subject_id': standard?['id'],
          'page_count': files.fold<int>(0, (n, f) => n + f.pageCount),
          'academic_year': int.tryParse(year.text),
          'grade': grade,
          'semester': semester,
          'exam_type': type,
        },
        files: List.of(files),
        role: role == 'missing_page' ? 'question' : role,
      );
      await widget.repository.submit(pending!);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('시험지를 등록했어요.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message
              : '업로드를 완료하지 못했어요. 같은 자료로 다시 시도할 수 있어요.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalogNames(
      ref,
      curriculum: fields['curriculum']!.text.trim(),
    );
    ref.listen(authStateProvider, (_, next) {
      if (!widget.repository.synthetic &&
          next.value?.userId != widget.repository.owner) {
        setState(() {
          locked = true;
          detected.clear();
          foundSchools.clear();
          profileSchool = null;
          year.clear();
          recent.clear();
          files.clear();
          for (final field in fields.values) {
            field.clear();
          }
          pending = null;
        });
        if (Navigator.canPop(context)) Navigator.pop(context);
      }
    });
    if (locked) {
      return const Scaffold(body: Center(child: Text('계정이 변경되어 자료를 닫았어요.')));
    }
    Widget field(String key, String label, {bool required = true}) =>
        TextFormField(
          controller: fields[key],
          enabled: !busy,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            setState(() => change(key));
          },
          decoration: InputDecoration(labelText: label),
          validator: (v) =>
              required && (v?.trim().isEmpty ?? true) ? '입력해 주세요.' : null,
        );
    Widget choice<T>(
      String label,
      T? value,
      Map<T, String> values,
      ValueChanged<T?> change,
    ) => DropdownButtonFormField<T>(
      key: ValueKey('$label-$value'),
      initialValue: value,
      isExpanded: true,
      validator: (v) => v == null ? '선택해 주세요.' : null,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final e in values.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: busy ? null : change,
    );
    return _schoolPage(
      appBar: AppBar(title: const Text('시험지 업로드', maxLines: 2, softWrap: true)),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(LabSpace.page),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (widget.repository.synthetic) _schoolFixture,
            const LabSectionHeader('촬영 · 파일 선택'),
            const Text(
              '시험지의 과목명과 시험 정보를 자동으로 인식해 드려요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: LabSpace.field),
            _SchoolFieldPair(
              OutlinedButton.icon(
                onPressed: busy ? null : () => pick('camera'),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('카메라 촬영'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => pick('photos'),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('여러 사진'),
              ),
            ),
            const SizedBox(height: LabSpace.button),
            OutlinedButton.icon(
              onPressed: busy ? null : () => pick('pdf'),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('PDF 선택'),
            ),
            const SizedBox(height: LabSpace.caption),
            const Text('파일당 20MB · 총 40쪽 / 80MB', style: AppTokens.caption),
            const SizedBox(height: LabSpace.gap),
            if (files.isNotEmpty)
              LabSectionHeader(
                '스캔 확인 · 총 ${files.fold<int>(0, (n, f) => n + f.pageCount)}쪽',
              ),
            if (files.isNotEmpty)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('자동 필기 제거'),
                subtitle: const Text(
                  '색상 보정 미리보기예요. 최종 PDF에는 글자와 겹친 필기가 남을 수 있어요.',
                ),
                value: removeInk,
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        removeInk = v;
                        confirmed = false;
                        pending = null;
                      }),
              ),
            for (var i = 0; i < files.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: LabSpace.gap),
                child: LabSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _InkPreview(
                        files[i],
                        removeInk,
                        key: ObjectKey(files[i]),
                        onDelete: busy ? null : (page) => dropPage(i, page),
                      ),
                      Text('자료 ${i + 1}', style: LabText.card),
                      if (!files[i].isPdf)
                        TextButton(
                          onPressed: busy ? null : () => pick('camera', i),
                          child: const Text('다시 촬영'),
                        ),
                      const SizedBox(height: LabSpace.caption),
                      Text('${files[i].pageCount}쪽', style: AppTokens.caption),
                      const SizedBox(height: LabSpace.button),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => SchoolExamFilePreview(
                              file: files[i],
                              repository: widget.repository,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('미리보기'),
                      ),
                      const SizedBox(height: LabSpace.button),
                      Wrap(
                        spacing: LabSpace.button,
                        runSpacing: LabSpace.button,
                        children: [
                          IconButton(
                            tooltip: '앞으로',
                            onPressed: busy || i == 0
                                ? null
                                : () => setState(() {
                                    final f = files.removeAt(i);
                                    files.insert(i - 1, f);
                                    refreshFirst();
                                  }),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                          IconButton(
                            tooltip: '뒤로',
                            onPressed: busy || i == files.length - 1
                                ? null
                                : () => setState(() {
                                    final f = files.removeAt(i);
                                    files.insert(i + 1, f);
                                    refreshFirst();
                                  }),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                          IconButton(
                            tooltip: '페이지 삭제',
                            onPressed: busy
                                ? null
                                : () => setState(() {
                                    files.removeAt(i);
                                    refreshFirst();
                                  }),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: LabSpace.section),
            const LabSectionHeader('시험 정보'),
            ...suggestions(),
            choice<String>(
              '자료 유형',
              role,
              const {
                'question': '문제지',
                'missing_page': '누락 페이지',
                'answer': '정답지',
                'explanation': '해설',
              },
              (v) {
                setState(() {
                  role = v!;
                  change('role');
                });
              },
            ),
            const SizedBox(height: LabSpace.field),

            if (widget.repository.synthetic)
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        fields['school_name']!.text = '합성 검수학교';
                        fields['office_code']!.text = 'SYNTH';
                        fields['school_code']!.text = '001';
                        change('school_name');
                      }),
                child: const Text('합성 학교 선택'),
              )
            else
              SchoolSearchPicker(
                enabled: !busy,
                inlineSearch: true,
                onChanged: (school) => setState(() {
                  change('school_name');
                  fill('school_name', school?.name ?? '', school: school);
                }),
              ),
            if (fields['school_name']!.text.isNotEmpty) ...[
              const SizedBox(height: LabSpace.caption),
              Text(fields['school_name']!.text, style: AppTokens.secondary),
            ],
            const SizedBox(height: LabSpace.field),
            field('exam_name', '시험명'),
            const SizedBox(height: LabSpace.field),
            _SchoolFieldPair(
              RawAutocomplete<String>(
                textEditingController: fields['subject'],
                focusNode: subjectFocus,
                optionsBuilder: (value) => examSubjects(value.text, [
                  ...catalog,
                  ...?recent[fields['curriculum']!.text.trim()],
                  ...?recent[''],
                ]),
                onSelected: (_) => setState(() {
                  change('subject');
                  suggestGroup();
                }),
                fieldViewBuilder: (_, controller, focus, submit) =>
                    TextFormField(
                      controller: controller,
                      focusNode: focus,
                      enabled: !busy,
                      onChanged: (_) => setState(() {
                        change('subject');
                        suggestGroup();
                      }),
                      validator: (s) =>
                          s == null || s.trim().isEmpty ? '과목을 입력해 주세요.' : null,
                      decoration: const InputDecoration(
                        labelText: '과목',
                        hintText: '검색 또는 직접 입력',
                      ),
                    ),
                optionsViewBuilder: (context, select, options) => Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    child: SizedBox(
                      width: 200,
                      height: 160,
                      child: ListView(
                        children: [
                          for (final s in options)
                            ListTile(title: Text(s), onTap: () => select(s)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              field('curriculum', '교육과정'),
            ),
            const SizedBox(height: LabSpace.field),
            _SchoolFieldPair(
              TextFormField(
                controller: year,
                enabled: !busy,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() => change('academic_year')),
                decoration: const InputDecoration(labelText: '학년도'),
                validator: (s) =>
                    int.tryParse(s ?? '') == null ? '학년도를 확인해 주세요.' : null,
              ),
              choice<int>(
                '학년',
                grade,
                const {1: '1학년', 2: '2학년', 3: '3학년'},
                (v) => setState(() {
                  change('grade');
                  grade = v!;
                  pending = null;
                }),
              ),
            ),
            const SizedBox(height: LabSpace.field),
            _SchoolFieldPair(
              choice<int>(
                '학기',
                semester,
                const {1: '1학기', 2: '2학기'},
                (v) => setState(() {
                  change('semester');
                  semester = v!;
                  pending = null;
                }),
              ),
              choice<String>('시험 유형', type, examTypeNames, (v) {
                setState(() {
                  change('exam_type');
                  type = v!;
                });
                pending = null;
              }),
            ),
            const SizedBox(height: LabSpace.field),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              subtitle:
                  [
                    valueOf('execution_year'),
                    valueOf('subject_group'),
                    valueOf('subject_original'),
                  ].every((s) => s.isEmpty)
                  ? null
                  : Text(
                      [
                        if (valueOf('execution_year').isNotEmpty)
                          '시행 ${valueOf('execution_year')}년',
                        if (valueOf('subject_group').isNotEmpty)
                          valueOf('subject_group'),
                        if (valueOf('subject_original').isNotEmpty)
                          '원본 ${valueOf('subject_original')}',
                      ].join(' · '),
                    ),
              title: const Text(
                '원본 과목명 · 교과군 · 추가 정보',
                style: AppTokens.secondary,
              ),
              children: [
                for (final entry in {
                  'subject_original': '시험지에 적힌 과목명',
                  'subject_group': '교과군',
                  'execution_year': '시행 연도',
                  'publisher': '출판사',
                  'textbook': '교과서',
                  'scope': '시험 범위',
                  'exam_date': '시행일 YYYY-MM-DD',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: LabSpace.field),
                    child: field(entry.key, entry.value, required: false),
                  ),
              ],
            ),
            const SizedBox(height: LabSpace.section),
            LabSurface(
              color: AppTokens.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('공개 전 검수해요', style: LabText.card),
                  const SizedBox(height: LabSpace.caption),
                  const Text(
                    '원본은 비공개로 보관해요. 이름·학번·답안 흔적과 이용권한을 확인한 뒤 공개 여부를 검수해요.',
                    style: AppTokens.secondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: LabSpace.gap),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: confirmed,
              onChanged: busy || reading
                  ? null
                  : (v) => setState(() => confirmed = v!),
              title: const Text(
                '시험 정보와 파일 순서를 확인했어요. 공개 전 별도 검수가 필요함을 이해했어요.',
                style: AppTokens.body,
              ),
            ),
            const SizedBox(height: LabSpace.gap),
            if (error != null) ...[
              Text(error!, style: const TextStyle(color: AppTokens.dangerInk)),
              const SizedBox(height: LabSpace.button),
            ],
            if (busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: LabSpace.button),
            ],
            FilledButton(
              onPressed: busy || reading || !confirmed || files.isEmpty
                  ? null
                  : save,
              child: const Text('비공개 업로드'),
            ),
          ],
        ),
      ),
    );
  }
}

class SchoolExamFilePreview extends ConsumerStatefulWidget {
  const SchoolExamFilePreview({super.key, required this.file, this.repository});
  final SchoolExamFile file;
  final SchoolExamRepository? repository;
  @override
  ConsumerState<SchoolExamFilePreview> createState() =>
      _SchoolExamFilePreviewState();
}

class _SchoolExamFilePreviewState extends ConsumerState<SchoolExamFilePreview> {
  final pdfController = PdfViewerController();
  bool locked = false;
  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;
    if (repo != null && !repo.synthetic && repo.owner != null) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (auth.value?.userId != repo.owner) locked = true;
    }
    if (locked) {
      return const Scaffold(body: Center(child: Text('계정이 변경되어 자료를 닫았어요.')));
    }
    final file = widget.file;
    return _schoolPage(
      appBar: AppBar(title: Text(file.name, maxLines: 2, softWrap: true)),
      body: file.isPdf
          ? PdfViewer.data(
              file.bytes,
              sourceName: file.hash,
              controller: pdfController,
            )
          : InteractiveViewer(child: Center(child: Image.memory(file.bytes))),
    );
  }
}

String _saveMessage(SchoolExamSaveResult result) => switch (result) {
  SchoolExamSaveResult.saved => 'PDF를 저장했어요.',
  SchoolExamSaveResult.browserRequested =>
    '브라우저에 다운로드를 요청했어요. 다운로드 목록을 확인해 주세요.',
  SchoolExamSaveResult.cancelled => '저장을 취소했어요.',
};

class SchoolExamReadPage extends ConsumerStatefulWidget {
  const SchoolExamReadPage({
    super.key,
    required this.record,
    required this.files,
    required this.repository,
    this.downloadService,
  });
  final SchoolExamRecord record;
  final List<SchoolExamFile> files;
  final SchoolExamRepository repository;
  final SchoolExamDownloadService? downloadService;
  @override
  ConsumerState<SchoolExamReadPage> createState() => _SchoolExamReadPageState();
}

class _SchoolExamReadPageState extends ConsumerState<SchoolExamReadPage> {
  late final downloader = widget.downloadService ?? SchoolExamDownloadService();
  bool busy = false, locked = false;
  late Future<List<SchoolExamVersion>> versions = readVersions();
  Future<List<SchoolExamVersion>> readVersions() async {
    final repo = widget.repository;
    if (repo is SchoolVersionReader && widget.record.canWithdraw) {
      return (repo as SchoolVersionReader).versions(widget.record);
    }
    return [];
  }

  Future<void> openVersion(
    SchoolExamVersion version, {
    bool save = false,
  }) async {
    if (busy || !active) return;
    setState(() => busy = true);
    try {
      final file = await (widget.repository as SchoolVersionReader)
          .fetchVersion(widget.record, version);
      if (!active) return;
      if (save) {
        final status = await downloader.saveFreshPdf(file);
        if (active) notice(_saveMessage(status));
      } else {
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SchoolExamFilePreview(
              file: file,
              repository: widget.repository,
            ),
          ),
        );
      }
    } catch (_) {
      if (active) notice('자료를 열 수 없어요. 새로고침 후 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool get active =>
      mounted &&
      !locked &&
      (widget.repository.synthetic ||
          widget.repository.owner == null ||
          ref.read(authStateProvider).value?.userId == widget.repository.owner);
  void notice(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Future<void> download(SchoolExamFile file) async {
    setState(() => busy = true);
    try {
      final result = await downloader.download(
        repository: widget.repository,
        record: widget.record,
        file: file,
        active: () => active,
      );
      if (!active) return;
      notice(_saveMessage(result));
    } catch (_) {
      if (active) notice('파일을 저장하지 못했어요. 자료 권한과 연결을 확인하고 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> preview(SchoolExamFile file) async {
    setState(() => busy = true);
    try {
      final fresh = await widget.repository.read(widget.record);
      if (!mounted || !active) return;
      final current = fresh.where((f) => f.hash == file.hash).single;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SchoolExamFilePreview(
            file: current,
            repository: widget.repository,
          ),
        ),
      );
    } catch (_) {
      if (active) notice('접근 권한이 없거나 철회된 자료예요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.repository.synthetic && widget.repository.owner != null) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (auth.value?.userId != widget.repository.owner) locked = true;
    }
    if (locked) {
      return const Scaffold(body: Center(child: Text('계정이 변경되어 자료를 닫았어요.')));
    }
    final record = widget.record;
    return _schoolPage(
      appBar: AppBar(
        title: const Text('기출 자료', maxLines: 2, softWrap: true),
        actions: [
          if (!widget.repository.synthetic && widget.repository.owner != null)
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('시험지 신고')),
                    body: FeedbackPage(
                      paper:
                          '${record.school} · ${_schoolTerm(record)} · ${record.subject} · ${record.title}',
                    ),
                  ),
                ),
              ),
              child: const Text('신고'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(LabSpace.page),
        children: [
          if (record.synthetic) _schoolFixture,
          Text(record.school, style: AppTokens.secondary),
          const SizedBox(height: LabSpace.caption),
          Text(_schoolTitle(record), style: LabText.title),
          const SizedBox(height: LabSpace.caption),
          Text(
            '${record.subject} · ${_schoolTerm(record)}',
            style: AppTokens.secondary,
          ),
          const SizedBox(height: LabSpace.gap),
          Wrap(
            spacing: LabSpace.caption,
            runSpacing: LabSpace.caption,
            children: [
              if (record.status == 'approved')
                const _SchoolBadge('무료', highlight: true),
              _SchoolBadge(
                record.status == 'approved' ? '검수 완료' : record.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: LabSpace.section),
          if (record.canWithdraw &&
              widget.repository is SchoolVersionReader &&
              record.status != 'withdrawn') ...[
            FutureBuilder<List<SchoolExamVersion>>(
              future: versions,
              builder: (context, snapshot) {
                final files = snapshot.data ?? const <SchoolExamVersion>[];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text('내 시험지', style: LabText.card)),
                        IconButton(
                          tooltip: '새로고침',
                          onPressed: busy
                              ? null
                              : () => setState(() => versions = readVersions()),
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    if (snapshot.hasError)
                      const Text('다른 버전을 불러오지 못했어요. 원본은 아래에서 확인하세요.'),
                    if (files.isNotEmpty)
                      const Text(
                        '검토용 자료예요. 수식과 그림은 원본도 함께 확인하세요.',
                        style: AppTokens.caption,
                      ),
                    for (final version in files)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(version.label),
                        subtitle: Text('${version.pages}쪽 · 미리보기'),
                        onTap: busy ? null : () => openVersion(version),
                        trailing: IconButton(
                          tooltip: '${version.label} 다운로드',
                          icon: const Icon(Icons.download_outlined),
                          onPressed: busy
                              ? null
                              : () => openVersion(version, save: true),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: LabSpace.gap),
            Text('원본', style: LabText.card),
            const SizedBox(height: LabSpace.gap),
          ],
          if (widget.files.isEmpty)
            const Text(
              '열람할 파일이 없어요. 검수 상태를 확인해 주세요.',
              style: AppTokens.secondary,
            ),
          if (busy) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: LabSpace.gap),
          ],
          for (final file in widget.files)
            Padding(
              padding: const EdgeInsets.only(bottom: LabSpace.gap),
              child: LabSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTokens.primarySoft,
                            borderRadius: BorderRadius.circular(
                              AppTokens.radiusMd,
                            ),
                          ),
                          child: Icon(
                            file.isPdf
                                ? Icons.picture_as_pdf_outlined
                                : Icons.image_outlined,
                            color: AppTokens.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: LabSpace.button),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(file.roleLabel, style: LabText.card),
                              const SizedBox(height: LabSpace.caption),
                              Text(
                                '${file.name} · ${file.pageCount}쪽',
                                style: AppTokens.caption,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: LabSpace.gap),
                    if (!widget.repository.synthetic) ...[
                      InkWell(
                        onTap: busy ? null : () => preview(file),
                        child: _ScanThumb(file, key: ObjectKey(file)),
                      ),
                      const SizedBox(height: LabSpace.gap),
                    ],
                    if (file.isPdf)
                      _SchoolFieldPair(
                        OutlinedButton.icon(
                          onPressed: busy ? null : () => preview(file),
                          icon: const Icon(Icons.visibility_outlined, size: 20),
                          label: const Text('미리보기'),
                        ),
                        FilledButton.icon(
                          onPressed: busy ? null : () => download(file),
                          icon: const Icon(Icons.download_outlined, size: 20),
                          label: const Text('다운로드'),
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => preview(file),
                        icon: const Icon(Icons.visibility_outlined),
                        label: const Text('미리보기'),
                      ),
                  ],
                ),
              ),
            ),
          if ((record.canWithdraw || record.status != 'approved') &&
              record.status != 'withdrawn') ...[
            const SizedBox(height: LabSpace.gap),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      try {
                        await widget.repository.withdraw(record);
                        if (context.mounted && active) Navigator.pop(context);
                      } catch (_) {
                        if (active) notice('철회하지 못했어요. 다시 확인해 주세요.');
                      }
                    },
              child: const Text('내 업로드 철회'),
            ),
          ],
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
      horizontal: AppTokens.space8,
      vertical: AppTokens.space4,
    ),
    decoration: BoxDecoration(
      color: AppTokens.primarySoft,
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
    ),
    child: Text(
      label,
      style: AppTokens.caption.copyWith(color: AppTokens.textPrimary),
    ),
  );
}

class SchoolExamMenu extends ConsumerWidget {
  const SchoolExamMenu({super.key, required this.onOpen});
  final ValueChanged<Widget> onOpen;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final client = ref.watch(supabaseClientProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LabSectionHeader('학교별 시험 대비'),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => onOpen(const SchoolExamsPage()),
                child: const Text('학교별 기출문제'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: client == null
                    ? null
                    : () => onOpen(
                        SchoolExamUploadPage(
                          repository: SupabaseSchoolExamRepository(client),
                        ),
                      ),
                child: const Text('시험지 등록'),
              ),
            ),
          ],
        ),
        TextButton.icon(
          icon: const Icon(Icons.auto_awesome_outlined),
          onPressed: client == null
              ? null
              : () => onOpen(
                  ExamSetup(null, SupabaseSchoolExamRepository(client)),
                ),
          label: const Text('수업 자료로 응용 문제 만들기'),
        ),
        TextButton(
          onPressed: () => onOpen(const SchoolExamsPage(uploadsOnly: true)),
          child: const Text('나의 자료 · 응용 문제'),
        ),
      ],
    );
  }
}

class _ExamActions extends StatelessWidget {
  const _ExamActions({
    required this.row,
    required this.repository,
    required this.view,
    required this.download,
  });
  final SchoolExamRecord row;
  final SchoolExamRepository repository;
  final VoidCallback view, download;
  @override
  Widget build(BuildContext context) {
    final buttons = <Widget>[
      OutlinedButton(onPressed: view, child: const Text('시험지 보기')),
      OutlinedButton(onPressed: download, child: const Text('다운로드')),
      if (row.data['ai_allowed'] == true &&
          row.data['material_role'] == 'question' &&
          supportsExamGeneration(row.subject))
        FilledButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => ExamSetup(row, repository)),
          ),
          child: const Text('응용 문제 만들기'),
        ),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final stack =
            c.maxWidth <
            MediaQuery.textScalerOf(context)
                .scale(buttons.length == 3 ? 435 : 280);
        final h = MediaQuery.textScalerOf(context).scale(50);
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final b in buttons)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SizedBox(height: h, child: b),
                ),
            ],
          );
        }
        return Row(
          children: [
            for (final b in buttons)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SizedBox(height: h, child: b),
                ),
              ),
          ],
        );
      },
    );
  }
}

enum Difficulty { basic, standard, advanced }

class ExamSetup extends ConsumerStatefulWidget {
  const ExamSetup(this.exam, this.repository, {super.key});
  final SchoolExamRecord? exam;
  final SchoolExamRepository repository;
  @override
  ConsumerState<ExamSetup> createState() => _SetupState();
}

class _SetupState extends ConsumerState<ExamSetup> {
  bool closed = false;
  Difficulty _difficulty = Difficulty.standard;
  int _count = 10;
  final TextEditingController _range = TextEditingController();
  String _subject = '국어';
  String _kind = 'print';
  final _files = <SchoolExamFile>[];
  final _types = <String>[];
  SchoolExamDraft? _pending;
  bool _picking = false;
  Future<void> _attach(String source) async {
    if (_picking || _starting) return;
    setState(() => _picking = true);
    try {
      final files = await _pickFiles(source);
      if (!mounted || closed || files.isEmpty) return;
      final batch = SchoolExamDraft(
        metadata: {
          'subject': widget.exam?.subject ?? _subject,
          'kinds': [..._types, for (final _ in files) _kind],
        },
        files: [..._files, ...files],
        role: 'lesson',
      );
      batch.validate();
      setState(() {
        _pending = null;
        _files.addAll(files);
        _types.addAll(List.filled(files.length, _kind));
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is FormatException ? e.message : '파일을 확인해 주세요.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Widget attachments() => LabSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.exam == null ? '수업 자료 추가' : '수업 자료 추가 (선택)',
          style: LabText.card,
        ),
        const SizedBox(height: 8),
        const Text(
          '수업 프린트나 교과서 자료를 추가하면 시험 범위에 더 맞는 문제를 만들 수 있어요.',
          style: AppTokens.secondary,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _kind,
          isExpanded: true,
          decoration: const InputDecoration(labelText: '자료 유형'),
          items: [
            for (final k in lessonKinds.entries)
              DropdownMenuItem(value: k.key, child: Text(k.value)),
          ],
          onChanged: (v) => setState(() => _kind = v!),
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => _attach('camera'),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('사진 촬영'),
            ),
            TextButton.icon(
              onPressed: () => _attach('photos'),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('사진 추가'),
            ),
            TextButton.icon(
              onPressed: () => _attach('pdf'),
              icon: const Icon(Icons.attach_file),
              label: const Text('PDF 추가'),
            ),
          ],
        ),
        if (_picking) const LinearProgressIndicator(),
        for (var i = 0; i < _files.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${lessonKinds[_types[i]]} · ${_files[i].pageCount}쪽'),
            subtitle: Text(
              _files[i].name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => SchoolExamFilePreview(
                  file: _files[i],
                  repository: widget.repository,
                ),
              ),
            ),
            trailing: IconButton(
              tooltip: '첨부 삭제',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _files.removeAt(i);
                _types.removeAt(i);
                _pending = null;
              }),
            ),
          ),
        const Text('첨부한 자료는 나만 볼 수 있어요.', style: AppTokens.caption),
      ],
    ),
  );
  bool _starting = false;

  @override
  void dispose() {
    _range.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final r = widget.repository;
    if (r is! SupabaseSchoolExamRepository || _starting) return;
    setState(() => _starting = true);
    try {
      r.checkOwner();
      String? lesson;
      if (_files.isNotEmpty) {
        _pending ??= SchoolExamDraft(
          role: 'lesson',
          metadata: {
            'subject': widget.exam?.subject ?? _subject,
            'kinds': List<String>.of(_types),
          },
          files: List.of(_files),
        );
        lesson = await r.upload(_pending!);
      }
      r.checkOwner();
      await r.client.rpc<dynamic>(
        'school_exam_request',
        params: {
          'p_id': widget.exam?.id,
          'p_lesson': lesson,
          'p_count': _count,
          'p_level': _difficulty.name,
          'p_scope': _range.text.trim(),
        },
      );
      r.checkOwner();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('요청을 저장하지 못했어요.')));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.repository.synthetic) {
      final auth = ref.watch(authStateProvider);
      if (auth.isLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (auth.value?.userId != widget.repository.owner) {
        closed = true;
        _files.clear();
        _types.clear();
        _pending = null;
      }
      if (closed) {
        return const Scaffold(body: Center(child: Text('계정이 변경되어 자료를 닫았어요.')));
      }
    }
    return _schoolPage(
      appBar: AppBar(title: const Text('AI 응용 문제')),
      body: AbsorbPointer(
        absorbing: _picking || _starting,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.exam == null)
              DropdownButtonFormField<String>(
                initialValue: _subject,
                decoration: const InputDecoration(labelText: '과목'),
                items: [
                  for (final name in const ['국어', '영어', '수학'])
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: (v) => setState(() {
                  _subject = v!;
                  _pending = null;
                }),
              )
            else ...[
              Text(widget.exam!.title, style: LabText.card),
              Align(
                alignment: Alignment.centerLeft,
                child: _Pill(widget.exam!.subject),
              ),
            ],
            const SizedBox(height: 12),
            attachments(),
            const SizedBox(height: AppTokens.space12),
            LabSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('난이도', style: LabText.card),
                  const SizedBox(height: AppTokens.space8),
                  SegmentedButton<Difficulty>(
                    segments: const [
                      ButtonSegment(value: Difficulty.basic, label: Text('기본')),
                      ButtonSegment(
                        value: Difficulty.standard,
                        label: Text('실전'),
                      ),
                      ButtonSegment(
                        value: Difficulty.advanced,
                        label: Text('심화'),
                      ),
                    ],
                    selected: {_difficulty},
                    onSelectionChanged: (s) =>
                        setState(() => _difficulty = s.first),
                  ),
                  const SizedBox(height: AppTokens.space16),
                  Text('문항 수', style: LabText.card),
                  const SizedBox(height: AppTokens.space8),
                  Wrap(
                    spacing: AppTokens.space8,
                    children: [
                      for (final n in const [5, 10, 20])
                        ChoiceChip(
                          label: Text(
                            '$n문항',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          selected: _count == n,
                          onSelected: (_) => setState(() => _count = n),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space16),
                  TextField(
                    controller: _range,
                    maxLength: 200,
                    decoration: InputDecoration(
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      labelText: '시험 범위',
                      counterText: '',
                      hintText: widget.exam == null ? '수업 자료 전체' : '원본 시험 전체',
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
            if ((widget.exam == null ||
                    supportsExamGeneration(widget.exam!.subject)) &&
                (widget.exam == null ||
                    widget.exam!.data['ai_allowed'] == true) &&
                widget.repository.owner != null)
              FilledButton(
                onPressed:
                    _starting ||
                        _picking ||
                        (widget.exam == null && _files.isEmpty)
                    ? null
                    : submit,
                child: const Text('응용 문제 요청 저장'),
              )
            else
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: Text('응용 문제 생성 준비 중', style: AppTokens.secondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _Library extends StatefulWidget {
  const _Library({required this.repository});
  final SupabaseSchoolExamRepository repository;
  @override
  State<_Library> createState() => _LibraryState();
}

class _LibraryState extends State<_Library> {
  Future<List<Map<String, dynamic>>> load() async {
    final r = widget.repository;
    r.checkOwner();
    final rows = await r.client.rpc<dynamic>('school_exam_library');
    r.checkOwner();
    return (rows as List<dynamic>).cast<Map<String, dynamic>>();
  }

  late final jobs = load();
  Future<void> download(String path, String label, bool preview) async {
    final r = widget.repository;
    try {
      r.checkOwner();
      final bytes = await r.client.storage
          .from('school-exam-results')
          .download(path);
      r.checkOwner();
      if (!mounted) return;
      if (preview) {
        final file = await SchoolExamFile.inspect('$label.pdf', bytes);
        r.checkOwner();
        if (mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => SchoolExamFilePreview(file: file, repository: r),
            ),
          );
        }
      } else {
        await saveSchoolExamPdf(bytes, '$label.pdf');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('파일을 열지 못했어요.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: jobs,
        builder: (_, snapshot) => Column(
          children: [
            if (snapshot.hasError) const Text('응용 문제를 불러오지 못했어요.'),
            for (final job in snapshot.data ?? [])
              LabSurface(
                child: Column(
                  children: [
                    Text("${job['title']} · ${job['subject']}"),
                    if (job['status'] != 'ready')
                      Text(job['status'] == 'failed' ? '생성 실패' : '생성 대기 중')
                    else
                      for (final entry in {
                        'questions': '문제지',
                        'solutions': '정답·해설',
                      }.entries)
                        ListTile(
                          title: Text(entry.value),
                          onTap: () => download(
                            job[entry.key] as String,
                            entry.value,
                            true,
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.download),
                            onPressed: () => download(
                              job[entry.key] as String,
                              entry.value,
                              false,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
          ],
        ),
      );
}

// Local preview only. Keep the unmodified encoded source for private upload.
Uint8List _recognitionBytes(Uint8List raw) => _adjustPage(raw, 2200);
Uint8List _previewBytes(Uint8List raw) => _adjustPage(raw, 900);
Uint8List _adjustPage(Uint8List raw, int size) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) throw const FormatException();
  final frame = img.bakeOrientation(decoded);
  final preview = frame.width > frame.height
      ? img.copyResize(frame, width: size)
      : img.copyResize(frame, height: size);
  return img.encodeJpg(
    img.adjustColor(preview, contrast: 1.08, brightness: 1.035),
    quality: 92,
  );
}

class _ScanThumb extends StatefulWidget {
  const _ScanThumb(this.file, {super.key});
  final SchoolExamFile file;
  @override
  State<_ScanThumb> createState() => _ScanThumbState();
}

class _ScanThumbState extends State<_ScanThumb> {
  late final result = widget.file.isPdf
      ? firstPagePreview(widget.file)
      : compute(_previewBytes, widget.file.bytes);
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: result,
    builder: (_, snap) {
      if (snap.hasError) return const Text('원본 미리보기에서 확인해 주세요.');
      if (!snap.hasData) return const LinearProgressIndicator();
      return SizedBox(
        height: 190,
        child: InteractiveViewer(maxScale: 5, child: Image.memory(snap.data!)),
      );
    },
  );
}

Future<List<SchoolExamFile>> _pickFiles(String kind) async {
  List<XFile> selected = [];
  if (kind == 'pdf') {
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF',
          extensions: ['pdf'],
          mimeTypes: ['application/pdf'],
          uniformTypeIdentifiers: ['com.adobe.pdf'],
        ),
      ],
    );
    if (f != null) selected = [f];
  } else if (kind == 'camera') {
    final f = await ImagePicker().pickImage(source: ImageSource.camera);
    if (f != null) selected = [f];
  } else {
    selected = await ImagePicker().pickMultiImage();
  }
  final added = <SchoolExamFile>[];
  for (final file in selected) {
    if (await file.length() > 20 * 1024 * 1024) {
      throw const FormatException('파일당 20MB 이하로 선택해 주세요.');
    }
    added.add(
      await SchoolExamFile.inspect(file.name, await file.readAsBytes()),
    );
  }
  return added;
}

Future<Uint8List> firstPagePreview(
  SchoolExamFile file, {
  int size = 900,
  int pageIndex = 0,
}) async {
  final doc = await PdfDocument.openData(file.bytes, sourceName: file.hash);
  try {
    final page = doc.pages[pageIndex];
    final longest = page.width > page.height ? page.width : page.height;
    if (!longest.isFinite || longest <= 0) throw const FormatException();
    final raster = await page.render(
      fullWidth: page.width * size / longest,
      fullHeight: page.height * size / longest,
    );
    if (raster == null) throw const FormatException();
    ui.Image? image;
    try {
      image = await raster.createImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw const FormatException();
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image?.dispose();
      raster.dispose();
    }
  } finally {
    await doc.dispose();
  }
}

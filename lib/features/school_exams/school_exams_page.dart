import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/supabase/supabase_providers.dart';
import 'school_exams.dart';
import 'school_exam_download.dart';
import '../school/domain/school.dart';
import '../school/presentation/school_search_picker.dart';
import '../school/school_providers.dart';

class SchoolExamsPage extends ConsumerStatefulWidget {
  const SchoolExamsPage({
    super.key,
    this.repository,
    this.uploadsOnly = false,
    this.initialSchool,
    this.downloadService,
  });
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.uploadsOnly ? '업로드 및 검수 상태' : '우리 학교 기출문제'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.repository?.synthetic == true)
            const Text('격리 검수 · 합성 자료이며 실제 학교 기출문제가 아닙니다.'),
          const Text('공개 검수와 이용권한 확인을 마친 기출문제는 무료예요.'),
          if (!widget.uploadsOnly) ...[
            TextField(
              controller: school,
              onChanged: (_) => selectedSchool = null,
              decoration: const InputDecoration(
                labelText: '학교 검색 · 없으면 다른 학교도 찾아보세요',
              ),
            ),
            if (selectedSchool != null)
              Text('선택한 학교 · ${selectedSchool!.name}'),
            if (widget.repository?.synthetic != true)
              ExpansionTile(
                title: const Text('학교 코드로 정확히 찾기'),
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
            TextField(
              controller: subject,
              decoration: const InputDecoration(labelText: '과목'),
            ),
            TextField(
              controller: year,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '학년도'),
            ),
            Wrap(
              spacing: 12,
              children: [
                DropdownButton<int>(
                  value: grade,
                  hint: const Text('모든 학년'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('모든 학년')),
                    for (final v in [1, 2, 3])
                      DropdownMenuItem(value: v, child: Text('$v학년')),
                  ],
                  onChanged: (v) => setState(() => grade = v),
                ),
                DropdownButton<int>(
                  value: semester,
                  hint: const Text('모든 학기'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('모든 학기')),
                    for (final v in [1, 2])
                      DropdownMenuItem(value: v, child: Text('$v학기')),
                  ],
                  onChanged: (v) => setState(() => semester = v),
                ),
                DropdownButton<String>(
                  value: examType,
                  hint: const Text('모든 시험'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('모든 시험')),
                    DropdownMenuItem(value: 'midterm', child: Text('중간')),
                    DropdownMenuItem(value: 'final', child: Text('기말')),
                    DropdownMenuItem(value: 'performance', child: Text('수행평가')),
                    DropdownMenuItem(value: 'other', child: Text('기타')),
                  ],
                  onChanged: (v) => setState(() => examType = v),
                ),
              ],
            ),
            FilledButton(
              onPressed: loading ? null : load,
              child: const Text('검색'),
            ),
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
            icon: const Icon(Icons.upload_file),
            label: const Text('시험지 업로드'),
          ),
          if (!widget.uploadsOnly && repo?.owner != null)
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
          if (repo?.owner == null) const Text('업로드와 내 자료 확인은 로그인이 필요해요.'),
          if (loading) const LinearProgressIndicator(),
          if (error != null) ...[
            Text(error!),
            TextButton(onPressed: load, child: const Text('다시 시도')),
          ],
          if (!loading && error == null && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('자료가 아직 없어요. 학교 조건을 지우면 다른 학교 자료를 찾을 수 있어요.'),
            ),
          for (final row in rows)
            Card(
              child: ListTile(
                isThreeLine: true,
                title: Text(row.title),
                subtitle: Text(
                  '${row.school} · ${row.subject} · ${row.data['academic_year']}학년도\n${row.data['grade']}학년 ${row.data['semester']}학기 · ${row.roleLabel} · ${row.statusLabel}${row.synthetic ? ' · 합성 검수자료' : ''}',
                ),
                onTap: () async {
                  try {
                    final capturedRepo = repo!;
                    final files = await capturedRepo.read(row);
                    if (repo != capturedRepo) return;
                    if (!context.mounted) return;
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
                    load();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('접근 권한이 없거나 철회된 자료예요.')),
                      );
                    }
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class SchoolExamUploadPage extends ConsumerStatefulWidget {
  const SchoolExamUploadPage({super.key, required this.repository});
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
      'publisher',
      'textbook',
      'scope',
      'exam_date',
    ])
      k: TextEditingController(),
  };
  final year = TextEditingController(
    text: DateTime.now().toUtc().add(const Duration(hours: 9)).year.toString(),
  );
  final files = <SchoolExamFile>[];
  int grade = 1, semester = 1;
  String type = 'midterm', role = 'question';
  bool confirmed = false, busy = false, locked = false;
  @override
  void initState() {
    super.initState();
    if (!widget.repository.synthetic) {
      Future.microtask(() async {
        try {
          final school = await ref.read(schoolSelectionProvider.future);
          if (!mounted ||
              locked ||
              fields['school_code']!.text.isNotEmpty ||
              school == null) {
            return;
          }
          setState(() {
            fields['school_name']!.text = school.name;
            fields['office_code']!.text = school.officeCode;
            fields['school_code']!.text = school.schoolCode;
          });
        } catch (_) {
          /* Manual NEIS selection remains available. */
        }
      });
    }
  }

  String? error;
  SchoolExamDraft? pending;
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    year.dispose();
    super.dispose();
  }

  Future<void> pick(String kind) async {
    setState(() => busy = true);
    try {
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
      if (!mounted || locked) return;
      final all = [...files, ...added];
      if (all.fold<int>(0, (n, f) => n + f.pageCount) > 40 ||
          all.fold<int>(0, (n, f) => n + f.bytes.length) > 80 * 1024 * 1024) {
        throw const FormatException('전체 40쪽, 80MB 제한을 확인해 주세요.');
      }
      if (all.map((f) => f.hash).toSet().length != all.length) {
        throw const FormatException('동일한 파일이 이미 있어요.');
      }
      setState(() {
        files.addAll(added);
        pending = null;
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
    if (!form.currentState!.validate() || !confirmed) return;
    setState(() => busy = true);
    try {
      pending ??= SchoolExamDraft(
        metadata: {
          for (final e in fields.entries) e.key: e.value.text.trim(),
          'academic_year': int.tryParse(year.text),
          'grade': grade,
          'semester': semester,
          'exam_type': type,
        },
        files: List.of(files),
        role: role,
      );
      await widget.repository.submit(pending!);
      if (mounted) Navigator.pop(context);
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
    ref.listen(authStateProvider, (_, next) {
      if (!widget.repository.synthetic &&
          next.value?.userId != widget.repository.owner) {
        setState(() {
          locked = true;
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
    return Scaffold(
      appBar: AppBar(title: const Text('시험지 업로드')),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              '원본은 비공개로 보관해요. 이름·학번·답안 흔적은 검수하며, 업로드만으로 공개되지 않아요. 자료 전체 40쪽·80MB, 파일당 20MB까지 지원해요.',
            ),
            if (widget.repository.synthetic)
              OutlinedButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        fields['school_name']!.text = '합성 검수학교';
                        fields['office_code']!.text = 'SYNTH';
                        fields['school_code']!.text = '001';
                        pending = null;
                      }),
                child: const Text('합성 학교 선택'),
              )
            else
              SchoolSearchPicker(
                enabled: !busy,
                inlineSearch: true,
                onChanged: (school) => setState(() {
                  fields['school_name']!.text = school?.name ?? '';
                  fields['office_code']!.text = school?.officeCode ?? '';
                  fields['school_code']!.text = school?.schoolCode ?? '';
                  pending = null;
                }),
              ),
            if (fields['school_name']!.text.isNotEmpty)
              Text('선택한 학교: ${fields['school_name']!.text}'),
            for (final entry in {
              'exam_name': '실제 시험 명칭',
              'subject': '과목',
              'curriculum': '교육과정',
              'publisher': '출판사 (선택)',
              'textbook': '교과서 (선택)',
              'scope': '시험 범위 (선택)',
              'exam_date': '시행일 YYYY-MM-DD (선택)',
            }.entries)
              TextFormField(
                controller: fields[entry.key],
                enabled: !busy,
                onChanged: (_) => pending = null,
                decoration: InputDecoration(labelText: entry.value),
                validator: (v) =>
                    ![
                          'publisher',
                          'textbook',
                          'scope',
                          'exam_date',
                        ].contains(entry.key) &&
                        (v?.trim().isEmpty ?? true)
                    ? '입력해 주세요.'
                    : null,
              ),
            TextFormField(
              controller: year,
              enabled: !busy,
              keyboardType: TextInputType.number,
              onChanged: (_) => pending = null,
              decoration: const InputDecoration(labelText: '학년도'),
              validator: (s) =>
                  int.tryParse(s ?? '') == null ? '학년도를 확인해 주세요.' : null,
            ),
            Wrap(
              spacing: 16,
              children: [
                DropdownButton<int>(
                  value: grade,
                  items: [
                    for (final n in [1, 2, 3])
                      DropdownMenuItem(value: n, child: Text('$n학년')),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          grade = v!;
                          pending = null;
                        }),
                ),
                DropdownButton<int>(
                  value: semester,
                  items: [
                    for (final n in [1, 2])
                      DropdownMenuItem(value: n, child: Text('$n학기')),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() {
                          semester = v!;
                          pending = null;
                        }),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: type,
              decoration: const InputDecoration(labelText: '표준 시험 유형'),
              items: const [
                DropdownMenuItem(value: 'midterm', child: Text('중간고사')),
                DropdownMenuItem(value: 'final', child: Text('기말고사')),
                DropdownMenuItem(value: 'performance', child: Text('수행평가')),
                DropdownMenuItem(value: 'other', child: Text('기타')),
              ],
              onChanged: busy
                  ? null
                  : (v) {
                      type = v!;
                      pending = null;
                    },
            ),
            DropdownButtonFormField<String>(
              initialValue: role,
              decoration: const InputDecoration(labelText: '자료 유형'),
              items: const [
                DropdownMenuItem(value: 'question', child: Text('문제지')),
                DropdownMenuItem(value: 'answer', child: Text('정답표')),
                DropdownMenuItem(value: 'explanation', child: Text('해설')),
              ],
              onChanged: busy
                  ? null
                  : (v) {
                      role = v!;
                      pending = null;
                    },
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final e in {
                  'camera': '카메라 촬영',
                  'photos': '여러 사진',
                  'pdf': 'PDF 선택',
                }.entries)
                  OutlinedButton(
                    onPressed: busy ? null : () => pick(e.key),
                    child: Text(e.value),
                  ),
              ],
            ),
            for (var i = 0; i < files.length; i++)
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SchoolExamFilePreview(
                            file: files[i],
                            repository: widget.repository,
                          ),
                        ),
                      ),
                      child: Text(
                        '${i + 1}. ${files[i].name} · ${files[i].pageCount}쪽',
                      ),
                    ),
                    Wrap(
                      children: [
                        IconButton(
                          tooltip: '앞으로',
                          onPressed: busy || i == 0
                              ? null
                              : () => setState(() {
                                  final f = files.removeAt(i);
                                  files.insert(i - 1, f);
                                  pending = null;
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
                                  pending = null;
                                }),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        IconButton(
                          tooltip: '페이지 삭제',
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  files.removeAt(i);
                                  pending = null;
                                }),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: confirmed,
              onChanged: busy ? null : (v) => setState(() => confirmed = v!),
              title: const Text('시험 정보와 파일 순서를 확인했어요. 공개 전 별도 검수가 필요함을 이해했어요.'),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (busy) const LinearProgressIndicator(),
            FilledButton(
              onPressed: busy || !confirmed || files.isEmpty ? null : save,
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
    return Scaffold(
      appBar: AppBar(title: Text(file.name)),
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
      notice(switch (result) {
        SchoolExamSaveResult.saved => 'PDF를 저장했어요.',
        SchoolExamSaveResult.browserRequested =>
          '브라우저에 다운로드를 요청했어요. 다운로드 목록을 확인해 주세요.',
        SchoolExamSaveResult.cancelled => '저장을 취소했어요.',
      });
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
    return Scaffold(
      appBar: AppBar(title: Text(record.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${record.school} · ${record.subject}'),
          Text(record.statusLabel),
          if (record.status == 'approved')
            const Text('검수된 공개 자료 · 무료 열람 및 PDF 다운로드'),
          if (record.synthetic) const Text('합성 검수자료 · 실제 기출 아님'),
          if (widget.files.isEmpty)
            const Text('열람할 파일이 없어요. 파일 검증 또는 검수 완료가 필요해요.'),
          if (busy) const LinearProgressIndicator(),
          for (final file in widget.files)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      file.roleLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text('${file.name} · ${file.pageCount}쪽'),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: busy ? null : () => preview(file),
                          icon: const Icon(Icons.visibility_outlined),
                          label: const Text('미리보기'),
                        ),
                        if (file.isPdf)
                          TextButton.icon(
                            onPressed: busy ? null : () => download(file),
                            icon: const Icon(Icons.download_outlined),
                            label: const Text('무료 다운로드'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if ((record.canWithdraw || record.status != 'approved') &&
              record.status != 'withdrawn')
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
      ),
    );
  }
}

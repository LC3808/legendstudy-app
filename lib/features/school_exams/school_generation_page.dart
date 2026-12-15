import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../internal_grades/lab_presentation.dart';
import 'school_exam_download.dart';
import 'school_exam_generation.dart';
import 'school_generation_repository.dart';
import 'school_generation_share.dart';
import 'school_exams.dart';

typedef SchoolGenerationShare = Future<ShareResultStatus> Function(
  List<SchoolExamFile>,
  Rect,
);

class SchoolGenerationPage extends StatefulWidget {
  const SchoolGenerationPage({
    super.key,
    required this.repository,
    this.share,
    this.save,
  });
  final SchoolGenerationRepository repository;
  final SchoolGenerationShare? share;
  final SchoolExamSavePdf? save;
  @override
  State<SchoolGenerationPage> createState() => _SchoolGenerationPageState();
}

class _SchoolGenerationPageState extends State<SchoolGenerationPage> {
  List<SchoolGenerationSource> sources = [];
  final selected = <String>{};
  String difficulty = 'standard';
  int count = 3;
  bool loading = true, busy = false;
  String? error;
  SchoolGenerationJob? job;
  SchoolExamGenerationResult? result;
  Map<String, dynamic>? pendingRequest;
  int epoch = 0;
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  bool get active =>
      mounted && widget.repository.enabled && widget.repository.preview;
  @override
  void initState() {
    super.initState();
    if (widget.repository.multiSubject) count = 2;
    load();
  }

  @override
  void didUpdateWidget(covariant SchoolGenerationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      epoch++;
      sources = [];
      selected.clear();
      result = null;
      job = null;
      pendingRequest = null;
      count = widget.repository.multiSubject ? 2 : 3;
      difficulty = 'standard';
      loading = true;
      busy = false;
      load();
    }
  }

  Future<void> load() async {
    if (!active) {
      if (mounted) setState(() => loading = false);
      return;
    }
    final repo = widget.repository, stamp = epoch;
    try {
      final values = await repo.sources();
      if (!active || stamp != epoch) return;
      setState(() {
        sources = values;
        loading = false;
        error = null;
      });
    } catch (_) {
      if (mounted && stamp == epoch) {
        setState(() {
          loading = false;
          error = '문항 목록을 불러오지 못했어요. 다시 시도해 주세요.';
        });
      }
    }
  }

  Future<void> generate({bool retry = false}) async {
    if (busy || !active) return;
    final repo = widget.repository, stamp = epoch;
    pendingRequest ??= {
      'request_id': const Uuid().v4(),
      'sources': [
        for (final s in sources.where((s) => selected.contains(s.id)))
          s.reference(),
      ],
      'scope': widget.repository.multiSubject
          ? 'authored_subject'
          : 'linear_equation',
      'difficulty': difficulty,
      'count': count,
    };
    setState(() {
      busy = true;
      error = null;
    });
    try {
      var current = job;
      current ??= await repo.submit(pendingRequest!);
      if (!active || stamp != epoch) return;
      setState(() => job = current);
      if (retry) current = await repo.retry(current.id);
      if (current.state == 'queued') {
        setState(
          () =>
              job = SchoolGenerationJob({...current!.data, 'state': 'running'}),
        );
        current = await repo.run(current.id);
      } else {
        current = await repo.status(current.id);
      }
      if (!active || stamp != epoch) return;
      final completed = current.state == 'completed'
          ? await repo.result(current.id)
          : null;
      if (!active || stamp != epoch) return;
      if (mounted && completed != null) {
        UsageActions.recordLab(
          context,
          AnalyticsEvents.schoolAiResult,
          localKey: current.id,
        );
      }
      setState(() {
        job = current;
        result = completed;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && stamp == epoch && scroll.hasClients) scroll.jumpTo(0);
      });
    } catch (_) {
      if (mounted && stamp == epoch) {
        setState(() {
          result = null;
          error = '작업 상태를 확인하지 못했어요. 선택 내용은 유지했어요. 상태를 다시 확인해 주세요.';
        });
      }
    } finally {
      if (mounted && stamp == epoch) setState(() => busy = false);
    }
  }

  void notice(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> export(
    String action, {
    bool answers = false,
    Rect? origin,
  }) async {
    if (busy || !active || job == null) return;
    final repo = widget.repository, stamp = epoch;
    setState(() => busy = true);
    try {
      // Re-check rights/source revision for every view, download and share.
      final fresh = await repo.result(job!.id);
      if (!mounted || !active || stamp != epoch) return;
      final file = answers ? fresh.answerExplanation.file : fresh.question.file;
      if (action == 'preview') {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => LabPageTheme(
              child: Scaffold(
                appBar: AppBar(title: Text(file.roleLabel)),
                body: PdfViewer.data(file.bytes, sourceName: file.hash),
              ),
            ),
          ),
        );
      } else if (action == 'download') {
        final saved = await (widget.save ?? saveSchoolExamPdf)(
          file.bytes,
          file.name,
        );
        if (!active || stamp != epoch) return;
        notice(switch (saved) {
          SchoolExamSaveResult.saved => 'PDF를 저장했어요.',
          SchoolExamSaveResult.cancelled => '저장을 취소했어요.',
          SchoolExamSaveResult.browserRequested => '브라우저 다운로드 목록을 확인해 주세요.',
        });
      } else {
        final shared = await (widget.share ?? shareSchoolGenerationPdfs)([
          fresh.question.file,
          fresh.answerExplanation.file,
        ], origin!);
        if (!active || stamp != epoch) return;
        notice(
          shared == ShareResultStatus.dismissed
              ? '공유를 취소했어요.'
              : '공유 화면을 요청했어요. 웹에서는 파일이 다운로드될 수 있어요.',
        );
      }
    } catch (_) {
      if (mounted && stamp == epoch) {
        setState(() {
          result = null;
          error = '원본의 권한이나 버전이 변경되었을 수 있어요. 작업 상태를 다시 확인해 주세요.';
        });
      }
    } finally {
      if (mounted && stamp == epoch) setState(() => busy = false);
    }
  }

  Widget gap([double height = LabSpace.field]) => SizedBox(height: height);
  Widget document(SchoolExamGeneratedPdf pdf, bool answers) => LabSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.picture_as_pdf_outlined,
              color: AppTokens.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(pdf.file.roleLabel, style: LabText.card)),
          ],
        ),
        gap(8),
        Text(
          '${pdf.file.pageCount}쪽 · ${result!.items.length}문항',
          style: AppTokens.secondary,
        ),
        gap(),
        OutlinedButton.icon(
          onPressed: busy ? null : () => export('preview', answers: answers),
          icon: const Icon(Icons.visibility_outlined),
          label: const Text('미리보기'),
        ),
        gap(12),
        FilledButton.icon(
          onPressed: busy ? null : () => export('download', answers: answers),
          icon: const Icon(Icons.download_outlined),
          label: const Text('PDF 다운로드'),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => LabPageTheme(
    child: Scaffold(
      appBar: AppBar(
        title: const Text('응용 문제 만들기', maxLines: 2, softWrap: true),
      ),
      body: SafeArea(
        top: false,
        child: !widget.repository.preview || !widget.repository.enabled
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('응용 문제 생성은 준비 중이에요. 검증된 기능부터 제공할게요.'),
                ),
              )
            : ListView(
                controller: scroll,
                padding: const EdgeInsets.all(LabSpace.page),
                children: [
                  const Text(
                    '합성 검수판 · 실제 기출·유료 AI 사용 없음',
                    style: AppTokens.caption,
                  ),
                  gap(),
                  if (loading) const Center(child: CircularProgressIndicator()),
                  if (error != null) ...[
                    LabSurface(child: Text(error!, style: AppTokens.secondary)),
                    gap(),
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : (job != null || pendingRequest != null
                                ? generate
                                : load),
                      child: const Text('다시 확인'),
                    ),
                    gap(),
                  ],
                  if (!loading && job == null) ...[
                    const LabSectionHeader('원본 문항 선택'),
                    gap(),
                    for (final source in sources) ...[
                      LabSurface(
                        padding: EdgeInsets.zero,
                        child: CheckboxListTile(
                          contentPadding: const EdgeInsets.all(16),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            '${source.number}번 · ${source.subject}',
                            style: LabText.card,
                          ),
                          subtitle: Text(
                            '${source.text}\n${widget.repository.multiSubject ? '독립 제작 검수 원본' : '일차방정식 · 합성 원본'}',
                            style: AppTokens.secondary,
                          ),
                          value: selected.contains(source.id),
                          onChanged: busy || pendingRequest != null
                              ? null
                              : (v) => setState(() {
                                  pendingRequest = null;
                                  if (widget.repository.multiSubject) {
                                    selected.clear();
                                  }
                                  v == true
                                      ? selected.add(source.id)
                                      : selected.remove(source.id);
                                }),
                        ),
                      ),
                      gap(12),
                    ],
                    gap(20),
                    const LabSectionHeader('생성 조건'),
                    gap(),
                    Text(
                      widget.repository.multiSubject
                          ? '범위: 선택 과목의 독립 제작 문항'
                          : '범위: 일차방정식',
                      style: AppTokens.body,
                    ),
                    gap(),
                    if (widget.repository.multiSubject)
                      const Text(
                        '난이도: 검수용 고정 · AI 난이도 조절 미실행',
                        style: AppTokens.caption,
                      )
                    else
                      DropdownButtonFormField<String>(
                        initialValue: difficulty,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: '목표 난이도'),
                        items: const [
                          DropdownMenuItem(value: 'easy', child: Text('기초')),
                          DropdownMenuItem(
                            value: 'standard',
                            child: Text('보통'),
                          ),
                          DropdownMenuItem(
                            value: 'challenge',
                            child: Text('도전'),
                          ),
                        ],
                        onChanged: busy || pendingRequest != null
                            ? null
                            : (v) => setState(() {
                                difficulty = v!;
                                pendingRequest = null;
                              }),
                      ),
                    gap(),
                    DropdownButtonFormField<int>(
                      initialValue: count,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: '문항 수'),
                      items: [
                        for (final n
                            in (widget.repository.multiSubject
                                ? [1, 2]
                                : [1, 3, 5, 10]))
                          DropdownMenuItem(value: n, child: Text('$n문항')),
                      ],
                      onChanged: busy || pendingRequest != null
                          ? null
                          : (v) => setState(() {
                              count = v!;
                              pendingRequest = null;
                            }),
                    ),
                    gap(),
                    Text(
                      widget.repository.multiSubject
                          ? '독립 제작 참조 답안과 지원 계산을 확인해요. 실제 AI 생성·독립 모델 의미 검증은 아직 실행하지 않았어요.'
                          : '검수판은 일차방정식 계산과 정답·풀이 단계만 확인해요. 실제 난이도와 교육 적합성은 아직 검증하지 않았어요.',
                      style: AppTokens.caption,
                    ),
                    gap(),
                    FilledButton.icon(
                      onPressed: busy || selected.isEmpty ? null : generate,
                      icon: const Icon(Icons.auto_awesome_outlined),
                      label: const Text('합성 응용 문제 생성'),
                    ),
                  ],
                  if (job != null) ...[
                    LabSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.repository.multiSubject &&
                                    job!.state == 'completed'
                                ? '검수용 PDF 준비 완료'
                                : job!.label,
                            style: LabText.section,
                          ),
                          gap(8),
                          Text(switch (job!.state) {
                            'completed' =>
                              widget.repository.multiSubject
                                  ? '참조 답안 대조·지원 계산 확인. 모델 의미 검증은 미실행이며 공개 자료로 게시하지 않아요.'
                                  : '독립 계산으로 정답과 풀이 단계를 확인했어요. 공개 자료로 게시하지 않아요.',
                            'failed' => '정답·해설 검증을 통과하지 못해 파일을 제공하지 않아요.',
                            'reconciling' => '중복 생성 없이 처리 결과를 확인해야 해요.',
                            'revoked' => '원본 문항을 다시 선택해 주세요.',
                            _ => '선택한 원본과 생성 조건으로 작업하고 있어요.',
                          }, style: AppTokens.secondary),
                        ],
                      ),
                    ),
                    gap(),
                    if (job!.canRetry) ...[
                      OutlinedButton(
                        onPressed: busy ? null : () => generate(retry: true),
                        child: const Text('한 번 더 생성·검증'),
                      ),
                      gap(),
                    ],
                    if (result == null &&
                        !busy &&
                        !job!.canRetry &&
                        job!.state != 'revoked') ...[
                      OutlinedButton(
                        onPressed: generate,
                        child: const Text('작업 상태 확인'),
                      ),
                      gap(),
                    ],
                  ],
                  if (busy) ...[const LinearProgressIndicator(), gap()],
                  if (result != null) ...[
                    document(result!.question, false),
                    gap(),
                    document(result!.answerExplanation, true),
                    gap(),
                    Builder(
                      builder: (buttonContext) => OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () {
                                final box =
                                    buttonContext.findRenderObject()!
                                        as RenderBox;
                                export(
                                  'share',
                                  origin:
                                      box.localToGlobal(Offset.zero) & box.size,
                                );
                              },
                        icon: const Icon(Icons.ios_share),
                        label: const Text('문제지·해설 함께 공유'),
                      ),
                    ),
                    gap(),
                    const Text(
                      '공유는 파일 전달이에요. 앱의 공개 자료로 등록되지 않아요.',
                      style: AppTokens.caption,
                    ),
                    gap(),
                  ],
                  if (job != null &&
                      !busy &&
                      ['completed', 'failed', 'revoked'].contains(job!.state))
                    TextButton(
                      onPressed: () => setState(() {
                        job = null;
                        result = null;
                        pendingRequest = null;
                        error = null;
                      }),
                      child: const Text('새 조건으로 만들기'),
                    ),
                ],
              ),
      ),
    ),
  );
}

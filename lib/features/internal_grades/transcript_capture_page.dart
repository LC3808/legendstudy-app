import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';
import 'lab_presentation.dart';
import '../../core/theme/app_theme.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/supabase/supabase_providers.dart';
import 'device_transcript_ocr.dart';
import 'transcript_table.dart';

enum TranscriptCaptureSource { camera, gallery, pdf }

/// Private, ephemeral review session. No repository or network write exists here.
class TranscriptCapturePage extends ConsumerStatefulWidget {
  const TranscriptCapturePage({
    super.key,
    required this.owner,
    this.onApply,
    this.onApplyBatch,
    this.onManualEntry,
    this.initialSource,
    this.initialScheme = 'rank5',
    this.enforceAuth = true,
    this.initialPages = const [],
    this.reader,
  }) : assert(onApply != null || onApplyBatch != null);
  final String owner;
  final bool enforceAuth;
  final List<Uint8List> initialPages;
  final DeviceTranscriptGeometryReader? reader;
  final Future<bool> Function(BuildContext, Map<String, dynamic>)? onApply;

  /// True means the caller atomically stored the entire typed batch. False or
  /// exception preserves this private review session for correction/retry.
  final Future<bool> Function(BuildContext, List<Map<String, dynamic>>)?
  onApplyBatch;
  final VoidCallback? onManualEntry;
  final TranscriptCaptureSource? initialSource;
  final String initialScheme;
  @override
  ConsumerState<TranscriptCapturePage> createState() =>
      _TranscriptCaptureState();
}

class _TranscriptCaptureState extends ConsumerState<TranscriptCapturePage> {
  late List<Uint8List> pages;
  List<TranscriptGeometryPage> recognized = [];
  final prepared = <Uint8List, TranscriptGeometryPage>{};
  final sourceIds = <Uint8List, String>{};
  bool get batchMode => widget.onApplyBatch != null;
  ParsedTranscriptTable? table;
  List<TranscriptTableRow> rows = [];
  final reviewed = <int>{}, saved = <int>{};
  bool busy = false,
      sameTerm = false,
      basisConfirmed = false,
      differencesReviewed = false;
  String scheme = 'rank5';
  String? error, sourceHash;
  int generation = 0;
  bool sessionExpired = false;
  void evictImages(Iterable<Uint8List> images) {
    for (final p in images) {
      unawaited(MemoryImage(p).evict());
      unawaited(ResizeImage(MemoryImage(p), width: 500).evict());
    }
  }

  bool get active =>
      mounted &&
      !sessionExpired &&
      (!widget.enforceAuth ||
          ref.read(authStateProvider).value?.userId == widget.owner);
  @override
  void initState() {
    super.initState();
    final seen = <String>{};
    pages = widget.initialPages
        .where((p) => seen.add(sha256.convert(p).toString()))
        .map(Uint8List.fromList)
        .toList();
    scheme = widget.initialScheme;
    if (widget.initialSource != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!active) return;
        switch (widget.initialSource!) {
          case TranscriptCaptureSource.camera:
            add(source: ImageSource.camera);
          case TranscriptCaptureSource.gallery:
            add(source: ImageSource.gallery);
          case TranscriptCaptureSource.pdf:
            add(pdf: true);
        }
      });
    }
  }

  @override
  void dispose() {
    generation++;
    evictImages(pages);
    pages.clear();
    prepared.clear();
    sourceIds.clear();
    recognized = [];
    rows = [];
    super.dispose();
  }

  void invalidate() {
    generation++;
    table = null;
    rows = [];
    recognized = [];
    reviewed.clear();
    saved.clear();
    sourceHash = null;
    basisConfirmed = false;
    differencesReviewed = false;
    sameTerm = false;
  }

  Future<void> add({ImageSource? source, bool pdf = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final incoming = <Uint8List>[];
      final nextPrepared = <Uint8List, TranscriptGeometryPage>{};
      final nextIds = <Uint8List, String>{};
      if (pdf) {
        final f = await openFile(
          acceptedTypeGroups: const [
            XTypeGroup(
              label: 'PDF',
              extensions: ['pdf'],
              uniformTypeIdentifiers: ['com.adobe.pdf'],
            ),
          ],
        );
        if (f == null || !active) return;
        if (await f.length() > DeviceTranscriptGeometryReader.maxPageBytes) {
          throw const FormatException('FILE_LIMIT');
        }
        final bytes = await f.readAsBytes();
        final documentId = sha256.convert(bytes).toString();
        final pdfPages = await readTranscriptPdf(
          bytes,
          reader: widget.reader,
          scheme: scheme,
        );
        for (var i = 0; i < pdfPages.length; i++) {
          final page = pdfPages[i];
          incoming.add(page.uprightBytes);
          nextPrepared[page.uprightBytes] = page;
          nextIds[page.uprightBytes] = '$documentId:$i';
        }
      } else {
        final picker = ImagePicker();
        final files = source == ImageSource.camera
            ? [
                if (await picker.pickImage(
                      source: ImageSource.camera,
                      maxWidth: 4000,
                      maxHeight: 4000,
                    )
                    case final f?)
                  f,
              ]
            : await picker.pickMultiImage(maxWidth: 4000, maxHeight: 4000);
        if (files.length + pages.length >
            DeviceTranscriptGeometryReader.maxPages) {
          throw const FormatException('PAGE_LIMIT');
        }
        for (final f in files) {
          if (!active) return;
          if (await f.length() > DeviceTranscriptGeometryReader.maxPageBytes) {
            throw const FormatException('FILE_LIMIT');
          }
          final bytes = await f.readAsBytes();
          final image = (await normalizeTranscriptImage(bytes)).bytes;
          incoming.add(image);
          nextIds[image] = sha256.convert(bytes).toString();
        }
      }
      if (!active || incoming.isEmpty) return;
      if (incoming.length + pages.length >
              DeviceTranscriptGeometryReader.maxPages ||
          [...pages, ...incoming].fold<int>(0, (n, p) => n + p.length) >
              DeviceTranscriptGeometryReader.maxTotalBytes) {
        throw const FormatException('BATCH_LIMIT');
      }
      final existing = pages
          .map((p) => sourceIds[p] ?? sha256.convert(p).toString())
          .toSet();
      final unique = incoming
          .where(
            (p) => existing.add(nextIds[p] ?? sha256.convert(p).toString()),
          )
          .toList();
      setState(() {
        if (unique.isEmpty) {
          error = '이미 추가한 성적표예요.';
          return;
        }
        invalidate();
        for (final p in unique) {
          if (nextPrepared[p] != null) prepared[p] = nextPrepared[p]!;
          if (nextIds[p] != null) sourceIds[p] = nextIds[p]!;
        }
        pages.addAll(unique);
      });
    } catch (_) {
      if (active) {
        setState(
          () => error = '파일을 열지 못했어요. 사진·PDF당 20MB, 전체 80MB·20페이지까지 등록할 수 있어요. 암호 PDF는 지원하지 않아요.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> rotate(int index) async {
    setState(() => busy = true);
    try {
      final image = await normalizeTranscriptImage(
        pages[index],
        quarterTurns: 1,
      );
      if (!active) return;
      setState(() {
        invalidate();
        evictImages([pages[index]]);
        final id = sourceIds.remove(pages[index]);
        prepared.remove(pages[index]);
        if (id != null) sourceIds[image.bytes] = id;
        pages[index] = image.bytes;
      });
    } catch (_) {
      if (active) setState(() => error = '사진을 회전하지 못했어요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> recognize() async {
    setState(() {
      generation++;
      busy = true;
      error = null;
    });
    final ticket = generation;
    try {
      final inputs = List<Uint8List>.of(pages);
      final reader = widget.reader ?? DeviceTranscriptGeometryReader();
      final result = <TranscriptGeometryPage>[];
      if (prepared.isEmpty) {
        result.addAll(await reader.readPages(inputs));
      } else {
        for (var i = 0; i < inputs.length; i++) {
          if (!active || ticket != generation) return;
          final cached = prepared[inputs[i]];
          result.add(
            cached == null
                ? await reader.readPage(inputs[i], page: i)
                : reindexTranscriptPage(cached, i),
          );
        }
      }
      if (!active || ticket != generation) return;
      final parsed = const TranscriptTableParser().parse(
        result.expand((p) => p.cells).toList(),
        scheme: scheme,
      );
      setState(() {
        invalidate();
        recognized = result;
        for (var i = 0; i < result.length; i++) {
          sourceIds[result[i].uprightBytes] =
              sourceIds[inputs[i]] ?? sha256.convert(inputs[i]).toString();
        }
        evictImages(pages);
        pages = result.map((p) => p.uprightBytes).toList();
        prepared.removeWhere((p, _) => !pages.contains(p));
        sourceIds.removeWhere((p, _) => !pages.contains(p));
        final ids = pages.map((p) => sourceIds[p]!).toList()..sort();
        sourceHash = sha256.convert(ids.join('|').codeUnits).toString();
        if (parsed.rows.isNotEmpty) {
          UsageActions.recordLab(
            context,
            AnalyticsEvents.transcriptOcrResult,
            localKey: sourceHash,
          );
        }
        table = parsed;
        rows = List.of(parsed.rows);
        if (rows.isEmpty) error = '표의 과목 행을 찾지 못했어요. 머리글과 전체 표가 선명하게 보이도록 촬영해 주세요. 직접 입력도 사용할 수 있어요.';
      });
    } catch (_) {
      if (active && ticket == generation) {
        setState(
          () => error = '표를 인식하지 못했어요. 사진 순서·방향과 글자 선명도를 확인한 뒤 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(int index) async {
    final ticket = generation;
    final row = await Navigator.of(context).push<TranscriptTableRow>(
      MaterialPageRoute(
        builder: (_) => TranscriptRowReviewPage(
          owner: widget.owner,
          enforceAuth: widget.enforceAuth,
          row: rows[index],
          pages: pages,
          pageRatios: recognized.map((p) => p.width / p.height).toList(),
        ),
      ),
    );
    if (!active || ticket != generation || row == null) return;
    setState(() {
      rows[index] = row;
      reviewed.add(index);
      differencesReviewed = false;
    });
  }

  List<ReportedTranscriptMean> get means => (table?.reportedMeans ?? [])
      .map(
        (m) => ReportedTranscriptMean(
          label: m.label,
          scheme: m.scheme,
          subjectGroups: m.subjectGroups,
          average: m.average,
          source: m.source,
          method: basisConfirmed ? 'weighted_rank_v1' : m.method,
          scope: basisConfirmed
              ? (m.subjectGroups.isEmpty && RegExp('전체|전과목').hasMatch(m.label)
                    ? 'all_selected_rows'
                    : 'selected_rows')
              : m.scope,
        ),
      )
      .toList();

  Future<void> apply(int i) async {
    if (!active ||
        busy ||
        !sameTerm ||
        !reviewed.contains(i) ||
        saved.contains(i)) {
      return;
    }
    setState(() => busy = true);
    try {
      final values = rows[i].toGradeValues(confirmed: true);
      if (await widget.onApply!(context, values) && active) {
        setState(() => saved.add(i));
      }
    } catch (_) {
      if (active) setState(() => error = '확인하지 못한 항목이 있어요. 원본과 다시 대조해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool get hasUnresolved =>
      rows.where((r) => !r.notTaken).any((r) => r.unresolved.isNotEmpty);

  Future<void> applyBatch() async {
    if (!active ||
        busy ||
        !sameTerm ||
        saved.isNotEmpty ||
        sourceHash == null ||
        hasUnresolved) {
      return;
    }
    final comparisons = compareTranscriptMeans(rows, means, scheme: scheme);
    if (comparisons.any((c) => c.status != 'match') && !differencesReviewed) {
      return;
    }
    final values = <Map<String, dynamic>>[];
    final rowOrdinals = <String, int>{};
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row.source.isEmpty ||
          row.source.any(
            (c) => !c.region.valid || c.region.page >= pages.length,
          )) {
        return;
      }
      final first = row.source.first.region;
      final identity = sourceIds[pages[first.page]]!;
      final sourceId = identity.split(':');
      final ordinal = rowOrdinals[identity] ?? 0;
      rowOrdinals[identity] = ordinal + 1;
      if (row.notTaken) continue;
      values.add({
        ...row.toGradeValues(confirmed: true),
        'ocr_provenance': {
          'source_sha256': sourceId.first,
          'source_row': 'p${sourceId.length > 1 ? sourceId.last : 0}:r$ordinal',
          'engine_version': '${recognized[first.page].engineVersion}/table-v2',
          'user_confirmed': true,
        },
      });
    }
    if (values.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final success = await widget.onApplyBatch!(context, values);
      if (!active) return;
      setState(() {
        if (success) {
          saved.addAll(List.generate(rows.length, (i) => i));
        } else {
          error = '아직 저장하지 않았어요. 확인한 내용은 유지되어 있어요. 다시 저장할 수 있어요.';
        }
      });
    } catch (_) {
      if (active) {
        setState(() => error = '저장하지 못했어요. 확인한 내용은 유지되어 있어요. 다시 시도해 주세요.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.enforceAuth) {
      final auth = ref.watch(authStateProvider);
      ref.listen(authStateProvider, (_, next) {
        if (!next.isLoading && next.value?.userId != widget.owner) {
          sessionExpired = true;
          generation++;
          evictImages(pages);
          pages.clear();
          prepared.clear();
          sourceIds.clear();
          recognized = [];
          rows = [];
          table = null;
          sourceHash = null;
          reviewed.clear();
          saved.clear();
        }
      });
      if (sessionExpired ||
          auth.isLoading ||
          auth.value?.userId != widget.owner) {
        return const Scaffold(
          body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')),
        );
      }
    }
    final comparisons = compareTranscriptMeans(rows, means, scheme: scheme);
    final calculatedMeans =
        <String, Set<String>?>{
          '전체': null,
          '국영수': {'국어', '영어', '수학'},
          '국영수사': {'국어', '영어', '수학', '사회'},
          '국영수과': {'국어', '영어', '수학', '과학'},
        }.map(
          (label, groups) => MapEntry(
            label,
            calculateTranscriptMean(
              rows,
              scheme: scheme,
              subjectGroups: groups,
            ),
          ),
        );
    final meanNeedsReview = comparisons.any((c) => c.status != 'match');
    final pageWidgets = <Widget>[
      for (var i = 0; i < pages.length; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${i + 1}페이지'),
              Image.memory(
                pages[i],
                height: 150,
                fit: BoxFit.contain,
                cacheWidth: 500,
              ),
              Wrap(
                children: [
                  IconButton(
                    tooltip: '앞으로 이동',
                    onPressed: busy || i == 0
                        ? null
                        : () => setState(() {
                            invalidate();
                            final p = pages.removeAt(i);
                            pages.insert(i - 1, p);
                          }),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  IconButton(
                    tooltip: '뒤로 이동',
                    onPressed: busy || i == pages.length - 1
                        ? null
                        : () => setState(() {
                            invalidate();
                            final p = pages.removeAt(i);
                            pages.insert(i + 1, p);
                          }),
                    icon: const Icon(Icons.arrow_downward),
                  ),
                  IconButton(
                    tooltip: '90도 회전',
                    onPressed: busy ? null : () => rotate(i),
                    icon: const Icon(Icons.rotate_right),
                  ),
                  IconButton(
                    tooltip: '페이지 삭제',
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            invalidate();
                            evictImages([pages[i]]);
                            prepared.remove(pages[i]);
                            sourceIds.remove(pages[i]);
                            pages.removeAt(i);
                          }),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ],
          ),
        ),
    ];
    final meanWidgets = <Widget>[
      const Divider(height: 32),
      Text('교과 조합 가중평균 검산', style: Theme.of(context).textTheme.titleMedium),
      const Text(
        '등급 × 학점(또는 이수단위)의 합 ÷ 가중치 합. 소수 둘째 자리 반올림. 누락·미이수·성취도 전용은 별도로 표시하며, 대학별 환산값이 아니에요.',
      ),
      for (final e in calculatedMeans.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            '${e.key}: ${e.value.average ?? '계산 불가'} · 대상 ${e.value.eligibleCount} · 누락 ${e.value.missingCount}',
          ),
        ),
      if (means.isEmpty)
        const Text('원본에서 비교할 평균을 찾지 못했어요. 계산 결과만으로 인식 정확성을 보증하지 않아요.'),
      if (means.isNotEmpty)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: basisConfirmed,
          onChanged: busy
              ? null
              : (v) => setState(() {
                  basisConfirmed = v!;
                  differencesReviewed = false;
                }),
          title: const Text('원본의 평균이 현재 표 전체 행에 대한 학점·이수단위 가중평균인지 확인했어요.'),
        ),
      for (final c in comparisons)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '${c.reported.label}: 원본 ${c.reported.average} / 재계산 ${c.recalculated ?? '계산 불가'}\n대상 ${c.eligibleCount} · 누락 ${c.missingCount} · ${_comparisonLabel(c.status)}',
          ),
        ),
      if (meanNeedsReview)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: differencesReviewed,
          onChanged: busy
              ? null
              : (v) => setState(() => differencesReviewed = v!),
          title: const Text(
            '평균 불일치·계산 근거 미확인 항목을 원본과 검토했어요. 평균을 근거로 과목 값을 임의 수정하지 않아요.',
          ),
        ),
    ];
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(
          title: Text(batchMode && table != null ? '성적표 인식 결과' : '성적표 등록'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(LabSpace.page),
          children: [
            Text(
              table == null ? '성적표를 선택해 주세요' : '${rows.length}과목을 인식했어요',
              style: LabText.title,
            ),
            const SizedBox(height: 8),
            Text(
              table == null
                  ? '같은 학기 자료를 함께 올릴 수 있어요.'
                  : '원본과 비교하고 필요한 항목만 수정해요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: 24),
            if (table == null) ...[
              Wrap(
                spacing: LabSpace.button,
                runSpacing: LabSpace.button,
                children: [
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => add(source: ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('촬영'),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => add(source: ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('사진 선택'),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => add(pdf: true),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('PDF 선택'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : (widget.onManualEntry ??
                          () => Navigator.of(context).pop()),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('직접 입력으로 전환'),
              ),
            ] else
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('사진 · PDF 다시 선택'),
                children: [
                  Wrap(
                    spacing: LabSpace.button,
                    runSpacing: LabSpace.button,
                    children: [
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => add(source: ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('촬영'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy
                            ? null
                            : () => add(source: ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('사진 선택'),
                      ),
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => add(pdf: true),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('PDF 선택'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: busy
                        ? null
                        : (widget.onManualEntry ??
                              () => Navigator.of(context).pop()),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('직접 입력으로 전환'),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            if (batchMode && table != null)
              ExpansionTile(
                title: Text('원본 ${pages.length}페이지 보기'),
                children: pageWidgets,
              )
            else
              ...pageWidgets,
            const SizedBox(height: 24),
            if (table == null) ...[
              DropdownButtonFormField<String>(
                initialValue: scheme,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '성적표 평가체계'),
                items: const [
                  DropdownMenuItem(value: 'rank5', child: Text('5등급제')),
                  DropdownMenuItem(value: 'rank9', child: Text('9등급제')),
                  DropdownMenuItem(value: 'achievement', child: Text('성취도 전용')),
                ],
                onChanged: busy
                    ? null
                    : (v) => setState(() {
                        invalidate();
                        scheme = v!;
                      }),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy || pages.isEmpty || saved.isNotEmpty
                    ? null
                    : recognize,
                child: const Text('표 인식하기'),
              ),
            ] else
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('인식 설정'),
                children: [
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
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            invalidate();
                            scheme = v!;
                          }),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy || pages.isEmpty || saved.isNotEmpty
                        ? null
                        : recognize,
                    child: const Text('표 인식하기'),
                  ),
                ],
              ),
            const SizedBox(height: 24),
            if (busy) const LinearProgressIndicator(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (table != null) ...[
              const Divider(height: 32),
              Text('과목별 성적', style: LabText.section),
              const SizedBox(height: 16),
              const Text('확인이 필요한 과목을 눌러 수정해 주세요.', style: AppTokens.secondary),
              const SizedBox(height: 16),
              if (table!.issues.isNotEmpty)
                TextButton.icon(
                  onPressed: () => showLabDetails(
                    context,
                    '인식 결과 확인',
                    Text('${table!.issues.join(', ')}\n원본의 전체 과목 수와 대조해 주세요.'),
                  ),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('원본 확인이 필요해요'),
                ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: sameTerm,
                onChanged: busy ? null : (v) => setState(() => sameTerm = v!),
                title: Text(
                  batchMode
                      ? '같은 학생·학기이며, 빠지거나 중복된 과목이 없어요.'
                      : '모든 페이지가 같은 학생·학기이며, 빠지거나 중복된 행이 없는지 확인했어요.',
                ),
              ),
              for (var i = 0; i < rows.length; i++) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${i + 1}. ${rows[i].fields['subject_name']?.value ?? '과목명 확인 필요'}',
                  ),
                  leading: batchMode && rows[i].unresolved.isNotEmpty
                      ? Icon(
                          Icons.warning_amber_rounded,
                          color: Theme.of(context).colorScheme.error,
                        )
                      : null,
                  subtitle: Text(
                    rows[i].notTaken
                        ? '미이수 · 저장 제외'
                        : saved.contains(i)
                        ? '성적 저장 완료'
                        : batchMode
                        ? '${rows[i].fields['rank_grade']?.value != null
                              ? '${rows[i].fields['rank_grade']!.value}등급'
                              : rows[i].fields['achievement']?.value != null
                              ? '성취도 ${rows[i].fields['achievement']!.value}'
                              : '성적 없음'} · ${rows[i].fields['credits']?.value != null
                              ? '${rows[i].fields['credits']!.value}학점'
                              : rows[i].fields['units']?.value != null
                              ? '${rows[i].fields['units']!.value}단위'
                              : '학점 없음'}${rows[i].unresolved.isEmpty ? '' : ' · 수정 필요'}'
                        : reviewed.contains(i)
                        ? '원본 대조 완료'
                        : '원본 대조 필요',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: busy || saved.contains(i) ? null : () => review(i),
                ),
                if (!batchMode &&
                    reviewed.contains(i) &&
                    !rows[i].notTaken &&
                    !saved.contains(i))
                  OutlinedButton(
                    onPressed:
                        busy ||
                            !sameTerm ||
                            (meanNeedsReview && !differencesReviewed)
                        ? null
                        : () => apply(i),
                    child: const Text('확인한 과목 입력 · 학기 선택'),
                  ),
              ],
              if (batchMode)
                ExpansionTile(
                  title: const Text('원본 평균과 검산 결과'),
                  initiallyExpanded: meanNeedsReview,
                  children: meanWidgets,
                )
              else
                ...meanWidgets,
              if (batchMode) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed:
                      busy ||
                          !sameTerm ||
                          hasUnresolved ||
                          rows.every((r) => r.notTaken) ||
                          saved.isNotEmpty ||
                          (meanNeedsReview && !differencesReviewed)
                      ? null
                      : applyBatch,
                  icon: const Icon(Icons.done_all),
                  label: Text(
                    saved.isNotEmpty ? '전체 성적 저장 완료' : '전체 성적 입력 · 학기 확인',
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

String _comparisonLabel(String status) => switch (status) {
  'match' => '일치',
  'different' => '불일치 · 원본 확인 필요',
  'unresolved_basis' => '평균 산출 기준 확인 필요',
  _ => '누락 또는 평가체계 확인 필요',
};

class TranscriptRowReviewPage extends ConsumerStatefulWidget {
  const TranscriptRowReviewPage({
    super.key,
    required this.owner,
    required this.enforceAuth,
    required this.row,
    required this.pages,
    this.pageRatios = const [],
  });
  final String owner;
  final bool enforceAuth;
  final TranscriptTableRow row;
  final List<Uint8List> pages;
  final List<double> pageRatios;
  @override
  ConsumerState<TranscriptRowReviewPage> createState() =>
      _TranscriptRowReviewState();
}

class _TranscriptRowReviewState extends ConsumerState<TranscriptRowReviewPage> {
  static const labels = <String, String>{
    'subject_name': '과목명',
    'subject_group': '교과',
    'credits': '학점',
    'units': '이수단위',
    'raw_score': '원점수',
    'rank_grade': '석차등급',
    'achievement': '성취도',
    'mean': '과목 평균',
    'stddev': '표준편차',
    'enrollment_count': '수강자 수',
    'achievement_distribution': '성취도별 분포 (예: A:40 B:60)',
  };
  final fields = <String, TextEditingController>{};
  bool confirmed = false, notTaken = false;
  bool _sessionInvalidated = false;
  final _sourceImages = <MemoryImage>{};

  void _evictSources() {
    for (final provider in _sourceImages) {
      provider.evict();
    }
    _sourceImages.clear();
  }

  void _invalidateSession() {
    if (_sessionInvalidated) return;
    _sessionInvalidated = true;
    confirmed = false;
    for (final field in fields.values) {
      field.clear();
    }
    _evictSources();
  }

  bool get _sourceAvailable =>
      widget.row.source.isNotEmpty &&
      widget.row.source.every(
        (cell) =>
            cell.region.page >= 0 &&
            cell.region.page < widget.pages.length &&
            widget.pages[cell.region.page].isNotEmpty,
      );

  Widget _privateImage(Uint8List bytes) {
    final provider = MemoryImage(bytes);
    _sourceImages.add(provider);
    return Image(image: provider, fit: BoxFit.fill);
  }

  late String rowScheme;
  final excludedColumns = <String>{};
  String? error;
  @override
  void initState() {
    super.initState();
    notTaken = widget.row.notTaken;
    rowScheme = widget.row.scheme;
    for (final k in labels.keys) {
      fields[k] = TextEditingController(text: widget.row.fields[k]?.raw ?? '');
    }
  }

  @override
  void dispose() {
    _evictSources();
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  void complete() {
    if (!confirmed ||
        _sessionInvalidated ||
        !_sourceAvailable ||
        (widget.enforceAuth &&
            ref.read(authStateProvider).value?.userId != widget.owner)) {
      return;
    }
    final row = widget.row
        .withScheme(rowScheme)
        .withEdits(
          {for (final e in fields.entries) e.key: e.value.text},
          notTaken: notTaken,
          sourceConfirmed: true,
          excludedColumns: excludedColumns,
        );
    if (row.unresolved.isNotEmpty && !notTaken) {
      setState(() => error = '값을 다시 확인해 주세요: ${row.unresolved.join(', ')}');
      return;
    }
    Navigator.pop(context, row);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.enforceAuth) {
      final auth = ref.watch(authStateProvider);
      ref.listen(authStateProvider, (_, next) {
        if (!next.isLoading && next.value?.userId != widget.owner) {
          _invalidateSession();
        }
      });
      if (!auth.isLoading && auth.value?.userId != widget.owner) {
        _invalidateSession();
      }
      if (_sessionInvalidated ||
          auth.isLoading ||
          auth.value?.userId != widget.owner) {
        return const Scaffold(
          body: Center(child: Text('계정이 변경되었어요. 다시 진입해 주세요.')),
        );
      }
    }
    if (!_sourceAvailable) {
      return const Scaffold(
        body: Center(child: Text('원본 페이지를 다시 불러온 뒤 대조해 주세요.')),
      );
    }
    final source = widget.row.source;
    return LabPageTheme(
      child: Scaffold(
        appBar: AppBar(title: const Text('인식한 과목 수정')),
        body: ListView(
          padding: const EdgeInsets.all(LabSpace.page),
          children: [
            for (final page in source.map((c) => c.region.page).toSet()) ...[
              Text('원본 ${page + 1}페이지 · 색 표시 영역'),
              AspectRatio(
                aspectRatio: widget.pageRatios.length > page
                    ? widget.pageRatios[page]
                    : .8,
                child: InteractiveViewer(
                  maxScale: 6,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _privateImage(widget.pages[page]),
                      CustomPaint(
                        painter: _SourcePainter(
                          source.where((c) => c.region.page == page).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            const Text(
              '원본에 있는 값만 입력해 주세요. 빈칸은 비워 두세요.',
              style: AppTokens.secondary,
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: notTaken,
              title: const Text('미이수 과목 · 성적 저장 제외'),
              onChanged: (v) => setState(() {
                notTaken = v!;
                confirmed = false;
              }),
            ),
            DropdownButtonFormField<String>(
              initialValue: rowScheme,
              isExpanded: true,
              decoration: const InputDecoration(labelText: '이 과목 평가체계'),
              items: const [
                DropdownMenuItem(value: 'rank5', child: Text('5등급제')),
                DropdownMenuItem(value: 'rank9', child: Text('9등급제')),
                DropdownMenuItem(value: 'achievement', child: Text('성취도 전용')),
              ],
              onChanged: (v) => setState(() {
                rowScheme = v!;
                confirmed = false;
              }),
            ),
            const SizedBox(height: 12),
            for (final e in labels.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: LabSpace.field),
                child: TextField(
                  key: ValueKey('transcript-${e.key}'),
                  controller: fields[e.key],
                  onChanged: (_) => setState(() => confirmed = false),
                  decoration: InputDecoration(labelText: e.value),
                ),
              ),
            for (final e in widget.row.fields.entries.where(
              (e) => e.key.startsWith('unmapped:'),
            ))
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: excludedColumns.contains(e.key),
                title: Text('추가 열: ${e.value.raw}'),
                subtitle: const Text(
                  '원본을 확인해 필요한 값은 위 항목으로 옮겼거나 성적과 무관한 열임을 확인했어요.',
                ),
                onChanged: (v) => setState(() {
                  if (v!) {
                    excludedColumns.add(e.key);
                  } else {
                    excludedColumns.remove(e.key);
                  }
                  confirmed = false;
                }),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: confirmed,
              title: const Text('원본과 모든 셀을 대조했고 누락·오인식을 수정했어요.'),
              onChanged: (v) => setState(() => confirmed = v!),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: confirmed ? complete : null,
              child: const Text('대조 완료'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourcePainter extends CustomPainter {
  _SourcePainter(this.cells);
  final List<TranscriptCell> cells;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF1463D6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final c in cells) {
      final r = c.region;
      canvas.drawRect(
        Rect.fromLTRB(
          r.left * size.width,
          r.top * size.height,
          r.right * size.width,
          r.bottom * size.height,
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_SourcePainter oldDelegate) => oldDelegate.cells != cells;
}

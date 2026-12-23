import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../analytics/usage_actions.dart';
import '../../analytics/domain/analytics_events.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ephemeral_pdf_loader.dart';
import '../../../core/theme/app_theme.dart';
import 'pdf_download_action.dart';
import '../data/trusted_resolver_client.dart';

import 'package:pdfrx/pdfrx.dart';

import '../../../core/links/external_link.dart';
import '../domain/content_resource.dart';

/// Shared only while a practice panel is open. The resolver is still called on
/// each open. No file URL, document or key is written to disk.
class PracticePdfSession {
  final _last = <String, (String, String, Uint8List)>{};
  bool _closed = false;
  void close() {
    _closed = true;
    _last.clear();
  }

  Uint8List? read(String kind, String id, String hash) {
    final found = _last[kind];
    return found != null && found.$1 == id && found.$2 == hash
        ? found.$3
        : null;
  }

  void remember(String kind, String id, String hash, Uint8List bytes) {
    if (!_closed) _last[kind] = (id, hash, bytes);
  }
}

class PdfViewerRouteArgs {
  const PdfViewerRouteArgs({
    required this.title,
    required this.delivery,
    this.ephemeral = false,
    this.resolverResourceId,
    this.resourceId,
    this.resourceType = 'other',
    this.contentSlug,
    this.fromWrongNote = false,
    this.pageHint,
    this.requireVerifiedPaper = false,
    this.onVerified,
    this.practiceSession,
    this.numberBox,
    this.passagePage,
  });

  final bool requireVerifiedPaper;
  final VoidCallback? onVerified;
  final PracticePdfSession? practiceSession;
  final Rect? numberBox;
  final int? passagePage;
  final bool fromWrongNote;
  final (String, int)? pageHint;
  final String title;
  final ResourceDelivery delivery;
  final bool ephemeral;
  final String? resolverResourceId;
  final String? resourceId;
  final String resourceType;
  final String? contentSlug;
}

class PdfViewerPage extends ConsumerStatefulWidget {
  const PdfViewerPage({
    required this.args,
    this.embedded = false,
    this.onPracticeRetry,
    super.key,
  });

  final bool embedded;
  final VoidCallback? onPracticeRetry;

  final PdfViewerRouteArgs? args;

  @override
  ConsumerState<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends ConsumerState<PdfViewerPage> {
  int _initialPage = 1;
  static String _digest(Uint8List bytes) => sha256.convert(bytes).toString();
  int _attempt = 0;
  bool _viewRecorded = false, _invalidPage = false;
  PdfViewerController? _controller;
  final _documentController = PdfViewerController();
  // Coordinates describe only the number, never the extent of a question.
  // Keep the complete document pannable, including adjacent works and figures.
  void _focusNumber() {
    final controller = _controller;
    if (controller == null || !controller.isReady) return;
    final box = widget.args?.numberBox;
    if (box == null) {
      controller.goToPage(pageNumber: _initialPage);
      return;
    }
    final page = controller.layout.pageLayouts[_initialPage - 1];
    final width = controller.viewSize.width;
    final factor = width < 600 ? 1.5 : 1.2;
    final zoom = (width / page.width * factor)
        .clamp(controller.minScale, controller.maxScale)
        .toDouble();
    controller.goToPosition(
      documentOffset:
          page.topLeft +
          Offset(
            box.left * page.width - 28 / zoom,
            box.top * page.height - 40 / zoom,
          ),
      zoom: zoom,
    );
  }

  void _recordView(PdfDocument document, PdfViewerController controller) {
    if (!mounted || _viewRecorded) return;
    final args = widget.args;
    if (args?.onVerified != null && args?.pageHint != null) {
      final passage = args!.passagePage;
      if (_initialPage < 1 ||
          _initialPage > document.pages.length ||
          (passage != null &&
              (passage < 1 || passage > document.pages.length))) {
        if (widget.embedded) {
          setState(() => _invalidPage = true);
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('자료의 쪽수를 다시 확인해야 해요.')));
        }
        return;
      }
      setState(() => _controller = controller);
      if (args.numberBox != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _controller == controller) _focusNumber();
        });
      }
      args.onVerified!();
    }
    _viewRecorded = true;
    ref.read(usageActionsProvider).feature(AnalyticsEvents.pdfView);
    if (widget.args?.fromWrongNote == true) {
      ref
          .read(usageActionsProvider)
          .feature(AnalyticsEvents.wrongNotePaperView);
    }
  }

  Future<Uint8List>? _bytes;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final args = widget.args;
    if ((args?.ephemeral == true || args?.pageHint != null) &&
        args?.delivery.uri != null) {
      _bytes = _loadCurrent(args!);
    }
  }

  Future<Uint8List> _loadCurrent(PdfViewerRouteArgs args) async {
    var uri = args.delivery.uri;
    if (_attempt > 0 && args.resolverResourceId != null) {
      uri = await ref
          .read(trustedResolverProvider)
          .resolve(args.resolverResourceId!);
    }
    if (uri == null) throw StateError('자료를 열 수 없어요.');
    if (!mounted) throw StateError('자료를 열 수 없어요.');
    final hint = args.pageHint;
    final id = args.resourceId;
    final cache = args.practiceSession;
    if (_attempt == 0 && cache != null && hint != null && id != null) {
      final saved = cache.read(args.resourceType, id, hint.$1);
      if (saved != null) {
        _initialPage = hint.$2;
        return saved;
      }
    }
    final bytes = await (args.ephemeral
        ? ref.read(ephemeralPdfLoaderProvider)(uri)
        : loadMappedFile(uri));
    if (hint != null && await compute(_digest, bytes) == hint.$1) {
      _initialPage = hint.$2;
      if (mounted && id != null) {
        cache?.remember(args.resourceType, id, hint.$1, bytes);
      }
    } else {
      if (args.requireVerifiedPaper) throw StateError('PAPER_REVISION_CHANGED');
      _initialPage = 1;
    }
    return bytes;
  }

  void _retry() => setState(() {
    _attempt++;
    _invalidPage = false;
    _controller = null;
    _load();
  });

  Widget _practiceError({bool unavailable = false}) => PracticePaperError(
    unavailable: unavailable,
    onRetry: widget.onPracticeRetry ?? _retry,
  );

  Widget _navigation(PdfViewerRouteArgs args) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (args.passagePage != null)
        TextButton(
          onPressed: () => _controller?.goToPage(pageNumber: args.passagePage!),
          child: Text('공통 지문 ${args.passagePage}쪽'),
        ),
      TextButton(
        onPressed: _focusNumber,
        child: Text(
          args.resourceType == 'answer_explanation'
              ? '해설로'
              : args.numberBox == null && _initialPage == 1
              ? '첫 쪽으로'
              : '문항으로',
        ),
      ),
      TextButton(
        onPressed: () => _controller?.goToPage(
          pageNumber: _initialPage,
          anchor: PdfPageAnchor.all,
        ),
        child: const Text('전체 쪽 보기'),
      ),
      IconButton(
        tooltip: '확대',
        onPressed: () => _controller?.zoomUp(),
        icon: const Icon(Icons.zoom_in),
      ),
      IconButton(
        tooltip: '축소',
        onPressed: () => _controller?.zoomDown(),
        icon: const Icon(Icons.zoom_out),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final delivery = args?.delivery;
    final uri = delivery?.uri;
    final sourceFallback = delivery?.sourceFallback;
    final usable =
        delivery?.kind == ResourceDeliveryKind.externalFile && uri != null;
    final content = usable
        ? KeyedSubtree(
            key: ValueKey(_attempt),
            child: args!.ephemeral || args.pageHint != null
                ? FutureBuilder<Uint8List>(
                    future: _bytes,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        if (widget.embedded) {
                          return _practiceError(
                            unavailable:
                                snapshot.error is StateError &&
                                (snapshot.error as StateError).message ==
                                    'PAPER_REVISION_CHANGED',
                          );
                        }
                        return _PdfErrorPanel(
                          onRetry: _retry,
                          sourceFallback: sourceFallback,
                        );
                      }
                      if (!snapshot.hasData) {
                        return const _PdfLoadingPanel(progress: null);
                      }
                      return PdfViewer.data(
                        snapshot.data!,
                        controller: _documentController,
                        sourceName: 'pdf-${identityHashCode(snapshot.data)}',
                        initialPageNumber: _initialPage,
                        params: PdfViewerParams(
                          onViewerReady: _recordView,
                          pagePaintCallbacks: args.numberBox == null
                              ? null
                              : [
                                  (canvas, rect, page) {
                                    if (page.pageNumber != _initialPage) {
                                      return;
                                    }
                                    final box = args.numberBox!;
                                    final mark = Rect.fromLTRB(
                                      rect.left + box.left * rect.width,
                                      rect.top + box.top * rect.height,
                                      rect.left + box.right * rect.width,
                                      rect.top + box.bottom * rect.height,
                                    );
                                    canvas.drawRRect(
                                      RRect.fromRectAndRadius(
                                        mark.inflate(2),
                                        const Radius.circular(2),
                                      ),
                                      Paint()
                                        ..color = AppTokens.primary
                                        ..style = PaintingStyle.stroke
                                        ..strokeWidth = 1.5,
                                    );
                                  },
                                ],
                          errorBannerBuilder:
                              (context, error, stackTrace, documentRef) =>
                                  widget.embedded
                                  ? _practiceError()
                                  : _PdfErrorPanel(
                                      onRetry: _retry,
                                      sourceFallback: sourceFallback,
                                    ),
                        ),
                      );
                    },
                  )
                : PdfViewer.uri(
                    uri,
                    timeout: const Duration(seconds: 30),
                    params: PdfViewerParams(
                      onViewerReady: _recordView,
                      loadingBannerBuilder:
                          (context, bytesDownloaded, totalBytes) {
                            final progress =
                                totalBytes == null || totalBytes == 0
                                ? null
                                : bytesDownloaded / totalBytes;
                            return _PdfLoadingPanel(progress: progress);
                          },
                      errorBannerBuilder:
                          (context, error, stackTrace, documentRef) =>
                              _PdfErrorPanel(
                                onRetry: _retry,
                                sourceFallback: sourceFallback,
                              ),
                    ),
                  ),
          )
        : _PdfErrorPanel(
            onRetry: _retry,
            sourceFallback: delivery?.sourceFallback,
          );
    if (widget.embedded && args?.onVerified != null) {
      if (_invalidPage || !usable) return _practiceError(unavailable: true);
      return Column(
        children: [
          Expanded(child: content),
          if (_controller != null) _navigation(args!),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          args?.title ?? '자료 보기',
          style: args?.onVerified == null
              ? null
              : AppTokens.sectionTitle.copyWith(
                  fontFamily: 'Pretendard',
                  fontWeight: FontWeight.w600,
                ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      bottomNavigationBar: args?.resourceId == null
          ? null
          : SafeArea(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppTokens.surface,
                  border: Border(top: BorderSide(color: AppTokens.divider)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (args!.onVerified != null) _navigation(args),
                      PdfDownloadAction(
                        resourceId: args.resourceId!,
                        postId: sourceFallback?.path.replaceAll('/', '') ?? '',
                        resourceType: args.resourceType,
                        screen: 'pdf_viewer',
                        contentSlug: args.contentSlug,
                      ),
                    ],
                  ),
                ),
              ),
            ),
      body: content,
    );
  }
}

class _PdfLoadingPanel extends StatelessWidget {
  const _PdfLoadingPanel({required this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(value: progress),
          const SizedBox(height: 12),
          const Text('자료 불러오는 중'),
        ],
      ),
    ),
  );
}

class PracticePaperError extends StatelessWidget {
  const PracticePaperError({
    super.key,
    required this.onRetry,
    required this.unavailable,
    this.fallback,
  });
  final VoidCallback onRetry;
  final bool unavailable;
  final Widget? fallback;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            unavailable
                ? '등록된 문제지가 변경되었거나 더 이상 이용할 수 없어요. 자료가 복구되어야 채점할 수 있어요.'
                : '문제지를 확인하지 못해 채점할 수 없어요. 연결 상태를 확인한 뒤 다시 시도해 주세요.',
          ),
          const Text(
            '제출한 답은 유지돼요. 나중에 같은 문제에서 이어 풀 수 있어요.',
            style: AppTokens.secondary,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('안전하게 나가기'),
              ),
              if (fallback != null) fallback!,
            ],
          ),
        ],
      ),
    ),
  );
}

class _PdfErrorPanel extends StatelessWidget {
  const _PdfErrorPanel({required this.onRetry, this.sourceFallback});

  final VoidCallback onRetry;
  final Uri? sourceFallback;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.picture_as_pdf_outlined, size: 40),
          const SizedBox(height: 12),
          const Text('자료를 바로 열 수 없어요.'),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
              if (sourceFallback != null)
                ExternalLinkButton(uri: sourceFallback, label: '원문에서 보기'),
            ],
          ),
        ],
      ),
    ),
  );
}

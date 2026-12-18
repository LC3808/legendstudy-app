part of 'school_exams_page.dart';

Uint8List _paperPreview((Uint8List, int) request) {
  final decoded = img.decodeImage(request.$1);
  if (decoded == null) throw const FormatException();
  final src = img.bakeOrientation(decoded);
  final page = src.width > src.height
      ? img.copyResize(src, width: 1260)
      : img.copyResize(src, height: 1260);
  if (request.$2 != 0) img.adjustColor(page, contrast: 1.08, brightness: 1.035);
  if (request.$2 == 2) {
    for (final p in page) {
      if (p.r > 155 && p.r - p.g > 24 && p.r - p.b > 18) {
        final t = (p.r + 18).clamp(0, 255);
        p.setRgb(t, t, t);
      }
    }
  }
  return img.encodeJpg(page, quality: 93);
}

class _InkPreview extends StatefulWidget {
  const _InkPreview(this.file, this.enabled, {super.key, this.onDelete});
  final SchoolExamFile file;
  final bool enabled;
  final ValueChanged<int>? onDelete;
  @override
  State<_InkPreview> createState() => _InkPreviewState();
}

class _InkPreviewState extends State<_InkPreview> {
  int page = 0;
  late int mode = widget.enabled ? 2 : 1;
  late Future<Uint8List> data = load();
  Future<Uint8List> load() async {
    final f = widget.file;
    final m = mode;
    final bytes = f.isPdf
        ? await firstPagePreview(f, pageIndex: page, size: 1260)
        : f.bytes;
    return compute(_paperPreview, (bytes, m));
  }

  @override
  void didUpdateWidget(_InkPreview old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) {
      mode = widget.enabled ? 2 : 1;
      data = load();
    }
  }

  void select(int p, int m) => setState(() {
    page = p;
    mode = m;
    data = load();
  });
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        spacing: 6,
        children: [
          for (final (i, label) in const ['원본', '스캔 보정', '필기 제거'].indexed)
            ChoiceChip(
              label: Text(label),
              selected: mode == i,
              onSelected: i == 2 && !widget.enabled
                  ? null
                  : (_) => select(page, i),
            ),
        ],
      ),
      SizedBox(
        height: 220,
        child: FutureBuilder<Uint8List>(
          key: ValueKey((page, mode)),
          future: data,
          builder: (_, s) {
            if (s.hasError) {
              return const Center(child: Text('원본 미리보기에서 확인해 주세요.'));
            }
            if (!s.hasData) {
              return const Center(child: LinearProgressIndicator());
            }
            return InteractiveViewer(
              maxScale: 8,
              child: Image.memory(s.data!, fit: BoxFit.contain),
            );
          },
        ),
      ),
      if (widget.file.pageCount > 1)
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: '이전 쪽',
              onPressed: page > 0 ? () => select(page - 1, mode) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${page + 1} / ${widget.file.pageCount}'),
            IconButton(
              tooltip: '다음 쪽',
              onPressed: page + 1 < widget.file.pageCount
                  ? () => select(page + 1, mode)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
            TextButton(
              onPressed: widget.onDelete == null
                  ? null
                  : () => widget.onDelete!(page),
              child: const Text('이 쪽 삭제'),
            ),
          ],
        ),
    ],
  );
}

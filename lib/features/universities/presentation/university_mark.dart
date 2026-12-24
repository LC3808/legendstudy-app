import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../essay/university_catalog.dart';

// Use only the catalogue UUID. Never match a similar university label.
final _sourceIds = {
  for (final row in essayUniversityCatalog)
    row['universityId'] as String: row['sourceUniversityId'] as String,
};

// Original files from legendstudy-lab e91d591, src/data/university-logos.json.
// Keep the essay catalogue's own full logos unchanged.
const _marks = {
  'cau': 'cau-symbol.png',
  'dankook': 'dankook-symbol.jpg',
  'dongduk': 'dongduk-official-v2.png',
  'dongguk': 'dongguk-symbol.png',
  'eulji': 'eulji-official-v2.jpg',
  'ewha': 'ewha-symbol.png',
  'gachon': 'gachon-official-v2.jpg',
  'hanyang': 'hanyang-official-v2.png',
  'hongik': 'hongik-symbol.png',
  'hufs': 'hufs-official-v2.gif',
  'inha': 'inha-symbol.png',
  'kau': 'kau-official-v2.png',
  'knu': 'knu-symbol.jpg',
  'konkuk': 'konkuk-official-v2.png',
  'korea': 'korea-symbol.png',
  'kwangwoon': 'kwangwoon-symbol.png',
  'kyunghee': 'kyunghee-symbol.png',
  'skku': 'skku-official-v2.jpg',
  'sookmyung': 'sookmyung-official-v2.png',
  'soongsil': 'soongsil-symbol.png',
  'sungshin': 'sungshin-official-v2.png',
  'swu': 'swu-symbol.png',
  'syu': 'syu-official-v2.png',
  'uos': 'uos-official-v2.png',
  'yonsei': 'yonsei-official-v2.png',
  'sangmyung': 'sangmyung.png',
  'sogang': 'sogang.png',
};

// For combined logos, display just the symbol within the original artwork.
// Ratios are measured at the blank gap before (or after) the wordmark.
const _left = {
  'ajou': 57 / 218,
  'catholic': 67 / 208,
  'duksung': 52 / 223,
  'hanshin': 47 / 218,
  'kangnam': 47 / 166,
  'kookmin': 49 / 156,
  'koreatech': 47 / 177,
  'kyonggi': 81 / 185,
  'pnu': 51 / 203,
  'sejong': 95 / 390,
  'seoultech': 102 / 560,
  'shinhan': 37 / 148,
  'suwon': 65 / 184,
  'tukorea': 38 / 195,
};
const _top = {
  'seoultech': 71 / 90,
  'kyunghee': 101 / 130,
  'seokyeong': 109 / 180,
  'soongsil': 65 / 121,
};

// Leave a small inset around the visible artwork on padded square canvases.
const _center = {
  'eulji': .58,
  'gachon': .72,
  'kau': .70,
  'skku': .61,
  'uos': .64,
};

const _defaultMark = SizedBox.square(
  dimension: 32,
  child: Icon(
    Icons.account_balance_outlined,
    size: 28,
    color: AppTokens.primaryInk,
  ),
);

Widget universitySymbol(String? id) {
  final key = _sourceIds[id];
  if (key == null) return _defaultMark;
  final file =
      _marks[key] ??
      (_left.containsKey(key) || _top.containsKey(key) ? '$key.png' : null);
  if (file == null) return _defaultMark;
  final right = key == 'dongguk';
  final center = _center[key];
  return SizedBox.square(
    dimension: 32,
    child: Image.asset(
      'assets/university-logos/$file',
      cacheWidth: _left.containsKey(key) || right ? null : 128,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => _defaultMark,
      frameBuilder: (_, image, frame, _) => frame == null
          ? _defaultMark
          : FittedBox(
              child: ClipRect(
                child: Align(
                  alignment: center != null
                      ? Alignment.center
                      : right
                      ? Alignment.topRight
                      : Alignment.topLeft,
                  widthFactor: right ? 51 / 150 : center ?? _left[key] ?? 1,
                  heightFactor: center ?? _top[key] ?? 1,
                  child: image,
                ),
              ),
            ),
    ),
  );
}

Widget universityLabel(
  BuildContext context,
  String id,
  Widget label, {
  bool selected = true,
}) {
  final mark = universitySymbol(id);
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 260);
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(id),
          tween: Tween(begin: selected ? 0.75 : 0.65, end: selected ? 1 : 0.65),
          duration: duration,
          curve: Curves.easeOut,
          builder: (_, value, child) => Opacity(
            opacity: value,
            child: Transform.scale(scale: value, child: child),
          ),
          child: mark,
        ),
      ),
      const SizedBox(width: 8),
      Flexible(child: label),
    ],
  );
}

/// Decorative examples only. Selection and search always use the full repository.
class UniversityExamples extends StatelessWidget {
  const UniversityExamples({super.key});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0 ||
        MediaQuery.textScalerOf(context).scale(12) > 16) {
      return const SizedBox.shrink();
    }
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.sizeOf(context).width < 360;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Opacity(
          opacity: .45,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: still ? 0 : 6, end: 0),
            duration: still ? Duration.zero : const Duration(seconds: 3),
            curve: Curves.easeOut,
            builder: (_, offset, child) =>
                Transform.translate(offset: Offset(0, offset), child: child),
            child: Row(
              children: [
                for (final row in essayUniversityCatalog.take(2))
                  Expanded(
                    child: Center(
                      child: universityLabel(
                        context,
                        row['universityId'] as String,
                        Text(
                          row['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        selected: false,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

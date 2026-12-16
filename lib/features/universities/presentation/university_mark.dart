import 'package:flutter/material.dart';

import '../../essay/university_catalog.dart';

// Use only the bundled catalogue. Never infer a mark from a similar name.
final _assets = {
  for (final row in essayUniversityCatalog)
    if (row['logoAsset'] is String)
      row['universityId'] as String: row['logoAsset'] as String,
};

Widget universityLabel(
  BuildContext context,
  String id,
  Widget label, {
  bool selected = true,
}) {
  final path = _assets[id];
  if (path == null) return label;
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
          child: Image.asset(
            path,
            width: 32,
            height: 32,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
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

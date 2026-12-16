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

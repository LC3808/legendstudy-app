import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Existing dropdown contract with a compact, labelled, accessible surface.
class CompactFilter<T> extends StatelessWidget {
  const CompactFilter({
    super.key,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });
  final T? value;
  final Widget hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = Theme.of(context).textTheme.bodyMedium!;
      final scaler = MediaQuery.textScalerOf(context);
      final labels = [hint, for (final item in items) item.child];
      final maxWidth = box.hasBoundedWidth ? box.maxWidth : 360.0;
      var width = 72.0.clamp(0.0, maxWidth);
      var height = 48.0;
      for (final label in labels.whereType<Text>()) {
        final painter = TextPainter(
          text: TextSpan(text: label.data, style: style),
          textDirection: Directionality.of(context),
          textScaler: scaler,
        )..layout();
        width = (painter.width + 52).clamp(width, maxWidth);
        painter.layout(maxWidth: (maxWidth - 52).clamp(1, double.infinity));
        if (painter.height + 20 > height) height = painter.height + 20;
        painter.dispose();
      }
      return SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                isExpanded: true,
                itemHeight: height,
                value: value,
                hint: hint,
                items: items,
                onChanged: onChanged,
                style: Theme.of(context).textTheme.bodyMedium,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                icon: const Icon(Icons.expand_more, size: 20),
              ),
            ),
          ),
        ),
      );
    },
  );
}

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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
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
  );
}

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Presentation roles for the LAB, derived from the existing application tokens.
/// No global theme, data contract, grade calculation, or text scaling override.
abstract final class LabSpace {
  static const page = AppTokens.space20;
  static const section = AppTokens.space32;
  static const card = AppTokens.space20;
  static const gap = AppTokens.space16;
  static const field = AppTokens.space16;
  static const button = AppTokens.space12;
  static const caption = AppTokens.space8;
  static const minimumButton = 48.0;
  static const primaryButton = 54.0;
}

abstract final class LabText {
  static final title = AppTokens.pageTitle.copyWith(fontSize: 24);
  static final score = AppTokens.hero.copyWith(fontSize: 38);
  static final time = AppTokens.hero.copyWith(fontSize: 34);
  static final section = AppTokens.sectionTitle.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );
  static final card = AppTokens.cardTitle.copyWith(
    fontSize: 17,
    fontWeight: FontWeight.w600,
  );
}

class LabPageTheme extends StatelessWidget {
  const LabPageTheme({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final button = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(0, LabSpace.minimumButton),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      textStyle: WidgetStatePropertyAll(
        base.textTheme.labelLarge?.merge(AppTokens.button) ?? AppTokens.button,
      ),
    );
    return Theme(
      data: base.copyWith(
        appBarTheme: base.appBarTheme.copyWith(
          titleTextStyle:
              (base.appBarTheme.titleTextStyle ??
                      base.textTheme.titleLarge ??
                      const TextStyle())
                  .merge(LabText.title)
                  .copyWith(
                    color: AppTokens.textPrimary,
                    fontFamily:
                        base.appBarTheme.titleTextStyle?.fontFamily ??
                        base.textTheme.titleLarge?.fontFamily,
                  ),
          toolbarHeight: MediaQuery.textScalerOf(context).scale(24) > 34
              ? MediaQuery.textScalerOf(context).scale(24) * 2.5 + 16
              : kToolbarHeight,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: base.filledButtonTheme.style
              ?.merge(button)
              .copyWith(
                minimumSize: const WidgetStatePropertyAll(
                  Size(0, LabSpace.primaryButton),
                ),
              ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: base.outlinedButtonTheme.style?.merge(button),
        ),
        textButtonTheme: TextButtonThemeData(
          style: base.textButtonTheme.style?.merge(button),
        ),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
        ),
      ),
      child: child,
    );
  }
}

class LabSurface extends StatelessWidget {
  const LabSurface({
    super.key,
    required this.child,
    this.color,
    this.emphasized = false,
    this.outlined = false,
    this.padding = const EdgeInsets.all(LabSpace.card),
  });
  final Widget child;
  final Color? color;
  final bool emphasized;
  final bool outlined;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      boxShadow: emphasized ? AppTokens.shadowMd : null,
    ),
    child: Material(
      color: color ?? AppTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: emphasized
            ? const BorderSide(color: AppTokens.cardBorder, width: 1.4)
            : outlined
            ? const BorderSide(color: AppTokens.cardBorder, width: 1.2)
            : BorderSide.none,
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class LabSectionHeader extends StatelessWidget {
  const LabSectionHeader(this.title, {super.key, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: LabSpace.gap),
    child: Row(
      children: [
        Expanded(child: Text(title, style: LabText.section)),
        if (action != null) action!,
      ],
    ),
  );
}

Future<void> showLabDetails(
  BuildContext context,
  String title,
  Widget content,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (ctx) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      20,
      24,
      20,
      24 + MediaQuery.viewInsetsOf(ctx).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: LabText.section)),
            IconButton(
              tooltip: '닫기',
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        const SizedBox(height: 16),
        content,
      ],
    ),
  ),
);

class LabGradePoint {
  const LabGradePoint(this.label, this.value, this.order);
  final String label;
  final double? value;
  final int order;
}

/// Lower grade is visually higher. Missing semesters break the line; neither
/// missing grades nor missing semesters are represented by zero.
class LabGradeTrend extends StatelessWidget {
  const LabGradeTrend({
    super.key,
    required this.points,
    required this.rankScale,
  });
  final List<LabGradePoint> points;
  final int rankScale;
  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const Text('성적을 등록하면 변화를 볼 수 있어요.', style: AppTokens.secondary);
    }
    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 116,
            width: double.infinity,
            child: CustomPaint(painter: _GradeLine(points, rankScale)),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final labels = [
              for (final p in points)
                Semantics(
                  label:
                      '${p.label} ${p.value == null ? '기록 없음' : '${p.value!.toStringAsFixed(2)}등급'}',
                  child: Column(
                    children: [
                      Text(
                        p.value?.toStringAsFixed(2) ?? '—',
                        style: AppTokens.cardTitle,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        p.label,
                        style: AppTokens.caption,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
            ];
            if (points.length <= 4 &&
                MediaQuery.textScalerOf(context).scale(14) < 22) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final label in labels) Expanded(child: label)],
              );
            }
            return Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 16,
              runSpacing: 16,
              children: labels,
            );
          },
        ),
      ],
    );
  }
}

class _GradeLine extends CustomPainter {
  _GradeLine(this.points, this.scale);
  final List<LabGradePoint> points;
  final int scale;
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppTokens.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    Offset? previous;
    int? previousOrder;

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final value = point.value;
      if (value == null || !value.isFinite) {
        previous = null;
        previousOrder = null;
        continue;
      }
      final x = size.width * (i + .5) / math.max(1, points.length);
      final y = 12 + (size.height - 24) * (value - 1) / (scale - 1);
      final at = Offset(x, y.clamp(12, size.height - 12));
      if (previous != null && point.order == previousOrder! + 1) {
        canvas.drawLine(previous, at, line);
      }
      canvas.drawCircle(at, 4.5, Paint()..color = AppTokens.primary);
      previous = at;
      previousOrder = point.order;
    }
  }

  @override
  bool shouldRepaint(covariant _GradeLine old) =>
      old.points != points || old.scale != scale;
}

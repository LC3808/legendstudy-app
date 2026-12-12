import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'badge_catalog.dart';
import 'semantic_geometry.dart';

enum BadgeNeonIntensity { original, refined, vivid, tube }

enum BadgeVisualState { locked, progress, earned, newlyEarned, hold }

/// Offline, resolution-independent Precision Neon review candidate.
/// No network, grants, progress calculation or implicit 100%-to-earned conversion.
class SemanticGeometryPreview extends InheritedWidget {
  const SemanticGeometryPreview({super.key, required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SemanticGeometryPreview>() !=
      null;
  @override
  bool updateShouldNotify(SemanticGeometryPreview oldWidget) => false;
}

class BadgeView extends StatelessWidget {
  const BadgeView({
    super.key,
    required this.badge,
    this.state = BadgeVisualState.locked,
    this.progress = 0,
    this.size = 120,
    this.semanticGeometry = false,
    this.neonIntensity = BadgeNeonIntensity.tube,
    this.lightSurface = false,
  });
  final BadgeDefinition badge;
  final BadgeVisualState state;
  final double progress, size;
  final bool semanticGeometry;
  final BadgeNeonIntensity neonIntensity;
  final bool lightSurface;

  BadgeVisualState get effectiveState =>
      badge.isHold ? BadgeVisualState.hold : state;
  double get safeProgress => progress.isFinite ? progress.clamp(0.0, 1.0) : 0;

  @override
  Widget build(BuildContext context) {
    final s = effectiveState;
    final label = switch (s) {
      BadgeVisualState.locked => '미획득',
      BadgeVisualState.progress => '진행 중 ${(safeProgress * 100).round()}%',
      BadgeVisualState.earned => '획득 완료',
      BadgeVisualState.newlyEarned => '신규 획득',
      BadgeVisualState.hold => '준비 중 · 획득 조건 미확정',
    };
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final animate = s == BadgeVisualState.newlyEarned && !reduced;
    return Semantics(
      image: true,
      label:
          '${badge.name}, ${badge.grade.name.toUpperCase()}, $label. ${badge.condition}',
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            key: ValueKey('${badge.id}:${s.name}:$reduced'),
            tween: Tween(begin: animate ? 0.0 : 1.0, end: 1.0),
            duration: animate
                ? const Duration(milliseconds: 900)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (_, value, _) => SizedBox.square(
              dimension: size,
              child: _MedalRaster(
                size: size,
                painter: PrecisionMedalPainter(
                  badge,
                  s,
                  safeProgress,
                  value,
                  neonIntensity: neonIntensity,
                  lightSurface: lightSurface,
                  semanticGeometry:
                      semanticGeometry || SemanticGeometryPreview.of(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Owns only this mounted medal's native-resolution bitmap. Animated reveal and
/// locked medals retain the original vector painter; no global/user-data cache.
class _MedalRaster extends StatefulWidget {
  const _MedalRaster({required this.painter, required this.size});
  final PrecisionMedalPainter painter;
  final double size;
  @override
  State<_MedalRaster> createState() => _MedalRasterState();
}

class _MedalRasterState extends State<_MedalRaster> {
  ui.Image? _image;
  PrecisionMedalPainter? _source;
  double? _pixels;

  @override
  Widget build(BuildContext context) {
    final source = widget.painter;
    final pixels = (widget.size * MediaQuery.devicePixelRatioOf(context))
        .ceilToDouble();
    final cache = source.tube && source.illumination == 1 && pixels > 0;
    if (!cache ||
        _pixels != pixels ||
        _source == null ||
        source.shouldRepaint(_source!)) {
      _image?.dispose();
      _image = null;
      _source = source;
      _pixels = pixels;
      if (cache) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..scale(pixels / widget.size);
        source.paint(canvas, Size.square(widget.size));
        final picture = recorder.endRecording();
        _image = picture.toImageSync(pixels.toInt(), pixels.toInt());
        picture.dispose();
      }
    }
    return CustomPaint(
      isComplex: !cache,
      willChange: source.illumination < 1,
      painter: _image == null ? source : source.withRaster(_image!),
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }
}

class PrecisionMedalPainter extends CustomPainter {
  PrecisionMedalPainter(
    this.badge,
    this.state,
    this.progress,
    this.illumination, {
    this.semanticGeometry = false,
    this.neonIntensity = BadgeNeonIntensity.tube,
    this.lightSurface = false,
    this.cachedRaster,
  });
  final ui.Image? cachedRaster;
  final BadgeDefinition badge;
  final BadgeVisualState state;
  final double progress, illumination;
  final bool semanticGeometry;
  final BadgeNeonIntensity neonIntensity;
  final bool lightSurface;
  bool get geometry => semanticGeometry && semanticBadgeIds.contains(badge.id);
  static const center = Offset(100, 100);
  // Owner requested only these seven representatives before whole-Catalog restyle.
  static const revisedIds = {
    'start_first',
    'total_100',
    'total_1000',
    'streak_3',
    'streak_7',
    'streak_30',
    'essay_first',
  };
  bool get revised => revisedIds.contains(badge.id);
  Color get lightColor => switch (badge.grade) {
    BadgeGrade.bronze => const Color(0xffffbe7c),
    BadgeGrade.silver => const Color(0xffd6efff),
    BadgeGrade.gold => const Color(0xffffdf91),
    BadgeGrade.platinum => const Color(0xffa0e5ff),
    BadgeGrade.legend => const Color(0xffffd57c),
    BadgeGrade.hold => const Color(0xff69747c),
  };

  Paint _polished(Color base, Rect bounds) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        base.withValues(alpha: .7),
        Color.lerp(base, Colors.white, .72)!,
        base,
        Color.lerp(base, Colors.black, .45)!,
        base,
      ],
      stops: const [0, .24, .43, .73, 1],
    ).createShader(bounds);

  Paint _numberMetal(Rect bounds) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(metal, Colors.white, .85)!,
        Color.lerp(metal, Colors.white, .45)!,
        Color.lerp(metal, Colors.white, .88)!,
      ],
      stops: const [0, .55, 1],
    ).createShader(bounds);

  void _lightRing(Canvas c, double radius, double fraction, double strength) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    void ring(Paint paint) =>
        c.drawArc(rect, -math.pi / 2, 2 * math.pi * fraction, false, paint);
    ring(
      Paint()
        ..color = lightColor.withValues(alpha: .22 * strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    ring(
      Paint()
        ..color = lightColor.withValues(alpha: .65 * strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .75),
    );
    ring(
      Paint()
        ..color = Color.lerp(
          lightColor,
          Colors.white,
          .74,
        )!.withValues(alpha: strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..strokeCap = StrokeCap.round,
    );
    // Narrow reflected light on the metal next to, not replacing, the core.
    c.drawArc(
      Rect.fromCircle(center: center, radius: radius - 1.6),
      -math.pi / 2,
      2 * math.pi * fraction,
      false,
      Paint()
        ..color = lightColor.withValues(alpha: .19 * strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .55,
    );
  }

  bool get lit =>
      state == BadgeVisualState.earned || state == BadgeVisualState.newlyEarned;
  Color get metal => switch (badge.grade) {
    BadgeGrade.bronze => const Color(0xffd6a478),
    BadgeGrade.silver => const Color(0xffc3d6e5),
    BadgeGrade.gold => const Color(0xffeed29a),
    BadgeGrade.platinum => const Color(0xffa8dcf1),
    BadgeGrade.legend => const Color(0xffffd88a),
    BadgeGrade.hold => const Color(0xff69747c),
  };
  Color get ink => lit ? const Color(0xfff5f1e8) : const Color(0xff8b969f);
  void circle(Canvas c, double radius, Color color, double width) =>
      c.drawCircle(
        center,
        radius,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );

  PrecisionMedalPainter withRaster(ui.Image image) => PrecisionMedalPainter(
    badge,
    state,
    progress,
    illumination,
    semanticGeometry: semanticGeometry,
    neonIntensity: neonIntensity,
    lightSurface: lightSurface,
    cachedRaster: image,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (cachedRaster case final image?) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.low,
      );
      return;
    }
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    final activeMetal = lit ? metal : const Color(0xff58616a);
    final rim = Rect.fromCircle(center: center, radius: 87);
    // Broad dark bevel under a narrow machined-metal edge; no bitmap background.
    canvas.drawCircle(
      center.translate(0, 2),
      88,
      Paint()
        ..color = const Color(0x50000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      center,
      87,
      Paint()
        ..shader = SweepGradient(
          transform: const GradientRotation(-math.pi / 2),
          colors: [
            activeMetal,
            const Color(0xff2c343b),
            activeMetal,
            const Color(0xff121a22),
            activeMetal,
            const Color(0xff3d454a),
            activeMetal,
          ],
          stops: const [0, .16, .32, .48, .65, .83, 1],
        ).createShader(rim),
    );
    canvas.drawCircle(
      center,
      81.5,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.45, -.65),
          radius: 1.35,
          colors: [Color(0xff303740), Color(0xff161d25), Color(0xff090e14)],
        ).createShader(rim),
    );
    // Low contrast concentric machining, deliberately absent at thumbnail scale.
    if (size.width >= 80) {
      for (double r = 40; r < 79; r += 1.3) {
        circle(canvas, r, const Color(0x047f909d), .3);
      }
    }
    circle(
      canvas,
      87,
      lit ? metal.withValues(alpha: .7) : const Color(0xff515c65),
      .6,
    );
    circle(canvas, 82.3, const Color(0xff03080e), 1.3);
    circle(canvas, 79.8, activeMetal.withValues(alpha: .5), .6);
    circle(canvas, 76.5, const Color(0xff00070d), 1);
    // Engraved index marks distinguish grade without relying on colour alone.
    final count = switch (badge.grade) {
      BadgeGrade.bronze => 1,
      BadgeGrade.silver => 2,
      BadgeGrade.gold => 3,
      BadgeGrade.platinum => 4,
      BadgeGrade.legend => 5,
      BadgeGrade.hold => 0,
    };
    for (var i = 0; i < count; i++) {
      final angle = math.pi / 2 + (i - (count - 1) / 2) * .065;
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * 72,
        center + Offset(math.cos(angle), math.sin(angle)) * 75,
        Paint()
          ..color = activeMetal
          ..strokeWidth = 1,
      );
    }
    if (revised && lit) {
      _lightRing(canvas, 85.1, 1, illumination);
      if (badge.grade == BadgeGrade.legend) {
        // Separate inner bezel gives Legend its own silhouette/detail in grayscale.
        circle(canvas, 78.6, metal.withValues(alpha: .75), 1.4);
        _lightRing(canvas, 77.3, 1, .48 * illumination);
        for (final a in [-.75, .75, math.pi - .75, math.pi + .75]) {
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: 80.3),
            a,
            .13,
            false,
            Paint()
              ..color = metal
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
        }
      }
    } else if (lit) {
      final glow = Paint()
        ..color = metal.withValues(alpha: .30 * illumination)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(center, 85, glow);
      circle(canvas, 85, metal.withValues(alpha: .62 * illumination), .65);
      // Two short polished highlights rather than an all-over neon icon glow.
      for (final start in [-2.3, .75]) {
        final rect = Rect.fromCircle(center: center, radius: 85);
        canvas.drawArc(
          rect,
          start,
          .45,
          false,
          Paint()
            ..color = metal.withValues(alpha: .8 * illumination)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
        );
        canvas.drawArc(
          rect,
          start,
          .27,
          false,
          Paint()
            ..color = const Color(0xfffff8dd).withValues(alpha: illumination)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
      }
    } else if (revised && state == BadgeVisualState.progress && progress > 0) {
      _lightRing(canvas, 91, progress, 1);
    } else if (state == BadgeVisualState.progress && progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 91),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = metal
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2,
      );
    }
    // Shared, earned-only illumination. Original artwork and unearned states
    // are identical across review variants; no continuous animation is added.
    if (lit && neonIntensity != BadgeNeonIntensity.original && !tube) {
      final gain = neonIntensity == BadgeNeonIntensity.vivid ? 1.5 : 1.0;
      canvas.drawCircle(
        center,
        85.1,
        Paint()
          ..color = lightColor.withValues(alpha: .34 * gain * illumination)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.2),
      );
      canvas.drawCircle(
        center,
        85.1,
        Paint()
          ..color = Color.lerp(
            lightColor,
            Colors.white,
            .82,
          )!.withValues(alpha: .7 * illumination)
          ..style = PaintingStyle.stroke
          ..strokeWidth = neonIntensity == BadgeNeonIntensity.vivid ? 1.0 : .85,
      );
      canvas.drawCircle(
        center,
        73,
        Paint()
          ..shader = RadialGradient(
            colors: [
              lightColor.withValues(alpha: .075 * gain * illumination),
              lightColor.withValues(alpha: 0),
            ],
          ).createShader(const Rect.fromLTWH(27, 27, 146, 146)),
      );
      // Draw the same semantic path into a soft light layer beneath its crisp
      // original stroke, preserving the symbol rather than replacing it.
      {
        canvas.saveLayer(
          const Rect.fromLTWH(16, 16, 168, 168),
          Paint()
            ..color = Colors.white.withValues(alpha: .32 * gain * illumination)
            ..imageFilter = ui.ImageFilter.blur(sigmaX: 1.7, sigmaY: 1.7),
        );
        if (geometry) {
          paintSemanticGeometry(canvas, badge.id, lightColor, true);
        } else if (badge.value.isNotEmpty) {
          _categoryMark(canvas, lightColor);
        } else if (badge.id == 'start_first') {
          _mountain(canvas, lightColor);
        } else {
          _essay(canvas, lightColor);
        }
        canvas.restore();
      }
    }
    if (tube) {
      _neonPath(
        canvas,
        Path()..addOval(Rect.fromCircle(center: center, radius: 85.1)),
        width: 1.7,
      );
      if (badge.grade == BadgeGrade.legend) {
        _neonPath(
          canvas,
          Path()..addOval(Rect.fromCircle(center: center, radius: 77.3)),
          width: 1.1,
        );
      }
    }
    if (!geometry && badge.grade == BadgeGrade.legend) {
      _crown(canvas, activeMetal);
    }
    if (!geometry &&
        (badge.grade == BadgeGrade.gold ||
            badge.grade == BadgeGrade.platinum ||
            badge.grade == BadgeGrade.legend)) {
      _laurel(canvas, activeMetal.withValues(alpha: lit ? .8 : .35));
    }
    if (geometry) {
      paintSemanticGeometry(
        canvas,
        badge.id,
        activeMetal,
        lit,
        drawNeon: tube
            ? (c, path, width) =>
                  _neonPath(c, path, width: width.clamp(.65, 1.4))
            : null,
      );
    }
    if (badge.value.isNotEmpty) {
      if (!geometry) _categoryMark(canvas, activeMetal);
      _text(
        canvas,
        badge.value,
        100,
        102,
        badge.value.length >= 4 ? 43 : 53,
        ink,
        FontWeight.w600,
      );
      _text(
        canvas,
        badge.unit,
        100,
        135,
        10.5,
        ink,
        FontWeight.w500,
        spacing: 1.5,
      );
    } else if (badge.id == 'start_first') {
      _mountain(canvas, activeMetal);
      _text(canvas, 'START', 100, 139, 14, ink, FontWeight.w600, spacing: 2);
    } else {
      _essay(canvas, activeMetal);
      _text(
        canvas,
        badge.isHold ? 'HOLD' : 'ESSAY',
        100,
        137,
        13,
        ink,
        FontWeight.w600,
        spacing: 1.7,
      );
    }
    if (state == BadgeVisualState.locked) {
      _lock(canvas);
    }
    canvas.restore();
  }

  bool get tube => lit && neonIntensity == BadgeNeonIntensity.tube;
  double get glowScale => lightSurface ? .3 : 1;

  // Same path at every layer: ambient, coloured halo, tube, white-hot core.
  void _neonPath(Canvas c, Path path, {double width = 1.5}) {
    final gain = badge.grade == BadgeGrade.legend ? 1.12 : 1.0;
    for (final layer in [
      (width + 3.2, 5.0, .32 * glowScale, lightColor),
      (width + 1.8, 1.8, .68 * glowScale, lightColor),
      (width + .7, .35, .92, lightColor),
      (width * .55, 0.0, 1.0, Color.lerp(lightColor, Colors.white, .93)!),
    ]) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = layer.$1
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = layer.$4.withValues(
          alpha: (layer.$3 * illumination * gain).clamp(0, 1),
        );
      if (layer.$2 > 0) {
        paint.maskFilter = MaskFilter.blur(BlurStyle.normal, layer.$2);
      }
      c.drawPath(path, paint);
    }
  }

  void _symbolPath(Canvas c, Path path, Paint paint) {
    if (tube) {
      _neonPath(c, path, width: 1.25);
    } else {
      c.drawPath(path, paint);
    }
  }

  void _symbolLine(Canvas c, Offset a, Offset b, Paint paint) {
    if (!tube) {
      c.drawLine(a, b, paint);
      return;
    }
    _neonPath(
      c,
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy),
      width: 1.25,
    );
  }

  void _symbolCircle(Canvas c, Offset at, double radius, Paint paint) {
    if (!tube) {
      c.drawCircle(at, radius, paint);
      return;
    }
    _neonPath(
      c,
      Path()..addOval(Rect.fromCircle(center: at, radius: radius)),
      width: 1.25,
    );
  }

  void _symbolRRect(Canvas c, RRect rect, Paint paint) {
    if (!tube) {
      c.drawRRect(rect, paint);
      return;
    }
    _neonPath(c, Path()..addRRect(rect), width: 1.25);
  }

  void _symbolArc(
    Canvas c,
    Rect rect,
    double start,
    double sweep,
    bool useCenter,
    Paint paint,
  ) {
    if (tube) {
      _neonPath(c, Path()..addArc(rect, start, sweep), width: 1.25);
    } else {
      c.drawArc(rect, start, sweep, useCenter, paint);
    }
  }

  void _text(
    Canvas c,
    String text,
    double x,
    double y,
    double fontSize,
    Color color,
    FontWeight weight, {
    double spacing = 0,
  }) {
    if (tube) {
      final primary = fontSize >= 40;
      final layers = primary
          ? [
              (4.0, 3.4, .55 * glowScale),
              (1.6, 1.0, .7 * glowScale),
              (0.0, 0.0, 1.0),
            ]
          : [(0.0, 0.0, 1.0)];
      for (final layer in layers) {
        final paint = Paint()
          ..style = layer.$1 == 0 ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = layer.$1
          ..color =
              (layer.$1 == 0
                      ? Color.lerp(
                          lightColor,
                          Colors.white,
                          primary ? .94 : .65,
                        )!
                      : lightColor)
                  .withValues(alpha: layer.$3 * illumination);
        if (layer.$2 > 0) {
          paint.maskFilter = MaskFilter.blur(BlurStyle.normal, layer.$2);
        }
        final textPainter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: 'Pretendard',
              fontSize: fontSize,
              fontWeight: weight,
              letterSpacing: spacing,
              foreground: paint,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        textPainter.paint(
          c,
          Offset(x - textPainter.width / 2, y - textPainter.height / 2),
        );
      }
      return;
    }
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Pretendard',
          fontSize: fontSize,
          fontWeight: weight,
          letterSpacing: spacing,
          color: revised && lit && fontSize >= 40 ? null : color,
          foreground: revised && lit && fontSize >= 40
              ? _numberMetal(
                  Rect.fromLTWH(0, 0, fontSize * text.length, fontSize),
                )
              : null,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
  }

  void _categoryMark(Canvas c, Color color) {
    if (badge.grade == BadgeGrade.legend) return;
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    if (badge.category == BadgeCategory.streak ||
        badge.category == BadgeCategory.month) {
      _symbolRRect(
        c,
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(91, 48, 18, 15),
          const Radius.circular(2),
        ),
        pen,
      );
      _symbolLine(c, const Offset(91, 53), const Offset(109, 53), pen);
      _symbolLine(c, const Offset(95, 45), const Offset(95, 50), pen);
      _symbolLine(c, const Offset(105, 45), const Offset(105, 50), pen);
      if (badge.category == BadgeCategory.month) {
        _symbolLine(c, const Offset(95, 58), const Offset(105, 58), pen);
      }
    } else {
      _symbolCircle(c, const Offset(100, 56), 8, pen);
      _symbolLine(c, const Offset(100, 56), const Offset(100, 50), pen);
      _symbolLine(c, const Offset(100, 56), const Offset(104, 58), pen);
      if (badge.category == BadgeCategory.day) {
        for (var i = 0; i < 8; i++) {
          final a = math.pi * i / 4;
          _symbolLine(
            c,
            Offset(100 + math.cos(a) * 11, 56 + math.sin(a) * 11),
            Offset(100 + math.cos(a) * 13, 56 + math.sin(a) * 13),
            pen,
          );
        }
      }
    }
  }

  void _mountain(Canvas c, Color color) {
    final p = Path()
      ..moveTo(48, 122)
      ..lineTo(75, 93)
      ..lineTo(87, 102)
      ..lineTo(112, 74)
      ..lineTo(151, 121)
      ..lineTo(113, 89)
      ..lineTo(105, 104)
      ..lineTo(99, 99)
      ..lineTo(89, 112)
      ..lineTo(76, 103)
      ..close();
    _symbolPath(
      c,
      p,
      Paint()
        ..shader = LinearGradient(
          colors: [color, const Color(0xff566779), const Color(0xff121b26)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(const Rect.fromLTWH(48, 74, 103, 48)),
    );
    _symbolLine(
      c,
      const Offset(112, 75),
      const Offset(112, 53),
      Paint()
        ..color = color
        ..strokeWidth = 1.6,
    );
    _symbolPath(
      c,
      Path()
        ..moveTo(113, 53)
        ..quadraticBezierTo(121, 48, 131, 53)
        ..lineTo(127, 62)
        ..quadraticBezierTo(120, 58, 113, 63)
        ..close(),
      revised && lit
          ? _polished(color, const Rect.fromLTWH(112, 50, 19, 13))
          : (Paint()..color = color),
    );
    if (revised && lit) {
      _symbolLine(
        c,
        const Offset(114, 53),
        const Offset(126, 53),
        Paint()
          ..color = lightColor.withValues(alpha: .45 * illumination)
          ..strokeWidth = .8
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.3),
      );
    }
  }

  void _essay(Canvas c, Color color) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    _symbolPath(
      c,
      Path()
        ..moveTo(65, 80)
        ..quadraticBezierTo(85, 75, 100, 84)
        ..quadraticBezierTo(115, 75, 135, 80)
        ..lineTo(135, 115)
        ..quadraticBezierTo(115, 110, 100, 119)
        ..quadraticBezierTo(85, 110, 65, 115)
        ..close(),
      pen,
    );
    _symbolLine(c, const Offset(100, 85), const Offset(100, 117), pen);
    if (revised) {
      for (var i = 0; i < 3; i++) {
        _symbolLine(
          c,
          Offset(70, 89.0 + i * 6),
          Offset(91, 92.0 + i * 6),
          Paint()
            ..color = color.withValues(alpha: .35)
            ..strokeWidth = .6,
        );
      }
    }
    final nib = Path()
      ..moveTo(103, 103)
      ..lineTo(111, 78)
      ..lineTo(134, 59)
      ..lineTo(140, 65)
      ..lineTo(123, 88)
      ..close();
    _symbolPath(
      c,
      nib,
      Paint()
        ..shader = LinearGradient(
          colors: [color, const Color(0xfff8f1db), color],
        ).createShader(const Rect.fromLTWH(103, 59, 37, 44)),
    );
    _symbolLine(
      c,
      const Offset(105, 101),
      const Offset(127, 74),
      Paint()
        ..color = const Color(0xff25303a)
        ..strokeWidth = 1,
    );
    if (revised) {
      _symbolLine(
        c,
        const Offset(113, 79),
        const Offset(134, 60),
        Paint()
          ..color = lit ? const Color(0xffffedca) : color
          ..strokeWidth = .7,
      );
      _symbolCircle(
        c,
        const Offset(124, 77),
        1.5,
        Paint()..color = const Color(0xff26313b),
      );
    }
    if (badge.id == 'essay_revision') {
      _symbolArc(c, const Rect.fromLTWH(60, 52, 60, 60), 3.6, 1.9, false, pen);
      _symbolPath(
        c,
        Path()
          ..moveTo(102, 49)
          ..lineTo(111, 51)
          ..lineTo(106, 59),
        pen,
      );
    }
  }

  void _crown(Canvas c, Color color) {
    _symbolPath(
      c,
      Path()
        ..moveTo(84, 62)
        ..lineTo(80, 47)
        ..lineTo(92, 53)
        ..lineTo(100, 41)
        ..lineTo(108, 53)
        ..lineTo(120, 47)
        ..lineTo(116, 62)
        ..close(),
      revised && lit
          ? _polished(color, const Rect.fromLTWH(80, 41, 40, 24))
          : (Paint()..color = color),
    );
    _symbolLine(
      c,
      const Offset(86, 65),
      const Offset(114, 65),
      Paint()
        ..color = color
        ..strokeWidth = 1.5,
    );
  }

  void _laurel(Canvas c, Color color) {
    for (final side in [-1, 1]) {
      for (var i = 0; i < 6; i++) {
        final a = .25 + i * .17;
        final x = 100 + side * math.cos(a) * 61, y = 100 + math.sin(a) * 61;
        c.save();
        c.translate(x, y);
        c.rotate(side * (.4 + i * .17));
        _symbolPath(
          c,
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-7, -6, -3, -13)
            ..quadraticBezierTo(5, -7, 0, 0),
          revised && lit
              ? _polished(color, const Rect.fromLTWH(-7, -13, 12, 13))
              : (Paint()..color = color),
        );
        if (revised) {
          _symbolLine(
            c,
            const Offset(0, -1),
            const Offset(-2, -10),
            Paint()
              ..color = (lit ? const Color(0xfffff4d6) : color).withValues(
                alpha: .35,
              )
              ..strokeWidth = .45,
          );
        }
        c.restore();
      }
    }
  }

  void _lock(Canvas c) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(145, 145, 19, 17),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xff8b969f),
    );
    c.drawArc(
      const Rect.fromLTWH(149, 137, 11, 17),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xff8b969f)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );
    c.drawCircle(
      const Offset(154.5, 152),
      1.5,
      Paint()..color = const Color(0xff182129),
    );
  }

  @override
  bool shouldRepaint(covariant PrecisionMedalPainter oldDelegate) =>
      cachedRaster != oldDelegate.cachedRaster ||
      oldDelegate.lightSurface != lightSurface ||
      oldDelegate.neonIntensity != neonIntensity ||
      oldDelegate.semanticGeometry != semanticGeometry ||
      oldDelegate.badge != badge ||
      oldDelegate.state != state ||
      oldDelegate.progress != progress ||
      oldDelegate.illumination != illumination;
}

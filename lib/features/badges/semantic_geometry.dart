import 'dart:math' as math;

import 'package:flutter/material.dart';

const semanticBadgeIds = {
  'total_10',
  'total_100',
  'streak_7',
  'streak_30',
  'streak_100',
  'total_1000',
};

/// Meaning-bearing geometry, in the existing medal's 200-unit coordinate space.
/// Central number space is deliberately left clear. No asset/network/grant logic.
void paintSemanticGeometry(
  Canvas c,
  String id,
  Color metal,
  bool lit, {
  void Function(Canvas, Path, double)? drawNeon,
}) {
  void drawPath(Path path, Paint paint) {
    if (drawNeon != null && lit) {
      drawNeon(c, path, paint.strokeWidth);
    } else {
      c.drawPath(path, paint);
    }
  }

  void drawArc(
    Rect rect,
    double start,
    double sweep,
    bool center,
    Paint paint,
  ) {
    if (drawNeon != null && lit) {
      drawNeon(c, Path()..addArc(rect, start, sweep), paint.strokeWidth);
    } else {
      c.drawArc(rect, start, sweep, center, paint);
    }
  }

  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = .85
    ..color = metal.withValues(alpha: lit ? .78 : .3);
  const center = Offset(100, 100);
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: 79)));
  paint.shader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      metal.withValues(alpha: lit ? .45 : .2),
      Color.lerp(metal, Colors.white, lit ? .65 : .05)!,
      metal.withValues(alpha: lit ? .55 : .2),
    ],
  ).createShader(const Rect.fromLTWH(20, 20, 160, 160));
  Offset polar(double radius, double angle) =>
      center + Offset(math.cos(angle), math.sin(angle)) * radius;
  void line(Offset a, Offset b) {
    if (drawNeon == null || !lit) {
      c.drawLine(a, b, paint);
      return;
    }
    drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy),
      paint,
    );
  }

  void path(List<Offset> pts, {bool close = false}) {
    final p = Path()..addPolygon(pts, close);
    drawPath(p, paint);
  }

  if (id == 'total_10') {
    // Exactly ten radial divisions: the first ten-hour milestone.
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      line(polar(69, a), polar(78, a));
    }
    path([
      const Offset(100, 24),
      const Offset(173, 100),
      const Offset(100, 176),
      const Offset(27, 100),
    ], close: true);
    path([
      const Offset(68, 160),
      const Offset(86, 140),
      const Offset(98, 151),
      const Offset(109, 136),
      const Offset(133, 162),
    ]);
    line(const Offset(82, 157), const Offset(109, 136));
  } else if (id == 'total_100') {
    // Ten bundles of ten engraved rays = 100; double orbit echoes the two zeros.
    for (var group = 0; group < 10; group++) {
      for (var ray = 0; ray < 10; ray++) {
        final a = -math.pi / 2 + (group * 10 + ray) * math.pi / 50;
        line(polar(ray == 0 ? 68 : 73, a), polar(79, a));
      }
    }
    for (final x in [82.0, 118.0]) {
      drawArc(
        Rect.fromCenter(center: Offset(x, 100), width: 110, height: 138),
        -.88,
        1.76,
        false,
        paint,
      );
      drawArc(
        Rect.fromCenter(center: Offset(x, 100), width: 110, height: 138),
        math.pi - .88,
        1.76,
        false,
        paint,
      );
    }
    drawArc(
      const Rect.fromLTWH(73, 144, 54, 38),
      math.pi,
      math.pi,
      false,
      paint..strokeWidth = 2,
    );
    for (var i = 0; i < 3; i++) {
      drawArc(
        Rect.fromLTWH(43, 153 + i * 5, 114, 28),
        math.pi,
        math.pi,
        false,
        paint..strokeWidth = .7,
      );
    }
  } else if (id == 'streak_7') {
    final pts = List.generate(
      7,
      (i) => polar(75, -math.pi / 2 + i * math.pi * 2 / 7),
    );
    c.save();
    c.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: center, radius: 80))
        ..addOval(Rect.fromCircle(center: center, radius: 45)),
    );
    path(pts, close: true);
    for (var i = 0; i < 7; i++) {
      line(pts[i], pts[(i + 2) % 7]);
    }
    c.restore();
    for (final p in pts) {
      if (lit) {
        c.drawCircle(
          p,
          4,
          Paint()
            ..color = metal.withValues(alpha: .4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      c.drawCircle(p, 2, Paint()..color = metal);
    }
  } else if (id == 'streak_30') {
    // Thirty positions for the thirty-day cycle, not a claim about lunar length.
    for (var i = 0; i < 30; i++) {
      final a = -math.pi / 2 + i * math.pi / 15;
      line(polar(i % 5 == 0 ? 72 : 76, a), polar(80, a));
    }
    for (var i = 0; i < 7; i++) {
      final p = polar(60, math.pi * 1.12 + i * math.pi * .76 / 6);
      c.save();
      c.clipPath(
        Path()..addOval(Rect.fromCircle(center: p, radius: i == 3 ? 8 : 6)),
      );
      c.drawCircle(
        p,
        8,
        Paint()
          ..shader = LinearGradient(
            colors: [metal, metal.withValues(alpha: .25)],
          ).createShader(Rect.fromCircle(center: p, radius: 8)),
      );
      if (i != 3) {
        c.drawCircle(
          p.translate((i < 3 ? 1.0 : -1.0) * (3 + (i - 3).abs()), -1),
          6,
          Paint()..color = const Color(0xff151d23),
        );
      }
      c.restore();
    }
    for (var i = 0; i < 3; i++) {
      path([
        Offset(37, 150 + i * 5),
        Offset(66, 145 + i * 5),
        Offset(100, 153 + i * 5),
        Offset(134, 145 + i * 5),
        Offset(163, 150 + i * 5),
      ]);
    }
  } else if (id == 'streak_100') {
    // Exactly 10 rows × 10 engraved beads around the numeric aperture.
    for (var row = 0; row < 10; row++) {
      for (var col = 0; col < 10; col++) {
        final a = -math.pi / 2 + col * math.pi / 5 + row * .018;
        final p = polar(58 + row * 2.2, a);
        c.drawCircle(
          p,
          .85,
          Paint()..color = metal.withValues(alpha: lit ? .85 : .3),
        );
      }
    }
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5;
      final petal = Path()
        ..moveTo(polar(55, a).dx, polar(55, a).dy)
        ..cubicTo(
          polar(90, a + .1).dx,
          polar(90, a + .1).dy,
          polar(90, a + .65).dx,
          polar(90, a + .65).dy,
          polar(55, a + .78).dx,
          polar(55, a + .78).dy,
        );
      drawPath(petal, paint);
    }
  } else if (id == 'total_1000') {
    // Architectural LS seal: paired pillars and a connected ascending bridge.
    paint.strokeWidth = 2.1;
    path([const Offset(81, 34), const Offset(81, 56), const Offset(100, 56)]);
    path([
      const Offset(122, 35),
      const Offset(105, 35),
      const Offset(105, 44),
      const Offset(121, 44),
      const Offset(121, 57),
      const Offset(102, 57),
    ]);
    paint.strokeWidth = .7;
    for (final r in [64.0, 72.0]) {
      drawArc(
        Rect.fromCircle(center: center, radius: r),
        .25,
        math.pi - .5,
        false,
        paint,
      );
    }
    path([
      const Offset(80, 171),
      const Offset(100, 153),
      const Offset(120, 171),
    ]);
    line(const Offset(100, 147), const Offset(100, 179));
    line(const Offset(88, 165), const Offset(112, 165));
  }
  c.restore();
}
